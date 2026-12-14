import 'package:aptabase_flutter/aptabase_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'core/app_config.dart';
import 'core/auth.dart';
import 'core/cloud_config.dart';
import 'core/rest_auth.dart';
import 'core/telemetry.dart';
import 'firebase_options.dart';
import 'screens/planner/planner_repository.dart';

Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();
  config.log(
    'Launching ${config.appName} '
    '(env=${config.environment.name}, telemetry=${config.enableTelemetry}, '
    'firestore=${config.firestoreHost})',
  );
  if (config.enableTelemetry) {
    await Aptabase.init('A-EU-8905643451');
  }
  await SentryFlutter.init(
    (options) {
      options.dsn = config.enableTelemetry
          ? const String.fromEnvironment(
              'SENTRY_DSN',
              defaultValue:
                  'https://7afce25b2ccc240de69f1ef82f97bcec@o4512325632983040.ingest.de.sentry.io/4512325655789648',
            )
          : '';
      options.environment = config.environment.name;
      options.release = 'photoplanner@1.0.0+7';
      options.tracesSampleRate = config.isDev ? 0.0 : 1.0;
      options.sendDefaultPii = false;
      options.attachScreenshot = false;
    },
    appRunner: () async {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        Telemetry.enabled = config.enableTelemetry;
        Telemetry.loggingEnabled = config.enableLogging;
        Telemetry.event('app_open');
        runApp(
          PhotoPlannerApp(
            config: config,
            plannerFactory: (auth, uid) => FirestorePlannerRepository(
              projectId: CloudConfig.projectId,
              uid: uid,
              token: auth.idToken,
              host: config.firestoreHost,
              log: config.log,
            ),
            repository:
                !kIsWeb && defaultTargetPlatform == TargetPlatform.windows
                ? FirebaseRestAuthRepository(
                    apiKey: DefaultFirebaseOptions.currentPlatform.apiKey,
                  )
                : FirebaseAuthRepository(FirebaseAuth.instance),
          ),
        );
      } catch (error, stack) {
        if (config.enableTelemetry) {
          await Sentry.captureException(error, stackTrace: stack);
        }
        config.log('Firebase initialization error: $error');
        runApp(
          MaterialApp(
            title: config.appName,
            home: const Scaffold(
              body: Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Не вдалося підключити Firebase. Перевірте інтернет і перезапустіть застосунок.',
                  ),
                ),
              ),
            ),
          ),
        );
      }
    },
  );
}
