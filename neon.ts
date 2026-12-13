import { defineConfig } from "@neon/config/v1";

// Seeded by `neon config init --from-branch` from main.
// The AI Gateway is not readable from a branch (always available, credential-gated), so add
// `aiGateway: true` if the policy should declare it.
export default defineConfig({
  buckets: {
    uploads: { access: "private" },
  },
  preview: {
    realtime: true,
  },
  auth: true,
  dataApi: true,
  functions: {
    uploadapi: {
      name: "Richtrieve image upload API",
      source: "functions/upload-api/index.ts",
      env: {
        R2_ACCOUNT_ID: { value: process.env.R2_ACCOUNT_ID, required: true },
        R2_ACCESS_KEY_ID: {
          value: process.env.R2_ACCESS_KEY_ID,
          required: true,
        },
        R2_SECRET_ACCESS_KEY: {
          value: process.env.R2_SECRET_ACCESS_KEY,
          required: true,
        },
        R2_PUBLIC_BUCKET: {
          value: process.env.R2_PUBLIC_BUCKET,
          required: true,
        },
        R2_PRIVATE_BUCKET: {
          value: process.env.R2_PRIVATE_BUCKET,
          required: true,
        },
        R2_PUBLIC_BASE_URL: {
          value: process.env.R2_PUBLIC_BASE_URL,
          required: true,
        },
        APP_ORIGINS: { value: process.env.APP_ORIGINS, required: true },
      },
    },
  },
});
