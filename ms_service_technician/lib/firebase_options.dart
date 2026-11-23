import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Generated from google-services.json for project: ms-service-center
/// Client: com.msservice.ms_service_technician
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
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBY6lUxknoRKW3RUGOoSIlvPVIsImP7DL4',
    appId: '1:273341213840:web:951ec66fa5a85590ab3c15',
    messagingSenderId: '273341213840',
    projectId: 'ms-service-center',
    storageBucket: 'ms-service-center.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBY6lUxknoRKW3RUGOoSIlvPVIsImP7DL4',
    appId: '1:273341213840:android:ff19f556013e0f31ab3c15',
    messagingSenderId: '273341213840',
    projectId: 'ms-service-center',
    storageBucket: 'ms-service-center.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBY6lUxknoRKW3RUGOoSIlvPVIsImP7DL4',
    appId: '1:273341213840:ios:951ec66fa5a85590ab3c15',
    messagingSenderId: '273341213840',
    projectId: 'ms-service-center',
    storageBucket: 'ms-service-center.firebasestorage.app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBY6lUxknoRKW3RUGOoSIlvPVIsImP7DL4',
    appId: '1:273341213840:ios:951ec66fa5a85590ab3c15',
    messagingSenderId: '273341213840',
    projectId: 'ms-service-center',
    storageBucket: 'ms-service-center.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBY6lUxknoRKW3RUGOoSIlvPVIsImP7DL4',
    appId: '1:273341213840:web:951ec66fa5a85590ab3c15',
    messagingSenderId: '273341213840',
    projectId: 'ms-service-center',
    storageBucket: 'ms-service-center.firebasestorage.app',
  );
}
