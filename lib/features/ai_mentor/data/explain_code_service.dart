import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/state/auth_state.dart';

class ExplainedLine {
  const ExplainedLine({
    required this.lineNumber,
    required this.code,
    required this.explanation,
  });

  final int lineNumber;
  final String code;
  final String explanation;
}

class ExplainCodeResult {
  const ExplainCodeResult({
    required this.language,
    required this.summaries,
    required this.lines,
    this.remaining,
  });

  final String language;
  final List<String> summaries;
  final List<ExplainedLine> lines;
  final int? remaining;
}

class BlankExercise {
  const BlankExercise({
    required this.maskedLines,
    required this.expectedTokens,
  });

  final List<String> maskedLines;
  final List<String> expectedTokens;
}

enum PracticeMode {
  blanks('Fill in the Blanks'),
  ordering('Line Ordering'),
  rewrite('Full Rewrite');

  const PracticeMode(this.label);
  final String label;
}

final explainCodeServiceProvider = Provider<ExplainCodeService>((ref) {
  return ExplainCodeService(ref);
});

/// Auto-detects programming language from pasted code.
String detectCodeLanguage(String code) {
  final lower = code.toLowerCase();
  if (lower.contains('package:flutter') ||
      lower.contains('statelesswidget') ||
      lower.contains('consumerwidget') ||
      lower.contains('widget build(')) {
    return 'dart';
  }
  if (lower.contains('<html') ||
      lower.contains('<nav') ||
      lower.contains('<div') ||
      lower.contains('<form')) {
    return 'html';
  }
  if (lower.contains('def ') && lower.contains(':')) {
    return 'python';
  }
  if (lower.contains('app.get(') ||
      lower.contains('app.post(') ||
      lower.contains('express()')) {
    return 'express';
  }
  if (lower.contains('const ') ||
      lower.contains('let ') ||
      lower.contains('function ') ||
      lower.contains('console.log')) {
    return 'javascript';
  }
  return 'javascript';
}

/// Splits [code] into sections of at most [maxLinesPerSection] lines so long
/// snippets are never silently truncated.
List<({int startLine, String code})> splitCodeIntoSections(
  String code, {
  int maxLinesPerSection = 25,
}) {
  final allLines = code.replaceAll('\r\n', '\n').split('\n');
  final sections = <({int startLine, String code})>[];
  for (var i = 0; i < allLines.length; i += maxLinesPerSection) {
    final end = (i + maxLinesPerSection).clamp(0, allLines.length);
    sections.add((
      startLine: i + 1,
      code: allLines.sublist(i, end).join('\n'),
    ));
  }
  return sections;
}

/// Builds a fill-in-the-blanks exercise from non-empty lines.
BlankExercise buildFillInTheBlanks(String code) {
  final lines = code
      .replaceAll('\r\n', '\n')
      .split('\n')
      .where((l) => l.trim().isNotEmpty)
      .take(6)
      .toList();

  final maskedLines = <String>[];
  final expectedTokens = <String>[];
  final tokenRe = RegExp(r'[A-Za-z_][A-Za-z0-9_]{2,}');

  for (final line in lines) {
    if (expectedTokens.length < 4) {
      final matches = tokenRe.allMatches(line).toList();
      if (matches.isNotEmpty) {
        final pick = matches.length > 1 ? matches[1] : matches.first;
        final token = pick.group(0)!;
        expectedTokens.add(token);
        maskedLines.add(line.replaceRange(pick.start, pick.end, '___'));
        continue;
      }
    }
    maskedLines.add(line);
  }

  return BlankExercise(
    maskedLines: maskedLines,
    expectedTokens: expectedTokens,
  );
}

String _normalizeToken(String s) {
  var t = s.trim().replaceAll('"', "'");
  if (t == 'let' || t == 'var') return 'const';
  return t;
}

/// Accepts exact or semantically equivalent tokens (e.g. quotes, let/const/var).
bool isBlankAnswerValid(String userAnswer, String expectedToken) {
  if (userAnswer.trim().isEmpty) return false;
  return _normalizeToken(userAnswer) == _normalizeToken(expectedToken);
}

/// Builds an out-of-order list of non-empty lines for ordering practice.
List<String> buildShuffledLines(String code) {
  final lines = code
      .replaceAll('\r\n', '\n')
      .split('\n')
      .where((l) => l.trim().isNotEmpty)
      .toList();
  if (lines.length < 2) return lines;
  return [...lines.sublist(1), lines.first];
}

