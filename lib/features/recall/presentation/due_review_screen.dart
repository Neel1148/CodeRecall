import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/challenge.dart';
import '../../../shared/models/lesson.dart';
import '../../../shared/widgets/app_card.dart';
import '../../learn/data/lesson_catalog.dart';
import '../../playground/presentation/widgets/code_mirror_editor.dart';
import '../../progress/state/active_time_tracker.dart';
import '../../progress/state/progress_state.dart';
import '../state/recall_state.dart';
import 'widgets/recall_check_runner.dart';

/// Walks through due and weak [MemoryCard]s in order, supporting both
/// lesson quiz cards and coding recall challenge cards.
class DueReviewScreen extends ConsumerStatefulWidget {
  const DueReviewScreen({super.key});

  @override
  ConsumerState<DueReviewScreen> createState() => _DueReviewScreenState();
}

class _DueReviewScreenState extends ConsumerState<DueReviewScreen> {
  static const List<({String name, String lang})> _files = [
    (name: 'index.html', lang: 'html'),
    (name: 'style.css', lang: 'css'),
    (name: 'script.js', lang: 'js'),
  ];

  late final ProgressNotifier _progressNotifier;
  late final ActiveTimeTracker _activeTracker;
  final CodeMirrorController _editorController = CodeMirrorController();
  final RecallCheckRunnerController _checkRunnerController =
      RecallCheckRunnerController();

  List<MemoryCard> _queue = const [];
  bool _initialized = false;
  int _currentIndex = 0;

  // Lesson quiz card state
  int? _selectedOption;
  bool _lessonSubmitted = false;

  // Challenge card state
  int _selectedFileIndex = 0;
  String _userHtml = '';
  String _userCss = '';
  String _userJs = '';
  bool _challengeSubmitting = false;
  List<CheckResult>? _challengeResults;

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

  void _initQueueIfNeeded(UserProgress progress) {
    if (_initialized) return;
    _initialized = true;
    final now = ref.read(clockProvider)();
    _queue = progress.dueOrWeakCardsAt(now);
  }

  Lesson? _lessonForTopic(String topicId) {
    for (final lesson in LessonCatalog.all) {
      if (lesson.id == topicId) return lesson;
    }
    return null;
  }

  Challenge? _challengeForTopic(String topicId) {
    for (final challenge in ref.read(allChallengesProvider)) {
      if (challenge.id == topicId) return challenge;
    }
    return null;
  }

  Future<void> _advanceCard() async {
    _activeTracker.flushAndContinue();
    setState(() {
      _currentIndex += 1;
      _selectedOption = null;
      _lessonSubmitted = false;
      _selectedFileIndex = 0;
      _userHtml = '';
      _userCss = '';
      _userJs = '';
      _challengeSubmitting = false;
      _challengeResults = null;
    });
    await _editorController.setDocument('', _files[0].lang);
  }

  String _codeForTab(int index) {
    return switch (index) {
      0 => _userHtml,
      1 => _userCss,
      _ => _userJs,
    };
  }

  void _onCodeChanged(String code) {
    switch (_selectedFileIndex) {
      case 0:
        _userHtml = code;
      case 1:
        _userCss = code;
      default:
        _userJs = code;
    }
  }

  Future<void> _selectTab(int index) async {
    if (index == _selectedFileIndex) return;
    setState(() => _selectedFileIndex = index);
    await _editorController.setDocument(_codeForTab(index), _files[index].lang);
  }

  Future<void> _submitLessonQuiz(Lesson lesson) async {
    if (_selectedOption == null || _lessonSubmitted) return;
    _activeTracker.flushAndContinue();
    setState(() => _lessonSubmitted = true);
    final passed = _selectedOption == lesson.recallCheck.correctIndex ? 1 : 0;
    if (passed == 1) {
      await _progressNotifier.completeLesson(lesson.id);
    }
    await _progressNotifier.recordRecall(
      topicId: lesson.id,
      title: lesson.title,
      passed: passed,
      total: 1,
    );
  }

