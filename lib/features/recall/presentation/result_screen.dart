import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/challenge.dart';
import '../../../shared/widgets/app_card.dart';
import '../data/challenge_catalog.dart';
import '../data/recall_check_evaluator.dart';
import '../state/recall_state.dart';

/// Operation for a single line in a line-by-line diff.
enum DiffOp { same, userOnly, referenceOnly }

/// Single line entry produced by [computeLineDiff].
class DiffLine {
  const DiffLine({
    required this.op,
    required this.text,
    this.userLineNumber,
    this.refLineNumber,
  });

  final DiffOp op;
  final String text;
  final int? userLineNumber;
  final int? refLineNumber;
}

/// Computes a line-by-line LCS diff between [userCode] and [referenceCode].
List<DiffLine> computeLineDiff(String userCode, String referenceCode) {
  final userLines = userCode.isEmpty
      ? const <String>[]
      : userCode.replaceAll('\r\n', '\n').split('\n');
  final refLines = referenceCode.isEmpty
      ? const <String>[]
      : referenceCode.replaceAll('\r\n', '\n').split('\n');

  final m = userLines.length;
  final n = refLines.length;
  final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));

  for (var i = m - 1; i >= 0; i--) {
    for (var j = n - 1; j >= 0; j--) {
      if (userLines[i] == refLines[j]) {
        dp[i][j] = 1 + dp[i + 1][j + 1];
      } else {
        dp[i][j] = dp[i + 1][j] >= dp[i][j + 1] ? dp[i + 1][j] : dp[i][j + 1];
      }
    }
  }

  final out = <DiffLine>[];
  var i = 0;
  var j = 0;
  while (i < m && j < n) {
    if (userLines[i] == refLines[j]) {
      out.add(
        DiffLine(
          op: DiffOp.same,
          text: userLines[i],
          userLineNumber: i + 1,
          refLineNumber: j + 1,
        ),
      );
      i++;
      j++;
    } else if (dp[i + 1][j] >= dp[i][j + 1]) {
      out.add(
        DiffLine(
          op: DiffOp.userOnly,
          text: userLines[i],
          userLineNumber: i + 1,
        ),
      );
      i++;
    } else {
      out.add(
        DiffLine(
          op: DiffOp.referenceOnly,
          text: refLines[j],
          refLineNumber: j + 1,
        ),
      );
      j++;
    }
  }
  while (i < m) {
    out.add(
      DiffLine(
        op: DiffOp.userOnly,
        text: userLines[i],
        userLineNumber: i + 1,
      ),
    );
    i++;
  }
  while (j < n) {
    out.add(
      DiffLine(
        op: DiffOp.referenceOnly,
        text: refLines[j],
        refLineNumber: j + 1,
      ),
    );
    j++;
  }
  return out;
}

/// Result screen: shows which deterministic checks passed, then a mobile-friendly
/// line-by-line diff between user's code and the reference code.
class ResultScreen extends ConsumerStatefulWidget {
  const ResultScreen({super.key, this.targetId});

  final String? targetId;

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  static const List<String> _files = ['index.html', 'style.css', 'script.js'];
  int _selectedFileIndex = 0;

