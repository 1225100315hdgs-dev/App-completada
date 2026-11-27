/// Configuración que llega por variables de entorno en tiempo de compilación:
///
///   flutter run --dart-define-from-file=env.json
///
/// (ver `env.example.json`). Nunca se pone aquí la clave `service_role`:
/// la app solo usa la clave pública (publishable/anon), y la seguridad real
/// la aplican las políticas RLS de la base de datos.
class ConfigApp {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Clave pública del proyecto (sb_publishable_... o la anon key antigua).
  static const String supabaseClavePublica = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  /// URL a la que regresa el enlace de "recuperar contraseña" (deep link o web).
  static const String supabaseRedirectUrl = String.fromEnvironment('SUPABASE_REDIRECT_URL');

  /// "local" fuerza el modo sin servidor aunque haya claves (útil para demostraciones).
  static const String modo = String.fromEnvironment('MEDIHORA_MODO', defaultValue: 'auto');

  static bool get supabaseConfigurado =>
      modo != 'local' && supabaseUrl.isNotEmpty && supabaseClavePublica.isNotEmpty;

  /// Evita que alguien compile la app con la clave secreta por error.
  static bool get claveInsegura =>
      supabaseClavePublica.startsWith('sb_secret_') ||
      supabaseClavePublica.contains('service_role');
}

/// Firebase Cloud Messaging (push). Si falta algún dato, la app funciona sin push
/// (los recordatorios locales y el centro de notificaciones siguen activos).
/// Los valores salen de la consola de Firebase → Configuración del proyecto → Tus apps.
class ConfigFirebase {
  static const String projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');

  static const String androidApiKey = String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
  static const String androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');

  static const String iosApiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const String iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const String iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  static const String webApiKey = String.fromEnvironment('FIREBASE_WEB_API_KEY');
  static const String webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const String webAuthDomain = String.fromEnvironment('FIREBASE_WEB_AUTH_DOMAIN');

  /// Clave pública VAPID para Web Push (Cloud Messaging → Certificados push web).
  static const String vapidKey = String.fromEnvironment('FIREBASE_VAPID_KEY');
}
