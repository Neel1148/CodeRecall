import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/state/auth_state.dart';
import '../data/explain_code_service.dart';
import '../state/ai_mentor_state.dart';
import 'widgets/ai_chatbox.dart';

Future<void> showAiMentorSheet(
  BuildContext context, {
  required String topic,
  required String code,
  String language = 'html/css/js',
  VoidCallback? onHintUsed,
}) {
  final p = AiChatPalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(p.isDark ? 20 : 12),
      ),
      side: BorderSide(color: p.border, width: p.borderWidth),
    ),
    builder: (_) => _AiMentorSheet(
      topic: topic,
      code: code,
      language: language,
      onHintUsed: onHintUsed,
    ),
  );
}

class _AiMentorSheet extends ConsumerStatefulWidget {
  const _AiMentorSheet({
    required this.topic,
    required this.code,
    required this.language,
    this.onHintUsed,
  });

  final String topic;
  final String code;
  final String language;
  final VoidCallback? onHintUsed;

  @override
  ConsumerState<_AiMentorSheet> createState() => _AiMentorSheetState();
}

class _AiMentorSheetState extends ConsumerState<_AiMentorSheet> {
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _level = 'hint';
  bool _loading = false;
  int? _remaining;
  late String _conversationId;
  int _requestSeq = 0;
  final List<AiChatEntry> _messages = [];

  @override
  void initState() {
    super.initState();
    _conversationId = 'mentor-${DateTime.now().millisecondsSinceEpoch}';
    _loadHint('hint');
  }

