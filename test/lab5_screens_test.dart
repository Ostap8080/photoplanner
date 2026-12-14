import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photoshoot_planner/app.dart';
import 'package:photoshoot_planner/screens/planner/shoot_card.dart';

import 'fake_auth.dart';

class _ScreenshotBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}

void main() {
  if (Platform.environment.containsKey('PHOTOPLANNER_SCREENSHOTS')) {
    _ScreenshotBinding();
  }
  testWidgets('Capture implemented screens', (tester) async {
    final screenshotDir = Platform.environment['PHOTOPLANNER_SCREENSHOTS'];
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
    if (screenshotDir != null) {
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
    }
    tester.view.physicalSize = const Size(1024, 680);
    tester.view.devicePixelRatio = 1;
    await tester.binding.setSurfaceSize(const Size(1024, 680));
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
      if (screenshotDir == null) return;
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory(screenshotDir)..createSync(recursive: true);
        File('${dir.path}/$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    Future<void> tap(String label) async {
      await tester.tap(find.text(label).hitTestable().last);
      await tester.pumpAndSettle();
    }

    await capture('11-login');
    await tap('Створити новий акаунт');
    await capture('12-register');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tap('Забули пароль?');
    await capture('13-reset');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    await auth.signIn(email: 'photo@example.com', password: 'Correct123!');
    await tester.pumpAndSettle();
    await capture('01-home');
    await tap('Всі фотосесії');
    await capture('02-shoots');
    await tester.tap(find.byTooltip('Редагувати').first);
    await tester.pumpAndSettle();
    expect(find.text('Редагування фотосесії'), findsOneWidget);
    expect(find.text('Деталі зйомки'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Мої зйомки'), findsOneWidget);

    await tester.tap(find.byTooltip('Видалити').first);
    await tester.pumpAndSettle();
    expect(find.text('Видалити фотосесію?'), findsOneWidget);
    expect(find.text('Деталі зйомки'), findsNothing);
    await capture('14-shoot-delete');
    await tap('Скасувати');
    expect(find.text('Мої зйомки'), findsOneWidget);
    await tap('Рекламна зйомка бренду');
    await capture('03-shoot-details');
    await tap('Редагувати');
    await capture('04-shoot-edit');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('Додати зйомку');
    await capture('05-shoot-new');
    await tap('Зберегти');
    expect(find.text('Заповніть поле'), findsWidgets);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Зйомка для перевірки');
    await tester.enterText(fields.at(1), 'Тестовий клієнт');
    await tester.enterText(fields.at(2), '2026-12-10');
    await tester.enterText(fields.at(3), '14:30');
    await tester.enterText(fields.at(4), 'Студія');
    Finder inputWithHint(String hint) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.hintText == hint,
    );
    await tester.enterText(inputWithHint('Додати члена команди…'), 'Марія');
    await tester.tap(find.byTooltip('Додати учасника'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Марія'), findsOneWidget);
    await tester.enterText(
      inputWithHint('Додати техніку чи реквізит…'),
      'Спалах',
    );
    await tap('Зберегти');
    await tap('Зйомка для перевірки');
    expect(find.text('Марія'), findsOneWidget);
    expect(find.text('Спалах'), findsOneWidget);
    await tap('Редагувати');
    expect(find.widgetWithText(InputChip, 'Марія'), findsOneWidget);
    final chip = tester.widget<InputChip>(
      find.widgetWithText(InputChip, 'Марія'),
    );
    chip.onDeleted!();
    await tester.pumpAndSettle();
    await tap('Зберегти');
    expect(find.text('Марія'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    final row = find.ancestor(
      of: find.text('Зйомка для перевірки'),
      matching: find.byType(ShootCard),
    );
    await tester.tap(
      find.descendant(of: row, matching: find.byTooltip('Видалити')),
    );
    await tester.pumpAndSettle();
    await tap('Видалити');
    expect(find.text('Зйомка для перевірки'), findsNothing);
    expect(find.text('Мої зйомки'), findsOneWidget);
    await tap('Клієнти та команда');
    await capture('06-contacts');
    await tap('Марія Коваль');
    await capture('07-contact-details');
    await tap('Редагувати');
    await capture('08-contact-edit');
    await tester.enterText(
      find.byType(TextFormField).first,
      'Марія Коваль (тест)',
    );
    await tap('Зберегти');
    expect(find.text('Марія Коваль (тест)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('Новий контакт');
    await capture('09-contact-new');
    await tester.enterText(
      find.byType(TextFormField).first,
      'Контакт для перевірки',
    );
    await tap('Зберегти');
    await tap('Контакт для перевірки');
    await tap('Видалити');
    await tap('Видалити');
    expect(find.text('Контакт для перевірки'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Studio North');
    await tester.pumpAndSettle();
    expect(find.text('Studio North'), findsWidgets);
    expect(find.text('Марія Коваль (тест)'), findsNothing);
    await tap('Профіль');
    await capture('10-profile');
    await tap('Оновити фото');
    await capture('15-photo');
    await tap('Скасувати');
    await tester.tap(find.byTooltip('Змінити email'));
    await tester.pumpAndSettle();
    await capture('16-email');
    await tap('Скасувати');
    expect(tester.takeException(), isNull);
  });
}
