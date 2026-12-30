import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../progress/state/active_time_tracker.dart';
import '../../progress/state/progress_state.dart';
import '../data/lesson_catalog.dart';

/// Displays a single lesson: Explanation, Example, Exercise, and Recall Check.
class LessonDetailScreen extends ConsumerStatefulWidget {
  const LessonDetailScreen({super.key, this.lessonId});

  final String? lessonId;

  @override
  ConsumerState<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends ConsumerState<LessonDetailScreen> {
  int? _selectedOption;
  bool _submitted = false;
  late final ProgressNotifier _progressNotifier;
  late final ActiveTimeTracker _activeTracker;

  @override
  void initState() {
    super.initState();
    _progressNotifier = ref.read(progressProvider.notifier);
    _activeTracker = ActiveTimeTracker(
      now: ref.read(clockProvider),
      onFlush: (elapsed) => _progressNotifier.recordActiveTime(elapsed),
    )..start();
  }

  @override
  void dispose() {
    _activeTracker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lesson = LessonCatalog.byId(widget.lessonId);
    final progress = ref.watch(progressProvider).value ?? const UserProgress();
    final isCompleted = progress.completedLessonIds.contains(lesson.id);
    final isCorrect =
        _submitted && _selectedOption == lesson.recallCheck.correctIndex;

    return Scaffold(
      appBar: AppBar(
        title: Text(lesson.title),
        actions: [
          if (isCompleted)
            const Padding(
              padding: EdgeInsets.only(right: 14),
              child: Icon(Icons.check_circle_rounded, color: AppColors.success),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            lesson.trackTitle.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 10),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EXPLANATION',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  lesson.explanation,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.text,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EXAMPLE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Text(
                    lesson.example,
                    style: AppTheme.codeStyle(
                      fontSize: 12.5,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EXERCISE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  lesson.exercise,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.text,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            borderColor: AppColors.accent.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RECALL CHECK',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  lesson.recallCheck.question,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 10),
                ...List.generate(lesson.recallCheck.options.length, (idx) {
                  final opt = lesson.recallCheck.options[idx];
                  final selected = _selectedOption == idx;
                  Color border = AppColors.border;
                  if (_submitted) {
                    if (idx == lesson.recallCheck.correctIndex) {
                      border = AppColors.success;
                    } else if (selected) {
                      border = AppColors.error;
                    }
                  } else if (selected) {
                    border = AppColors.accent;
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _submitted
                          ? null
                          : () => setState(() => _selectedOption = idx),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          opt,
                          style: AppTheme.codeStyle(
                            fontSize: 12.5,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _selectedOption == null
                        ? null
                        : () async {
                            _activeTracker.flushAndContinue();
                            setState(() => _submitted = true);
                            final passed =
                                _selectedOption ==
                                    lesson.recallCheck.correctIndex
                                ? 1
                                : 0;
                            if (passed == 1) {
                              await ref
                                  .read(progressProvider.notifier)
                                  .completeLesson(lesson.id);
                            }
                            await ref
                                .read(progressProvider.notifier)
                                .recordRecall(
                                  topicId: lesson.id,
                                  title: lesson.title,
                                  passed: passed,
                                  total: 1,
                                );
                          },
                    child: Text(
                      _submitted
                          ? (isCorrect
                                ? 'Correct! Lesson Completed'
                                : 'Scheduled for Review')
                          : 'Check Answer',
                    ),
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
