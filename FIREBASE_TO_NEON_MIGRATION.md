# Richtrieve Firebase-to-Neon Migration Plan

**Status:** Plan approved; paused because the selected new Neon project cannot be provisioned from the current Vercel-managed organization.

## Audit findings

- The existing Flutter application is organized around Riverpod providers and GoRouter. Its features include authentication, feed, submission, map, profile, and an admin dashboard. Preserve these screens and the existing Richtrieve design.
- Firebase is initialized in `lib/main.dart`, including Firebase App Check. Authentication in `lib/features/auth/data/repositories/auth_repository.dart` supports email/password, username lookup through Firestore, Google sign-in, email verification, password reset, and profile synchronization.
- Firestore repositories use `users`, `username_directory`, `items`, `claims`, and `identity_verifications`; map moderation events are nested under `items/{itemId}/moderationEvents`. Reports have separate open/resolved and pending/approved/rejected/removed states.
- Firebase Storage holds report photos and student-ID images. The current rules cap report images at 10 MiB and student-ID images at 5 MiB; student-ID objects are private to the submitter and administrators.
- Admin access currently depends on the Firebase `admin: true` custom claim. Student/teacher role data also appears in claims and user profiles. The existing Admin SDK utilities assign roles; the Flutter admin dashboard reads users, reports, identity reviews, and claims.
- The notification UI is currently a placeholder; no persistent notification service was found.
- No Neon configuration, SQL migrations, `DATABASE_URL`, or Neon credentials were found in the repository or process environment. Firebase/Neon credentials are not available in the process environment either. No production data was inspected or changed.
- The user selected a new project and Neon Object Storage. The active Neon CLI account can access only a Vercel-managed organization, where creating a project was rejected by the organization policy. No new project was created.
- The user selected the existing `neon-blue-globe` project (`divine-surf-63930594`) as the target. It is in `aws-us-east-1` and already has Managed Better Auth enabled. Read-only inspection found an empty project IP allow list, no project-level VPC restrictions, and no organization VPC endpoints. This differs from the user's report that both network restrictions are enabled. The project has not been linked to this workspace or modified.
- Only the default `main` branch was listed. Database table contents have not been inspected; Neon MCP authentication was unavailable, and no connection string was retrieved or exposed.
- The user approved a schema-only migration branch. Neon rejected its creation because this project has a legacy web-access role named `anonymous`. No branch was created and no data was copied. Do not remove that role or disable its associated service to bypass the restriction.
- The user then chose a new project rather than copying the existing `main` branch. The current CLI identity has access only to the Vercel-managed organization, and Neon rejected direct project creation under that organization. No project, branch, schema, auth settings, or storage buckets were changed.
- The worktree already contains uncommitted changes for the moderated map and Firebase rules. They are pre-existing and must be preserved during migration.

## Proposed target architecture

1. Keep Flutter UI, Riverpod, GoRouter, and the Leaflet map. Replace Firebase repositories behind the existing provider boundaries with typed HTTP clients.
2. Use Neon Managed Better Auth for email/password, sessions, password reset, email verification, and Google OAuth only if the chosen Neon project permits it. Configure the app's own Google OAuth credentials for production. Do not assume Firebase accounts, IDs, sessions, or passwords transfer automatically.
3. Use a Neon Function running a small Hono API as the only Flutter-facing data backend. It verifies short-lived Neon Auth JWTs against the branch JWKS, validates request data, checks ownership and roles in Postgres, and never returns database or storage credentials. Do not connect Flutter directly to Postgres.
4. Keep Better Auth's managed `neon_auth` schema separate from application tables. Use an application user record to link the Neon auth ID to the legacy Firebase UID. Store Student/Teacher roles in application data; grant Administrator through Neon Auth's supported admin role and enforce every admin operation in the API. Managed Auth does not provide Firebase-compatible custom claims.
5. Preserve map approval behavior: new reports are pending, only approved reports are public, and all moderation transitions are server-validated and audited.

## Proposed relational model

Use versioned PostgreSQL migrations. Keep common report fields and status transitions normalized; add `lost_items` and `found_items` subtype tables linked to a common `items` table so claims, images, locations, and audit records can reference either kind consistently.

