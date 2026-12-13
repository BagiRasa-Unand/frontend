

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
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDRaECa7a_6O7B666jnI5jwllnWBUVXRYE',
    appId: '1:1021982420208:web:400c325bad6fe676faa635',
    messagingSenderId: '1021982420208',
    projectId: 'bagirasa-9b39a',
    authDomain: 'bagirasa-9b39a.firebaseapp.com',
    storageBucket: 'bagirasa-9b39a.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDKOI9-_WwXzn7__E1o0VgV4SW1hcym-RI',
    appId: '1:1021982420208:android:381a2081c1418c8bfaa635',
    messagingSenderId: '1021982420208',
    projectId: 'bagirasa-9b39a',
    storageBucket: 'bagirasa-9b39a.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD0y3dTQRLS30qXs_TO-zMjJ9wrBMZHIuc',
    appId: '1:1021982420208:ios:b0e697df79701beffaa635',
    messagingSenderId: '1021982420208',
    projectId: 'bagirasa-9b39a',
    storageBucket: 'bagirasa-9b39a.firebasestorage.app',
    iosBundleId: 'com.example.firstProject',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyD0y3dTQRLS30qXs_TO-zMjJ9wrBMZHIuc',
    appId: '1:1021982420208:ios:b0e697df79701beffaa635',
    messagingSenderId: '1021982420208',
    projectId: 'bagirasa-9b39a',
    storageBucket: 'bagirasa-9b39a.firebasestorage.app',
    iosBundleId: 'com.example.firstProject',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDRaECa7a_6O7B666jnI5jwllnWBUVXRYE',
    appId: '1:1021982420208:web:05b0f3a1337caf30faa635',
    messagingSenderId: '1021982420208',
    projectId: 'bagirasa-9b39a',
    authDomain: 'bagirasa-9b39a.firebaseapp.com',
    storageBucket: 'bagirasa-9b39a.firebasestorage.app',
  );
}
