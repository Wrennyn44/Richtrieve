# Richtrieve

Richtrieve is a Flutter campus lost-and-found application. The app starts in
`lib/main.dart`.

## Run and validate

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Firebase initialization uses the platform options in `lib/firebase_options.dart`
and the Android configuration in `android/app/google-services.json`. Firebase
Authentication and Cloud Firestore remain in use during the staged storage
cutover. New report and student-ID images use the Cloudflare R2 API described
below; existing Firebase image URLs remain readable. Keep Firebase Storage and
its rules until the migration has been verified.

## Image storage migration: Cloudflare R2

The Flutter upload repository requests a short-lived, content-type-bound R2 PUT
URL from a Neon Function. The Function verifies Firebase ID tokens, checks file
size and image signatures, and records upload metadata in Neon PostgreSQL.
Report photos go into a public-read R2 bucket so existing feed, item detail,
admin report, and map image widgets can use stable URLs. Student ID files go
into a separate private bucket; the owner or an administrator must request a
short-lived download URL from the API. Firebase Auth remains the identity
provider for this phase; no Firebase Storage SDK calls are made for new uploads.

### Cloudflare configuration

1. Create two R2 buckets: one for report photos and one for private student ID
   images. Keep the student-ID bucket private. Enable public reads for the
   report-photo bucket using a Cloudflare custom domain, and use that domain as
   `R2_PUBLIC_BASE_URL`.
2. Create an R2 API token restricted to read/write access for only those two
   buckets. Add the values below to the ignored root `.env.local`; do not commit
   them or place them in Flutter build defines:

   ```dotenv
   R2_ACCOUNT_ID=<Cloudflare account ID>
   R2_ACCESS_KEY_ID=<R2 API token access key ID>
   R2_SECRET_ACCESS_KEY=<R2 API token secret>
   R2_PUBLIC_BUCKET=<report photo bucket name>
   R2_PRIVATE_BUCKET=<student ID bucket name>
   R2_PUBLIC_BASE_URL=https://<report photo custom domain>
   APP_ORIGINS=http://localhost:5000,https://<production Flutter Web origin>
   ```

3. Configure CORS on both buckets to allow only the app origins in
   `APP_ORIGINS`, method `PUT`, and header `Content-Type`. The public bucket's
   custom domain serves report images; do not attach a public domain to the
   private student-ID bucket.

### Neon database and Function

The additive migration creates `richtrieve_private.r2_uploads`, outside the
Data API's normal `public` schema, which tracks owner, purpose, bucket,
expected/verified size, MIME type, and upload state:

```powershell
npm run db:migrate:r2
```

This uses `DATABASE_URL_UNPOOLED` from `.env.local` and does not print it.
Review the migration before applying it to a production branch.

After setting the R2 variables above, deploy the declared `uploadapi` Neon
Function and retrieve its invocation URL:

```powershell
neon deploy --env .env.local
neon functions get uploadapi
```

The authenticated API endpoints are:

- `POST /v1/uploads/presign` — Firebase bearer token; accepts `purpose`
  (`item_image` or `student_id`), `contentType`, and `sizeBytes`.
- `POST /v1/uploads/{uploadId}/complete` — verifies the actual R2 object size,
  MIME type, and JPEG/PNG/WebP signature before marking it usable.
- `POST /v1/images/private-download` — accepts `{ "key": "student-ids/..." }`
  and returns a five-minute signed URL only to that object's owner or a
  Firebase administrator (`admin: true` custom claim).
- `GET /health` — unauthenticated service health check.

Build/run Flutter Web with the deployed Function invocation URL; this URL is
public and contains no credentials:

```powershell
flutter run -d chrome --dart-define=UPLOAD_API_BASE_URL=<Neon Function URL>
```

For production, provide the same Dart define through the Flutter Web build
pipeline. Never provide R2 credentials or Neon database URLs to Flutter.

The backend validation tests can run without R2 credentials:

```powershell
npm run test:upload-api
```

