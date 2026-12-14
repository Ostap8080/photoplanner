import 'bootstrap.dart';
import 'core/app_config.dart';

Future<void> main() =>
    bootstrap(AppConfig.fromEnvironment(fallback: AppEnvironment.prod));
