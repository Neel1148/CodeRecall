import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/challenge.dart';
import '../../../shared/widgets/app_card.dart';
import '../../ai_mentor/presentation/ai_mentor_sheet.dart';
import '../../playground/presentation/widgets/code_mirror_editor.dart';
import '../data/challenge_catalog.dart';
import '../state/recall_state.dart';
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

  String _userHtml = '';
  String _userCss = '';
  String _userJs = '';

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
    setState(() => _submitting = true);

    final results = await _checkRunnerController.evaluate(
      challenge: challenge,
      html: _userHtml,
      css: _userCss,
      js: _userJs,
    );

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

  @override
  Widget build(BuildContext context) {
    final challenge = ChallengeCatalog.byId(widget.targetId);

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

          // Empty Recall CodeMirror 6 Editor + quick-symbol key row
          Expanded(
            child: CodeMirrorEditor(
              controller: _editorController,
              initialCode: '',
              language: _files[_selectedFileIndex].lang,
              onChanged: _onCodeChanged,
            ),
          ),
        ],
      ),
    );
  }
}
