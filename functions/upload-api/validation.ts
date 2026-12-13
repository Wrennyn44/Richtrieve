export type UploadPurpose = "item_image" | "student_id";

export type PrivateImageAccessUser = {
  uid: string;
  isAdmin: boolean;
};

export type ValidatedUploadRequest = {
  purpose: UploadPurpose;
  contentType: "image/jpeg" | "image/png" | "image/webp";
  sizeBytes: number;
};

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isImageContentType(
  value: unknown,
): value is ValidatedUploadRequest["contentType"] {
  return value === "image/jpeg" || value === "image/png" || value === "image/webp";
}

export function validateUploadRequest(
  input: unknown,
):
  | { success: true; value: ValidatedUploadRequest }
  | { success: false; error: string } {
  if (!isRecord(input)) {
    return { success: false, error: "A JSON object is required." };
  }

  const purpose = input.purpose;
  const contentType = input.contentType;
  const sizeBytes = input.sizeBytes;

  if (purpose !== "item_image" && purpose !== "student_id") {
    return { success: false, error: "Unsupported upload purpose." };
  }
  if (!isImageContentType(contentType)) {
    return { success: false, error: "Use a JPEG, PNG, or WebP image." };
  }

  const maxBytes = purpose === "student_id" ? 5 * 1024 * 1024 : 10 * 1024 * 1024;
  if (
    typeof sizeBytes !== "number" ||
    !Number.isSafeInteger(sizeBytes) ||
    sizeBytes < 1 ||
    sizeBytes > maxBytes
  ) {
    return {
      success: false,
      error: `Image must be between 1 byte and ${maxBytes} bytes.`,
    };
  }

  return {
    success: true,
    value: {
      purpose,
      contentType,
      sizeBytes,
    },
  };
}

export function detectImageContentType(
  bytes: Uint8Array,
): ValidatedUploadRequest["contentType"] | null {
  if (
    bytes.length >= 8 &&
    bytes[0] === 0x89 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x4e &&
    bytes[3] === 0x47 &&
    bytes[4] === 0x0d &&
    bytes[5] === 0x0a &&
    bytes[6] === 0x1a &&
    bytes[7] === 0x0a
  ) {
    return "image/png";
  }
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    return "image/jpeg";
  }
  if (
    bytes.length >= 12 &&
    bytes[0] === 0x52 &&
    bytes[1] === 0x49 &&
    bytes[2] === 0x46 &&
    bytes[3] === 0x46 &&
    bytes[8] === 0x57 &&
    bytes[9] === 0x45 &&
    bytes[10] === 0x42 &&
    bytes[11] === 0x50
  ) {
    return "image/webp";
  }
  return null;
}

export function imageExtension(
  contentType: ValidatedUploadRequest["contentType"],
): string {
  switch (contentType) {
    case "image/jpeg":
      return "jpg";
    case "image/png":
      return "png";
    case "image/webp":
      return "webp";
  }
}

export function canReadPrivateImage(
  user: PrivateImageAccessUser,
  ownerUid: string,
): boolean {
  return user.isAdmin || user.uid === ownerUid;
}
