import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../state/playground_state.dart';

/// Collapsible console drawer displaying logs, warnings, and runtime errors.
class ConsolePanel extends StatelessWidget {
  const ConsolePanel({
    super.key,
    required this.entries,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onClear,
  });

  final List<ConsoleEntry> entries;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final errorCount = entries.where((e) => e.level == 'error').length;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onToggleExpand,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                children: [
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_up_rounded,
                    size: 18,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'CONSOLE (${entries.length})',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.muted,
                    ),
                  ),
                  if (errorCount > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$errorCount err',
                        style: AppTheme.codeStyle(
                          fontSize: 10,
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (entries.isNotEmpty)
                    GestureDetector(
                      onTap: onClear,
                      child: const Text(
                        'Clear',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Container(
              height: 110,
              width: double.infinity,
              color: AppColors.background,
              child: entries.isEmpty
                  ? Center(
                      child: Text(
                        'No console output yet.',
                        style: AppTheme.codeStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(8),
                      itemCount: entries.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 8, color: AppColors.border),
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final color = switch (entry.level) {
                          'error' => AppColors.error,
                          'warn' => const Color(0xFFB45309),
                          'info' => AppColors.accent,
                          _ => AppColors.text,
                        };
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '[${entry.level}] ',
                              style: AppTheme.codeStyle(
                                fontSize: 11,
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                entry.message,
                                style: AppTheme.codeStyle(
                                  fontSize: 11.5,
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
        ],
      ),
    );
  }
}
