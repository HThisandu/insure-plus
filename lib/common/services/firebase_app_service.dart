import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

class FirebaseAppService {
  FirebaseAppService._();

  static const String currentAppName = '[DEFAULT]';

  static FirebaseApp get currentApp => Firebase.app();

  static Future<void> initialize() async {
    if (Firebase.apps.isNotEmpty) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (error) {
      debugPrint('Firebase already initialized: $error');
    }
  }
}
