import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Preview host enforces sandbox="allow-scripts" without allow-same-origin and strict CSP', () {
    final html = File('assets/preview/preview_host.html').readAsStringSync();
    expect(html.contains('sandbox="allow-scripts"'), isTrue);
    expect(html.contains('allow-same-origin'), isFalse);
    expect(html.contains(r"default-src \'none\'"), isTrue);
  });

  test('Editor HTML is 100% offline with zero CDN links', () {
    final editorHtml = File('assets/editor/editor.html').readAsStringSync();
    expect(editorHtml.contains('http://'), isFalse);
    expect(editorHtml.contains('https://'), isFalse);
  });
}
