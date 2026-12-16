/// Konfigurasi environment Supabase untuk Flutter.
///
/// Jalankan dengan `--dart-define` atau `--dart-define-from-file`:
/// ```
/// flutter run --dart-define-from-file=.env
/// ```
/// Mendukung nama variabel `SUPABASE_URL`/`SUPABASE_ANON_KEY` maupun
/// `VITE_SUPABASE_URL`/`VITE_SUPABASE_ANON_KEY` (dari `.env` root web).
class Env {
  Env._();

  static const String _primaryUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _viteUrl = String.fromEnvironment('VITE_SUPABASE_URL');

  static const String _primaryKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String _viteKey = String.fromEnvironment('VITE_SUPABASE_ANON_KEY');

  static String get supabaseUrl {
    final raw = (_primaryUrl.isNotEmpty ? _primaryUrl : _viteUrl).trim();
    return raw
        .replaceAll(RegExp(r'/rest/v1/?$', caseSensitive: false), '')
        .replaceAll(RegExp(r'/+$'), '');
  }

  static String get supabaseAnonKey =>
      (_primaryKey.isNotEmpty ? _primaryKey : _viteKey).trim();

  static String get configError => validateConfig(supabaseUrl, supabaseAnonKey);

  static bool get isConfigured => configError.isEmpty;

  static String validateConfig(String url, String key) {
    if (url.isEmpty || key.isEmpty) {
      return 'SUPABASE_URL dan SUPABASE_ANON_KEY belum diberikan.\n'
          'Jalankan aplikasi dengan --dart-define-from-file=../.env atau --dart-define-from-file=.env.';
    }

    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasScheme ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return 'SUPABASE_URL tidak valid. Gunakan Project URL berawalan https:// (misal https://xxxx.supabase.co).';
    }

    final host = uri.host.toLowerCase();
    if (host.contains('sb_secret_') ||
        host.contains('sb_publishable_') ||
        host.contains('your-project-ref')) {
      return 'SUPABASE_URL masih berisi placeholder atau API key, bukan Project URL Supabase.';
    }

    if (key.startsWith('sb_secret_')) {
      return 'SUPABASE_ANON_KEY tidak boleh memakai Secret Key (sb_secret_...). '
          'Gunakan Publishable Key (sb_publishable_...) atau Anon Key (eyJ...).';
    }

    return '';
  }
}
