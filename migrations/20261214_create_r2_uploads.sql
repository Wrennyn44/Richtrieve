CREATE SCHEMA IF NOT EXISTS richtrieve_private;
REVOKE ALL ON SCHEMA richtrieve_private FROM PUBLIC;

CREATE TABLE IF NOT EXISTS richtrieve_private.r2_uploads (
    id uuid PRIMARY KEY,
    object_key text NOT NULL UNIQUE,
    owner_uid text NOT NULL,
    purpose text NOT NULL CHECK (purpose IN ('item_image', 'student_id')),
    bucket_name text NOT NULL,
    content_type text NOT NULL CHECK (content_type IN ('image/jpeg', 'image/png', 'image/webp')),
    expected_size_bytes bigint NOT NULL CHECK (expected_size_bytes > 0),
    actual_size_bytes bigint CHECK (actual_size_bytes IS NULL OR actual_size_bytes > 0),
    status text NOT NULL CHECK (status IN ('pending', 'uploaded', 'rejected')),
    expires_at timestamptz NOT NULL,
    completed_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CHECK (
        (status = 'uploaded' AND actual_size_bytes IS NOT NULL AND completed_at IS NOT NULL)
        OR status != 'uploaded'
    )
);

CREATE INDEX IF NOT EXISTS r2_uploads_owner_purpose_status_idx
    ON richtrieve_private.r2_uploads (owner_uid, purpose, status);

CREATE INDEX IF NOT EXISTS r2_uploads_pending_expiry_idx
    ON richtrieve_private.r2_uploads (expires_at)
    WHERE status = 'pending';

REVOKE ALL ON TABLE richtrieve_private.r2_uploads FROM PUBLIC;
