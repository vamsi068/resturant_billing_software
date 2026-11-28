// File generated for Sri Tabemashou POS
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB9QdsZn_QXpGLF9TDiYXI6-VsVUWPRhbU',
    appId: '1:8930534219:web:a0f8af8a90f56a56bffece',
    messagingSenderId: '8930534219',
    projectId: 'sritabemashou-pos',
    authDomain: 'sritabemashou-pos.firebaseapp.com',
    storageBucket: 'sritabemashou-pos.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB9QdsZn_QXpGLF9TDiYXI6-VsVUWPRhbU',
    appId: '1:8930534219:android:a0f8af8a90f56a56bffece',
    messagingSenderId: '8930534219',
    projectId: 'sritabemashou-pos',
    storageBucket: 'sritabemashou-pos.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyB9QdsZn_QXpGLF9TDiYXI6-VsVUWPRhbU',
    appId: '1:8930534219:ios:a0f8af8a90f56a56bffece',
    messagingSenderId: '8930534219',
    projectId: 'sritabemashou-pos',
    storageBucket: 'sritabemashou-pos.firebasestorage.app',
    iosBundleId: 'com.example.resturant_billing_software',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyB9QdsZn_QXpGLF9TDiYXI6-VsVUWPRhbU',
    appId: '1:8930534219:ios:a0f8af8a90f56a56bffece',
    messagingSenderId: '8930534219',
    projectId: 'sritabemashou-pos',
    storageBucket: 'sritabemashou-pos.firebasestorage.app',
    iosBundleId: 'com.example.resturant_billing_software',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyB9QdsZn_QXpGLF9TDiYXI6-VsVUWPRhbU',
    appId: '1:8930534219:web:a0f8af8a90f56a56bffece',
    messagingSenderId: '8930534219',
    projectId: 'sritabemashou-pos',
    authDomain: 'sritabemashou-pos.firebaseapp.com',
    storageBucket: 'sritabemashou-pos.firebasestorage.app',
  );
}