Real browser uploads also require the R2 CORS policy and a signed-in Firebase
user. Existing Firebase images are intentionally not deleted, and the Firebase
Storage package/rules are retained until live upload, retrieval, owner/admin
permissions, and Flutter Web have been verified. This app currently has no
profile-image upload flow; Google profile photo URLs continue to work as before.

## Campus map

The Map tab uses Leaflet in `assets/map/map.html` inside `webview_flutter`.
Leaflet and map tiles are loaded over the internet. Satellite and Hybrid use
Esri World Imagery; Street uses the OpenStreetMap standard tile service. Keep
the on-map provider attribution visible and follow the
[Esri terms](https://www.esri.com/en-us/legal/terms/full-master-agreement) and
[OpenStreetMap tile usage policy](https://operations.osmfoundation.org/policies/tiles).
The public OSM tile service is intended for normal interactive use, not bulk
downloads or high-volume production traffic.

Map rotation is provided by the externally loaded
[Leaflet.Rotate plugin](https://github.com/Raruto/leaflet-rotate) (GPL-3.0).
The current-location control requests foreground location permission only
when tapped. The Android and iOS host projects include the required permission
declarations. If embedding this module in another host app, add Android
`ACCESS_COARSE_LOCATION` / `ACCESS_FINE_LOCATION` permissions and the iOS
`NSLocationWhenInUseUsageDescription` to that host app.

On Flutter Web, a platform-specific iframe renders the same Leaflet document
and requests browser location permission. Web geolocation requires a secure
context (HTTPS or localhost). This repository is a Flutter add-to-app module;
use a Flutter Web host to run the web implementation.

## Admin panel

The responsive admin panel is available at `/admin` (or `/admin/dashboard`).
Routes verify the signed-in Firebase user's `admin: true` custom claim before
displaying any admin screens. Assign or revoke this claim only from a trusted
Firebase Admin SDK environment; never set administrator access from the client
application.

Reports are created with `approvalStatus: pending` and are excluded from public
feed/map queries until an administrator approves them. The map listens to the
approved report query and refreshes as Firestore changes. Map approval, rejection,
location corrections, and removal are recorded under each item's
`moderationEvents` subcollection. Removal is a soft removal so the audit history
is retained. Identity-verification data is stored separately in the
admin/owner-readable `identity_verifications` collection.

The Firebase security rules are in `firestore.rules` and `storage.rules`, wired
through `firebase.json`. Students (the default role) and teachers can submit
reports; only trusted Firebase custom claims can grant teacher or administrator
roles. Only `admin: true` permits moderation. Before deploying the rules, use
the Admin SDK username-index migration described below so existing username
logins continue to work. Firestore records without an approval status appear in
the admin map-verification queue and remain hidden from the public map/feed
until reviewed.

For provisioning and role management, use
`scripts/admin-provision/` from a trusted machine with Node.js 22+ and
Firebase Admin SDK credentials with Authentication and Firestore permissions.
Set `$env:GOOGLE_APPLICATION_CREDENTIALS` and, if needed,
`$env:FIREBASE_PROJECT_ID` in PowerShell, then run `npm install` in that
directory. Run `npm run backfill-usernames` once before the rules deployment.
Set `$env:TARGET_USER_UID` and `$env:TARGET_USER_ROLE` (`student`, `teacher`, or
`administrator`) and run `npm run set-role` to assign a role. Role changes are
confirmed interactively; the user must sign out and back in to refresh claims.

To provision an administrator account, set `$env:ADMIN_EMAIL` and
`$env:ADMIN_USERNAME`, then run `npm run provision`. It creates the Auth user if
needed, prompts for a new-account password with hidden input, writes the user
profile and username index, and assigns the administrator claim. It does not
reset an existing account's password. Never commit service-account credentials
or passwords.

Deploy the backend rules from the repository root with
`firebase deploy --project richtrieve --only firestore:rules,storage`. The
Flutter admin route guard is only a UX layer; Firestore and Storage rules
enforce permissions on backend requests. This workspace has not deployed rules
or provisioned users in the live Firebase project.
