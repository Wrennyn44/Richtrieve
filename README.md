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

The panel reads the existing `users` and `items` collections. Student identity
reviews update `identity_status` on an item. Ownership claims submitted from an
item's claim form are stored in the `claims` collection with `status`,
`claimantId`, `itemId`, `ownershipDetails`, and `submittedAt` fields.

This repository does not include Firestore or Storage security rules. The
client-side route guard is not a substitute for backend authorization: configure
Firestore rules to require the `admin` custom claim for admin reads and review
actions, and to limit claim creation to the signed-in claimant. Ensure Storage
rules protect student ID images as well. Admin operations will show a
permission error until the deployed Firebase rules allow them.
