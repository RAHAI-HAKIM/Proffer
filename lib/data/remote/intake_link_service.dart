import 'package:sqflite/sqflite.dart';

import '../app_database.dart';
import 'rest_api_client.dart';

abstract interface class IntakeLinkService {
  Future<Uri> getOrCreateShareLink(String uid);
  Future<Uri> createShareLink(String uid);
  Future<void> revokeShareLink(String uid);
}

abstract interface class IntakeLinkTokenStore {
  Future<String?> read(String uid);
  Future<void> write(String uid, String token);
  Future<void> delete(String uid);
}

class SqliteIntakeLinkTokenStore implements IntakeLinkTokenStore {
  const SqliteIntakeLinkTokenStore(this.database);

  final AppDatabase database;

  static String _key(String uid) => 'intake_link_token:$uid';

  @override
  Future<String?> read(String uid) async {
    final rows = await database.database.query(
      'sync_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [_key(uid)],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['value']! as String;
  }

  @override
  Future<void> write(String uid, String token) async {
    await database.database.insert('sync_state', {
      'key': _key(uid),
      'value': token,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> delete(String uid) async {
    await database.database.delete(
      'sync_state',
      where: 'key = ?',
      whereArgs: [_key(uid)],
    );
  }
}

class RestIntakeLinkService implements IntakeLinkService {
  RestIntakeLinkService({required this.api, required this.tokens});

  final RestApiClient api;
  final IntakeLinkTokenStore tokens;

  @override
  Future<Uri> getOrCreateShareLink(String uid) async {
    _validateUid(uid);
    final token = await tokens.read(uid);
    if (token != null && _isValidToken(token)) return _formUri(token);
    if (token != null) await tokens.delete(uid);
    return createShareLink(uid);
  }

  @override
  Future<Uri> createShareLink(String uid) async {
    _validateUid(uid);
    final response = await api.post('intake-links', const {});
    final token = response['shareToken'];
    if (token is! String || !_isValidToken(token)) {
      throw const FormatException(
        'The Proffer API returned an invalid intake link token',
      );
    }
    await tokens.write(uid, token);
    return _formUri(token);
  }

  @override
  Future<void> revokeShareLink(String uid) async {
    _validateUid(uid);
    await api.delete('intake-links');
    await tokens.delete(uid);
  }

  Uri _formUri(String token) {
    if (!_isValidToken(token)) {
      throw const FormatException('The saved intake link token is invalid');
    }
    final root = api.baseUri.toString().endsWith('/')
        ? api.baseUri
        : Uri.parse('${api.baseUri}/');
    return root.resolve('v1/intake-form').replace(fragment: token);
  }

  static bool _isValidToken(String token) =>
      RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token);

  static void _validateUid(String uid) {
    if (uid.isEmpty) throw ArgumentError.value(uid, 'uid', 'Must not be empty');
  }
}

class FakeIntakeLinkService implements IntakeLinkService {
  final _links = <String, Uri>{};
  var _sequence = 0;

  @override
  Future<Uri> getOrCreateShareLink(String uid) async {
    final link = _links[uid];
    if (link != null) return link;
    return createShareLink(uid);
  }

  @override
  Future<Uri> createShareLink(String uid) async {
    final token = 'fake${(++_sequence).toString().padLeft(39, '0')}';
    final link = Uri(
      scheme: 'https',
      host: 'example.test',
      path: '/api/v1/intake-form',
      fragment: token,
    );
    _links[uid] = link;
    return link;
  }

  @override
  Future<void> revokeShareLink(String uid) async {
    _links.remove(uid);
  }
}
