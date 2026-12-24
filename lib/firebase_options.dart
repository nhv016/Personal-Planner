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
    apiKey: 'AIzaSyDl03ZkQE5E67sHcWBm0VgY_vNc4ctrDEE',
    appId: '1:995936134247:web:45b41fba7f98d4907a20c2',
    messagingSenderId: '995936134247',
    projectId: 'planningapp-2e4f5',
    authDomain: 'planningapp-2e4f5.firebaseapp.com',
    storageBucket: 'planningapp-2e4f5.firebasestorage.app',
    measurementId: 'G-D2F65RDB79',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBNDvObgV5V0b_pQ4PsGxKUe0eipySMjl8',
    appId: '1:995936134247:android:8c29aa357683e2e87a20c2',
    messagingSenderId: '995936134247',
    projectId: 'planningapp-2e4f5',
    storageBucket: 'planningapp-2e4f5.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBDpj3G9N7AYLriLV9AeUyzMcjsH6JJyJ0',
    appId: '1:995936134247:ios:415108694d1c6b6e7a20c2',
    messagingSenderId: '995936134247',
    projectId: 'planningapp-2e4f5',
    storageBucket: 'planningapp-2e4f5.firebasestorage.app',
    iosBundleId: 'com.example.appplanning',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBDpj3G9N7AYLriLV9AeUyzMcjsH6JJyJ0',
    appId: '1:995936134247:ios:415108694d1c6b6e7a20c2',
    messagingSenderId: '995936134247',
    projectId: 'planningapp-2e4f5',
    storageBucket: 'planningapp-2e4f5.firebasestorage.app',
    iosBundleId: 'com.example.appplanning',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDl03ZkQE5E67sHcWBm0VgY_vNc4ctrDEE',
    appId: '1:995936134247:web:ee24ece3c56d1a907a20c2',
    messagingSenderId: '995936134247',
    projectId: 'planningapp-2e4f5',
    authDomain: 'planningapp-2e4f5.firebaseapp.com',
    storageBucket: 'planningapp-2e4f5.firebasestorage.app',
    measurementId: 'G-67ZXPL2C8R',
  );

}