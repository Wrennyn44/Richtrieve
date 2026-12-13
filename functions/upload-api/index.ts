import { randomUUID } from "node:crypto";

import {
  DeleteObjectCommand,
  GetObjectCommand,
  HeadObjectCommand,
  PutObjectCommand,
  S3Client,
} from "@aws-sdk/client-s3";
import { getSignedUrl } from "@aws-sdk/s3-request-presigner";
import { attachDatabasePool } from "@neon/functions";
import { Hono } from "hono";
import { jwtVerify, createRemoteJWKSet } from "jose";
import { Pool } from "pg";

import {
  detectImageContentType,
  canReadPrivateImage,
  imageExtension,
  validateUploadRequest,
} from "./validation.js";

type AuthenticatedUser = {
  uid: string;
  isAdmin: boolean;
};

type EnvVariables = {
  Variables: {
    user: AuthenticatedUser;
  };
};

type UploadRow = {
  id: string;
  object_key: string;
  owner_uid: string;
  purpose: "item_image" | "student_id";
  bucket_name: string;
  content_type: string;
  expected_size_bytes: number;
  actual_size_bytes: number | null;
  status: "pending" | "uploaded" | "rejected";
  expires_at: Date;
};

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

const firebaseProjectId = "richtrieve";
const firebaseIssuer = `https://securetoken.google.com/${firebaseProjectId}`;
const firebaseJwks = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);
const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  max: 5,
});
attachDatabasePool(pool);

let r2Client: S3Client | undefined;
const app = new Hono<EnvVariables>();

function requiredEnv(name: string): string {
  const value = process.env[name]?.trim();
  if (!value) {
    throw new Error(`Missing required environment variable: ${name}`);
  }
  return value;
}

function getR2Client(): S3Client {
  if (!r2Client) {
    const accountId = requiredEnv("R2_ACCOUNT_ID");
    r2Client = new S3Client({
      region: "auto",
      endpoint: `https://${accountId}.r2.cloudflarestorage.com`,
      forcePathStyle: true,
      credentials: {
        accessKeyId: requiredEnv("R2_ACCESS_KEY_ID"),
        secretAccessKey: requiredEnv("R2_SECRET_ACCESS_KEY"),
      },
    });
  }
  return r2Client;
}

function storageBuckets(): { publicBucket: string; privateBucket: string } {
  const publicBucket = requiredEnv("R2_PUBLIC_BUCKET");
  const privateBucket = requiredEnv("R2_PRIVATE_BUCKET");
  if (publicBucket === privateBucket) {
    throw new Error("Public and private R2 buckets must be different.");
  }
  return { publicBucket, privateBucket };
}

function bucketFor(purpose: UploadRow["purpose"]): string {
  const buckets = storageBuckets();
  return purpose === "student_id" ? buckets.privateBucket : buckets.publicBucket;
}

function publicImageUrl(key: string): string {
  const baseUrl = requiredEnv("R2_PUBLIC_BASE_URL").replace(/\/+$/, "");
  const encodedKey = key.split("/").map(encodeURIComponent).join("/");
  return `${baseUrl}/${encodedKey}`;
}

function allowedOrigins(): Set<string> {
  return new Set(
    requiredEnv("APP_ORIGINS")
      .split(",")
      .map((origin) => origin.trim())
      .filter(Boolean),
  );
}

app.use("*", async (context, next) => {
  const origin = context.req.header("origin");
  const origins = allowedOrigins();
  if (origin && !origins.has(origin)) {
    return context.json({ error: "Origin is not allowed." }, 403);
  }

  if (context.req.method === "OPTIONS") {
    const headers: Record<string, string> = {
      "Access-Control-Allow-Headers": "Authorization, Content-Type",
      "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
      "Access-Control-Max-Age": "600",
      Vary: "Origin",
    };
    if (origin) {
      headers["Access-Control-Allow-Origin"] = origin;
    }
    return new Response(null, { status: 204, headers });
  }

  await next();
  if (origin) {
    context.header("Access-Control-Allow-Origin", origin);
    context.header("Vary", "Origin");
  }
});

