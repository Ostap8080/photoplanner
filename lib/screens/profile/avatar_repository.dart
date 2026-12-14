import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:http/http.dart' as http;

import '../../core/app_config.dart';
import '../../core/auth.dart';
import '../../core/cloud_config.dart';
import '../planner/planner_repository.dart';

class AvatarRepository {
  AvatarRepository(this.auth, {AppConfig? config})
    : _config = config ?? AppConfig.fromEnvironment();
  final AuthRepository auth;
  final AppConfig _config;
  static const maxBytes = 5 * 1024 * 1024;
  static const _supabaseBucket = 'avatars';
  String get _supabaseUrl => _config.supabaseUrl;
  String get _supabaseKey => _config.supabasePublishableKey;

  Future<String> upload(XFile file, String uid) async {
    final extension = file.name.split('.').last.toLowerCase();
    final mime = switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => throw const AuthFailure(
        'Виберіть фото у форматі JPG, PNG або WebP.',
      ),
    };
    final length = await file.length();
    if (length <= 0 || length > maxBytes) {
      throw const AuthFailure('Виберіть непорожнє фото до 5 МБ.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw const AuthFailure('Розмір фото має бути до 5 МБ.');
    }
    final name = '$uid/${newCloudId()}.$extension';
    try {
      final idToken = await auth.idToken();
      if (auth.user?.uid != uid) {
        throw const AuthFailure('Сеанс завершено.');
      }
      if (_supabaseUrl.isNotEmpty) {
        return await _uploadToSupabase(name, mime, bytes, idToken);
      }
      return await _uploadToFirebase('avatars/$name', mime, bytes, idToken);
    } on TimeoutException {
      throw const AuthFailure('Сховище не відповідає. Спробуйте ще раз.');
    } on http.ClientException {
      throw const AuthFailure('Немає зв’язку з файловим сховищем.');
    }
  }

  Future<String> _uploadToSupabase(//✨✨✨
    String name,
    String mime,
    List<int> bytes,
    String idToken,
  ) async {
    final base = Uri.tryParse(_supabaseUrl);
    if (base == null ||
        base.scheme != 'https' ||
        !base.host.endsWith('.supabase.co') ||
        base.userInfo.isNotEmpty ||
        _supabaseKey.isEmpty) {
      throw const AuthFailure('Хмарне сховище ще не налаштовано.');
    }
    final objectPath = name.split('/');
    const storagePath = ['storage', 'v1', 'object'];
    final endpoint = base.replace(
      pathSegments: [...storagePath, _supabaseBucket, ...objectPath],
    );
    final response = await http
        .post(
          endpoint,
          headers: {
            'apikey': _supabaseKey,
            'Authorization': 'Bearer $idToken',
            'Content-Type': mime,
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthFailure(
        'Не вдалося завантажити фото (${response.statusCode}).',
      );
    }
    return base
        .replace(
          pathSegments: [
            ...storagePath,
            'public',
            _supabaseBucket,
            ...objectPath,
          ],
        )
        .toString();
  }

  Future<String> _uploadToFirebase(
    String name,
    String mime,
    List<int> bytes,
    String idToken,
  ) async {
    final boundary = 'photoplanner${newCloudId()}';
    final metadata = jsonEncode({'name': name, 'contentType': mime});
    final endpoint = Uri(
      scheme: 'https',
      host: 'firebasestorage.googleapis.com',
      pathSegments: ['v0', 'b', CloudConfig.bucket, 'o'],
      queryParameters: {'name': name},
    );

    final response = await http
        .post(
          endpoint,
          headers: {
            'Authorization': 'Firebase $idToken',
            'X-Goog-Upload-Protocol': 'multipart',
            'Content-Type': 'multipart/related; boundary=$boundary',
          },
          body: [
            ...utf8.encode(
              '--$boundary\r\nContent-Type: application/json; charset=utf-8\r\n\r\n$metadata\r\n'
              '--$boundary\r\nContent-Type: $mime\r\n\r\n',
            ),
            ...bytes,
            ...utf8.encode('\r\n--$boundary--\r\n'),
          ],
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode >= 400) {
      throw AuthFailure(
        'Не вдалося завантажити фото (${response.statusCode}).',
      );
    }
    final result = jsonDecode(response.body) as Map<String, dynamic>;
    final downloadToken = (result['downloadTokens'] as String?)
        ?.split(',')
        .first;
    if (downloadToken == null || downloadToken.isEmpty) {
      throw const AuthFailure('Сховище не видало посилання на фото.');
    }
    return endpoint
        .replace(
          pathSegments: [...endpoint.pathSegments, name],
          queryParameters: {'alt': 'media', 'token': downloadToken},
        )
        .toString();
  }
}
