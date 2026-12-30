import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/challenge.dart';
import '../../../shared/widgets/app_card.dart';
import '../../ai_mentor/presentation/ai_mentor_sheet.dart';
import '../../auth/state/auth_state.dart';
import '../../learn/data/lesson_catalog.dart';
import '../../playground/presentation/widgets/code_mirror_editor.dart';
import '../data/challenge_catalog.dart';
import '../data/challenge_generator_service.dart';
import '../data/recall_check_evaluator.dart';
import '../state/recall_state.dart';
import '../../progress/state/active_time_tracker.dart';
import '../../progress/state/progress_state.dart';
import 'widgets/recall_check_runner.dart';

/// Recall screen: shows requirements, hides original code until submit,
/// provides an empty CodeMirror 6 editor, and runs deterministic DOM checks.
class RecallScreen extends ConsumerStatefulWidget {
  const RecallScreen({super.key, this.targetId});

  final String? targetId;

  @override
  ConsumerState<RecallScreen> createState() => _RecallScreenState();
}

class _RecallScreenState extends ConsumerState<RecallScreen> {
  static const List<({String name, String lang})> _files = [
    (name: 'index.html', lang: 'html'),
    (name: 'style.css', lang: 'css'),
    (name: 'script.js', lang: 'js'),
  ];

  final CodeMirrorController _editorController = CodeMirrorController();
  final RecallCheckRunnerController _checkRunnerController =
      RecallCheckRunnerController();

  int _selectedFileIndex = 0;
  bool _requirementsExpanded = true;
  bool _submitting = false;
  int _hintsUsed = 0;
  late String _selectedChallengeId;
  RecallLevel _selectedLevel = RecallLevel.hard;

  static const int _defaultTimerSeconds = 5 * 60;
  bool _timerEnabled = false;
  int _remainingSeconds = _defaultTimerSeconds;
  Timer? _countdownTimer;

  String _userHtml = '';
  String _userCss = '';
  String _userJs = '';

  late final ProgressNotifier _progressNotifier;
  late final ActiveTimeTracker _activeTracker;

  @override
  void initState() {
    super.initState();
    _selectedChallengeId = ChallengeCatalog.byId(widget.targetId).id;
    _applyStarterForLevel(_selectedLevel, updateEditor: false);
    _progressNotifier = ref.read(progressProvider.notifier);
    _activeTracker = ActiveTimeTracker(
      now: ref.read(clockProvider),
      onFlush: (elapsed) => _progressNotifier.recordActiveTime(elapsed),
    )..start();
  }

  void _applyStarterForLevel(RecallLevel level, {bool updateEditor = true}) {
    final challenges = ref.read(allChallengesProvider);
    final challenge = challenges.firstWhere(
      (c) => c.id == _selectedChallengeId,
      orElse: () => ChallengeCatalog.byId(_selectedChallengeId),
    );
    final starter = challenge.starterFor(level);
    _userHtml = starter.html;
    _userCss = starter.css;
    _userJs = starter.js;
    if (challenge.kind != ChallengeKind.web) {
      _selectedFileIndex = 2;
    }
    if (updateEditor) {
      _editorController.setDocument(
        _codeForTab(_selectedFileIndex),
        _files[_selectedFileIndex].lang,
      );
    }
  }

  Future<void> _selectLevel(RecallLevel level) async {
    if (level == _selectedLevel) return;
    final challenges = ref.read(allChallengesProvider);
    final challenge = challenges.firstWhere(
      (c) => c.id == _selectedChallengeId,
      orElse: () => ChallengeCatalog.byId(_selectedChallengeId),
    );
    final initialTab = challenge.kind == ChallengeKind.web ? 0 : 2;
    setState(() {
      _selectedLevel = level;
      _selectedFileIndex = initialTab;
      _applyStarterForLevel(level, updateEditor: false);
    });
    await _editorController.setDocument(
      _codeForTab(initialTab),
      _files[initialTab].lang,
    );
  }

  void _toggleTimer() {
    if (_timerEnabled) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      setState(() {
        _timerEnabled = false;
        _remainingSeconds = _defaultTimerSeconds;
      });
      return;
    }

