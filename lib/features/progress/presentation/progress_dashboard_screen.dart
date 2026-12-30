import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../state/progress_state.dart';

/// Progress Dashboard: 12-week calendar heatmap, accuracy by topic, and weakest concepts.
class ProgressDashboardScreen extends ConsumerWidget {
  const ProgressDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.read(clockProvider)();
    final progress = (ref.watch(progressProvider).value ?? const UserProgress())
        .normalizeForDate(now);
    final activityMap = progress.activityByLocalDay(now, days: 84);
    final topics = progress.accuracyByTopic();
    final weakest = progress.weakestConcepts(limit: 5);

    return Scaffold(
      appBar: AppBar(title: const Text('Progress Dashboard')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'ACTIVITY HEATMAP (LAST 12 WEEKS)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CalendarHeatmap(now: now, counts: activityMap),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Text(
                      'Less',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                    const SizedBox(width: 6),
                    for (final level in [0, 1, 2, 4])
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _heatColor(level),
                            borderRadius: BorderRadius.circular(2),
                            border: Border.all(
                              color: AppColors.border.withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(width: 6),
                    const Text(
                      'More',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const Text(
            'ACCURACY BY TOPIC',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          if (topics.isEmpty)
            AppCard(
              child: const Text(
                'Complete lessons or recall challenges to see topic accuracy.',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            )
          else
            AppCard(
              child: Column(
                children: topics.map((t) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.title,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text,
                                ),
                              ),
                            ),
                            Text(
                              '${t.accuracyPercent}% (${t.passed}/${t.total})',
                              style: AppTheme.codeStyle(
                                fontSize: 11.5,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: (t.accuracyPercent / 100).clamp(0.0, 1.0),
                            minHeight: 7,
                            backgroundColor: AppColors.trackBg,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              t.accuracyPercent >= 80
                                  ? AppColors.success
                                  : AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 20),

          const Text(
            'WEAKEST CONCEPTS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          if (weakest.isEmpty)
            AppCard(
              child: const Text(
                'No weak concepts recorded yet.',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            )
          else
            ...weakest.map(
              (w) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        w.accuracyPercent < 80
                            ? Icons.priority_high_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 18,
                        color: w.accuracyPercent < 80
                            ? AppColors.error
                            : AppColors.success,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          w.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      Text(
                        '${w.accuracyPercent}%',
                        style: AppTheme.codeStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: w.accuracyPercent < 80
                              ? AppColors.error
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Color _heatColor(int count) {
  if (count <= 0) return AppColors.trackBg;
  if (count == 1) return AppColors.accent.withValues(alpha: 0.35);
  if (count <= 3) return AppColors.accent.withValues(alpha: 0.65);
  return AppColors.accent;
}

class _CalendarHeatmap extends StatelessWidget {
  const _CalendarHeatmap({required this.now, required this.counts});

  final DateTime now;
  final Map<DateTime, int> counts;

  @override
  Widget build(BuildContext context) {
    final today = DateTime(now.year, now.month, now.day);
    const weeks = 12;
    const daysTotal = weeks * 7;
    final start = today.subtract(const Duration(days: daysTotal - 1));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(weeks, (w) {
          return Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Column(
              children: List.generate(7, (d) {
                final day = start.add(Duration(days: w * 7 + d));
                final count = counts[day] ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Tooltip(
                    message:
                        '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}: $count review(s)',
                    child: Container(
                      key: Key(
                        'heatmap-${day.year}-${day.month}-${day.day}',
                      ),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: _heatColor(count),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: AppColors.border.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}
