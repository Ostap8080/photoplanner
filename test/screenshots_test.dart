import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photoshoot_planner/app.dart';

import 'fake_auth.dart';

void main() {
  final outputPath = Platform.environment['PHOTOPLANNER_LEGACY_SCREENSHOTS'];
  testWidgets('Capture implemented screens', (tester) async {
    final font = FontLoader('Segoe UI');
    font.addFont(
      Future.value(
        ByteData.sublistView(
          File('C:/Windows/Fonts/segoeui.ttf').readAsBytesSync(),
        ),
      ),
    );
    await font.load();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(
      Future.value(
        ByteData.sublistView(
          File(
            'C:/flutter/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ).readAsBytesSync(),
        ),
      ),
    );
    await icons.load();
    tester.view.physicalSize = const Size(1440, 1450);
    tester.view.devicePixelRatio = 1;
    await tester.binding.setSurfaceSize(const Size(1440, 1450));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey();
    final auth = FakeAuthRepository();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: PhotoPlannerApp(repository: auth),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory(outputPath!)..createSync(recursive: true);
        File('${dir.path}/$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await capture('01-login');
    await tester.tap(find.text('Створити новий акаунт'));
    await tester.pumpAndSettle();
    await capture('02-register');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Забули пароль?'));
    await tester.pumpAndSettle();
    await capture('03-reset-password');
    await tester.tap(find.text('Повернутися до входу'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'photo@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Correct123!');
    await tester.tap(find.text('Увійти'));
    await tester.pumpAndSettle();
    await capture('04-home');
    await tester.tap(find.text('Профіль'));
    await tester.pumpAndSettle();
    await capture('05-profile');
    final root = Directory('lib');
    final lines = <String>['photoshoot_planner/'];
    void walk(Directory dir, String indent) {
      final entries = dir.listSync().toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      for (final entry in entries) {
        final name = entry.path.replaceAll('\\', '/').split('/').last;
        lines.add('$indent|-- $name${entry is Directory ? '/' : ''}');
        if (entry is Directory) walk(entry, '$indent|   ');
      }
    }

    lines.add('|-- lib/');
    walk(root, '|   ');
    lines.addAll([
      '|-- assets/images/image.png',
      '|-- test/widget_test.dart',
      '|-- test/screenshots_test.dart',
      '|-- pubspec.yaml',
      '|-- README.md',
      '|-- android/  ios/  web/  windows/  linux/  macos/',
    ]);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(scaffoldBackgroundColor: Colors.white),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PhotoPlanner — структура пакетів',
                  style: TextStyle(fontFamily: 'Segoe UI', fontSize: 28),
                ),
                const SizedBox(height: 24),
                Text(
                  lines.join('\n'),
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 20,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(scaffoldBackgroundColor: Colors.white),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PhotoPlanner — структура пакетів',
                    style: TextStyle(fontFamily: 'Segoe UI', fontSize: 28),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    lines.join('\n'),
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 20,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await capture('06-project-structure');
    expect(tester.takeException(), isNull);
  }, skip: outputPath == null);
}
