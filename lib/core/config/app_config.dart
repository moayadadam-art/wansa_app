class AppConfig {
  static const String appName = 'ونسة';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  static void validate() {
    if (!isSupabaseConfigured) {
      throw StateError(
        'مفاتيح Supabase غير مضافة. تأكد من تمرير '
        '--dart-define=SUPABASE_URL=... '
        'و --dart-define=SUPABASE_PUBLISHABLE_KEY=...',
      );
    }
  }
}
