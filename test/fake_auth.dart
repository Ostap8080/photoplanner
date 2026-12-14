import 'dart:async';

import 'package:photoshoot_planner/core/auth.dart';

class FakeAuthRepository extends AuthRepository {
  AppUser? current;
  Completer<void>? pendingLogin;
  Object? nextError;
  int loginCalls = 0;
  int resetCalls = 0;
  @override
  AppUser? get user => current;
  @override
  bool get initializing => false;
  @override
  Future<void> signIn({required String email, required String password}) async {
    loginCalls++;
    if (pendingLogin != null) await pendingLogin!.future;
    if (nextError != null) throw nextError!;
    current = const AppUser(email: 'photo@example.com', name: 'Остап Дубей');
    notifyListeners();
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    current = AppUser(email: email, name: name);
    notifyListeners();
  }

  @override
  Future<void> resetPassword(String email) async {
    resetCalls++;
  }

  @override
  Future<void> updateProfile({
    required String name,
    required String photoUrl,
  }) async {
    current = AppUser(email: current!.email, name: name, photoUrl: photoUrl);
    notifyListeners();
  }

  @override
  Future<void> changeEmail({
    required String email,
    required String password,
  }) async {}
  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword != 'Correct123!') {
      throw const AuthFailure('Неправильний поточний пароль.');
    }
  }

  @override
  Future<void> signOut() async {
    current = null;
    notifyListeners();
  }
}
