import 'dart:async';
import 'dart:convert';
import 'dart:io';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Lightweight JSON HTTP client built on dart:io HttpClient.
class ApiClient {
  const ApiClient();

  Future<Map<String, dynamic>> request({
    required String method,
    required String baseUrl,
    required String path,
    String? token,
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 150),
  }) async {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final uri = Uri.parse('$normalizedBase$path');

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.openUrl(method, uri).timeout(timeout);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (token != null && token.isNotEmpty) {
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        req.write(jsonEncode(body));
      }

      final res = await req.close().timeout(timeout);
      final raw = await res.transform(utf8.decoder).join().timeout(timeout);
      final decoded = raw.isEmpty
          ? <String, dynamic>{}
          : (jsonDecode(raw) as Map<String, dynamic>);

      if (res.statusCode >= 400) {
        throw ApiException(
          res.statusCode,
          (decoded['error'] as String?) ?? 'Request failed (${res.statusCode})',
        );
      }
      return decoded;
    } on TimeoutException {
      throw const ApiException(
        504,
        'Request timed out. The local AI server may still be warming up—please try again.',
      );
    } on SocketException {
      throw const ApiException(
        503,
        'Cannot reach the CodeRecall backend. Check that the server is running and reachable.',
      );
    } finally {
      client.close(force: true);
    }
  }
}
