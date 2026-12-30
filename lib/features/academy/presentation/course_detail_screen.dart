import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../state/academy_state.dart';
import 'widgets/academy_widgets.dart';

/// C. Course Details Screen: banner, description, what you'll learn, prerequisites,
/// curriculum grouped by sections/modules, progress, and Start Learning CTA.
class CourseDetailScreen extends ConsumerWidget {
  const CourseDetailScreen({super.key, required this.courseId});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AcademyPalette.of(context);
    final coursesAsync = ref.watch(academyCoursesProvider);
    final progress = ref.watch(academyProgressProvider).value;
    final completedIds = progress?.completedLessonIds.toSet() ?? <String>{};

    return Scaffold(
      appBar: AppBar(title: const Text('Course Details')),
      body: coursesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (courses) {
          final course = courses.firstWhere(
            (c) => c.id == courseId || c.slug == courseId,
            orElse: () => courses.first,
          );
          final allLessons = course.allLessons;
          final doneCount =
              allLessons.where((l) => completedIds.contains(l.id)).length;
          final ratio = course.totalLessons > 0
              ? doneCount / course.totalLessons
              : 0.0;
          final nextLesson = allLessons.firstWhere(
            (l) => !completedIds.contains(l.id),
            orElse: () => allLessons.first,
          );

          // Group modules by sectionTitle (MERN has MongoDB, Express, React, Node, Final Projects)
          final sections = <String?, List<int>>{};
          for (var i = 0; i < course.modules.length; i++) {
            final key = course.modules[i].sectionTitle;
            sections.putIfAbsent(key, () => []).add(i);
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Banner Card
              AcademyCard(
                borderColor: p.accent.withValues(alpha: 0.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        LanguageIconBadge(language: course.language, size: 52),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DifficultyPill(difficulty: course.difficulty),
                              const SizedBox(height: 6),
                              Text(
                                course.title,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: p.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      course.description,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: p.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Text(
                          '${course.totalModules} Modules • ${course.totalLessons} Lessons • ${course.estimatedHours}h',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${(ratio * 100).round()}% complete',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: p.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        backgroundColor: p.track,
                        valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await ref
                              .read(academyProgressProvider.notifier)
                              .enrollInCourse(course.id);
                          if (context.mounted) {
                            context.push(
                              '${AppRoutes.academyLesson}?id=${nextLesson.id}',
                            );
                          }
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          doneCount > 0 ? 'Continue Learning' : 'Start Learning',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // What you'll learn
              AcademyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'What you will learn',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...course.whatYouLearn.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: p.success,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item,
                                style: TextStyle(fontSize: 13, color: p.text),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Prerequisites: ${course.prerequisites.join(", ")}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'Course Curriculum',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 10),

              ...sections.entries.map((entry) {
                final sectionTitle = entry.key;
                final indices = entry.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (sectionTitle != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 8),
                        child: Text(
                          sectionTitle.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: p.accent,
                          ),
                        ),
                      ),
                    ],
                    ...indices.map((idx) {
                      final mod = course.modules[idx];
                      final modDone = mod.lessons
                          .where((l) => completedIds.contains(l.id))
                          .length;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AcademyCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () => context.push(
                            '${AppRoutes.academyModule}?courseId=${course.id}&moduleId=${mod.id}',
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: modDone == mod.lessons.length
                                      ? p.success.withValues(alpha: 0.16)
                                      : p.accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${idx + 1}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: modDone == mod.lessons.length
                                        ? p.success
                                        : p.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      mod.title,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: p.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$modDone/${mod.lessons.length} lessons • ${mod.isProjectModule ? 'Capstone Project' : mod.description}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: p.muted,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
