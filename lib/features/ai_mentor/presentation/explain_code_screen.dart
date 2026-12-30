import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../auth/state/auth_state.dart';
import '../../progress/state/progress_state.dart';
import '../data/explain_code_service.dart';

class _ChatMessage {
  const _ChatMessage({required this.isUser, required this.text});
  final bool isUser;
  final String text;
}

/// "Explain my code" chat screen with sectioned line-by-line explanations,
/// line-tap follow-ups, and an optional practice mode that saves weak parts
/// to spaced review.
class ExplainCodeScreen extends ConsumerStatefulWidget {
  const ExplainCodeScreen({super.key});

  @override
  ConsumerState<ExplainCodeScreen> createState() => _ExplainCodeScreenState();
}

class _ExplainCodeScreenState extends ConsumerState<ExplainCodeScreen> {
  static const List<({String id, String label})> _languages = [
    (id: 'auto', label: 'Auto-detect'),
    (id: 'javascript', label: 'JavaScript'),
    (id: 'dart', label: 'Dart / Flutter'),
    (id: 'html', label: 'HTML / CSS'),
    (id: 'express', label: 'Node / Express'),
    (id: 'python', label: 'Python'),
  ];

  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _followUpController = TextEditingController();
  final TextEditingController _rewriteController = TextEditingController();

  String _selectedLanguage = 'auto';
  bool _loading = false;
  String? _error;
  int? _remaining;

  ExplainCodeResult? _result;
  ExplainedLine? _focusedLine;
  final List<_ChatMessage> _followUps = [];

  // Practice mode state (hidden original code)
  bool _practiceActive = false;
  PracticeMode _practiceMode = PracticeMode.blanks;
  BlankExercise? _blankExercise;
  List<TextEditingController> _blankControllers = [];
  List<String> _orderingLines = [];
  List<String> _originalNonEmptyLines = [];
  String? _practiceFeedback;
  bool _practicePassed = false;

