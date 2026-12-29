import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/core/theme/app_theme.dart';
import 'package:coderecall/features/flutter_studio/data/dart_analyzer.dart';
import 'package:coderecall/features/flutter_studio/presentation/widgets/limited_widget_preview.dart';

void main() {
  test('LocalDartAnalyzer catches unclosed braces and passes valid widgets', () {
    final bad = LocalDartAnalyzer.analyze('Widget build(BuildContext c) {');
    expect(bad.any((d) => d.severity == 'error'), isTrue);

    final good = LocalDartAnalyzer.analyze(
      'Widget build(BuildContext context) { return const Text("Hi"); }',
    );
    expect(good.any((d) => d.severity == 'error'), isFalse);
  });

  testWidgets('LimitedWidgetPreview renders AppBar, Text, and ElevatedButton', (
    WidgetTester tester,
  ) async {
    const sample = '''
      Scaffold(
        appBar: AppBar(title: const Text('My App')),
        body: Center(
          child: Column(
            children: [
              const Text('Hello Flutter'),
              ElevatedButton(onPressed: () {}, child: const Text('Tap Me')),
            ],
          ),
        ),
      )
    ''';

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: LimitedWidgetPreview(dartCode: sample),
        ),
      ),
    );

    expect(find.text('My App'), findsOneWidget);
    expect(find.text('Hello Flutter'), findsOneWidget);
    expect(find.text('Tap Me'), findsOneWidget);
  });
}
