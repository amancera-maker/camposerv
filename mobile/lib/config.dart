/// Configuración de la app, leída en tiempo de compilación con
/// `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
class AppConfig {
  AppConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Bucket de Supabase Storage para las fotos de evidencia.
  static const String evidenciasBucket = 'evidencias';

  /// Radio de geocerca por defecto (metros) si la planta no define uno.
  static const int geocercaDefaultMetros = 150;

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
