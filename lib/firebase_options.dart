import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDPbePmE5wEW87WTWl1EkDFoB7wPCDgqCM',
    appId: '1:307111588221:web:c4db4c5cc7732674935c14',
    messagingSenderId: '307111588221',
    projectId: 'richtrieve',
    authDomain: 'richtrieve.firebaseapp.com',
    databaseURL: 'https://richtrieve-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'richtrieve.firebasestorage.app',
    measurementId: 'G-0H0NMHC2BP',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC7ZYW8gyDmiZ5gSsylBGPx6ZjZL29x_6M',
    appId: '1:307111588221:android:c2f767ea19c8dba0935c14',
    messagingSenderId: '307111588221',
    projectId: 'richtrieve',
    databaseURL: 'https://richtrieve-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'richtrieve.firebasestorage.app',
  );
}
