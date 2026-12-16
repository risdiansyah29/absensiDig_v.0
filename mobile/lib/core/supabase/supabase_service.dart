import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';

/// Wrapper inisialisasi dan akses klien Supabase untuk aplikasi mobile.
class SupabaseService {
  SupabaseService._();

  static bool _initialized = false;
  static String _initError = Env.configError;

  static bool get isReady => _initialized && _initError.isEmpty;
  static String get initError => _initError;

  static Future<void> initialize() async {
    final cfgError = Env.configError;
    if (cfgError.isNotEmpty) {
      _initialized = false;
      _initError = cfgError;
      return;
    }

    try {
      await Supabase.initialize(
        url: Env.supabaseUrl,
        publishableKey: Env.supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
      );
      _initialized = true;
      _initError = '';
    } catch (err) {
      _initialized = false;
      _initError = 'Gagal menginisialisasi Supabase: $err';
    }
  }

  static SupabaseClient? get maybeClient {
    if (!isReady) return null;
    return Supabase.instance.client;
  }

  static SupabaseClient requireClient() {
    final client = maybeClient;
    if (client == null) {
      throw StateError(
        _initError.isNotEmpty
            ? _initError
            : 'Klien Supabase belum siap. Periksa konfigurasi environment.',
      );
    }
    return client;
  }
}
