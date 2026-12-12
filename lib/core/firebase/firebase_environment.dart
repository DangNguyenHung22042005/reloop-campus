import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

class FirebaseEnvironment {
  static const _mode = String.fromEnvironment(
    'FIREBASE_ENV',
    defaultValue: 'cloud',
  );
  static const _emulatorHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: '10.0.2.2',
  );
  static const _emulatorOptions = FirebaseOptions(
    apiKey: 'demo-reloop-campus-api-key',
    appId: '1:1234567890:android:0000000000000000',
    messagingSenderId: '1234567890',
    projectId: 'demo-reloop-campus',
    storageBucket: 'demo-reloop-campus.appspot.com',
  );

  static Future<void> initialize() async {
    switch (_mode) {
      case 'cloud':
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.android,
        );
      case 'emulator':
        if (!kDebugMode ||
            kIsWeb ||
            defaultTargetPlatform != TargetPlatform.android) {
          throw StateError(
            'Firebase Emulator requires an Android debug build.',
          );
        }
        if (_emulatorHost.trim().isEmpty) {
          throw StateError('FIREBASE_EMULATOR_HOST cannot be empty.');
        }
        final app = await Firebase.initializeApp(options: _emulatorOptions);
        if (app.options.projectId != _emulatorOptions.projectId) {
          throw StateError('Firebase Emulator requires the demo project.');
        }
        final firestore = FirebaseFirestore.instance;
        firestore.settings = const Settings(persistenceEnabled: false);
        firestore.useFirestoreEmulator(
          _emulatorHost,
          8080,
          automaticHostMapping: false,
        );
        await FirebaseAuth.instance.useAuthEmulator(
          _emulatorHost,
          9099,
          automaticHostMapping: false,
        );
        await FirebaseStorage.instance.useStorageEmulator(
          _emulatorHost,
          9199,
          automaticHostMapping: false,
        );
      default:
        throw StateError('Unknown FIREBASE_ENV: $_mode');
    }
  }
}
