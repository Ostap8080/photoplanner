import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'auth.dart';
import 'telemetry.dart';

/// Firebase Authentication REST transport for the Windows application.
/// Only a refresh token is persisted, using Windows protected storage.
class FirebaseRestAuthRepository extends AuthRepository {
  FirebaseRestAuthRepository({
    required this.apiKey,
    http.Client? client,
    FlutterSecureStorage? storage,
  }) : _client = client ?? http.Client(),
       _storage = storage ?? const FlutterSecureStorage() {
    unawaited(_restore());
  }
  final String apiKey;
  final http.Client _client;
  final FlutterSecureStorage _storage;
  static const _storageKey = 'photoplanner.firebase.refreshToken.v1';

  Uri _endpoint(String host, String path) =>
      Uri.https(host, path, {'key': apiKey});

  @override
  Future<String> idToken() async {
    if (_user == null) throw const AuthFailure('Увійдіть повторно.');
    return _token();
  }

  AppUser? _user;
  String? _idToken;
  String? _refreshToken;
  DateTime _expiresAt = DateTime.fromMillisecondsSinceEpoch(0);
  Future<void>? _refreshing;
  bool _initializing = true;
  bool _rememberSession = true;
  bool _disposed = false;
  int _epoch = 0;
  Future<void> _storageOperations = Future<void>.value();
  Future<void> _persist(String? token) {
    // ✨✨✨
    final epoch = _epoch;
    return _storageOperations = _storageOperations.catchError((_) {}).then((
      _,
    ) async {
      if (token == null) {
        await _storage.delete(key: _storageKey);
      } else if (epoch == _epoch && !_disposed) {
        await _storage.write(key: _storageKey, value: token);
      }
    });
  }

  @override
  AppUser? get user => _user;
  @override
  bool get initializing => _initializing;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  FirebaseAuthException _serverError(String message) {
    final raw = message.split(' : ').first;
    final code = switch (raw) {
      'EMAIL_EXISTS' => 'email-already-in-use',
      'EMAIL_NOT_FOUND' => 'user-not-found',
      'INVALID_PASSWORD' => 'wrong-password',
      'INVALID_LOGIN_CREDENTIALS' => 'invalid-credential',
      'TOO_MANY_ATTEMPTS_TRY_LATER' => 'too-many-requests',
      'CREDENTIAL_TOO_OLD_LOGIN_AGAIN' => 'requires-recent-login',
      'TOKEN_EXPIRED' ||
      'INVALID_ID_TOKEN' ||
      'INVALID_REFRESH_TOKEN' => 'requires-recent-login',
      _ => raw.toLowerCase().replaceAll('_', '-'),
    };
    return FirebaseAuthException(code: code);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    Map<String, dynamic> data,
  ) async {
    final epoch = _epoch;
    try {
      final response = await _client
          .post(
            _endpoint('identitytoolkit.googleapis.com', '/v1/accounts:$method'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 20));
      if (epoch != _epoch || _disposed) {
        throw const AuthFailure('Сеанс завершено.');
      }
      return _decode(response);
    } on TimeoutException {
      throw const AuthFailure('Сервер не відповідає. Спробуйте ще раз.');
    } on http.ClientException {
      throw const AuthFailure('Немає зв’язку з сервером. Перевірте інтернет.');
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400 || body.containsKey('error')) {
      final error = body['error'];
      final message = error is Map
          ? (error['message'] ?? error['status'] ?? 'UNKNOWN_ERROR').toString()
          : (body['error_description'] ?? 'UNKNOWN_ERROR').toString();
      throw _serverError(message);
    }
    return body;
  }

  Future<void> _acceptTokens(
    Map<String, dynamic> body, {
    bool? rememberMe,
  }) async {
    if (rememberMe != null) _rememberSession = rememberMe;
    _idToken = (body['idToken'] ?? body['id_token']) as String? ?? _idToken;
    _refreshToken =
        (body['refreshToken'] ?? body['refresh_token']) as String? ??
        _refreshToken;
    final expires =
        int.tryParse('${body['expiresIn'] ?? body['expires_in'] ?? 3600}') ??
        3600;
    _expiresAt = DateTime.now().add(Duration(seconds: expires));
    if (_rememberSession && _refreshToken != null) {
      await _persist(_refreshToken);
    } else if (rememberMe == false) {
      await _persist(null);
    }
  }

