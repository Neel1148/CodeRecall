import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/challenge.dart';
import '../../../shared/widgets/app_card.dart';
import '../data/challenge_catalog.dart';
import '../state/recall_state.dart';

/// Result screen: shows which deterministic checks passed, then user's code
/// next to the original reference code.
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
    final challenge =
        submission?.challenge ?? ChallengeCatalog.byId(widget.targetId);
    final results = submission?.results ?? const <CheckResult>[];
    final passedCount = submission?.passedCount ?? 0;
    final totalCount = results.isNotEmpty
        ? results.length
        : challenge.checks.length;
    final allPassed = results.isNotEmpty && passedCount == totalCount;

    final userCode = switch (_selectedFileIndex) {
      0 => submission?.userHtml ?? '',
      1 => submission?.userCss ?? '',
      _ => submission?.userJs ?? '',
    };

    final originalCode = switch (_selectedFileIndex) {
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
                            ? 'Great recall! All deterministic DOM checks passed.'
                            : 'Review the failed checks and compare with the reference code below.',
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
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _CodeComparisonBox(
                  title: 'YOUR CODE',
                  code: userCode.isEmpty ? '// (empty)' : userCode,
                  accentColor: AppColors.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CodeComparisonBox(
                  title: 'ORIGINAL',
                  code: originalCode,
                  accentColor: AppColors.accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CodeComparisonBox extends StatelessWidget {
  const _CodeComparisonBox({
    required this.title,
    required this.code,
    required this.accentColor,
  });

  final String title;
  final String code;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              code,
              style: AppTheme.codeStyle(fontSize: 11.5, color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}
