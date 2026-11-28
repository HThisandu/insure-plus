import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../supabase_config.dart';

class SupabaseAppService {
  SupabaseAppService._();

  static const String _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static String get _url =>
      _envUrl.isNotEmpty ? _envUrl : SupabaseConfig.supabaseUrl;

  static String get _publishableKey =>
      _envKey.isNotEmpty ? _envKey : SupabaseConfig.supabasePublishableKey;

  static bool _initialized = false;

  static bool get isConfigured =>
      _url.startsWith('https://') && _publishableKey.isNotEmpty;

  static bool get isInitialized => _initialized;

  static Future<void> initialize() async {
    if (_initialized) return;

    if (!isConfigured) {
      debugPrint('Supabase is not configured.');
      return;
    }

    try {
      await Supabase.initialize(
        url: _url,
        publishableKey: _publishableKey,
        accessToken: () async {
          final user = FirebaseAuth.instance.currentUser;
          if (user == null) return null;
          return user.getIdToken();
        },
      );
    } catch (error) {
      // Safe guard when Hot Restart re-runs main() while Supabase is already active
      debugPrint('Supabase already initialized or skipped: $error');
    }

    _initialized = true;
  }

  static SupabaseClient get client => Supabase.instance.client;
}
