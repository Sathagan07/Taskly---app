// GENERATED TEMPLATE - Run `flutterfire configure` to populate with your Firebase project keys.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return android;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REPLACE_WITH_YOUR_ANDROID_API_KEY',
    appId: '1:123456789000:android:0000000000000000',
    messagingSenderId: '123456789000',
    projectId: 'taskly-app',
    storageBucket: 'taskly-app.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REPLACE_WITH_YOUR_IOS_API_KEY',
    appId: '1:123456789000:ios:0000000000000000',
    messagingSenderId: '123456789000',
    projectId: 'taskly-app',
    storageBucket: 'taskly-app.appspot.com',
    iosBundleId: 'com.taskly.app',
  );
}
