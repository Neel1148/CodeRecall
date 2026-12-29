class DartDiagnostic {
  const DartDiagnostic({
    required this.severity, // 'error' | 'warning' | 'info'
    required this.message,
    this.line,
  });

  final String severity;
  final String message;
  final int? line;
}

/// Offline deterministic Dart syntax & Flutter widget structure analyzer.
abstract final class LocalDartAnalyzer {
  static List<DartDiagnostic> analyze(String code) {
    final diagnostics = <DartDiagnostic>[];
    if (code.trim().isEmpty) {
      diagnostics.add(
        const DartDiagnostic(
          severity: 'warning',
          message: 'Editor is empty. Write a StatelessWidget or build() method.',
        ),
      );
      return diagnostics;
    }

    // Check balanced delimiters (), {}, []
    final stack = <({String ch, int line})>[];
    const pairs = {')': '(', '}': '{', ']': '['};
    final lines = code.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final lineNum = i + 1;
      final line = lines[i];
      for (var j = 0; j < line.length; j++) {
        final ch = line[j];
        if (ch == '(' || ch == '{' || ch == '[') {
          stack.add((ch: ch, line: lineNum));
        } else if (pairs.containsKey(ch)) {
          if (stack.isEmpty || stack.last.ch != pairs[ch]) {
            diagnostics.add(
              DartDiagnostic(
                severity: 'error',
                line: lineNum,
                message: 'Unexpected closing "$ch" on line $lineNum.',
              ),
            );
          } else {
            stack.removeLast();
          }
        }
      }
    }

    for (final unclosed in stack) {
      diagnostics.add(
        DartDiagnostic(
          severity: 'error',
          line: unclosed.line,
          message: 'Unclosed "${unclosed.ch}" opened on line ${unclosed.line}.',
        ),
      );
    }

    if (!code.contains('Widget build(') && !code.contains('void main(')) {
      diagnostics.add(
        const DartDiagnostic(
          severity: 'warning',
          message: 'No Widget build(BuildContext context) or main() found.',
        ),
      );
    }

    if (diagnostics.isEmpty) {
      diagnostics.add(
        const DartDiagnostic(
          severity: 'info',
          message: 'No syntax or structure issues found.',
        ),
      );
    }

    return diagnostics;
  }
}
