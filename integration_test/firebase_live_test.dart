import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:aptabase_flutter/aptabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:photoshoot_planner/app.dart';
import 'package:photoshoot_planner/core/rest_auth.dart';
import 'package:photoshoot_planner/core/telemetry.dart';
import 'package:photoshoot_planner/firebase_options.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Live Firebase registration, login, profile, password and monitoring',
    (tester) async {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      await Aptabase.init(
        'A-EU-8905643451',
        const InitOptions(tickDuration: Duration(seconds: 2)),
      );
      await SentryFlutter.init((options) {
        options.dsn = 'https://7afce25b2ccc240de69f1ef82f97bcec@o4512325632983040.ingest.de.sentry.io/4512325655789648';
        options.environment = 'lab4';
        options.release = 'photoplanner@1.0.0+4';
        options.sendDefaultPii = false;
        options.tracesSampleRate = 1.0;
      });

      Telemetry.enabled = true;
      await Telemetry.testError();
      Telemetry.event('app_open');
      final repository = FirebaseRestAuthRepository(
        apiKey: DefaultFirebaseOptions.currentPlatform.apiKey,
      );
      final email =
          'photoplanner.lab4.${DateTime.now().millisecondsSinceEpoch}@example.com';
      final password = 'Lab4!${DateTime.now().microsecondsSinceEpoch}A';
      final nextPassword = '${password}New';
      final key = GlobalKey();
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      final dir = Directory('D:/code/pz/sem5/CPP/lab4/screenshots')
        ..createSync(recursive: true);
      Future<void> capture(String name) async {
        debugPrint('CAPTURE $name');
        await tester.pump();
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      }

      Future<void> waitFor(bool Function() condition) async {
        for (var i = 0; i < 120; i++) {
          await tester.pump(const Duration(milliseconds: 250));
          if (condition()) return;
        }
        await capture('failure-current');
        File('D:/code/pz/sem5/CPP/lab4/failure-state.txt').writeAsStringSync(
          'initializing: ${repository.initializing} user: ${repository.user?.email ?? 'none'} native: ${repository.user?.email ?? 'none'} tree: ${WidgetsBinding.instance.rootElement?.toStringDeep() ?? 'none'}',
        );
        fail('Timed out waiting for server/UI response');
      }

      Future<void> tap(String label) async {
        debugPrint('ACTION $label');
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pump();
      }

      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: PhotoPlannerApp(repository: repository),
        ),
      );
      await waitFor(() => !repository.initializing);
      await repository.signOut();
      await waitFor(() => find.text('Вхід у систему').evaluate().isNotEmpty);
      await tester.pumpAndSettle();
      await capture('01-login-live');
      await tap('Створити новий акаунт');
      await tester.pumpAndSettle();
      await tap('Зареєструватися');
      await tester.pumpAndSettle();
      await capture('02-register-validation-live');
      await tester.enterText(find.byType(TextFormField).at(0), 'Остап Дубей');
      await tester.enterText(find.byType(TextFormField).at(1), email);
      await tester.enterText(find.byType(TextFormField).at(2), password);
      await tester.enterText(find.byType(TextFormField).at(3), password);
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tap('Зареєструватися');
      await waitFor(() => find.text('Найближча подія').evaluate().isNotEmpty);
      await tester.pumpAndSettle();
      expect(repository.user?.email, email);
      await capture('03-home-live');
      await tap('Профіль');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('profile-name')),
        'Остап Дубей Фото',
      );
      await tap('Зберегти зміни');
      await waitFor(
        () => find.text('Профіль збережено.').evaluate().isNotEmpty,
      );
      expect(repository.user!.name, 'Остап Дубей Фото');
      await tester.pumpAndSettle();
      await capture('04-profile-saved-live');
      await tester.enterText(
        find.byKey(const Key('profile-current-password')),
        'WrongPassword123!',
      );
      await tester.enterText(
        find.byKey(const Key('profile-new-password')),
        nextPassword,
      );
      await tester.enterText(
        find.byKey(const Key('profile-password-confirmation')),
        nextPassword,
      );
      await tap('Оновити пароль');
      await waitFor(
        () => find
            .textContaining('Перевірте email і пароль.')
            .evaluate()
            .isNotEmpty,
      );
      await tester.pumpAndSettle();
      await capture('05-password-error-live');
      await tester.enterText(
        find.byKey(const Key('profile-current-password')),
        password,
      );
      await tap('Оновити пароль');
      await waitFor(
        () => find.text('Пароль успішно оновлено.').evaluate().isNotEmpty,
      );
      await tester.pumpAndSettle();
      await tap('Перевірка моніторингу');
      await tester.pumpAndSettle();
      await tap('Надіслати тестову помилку');
      await waitFor(
        () => find
            .text('Тестову помилку зареєстровано у сервісі моніторингу.')
            .evaluate()
            .isNotEmpty,
      );
      await tester.pumpAndSettle();
      await capture('06-error-reported-live');
      await tester.tap(find.byTooltip('Вийти'));
      await tester.pumpAndSettle();
      await waitFor(() => find.text('Вхід у систему').evaluate().isNotEmpty);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), email);
      await tester.enterText(find.byType(TextFormField).at(1), password);
      await tap('Увійти');
      await waitFor(
        () => find
            .textContaining('Перевірте email і пароль.')
            .evaluate()
            .isNotEmpty,
      );
      await tester.pumpAndSettle();
      await capture('07-login-error-live');
      // Windows' native input echo can restore the previous synthetic value.
      // Set this field's controller explicitly for the second credential attempt.
      final loginPassword = tester
          .widget<TextFormField>(find.byType(TextFormField).at(1))
          .controller!;
      loginPassword.value = TextEditingValue(
        text: nextPassword,
        selection: TextSelection.collapsed(offset: nextPassword.length),
      );
      await tester.pumpAndSettle();
      expect(loginPassword.text, nextPassword);
      await tap('Увійти');
      await waitFor(() => find.text('Найближча подія').evaluate().isNotEmpty);
      expect(repository.user?.email, email);
      final restored = FirebaseRestAuthRepository(
        apiKey: DefaultFirebaseOptions.currentPlatform.apiKey,
      );
      await waitFor(() => !restored.initializing);
      expect(restored.user?.email, email);
      restored.dispose();
      await tester.tap(find.byTooltip('Вийти'));
      await tester.pumpAndSettle();
      await waitFor(() => find.text('Вхід у систему').evaluate().isNotEmpty);
      await tester.pumpAndSettle();
      await tap('Забули пароль?');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), email);
      await tap('Надіслати інструкцію');
      await waitFor(
        () => find
            .textContaining('Якщо обліковий запис існує')
            .evaluate()
            .isNotEmpty,
      );
      await tester.pumpAndSettle();
      await capture('08-reset-success-live');
      File('D:/code/pz/sem5/CPP/lab4/live-test-result.json').writeAsStringSync(
        jsonEncode({
          'email': email,
          'registration': true,
          'profileSaved': true,
          'passwordChanged': true,
          'oldPasswordRejected': true,
          'newPasswordAccepted': true,
          'sessionRepositoryRestored': true,
          'passwordResetRequestAccepted': true,
          'sentryTestErrorSent': true,
          'testedAt': DateTime.now().toIso8601String(),
        }),
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpWidget(const SizedBox.shrink());
      repository.dispose();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    },
  );
}