app.get("/health", (context) => context.json({ status: "ok" }));

app.use("/v1/*", async (context, next) => {
  const authorization = context.req.header("authorization") ?? "";
  const match = /^Bearer\s+(.+)$/i.exec(authorization);
  if (!match) {
    return context.json({ error: "Authentication is required." }, 401);
  }

  try {
    const { payload } = await jwtVerify(match[1], firebaseJwks, {
      algorithms: ["RS256"],
      audience: firebaseProjectId,
      issuer: firebaseIssuer,
    });
    if (typeof payload.sub !== "string" || payload.sub.length === 0) {
      return context.json({ error: "Authentication is invalid." }, 401);
    }
    context.set("user", {
      uid: payload.sub,
      isAdmin: payload.admin === true,
    });
  } catch {
    return context.json({ error: "Authentication is invalid or expired." }, 401);
  }

  await next();
});

app.post("/v1/uploads/presign", async (context) => {
  let input: unknown;
  try {
    input = await context.req.json();
  } catch {
    return context.json({ error: "A valid JSON body is required." }, 400);
  }

  const validation = validateUploadRequest(input);
  if (!validation.success) {
    return context.json({ error: validation.error }, 400);
  }

  const { purpose, contentType, sizeBytes } = validation.value;
  const user = context.get("user");
  const uploadId = randomUUID();
  const keyPrefix = purpose === "student_id" ? "student-ids" : "item-images";
  const objectKey =
    `${keyPrefix}/${user.uid}/${randomUUID()}.` + imageExtension(contentType);
  const bucketName = bucketFor(purpose);
  const expiresIn = 300;
  const uploadUrl = await getSignedUrl(
    getR2Client(),
    new PutObjectCommand({
      Bucket: bucketName,
      Key: objectKey,
      ContentType: contentType,
    }),
    { expiresIn },
  );

  await pool.query(
    `INSERT INTO richtrieve_private.r2_uploads
      (id, object_key, owner_uid, purpose, bucket_name, content_type,
       expected_size_bytes, status, expires_at)
     VALUES ($1, $2, $3, $4, $5, $6, $7, 'pending', now() + interval '5 minutes')`,
    [
      uploadId,
      objectKey,
      user.uid,
      purpose,
      bucketName,
      contentType,
      sizeBytes,
    ],
  );

  return context.json({
    uploadId,
    key: objectKey,
    uploadUrl,
    uploadHeaders: { "Content-Type": contentType },
    expiresIn,
  });
});

