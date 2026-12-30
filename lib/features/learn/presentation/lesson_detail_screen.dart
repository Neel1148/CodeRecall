import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/lesson.dart';
import '../../../shared/widgets/app_card.dart';
import '../../auth/state/auth_state.dart';
import '../../progress/state/active_time_tracker.dart';
import '../../progress/state/progress_state.dart';
import '../../recall/data/challenge_generator_service.dart';
import '../../recall/state/recall_state.dart';
import '../data/lesson_catalog.dart';

/// Displays a single lesson: Explanation, Example, Exercise, Recall Check,
/// and Chapter-based Practice / Custom Challenge & Quiz generator.
class LessonDetailScreen extends ConsumerStatefulWidget {
  const LessonDetailScreen({super.key, this.lessonId});

  final String? lessonId;

  @override
  ConsumerState<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends ConsumerState<LessonDetailScreen> {
  int? _selectedOption;
  bool _submitted = false;

  final TextEditingController _focusController = TextEditingController();
  bool _generatingPractice = false;
  GeneratedChapterPractice? _generatedPractice;
  final Map<int, int> _practiceSelections = {};
  final Set<int> _practiceRevealed = {};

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
    _focusController.dispose();
    _activeTracker.dispose();
    super.dispose();
  }

  Future<void> _generateChapterPractice(Lesson lesson) async {
    if (_generatingPractice) return;
    setState(() => _generatingPractice = true);
    try {
      final auth = ref.read(authProvider).value;
      final generator = ChallengeGeneratorService(ref.read(apiClientProvider));
      final generated = await generator.generateFromLesson(
        lesson: lesson,
        focusPrompt: _focusController.text.trim(),
        baseUrl: auth?.isSignedIn == true ? auth?.baseUrl : null,
        token: auth?.isSignedIn == true ? auth?.token : null,
      );
      await ref
          .read(customChallengesProvider.notifier)
          .saveChallenge(generated.challenge);
      if (!mounted) return;
      setState(() {
        _generatedPractice = generated;
        _practiceSelections.clear();
        _practiceRevealed.clear();
      });
    } finally {
      if (mounted) setState(() => _generatingPractice = false);
    }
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
            lesson.chapterTitle.isNotEmpty
                ? '${lesson.trackTitle.toUpperCase()} • CH ${lesson.chapterNumber}: ${lesson.chapterTitle.toUpperCase()}'
                : lesson.trackTitle.toUpperCase(),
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
          const SizedBox(height: 14),
          AppCard(
            borderColor: AppColors.secondary.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CHAPTER TASK & CUSTOM PRACTICE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Practice ${lesson.trackTitle} (${lesson.chapterTitle.isNotEmpty ? lesson.chapterTitle : lesson.title}) in Recall or generate a custom challenge & quiz.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.muted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('practice-chapter-button'),
                    onPressed: () {
                      final targetId = lesson.challengeId;
                      if (targetId != null && targetId.isNotEmpty) {
                        context.go('${AppRoutes.recall}?id=$targetId');
                      } else {
                        _generateChapterPractice(lesson);
                      }
                    },
                    icon: const Icon(Icons.code_rounded, size: 18),
                    label: Text('Practice ${lesson.trackTitle} Chapter Task'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('custom-focus-field'),
                  controller: _focusController,
                  decoration: InputDecoration(
                    labelText: 'Custom topic focus (optional)',
                    hintText:
                        'e.g. ${lesson.practiceKeywords.isNotEmpty ? lesson.practiceKeywords.join(", ") : lesson.title}',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const Key('generate-chapter-challenge-button'),
                    onPressed: _generatingPractice
                        ? null
                        : () => _generateChapterPractice(lesson),
                    icon: _generatingPractice
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text(
                      _generatingPractice
                          ? 'Generating...'
                          : 'Create Custom Challenge & Quiz',
                    ),
                  ),
                ),
                if (_generatedPractice != null) ...[
                  const SizedBox(height: 14),
                  const Divider(color: AppColors.border, height: 1),
                  const SizedBox(height: 12),
                  Text(
                    _generatedPractice!.challenge.title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _generatedPractice!.challenge.description,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      key: const Key('launch-custom-challenge-button'),
                      onPressed: () => context.go(
                        '${AppRoutes.recall}?id=${_generatedPractice!.challenge.id}',
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Open Custom Challenge in Recall'),
                    ),
                  ),
                  if (_generatedPractice!.practiceQuestions.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'PRACTICE QUESTIONS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(
                      _generatedPractice!.practiceQuestions.length,
                      (qIdx) {
                        final q = _generatedPractice!.practiceQuestions[qIdx];
                        final selectedOpt = _practiceSelections[qIdx];
                        final revealed = _practiceRevealed.contains(qIdx);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${qIdx + 1}. ${q.question}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.text,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ...List.generate(q.options.length, (oIdx) {
                                Color optBorder = AppColors.border;
                                if (revealed) {
                                  if (oIdx == q.correctIndex) {
                                    optBorder = AppColors.success;
                                  } else if (selectedOpt == oIdx) {
                                    optBorder = AppColors.error;
                                  }
                                } else if (selectedOpt == oIdx) {
                                  optBorder = AppColors.accent;
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: revealed
                                        ? null
                                        : () => setState(() {
                                              _practiceSelections[qIdx] = oIdx;
                                              _practiceRevealed.add(qIdx);
                                            }),
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: optBorder),
                                      ),
                                      child: Text(
                                        q.options[oIdx],
                                        style: AppTheme.codeStyle(
                                          fontSize: 12,
                                          color: AppColors.text,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              if (revealed && q.explanation.isNotEmpty)
                                Text(
                                  q.explanation,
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
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
