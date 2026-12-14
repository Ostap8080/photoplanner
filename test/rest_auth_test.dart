import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photoshoot_planner/core/auth.dart';
import 'package:photoshoot_planner/core/rest_auth.dart';

const storageKey = 'photoplanner.firebase.refreshToken.v1';
http.Response jsonResponse(Map<String, dynamic> body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);
const account = {
  'localId': 'user-1',
  'email': 'photo@example.com',
  'displayName': 'Photo User',
};
Future<void> ready(FirebaseRestAuthRepository repository) async {
  for (var i = 0; i < 100; i++) {
    if (!repository.initializing) return;
    await Future<void>.delayed(Duration.zero);
  }
  fail('Session did not initialize');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Restores session by exchanging protected refresh token; only refresh token is persisted', () async {
    FlutterSecureStorage.setMockInitialValues({storageKey: 'refresh-old'});
    final requests = <String>[];
    final repository = FirebaseRestAuthRepository(
      apiKey: 'test-key',
      client: MockClient((request) async {
        requests.add(request.url.host);
        if (request.url.host == 'securetoken.googleapis.com') {
          expect(request.body, contains('refresh_token=refresh-old'));
          return jsonResponse({
            'id_token': 'id-new',
            'refresh_token': 'refresh-new',
            'expires_in': '3600',
          });
        }
        expect(jsonDecode(request.body)['idToken'], 'id-new');
        return jsonResponse({
          'users': [account],
        });
      }),
    );
    await ready(repository);
    expect(repository.user?.uid, 'user-1');
    expect(requests, [
      'securetoken.googleapis.com',
      'identitytoolkit.googleapis.com',
    ]);
    expect(await const FlutterSecureStorage().readAll(), {
      storageKey: 'refresh-new',
    });
    repository.dispose();
  });
  test('Rejected credentials do not block next valid login; logout clears protected session', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final repository = FirebaseRestAuthRepository(
      apiKey: 'test-key',
      client: MockClient((request) async {
        final body = jsonDecode(request.body) as Map;
        if (request.url.path.endsWith('signInWithPassword')) {
          if (body['password'] == 'bad') {
            return jsonResponse({
              'error': {'message': 'INVALID_LOGIN_CREDENTIALS'},
            }, 400);
          }
          return jsonResponse({
            'localId': 'user-1',
            'idToken': 'id-1',
            'refreshToken': 'refresh-1',
            'expiresIn': '3600',
          });
        }
        return jsonResponse({
          'users': [account],
        });
      }),
    );
    await ready(repository);
    await expectLater(
      repository.signIn(email: 'photo@example.com', password: 'bad'),
      throwsA(
        isA<FirebaseAuthException>().having(
          (e) => e.code,
          'code',
          'invalid-credential',
        ),
      ),
    );
    expect(repository.user, isNull);
    await repository.signIn(email: 'photo@example.com', password: 'correct');
    expect(repository.user?.email, 'photo@example.com');
    await repository.signOut();
    expect(repository.user, isNull);
    expect(await const FlutterSecureStorage().readAll(), isEmpty);
    repository.dispose();
  });
  test(
    'Temporary login keeps profile and refreshed tokens in memory',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final repository = FirebaseRestAuthRepository(
        apiKey: 'test-key',
        client: MockClient((request) async {
          if (request.url.host == 'securetoken.googleapis.com') {
            expect(request.body, contains('refresh_token=refresh-memory'));
            return jsonResponse({
              'id_token': 'id-renewed',
              'refresh_token': 'refresh-renewed',
              'expires_in': '3600',
            });
          }
          if (request.url.path.endsWith('signInWithPassword')) {
            return jsonResponse({
              'idToken': 'id-memory',
              'refreshToken': 'refresh-memory',
              'expiresIn': '0',
            });
          }
          if (request.url.path.endsWith('update')) {
            return jsonResponse({
              'idToken': 'id-updated',
              'refreshToken': 'refresh-updated',
              'expiresIn': '3600',
            });
          }
          return jsonResponse({
            'users': [account],
          });
        }),
      );
      addTearDown(repository.dispose);
      await ready(repository);
      await repository.signInWithPersistence(
        email: 'photo@example.com',
        password: 'correct',
        rememberMe: false,
      );
      expect(repository.user?.uid, 'user-1');
      expect(await const FlutterSecureStorage().readAll(), isEmpty);

      await repository.updateProfile(name: 'Changed Name', photoUrl: '');
      expect(await const FlutterSecureStorage().readAll(), isEmpty);

      final restarted = FirebaseRestAuthRepository(
        apiKey: 'test-key',
        client: MockClient(
          (_) async => fail('A temporary session must not be restored.'),
        ),
      );
      addTearDown(restarted.dispose);
      await ready(restarted);
      expect(restarted.user, isNull);
    },
  );
  test('A late response cannot restore the session after logout', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final delayedResponse = Completer<http.Response>();
    final updateStarted = Completer<void>();
    final repository = FirebaseRestAuthRepository(
      apiKey: 'test-key',
      client: MockClient((request) async {
        if (request.url.path.endsWith('signInWithPassword')) {
          return jsonResponse({
            'localId': 'user-1',
            'idToken': 'id-1',
            'refreshToken': 'refresh-1',
            'expiresIn': '3600',
          });
        }
        if (request.url.path.endsWith('update')) {
          updateStarted.complete();
          return delayedResponse.future;
        }
        return jsonResponse({
          'users': [account],
        });
      }),
    );
    await ready(repository);
    await repository.signIn(email: 'photo@example.com', password: 'correct');
    final updating = repository.updateProfile(
      name: 'Changed Name',
      photoUrl: '',
    );
    final rejected = expectLater(updating, throwsA(isA<AuthFailure>()));
    await updateStarted.future;
    await repository.signOut();
    delayedResponse.complete(
      jsonResponse({
        'idToken': 'late-token',
        'refreshToken': 'late-refresh',
        'expiresIn': '3600',
      }),
    );
    await rejected;
    expect(repository.user, isNull);
    expect(await const FlutterSecureStorage().readAll(), isEmpty);
    repository.dispose();
  });
}
