import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../main.dart';
import '../../academy/models/academy_models.dart';
import '../../academy/presentation/widgets/academy_widgets.dart';
import '../../academy/state/academy_state.dart';
import '../../auth/state/auth_state.dart';
import '../../progress/state/progress_state.dart';

/// A. Academy Home Screen: welcome header, Continue Learning, Learning Statistics,
/// Overall Progress, Recommended & Popular Courses, and All 6 Programming Courses.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AcademyPalette.of(context);
    final now = ref.read(clockProvider)();
    final legacyProgress =
        (ref.watch(progressProvider).value ?? const UserProgress())
            .normalizeForDate(now);
    final dueCards = legacyProgress.dueOrWeakCardsAt(now);

    final auth = ref.watch(authProvider).value ?? const AuthState();
    final userName = auth.isSignedIn ? auth.user!.name : 'Developer';
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    final coursesAsync = ref.watch(academyCoursesProvider);
    final academyData = ref.watch(academyProgressProvider).value;
    final completedIds =
        academyData?.completedLessonIds.toSet() ?? <String>{};
    final totalXp = academyData?.totalXp ?? 0;
    final streak = academyData?.streakDays ?? legacyProgress.streakDays;
    final level = academyData?.level ?? legacyProgress.level;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CodeRecall'),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: () => context.push(AppRoutes.academyProgress),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.local_fire_department, size: 16, color: p.secondary),
                    const SizedBox(width: 4),
                    Text(
                      'Lv. $level • ${streak}d',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: p.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: coursesAsync.when(
        loading: () => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Text(
              'Welcome back, $userName',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: p.text,
              ),
            ),
            const SizedBox(height: 12),
            const AcademyCard(
              child: Text('Popular courses'),
            ),
            const SizedBox(height: 12),
            AcademyCard(
              onTap: () => context.push('${AppRoutes.recall}?id=navbar'),
              child: const Text('Responsive Navigation Bar'),
            ),
            if (dueCards.isNotEmpty) ...[
              const SizedBox(height: 12),
              AcademyCard(
                key: const Key('due-today-button'),
                borderColor: p.secondary.withValues(alpha: 0.5),
                onTap: () => context.push(AppRoutes.dueReview),
                child: Row(
                  children: [
                    Icon(Icons.history_edu_rounded, color: p.secondary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Due today (${dueCards.length})',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                    ),
                    Text(
                      'Review',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: p.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        error: (e, _) => Center(child: Text('Error loading academy: $e')),
        data: (courses) {
          final allLessons =
              courses.expand((c) => c.allLessons).toList(growable: false);
          final totalLessons = allLessons.length;
          final completedCount = completedIds.length;
          final overallRatio =
              totalLessons > 0 ? completedCount / totalLessons : 0.0;

          final nextLesson = allLessons.firstWhere(
            (l) => !completedIds.contains(l.id),
            orElse: () => allLessons.first,
          );
          final nextCourse = courses.firstWhere(
            (c) => c.id == nextLesson.courseId,
            orElse: () => courses.first,
          );

          final popularCourses = courses.where((c) => c.isPopular).take(4).toList();
          final recommended = courses.take(3).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Text(
                'Welcome back, $userName',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Learn → Practice → Build Real Projects',
                style: TextStyle(fontSize: 13, color: p.muted),
              ),
              const SizedBox(height: 16),

              // Continue Learning Hero Card
              AcademyCard(
                borderColor: p.accent.withValues(alpha: 0.55),
                onTap: () => context.push(
                  '${AppRoutes.academyLesson}?id=${nextLesson.id}',
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: p.accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'CONTINUE LEARNING',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: p.accent,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          nextCourse.title,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: p.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      nextLesson.title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${nextLesson.estimatedMinutes} min • ${nextLesson.difficulty}',
                      style: TextStyle(fontSize: 12.5, color: p.muted),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: overallRatio.clamp(0.03, 1.0),
                              minHeight: 8,
                              backgroundColor: p.track,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                p.accent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${(overallRatio * 100).round()}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: p.accent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Learning Statistics Row
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: 'Total XP',
                      value: '$totalXp',
                      icon: Icons.bolt_rounded,
                      color: p.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      label: 'Lessons',
                      value: '$completedCount/$totalLessons',
                      icon: Icons.check_circle_outline_rounded,
                      color: p.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      label: 'Quizzes',
                      value: '${academyData?.quizResults.length ?? 0}',
                      icon: Icons.quiz_outlined,
                      color: p.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Recommended Courses
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recommended for you',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: p.text,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.allCourses),
                    child: const Text('See all'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 164,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: recommended.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final c = recommended[index];
                    return SizedBox(
                      width: 230,
                      child: _CourseCompactCard(
                        course: c,
                        completedIds: completedIds,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),

              // Popular Courses Grid
              Text(
                'Popular courses',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: popularCourses.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.12,
                ),
                itemBuilder: (context, index) {
                  return _CourseCompactCard(
                    course: popularCourses[index],
                    completedIds: completedIds,
                  );
                },
              ),
              const SizedBox(height: 22),

              // All 6 Programming Courses
              Text(
                'All 6 programming paths',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 10),
              ...courses.map((course) {
                final done = course.allLessons
                    .where((l) => completedIds.contains(l.id))
                    .length;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AcademyCard(
                    padding: const EdgeInsets.all(14),
                    onTap: () =>
                        context.push('${AppRoutes.courseDetail}?id=${course.id}'),
                    child: Row(
                      children: [
                        LanguageIconBadge(language: course.language, size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                course.title,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: p.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${course.totalModules} modules • ${course.totalLessons} lessons • ${course.estimatedHours}h',
                                style: TextStyle(fontSize: 12, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '$done/${course.totalLessons}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: p.accent,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: p.muted,
                        ),
                      ],
                    ),
                  ),
                );
              }),

              if (dueCards.isNotEmpty) ...[
                const SizedBox(height: 12),
                AcademyCard(
                  key: const Key('due-today-button'),
                  borderColor: p.secondary.withValues(alpha: 0.5),
                  onTap: () => context.push(AppRoutes.dueReview),
                  child: Row(
                    children: [
                      Icon(Icons.history_edu_rounded, color: p.secondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Due today (${dueCards.length})',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                        ),
                      ),
                      Text(
                        'Review',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: p.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              AcademyCard(
                onTap: () => context.push('${AppRoutes.recall}?id=navbar'),
                child: Row(
                  children: [
                    Icon(Icons.code_rounded, color: p.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RECALL CHALLENGE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Responsive Navigation Bar',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: p.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: p.muted),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AcademyCard(
                borderColor: p.accent.withValues(alpha: 0.45),
                onTap: () => context.push(AppRoutes.explainCode),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: p.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI CODE EXPLANATION',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Explain My Code (Line-by-Line AI)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: p.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: p.muted),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AcademyCard(
                borderColor: p.secondary.withValues(alpha: 0.45),
                onTap: () => context.push(AppRoutes.aiChat),
                child: Row(
                  children: [
                    Icon(Icons.forum_rounded, color: p.secondary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI CODING ASSISTANT',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: p.secondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Chat with CodeRecall AI',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: p.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: p.muted),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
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
    final p = AcademyPalette.of(context);
    return AcademyCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: p.text,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 11, color: p.muted)),
        ],
      ),
    );
  }
}

class _CourseCompactCard extends StatelessWidget {
  const _CourseCompactCard({
    required this.course,
    required this.completedIds,
  });

  final AcademyCourse course;
  final Set<String> completedIds;

  @override
  Widget build(BuildContext context) {
    final p = AcademyPalette.of(context);
    final done = course.allLessons
        .where((l) => completedIds.contains(l.id))
        .length;
    final ratio = course.totalLessons > 0 ? done / course.totalLessons : 0.0;

    return AcademyCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push('${AppRoutes.courseDetail}?id=${course.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LanguageIconBadge(language: course.language, size: 32),
              const Spacer(),
              DifficultyPill(difficulty: course.difficulty),
            ],
          ),
          const Spacer(),
          Text(
            course.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: p.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${course.totalModules} modules • ${course.totalLessons} lessons',
            style: TextStyle(fontSize: 11.5, color: p.muted),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              backgroundColor: p.track,
              valueColor: AlwaysStoppedAnimation<Color>(p.accent),
            ),
          ),
        ],
      ),
    );
  }
}
