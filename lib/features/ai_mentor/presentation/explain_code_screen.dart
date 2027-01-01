import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/state/auth_state.dart';
import '../../progress/state/progress_state.dart';
import '../data/explain_code_service.dart';
import 'widgets/ai_chatbox.dart';

class _ChatMessage {
  const _ChatMessage({required this.isUser, required this.text});
  final bool isUser;
  final String text;
}

/// Renders text with `**bold**` markdown converted to real bold spans
/// (removing all `*` stars) and styles questions distinctly from answers.
Widget _buildCleanRichText(
  String rawText, {
  Color? textColor,
  bool isQuestion = false,
  double fontSize = 13,
}) {
  final baseStyle = TextStyle(
    fontFamily: AppTheme.uiFont,
    fontSize: fontSize,
    color: textColor ?? const Color(0xFF111111),
    fontWeight: isQuestion ? FontWeight.w700 : FontWeight.w400,
    height: 1.45,
  );
  final boldStyle = baseStyle.copyWith(fontWeight: FontWeight.w700);

  final spans = <TextSpan>[];
  final boldPattern = RegExp(r'\*\*(.+?)\*\*');
  var lastEnd = 0;

  for (final match in boldPattern.allMatches(rawText)) {
    if (match.start > lastEnd) {
      final plain = rawText.substring(lastEnd, match.start).replaceAll('*', '');
      if (plain.isNotEmpty) {
        spans.add(TextSpan(text: plain, style: baseStyle));
      }
    }
    final boldText = (match.group(1) ?? '').replaceAll('*', '');
    if (boldText.isNotEmpty) {
      spans.add(TextSpan(text: boldText, style: boldStyle));
    }
    lastEnd = match.end;
  }

  if (lastEnd < rawText.length) {
    final tail = rawText.substring(lastEnd).replaceAll('*', '');
    if (tail.isNotEmpty) {
      spans.add(TextSpan(text: tail, style: baseStyle));
    }
  }

  if (spans.isEmpty) {
    return Text(rawText.replaceAll('*', ''), style: baseStyle);
  }
  return Text.rich(TextSpan(children: spans));
}

Widget _themedCard(
  AiChatPalette p, {
  Key? key,
  required Widget child,
  Color? borderColor,
  VoidCallback? onTap,
  EdgeInsetsGeometry padding = const EdgeInsets.all(14),
}) {
  final box = Container(
    key: key,
    padding: padding,
    decoration: BoxDecoration(
      color: p.card,
      borderRadius: BorderRadius.circular(p.cardRadius),
      border: Border.all(
        color: borderColor ?? p.border,
        width: p.borderWidth,
      ),
      boxShadow: p.smallShadow,
    ),
    child: child,
  );
  if (onTap == null) return box;
  return Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(p.cardRadius),
      onTap: onTap,
      child: box,
    ),
  );
}