  @override
  void dispose() {
    _codeController.dispose();
    _followUpController.dispose();
    _rewriteController.dispose();
    for (final c in _blankControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _explainCode() async {
    final code = _codeController.text;
    if (code.trim().isEmpty) {
      setState(() => _error = 'Paste some code to explain first.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _result = null;
      _focusedLine = null;
      _followUps.clear();
      _practiceActive = false;
    });

    try {
      final res = await ref.read(explainCodeServiceProvider).explainCode(
        code: code,
        language: _selectedLanguage,
      );
      if (!mounted) return;
      setState(() {
        _result = res;
        _remaining = res.remaining;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendFollowUp() async {
    final question = _followUpController.text.trim();
    final res = _result;
    if (question.isEmpty || res == null || _loading) return;

    setState(() {
      _followUps.add(_ChatMessage(isUser: true, text: question));
      _followUpController.clear();
      _loading = true;
      _error = null;
    });

    try {
      final reply = await ref.read(explainCodeServiceProvider).askFollowUp(
        code: _codeController.text,
        language: res.language,
        question: question,
        lineNumber: _focusedLine?.lineNumber,
        lineCode: _focusedLine?.code,
      );
      if (!mounted) return;
      setState(() {
        _followUps.add(_ChatMessage(isUser: false, text: reply.answer));
        _remaining = reply.remaining ?? _remaining;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _enterPracticeMode() {
    final code = _codeController.text;
    final blanks = buildFillInTheBlanks(code);
    for (final c in _blankControllers) {
      c.dispose();
    }
    _blankControllers = List.generate(
      blanks.expectedTokens.length,
      (_) => TextEditingController(),
    );
    _originalNonEmptyLines = code
        .replaceAll('\r\n', '\n')
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList();
    _orderingLines = buildShuffledLines(code);
    _rewriteController.clear();

    setState(() {
      _practiceActive = true;
      _blankExercise = blanks;
      _practiceFeedback = null;
      _practicePassed = false;
    });
  }

  Future<void> _checkPractice() async {
    final lang = _result?.language ?? detectCodeLanguage(_codeController.text);
    int passed = 0;
    int total = 1;

    switch (_practiceMode) {
      case PracticeMode.blanks:
        final ex = _blankExercise;
        if (ex == null || ex.expectedTokens.isEmpty) {
          passed = 1;
          total = 1;
        } else {
          total = ex.expectedTokens.length;
          for (var i = 0; i < total; i++) {
            if (isBlankAnswerValid(
              _blankControllers[i].text,
              ex.expectedTokens[i],
            )) {
              passed += 1;
            }
          }
        }
      case PracticeMode.ordering:
        total = 1;
        passed = isLineOrderingValid(_orderingLines, _originalNonEmptyLines)
            ? 1
            : 0;
      case PracticeMode.rewrite:
        total = 1;
        passed = evaluateFullRewrite(
          _rewriteController.text,
          _codeController.text,
        )
            ? 1
            : 0;
    }

    final isPass = passed == total;
    await ref.read(progressProvider.notifier).recordRecall(
      topicId: 'explain-$lang',
      title: 'Code Practice ($lang)',
      passed: passed,
      total: total,
    );

    if (!mounted) return;
    setState(() {
      _practicePassed = isPass;
      _practiceFeedback = isPass
          ? 'Passed ($passed/$total)! Great recall.'
          : 'Scored $passed/$total — saved to Due for Review for spaced practice.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider).value;
    final isSignedIn = auth != null && auth.isSignedIn;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explain My Code'),
        actions: [
          if (_remaining != null)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: Text(
                  '$_remaining left today',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Secret / password warning banner
          AppCard(
            borderColor: AppColors.error.withValues(alpha: 0.6),
            child: const Row(
              children: [
                Icon(Icons.security_rounded, color: AppColors.error, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Do not paste passwords, API keys, or secrets.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (!isSignedIn) ...[
            AppCard(
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Sign in to use the backend Gemini AI explanation chat.',
                      style: TextStyle(fontSize: 13, color: AppColors.text),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => context.push(AppRoutes.auth),
                    child: const Text('Sign in'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (!_practiceActive) ...[
            _buildInputSection(isSignedIn),
            if (_error != null) ...[
              const SizedBox(height: 12),
              AppCard(
                borderColor: AppColors.error,
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12.5),
                ),
              ),
            ],
            if (_result != null) ...[
              const SizedBox(height: 16),
              _buildExplanationChat(_result!),
            ],
          ] else
            _buildPracticeView(),
        ],
      ),
    );
  }

  Widget _buildInputSection(bool isSignedIn) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'LANGUAGE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppColors.muted,
                ),
              ),
              const Spacer(),
              DropdownButton<String>(
                key: const Key('explain-language-picker'),
                value: _selectedLanguage,
                items: _languages
                    .map(
                      (l) => DropdownMenuItem(
                        value: l.id,
                        child: Text(l.label, style: const TextStyle(fontSize: 13)),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedLanguage = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('explain-code-input'),
            controller: _codeController,
            maxLines: 6,
            style: AppTheme.codeStyle(fontSize: 12, color: AppColors.text),
            decoration: const InputDecoration(
              hintText: 'Paste code here to get a line-by-line explanation...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const Key('explain-submit-btn'),
              onPressed: _loading || !isSignedIn ? null : _explainCode,
              icon: _loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text(_loading ? 'Explaining...' : 'Explain Code'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExplanationChat(ExplainCodeResult res) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SUMMARY (${res.language.toUpperCase()})',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                res.summaries.join(' '),
                style: const TextStyle(fontSize: 13.5, color: AppColors.text),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'LINE-BY-LINE (TAP A LINE TO ASK ABOUT IT)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        ...res.lines.map((line) {
          final isFocused = _focusedLine?.lineNumber == line.lineNumber;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              key: Key('explain-line-${line.lineNumber}'),
              borderColor: isFocused ? AppColors.accent : AppColors.border,
              onTap: () {
                setState(() => _focusedLine = line);
                _followUpController.text =
                    'Line ${line.lineNumber}: Why does this work this way?';
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${line.lineNumber}: ${line.code}',
                    style: AppTheme.codeStyle(
                      fontSize: 11.5,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    line.explanation,
                    style: const TextStyle(fontSize: 13, color: AppColors.text),
                  ),
                ],
              ),
            ),
          );
        }),
        if (_followUps.isNotEmpty) ...[
          const SizedBox(height: 8),
          ..._followUps.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                borderColor: m.isUser ? AppColors.secondary : AppColors.border,
                child: Text(
                  '${m.isUser ? "You" : "AI"}: ${m.text}',
                  style: const TextStyle(fontSize: 13, color: AppColors.text),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('followup-input'),
                controller: _followUpController,
                decoration: InputDecoration(
                  hintText: _focusedLine != null
                      ? 'Ask about line ${_focusedLine!.lineNumber}...'
                      : 'Ask a follow-up question...',
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              key: const Key('followup-send-btn'),
              onPressed: _loading ? null : _sendFollowUp,
              icon: const Icon(Icons.send_rounded),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AppCard(
          borderColor: AppColors.accent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Do you want to practice this code?',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('start-practice-btn'),
                  onPressed: _enterPracticeMode,
                  child: const Text('Practice This Code'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPracticeView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'PRACTICE MODE (ORIGINAL HIDDEN)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppColors.secondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _practiceActive = false),
              child: const Text('Back to Explanation'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: PracticeMode.values.map((m) {
            return ChoiceChip(
              key: Key('practice-${m.name}'),
              label: Text(m.label),
              selected: _practiceMode == m,
              onSelected: (_) => setState(() {
                _practiceMode = m;
                _practiceFeedback = null;
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        if (_practiceMode == PracticeMode.blanks && _blankExercise != null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _blankExercise!.maskedLines.join('\n'),
                  style: AppTheme.codeStyle(fontSize: 12, color: AppColors.text),
                ),
                const SizedBox(height: 12),
                ...List.generate(_blankControllers.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      key: Key('blank-input-$i'),
                      controller: _blankControllers[i],
                      decoration: InputDecoration(
                        labelText: 'Blank ${i + 1}',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  );
                }),
              ],
            ),
          )
        else if (_practiceMode == PracticeMode.ordering)
          AppCard(
            child: Column(
              children: List.generate(_orderingLines.length, (i) {
                return ListTile(
                  dense: true,
                  title: Text(
                    _orderingLines[i],
                    style: AppTheme.codeStyle(fontSize: 11.5, color: AppColors.text),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                        onPressed: i == 0
                            ? null
                            : () {
                                setState(() {
                                  final tmp = _orderingLines[i - 1];
                                  _orderingLines[i - 1] = _orderingLines[i];
                                  _orderingLines[i] = tmp;
                                });
                              },
                      ),
                      IconButton(
                        icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                        onPressed: i == _orderingLines.length - 1
                            ? null
                            : () {
                                setState(() {
                                  final tmp = _orderingLines[i + 1];
                                  _orderingLines[i + 1] = _orderingLines[i];
                                  _orderingLines[i] = tmp;
                                });
                              },
                      ),
                    ],
                  ),
                );
              }),
            ),
          )
        else
          AppCard(
            child: TextField(
              key: const Key('rewrite-code-input'),
              controller: _rewriteController,
              maxLines: 8,
              style: AppTheme.codeStyle(fontSize: 12, color: AppColors.text),
              decoration: const InputDecoration(
                hintText: 'Rewrite the code from memory...',
                border: OutlineInputBorder(),
              ),
            ),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            key: const Key('practice-check-btn'),
            onPressed: _checkPractice,
            child: const Text('Check Practice'),
          ),
        ),
        if (_practiceFeedback != null) ...[
          const SizedBox(height: 10),
          AppCard(
            borderColor:
                _practicePassed ? AppColors.success : AppColors.error,
            child: Text(
              _practiceFeedback!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _practicePassed ? AppColors.success : AppColors.error,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