app.post("/v1/uploads/:id/complete", async (context) => {
  const uploadId = context.req.param("id");
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(uploadId)) {
    return context.json({ error: "Invalid upload identifier." }, 400);
  }

  const user = context.get("user");
  const result = await pool.query<UploadRow>(
    `SELECT id, object_key, owner_uid, purpose, bucket_name, content_type,
            expected_size_bytes, actual_size_bytes, status, expires_at
       FROM richtrieve_private.r2_uploads
      WHERE id = $1 AND owner_uid = $2`,
    [uploadId, user.uid],
  );
  const upload = result.rows[0];
  if (!upload) {
    return context.json({ error: "Upload was not found." }, 404);
  }
  if (upload.status === "uploaded") {
    return context.json({
      key: upload.object_key,
      imageUrl:
        upload.purpose === "item_image"
          ? publicImageUrl(upload.object_key)
          : null,
    });
  }
  if (upload.status !== "pending" || new Date(upload.expires_at) <= new Date()) {
    return context.json({ error: "Upload has expired or is not pending." }, 409);
  }

  const client = getR2Client();
  const head = await client.send(
    new HeadObjectCommand({
      Bucket: upload.bucket_name,
      Key: upload.object_key,
    }),
  );
  const actualSize = head.ContentLength;
  const maxBytes =
    upload.purpose === "student_id" ? 5 * 1024 * 1024 : 10 * 1024 * 1024;
  if (
    actualSize == null ||
    actualSize !== Number(upload.expected_size_bytes) ||
    actualSize > maxBytes ||
    head.ContentType !== upload.content_type
  ) {
    await client.send(
      new DeleteObjectCommand({
        Bucket: upload.bucket_name,
        Key: upload.object_key,
      }),
    );
    await pool.query(
      "UPDATE richtrieve_private.r2_uploads SET status = 'rejected', updated_at = now() WHERE id = $1",
      [uploadId],
    );
    return context.json({ error: "Uploaded image failed size or type checks." }, 422);
  }

  const image = await client.send(
    new GetObjectCommand({
      Bucket: upload.bucket_name,
      Key: upload.object_key,
      Range: "bytes=0-15",
    }),
  );
  if (!image.Body) {
    throw new Error("R2 returned an empty image body.");
  }
  const prefix = await image.Body.transformToByteArray();
  if (detectImageContentType(prefix) !== upload.content_type) {
    await client.send(
      new DeleteObjectCommand({
        Bucket: upload.bucket_name,
        Key: upload.object_key,
      }),
    );
    await pool.query(
      "UPDATE richtrieve_private.r2_uploads SET status = 'rejected', updated_at = now() WHERE id = $1",
      [uploadId],
    );
    return context.json({ error: "Uploaded file is not a valid supported image." }, 422);
  }

  const updated = await pool.query(
    `UPDATE richtrieve_private.r2_uploads
        SET status = 'uploaded', actual_size_bytes = $2, completed_at = now(),
            updated_at = now()
      WHERE id = $1 AND owner_uid = $3 AND status = 'pending'
        AND expires_at > now()
      RETURNING id`,
    [uploadId, actualSize, user.uid],
  );
  if (updated.rowCount !== 1) {
    return context.json({ error: "Upload could not be finalized." }, 409);
  }

  return context.json({
    key: upload.object_key,
    imageUrl:
      upload.purpose === "item_image"
        ? publicImageUrl(upload.object_key)
        : null,
  });
});

app.post("/v1/images/private-download", async (context) => {
  let input: unknown;
  try {
    input = await context.req.json();
  } catch {
    return context.json({ error: "A valid JSON body is required." }, 400);
  }
  if (!isRecord(input) || typeof input.key !== "string") {
    return context.json({ error: "An image key is required." }, 400);
  }

  const key = input.key;
  if (!key.startsWith("student-ids/")) {
    return context.json({ error: "Private image was not found." }, 404);
  }

  const user = context.get("user");
  const result = await pool.query<UploadRow>(
    `SELECT id, object_key, owner_uid, purpose, bucket_name, content_type,
            expected_size_bytes, actual_size_bytes, status, expires_at
       FROM richtrieve_private.r2_uploads
      WHERE object_key = $1 AND purpose = 'student_id' AND status = 'uploaded'`,
    [key],
  );
  const upload = result.rows[0];
  const { privateBucket } = storageBuckets();
  if (
    !upload ||
    !canReadPrivateImage(user, upload.owner_uid) ||
    upload.bucket_name !== privateBucket
  ) {
    return context.json({ error: "Private image was not found." }, 404);
  }

  const downloadUrl = await getSignedUrl(
    getR2Client(),
    new GetObjectCommand({
      Bucket: upload.bucket_name,
      Key: upload.object_key,
      ResponseContentType: upload.content_type,
      ResponseCacheControl: "private, max-age=60",
    }),
    { expiresIn: 300 },
  );
  return context.json({ downloadUrl, expiresIn: 300 });
});

app.onError((error, context) => {
  console.error("R2 upload API request failed.", error);
  return context.json({ error: "The upload request could not be completed." }, 500);
});

export default app;
