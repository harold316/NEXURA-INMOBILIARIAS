// File generated manually as placeholder.
// Ejecuta `flutterfire configure` para reemplazar con tu proyecto Firebase real.
// ignore_for_file: lines_longer_than_80_chars

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Opciones por defecto de Firebase.
///
/// IMPORTANTE: sustituye estos valores con los de tu consola Firebase
/// o genera el archivo con FlutterFire CLI:
/// `dart pub global activate flutterfire_cli && flutterfire configure`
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
          'DefaultFirebaseOptions no estánados para Linux. '
          'Ejecuta flutterfire configure.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions no soportados para esta plataforma.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REPLACE_WITH_ANDROID_API_KEY',
    appId: '1:000000000000:android:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'nexura-inmobiliaria',
    storageBucket: 'nexura-inmobiliaria.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REPLACE_WITH_IOS_API_KEY',
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'nexura-inmobiliaria',
    storageBucket: 'nexura-inmobiliaria.appspot.com',
    iosBundleId: 'com.nexura.nexura',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'REPLACE_WITH_WEB_API_KEY',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'nexura-inmobiliaria',
    storageBucket: 'nexura-inmobiliaria.appspot.com',
    authDomain: 'nexura-inmobiliaria.firebaseapp.com',
  );

  static const FirebaseOptions macos = ios;
  static const FirebaseOptions windows = web;
}