  Future<void> _refresh() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  Future<void> _doRefresh() async {
    final epoch = _epoch;
    final refreshToken = _refreshToken;
    if (refreshToken == null) {
      throw const AuthFailure('Сеанс завершився. Увійдіть повторно.');
    }
    try {
      final response = await _client
          .post(
            _endpoint('securetoken.googleapis.com', '/v1/token'),
            body: {
              'grant_type': 'refresh_token',
              'refresh_token': refreshToken,
            },
          )
          .timeout(const Duration(seconds: 20));
      if (epoch != _epoch || _disposed) {
        throw const AuthFailure('Сеанс завершено.');
      }
      await _acceptTokens(_decode(response));
    } on TimeoutException {
      throw const AuthFailure('Сервер не відповідає. Спробуйте ще раз.');
    } on http.ClientException {
      throw const AuthFailure('Немає зв’язку з сервером. Перевірте інтернет.');
    }
  }

  Future<String> _token() async {
    if (_idToken == null ||
        DateTime.now().isAfter(
          _expiresAt.subtract(const Duration(minutes: 1)),
        )) {
      await _refresh();
    }
    return _idToken!;
  }

  Future<void> _loadUser() async {
    final data = await _request('lookup', {'idToken': await _token()});
    final record = (data['users'] as List).first as Map<String, dynamic>;
    _user = AppUser(
      uid: record['localId'] as String,
      email: record['email'] as String? ?? '',
      name: record['displayName'] as String? ?? '',
      photoUrl: record['photoUrl'] as String?,
    );
    _notify();
  }

  Future<void> _restore() async {
    // ✨✨✨
    try {
      _refreshToken = await _storage.read(key: _storageKey);
      if (_refreshToken != null) {
        await _refresh();
        await _loadUser();
      }
    } on FirebaseAuthException {
      await _persist(null);
      _refreshToken = null;
    } catch (_) {
      /* A network failure keeps the protected refresh token for a later launch. */
    } finally {
      _initializing = false;
      _notify();
    }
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
    final data = await _request('signInWithPassword', {
      'email': email.trim(),
      'password': password,
      'returnSecureToken': true,
    });
    await _acceptTokens(data, rememberMe: rememberMe);
    await _loadUser();
    Telemetry.event('login');
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final data = await _request('signUp', {
      'email': email.trim(),
      'password': password,
      'returnSecureToken': true,
    });
    await _acceptTokens(data, rememberMe: true);
    try {
      await _request('update', {
        'idToken': await _token(),
        'displayName': name.trim(),
      });
      await _loadUser();
    } catch (_) {
      await signOut();
      throw const AuthFailure(
        'Акаунт створено, але ім’я не збережено. Увійдіть і оновіть профіль.',
      );
    }
    Telemetry.event('sign_up');
  }

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _request('sendOobCode', {
        'requestType': 'PASSWORD_RESET',
        'email': email.trim(),
      });
    } on FirebaseAuthException catch (error) {
      // Match Firebase's email enumeration protection in the UI.
      if (error.code != 'user-not-found') rethrow;
    }
  }

  @override
  Future<void> updateProfile({
    required String name,
    required String photoUrl,
  }) async {
    final data = await _request('update', {
      'idToken': await _token(),
      'displayName': name.trim(),
      'returnSecureToken': true,
      if (photoUrl.trim().isEmpty)
        'deleteAttribute': ['PHOTO_URL']
      else
        'photoUrl': photoUrl.trim(),
    });
    await _acceptTokens(data);
    await _loadUser();
    Telemetry.event('profile_updated');
  }

  Future<void> _reauthenticate(String password) async {
    final current = _user;
    if (current == null) throw const AuthFailure('Увійдіть повторно.');
    final data = await _request('signInWithPassword', {
      'email': current.email,
      'password': password,
      'returnSecureToken': true,
    });
    if (data['localId'] != current.uid) {
      throw const AuthFailure('Не вдалося підтвердити поточного користувача.');
    }
    await _acceptTokens(data);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _reauthenticate(currentPassword);
    final data = await _request('update', {
      'idToken': await _token(),
      'password': newPassword,
      'returnSecureToken': true,
    });
    await _acceptTokens(data);
    await _loadUser();
    Telemetry.event('password_changed');
  }

  @override
  Future<void> changeEmail({
    required String email,
    required String password,
  }) async {
    await _reauthenticate(password);
    await _request('sendOobCode', {
      'requestType': 'VERIFY_AND_CHANGE_EMAIL',
      'idToken': await _token(),
      'newEmail': email.trim(),
    });
  }

  @override
  Future<void> signOut() async {
    _epoch++;
    await _persist(null);
    _idToken = null;
    _refreshToken = null;
    _user = null;
    _initializing = false;
    _notify();
    Telemetry.event('logout');
  }

  @override
  void dispose() {
    _disposed = true;
    _client.close();
    super.dispose();
  }
}
