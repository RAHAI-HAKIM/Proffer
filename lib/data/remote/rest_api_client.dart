import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

abstract interface class IdTokenProvider {
  Future<String?> getIdToken();
}

class FirebaseIdTokenProvider implements IdTokenProvider {
  FirebaseIdTokenProvider(this.auth);

  final FirebaseAuth auth;

  @override
  Future<String?> getIdToken() =>
      auth.currentUser?.getIdToken() ?? Future<String?>.value(null);
}

class RestApiException implements Exception {
  const RestApiException(this.statusCode, this.code, this.message);

  final int statusCode;
  final String code;
  final String message;

  @override
  String toString() => 'RestApiException($statusCode, $code): $message';
}

class RestApiClient {
  RestApiClient({
    required this.baseUri,
    required this.tokens,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final Uri baseUri;
  final IdTokenProvider tokens;
  final http.Client _client;

  Future<Map<String, Object?>> get(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    final uri = _uri(path).replace(queryParameters: queryParameters);
    return _send('GET', uri);
  }

  Future<Map<String, Object?>> post(String path, Map<String, Object?> body) =>
      _send('POST', _uri(path), body: body);

  Future<void> delete(String path) async {
    await _send('DELETE', _uri(path), expectBody: false);
  }

  void close() => _client.close();

  Uri _uri(String path) {
    final root = baseUri.toString().endsWith('/')
        ? baseUri
        : Uri.parse('${baseUri.toString()}/');
    return root.resolve('v1/$path');
  }

  Future<Map<String, Object?>> _send(
    String method,
    Uri uri, {
    Map<String, Object?>? body,
    bool expectBody = true,
  }) async {
    final token = await tokens.getIdToken();
    if (token == null || token.isEmpty) {
      throw StateError(
        'Cannot call the Proffer API without a Firebase ID token',
      );
    }

    final request = http.Request(method, uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final decoded = _decodeObject(response.body);
      final error = decoded?['error'];
      if (error is Map) {
        throw RestApiException(
          response.statusCode,
          error['code'] is String ? error['code'] as String : 'request_failed',
          error['message'] is String
              ? error['message'] as String
              : 'The request failed',
        );
      }
      throw RestApiException(
        response.statusCode,
        'request_failed',
        'The server returned HTTP ${response.statusCode}',
      );
    }
    if (!expectBody || response.statusCode == 204) return const {};
    final decoded = _decodeObject(response.body);
    if (decoded == null) {
      throw const FormatException('The Proffer API returned invalid JSON');
    }
    return decoded;
  }

  Map<String, Object?>? _decodeObject(String body) {
    if (body.isEmpty) return null;
    final decoded = jsonDecode(body);
    if (decoded is! Map) return null;
    return Map<String, Object?>.from(decoded);
  }
}

const profferApiBaseUri = String.fromEnvironment(
  'PROFFER_API_BASE_URL',
  defaultValue: 'https://us-central1-proffer-ensia.cloudfunctions.net/api/',
);

Uri get defaultProfferApiUri => Uri.parse(profferApiBaseUri);
