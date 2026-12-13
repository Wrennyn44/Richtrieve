import assert from "node:assert/strict";
import test from "node:test";

import {
  canReadPrivateImage,
  detectImageContentType,
  imageExtension,
  validateUploadRequest,
} from "./validation.ts";

test("validates report and student ID size limits", () => {
  assert.equal(
    validateUploadRequest({
      purpose: "item_image",
      contentType: "image/jpeg",
      sizeBytes: 10 * 1024 * 1024,
    }).success,
    true,
  );
  assert.equal(
    validateUploadRequest({
      purpose: "item_image",
      contentType: "image/jpeg",
      sizeBytes: 10 * 1024 * 1024 + 1,
    }).success,
    false,
  );
  assert.equal(
    validateUploadRequest({
      purpose: "student_id",
      contentType: "image/png",
      sizeBytes: 5 * 1024 * 1024,
    }).success,
    true,
  );
  assert.equal(
    validateUploadRequest({
      purpose: "student_id",
      contentType: "image/png",
      sizeBytes: 5 * 1024 * 1024 + 1,
    }).success,
    false,
  );
});

test("rejects spoofed types, unsupported purpose, and invalid sizes", () => {
  for (const input of [
    { purpose: "student_id", contentType: "image/svg+xml", sizeBytes: 10 },
    { purpose: "profile", contentType: "image/png", sizeBytes: 10 },
    { purpose: "item_image", contentType: "image/png", sizeBytes: 0 },
    { purpose: "item_image", contentType: "image/png", sizeBytes: 1.5 },
    null,
  ]) {
    assert.equal(validateUploadRequest(input).success, false);
  }
});

test("detects JPEG, PNG, and WebP signatures", () => {
  assert.equal(
    detectImageContentType(
      Uint8Array.from([0xff, 0xd8, 0xff, 0x00]),
    ),
    "image/jpeg",
  );
  assert.equal(
    detectImageContentType(
      Uint8Array.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    ),
    "image/png",
  );
  assert.equal(
    detectImageContentType(
      Uint8Array.from([
        0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00,
        0x57, 0x45, 0x42, 0x50,
      ]),
    ),
    "image/webp",
  );
  assert.equal(detectImageContentType(Uint8Array.from([1, 2, 3])), null);
});

test("maps accepted image types to safe extensions", () => {
  assert.equal(imageExtension("image/jpeg"), "jpg");
  assert.equal(imageExtension("image/png"), "png");
  assert.equal(imageExtension("image/webp"), "webp");
});

test("private verification images are limited to the owner or an admin", () => {
  assert.equal(
    canReadPrivateImage({ uid: "owner-1", isAdmin: false }, "owner-1"),
    true,
  );
  assert.equal(
    canReadPrivateImage({ uid: "admin-1", isAdmin: true }, "owner-1"),
    true,
  );
  assert.equal(
    canReadPrivateImage({ uid: "other-1", isAdmin: false }, "owner-1"),
    false,
  );
});