Widget _buildFollowUpBubble(
  AiChatPalette p,
  _ChatMessage m, {
  String fallbackLanguage = 'code',
}) {
  final raw = '${m.isUser ? "You" : "AI"}: ${m.text}';
  final fenceRegex = RegExp(r'```([a-zA-Z0-9_+-]*)\n?([\s\S]*?)```');
  final segments = <({bool isCode, String lang, String content})>[];
  var lastEnd = 0;

  for (final match in fenceRegex.allMatches(raw)) {
    if (match.start > lastEnd) {
      final prose = raw.substring(lastEnd, match.start).trim();
      if (prose.isNotEmpty) {
        segments.add((isCode: false, lang: '', content: prose));
      }
    }
    final lang = (match.group(1) ?? '').trim();
    final code = (match.group(2) ?? '').trimRight();
    if (code.isNotEmpty) {
      segments.add((
        isCode: true,
        lang: lang.isEmpty ? fallbackLanguage : lang,
        content: code,
      ));
    }
    lastEnd = match.end;
  }
  if (lastEnd < raw.length) {
    final tail = raw.substring(lastEnd).trim();
    if (tail.isNotEmpty) {
      segments.add((isCode: false, lang: '', content: tail));
    }
  }
  if (segments.isEmpty) {
    segments.add((isCode: false, lang: '', content: raw));
  }

  return Align(
    alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 540),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: m.isUser ? p.userBubbleDecoration : p.aiBubbleDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < segments.length; i++) ...[
            if (segments[i].isCode)
              Padding(
                padding: EdgeInsets.only(
                  top: i == 0 ? 0 : 8,
                  bottom: i == segments.length - 1 ? 0 : 8,
                ),
                child: AiChatCodeBlock(
                  language: segments[i].lang,
                  code: segments[i].content,
                ),
              )
            else
              _buildCleanRichText(
                segments[i].content,
                textColor: m.isUser ? p.userBubbleText : p.text,
                isQuestion: m.isUser,
                fontSize: 12.5,
              ),
          ],
        ],
      ),
    ),
  );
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
  String? _activeBlockKey;
  final Map<String, List<_ChatMessage>> _blockFollowUps = {};
  final Map<String, String> _blockConversationIds = {};
  final List<_ChatMessage> _followUps = [];
  final Set<String> _askedBlockKeys = {};
  String? _modalError;
  String? _lastFailedQuestion;
  int _followUpRequestSeq = 0;
  final ScrollController _modalScrollController = ScrollController();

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
    _modalScrollController.dispose();
    for (final c in _blankControllers) {
      c.dispose();
    }
    super.dispose();
  }

  List<_ChatMessage> _activeMessages() {
    final key = _activeBlockKey;
    if (key == null) return _followUps;
    return _blockFollowUps.putIfAbsent(key, () => []);
  }

  void _scrollModalToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_modalScrollController.hasClients) {
        _modalScrollController.animateTo(
          _modalScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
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
      _activeBlockKey = null;
      _blockFollowUps.clear();
      _blockConversationIds.clear();
      _followUps.clear();
      _askedBlockKeys.clear();
      _modalError = null;
      _lastFailedQuestion = null;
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

  Future<void> _sendFollowUp([
    StateSetter? modalSetState,
    String? retryQuestion,
  ]) async {
    final question = (retryQuestion ?? _followUpController.text).trim();
    final res = _result;
    if (question.isEmpty || res == null || _loading) return;

    final blockKey = _activeBlockKey;
    final thread = _activeMessages();
    final conversationId = blockKey != null
        ? _blockConversationIds.putIfAbsent(
            blockKey,
            () => 'explain-$blockKey-${DateTime.now().millisecondsSinceEpoch}',
          )
        : 'explain-global-${DateTime.now().millisecondsSinceEpoch}';

    // Build chronological history for this block (seed with the block's explanation if empty)
    final historyTurns = <AiConversationTurn>[];
    if (thread.isEmpty && (_focusedLine?.explanation.trim().isNotEmpty ?? false)) {
      historyTurns.add(
        AiConversationTurn(
          role: 'assistant',
          content: _focusedLine!.explanation.trim(),
        ),
      );
    } else {
      for (final msg in thread) {
        historyTurns.add(
          AiConversationTurn(
            role: msg.isUser ? 'user' : 'assistant',
            content: msg.text,
          ),
        );
      }
    }

    final requestId = ++_followUpRequestSeq;
    setState(() {
      if (retryQuestion == null) {
        thread.add(_ChatMessage(isUser: true, text: question));
        _followUps.add(_ChatMessage(isUser: true, text: question));
        _followUpController.clear();
      }
      _loading = true;
      _error = null;
      _modalError = null;
      _lastFailedQuestion = null;
    });
    modalSetState?.call(() {});
    _scrollModalToBottom();

    try {
      final selectedBlockCode = _focusedLine?.code.trim() ?? '';
      final reply = await ref.read(explainCodeServiceProvider).askFollowUp(
        code: selectedBlockCode.isNotEmpty
            ? selectedBlockCode
            : _codeController.text,
        selectedCode: selectedBlockCode.isNotEmpty ? selectedBlockCode : null,
        language: res.language,
        question: question,
        lineNumber: _focusedLine?.lineNumber,
        lineCode: _focusedLine?.code,
        conversationId: conversationId,
        history: historyTurns,
      );
      if (!mounted || requestId != _followUpRequestSeq) return;
      var cleanedAnswer = reply.answer.trim();
      final qClean = question.replaceAll('*', '').trim().toLowerCase();
      final firstNewline = cleanedAnswer.indexOf('\n');
      if (firstNewline > 0) {
        final firstLine =
            cleanedAnswer.substring(0, firstNewline).replaceAll('*', '').trim().toLowerCase();
        if (firstLine == qClean ||
            (firstLine.endsWith('?') && qClean.endsWith(firstLine))) {
          cleanedAnswer = cleanedAnswer.substring(firstNewline + 1).trim();
        }
      }
      setState(() {
        final aiMsg = _ChatMessage(isUser: false, text: cleanedAnswer);
        thread.add(aiMsg);
        _followUps.add(aiMsg);
        _remaining = reply.remaining ?? _remaining;
      });
      modalSetState?.call(() {});
      _scrollModalToBottom();
    } catch (e) {
      if (!mounted || requestId != _followUpRequestSeq) return;
      setState(() {
        _modalError = '$e';
        _lastFailedQuestion = question;
      });
      modalSetState?.call(() {});
      _scrollModalToBottom();
    } finally {
      if (mounted && requestId == _followUpRequestSeq) {
        setState(() => _loading = false);
        modalSetState?.call(() {});
      }
    }
  }

  void _openAskBlockPopup(ExplainedBlock block) {
    final blockKey = '${block.startLine}-${block.endLine}';
    setState(() {
      _activeBlockKey = blockKey;
      _modalError = null;
      _lastFailedQuestion = null;
      _focusedLine = ExplainedLine(
        lineNumber: block.startLine,
        code: block.code,
        explanation: block.explanation,
      );
      _blockFollowUps.putIfAbsent(blockKey, () => []);
    });
    if (_askedBlockKeys.add(blockKey)) {
      _followUpController.text =
          'Lines ${block.startLine}-${block.endLine} (${block.title}): Why is this block used?';
    } else {
      _followUpController.clear();
    }

    final p = AiChatPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(p.isDark ? 20 : 12),
        ),
        side: BorderSide(color: p.border, width: p.borderWidth),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, modalSetState) {
            final modalP = AiChatPalette.of(ctx);
            final blockMessages = _blockFollowUps[blockKey] ?? const [];
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(ctx).height * 0.78,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                        child: Row(
                          children: [
                            const AiAvatarBadge(size: 28),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Ask about Lines ${block.startLine}-${block.endLine} • ${block.title}',
                                style: TextStyle(
                                  fontFamily: AppTheme.uiFont,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: modalP.text,
                                ),
                              ),
                            ),
                            IconButton(
                              key: const Key('followup-close-btn'),
                              icon: Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: modalP.muted,
                              ),
                              onPressed: () => Navigator.of(sheetCtx).pop(),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 120),
                          child: SingleChildScrollView(
                            child: AiChatCodeBlock(
                              language: _result?.language ?? 'code',
                              code: block.code,
                            ),
                          ),
                        ),
                      ),
                      if (blockMessages.isNotEmpty || _loading || _modalError != null) ...[
                        const SizedBox(height: 10),
                        Flexible(
                          child: ListView.separated(
                            controller: _modalScrollController,
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: blockMessages.length +
                                (_loading ? 1 : 0) +
                                (_modalError != null ? 1 : 0),
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              if (idx < blockMessages.length) {
                                return _buildFollowUpBubble(
                                  modalP,
                                  blockMessages[idx],
                                  fallbackLanguage: _result?.language ?? 'code',
                                );
                              }
                              if (_loading && idx == blockMessages.length) {
                                return const AiTypingBubble(
                                  label: 'Answering follow-up...',
                                );
                              }
                              return _themedCard(
                                modalP,
                                borderColor: modalP.error,
                                padding: const EdgeInsets.all(10),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.error_outline_rounded,
                                      size: 18,
                                      color: modalP.error,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _modalError ?? 'Failed to get AI response.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: modalP.error,
                                        ),
                                      ),
                                    ),
                                    if (_lastFailedQuestion != null)
                                      TextButton(
                                        onPressed: _loading
                                            ? null
                                            : () => _sendFollowUp(
                                                  modalSetState,
                                                  _lastFailedQuestion,
                                                ),
                                        child: const Text('Retry'),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      AiChatComposer(
                        controller: _followUpController,
                        inputKey: const Key('followup-input'),
                        sendButtonKey: const Key('followup-send-btn'),
                        autofocus: true,
                        isLoading: _loading,
                        hintText:
                            'Ask why Lines ${block.startLine}-${block.endLine} are used...',
                        onSend: () => _sendFollowUp(modalSetState),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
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
    final p = AiChatPalette.of(context);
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
                  style: TextStyle(fontSize: 11.5, color: p.muted),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Secret / password warning banner
          _themedCard(
            p,
            borderColor: p.error.withValues(alpha: 0.6),
            child: Row(
              children: [
                Icon(Icons.security_rounded, color: p.error, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Do not paste passwords, API keys, or secrets.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: p.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (!isSignedIn) ...[
            _themedCard(
              p,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sign in to use the backend Gemini AI explanation chat.',
                      style: TextStyle(fontSize: 13, color: p.text),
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
            _buildInputSection(p, isSignedIn),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _themedCard(
                p,
                borderColor: p.error,
                child: Text(
                  _error!,
                  style: TextStyle(color: p.error, fontSize: 12.5),
                ),
              ),
            ],
            if (_result != null) ...[
              const SizedBox(height: 16),
              _buildExplanationChat(p, _result!),
            ],
          ] else
            _buildPracticeView(p),
        ],
      ),
    );
  }

  Widget _buildInputSection(AiChatPalette p, bool isSignedIn) {
    return _themedCard(
      p,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'LANGUAGE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: p.muted,
                ),
              ),
              const Spacer(),
              DropdownButton<String>(
                key: const Key('explain-language-picker'),
                value: _selectedLanguage,
                dropdownColor: p.card,
                style: TextStyle(
                  fontFamily: AppTheme.uiFont,
                  fontSize: 13,
                  color: p.text,
                ),
                items: _languages
                    .map(
                      (l) => DropdownMenuItem(
                        value: l.id,
                        child: Text(l.label, style: TextStyle(fontSize: 13, color: p.text)),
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
            style: AppTheme.codeStyle(fontSize: 12, color: p.text),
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
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.onPrimary,
                      ),
                    )
                  : const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text(_loading ? 'Explaining...' : 'Explain Code'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExplanationChat(AiChatPalette p, ExplainCodeResult res) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _themedCard(
          p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SUMMARY (${res.language.toUpperCase()})',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: p.secondary,
                ),
              ),
              const SizedBox(height: 6),
              _buildCleanRichText(
                res.summaries.join(' '),
                textColor: p.text,
                fontSize: 13.5,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'CODE BLOCKS (TAP A BLOCK TO ASK WHY IT IS USED)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: p.muted,
          ),
        ),
        const SizedBox(height: 8),
        ...groupLinesIntoBlocks(res.lines).map((block) {
          final isFocused = _focusedLine?.lineNumber == block.startLine;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _themedCard(
              p,
              key: Key('explain-block-${block.startLine}-${block.endLine}'),
              borderColor: isFocused ? p.primary : p.border,
              onTap: () => _openAskBlockPopup(block),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lines ${block.startLine}-${block.endLine} • ${block.title}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AiChatCodeBlock(
                    language: res.language,
                    code: block.code,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    block.explanation,
                    style: TextStyle(fontSize: 13, color: p.text),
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
              child: AiChatBubble(
                entry: AiChatEntry(
                  isUser: m.isUser,
                  tag: 'Follow-up',
                  text: m.text,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _themedCard(
          p,
          borderColor: p.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Do you want to practice this code?',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: p.text,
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

  Widget _buildPracticeView(AiChatPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'PRACTICE MODE (ORIGINAL HIDDEN)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: p.secondary,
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
          _themedCard(
            p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _blankExercise!.maskedLines.join('\n'),
                  style: AppTheme.codeStyle(fontSize: 12, color: p.text),
                ),
                const SizedBox(height: 12),
                ...List.generate(_blankControllers.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      key: Key('blank-input-$i'),
                      controller: _blankControllers[i],
                      style: TextStyle(color: p.text),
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
          _themedCard(
            p,
            child: Column(
              children: List.generate(_orderingLines.length, (i) {
                return ListTile(
                  dense: true,
                  title: Text(
                    _orderingLines[i],
                    style: AppTheme.codeStyle(fontSize: 11.5, color: p.text),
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
          _themedCard(
            p,
            child: TextField(
              key: const Key('rewrite-code-input'),
              controller: _rewriteController,
              maxLines: 8,
              style: AppTheme.codeStyle(fontSize: 12, color: p.text),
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
          _themedCard(
            p,
            borderColor: _practicePassed ? p.success : p.error,
            child: Text(
              _practiceFeedback!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _practicePassed ? p.success : p.error,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
