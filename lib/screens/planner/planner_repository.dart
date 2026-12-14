import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../../core/auth.dart';
import 'planner_entry.dart';

abstract interface class PlannerRepository {
  Future<List<PlannerEntry>> load();
  Future<PlannerEntry> save(PlannerEntry entry, {PlannerEntry? previous});
  Future<void> remove(PlannerEntry entry);
  void close();
}

class FirestorePlannerRepository implements PlannerRepository {
  FirestorePlannerRepository({
    required this.projectId,
    required this.uid,
    required this.token,
    this.host = 'firestore.googleapis.com',
    this.log,
    http.Client? client,
  }) : _http = client ?? http.Client();

  final String projectId;
  final String uid;
  final Future<String> Function() token;
  final String host;
  final void Function(String message)? log;
  final http.Client _http;

  Uri _uri(PlannerKind kind, {String? id, Map<String, String>? query}) => Uri(
    scheme: 'https',
    host: host,
    pathSegments: [
      'v1',
      'projects',
      projectId,
      'databases',
      '(default)',
      'documents',
      'users',
      uid,
      kind.collection,
      ?id,
    ],
    queryParameters: query,
  );

  Future<Map<String, dynamic>> _send(
    String method,
    Uri uri, [
    Map<String, dynamic>? data,
  ]) async {
    log?.call('Firestore $method ${uri.path}');
    try {
      final request = http.Request(method, uri)
        ..headers['Authorization'] = 'Bearer ${await token()}';
      if (data != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(data);
      }
      final response = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      switch (response.statusCode) {
        case 401:
          throw const AuthFailure('Увійдіть повторно.');
        case 403:
          throw const AuthFailure('Firestore відхилив доступ до записів.');
        case 404:
          throw const AuthFailure('Базу Firestore або запис не знайдено.');
        case 409:
        case 412:
          throw const AuthFailure(
            'Запис змінився. Оновіть список і повторіть дію.',
          );
      }
      if (response.statusCode >= 400) {
        throw AuthFailure('Помилка Firestore (${response.statusCode}).');
      }
      return response.body.isEmpty
          ? {}
          : jsonDecode(response.body) as Map<String, dynamic>;
    } on TimeoutException {
      throw const AuthFailure('Firestore не відповідає. Спробуйте ще раз.');
    } on http.ClientException {
      throw const AuthFailure('Немає зв’язку з Firestore.');
    }
  }

  Future<List<PlannerEntry>> _loadKind(PlannerKind kind) async {
    final entries = <PlannerEntry>[];
    String? page;
    do {
      final result = await _send(//✨✨✨
        'GET',
        _uri(kind, query: {'pageSize': '100', 'pageToken': ?page}),
      );
      for (final doc in result['documents'] as List? ?? const []) {
        final fields = doc['fields'] as Map;
        String text(String key) => fields[key]?['stringValue'] as String? ?? '';
        String tags(String key) =>
            (fields[key]?['arrayValue']?['values'] as List? ?? const [])
                .map((item) => item['stringValue'] as String)
                .join(', ');
        entries.add(
          PlannerEntry(kind, text('title'), [
            for (final key in kind.keys)
              if (key == 'team' || key == 'inventory') tags(key) else text(key),
          ], id: (doc['name'] as String).split('/').last),
        );
      }
      page = result['nextPageToken'] as String?;
    } while (page != null && page.isNotEmpty);
    return entries;
  }

  @override
  Future<List<PlannerEntry>> load() async =>
      (await Future.wait(PlannerKind.values.map(_loadKind)))
          .expand((items) => items)
          .toList();

  @override
  Future<PlannerEntry> save(
    PlannerEntry entry, {
    PlannerEntry? previous,
  }) async {
    final id = previous?.id ?? (entry.id.isNotEmpty ? entry.id : newCloudId());
    final fields = <String, dynamic>{
      'title': {'stringValue': entry.title},
    };
    for (final (index, key) in entry.kind.keys.indexed) {
      final value = entry.fields[index];
      fields[key] = key == 'team' || key == 'inventory'
          ? {
              'arrayValue': {
                'values': [
                  for (final tag in value.split(',').map((item) => item.trim()))
                    if (tag.isNotEmpty) {'stringValue': tag},
                ],
              },
            }
          : {'stringValue': value};
    }
    await _send(
      'PATCH',
      _uri(
        entry.kind,
        id: id,
        query: previous == null ? null : {'currentDocument.exists': 'true'},
      ),
      {'fields': fields},
    );
    return entry.withId(id);
  }

  @override
  Future<void> remove(PlannerEntry entry) async {//✨✨✨
    await _send('DELETE', _uri(entry.kind, id: entry.id));
  }

  @override
  void close() => _http.close();
}

String newCloudId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
