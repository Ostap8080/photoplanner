import 'package:flutter/foundation.dart';

enum AppEnvironment {
  dev('dev', 'DEV'),
  prod('prod', 'PROD');

  const AppEnvironment(this.name, this.label);
  final String name;
  final String label;

  static AppEnvironment parse(String raw) => switch (raw.trim().toLowerCase()) {
    'dev' || 'development' => AppEnvironment.dev,
    _ => AppEnvironment.prod,
  };
}

class AppConfig {
  const AppConfig({
    required this.environment,
    required this.appName,
    required this.enableLogging,
    required this.enableTelemetry,
    required this.showEnvBanner,
    required this.firestoreHost,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
  });

  final AppEnvironment environment;
  final String appName;
  final bool enableLogging;
  final bool enableTelemetry;
  final bool showEnvBanner;
  final String firestoreHost;
  final String supabaseUrl;
  final String supabasePublishableKey;

  bool get isDev => environment == AppEnvironment.dev;
  bool get isProd => environment == AppEnvironment.prod;

  static const _definedEnv = String.fromEnvironment('APP_ENV');
  static const _definedAppName = String.fromEnvironment('APP_NAME');
  static const _hasLogging = bool.hasEnvironment('ENABLE_LOGGING');
  static const _definedLogging = bool.fromEnvironment('ENABLE_LOGGING');
  static const _hasTelemetry = bool.hasEnvironment('ENABLE_TELEMETRY');
  static const _definedTelemetry = bool.fromEnvironment('ENABLE_TELEMETRY');
  static const _hasBanner = bool.hasEnvironment('SHOW_ENV_BANNER');
  static const _definedBanner = bool.fromEnvironment('SHOW_ENV_BANNER');
  static const _definedFirestoreHost = String.fromEnvironment(
    'FIRESTORE_HOST',
    defaultValue: 'firestore.googleapis.com',
  );
  static const _definedSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://imtlmxvdcoxagfzqwpir.supabase.co',
  );
  static const _definedSupabaseKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_NDjiJVqjLUk4zb9MJG5Ctw_TR3otjTm',
  );

  factory AppConfig.dev() => const AppConfig(
    environment: AppEnvironment.dev,
    appName: 'PhotoPlanner (DEV)',
    enableLogging: true,
    enableTelemetry: false,
    showEnvBanner: true,
    firestoreHost: 'firestore.googleapis.com',
    supabaseUrl: 'https://imtlmxvdcoxagfzqwpir.supabase.co',
    supabasePublishableKey: 'sb_publishable_NDjiJVqjLUk4zb9MJG5Ctw_TR3otjTm',
  );

  factory AppConfig.prod() => const AppConfig(
    environment: AppEnvironment.prod,
    appName: 'PhotoPlanner',
    enableLogging: false,
    enableTelemetry: true,
    showEnvBanner: false,
    firestoreHost: 'firestore.googleapis.com',
    supabaseUrl: 'https://imtlmxvdcoxagfzqwpir.supabase.co',
    supabasePublishableKey: 'sb_publishable_NDjiJVqjLUk4zb9MJG5Ctw_TR3otjTm',
  );

  factory AppConfig.fromEnvironment({
    AppEnvironment fallback = AppEnvironment.prod,
  }) {
    final env = _definedEnv.isEmpty
        ? fallback
        : AppEnvironment.parse(_definedEnv);
    final defaults = env == AppEnvironment.dev
        ? AppConfig.dev()
        : AppConfig.prod();
    return AppConfig(
      environment: env,
      appName: _definedAppName.isEmpty ? defaults.appName : _definedAppName,
      enableLogging: _hasLogging ? _definedLogging : defaults.enableLogging,
      enableTelemetry: _hasTelemetry
          ? _definedTelemetry
          : defaults.enableTelemetry,
      showEnvBanner: _hasBanner ? _definedBanner : defaults.showEnvBanner,
      firestoreHost: _definedFirestoreHost.isEmpty
          ? defaults.firestoreHost
          : _definedFirestoreHost,
      supabaseUrl: _definedSupabaseUrl.isEmpty
          ? defaults.supabaseUrl
          : _definedSupabaseUrl,
      supabasePublishableKey: _definedSupabaseKey.isEmpty
          ? defaults.supabasePublishableKey
          : _definedSupabaseKey,
    );
  }

  void log(String message) {
    if (enableLogging) {
      debugPrint('[${environment.label}] $message');
    }
  }
}
