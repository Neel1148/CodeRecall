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
  }) async {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final uri = Uri.parse('$normalizedBase$path');

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.openUrl(method, uri);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (token != null && token.isNotEmpty) {
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        req.write(jsonEncode(body));
      }

      final res = await req.close();
      final raw = await res.transform(utf8.decoder).join();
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
    } finally {
      client.close(force: true);
    }
  }
}
