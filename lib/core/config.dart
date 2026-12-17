import 'dart:convert';

/// Build-time configuration for the cloud workspace.
///
/// Values are injected with `--dart-define` (or a gitignored
/// `--dart-define-from-file=dart_defines.local.json`) so no credential ever
/// lives in source control. Supabase is the authoritative backend for auth and
/// persistent data.
///
/// Validation is pure so it can be unit-tested with explicit values: the app
/// only initializes Supabase when [isCloudConfigured] is true, and every
/// user-facing failure names the exact problem.
class VxConfig {
  VxConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Local development file (gitignored). It is read by Flutter's
  /// `--dart-define-from-file` flag, not by the app at runtime.
  static const String localDefinesFile = 'dart_defines.local.json';

  /// Returns every configuration problem for the supplied (or build-time)
  /// values. An empty list means the app may initialize Supabase.
  static List<String> issues({String? url, String? key}) {
    final problems = <String>[];
    final rawUrl = (url ?? supabaseUrl).trim();
    final rawKey = (key ?? supabaseAnonKey).trim();

    if (rawUrl.isEmpty) {
      problems.add('SUPABASE_URL is missing.');
    } else if (!_isValidUrl(rawUrl)) {
      problems.add(
        'SUPABASE_URL must be the project URL, https://<ref>.supabase.co.',
      );
    }

    if (rawKey.isEmpty) {
      problems.add('SUPABASE_ANON_KEY is missing.');
    } else if (isSecretKey(rawKey)) {
      problems.add(
        'SUPABASE_ANON_KEY looks like a secret/service_role key. Use the '
        'publishable (or legacy anon) key only; secret keys must never ship in '
        'the client.',
      );
    } else if (!_isPublishableKey(rawKey)) {
      problems.add(
        'SUPABASE_ANON_KEY is not a publishable (sb_publishable_) or legacy '
        'anon (eyJ...) key.',
      );
    }

    return problems;
  }

  static bool get isCloudConfigured => _buildTimeIssues.isEmpty;

  /// Validation never changes at runtime, so the build-time result is cached
  /// instead of re-parsing a legacy JWT on every widget rebuild.
  static List<String>? _cachedIssues;
  static List<String> get _buildTimeIssues => _cachedIssues ??= issues();

  static String get workspaceLabel =>
      isCloudConfigured ? 'Supabase connected' : 'Supabase setup required';

  static String get configErrorMessage {
    final problems = _buildTimeIssues;
    if (problems.isEmpty) {
      return 'Supabase is configured.';
    }
    return 'Supabase is not configured. ${problems.join(' ')} Set the values '
        'locally with --dart-define-from-file=$localDefinesFile (gitignored) '
        'or --dart-define, then restart the app.';
  }

  /// True only for a Supabase project URL. Local Supabase (`localhost` /
  /// `127.0.0.1`) may use plain HTTP; every remote project must use HTTPS.
  static bool _isValidUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return false;
    if (uri.path.isNotEmpty && uri.path != '/') return false;
    final isLocal = uri.host == 'localhost' || uri.host == '127.0.0.1';
    if (isLocal) return uri.scheme == 'http' || uri.scheme == 'https';
    return uri.scheme == 'https' && uri.host.endsWith('.supabase.co');
  }

  /// Detects a service-role/secret key so it is refused before any request.
  static bool isSecretKey(String key) {
    final trimmed = key.trim();
    if (trimmed.startsWith('sb_secret_')) return true;
    return _jwtPayload(trimmed)?['role'] == 'service_role';
  }

  static bool _isPublishableKey(String key) {
    if (key.startsWith('sb_publishable_')) return key.length >= 20;
    if (!key.startsWith('eyJ')) return false;
    final parts = key.split('.');
    return parts.length == 3 && _jwtPayload(key) != null;
  }

  static Map<String, dynamic>? _jwtPayload(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final decoded =
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final payload = jsonDecode(decoded);
      return payload is Map<String, dynamic> ? payload : null;
    } catch (_) {
      return null;
    }
  }
}
