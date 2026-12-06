import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase configuration for the `ringbak` project.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDR9FRp-Ynxnzaz8O7g1EtvwZhVJnja5lc',
    appId: '1:568148954079:web:0357f8459d10245212126a',
    messagingSenderId: '568148954079',
    projectId: 'ringbak',
    authDomain: 'ringbak.firebaseapp.com',
    databaseURL: 'https://ringbak-default-rtdb.europe-west1.firebasedatabase.app',
    storageBucket: 'ringbak.firebasestorage.app',
    measurementId: 'G-J949GNKT4J',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDoMu2L072V-gUVkVONENEaZrUTkDR4UAk',
    appId: '1:568148954079:android:fea758adfa19cac912126a',
    messagingSenderId: '568148954079',
    projectId: 'ringbak',
    databaseURL: 'https://ringbak-default-rtdb.europe-west1.firebasedatabase.app',
    storageBucket: 'ringbak.firebasestorage.app',
  );
}