    setState(() {
      _timerEnabled = true;
      _remainingSeconds = _defaultTimerSeconds;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _countdownTimer = null;
        setState(() {
          _remainingSeconds = 0;
          _timerEnabled = false;
        });
        _submit(ChallengeCatalog.byId(_selectedChallengeId));
        return;
      }
      setState(() => _remainingSeconds -= 1);
    });
  }

  String _formatRemaining(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  void didUpdateWidget(covariant RecallScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.targetId != oldWidget.targetId) {
      final nextId = ChallengeCatalog.byId(widget.targetId).id;
      if (nextId != _selectedChallengeId) {
        _selectChallenge(nextId);
      }
    }
  }

  Future<void> _selectChallenge(String challengeId) async {
    if (challengeId == _selectedChallengeId) return;
    _activeTracker.flushAndContinue();
    _countdownTimer?.cancel();
    _countdownTimer = null;
    final challenges = ref.read(allChallengesProvider);
    final nextChallenge = challenges.firstWhere(
      (c) => c.id == challengeId,
      orElse: () => ChallengeCatalog.byId(challengeId),
    );
    final initialTab = nextChallenge.kind == ChallengeKind.web ? 0 : 2;
    setState(() {
      _selectedChallengeId = challengeId;
      _selectedFileIndex = initialTab;
      _hintsUsed = 0;
      _timerEnabled = false;
      _remainingSeconds = _defaultTimerSeconds;
      _applyStarterForLevel(_selectedLevel, updateEditor: false);
    });
    await _editorController.setDocument(
      _codeForTab(initialTab),
      _files[initialTab].lang,
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _activeTracker.dispose();
    super.dispose();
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

  Future<void> _submit(Challenge challenge) async {
    if (_submitting) return;
    _activeTracker.flushAndContinue();
    setState(() => _submitting = true);

    final List<CheckResult> results;
    switch (challenge.kind) {
      case ChallengeKind.web:
        results = await _checkRunnerController.evaluate(
          challenge: challenge,
          html: _userHtml,
          css: _userCss,
          js: _userJs,
        );
      case ChallengeKind.flutter:
        results = RecallCheckEvaluator.evaluateFlutter(challenge, _userJs);
      case ChallengeKind.backend:
        final auth = ref.read(authProvider).value;
        results = await RecallCheckEvaluator.evaluateBackend(
          challenge: challenge,
          code: _userJs,
          api: ref.read(apiClientProvider),
          baseUrl: auth?.isSignedIn == true ? auth?.baseUrl : null,
          token: auth?.isSignedIn == true ? auth?.token : null,
        );
    }

    final submission = RecallSubmission(
      challenge: challenge,
      userHtml: _userHtml,
      userCss: _userCss,
      userJs: _userJs,
      results: results,
    );
    ref.read(latestRecallSubmissionProvider.notifier).setSubmission(submission);

    await ref.read(progressProvider.notifier).recordRecall(
      topicId: challenge.id,
      title: challenge.title,
      passed: submission.passedCount,
      total: results.length,
      hintsUsed: _hintsUsed,
    );

    if (!mounted) return;
    setState(() => _submitting = false);
    context.push('${AppRoutes.result}?id=${challenge.id}');
  }

  Future<void> _openCourseChapterGenerator() async {
    final courses = LessonCatalog.courses;
    var selectedCourse = courses.first;
    var selectedChapter = selectedCourse.chapters.first;
    final focusCtrl = TextEditingController();
    var generating = false;

    final generatedChallenge = await showModalBottomSheet<Challenge>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Generate Task from Course & Chapter',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCourse.id,
                    decoration: const InputDecoration(
                      labelText: 'Course',
                      isDense: true,
                    ),
                    items: courses
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.title),
                          ),
                        )
                        .toList(),
                    onChanged: (id) {
                      if (id == null) return;
                      final next = courses.firstWhere((c) => c.id == id);
                      setSheetState(() {
                        selectedCourse = next;
                        selectedChapter = next.chapters.first;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedChapter.id,
                    decoration: const InputDecoration(
                      labelText: 'Chapter',
                      isDense: true,
                    ),
                    items: selectedCourse.chapters
                        .map(
                          (ch) => DropdownMenuItem(
                            value: ch.id,
                            child: Text(
                              'Ch ${ch.chapterNumber}: ${ch.title}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (id) {
                      if (id == null) return;
                      final next = selectedCourse.chapters.firstWhere(
                        (ch) => ch.id == id,
                      );
                      setSheetState(() => selectedChapter = next);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: focusCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Custom focus (optional)',
                      hintText: 'e.g. StatefulWidget counter or Flexbox',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: generating
                          ? null
                          : () async {
                              setSheetState(() => generating = true);
                              final auth = ref.read(authProvider).value;
                              final gen = ChallengeGeneratorService(
                                ref.read(apiClientProvider),
                              );
                              final result = await gen.generateFromLesson(
                                lesson: selectedChapter,
                                focusPrompt: focusCtrl.text.trim(),
                                baseUrl: auth?.isSignedIn == true
                                    ? auth?.baseUrl
                                    : null,
                                token: auth?.isSignedIn == true
                                    ? auth?.token
                                    : null,
                              );
                              await ref
                                  .read(customChallengesProvider.notifier)
                                  .saveChallenge(result.challenge);
                              if (ctx.mounted) {
                                Navigator.of(ctx).pop(result.challenge);
                              }
                            },
                      icon: generating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: Text(
                        generating ? 'Generating...' : 'Create & Start Task',
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    focusCtrl.dispose();

    if (generatedChallenge != null && mounted) {
      await _selectChallenge(generatedChallenge.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allChallenges = ref.watch(allChallengesProvider);
    final challenge = allChallenges.firstWhere(
      (c) => c.id == _selectedChallengeId,
      orElse: () => ChallengeCatalog.byId(_selectedChallengeId),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(challenge.title),
        actions: [
          IconButton(
            tooltip: 'AI Mentor',
            onPressed: () => showAiMentorSheet(
              context,
              topic: challenge.title,
              code: '$_userHtml\n$_userCss\n$_userJs',
              onHintUsed: () => _hintsUsed += 1,
            ),
            icon: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.accent,
              size: 20,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              onPressed: _submitting ? null : () => _submit(challenge),
              icon: _submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded, size: 18),
              label: Text(_submitting ? 'Checking...' : 'Submit'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Off-layout sandboxed check runner
          RecallCheckRunner(controller: _checkRunnerController),

          // Challenge picker + Course/Chapter task generator
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border, width: 2),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        key: const Key('challenge-picker'),
                        value: challenge.id,
                        isExpanded: true,
                        dropdownColor: AppColors.card,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                        items: allChallenges
                            .map(
                              (c) => DropdownMenuItem<String>(
                                value: c.id,
                                child: Text(c.title),
                              ),
                            )
                            .toList(),
                        onChanged: (nextId) {
                          if (nextId != null) {
                            _selectChallenge(nextId);
                          }
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  key: const Key('course-task-generator-button'),
                  tooltip: 'Generate task from course & chapter',
                  onPressed: _openCourseChapterGenerator,
                  icon: const Icon(Icons.school_rounded, size: 20),
                ),
              ],
            ),
          ),

          // Recall level selector + optional timer
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: [
                ...RecallLevel.values.map((level) {
                  final selected = level == _selectedLevel;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: Key('level-${level.name}'),
                      label: Text(
                        level.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected ? AppColors.text : AppColors.muted,
                        ),
                      ),
                      selected: selected,
                      selectedColor: AppColors.accent.withValues(alpha: 0.25),
                      backgroundColor: AppColors.card,
                      side: BorderSide(
                        color: selected ? AppColors.accent : AppColors.border,
                      ),
                      onSelected: (_) => _selectLevel(level),
                    ),
                  );
                }),
                const Spacer(),
                ActionChip(
                  key: const Key('timer-toggle'),
                  avatar: Icon(
                    _timerEnabled
                        ? Icons.timer_rounded
                        : Icons.timer_off_rounded,
                    size: 16,
                    color: _timerEnabled ? AppColors.accent : AppColors.muted,
                  ),
                  label: Text(
                    _timerEnabled
                        ? _formatRemaining(_remainingSeconds)
                        : 'Timer: Off',
                    style: AppTheme.codeStyle(
                      fontSize: 12,
                      color: _timerEnabled ? AppColors.text : AppColors.muted,
                    ),
                  ),
                  backgroundColor: AppColors.card,
                  side: BorderSide(
                    color: _timerEnabled ? AppColors.accent : AppColors.border,
                  ),
                  onPressed: _toggleTimer,
                ),
              ],
            ),
          ),

          // Collapsible Requirements card (original code stays hidden)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: AppCard(
              padding: const EdgeInsets.all(12),
              borderColor: AppColors.accent.withValues(alpha: 0.4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => setState(
                      () => _requirementsExpanded = !_requirementsExpanded,
                    ),
                    child: Row(
                      children: [
                        const Text(
                          'REQUIREMENTS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            '(Original code hidden until submit)',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          _requirementsExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                  ),
                  if (_requirementsExpanded) ...[
                    const SizedBox(height: 8),
                    ...challenge.requirements.map(
                      (req) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '• ',
                              style: TextStyle(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                req,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.text,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (challenge.kind != ChallengeKind.web) ...[
                      const SizedBox(height: 6),
                      Text(
                        RecallCheckEvaluator.limitNoteFor(challenge.kind),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),

          // File tabs
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: challenge.kind == ChallengeKind.web
                  ? List.generate(_files.length, (index) {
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
                    })
                  : [
                      ChoiceChip(
                        label: Text(
                          challenge.kind == ChallengeKind.flutter
                              ? 'main.dart'
                              : 'index.js',
                          style: AppTheme.codeStyle(
                            fontSize: 12,
                            color: AppColors.text,
                          ),
                        ),
                        selected: true,
                        selectedColor: AppColors.accent.withValues(alpha: 0.25),
                        backgroundColor: AppColors.card,
                        side: const BorderSide(color: AppColors.accent),
                        onSelected: (_) {},
                      ),
                    ],
            ),
          ),

          // Recall CodeMirror 6 Editor + quick-symbol key row
          Expanded(
            child: CodeMirrorEditor(
              key: ValueKey(
                'recall-editor-$_selectedChallengeId-${_selectedLevel.name}',
              ),
              controller: _editorController,
              initialCode: _codeForTab(_selectedFileIndex),
              language: _files[_selectedFileIndex].lang,
              onChanged: _onCodeChanged,
            ),
          ),
        ],
      ),
    );
  }
}
