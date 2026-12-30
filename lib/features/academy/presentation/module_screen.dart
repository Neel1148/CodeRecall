import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../state/academy_state.dart';
import 'widgets/academy_widgets.dart';

/// D. Module Screen: module description, offline download action, lessons list
/// with completion status and prerequisite lock indicators.
class ModuleScreen extends ConsumerWidget {
  const ModuleScreen({
    super.key,
    required this.courseId,
    required this.moduleId,
  });

  final String courseId;
  final String moduleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AcademyPalette.of(context);
    final coursesAsync = ref.watch(academyCoursesProvider);
    final progress = ref.watch(academyProgressProvider).value;
    final completedIds = progress?.completedLessonIds.toSet() ?? <String>{};
    final downloadedIds = progress?.downloadedLessonIds.toSet() ?? <String>{};

    return Scaffold(
      appBar: AppBar(title: const Text('Module')),
      body: coursesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (courses) {
          final course = courses.firstWhere(
            (c) => c.id == courseId || c.slug == courseId,
            orElse: () => courses.first,
          );
          final module = course.modules.firstWhere(
            (m) => m.id == moduleId,
            orElse: () => course.modules.first,
          );
          final allDownloaded = module.lessons.every(
            (l) => downloadedIds.contains(l.id),
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AcademyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (module.sectionTitle ?? course.title).toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      module.title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      module.description,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: p.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: allDownloaded
                          ? null
                          : () async {
                              await ref
                                  .read(academyProgressProvider.notifier)
                                  .downloadModule(module);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Module saved for offline reading',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: Icon(
                        allDownloaded
                            ? Icons.offline_pin_rounded
                            : Icons.download_for_offline_outlined,
                      ),
                      label: Text(
                        allDownloaded
                            ? 'Available Offline'
                            : 'Download Module Offline',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Lessons (${module.lessons.length})',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 10),
              ...module.lessons.map((lesson) {
                final done = completedIds.contains(lesson.id);
                final prereqMet =
                    lesson.prerequisiteLessonId == null ||
                    completedIds.contains(lesson.prerequisiteLessonId) ||
                    lesson.orderIndex <= 2;
                final isOffline = downloadedIds.contains(lesson.id);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AcademyCard(
                    onTap: () => context.push(
                      '${AppRoutes.academyLesson}?id=${lesson.id}',
                    ),
                    borderColor: done
                        ? p.success.withValues(alpha: 0.45)
                        : null,
                    child: Row(
                      children: [
                        Icon(
                          done
                              ? Icons.check_circle_rounded
                              : prereqMet
                              ? Icons.play_circle_outline_rounded
                              : Icons.lock_outline_rounded,
                          color: done
                              ? p.success
                              : prereqMet
                              ? p.accent
                              : p.muted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lesson.title,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.text,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${lesson.estimatedMinutes} min • ${lesson.difficulty}${prereqMet ? '' : ' • Complete previous lesson recommended'}',
                                style: TextStyle(fontSize: 12, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        if (isOffline)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Icon(
                              Icons.offline_pin_rounded,
                              size: 16,
                              color: p.success,
                            ),
                          ),
                        Icon(Icons.chevron_right_rounded, color: p.muted),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
