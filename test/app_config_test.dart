import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photoshoot_planner/app.dart';
import 'package:photoshoot_planner/core/app_config.dart';

import 'fake_auth.dart';

void main() {
  test('AppConfig.dev and AppConfig.prod define distinct environment settings', () {
    final dev = AppConfig.dev();
    final prod = AppConfig.prod();

    expect(dev.environment, AppEnvironment.dev);
    expect(prod.environment, AppEnvironment.prod);
    expect(dev.isDev, isTrue);
    expect(prod.isProd, isTrue);

    expect(dev.appName, 'PhotoPlanner (DEV)');
    expect(prod.appName, 'PhotoPlanner');
    expect(dev.appName, isNot(prod.appName));

    expect(dev.enableLogging, isTrue);
    expect(prod.enableLogging, isFalse);
    expect(dev.enableTelemetry, isFalse);
    expect(prod.enableTelemetry, isTrue);
    expect(dev.showEnvBanner, isTrue);
    expect(prod.showEnvBanner, isFalse);

    expect(dev.firestoreHost, prod.firestoreHost);
    expect(dev.supabaseUrl, prod.supabaseUrl);
  });

  test('AppEnvironment.parse maps dev/development and defaults to prod', () {
    expect(AppEnvironment.parse('dev'), AppEnvironment.dev);
    expect(AppEnvironment.parse('DEVELOPMENT'), AppEnvironment.dev);
    expect(AppEnvironment.parse('prod'), AppEnvironment.prod);
    expect(AppEnvironment.parse(''), AppEnvironment.prod);
  });

  test('AppConfig.fromEnvironment respects --dart-define values', () {
    const expectedEnv = String.fromEnvironment('APP_ENV');
    final config = AppConfig.fromEnvironment();
    if (expectedEnv == 'dev') {
      expect(config.isDev, isTrue);
      expect(config.enableLogging, isTrue);
      expect(config.enableTelemetry, isFalse);
      expect(config.showEnvBanner, isTrue);
    } else {
      expect(config.isProd, isTrue);
      expect(config.enableLogging, isFalse);
      expect(config.enableTelemetry, isTrue);
      expect(config.showEnvBanner, isFalse);
    }
  });

  testWidgets('DEV and PROD configurations render distinct UI indicators', (
    tester,
  ) async {
    final screenshotDir = Platform.environment['PHOTOPLANNER_LAB7_SCREENSHOTS'];
    if (screenshotDir != null) {
      final systemFont = File(
        '${Platform.environment['WINDIR'] ?? 'C:/Windows'}/Fonts/segoeui.ttf',
      );
      if (Platform.isWindows && systemFont.existsSync()) {
        final font = FontLoader('Segoe UI');
        font.addFont(
          Future.value(ByteData.sublistView(systemFont.readAsBytesSync())),
        );
        await font.load();
      }
      final iconsFile = File(
        'C:/flutter/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      );
      if (iconsFile.existsSync()) {
        final icons = FontLoader('MaterialIcons');
        icons.addFont(
          Future.value(ByteData.sublistView(iconsFile.readAsBytesSync())),
        );
        await icons.load();
      }
    }

    tester.view.physicalSize = const Size(1100, 720);
    tester.view.devicePixelRatio = 1;
    await tester.binding.setSurfaceSize(const Size(1100, 720));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final key = GlobalKey();
    Future<void> capture(String name) async {
      if (screenshotDir == null) return;
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory(screenshotDir)..createSync(recursive: true);
        File(
          '${dir.path}/$name.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    // 1. DEV configuration
    final devAuth = FakeAuthRepository();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: PhotoPlannerApp(repository: devAuth, config: AppConfig.dev()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Banner), findsOneWidget);
    expect(find.byKey(const Key('env-badge-auth')), findsOneWidget);
    expect(find.text('DEV · PhotoPlanner (DEV)'), findsOneWidget);
    await capture('01-dev-login');

    await devAuth.signIn(email: 'photo@example.com', password: 'Correct123!');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('env-badge-sidebar')), findsOneWidget);
    await capture('02-dev-home');

    await tester.tap(find.text('Профіль'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-environment-card')), findsOneWidget);
    expect(find.text('Назва: PhotoPlanner (DEV)'), findsOneWidget);
    expect(find.text('Логування: Увімкнено'), findsOneWidget);
    expect(find.text('Телеметрія: Вимкнено'), findsOneWidget);
    await capture('03-dev-profile');

    // 2. PROD configuration
    final prodAuth = FakeAuthRepository();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: PhotoPlannerApp(repository: prodAuth, config: AppConfig.prod()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Banner), findsNothing);
    expect(find.byKey(const Key('env-badge-auth')), findsNothing);
    await capture('04-prod-login');

    await prodAuth.signIn(email: 'photo@example.com', password: 'Correct123!');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('env-badge-sidebar')), findsNothing);
    expect(find.text('PhotoPlanner'), findsOneWidget);
    await capture('05-prod-home');

    await tester.tap(find.text('Профіль'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-environment-card')), findsOneWidget);
    expect(find.text('Логування: Вимкнено'), findsOneWidget);
    expect(find.text('Телеметрія: Увімкнено'), findsOneWidget);
    await capture('06-prod-profile');
  });
}
