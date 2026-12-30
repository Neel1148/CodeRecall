import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../ai_mentor/presentation/ai_mentor_sheet.dart';
import '../../playground/state/playground_state.dart';
import '../models/academy_models.dart';
import '../state/academy_state.dart';
import 'widgets/academy_widgets.dart';

/// E. Lesson Screen: displays all 14 educational sections, syntax-highlighted code
/// with Copy & Open in Editor, Practice & Quiz CTAs, AI Tutor, Offline download,
/// Previous/Next navigation, and Mark as Completed.
class AcademyLessonScreen extends ConsumerWidget {
  const AcademyLessonScreen({super.key, required this.lessonId});

  final String lessonId;

  Future<void> _openInEditor(
    BuildContext context,
    WidgetRef ref,
    AcademyLesson lesson,
    CodeExample ex,
  ) async {
    final lang = ex.language.toLowerCase();
    if (lang == 'dart' || lang == 'flutter') {
      context.push(AppRoutes.flutterStudio);
      return;
    }
    if (lesson.courseId == 'course-mern' &&
        (lesson.moduleId.contains('express') ||
            lesson.moduleId.contains('mongo') ||
            lesson.moduleId.contains('node'))) {
      context.push(AppRoutes.backendSandbox);
      return;
    }

    final isReact = lesson.moduleId.contains('react');
    final project = await ref.read(projectsProvider.notifier).createProject(
          name: lesson.title,
          projectType: isReact ? 'react' : 'web',
        );
    final updated = switch (lang) {
      'css' => project.copyWith(css: ex.code),
      'javascript' || 'js' => project.copyWith(js: ex.code),
      _ => project.copyWith(html: ex.code),
    };
    await ref.read(projectsProvider.notifier).saveProject(updated);
    if (context.mounted) {
      context.push('${AppRoutes.playground}?projectId=${updated.id}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AcademyPalette.of(context);
    final coursesAsync = ref.watch(academyCoursesProvider);
    final progress = ref.watch(academyProgressProvider).value;
    final completedIds = progress?.completedLessonIds.toSet() ?? <String>{};
    final downloadedIds = progress?.downloadedLessonIds.toSet() ?? <String>{};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lesson'),
        actions: [
          coursesAsync.whenOrNull(
                data: (courses) {
                  final lesson = _findLesson(courses, lessonId);
                  if (lesson == null) return const SizedBox.shrink();
                  final isDownloaded = downloadedIds.contains(lesson.id);
                  return Row(
                    children: [
                      IconButton(
                        tooltip: 'AI Tutor',
                        icon: Icon(Icons.auto_awesome_rounded, color: p.accent),
                        onPressed: () {
                          final sampleCode = lesson.codeExamples.isNotEmpty
                              ? lesson.codeExamples.first.code
                              : '';
                          showAiMentorSheet(
                            context,
                            topic: '${lesson.title} — ${lesson.simpleExplanation}',
                            code: sampleCode,
                            language: lesson.codeExamples.isNotEmpty
                                ? lesson.codeExamples.first.language
                                : 'text',
                          );
                        },
                      ),
                      IconButton(
                        tooltip: isDownloaded
                            ? 'Saved Offline'
                            : 'Download Offline',
                        icon: Icon(
                          isDownloaded
                              ? Icons.offline_pin_rounded
                              : Icons.download_for_offline_outlined,
                          color: isDownloaded ? p.success : p.muted,
                        ),
                        onPressed: () async {
                          final notifier =
                              ref.read(academyProgressProvider.notifier);
                          if (isDownloaded) {
                            await notifier.removeDownload(lesson.id);
                          } else {
                            await notifier.downloadLesson(lesson);
                          }
                        },
                      ),
                    ],
                  );
                },
              ) ??
              const SizedBox.shrink(),
        ],
      ),
      body: coursesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (courses) {
          final lesson = _findLesson(courses, lessonId);
          if (lesson == null) {
            return const Center(child: Text('Lesson not found.'));
          }
          final isCompleted = completedIds.contains(lesson.id);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // 1. Title & Header
              Row(
                children: [
                  DifficultyPill(difficulty: lesson.difficulty),
                  const SizedBox(width: 8),
                  Text(
                    '${lesson.estimatedMinutes} min • Lesson #${lesson.orderIndex}',
                    style: TextStyle(fontSize: 12, color: p.muted),
                  ),
                  const Spacer(),
                  if (isCompleted)
                    Icon(Icons.check_circle_rounded, color: p.success),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                lesson.title,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 16),

              // 2. Learning Objectives
              _SectionCard(
                title: 'LEARNING OBJECTIVES',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: lesson.objectives
                      .map(
                        (o) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: p.accent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  o,
                                  style: TextStyle(fontSize: 13.5, color: p.text),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),

              // 3. Simple Explanation
              _SectionCard(
                title: 'SIMPLE EXPLANATION',
                child: Text(
                  lesson.simpleExplanation,
                  style: TextStyle(fontSize: 14, height: 1.5, color: p.text),
                ),
              ),
              const SizedBox(height: 12),

              // 4. Detailed Explanation
              _SectionCard(
                title: 'DETAILED EXPLANATION',
                child: Text(
                  lesson.detailedExplanation,
                  style: TextStyle(fontSize: 14, height: 1.5, color: p.text),
                ),
              ),
              const SizedBox(height: 12),

              // 5. Syntax Explanation
              _SectionCard(
                title: 'SYNTAX',
                child: AcademyCodeBlock(
                  title: 'Syntax Pattern',
                  language: lesson.codeExamples.isNotEmpty
                      ? lesson.codeExamples.first.language
                      : 'text',
                  code: lesson.syntaxExplanation,
                ),
              ),
              const SizedBox(height: 12),

              // 6. Code Examples
              ...lesson.codeExamples.map(
                (ex) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AcademyCodeBlock(
                    title: ex.title,
                    language: ex.language,
                    code: ex.code,
                    onOpenInEditor: () => _openInEditor(context, ref, lesson, ex),
                  ),
                ),
              ),

              // 7. Line-by-Line Explanation
              if (lesson.lineByLineExplanation.isNotEmpty) ...[
                _SectionCard(
                  title: 'LINE-BY-LINE BREAKDOWN',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: lesson.lineByLineExplanation
                        .map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.line,
                                  style: TextStyle(
                                    fontFamily: 'JetBrainsMono',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: p.accent,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.explanation,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: p.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 8. Expected Output
              _SectionCard(
                title: 'EXPECTED OUTPUT',
                child: Text(
                  lesson.expectedOutput,
                  style: TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 12.5,
                    color: p.success,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 9. Common Mistakes
              _SectionCard(
                title: 'COMMON MISTAKES',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: lesson.commonMistakes
                      .map(
                        (m) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                size: 16,
                                color: p.warning,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  m,
                                  style: TextStyle(fontSize: 13, color: p.text),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),

              // 10. Practical Examples
              if (lesson.practicalExamples.isNotEmpty) ...[
                ...lesson.practicalExamples.map(
                  (pe) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AcademyCodeBlock(
                      title: pe.title,
                      language: lesson.codeExamples.isNotEmpty
                          ? lesson.codeExamples.first.language
                          : 'text',
                      code: pe.code,
                    ),
                  ),
                ),
              ],

              // 11 & 12. Practice Exercise & Quiz CTAs
              Row(
                children: [
                  if (lesson.exercises.isNotEmpty)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => context.push(
                          '${AppRoutes.academyPractice}?lessonId=${lesson.id}',
                        ),
                        icon: const Icon(Icons.code_rounded),
                        label: const Text('Practice'),
                      ),
                    ),
                  if (lesson.exercises.isNotEmpty && lesson.quiz.isNotEmpty)
                    const SizedBox(width: 10),
                  if (lesson.quiz.isNotEmpty)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push(
                          '${AppRoutes.academyQuiz}?lessonId=${lesson.id}',
                        ),
                        icon: const Icon(Icons.quiz_rounded),
                        label: const Text('Take Quiz'),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // 13. Lesson Summary
              _SectionCard(
                title: 'LESSON SUMMARY',
                child: Text(
                  lesson.summary,
                  style: TextStyle(fontSize: 13.5, height: 1.45, color: p.text),
                ),
              ),
              const SizedBox(height: 12),

              // 14. Next Lesson Recommendation
              _SectionCard(
                title: 'NEXT RECOMMENDATION',
                child: Text(
                  lesson.nextLessonRecommendation,
                  style: TextStyle(fontSize: 13, color: p.muted),
                ),
              ),
              const SizedBox(height: 16),

              // Mark as Completed CTA
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await ref
                        .read(academyProgressProvider.notifier)
                        .completeLesson(lesson);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isCompleted
                                ? 'Lesson already completed!'
                                : '+50 XP! Lesson marked as completed.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: Icon(
                    isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.done_all_rounded,
                  ),
                  label: Text(
                    isCompleted ? 'Completed' : 'Mark as Completed (+50 XP)',
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Previous & Next Lesson buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: lesson.prerequisiteLessonId == null
                          ? null
                          : () => context.pushReplacement(
                              '${AppRoutes.academyLesson}?id=${lesson.prerequisiteLessonId}',
                            ),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Previous'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: lesson.nextLessonId == null
                          ? null
                          : () => context.pushReplacement(
                              '${AppRoutes.academyLesson}?id=${lesson.nextLessonId}',
                            ),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Next Lesson'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  AcademyLesson? _findLesson(List<AcademyCourse> courses, String id) {
    for (final c in courses) {
      for (final l in c.allLessons) {
        if (l.id == id) return l;
      }
    }
    return courses.isNotEmpty && courses.first.allLessons.isNotEmpty
        ? courses.first.allLessons.first
        : null;
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = AcademyPalette.of(context);
    return AcademyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: p.muted,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