/// Checks whether [userLines] matches [originalLines] (trimmed).
bool isLineOrderingValid(List<String> userLines, List<String> originalLines) {
  if (userLines.length != originalLines.length) return false;
  for (var i = 0; i < originalLines.length; i++) {
    if (userLines[i].trim() != originalLines[i].trim()) return false;
  }
  return true;
}

String _normalizeCodeForRewrite(String code) {
  return code
      .replaceAll('\r\n', '\n')
      .split('\n')
      .map((l) => l.replaceFirst(RegExp(r'//.*$'), '').trim())
      .where((l) => l.isNotEmpty)
      .map(
        (l) => l
            .replaceAll('"', "'")
            .replaceAll(RegExp(r'\b(let|var)\b'), 'const')
            .replaceAll(RegExp(r';+$'), '')
            .replaceAll(RegExp(r'\s+'), ' '),
      )
      .join('\n');
}

/// Evaluates a full rewrite, accepting valid alternative syntax/formatting
/// (different quote style, let/const/var, optional semicolons, whitespace,
/// or equivalent structural shape).
bool evaluateFullRewrite(String userCode, String originalCode) {
  final normUser = _normalizeCodeForRewrite(userCode);
  final normOrig = _normalizeCodeForRewrite(originalCode);
  if (normUser.isEmpty || normOrig.isEmpty) return false;
  if (normUser == normOrig) return true;

  // Structural fallback: same line count and matching key keywords/calls.
  final userLines = normUser.split('\n');
  final origLines = normOrig.split('\n');
  if (userLines.length == origLines.length) {
    final keywords = RegExp(r'\b(const|function|return|if|for|while|class|import|await|console\.log|print|Widget)\b');
    final origKw = keywords.allMatches(normOrig).map((m) => m.group(0)!).toList();
    final userKw = keywords.allMatches(normUser).map((m) => m.group(0)!).toList();
    if (origKw.isNotEmpty && origKw.join(',') == userKw.join(',')) {
      return true;
    }
  }
  return false;
}

class ExplainCodeService {
  const ExplainCodeService(this._ref);

  final Ref _ref;

  Future<ExplainCodeResult> explainCode({
    required String code,
    required String language,
    int sectionSize = 25,
  }) async {
    final auth = _ref.read(authProvider).value;
    if (auth == null || !auth.isSignedIn || auth.token == null) {
      throw StateError('Sign in on Profile to use Explain My Code.');
    }

    final resolvedLang = language == 'auto'
        ? detectCodeLanguage(code)
        : language;

    // Send the entire snippet in a single /ai/explain request so explaining a
    // long file only consumes 1 daily AI quota unit instead of 1 per 25 lines.
    final res = await _ref.read(apiClientProvider).request(
      method: 'POST',
      baseUrl: auth.baseUrl,
      path: '/ai/explain',
      token: auth.token,
      body: {
        'code': code,
        'language': resolvedLang,
        'startLine': 1,
      },
    );

    final summaries = <String>[];
    final summary = (res['summary'] as String?)?.trim() ?? '';
    if (summary.isNotEmpty) summaries.add(summary);
    final remaining = res['remaining'] as int?;

    final allLines = <ExplainedLine>[];
    final rawLines = (res['lines'] as List<dynamic>?) ?? const [];
    for (final item in rawLines) {
      final m = item as Map<String, dynamic>;
      allLines.add(
        ExplainedLine(
          lineNumber: (m['lineNumber'] as int?) ?? 1,
          code: (m['code'] as String?) ?? '',
          explanation: (m['explanation'] as String?) ?? '',
        ),
      );
    }

    return ExplainCodeResult(
      language: resolvedLang,
      summaries: summaries,
      lines: allLines,
      remaining: remaining,
    );
  }

  Future<({String answer, int? remaining})> askFollowUp({
    required String code,
    required String language,
    required String question,
    int? lineNumber,
    String? lineCode,
  }) async {
    final auth = _ref.read(authProvider).value;
    if (auth == null || !auth.isSignedIn || auth.token == null) {
      throw StateError('Sign in on Profile to ask follow-up questions.');
    }

    final res = await _ref.read(apiClientProvider).request(
      method: 'POST',
      baseUrl: auth.baseUrl,
      path: '/ai/followup',
      token: auth.token,
      body: {
        'code': code,
        'language': language,
        'question': question,
        'lineNumber': ?lineNumber,
        'lineCode': ?lineCode,
      },
    );

    return (
      answer: (res['answer'] as String?) ?? '',
      remaining: res['remaining'] as int?,
    );
  }
}
