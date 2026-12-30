import '../../../core/network/api_client.dart';
import '../../../shared/models/challenge.dart';
import '../../flutter_studio/data/dart_analyzer.dart';

/// Evaluates Flutter widget-structure checks and Node/Express/MongoDB
/// expected-output checks (via the backend's isolated worker).
abstract final class RecallCheckEvaluator {
  static const String flutterLimitNote =
      'Limit: Widget-structure checks verify balanced Dart syntax, build(), and expected widget patterns offline without compiling or rendering full Flutter runtime layout/state.';

  static const String backendLimitNote =
      'Limit: Isolated-worker checks verify stdout and exit code against simulated Express/in-memory DB APIs (5s timeout, no network or live MongoDB server).';

  static String limitNoteFor(ChallengeKind kind) {
    return switch (kind) {
      ChallengeKind.flutter => flutterLimitNote,
      ChallengeKind.backend => backendLimitNote,
      ChallengeKind.web =>
        'DOM checks run inside a sandboxed WebView without network or parent access.',
    };
  }

  /// Evaluates [ChallengeKind.flutter] checks by static widget structure.
  static List<CheckResult> evaluateFlutter(
    Challenge challenge,
    String dartCode,
  ) {
    final diagnostics = LocalDartAnalyzer.analyze(dartCode);
    final hasSyntaxError = diagnostics.any((d) => d.severity == 'error');
    final hasBuild = dartCode.contains('Widget build(');

    return challenge.checks.map((check) {
      if (check.id == 'valid-dart-structure') {
        final passed = !hasSyntaxError && hasBuild;
        return CheckResult(
          check: check,
          passed: passed,
          detail: passed
              ? null
              : 'Fix syntax errors and include Widget build(BuildContext context).',
        );
      }
      final pattern = check.expectedOutput ?? '';
      final passed =
          !hasSyntaxError &&
          pattern.isNotEmpty &&
          RegExp(pattern, dotAll: true).hasMatch(dartCode);
      return CheckResult(
        check: check,
        passed: passed,
        detail: passed ? null : 'Missing expected widget structure: $pattern',
      );
    }).toList();
  }

  /// Evaluates [ChallengeKind.backend] checks by running code in `/execution/run`
  /// and matching stdout / exit code.
  static Future<List<CheckResult>> evaluateBackend({
    required Challenge challenge,
    required String code,
    required ApiClient api,
    String? baseUrl,
    String? token,
  }) async {
    if (baseUrl == null || token == null || token.isEmpty) {
      return challenge.checks
          .map(
            (c) => CheckResult(
              check: c,
              passed: false,
              detail: 'Sign in on Profile to run checks in the isolated worker.',
            ),
          )
          .toList();
    }

    try {
      final res = await api.request(
        method: 'POST',
        baseUrl: baseUrl,
        path: '/execution/run',
        token: token,
        body: {'language': challenge.backendLanguage, 'code': code},
      );
      final job = (res['job'] as Map<String, dynamic>?) ?? const {};
      final stdout = (job['stdout'] as String?) ?? '';
      final stderr = (job['stderr'] as String?) ?? '';
      final exitCode = (job['exitCode'] as int?) ?? 1;

      return challenge.checks.map((check) {
        if (check.id == 'exit-zero') {
          final passed = exitCode == 0 && stderr.trim().isEmpty;
          return CheckResult(
            check: check,
            passed: passed,
            detail: passed ? null : (stderr.isNotEmpty ? stderr : 'Exit $exitCode'),
          );
        }
        final pattern = check.expectedOutput ?? '';
        final passed =
            exitCode == 0 &&
            pattern.isNotEmpty &&
            RegExp(pattern, dotAll: true).hasMatch(stdout);
        return CheckResult(
          check: check,
          passed: passed,
          detail: passed ? null : 'Expected output matching "$pattern".',
        );
      }).toList();
    } catch (e) {
      return challenge.checks
          .map(
            (c) => CheckResult(
              check: c,
              passed: false,
              detail: 'Worker error: $e',
            ),
          )
          .toList();
    }
  }
}