  @override
  Widget build(BuildContext context) {
    final submission = ref.watch(latestRecallSubmissionProvider);
    final allChallenges = ref.watch(allChallengesProvider);
    final challenge =
        submission?.challenge ??
        allChallenges.firstWhere(
          (c) => c.id == widget.targetId,
          orElse: () => ChallengeCatalog.byId(widget.targetId),
        );
    final results = submission?.results ?? const <CheckResult>[];
    final passedCount = submission?.passedCount ?? 0;
    final totalCount = results.isNotEmpty
        ? results.length
        : challenge.checks.length;
    final allPassed = results.isNotEmpty && passedCount == totalCount;

    final isSingleFile = challenge.kind != ChallengeKind.web;
    final userCode = isSingleFile
        ? (submission?.userJs ?? '')
        : switch (_selectedFileIndex) {
            0 => submission?.userHtml ?? '',
            1 => submission?.userCss ?? '',
            _ => submission?.userJs ?? '',
          };

    final originalCode = isSingleFile
        ? challenge.referenceJs
        : switch (_selectedFileIndex) {
            0 => challenge.referenceHtml,
            1 => challenge.referenceCss,
            _ => challenge.referenceJs,
          };

    return Scaffold(
      appBar: AppBar(title: Text('Result: ${challenge.title}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Score summary
          AppCard(
            borderColor: (allPassed ? AppColors.success : AppColors.accent)
                .withValues(alpha: 0.5),
            child: Row(
              children: [
                Icon(
                  allPassed
                      ? Icons.check_circle_rounded
                      : Icons.fact_check_rounded,
                  color: allPassed ? AppColors.success : AppColors.secondary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$passedCount / $totalCount checks passed',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        allPassed
                            ? 'Great recall! All checks passed — your code is valid even if it differs from the reference.'
                            : 'Review the failed checks below. Different code can still be correct as long as the checks pass.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Checks list
          const Text(
            'DETERMINISTIC CHECKS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              children: (results.isNotEmpty
                      ? results
                      : challenge.checks
                            .map((c) => CheckResult(check: c, passed: false))
                            .toList())
                  .map(
                    (res) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            res.passed
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            size: 18,
                            color: res.passed
                                ? AppColors.success
                                : AppColors.error,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              res.check.label,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 20),

          // Code comparison
          const Text(
            'YOUR CODE VS ORIGINAL',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          if (!isSingleFile)
            Row(
              children: List.generate(_files.length, (index) {
                final selected = index == _selectedFileIndex;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      _files[index],
                      style: AppTheme.codeStyle(
                        fontSize: 12,
                        color: selected ? AppColors.text : AppColors.muted,
                      ),
                    ),
                    selected: selected,
                    selectedColor: AppColors.accent.withValues(alpha: 0.25),
                    backgroundColor: AppColors.card,
                    side: BorderSide(
                      color: selected ? AppColors.accent : AppColors.border,
                    ),
                    onSelected: (_) => setState(() => _selectedFileIndex = index),
                  ),
                );
              }),
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              child: ChoiceChip(
                label: Text(
                  challenge.kind == ChallengeKind.flutter
                      ? 'main.dart'
                      : 'index.js',
                  style: AppTheme.codeStyle(fontSize: 12, color: AppColors.text),
                ),
                selected: true,
                selectedColor: AppColors.accent.withValues(alpha: 0.25),
                backgroundColor: AppColors.card,
                side: const BorderSide(color: AppColors.accent),
                onSelected: (_) {},
              ),
            ),
          const SizedBox(height: 6),
          const Text(
            'Note: Different code can still be correct if all checks pass.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          if (isSingleFile) ...[
            const SizedBox(height: 4),
            Text(
              RecallCheckEvaluator.limitNoteFor(challenge.kind),
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 10),
          _LineDiffView(
            key: ValueKey('line-diff-$_selectedFileIndex'),
            lines: computeLineDiff(userCode, originalCode),
          ),
        ],
      ),
    );
  }
}

class _LineDiffView extends StatelessWidget {
  const _LineDiffView({super.key, required this.lines});

  final List<DiffLine> lines;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              _LegendChip(label: '+ Yours', color: AppColors.secondary),
              SizedBox(width: 8),
              _LegendChip(label: '- Reference', color: AppColors.accent),
              SizedBox(width: 8),
              _LegendChip(label: '= Match', color: AppColors.muted),
            ],
          ),
          const SizedBox(height: 10),
          if (lines.isEmpty)
            Text(
              '// (empty)',
              style: AppTheme.codeStyle(fontSize: 11.5, color: AppColors.muted),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: lines.map((line) {
                  final (prefix, bg, prefixColor) = switch (line.op) {
                    DiffOp.userOnly => (
                      '+',
                      AppColors.secondary.withValues(alpha: 0.14),
                      AppColors.secondary,
                    ),
                    DiffOp.referenceOnly => (
                      '-',
                      AppColors.accent.withValues(alpha: 0.14),
                      AppColors.accent,
                    ),
                    DiffOp.same => (
                      ' ',
                      Colors.transparent,
                      AppColors.muted,
                    ),
                  };
                  final lineNo =
                      (line.userLineNumber ?? line.refLineNumber ?? 0)
                          .toString()
                          .padLeft(2, ' ');

                  return Container(
                    color: bg,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      '$lineNo $prefix ${line.text}',
                      style: AppTheme.codeStyle(
                        fontSize: 11.5,
                        color: line.op == DiffOp.same
                            ? AppColors.text
                            : AppColors.text,
                      ).copyWith(
                        decoration: TextDecoration.none,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
