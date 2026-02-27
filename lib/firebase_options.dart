// GENERATED FILE — DO NOT EDIT MANUALLY.
//
// Run the following command to regenerate this file with your actual Firebase project config:
//   dart pub global activate flutterfire_cli
//   flutterfire configure --project=botanika-2427e
//
// Until then this stub allows the project to compile.
// Replace with the real generated file before building for production.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android; // fallback
    }
  }

  // ── Replace these values with your real Firebase config ──────
  // Found in: Firebase Console → Project Settings → Your Apps

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCYVs_eJDV7Sch3zDdIlb6R3pVVLtSZsx0',
    appId: '1:868458108400:android:87426372d3c22001e63935',
    messagingSenderId: '868458108400',
    projectId: 'botanika-2427e',
    storageBucket: 'botanika-2427e.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDjfWyk3QlV3I7vKzK4eZLohB28lvl0u8I',
    appId: '1:868458108400:ios:240881891e1cbd21e63935',
    messagingSenderId: '868458108400',
    projectId: 'botanika-2427e',
    storageBucket: 'botanika-2427e.firebasestorage.app',
    androidClientId: '868458108400-hnm5r8no6q5j6nevsr19bqoj79qm5mbs.apps.googleusercontent.com',
    iosClientId: '868458108400-olqel5ssan7lv216nhldfus5ormpb80d.apps.googleusercontent.com',
    iosBundleId: 'com.botanika.botanika',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCYVs_eJDV7Sch3zDdIlb6R3pVVLtSZsx0',
    appId: '1:868458108400:web:PLACEHOLDER',
    messagingSenderId: '868458108400',
    projectId: 'botanika-2427e',
    storageBucket: 'botanika-2427e.firebasestorage.app',
    authDomain: 'botanika-2427e.firebaseapp.com',
  );
}