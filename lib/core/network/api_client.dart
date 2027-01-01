import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef BaseUrlResolver = Future<String?> Function(String failedBaseUrl);

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Lightweight JSON HTTP client built on dart:io HttpClient with automatic
/// base-URL failover when the active endpoint is unreachable.
class ApiClient {
  const ApiClient({this.onUnreachable});

  final BaseUrlResolver? onUnreachable;

  Future<Map<String, dynamic>> request({
    required String method,
    required String baseUrl,
    required String path,
    String? token,
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 150),
  }) async {
    try {
      return await _sendOnce(
        method: method,
        baseUrl: baseUrl,
        path: path,
        token: token,
        body: body,
        timeout: timeout,
      );
    } on SocketException {
      if (onUnreachable != null) {
        final replacement = await onUnreachable!(baseUrl);
        if (replacement != null &&
            replacement.isNotEmpty &&
            replacement != baseUrl) {
          try {
            return await _sendOnce(
              method: method,
              baseUrl: replacement,
              path: path,
              token: token,
              body: body,
              timeout: timeout,
            );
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
          }
        }
      }
      throw const ApiException(
        503,
        'Cannot reach the CodeRecall backend. Check that the server is running and reachable.',
      );
    } on TimeoutException {
      throw const ApiException(
        504,
        'Request timed out. The local AI server may still be warming up—please try again.',
      );
    }
  }

  Future<Map<String, dynamic>> _sendOnce({
    required String method,
    required String baseUrl,
    required String path,
    String? token,
    Map<String, dynamic>? body,
    required Duration timeout,
  }) async {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final uri = Uri.parse('$normalizedBase$path');

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final req = await client.openUrl(method, uri).timeout(timeout);
      req.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      if (token != null && token.isNotEmpty) {
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        final bytes = utf8.encode(jsonEncode(body));
        req.contentLength = bytes.length;
        req.add(bytes);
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
    } finally {
      client.close(force: true);
    }
  }
}