  @override
  void dispose() {
    _chatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadHint(String level, {bool confirmSolution = false}) async {
    setState(() {
      _loading = true;
      _level = level;
    });
    _scrollToBottom();
    try {
      final res = await ref.read(aiMentorServiceProvider).requestHint(
            level: level,
            topic: widget.topic,
            code: widget.code,
            confirmSolution: confirmSolution,
          );
      widget.onHintUsed?.call();
      if (mounted) {
        final label = level[0].toUpperCase() + level.substring(1);
        setState(() {
          _remaining = res.remaining ?? _remaining;
          _messages.add(
            AiChatEntry(
              isUser: false,
              tag: label,
              text: res.message,
            ),
          );
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(
            AiChatEntry(
              isUser: false,
              isError: true,
              tag: 'Error',
              text: e.toString(),
            ),
          );
        });
        _scrollToBottom();
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _askSolution() async {
    final p = AiChatPalette.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(p.cardRadius),
          side: BorderSide(color: p.border, width: p.borderWidth),
        ),
        title: Text(
          'Show Full Solution?',
          style: TextStyle(
            fontFamily: AppTheme.uiFont,
            fontWeight: FontWeight.w800,
            color: p.text,
          ),
        ),
        content: Text(
          'Try a Hint, Concept, or Debug check first for stronger recall. Are you sure you want the full solution?',
          style: TextStyle(
            fontFamily: AppTheme.uiFont,
            color: p.muted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Trying'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Show Solution'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _loadHint('solution', confirmSolution: true);
    }
  }

  Future<void> _runAnalyze() async {
    setState(() {
      _loading = true;
      _level = 'analyze';
    });
    _scrollToBottom();
    try {
      final res = await ref.read(aiMentorServiceProvider).analyzeCode(
            code: widget.code.isEmpty ? '<nav></nav>' : widget.code,
            language: widget.language,
          );
      if (mounted) {
        setState(() {
          _remaining = res.remaining ?? _remaining;
          _messages.add(
            AiChatEntry(
              isUser: false,
              tag: 'Analyze',
              text: res.summary,
              concepts: res.concepts,
              questions: res.questions,
            ),
          );
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(
            AiChatEntry(
              isUser: false,
              isError: true,
              tag: 'Error',
              text: e.toString(),
            ),
          );
        });
        _scrollToBottom();
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendFollowUp() async {
    final question = _chatController.text.trim();
    if (question.isEmpty || _loading) return;

    final auth = ref.read(authProvider).value;
    final historyTurns = _messages
        .where((m) => !m.isError && m.text.trim().isNotEmpty)
        .map((m) => AiConversationTurn(
              role: m.isUser ? 'user' : 'assistant',
              content: m.text,
            ))
        .toList();
    final requestId = ++_requestSeq;

    setState(() {
      _messages.add(AiChatEntry(isUser: true, text: question));
      _chatController.clear();
      _loading = true;
    });
    _scrollToBottom();

    if (auth == null || !auth.isSignedIn) {
      setState(() {
        _loading = false;
        _messages.add(
          const AiChatEntry(
            isUser: false,
            tag: 'Auth Required',
            text:
                'Sign in on Profile to ask follow-up questions to the AI Mentor.',
          ),
        );
      });
      _scrollToBottom();
      return;
    }

    try {
      final reply = await ref.read(explainCodeServiceProvider).askFollowUp(
            code: widget.code,
            selectedCode: widget.code.trim().isNotEmpty ? widget.code : null,
            language: widget.language,
            question: question,
            conversationId: _conversationId,
            history: historyTurns,
          );
      if (!mounted || requestId != _requestSeq) return;
      setState(() {
        _remaining = reply.remaining ?? _remaining;
        _messages.add(
          AiChatEntry(
            isUser: false,
            tag: reply.intent ?? 'Follow-up',
            text: reply.answer.trim(),
          ),
        );
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted || requestId != _requestSeq) return;
      setState(() {
        _messages.add(
          AiChatEntry(
            isUser: false,
            isError: true,
            tag: 'Error',
            text: e.toString(),
          ),
        );
      });
      _scrollToBottom();
    } finally {
      if (mounted && requestId == _requestSeq) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AiChatPalette.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                  decoration: BoxDecoration(
                    color: p.muted.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Sheet header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 12, 10),
                child: Row(
                  children: [
                    const AiAvatarBadge(size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Mentor',
                            style: TextStyle(
                              fontFamily: AppTheme.uiFont,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: p.text,
                            ),
                          ),
                          Text(
                            widget.topic,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTheme.uiFont,
                              fontSize: 11.5,
                              color: p.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_remaining != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: p.primary.withValues(
                            alpha: p.isDark ? 0.14 : 0.22,
                          ),
                          borderRadius: BorderRadius.circular(p.controlRadius),
                          border: Border.all(
                            color: p.isDark
                                ? p.primary.withValues(alpha: 0.35)
                                : p.border,
                          ),
                        ),
                        child: Text(
                          '$_remaining left',
                          style: TextStyle(
                            fontFamily: AppTheme.uiFont,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: 'Open Full AI Assistant',
                      icon: Icon(
                        Icons.open_in_full_rounded,
                        size: 18,
                        color: p.muted,
                      ),
                      onPressed: () {
                        final router = GoRouter.of(context);
                        Navigator.of(context).pop();
                        router.push(
                          AppRoutes.aiChat,
                          extra: {
                            'topic': widget.topic,
                            'code': widget.code,
                            'language': widget.language,
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
              // Quick action chips
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Hint'),
                        selected: _level == 'hint',
                        onSelected: (_) => _loadHint('hint'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Concept'),
                        selected: _level == 'concept',
                        onSelected: (_) => _loadHint('concept'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Debug'),
                        selected: _level == 'debug',
                        onSelected: (_) => _loadHint('debug'),
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        label: const Text('Solution'),
                        onPressed: _askSolution,
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        label: const Text('Analyze'),
                        onPressed: _runAnalyze,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Chat messages list
              Flexible(
                child: ListView.separated(
                  controller: _scrollController,
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  itemCount: _messages.length + (_loading ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (_loading && index == _messages.length) {
                      return const AiTypingBubble(label: 'Mentor thinking...');
                    }
                    return AiChatBubble(entry: _messages[index]);
                  },
                ),
              ),
              // Follow-up input composer
              AiChatComposer(
                key: const Key('mentor-chat-composer'),
                controller: _chatController,
                inputKey: const Key('mentor-chat-input'),
                sendButtonKey: const Key('mentor-chat-send-btn'),
                isLoading: _loading,
                hintText: 'Ask a follow-up about this code...',
                onSend: _sendFollowUp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