- `users`: Neon auth ID, unique nullable legacy Firebase UID, account state, timestamps.
- `user_profiles`: display name, email mirror if needed, username, student ID metadata, avatar object key, timestamps. Keep credentials exclusively in Managed Better Auth.
- `user_roles`: user, constrained role (`student`, `teacher`, `administrator`), grant actor and timestamps.
- `items`, `lost_items`, `found_items`: common report data and type-specific subtype data.
- `item_locations`: validated latitude/longitude and location label.
- `item_images`: object key, image type, content type, size, and timestamps; do not store image bytes in Postgres.
- `claims` and `claim_verifications`: claimant, report, ownership details, decision, reviewer, timestamps.
- `identity_verifications`: submitter and report links, review state, and private student-ID object key.
- `notifications`: in-app notifications; this is new persistence, not a migration of an existing notification service.
- `report_status_history` and `admin_logs`: append-only transitions and administrator actions, including actor, action, changes/reason, and timestamp.

Add foreign keys, uniqueness constraints (including normalized usernames), status/role checks, pagination/query indexes, and `created_at`/`updated_at` timestamps. Use parameterized queries throughout. Apply migrations with a direct, non-pooled Neon connection; application requests use the pooled connection injected into the Function.

## Image storage recommendation and configuration

**Recommended, subject to project-region confirmation:** Neon Object Storage with two **private** buckets, one for report images and one for student verification documents. This keeps storage branch-aligned with Postgres and avoids a second storage account. Do not use `public_read`.

Declare the buckets in `neon.ts`, then apply the configuration to a development branch. Neon injects branch-scoped S3 credentials into Functions; keep these credentials server-side. The API should issue narrowly scoped, short-lived upload/download URLs only after checking the signed-in user, report ownership/approval state, and role. Use opaque object keys, enforce the existing 10 MiB/5 MiB limits and allowed image formats, and verify uploaded object metadata before accepting its database record. Student-ID objects remain private and are readable only through an authorized API response or expiring URL.

Neon Object Storage is currently limited to `aws-us-east-2`, `aws-us-east-1`, `aws-eu-central-1`, and `aws-ap-southeast-1`. Managed Auth is AWS-only and cannot be enabled on a project using IP Allow or Private Networking. If the existing project is outside the storage regions, use a private AWS S3 or Cloudflare R2 bucket with server-generated presigned URLs instead; do not move the Neon database just to satisfy storage.

## Migration and rollout phases

1. **Confirm prerequisites:** Neon region and networking settings, storage provider, trusted app domains, production OAuth/email configuration, and availability of trusted Firebase export credentials.
2. **Build the target backend:** create migration files, schema, auth/API integration, role checks, upload signing, and audit logging on a non-production Neon branch. Keep Firebase configured.
3. **Back up and map source data:** export Firebase Auth metadata and Firestore collections, and copy Storage objects to a protected backup. Create a durable Firebase-UID-to-Neon-user-ID map. Do not export credentials into source control.
4. **Migrate identities carefully:** preserve profile and role data. Determine whether any supported password-hash path applies only after verifying it against both providers; otherwise require password reset/re-registration. Do not promise existing passwords or sessions will work.
5. **Migrate records and files:** import users/profiles, items, locations, claims, verification metadata, moderation history, and object keys. Reconcile counts, foreign keys, status values, and image access before cutover.
6. **Switch and verify:** direct Flutter auth and data calls to Neon; exercise student, teacher, and admin permissions, report/claim workflows, private image access, map approval, session expiry, Flutter Web, and mobile behavior.
7. **Retain rollback:** keep Firebase read-only and its backup intact through an agreed verification window. Remove Firebase packages, config, rules, and utilities only after acceptance and a separate explicit production cutover/cleanup approval.

## Validation and release gates

- Automated schema migration and API tests, including unauthorized ownership/role attempts and immutable audit records.
- Flutter tests for registration/login/logout, reset/verification, session restore/expiry, profiles, submissions, image upload, map pins, claims, and admin screens.
- Integration checks for a Student, Teacher, and Administrator using separate accounts, including denied cross-user access and denied student moderation.
- Flutter Web build plus a manual end-to-end test of the deployed Auth domain, Google OAuth callback, private object URLs, and map updates.
- Data reconciliation report and a tested rollback path before any Firebase production write is disabled or any Firebase data is deleted.

## Decisions needed before implementation

- Create/select a dedicated new project through a user-managed Neon organization or the Vercel integration, then link it after verifying the region and network settings. The current Vercel-managed organization blocks project creation from this CLI.
- Confirm actual network restrictions for the selected project if Neon Console settings differ from the read-only CLI inspection. Do not disable any protection automatically.
- Neon Object Storage is approved for private report/verification buckets in `aws-us-east-1`.
- Provide Firebase and Neon credentials through local environment/CLI setup when ready; do not paste secrets into chat or commit them.
