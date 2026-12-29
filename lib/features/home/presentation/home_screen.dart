import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../auth/state/auth_state.dart';
import '../../learn/data/lesson_catalog.dart';
import '../../progress/state/progress_state.dart';

/// Home dashboard: live daily goal, streak, level, Flutter & MERN progress,
/// weak topics, continue learning, and recommended challenge.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider).value ?? const UserProgress();
    final auth = ref.watch(authProvider).value ?? const AuthState();
    final dailyTarget = auth.activeOnboarding.dailyTargetMinutes;
    final weakCards = progress.dueOrWeakCards;

    final nextLesson = LessonCatalog.all.firstWhere(
      (l) => !progress.completedLessonIds.contains(l.id),
      orElse: () => LessonCatalog.all.first,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.5),
                ),
              ),
              child: const Icon(
                Icons.code_rounded,
                size: 18,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 10),
            const Text('CodeRecall'),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Write it. Run it. Understand it. Remember it.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),

          // Daily Goal, Streak, Level
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'DAILY GOAL',
                  value: '${progress.dailyMinutes} / ${dailyTarget}m',
                  icon: Icons.timer_outlined,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  label: 'STREAK',
                  value: '${progress.streakDays}d',
                  icon: Icons.local_fire_department_rounded,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  label: 'LEVEL',
                  value: 'Lv. ${progress.level}',
                  icon: Icons.bolt_rounded,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Track Progress
          const _SectionHeader(title: 'TRACK PROGRESS'),
          const SizedBox(height: 10),
          AppCard(
            child: Column(
              children: [
                _TrackProgressRow(
                  title: 'Flutter & Dart',
                  subtitle: 'Dart, Widgets, Riverpod',
                  progress: progress.trackProgress('flutter'),
                  color: AppColors.secondary,
                ),
                const SizedBox(height: 14),
                _TrackProgressRow(
                  title: 'MERN Stack',
                  subtitle: 'HTML/CSS, JS, React, Node, Express, MongoDB',
                  progress: progress.trackProgress('mern'),
                  color: AppColors.accent,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Weak Topics
          const _SectionHeader(title: 'WEAK TOPICS'),
          const SizedBox(height: 10),
          if (weakCards.isEmpty)
            const Text(
              'No weak topics flagged yet — complete a lesson or recall check.',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: weakCards
                  .map((c) => _TopicChip(label: c.title))
                  .toList(),
            ),
          const SizedBox(height: 20),

          // Continue Learning
          const _SectionHeader(title: 'CONTINUE LEARNING'),
          const SizedBox(height: 10),
          AppCard(
            onTap: () => context.push('${AppRoutes.lesson}?id=${nextLesson.id}'),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nextLesson.trackTitle,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        nextLesson.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Recommended Challenge
          const _SectionHeader(title: 'RECOMMENDED CHALLENGE'),
          const SizedBox(height: 10),
          AppCard(
            borderColor: AppColors.accent.withValues(alpha: 0.45),
            onTap: () => context.go('${AppRoutes.recall}?id=navbar'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'HTML / CSS / JS',
                        style: AppTheme.codeStyle(
                          fontSize: 11,
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'Rebuild',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Responsive Navigation Bar',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Build a responsive navbar with a logo, three links, and a mobile menu.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackProgressRow extends StatelessWidget {
  const _TrackProgressRow({
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.color,
  });

  final String title;
  final String subtitle;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const Spacer(),
            Text(
              '${(progress * 100).round()}%',
              style: AppTheme.codeStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: AppColors.surface,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.text,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: AppColors.muted,
      ),
    );
  }
}
