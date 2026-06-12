// This file is a compile stub. The real firebase_options.dart is gitignored.
// Run `flutterfire configure` to regenerate with real values.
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
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAJEaeC3omtnGourP4bW3pQDwvf86qVzac',
    appId: '1:461726410014:android:c6661b262829b3aeed150f',
    messagingSenderId: '461726410014',
    projectId: 'sanad-app-427a0',
    storageBucket: 'sanad-app-427a0.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'PLACEHOLDER',
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'sanad-placeholder',
    storageBucket: 'sanad-placeholder.appspot.com',
    iosClientId: 'PLACEHOLDER',
    iosBundleId: 'com.sanad.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'PLACEHOLDER',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'sanad-placeholder',
    storageBucket: 'sanad-placeholder.appspot.com',
    authDomain: 'sanad-placeholder.firebaseapp.com',
  );
}
