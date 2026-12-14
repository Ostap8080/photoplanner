import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:aptabase_flutter/aptabase_flutter.dart';

import 'auth.dart';

class Telemetry {
  static bool enabled = false;
  static bool loggingEnabled = false;
  static void event(String name) {
    if (loggingEnabled) {
      debugPrint('[DEV][telemetry] $name (enabled=$enabled)');
    }
    if (!enabled) return;
    unawaited(_event(name));
  }

  static Future<void> _event(String name) async {
    try {
      if (kIsWeb) await FirebaseAnalytics.instance.logEvent(name: name);
      await Aptabase.instance.trackEvent(name);
      // Windows: sampled transactions provide counts, durations and releases
      // in Sentry Insights. No names, emails, passwords or tokens are sent.
      final transaction = Sentry.startTransaction(name, 'ui.action');
      transaction.status = const SpanStatus.ok();
      await transaction.finish();
      Sentry.addBreadcrumb(Breadcrumb(message: name, category: 'ui.action'));
    } catch (_) {
      /* Monitoring must never interrupt an authentication action. */
    }
  }

  static Future<void> testError() async {
    if (!enabled) {
      throw const AuthFailure(
        'Моніторинг вимкнено для поточного середовища (DEV).',
      );
    }
    try {
      throw StateError('PhotoPlanner Lab7 controlled test error');
    } catch (error, stack) {
      final id = await Sentry.captureException(error, stackTrace: stack);
      if (id == const SentryId.empty()) {
        throw StateError('Error was not accepted by monitoring');
      }
    }
  }
}

class AnalyticsObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final name = route.settings.name;
    if (name != null) {
      Telemetry.event(
        'screen_${name.replaceAll('/', '').isEmpty ? 'root' : name.replaceAll('/', '').replaceAll('-', '_')}',
      );
    }
  }
}
