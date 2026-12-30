import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../auth/state/auth_state.dart';
import '../../learn/data/lesson_catalog.dart';
import '../../progress/state/progress_state.dart';

/// Home dashboard in Neo-brutalism style: greeting, active path progress,
/// 2-column popular courses grid, Mon-Fri activity bars, and Continue lesson CTA.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.read(clockProvider)();
    final progress = (ref.watch(progressProvider).value ?? const UserProgress())
        .normalizeForDate(now);
    final dueCards = progress.dueOrWeakCardsAt(now);
    final auth = ref.watch(authProvider).value ?? const AuthState();
    final userName = auth.isSignedIn ? auth.user!.name : 'Developer';
    final totalLessons = LessonCatalog.all.length;
    final completedCount = progress.completedLessonIds.length;
    final pathRatio = totalLessons > 0 ? completedCount / totalLessons : 0.0;

    final nextLesson = LessonCatalog.all.firstWhere(
      (l) => !progress.completedLessonIds.contains(l.id),
      orElse: () => LessonCatalog.all.first,
    );

    final featuredCourses = LessonCatalog.courses.take(4).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('CodeRecall'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border, width: 2),
                ),
                child: Text(
                  'Lv. ${progress.level} • ${progress.streakDays}d',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            'Hello, $userName',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 14),

          // Active Learning Path Card (matches screenshot top card)
          AppCard(
            onTap: () => context.push('${AppRoutes.lesson}?id=${nextLesson.id}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Flutter & MERN Path',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Next: ${nextLesson.title} • $completedCount of $totalLessons done',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pathRatio.clamp(0.08, 1.0),
                    minHeight: 9,
                    backgroundColor: AppColors.trackBg,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Popular courses 2-column grid
          const Text(
            'Popular courses',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: featuredCourses.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.35,
            ),
            itemBuilder: (context, index) {
              final course = featuredCourses[index];
              final doneInCourse = course.chapters
                  .where((c) => progress.completedLessonIds.contains(c.id))
                  .length;
              final nextChapter = course.chapters.firstWhere(
                (c) => !progress.completedLessonIds.contains(c.id),
                orElse: () => course.chapters.first,
              );
              return AppCard(
                padding: const EdgeInsets.all(14),
                onTap: () =>
                    context.push('${AppRoutes.lesson}?id=${nextChapter.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      course.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$doneInCourse of ${course.chapters.length} chapters',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Activity Mon-Fri bar chart (matches screenshot)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Activity',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.progressDashboard),
                child: const Text('Dashboard'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ActivityBarChart(dailyMinutes: progress.dailyMinutes),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('explain-code-button'),
              onPressed: () => context.push(AppRoutes.explainCode),
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Explain my code'),
            ),
          ),
          const SizedBox(height: 22),

          // Full-width Neo-brutalist Continue lesson CTA
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.border,
                  offset: Offset(3, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () =>
                    context.push('${AppRoutes.lesson}?id=${nextLesson.id}'),
                child: const Text('Continue lesson'),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Due today review queue button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('due-today-button'),
              onPressed: dueCards.isEmpty
                  ? null
                  : () => context.push(AppRoutes.dueReview),
              icon: const Icon(Icons.replay_rounded, size: 18),
              label: Text(
                dueCards.isEmpty
                    ? 'Due today (0)'
                    : 'Due today (${dueCards.length})',
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('explain-code-button'),
              onPressed: () => context.push(AppRoutes.explainCode),
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Explain my code'),
            ),
          ),
          const SizedBox(height: 22),

          // Recommended Recall Challenge
          const Text(
            'TRACK PROGRESS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          AppCard(
            onTap: () => context.go('${AppRoutes.recall}?id=navbar'),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recommended Challenge',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accent,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Responsive Navigation Bar',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Build a responsive navbar with a logo, three links, and a mobile menu.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityBarChart extends StatelessWidget {
  const _ActivityBarChart({required this.dailyMinutes});

  final int dailyMinutes;

  @override
  Widget build(BuildContext context) {
    final bars = [
      (day: 'Mon', height: 34.0),
      (day: 'Tue', height: 52.0),
      (day: 'Wed', height: 78.0),
      (day: 'Thu', height: 42.0),
      (day: 'Fri', height: (28.0 + dailyMinutes).clamp(28.0, 82.0)),
    ];

    return SizedBox(
      height: 110,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: bars.map((b) {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    height: b.height,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: AppColors.border, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.border,
                          offset: Offset(2, 2),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    b.day,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
