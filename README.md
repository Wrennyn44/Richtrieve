# Richtrieve

Richtrieve is a Flutter campus lost-and-found application. The app starts in
`lib/main.dart` and uses Supabase for authentication, PostgreSQL data, and
image storage.

## Configure Supabase

The configured Supabase project reference is `uyxcfwtdwrkjrasrhxqc`.

1. Copy `.env.example` to `.env.local`.
2. Set `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` in `.env.local`. The
   publishable key is intended for client applications; never put the service-role key in this
   file or in a Flutter build.
3. Apply the database schema and storage policies:

   ```powershell
   supabase login
   supabase link --project-ref uyxcfwtdwrkjrasrhxqc
   supabase db push
   ```

4. In Supabase Authentication settings, enable email/password and Google
   providers. Configure the email site URL and redirect allowlist for local
   development and production. Add
   `io.supabase.flutter://login-callback/` for the Android OAuth and email
   confirmation callback, plus
   `io.supabase.flutter://login-callback/reset-password` for password resets.
   Register the same URL scheme in an iOS host app if it is used.
   Configure Google OAuth credentials in Supabase; do not add provider secrets
   to Flutter.
5. Configure SMTP for confirmation and password-reset emails before using those
   flows in production.

Run the app in PowerShell with:

```powershell
flutter pub get
flutter run -d chrome --dart-define-from-file=.env.local
```

For production Web builds, use the same local configuration file:

```powershell
flutter build web --release --dart-define-from-file=.env.local
```

The app's `.env.local` file is ignored by Git. Never commit the anon key together
with service-role credentials; the service-role key must only be used by a
trusted administrative environment.

## Data, roles, and storage

The migration in `supabase/migrations/` creates the user profiles, reports,
claims, identity verifications, and moderation audit tables. Row-level security
restricts private identity data, user profiles, claims, pending reports, and
moderation operations. New accounts start with the `student` role. Only trusted
administrative scripts can grant `teacher` or `administrator` roles.

The migration also creates two Supabase Storage buckets: public report images
and private student-ID images. Owners can upload their own images; private
student-ID images are readable only by the owner and an active administrator.
Public report photos are limited to 10 MB, and private student-ID photos to
5 MB.

No previous user accounts, reports, claims, or images are imported. Users must
create new accounts in Supabase; password-reset emails apply to Supabase
accounts. Existing provider projects and their data are not changed by this
repository update.

To provision the initial administrator, set `SUPABASE_URL`,
`SUPABASE_SERVICE_ROLE_KEY`, `ADMIN_EMAIL`, and `ADMIN_USERNAME` in the local
PowerShell session, then run:

```powershell
node scripts\admin-provision\provision-admin.mjs
```

The script prompts for the new password without echoing it. To change an
existing profile role, set `TARGET_USER_UID` and `TARGET_USER_ROLE` to
`student`, `teacher`, or `administrator`, then run:

```powershell
node scripts\admin-provision\set-user-role.mjs
```

Never place `SUPABASE_SERVICE_ROLE_KEY` in the Flutter app, `.env.local`, or
source control.

## Run and validate

```powershell
flutter pub get
flutter analyze
flutter test
```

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
The client checks the Supabase profile role for navigation, while PostgreSQL
row-level security and storage policies enforce authorization on backend
requests. Reports are created as pending and remain hidden from the public
feed/map until approved. Map approval, rejection, location corrections, and
removal are recorded in the moderation audit table; removal is soft so the
audit history is retained.

Students and teachers can submit reports. Only an active administrator can
moderate reports, review private identity information, resolve claims, or
access private student-ID images. Profile role changes require the trusted
service-role administrative script.