  Future<void> _submitChallenge(Challenge challenge) async {
    if (_challengeSubmitting) return;
    _activeTracker.flushAndContinue();
    setState(() => _challengeSubmitting = true);

    final results = await _checkRunnerController.evaluate(
      challenge: challenge,
      html: _userHtml,
      css: _userCss,
      js: _userJs,
    );
    final passedCount = results.where((r) => r.passed).length;

    await _progressNotifier.recordRecall(
      topicId: challenge.id,
      title: challenge.title,
      passed: passedCount,
      total: results.length,
    );

    if (!mounted) return;
    setState(() {
      _challengeSubmitting = false;
      _challengeResults = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progressAsync = ref.watch(progressProvider);
    final progress = progressAsync.value;
    if (progress != null) {
      _initQueueIfNeeded(progress);
    }

    if (progress == null && progressAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Due Today')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_queue.isEmpty || _currentIndex >= _queue.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Due Today')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: AppCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                    size: 44,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _queue.isEmpty
                        ? 'All caught up!'
                        : 'Review complete!',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _queue.isEmpty
                        ? 'No due or weak cards right now.'
                        : 'Reviewed ${_queue.length} card(s) in order.',
                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => context.pop(),
                      child: const Text('Back to Home'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final card = _queue[_currentIndex];
    final lesson = _lessonForTopic(card.topicId);
    final challenge = lesson == null ? _challengeForTopic(card.topicId) : null;
    final positionLabel = 'Card ${_currentIndex + 1} of ${_queue.length}';

    return Scaffold(
      appBar: AppBar(
        title: Text(card.title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                positionLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
            ),
          ),
        ],
      ),
      body: lesson != null
          ? _buildLessonQuizBody(lesson)
          : challenge != null
              ? _buildChallengeBody(challenge)
              : _buildUnknownCardBody(card),
    );
  }

  Widget _buildLessonQuizBody(Lesson lesson) {
    final isCorrect =
        _lessonSubmitted && _selectedOption == lesson.recallCheck.correctIndex;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${lesson.trackTitle.toUpperCase()} • LESSON QUIZ',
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
              Text(
                lesson.recallCheck.question,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 12),
              ...List.generate(lesson.recallCheck.options.length, (idx) {
                final selected = _selectedOption == idx;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _lessonSubmitted
                        ? null
                        : () => setState(() => _selectedOption = idx),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.accent.withValues(alpha: 0.16)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected ? AppColors.accent : AppColors.border,
                        ),
                      ),
                      child: Text(
                        lesson.recallCheck.options[idx],
                        style: AppTheme.codeStyle(
                          fontSize: 12.5,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              if (!_lessonSubmitted)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _selectedOption == null
                        ? null
                        : () => _submitLessonQuiz(lesson),
                    child: const Text('Check Answer'),
                  ),
                )
              else ...[
                Text(
                  isCorrect
                      ? 'Correct! Interval updated.'
                      : 'Incorrect — scheduled for another review.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isCorrect ? AppColors.success : AppColors.error,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _advanceCard,
                    child: Text(
                      _currentIndex + 1 < _queue.length
                          ? 'Next Card'
                          : 'Finish Review',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChallengeBody(Challenge challenge) {
    final results = _challengeResults;
    return Column(
      children: [
        RecallCheckRunner(controller: _checkRunnerController),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: AppCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  challenge.description,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.text),
                ),
                if (results != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${results.where((r) => r.passed).length} / ${results.length} checks passed',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            children: List.generate(_files.length, (index) {
              final file = _files[index];
              final selected = index == _selectedFileIndex;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(
                    file.name,
                    style: AppTheme.codeStyle(
                      fontSize: 12,
                      color: selected ? AppColors.text : AppColors.muted,
                    ),
                  ),
                  selected: selected,
                  selectedColor: AppColors.accent.withValues(alpha: 0.25),
                  backgroundColor: AppColors.card,
                  side: BorderSide(
                    color: selected ? AppColors.accent : AppColors.border,
                  ),
                  onSelected: (_) => _selectTab(index),
                ),
              );
            }),
          ),
        ),
        Expanded(
          child: CodeMirrorEditor(
            key: ValueKey('due-editor-${challenge.id}-$_currentIndex'),
            controller: _editorController,
            initialCode: '',
            language: _files[_selectedFileIndex].lang,
            onChanged: _onCodeChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            width: double.infinity,
            child: results == null
                ? ElevatedButton(
                    onPressed: _challengeSubmitting
                        ? null
                        : () => _submitChallenge(challenge),
                    child: Text(
                      _challengeSubmitting ? 'Checking...' : 'Submit Check',
                    ),
                  )
                : ElevatedButton(
                    onPressed: _advanceCard,
                    child: Text(
                      _currentIndex + 1 < _queue.length
                          ? 'Next Card'
                          : 'Finish Review',
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnknownCardBody(MemoryCard card) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                card.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _advanceCard,
                child: const Text('Next Card'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
