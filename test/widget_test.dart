import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photoshoot_planner/app.dart';
import 'package:photoshoot_planner/core/auth.dart';

import 'fake_auth.dart';

Future<void> setup(
  WidgetTester tester,
  FakeAuthRepository auth, [
  Size size = const Size(1280, 960),
]) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  await tester.binding.setSurfaceSize(size);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(PhotoPlannerApp(repository: auth));
  await tester.pumpAndSettle();
}

void main() {
  test('Windows credential errors and recent-login instructions', () {
    expect(
      authError(
        FirebaseAuthException(
          code: 'internal-error',
          message: 'INVALID_LOGIN_CREDENTIALS',
        ),
      ),
      contains('Перевірте email і пароль.'),
    );
    expect(
      authError(FirebaseAuthException(code: 'requires-recent-login')),
      contains('Потрібен повторний вхід'),
    );
  });
  test('Required values, email, password and HTTPS validation', () {
    expect(Validators.name('  '), isNotNull);
    expect(Validators.email('bad@'), isNotNull);
    expect(Validators.email('photo@example.com'), isNull);
    expect(Validators.password('short'), isNotNull);
    expect(Validators.photo('http://example.com/photo.jpg'), isNotNull);
    expect(Validators.photo('https://example.com/photo.jpg'), isNull);
    expect(
      Validators.photo('https://user:password@example.com/image'),
      isNotNull,
    );
  });
  testWidgets(
    'Invalid login never reaches repository; pending login blocks repeats',
    (tester) async {
      final auth = FakeAuthRepository();
      await setup(tester, auth);
      await tester.tap(find.text('Увійти'));
      await tester.pumpAndSettle();
      expect(auth.loginCalls, 0);
      expect(find.text('Введіть коректний email.'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'photo@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'Correct123!');
      auth.pendingLogin = Completer<void>();
      await tester.tap(find.text('Увійти'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(auth.loginCalls, 1);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      auth.pendingLogin!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Найближча подія'), findsOneWidget);
      await tester.tap(find.byTooltip('Вийти'));
      await tester.pumpAndSettle();
      expect(auth.user, isNull);
      expect(find.text('Вхід у систему'), findsOneWidget);
    },
  );
  testWidgets('Server failure is readable and reset requires valid email', (
    tester,
  ) async {
    final auth = FakeAuthRepository()
      ..nextError = const AuthFailure('Перевірте email і пароль.');
    await setup(tester, auth);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'photo@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Wrong123!');
    await tester.tap(find.text('Увійти'));
    await tester.pumpAndSettle();
    expect(find.text('Перевірте email і пароль.'), findsOneWidget);
    await tester.tap(find.text('Забули пароль?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Надіслати інструкцію'));
    await tester.pumpAndSettle();
    expect(auth.resetCalls, 0);
    await tester.enterText(find.byType(TextFormField), 'photo@example.com');
    await tester.tap(find.text('Надіслати інструкцію'));
    await tester.pumpAndSettle();
    expect(auth.resetCalls, 1);
    expect(find.textContaining('Якщо обліковий запис існує'), findsOneWidget);
  });
  testWidgets('Registration checks name, matching passwords and consent', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await setup(tester, auth);
    await tester.tap(find.text('Створити новий акаунт'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Остап Дубей');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'photo@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'Correct123!');
    await tester.enterText(find.byType(TextFormField).at(3), 'Different123!');
    await tester.ensureVisible(find.text('Зареєструватися'));
    await tester.tap(find.text('Зареєструватися'));
    await tester.pumpAndSettle();
    expect(find.text('Паролі не збігаються.'), findsOneWidget);
    expect(auth.user, isNull);
    await tester.enterText(find.byType(TextFormField).at(3), 'Correct123!');
    await tester.tap(find.byType(Checkbox));
    await tester.ensureVisible(find.text('Зареєструватися'));
    await tester.tap(find.text('Зареєструватися'));
    await tester.pumpAndSettle();
    expect(auth.user?.name, 'Остап Дубей');
    expect(find.text('Найближча подія'), findsOneWidget);
  });
  testWidgets('Narrow restored session, profile errors and logout', (
    tester,
  ) async {
    final auth = FakeAuthRepository()
      ..current = const AppUser(
        email: 'photo@example.com',
        name: 'Остап Дубей',
      );
    await setup(tester, auth, const Size(390, 844));
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Профіль'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile-current-password')), 'Wrong123!');
    await tester.enterText(find.byKey(const Key('profile-new-password')), 'Newpassword123!');
    await tester.enterText(find.byKey(const Key('profile-password-confirmation')), 'Newpassword123!');
    await tester.ensureVisible(find.text('Оновити пароль'));
    await tester.tap(find.text('Оновити пароль'));
    await tester.pumpAndSettle();
    expect(find.text('Неправильний поточний пароль.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Sidebar avatar follows the saved profile photo', (tester) async {
    final auth = FakeAuthRepository()
      ..current = const AppUser(
        email: 'photo@example.com',
        name: 'Остап Дубей',
      );
    await setup(tester, auth);
    final accountTile = find.ancestor(
      of: find.text('Фотограф'),
      matching: find.byType(ListTile),
    );
    CircleAvatar sidebarAvatar() => tester.widget<CircleAvatar>(
      find.descendant(of: accountTile, matching: find.byType(CircleAvatar)),
    );
    const url = 'https://example.com/photo.jpg';
    expect(sidebarAvatar().foregroundImage, isNull);

    await tester.tap(find.text('Профіль'));
    await tester.pumpAndSettle();
    final save = find.text('Зберегти зміни');
    Future<void> stagePhoto(String url) async {
      await tester.tap(find.text('Оновити фото'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile-photo-url')), url);
      await tester.tap(find.text('Застосувати'));
      await tester.pumpAndSettle();
    }

    await stagePhoto(url);
    expect(sidebarAvatar().foregroundImage, isNull);

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(sidebarAvatar().foregroundImage, const NetworkImage(url));

    await stagePhoto('');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(sidebarAvatar().foregroundImage, isNull);
  });
}
