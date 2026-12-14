import 'package:provider/provider.dart';

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'telemetry.dart';
import 'cloud_config.dart';

class AppUser {
  const AppUser({
    required this.email,
    required this.name,
    this.photoUrl,
    this.uid = '',
  });
  final String uid;
  final String email;
  final String name;
  final String? photoUrl;
}

abstract class AuthRepository extends ChangeNotifier {
  AppUser? get user;
  bool get initializing;
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signIn({required String email, required String password});
  Future<void> signInWithPersistence({
    required String email,
    required String password,
    required bool rememberMe,
  }) => signIn(email: email, password: password);

  Future<void> resetPassword(String email);
  Future<void> updateProfile({required String name, required String photoUrl});
  Future<void> changeEmail({required String email, required String password});
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<void> signOut();
  Future<String> idToken() async =>
      throw const AuthFailure('Сеанс завершився. Увійдіть повторно.');
}

class FirebaseAuthRepository extends AuthRepository {
  FirebaseAuthRepository(this._auth) {
    _subscription = _auth.userChanges().listen((value) {
      _user = value == null
          ? null
          : AppUser(
              uid: value.uid,
              email: value.email ?? '',
              name: value.displayName ?? '',
              photoUrl: value.photoURL,
            );
      _initializing = false;
      notifyListeners();
    });
  }
  final FirebaseAuth _auth;
  late final StreamSubscription<User?> _subscription;
  AppUser? _user;
  bool _initializing = true;
  @override
  AppUser? get user => _user;
  @override
  bool get initializing => _initializing;
  @override
  Future<String> idToken() async =>
      await _current.getIdToken() ??
      (throw const AuthFailure('Не вдалося отримати токен сеансу.'));

  User get _current =>
      _auth.currentUser ??
      (throw const AuthFailure('Сеанс завершився. Увійдіть повторно.'));
  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (kIsWeb) await _auth.setPersistence(Persistence.LOCAL);
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await result.user!.updateDisplayName(name.trim());
    await result.user!.reload();
    Telemetry.event('sign_up');
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      signInWithPersistence(email: email, password: password, rememberMe: true);

  @override
  Future<void> signInWithPersistence({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    if (kIsWeb) {
      await _auth.setPersistence(
        rememberMe ? Persistence.LOCAL : Persistence.NONE,
      );
    }
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    Telemetry.event('login');
  }

  @override
  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());
  @override
  Future<void> updateProfile({
    required String name,
    required String photoUrl,
  }) async {
    final current = _current;
    await current.updateDisplayName(name.trim());
    // Windows Firebase expects an empty string when removing a photo URL.
    await current.updatePhotoURL(photoUrl.trim());
    await current.reload();
    Telemetry.event('profile_updated');
  }

  Future<void> _reauthenticate(String password) async {
    final current = _current;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      // firebase_auth 5.7.0 Windows leaves a successful reauthenticate call
      // unresolved. Signing in again with the SAME email validates the current
      // password and renews the same user's recent-login session.
      final credential = await _auth.signInWithEmailAndPassword(
        email: current.email!,
        password: password,
      );
      if (credential.user?.uid != current.uid) {
        throw const AuthFailure(
          'Не вдалося підтвердити поточного користувача.',
        );
      }
    } else {
      await current.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: current.email!, password: password),
      );
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _reauthenticate(currentPassword);
    await _current.updatePassword(newPassword);
    Telemetry.event('password_changed');
  }

  @override
  Future<void> changeEmail({
    required String email,
    required String password,
  }) async {
    await _reauthenticate(password);
    await _current.verifyBeforeUpdateEmail(email.trim());
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _user = null;
    _initializing = false;
    notifyListeners();
    Telemetry.event('logout');
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
}

String authError(Object error) {
  if (error is AuthFailure) return error.message;
  if (error is FirebaseAuthException) {
    final serverMessage = (error.message ?? '').toUpperCase();
    if (serverMessage.contains('INVALID_LOGIN_CREDENTIALS') ||
        serverMessage.contains('INVALID_PASSWORD')) {
      return 'Не вдалося увійти. Перевірте email і пароль.';
    }
    return switch (error.code) {
      'invalid-email' => 'Введіть коректну електронну пошту.',
      'email-already-in-use' =>
        'Ця пошта вже зареєстрована. Увійдіть або відновіть пароль.',
      'weak-password' => 'Пароль не відповідає політиці безпеки Firebase.',
      'wrong-password' ||
      'user-not-found' ||
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'user-mismatch' => 'Не вдалося увійти. Перевірте email і пароль.',
      'internal-error' || 'unknown-error' => 'Не вдалося виконати дію. Перевірте email і пароль. Якщо проблема повторюється, спробуйте пізніше.',
      'requires-recent-login' =>
        'Потрібен повторний вхід. Вийдіть, увійдіть знову та повторіть дію.',
      'too-many-requests' => 'Забагато спроб. Спробуйте пізніше.',
      'network-request-failed' =>
        'Немає зв’язку з сервером. Перевірте інтернет.',
      'user-disabled' => 'Обліковий запис заблоковано.',
      'operation-not-allowed' =>
        'Вхід через email і пароль ще не ввімкнено у Firebase.',
      _ => 'Не вдалося виконати дію. Спробуйте ще раз.',
    };
  }
  return 'Не вдалося виконати дію. Перевірте з’єднання та спробуйте знову.';
}

class AuthScope extends StatelessWidget {
  const AuthScope({super.key, required this.repository, required this.child});
  final AuthRepository repository;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ChangeNotifierProvider.value(value: repository, child: child);

  static AuthRepository of(BuildContext context, {bool listen = true}) =>
      Provider.of<AuthRepository>(context, listen: listen);
}

class Validators {
  static String? name(String? value) => (value ?? '').trim().length < 2
      ? 'Введіть ім’я та прізвище (від 2 символів).'
      : null;
  static String? email(String? value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((value ?? '').trim())
      ? null
      : 'Введіть коректний email.';
  static String? password(String? value) => (value ?? '').length < 8
      ? 'Пароль має містити щонайменше 8 символів.'
      : null;
  static String? requiredPassword(String? value) =>
      (value ?? '').isEmpty ? 'Введіть пароль.' : null;
  static String? photo(String? value) {
    if ((value ?? '').trim().isEmpty) return null;
    final uri = Uri.tryParse(value!.trim());
    return CloudConfig.isAvatarUrl(uri) && uri?.userInfo == ''
        ? null
        : 'Введіть HTTPS-посилання на зображення.';
  }
}
