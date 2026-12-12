// File generated/configured for Firebase project: richtrieve.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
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
          'DefaultFirebaseOptions have not been configured for this platform '
          '(${defaultTargetPlatform.name}).',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDPbePmE5wEW87WTWl1EkDFoB7wPCDgqCM',
    appId: '1:307111588221:web:578cb9e33e3e0626935c14',
    messagingSenderId: '307111588221',
    projectId: 'richtrieve',
    authDomain: 'richtrieve.firebaseapp.com',
    databaseURL:
        'https://richtrieve-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'richtrieve.firebasestorage.app',
    measurementId: 'G-LH58HHCSWN',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC7ZYW8gyDmiZ5gSsylBGPx6ZjZL29x_6M',
    appId: '1:307111588221:android:7962b6ff2f172a10935c14',
    messagingSenderId: '307111588221',
    projectId: 'richtrieve',
    databaseURL:
        'https://richtrieve-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'richtrieve.firebasestorage.app',
  );
}
