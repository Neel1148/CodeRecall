import 'dart:convert';
import 'dart:io';
import 'package:coderecall/core/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ApiClient sends UTF-8 JSON bodies containing non-Latin-1 characters', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    Map<String, dynamic>? receivedBody;
    String? receivedContentType;
    server.listen((req) async {
      receivedContentType = req.headers.value(HttpHeaders.contentTypeHeader);
      final raw = await utf8.decoder.bind(req).join();
      receivedBody = jsonDecode(raw) as Map<String, dynamic>;
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'answer': 'ok — got it! → ✅'}))
        ..close();
    });

    final client = const ApiClient();
    final res = await client.request(
      method: 'POST',
      baseUrl: 'http://127.0.0.1:${server.port}',
      path: '/ai/followup',
      body: {
        'question': 'can you explain me? • “imports” — why → ✅',
        'history': [
          {
            'role': 'assistant',
            'content': '**Summary:** Loads packages — e.g. `material.dart` → UI tools.',
          },
        ],
      },
    );

    expect(receivedContentType, contains('charset=utf-8'));
    expect(receivedBody?['question'], 'can you explain me? • “imports” — why → ✅');
    expect(res['answer'], 'ok — got it! → ✅');
  });
}
