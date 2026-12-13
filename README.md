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
and the Android configuration in `android/app/google-services.json`. Configure
Firebase Authentication, Cloud Firestore, and Storage for the Firebase project
before using their live features. This repository does not include Firestore or
Storage security rules; configure them separately and do not grant public
access.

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
