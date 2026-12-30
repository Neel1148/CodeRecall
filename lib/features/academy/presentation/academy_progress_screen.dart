import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../state/academy_state.dart';
import 'widgets/academy_widgets.dart';

/// H. Progress Screen: enrolled/completed courses, completed lessons, streak,
/// XP & level, quiz scores, course-wise progress, achievement badges,
/// certificates, and offline sync status.
class AcademyProgressScreen extends ConsumerWidget {
  const AcademyProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AcademyPalette.of(context);
    final coursesAsync = ref.watch(academyCoursesProvider);
    final progressAsync = ref.watch(academyProgressProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Learning Progress'),
        actions: [
          IconButton(
            tooltip: 'Sync offline progress',
            icon: const Icon(Icons.cloud_sync_outlined),
            onPressed: () async {
              final ok = await ref
                  .read(academyProgressProvider.notifier)
                  .syncPendingProgress();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Progress synced with server!'
                          : 'Offline or not signed in — saved locally.',
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: coursesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (courses) {
          final data = progressAsync.value;
          if (data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final completedSet = data.completedLessonIds.toSet();
          final badges =
              ref.read(academyProgressProvider.notifier).computeBadges(data);
          final completedCourses = courses.where((c) {
            final ids = c.allLessons.map((l) => l.id).toSet();
            return ids.isNotEmpty && ids.every(completedSet.contains);
          }).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // Summary Grid
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.7,
                children: [
                  _MetricCard(
                    label: 'Total XP (Lv.${data.level})',
                    value: '${data.totalXp}',
                    icon: Icons.bolt_rounded,
                    color: p.accent,
                  ),
                  _MetricCard(
                    label: 'Current Streak',
                    value: '${data.streakDays} day(s)',
                    icon: Icons.local_fire_department_rounded,
                    color: p.secondary,
                  ),
                  _MetricCard(
                    label: 'Enrolled / Completed',
                    value: '${data.enrolledCourseIds.length} / $completedCourses',
                    icon: Icons.school_rounded,
                    color: p.success,
                  ),
                  _MetricCard(
                    label: 'Lessons Done',
                    value: '${data.completedLessonIds.length}',
                    icon: Icons.check_circle_outline_rounded,
                    color: p.accent,
                  ),
                ],
              ),
              if (data.pendingLessonIds.isNotEmpty ||
                  data.pendingQuizzes.isNotEmpty) ...[
                const SizedBox(height: 12),
                AcademyCard(
                  borderColor: p.warning,
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off_rounded, color: p.warning),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${data.pendingLessonIds.length} lesson(s) & ${data.pendingQuizzes.length} quiz(zes) queued for sync.',
                          style: TextStyle(fontSize: 12.5, color: p.text),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),

              // Course-wise progress
              Text(
                'Course-wise Progress',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 10),
              ...courses.map((c) {
                final done =
                    c.allLessons.where((l) => completedSet.contains(l.id)).length;
                final ratio = c.totalLessons > 0 ? done / c.totalLessons : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AcademyCard(
                    onTap: () =>
                        context.push('${AppRoutes.courseDetail}?id=${c.id}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            LanguageIconBadge(language: c.language, size: 32),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                c.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: p.text,
                                ),
                              ),
                            ),
                            Text(
                              '$done/${c.totalLessons}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: p.accent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor: p.track,
                            valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 18),

              // Achievement Badges
              Text(
                'Achievement Badges',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: badges.map((b) {
                  return SizedBox(
                    width: 160,
                    child: AcademyCard(
                      padding: const EdgeInsets.all(12),
                      borderColor: b.earned ? p.accent : p.border,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            b.earned
                                ? Icons.workspace_premium_rounded
                                : Icons.lock_outline_rounded,
                            color: b.earned ? p.accent : p.muted,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            b.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: b.earned ? p.text : p.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            b.description,
                            style: TextStyle(fontSize: 11, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              // Certificates
              if (data.certificates.isNotEmpty) ...[
                Text(
                  'Certificates',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 10),
                ...data.certificates.map(
                  (cert) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AcademyCard(
                      borderColor: p.success,
                      child: Row(
                        children: [
                          Icon(Icons.verified_rounded, color: p.success, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cert.courseTitle,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: p.text,
                                  ),
                                ),
                                Text(
                                  'Code: ${cert.certificateCode}',
                                  style: TextStyle(fontSize: 12, color: p.muted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],

              // Recent Quiz Scores
              if (data.quizResults.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Recent Quiz Scores',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 10),
                ...data.quizResults.take(8).map(
                  (q) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AcademyCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(
                            q.passed ? Icons.check_circle : Icons.cancel_outlined,
                            color: q.passed ? p.success : p.error,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              q.lessonId,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: p.text,
                              ),
                            ),
                          ),
                          Text(
                            '${q.score}/${q.total} (${q.percent}%)',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: q.passed ? p.success : p.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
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
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 4),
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
