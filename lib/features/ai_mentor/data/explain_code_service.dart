import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../auth/state/auth_state.dart';

class AiConversationTurn {
  const AiConversationTurn({required this.role, required this.content});

  final String role; // 'user' | 'assistant'
  final String content;

  Map<String, String> toJson() => {'role': role, 'content': content};
}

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

class ExplainedBlock {
  const ExplainedBlock({
    required this.startLine,
    required this.endLine,
    required this.title,
    required this.code,
    required this.explanation,
  });

  final int startLine;
  final int endLine;
  final String title;
  final String code;
  final String explanation;
}

/// Groups individual explained lines into logical multi-line code blocks
/// (e.g. imports block, brace-delimited blocks, or contiguous statement groups).
List<ExplainedBlock> groupLinesIntoBlocks(List<ExplainedLine> lines) {
  if (lines.isEmpty) return const [];
  final blocks = <ExplainedBlock>[];
  var current = <ExplainedLine>[];
  var braceDepth = 0;
  var inImports = false;

  void flush() {
    if (current.isEmpty) return;
    final start = current.first.lineNumber;
    final end = current.last.lineNumber;
    final firstTrim = current.first.code.trim();
    final isImportBlock = current.every(
      (l) =>
          l.code.trim().startsWith('import ') ||
          l.code.trim().startsWith('export ') ||
          l.code.trim().isEmpty,
    );
    final title = isImportBlock
        ? 'Imports & Dependencies'
        : firstTrim.startsWith('class ')
            ? 'Class Definition'
            : (firstTrim.contains('Widget build') || firstTrim.startsWith('return '))
                ? 'UI / Return Block'
                : 'Code Block';

    final meaningfulNotes = current
        .map((l) => l.explanation.trim())
        .where((e) => e.isNotEmpty && !RegExp(r'^Line \d+ in ').hasMatch(e))
        .toSet()
        .toList();

    final summary = meaningfulNotes.isNotEmpty
        ? meaningfulNotes.join(' ')
        : isImportBlock
            ? 'Brings in required packages and modules used by this file.'
            : 'Executes this logical block of statements.';

    blocks.add(
      ExplainedBlock(
        startLine: start,
        endLine: end,
        title: title,
        code: current.map((l) => '${l.lineNumber}: ${l.code}').join('\n'),
        explanation: summary,
      ),
    );
    current = [];
  }

  for (final line in lines) {
    final trimmed = line.code.trim();
    final isImport = trimmed.startsWith('import ') || trimmed.startsWith('export ');

    if (current.isNotEmpty && inImports && !isImport && trimmed.isNotEmpty) {
      flush();
      inImports = false;
    }

    if (trimmed.isEmpty && braceDepth == 0) {
      flush();
      inImports = false;
      continue;
    }

    if (current.isEmpty) {
      inImports = isImport;
    }
    current.add(line);

    for (final ch in trimmed.split('')) {
      if (ch == '{') braceDepth++;
      if (ch == '}' && braceDepth > 0) braceDepth--;
    }

    if (!inImports && braceDepth == 0 && current.length >= 6) {
      flush();
    }
  }
  flush();
  return blocks;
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
    try {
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
    } on ApiException catch (e) {
      if (e.statusCode == 503 || e.statusCode == 504) {
        return _fallbackExplain(code: code, language: resolvedLang);
      }
      rethrow;
    }
  }

  Future<({String answer, int? remaining, String? intent, String? source})>
      askFollowUp({
    required String code,
    String? selectedCode,
    required String language,
    required String question,
    int? lineNumber,
    String? lineCode,
    String? conversationId,
    List<AiConversationTurn> history = const [],
  }) async {
    final auth = _ref.read(authProvider).value;
    if (auth == null || !auth.isSignedIn || auth.token == null) {
      throw StateError('Sign in on Profile to ask follow-up questions.');
    }

    final cleanHistory = history
        .where((t) =>
            (t.role == 'user' || t.role == 'assistant') &&
            t.content.trim().isNotEmpty)
        .map((t) => t.toJson())
        .toList();

    final effectiveSelected = (selectedCode ?? '').trim();
    if (kDebugMode) {
      debugPrint(
        '[CodeRecall AI] followup request '
        'conv=${conversationId ?? "new"} lang=$language '
        'history=${cleanHistory.length} '
        'selectedChars=${effectiveSelected.length} '
        'line=${lineNumber ?? "-"} '
        'q="${question.replaceAll('\n', ' ').trim()}"',
      );
    }

    final res = await _ref.read(apiClientProvider).request(
      method: 'POST',
      baseUrl: auth.baseUrl,
      path: '/ai/followup',
      token: auth.token,
      body: {
        'code': effectiveSelected.isNotEmpty ? effectiveSelected : code,
        if (effectiveSelected.isNotEmpty) 'selectedCode': effectiveSelected,
        'language': language,
        'question': question,
        'lineNumber': ?lineNumber,
        'lineCode': ?lineCode,
        if (conversationId != null && conversationId.isNotEmpty)
          'conversationId': conversationId,
        if (cleanHistory.isNotEmpty) 'history': cleanHistory,
      },
    );

    final answer = (res['answer'] as String?)?.trim() ?? '';
    if (answer.isEmpty) {
      throw const ApiException(
        502,
        'AI returned an empty response. Please retry.',
      );
    }

    final intent = res['intent'] as String?;
    final source = res['source'] as String?;
    if (kDebugMode) {
      debugPrint(
        '[CodeRecall AI] followup response '
        'conv=${conversationId ?? "new"} source=${source ?? "?"} '
        'intent=${intent ?? "?"} chars=${answer.length}',
      );
    }

    return (
      answer: answer,
      remaining: res['remaining'] as int?,
      intent: intent,
      source: source,
    );
  }

  ExplainCodeResult _fallbackExplain({
    required String code,
    required String language,
  }) {
    final rawLines = code.split('\n');
    final explained = <ExplainedLine>[];
    for (var i = 0; i < rawLines.length; i++) {
      explained.add(
        ExplainedLine(
          lineNumber: i + 1,
          code: rawLines[i],
          explanation: _describeLine(rawLines[i], language),
        ),
      );
    }
    return ExplainCodeResult(
      language: language,
      summaries: [
        'Line-by-line explanation ($language, ${rawLines.length} lines) — generated with built-in analyzer while local AI server is offline.',
      ],
      lines: explained,
      remaining: null,
    );
  }

  String _describeLine(String line, String language) {
    final t = line.trim();
    if (t.isEmpty) return 'Blank spacing line for readability.';
    if (t.startsWith('//') || t.startsWith('#') || t.startsWith('<!--')) {
      return 'Comment explaining the code for developers; ignored at runtime.';
    }
    if (t == '}' || t == '};' || t == ');' || t == ']') {
      return 'Closes the current code block, widget, or argument list.';
    }
    if (t.startsWith('import ')) {
      return 'Imports external module/package symbols into this file.';
    }
    if (t.contains('Icon(')) {
      return 'Renders a Material icon widget with the specified icon, color, or size.';
    }
    if (t.contains('child:')) {
      return 'Passes a single nested child widget into the parent widget.';
    }
    if (t.contains('children:')) {
      return 'Provides a list of child widgets laid out by the parent.';
    }
    if (t.contains('Text(')) {
      return 'Displays styled text on screen.';
    }
    if (t.contains('setState(')) {
      return 'Updates widget state and schedules a UI rebuild.';
    }
    if (t.contains('class ')) {
      return 'Declares a class blueprint defining properties and methods.';
    }
    if (t.contains('Widget build(')) {
      return 'Builds and returns the widget tree for this UI component.';
    }
    if (t.contains('const ') || t.contains('final ') || t.contains('let ') || t.contains('var ')) {
      return 'Declares a variable binding to store a value or reference.';
    }
    if (t.contains('function ') || t.contains('=>')) {
      return 'Defines a reusable function or arrow callback.';
    }
    if (t.contains('async') || t.contains('await')) {
      return 'Handles asynchronous operations without blocking execution.';
    }
    if (t.contains('console.log') || t.contains('print(')) {
      return 'Outputs a value to the console for inspection or debugging.';
    }
    if (t.startsWith('<') && t.endsWith('>')) {
      return 'HTML/JSX markup element defining page structure.';
    }
    return 'Executes a $language statement or configuration expression.';
  }
}
