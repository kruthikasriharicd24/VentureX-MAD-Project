/// Build-time configuration for the cloud workspace.
///
/// Values are injected with `--dart-define` so no credential ever lives in
/// source control. When they are absent the app runs a clearly labelled local
/// demo workspace — it never pretends that local writes reached Supabase.
class VxConfig {
  VxConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isCloudConfigured =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.trim().isNotEmpty;

  static String get workspaceLabel =>
      isCloudConfigured ? 'Cloud workspace' : 'Local demo workspace';
}
