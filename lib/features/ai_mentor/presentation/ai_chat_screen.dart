import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/state/auth_state.dart';
import '../data/explain_code_service.dart';
import '../state/ai_mentor_state.dart';
import 'widgets/ai_chatbox.dart';

/// Full-screen CodeRecall AI Coding Assistant chatbox.
/// Adapts automatically to both Modern Dark and Light Neo-brutalism themes
/// without altering application-wide ThemeData.
class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({
    super.key,
    this.initialTopic,
    this.initialCode,
    this.initialLanguage = 'auto',
    this.initialPrompt,
  });

  final String? initialTopic;
  final String? initialCode;
  final String initialLanguage;
  final String? initialPrompt;

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  static const List<({String id, String label})> _languages = [
    (id: 'auto', label: 'Auto-detect'),
    (id: 'dart', label: 'Dart / Flutter'),
    (id: 'javascript', label: 'JavaScript'),
    (id: 'html', label: 'HTML / CSS'),
    (id: 'express', label: 'Node / Express'),
    (id: 'python', label: 'Python'),
  ];

  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<AiChatEntry> _messages = [];
  late String _language;
  late String _conversationId;
  int _requestSeq = 0;
  bool _showCodeContext = false;
  bool _loading = false;
  int? _remaining;

  @override
  void initState() {
    super.initState();
    _conversationId = 'chat-${DateTime.now().millisecondsSinceEpoch}';
    _language = widget.initialLanguage;
    if (widget.initialCode != null && widget.initialCode!.trim().isNotEmpty) {
      _codeController.text = widget.initialCode!;
      _showCodeContext = true;
    }
    if (widget.initialPrompt != null &&
        widget.initialPrompt!.trim().isNotEmpty) {
      _inputController.text = widget.initialPrompt!;
    }
  }

  @override
  void dispose() {
    _inputController.dispose();
    _codeController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _resolvedLanguage() {
    if (_language != 'auto') return _language;
    final code = _codeController.text.trim();
    if (code.isNotEmpty) return detectCodeLanguage(code);
    return 'javascript';
  }

  Future<void> _sendMessage([String? presetText]) async {
    final text = (presetText ?? _inputController.text).trim();
    if (text.isEmpty || _loading) return;

    final auth = ref.read(authProvider).value;
    final isSignedIn = auth != null && auth.isSignedIn;

    final historyTurns = _messages
        .where((m) => !m.isError && m.text.trim().isNotEmpty)
        .map((m) => AiConversationTurn(
              role: m.isUser ? 'user' : 'assistant',
              content: m.text,
            ))
        .toList();
    final requestId = ++_requestSeq;

    setState(() {
      _messages.add(AiChatEntry(isUser: true, text: text));
      if (presetText == null) _inputController.clear();
      _loading = true;
    });
    _scrollToBottom();

    if (!isSignedIn) {
      setState(() {
        _loading = false;
        _messages.add(
          const AiChatEntry(
            isUser: false,
            tag: 'Auth Required',
            text:
                'Sign in on Profile to chat with the CodeRecall AI coding assistant.',
          ),
        );
      });
      _scrollToBottom();
      return;
    }

    try {
      final code = _codeController.text.trim();
      final topicPrefix =
          widget.initialTopic != null && widget.initialTopic!.trim().isNotEmpty
              ? '[Topic: ${widget.initialTopic}] '
              : '';
      final reply = await ref.read(explainCodeServiceProvider).askFollowUp(
            code: code,
            selectedCode: code.isNotEmpty ? code : null,
            language: code.isNotEmpty ? _resolvedLanguage() : _language,
            question: '$topicPrefix$text',
            conversationId: _conversationId,
            history: historyTurns,
          );
      if (!mounted || requestId != _requestSeq) return;
      setState(() {
        _remaining = reply.remaining ?? _remaining;
        _messages.add(
          AiChatEntry(
            isUser: false,
            tag: (reply.intent ?? _resolvedLanguage()).toUpperCase(),
            text: reply.answer.trim().isEmpty
                ? 'I could not generate an answer for that prompt. Try rephrasing or attaching code context.'
                : reply.answer.trim(),
          ),
        );
      });
    } catch (e) {
      if (!mounted || requestId != _requestSeq) return;
      setState(() {
        _messages.add(
          AiChatEntry(
            isUser: false,
            isError: true,
            tag: 'Error',
            text: '$e',
          ),
        );
      });
    } finally {
      if (mounted && requestId == _requestSeq) {
        setState(() => _loading = false);
        _scrollToBottom();
      }
    }
  }

  Future<void> _runMentorAction(String level) async {
    if (_loading) return;
    final code = _codeController.text.trim();
    final topic = widget.initialTopic ?? 'Coding Assistant';
    final label = level[0].toUpperCase() + level.substring(1);

    setState(() {
      _messages.add(
        AiChatEntry(
          isUser: true,
          text: 'Give me a $label for ${code.isEmpty ? topic : "this code"}.',
        ),
      );
      _loading = true;
    });
    _scrollToBottom();

    try {
      if (level == 'analyze') {
        final res = await ref.read(aiMentorServiceProvider).analyzeCode(
              code: code.isEmpty ? 'function example() {}' : code,
              language: _resolvedLanguage(),
            );
        if (!mounted) return;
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
      } else {
        final res = await ref.read(aiMentorServiceProvider).requestHint(
              level: level,
              topic: topic,
              code: code,
            );
        if (!mounted) return;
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
      }
    } catch (e) {
      if (!mounted) return;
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
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AiChatPalette.of(context);
    final auth = ref.watch(authProvider).value;
    final isSignedIn = auth != null && auth.isSignedIn;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Coding Assistant'),
        actions: [
          if (_remaining != null)
            Center(
              child: Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: p.primary.withValues(alpha: p.isDark ? 0.16 : 0.25),
                  borderRadius: BorderRadius.circular(p.controlRadius),
                  border: Border.all(
                    color: p.isDark
                        ? p.primary.withValues(alpha: 0.4)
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
            ),
          IconButton(
            tooltip: _showCodeContext ? 'Hide code context' : 'Attach code context',
            onPressed: () => setState(() => _showCodeContext = !_showCodeContext),
            icon: Icon(
              Icons.code_rounded,
              color: _showCodeContext || _codeController.text.trim().isNotEmpty
                  ? p.primary
                  : p.muted,
            ),
          ),
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: 'Clear conversation',
              onPressed: _loading
                  ? null
                  : () => setState(() {
                        _messages.clear();
                        _conversationId =
                            'chat-${DateTime.now().millisecondsSinceEpoch}';
                      }),
              icon: Icon(Icons.delete_sweep_outlined, color: p.muted),
            ),
        ],
      ),
      body: Column(
        children: [
          if (!isSignedIn)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(p.cardRadius),
                  border: Border.all(color: p.border, width: p.borderWidth),
                  boxShadow: p.smallShadow,
                ),
                child: Row(
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 18, color: p.secondary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Sign in to unlock live CodeRecall AI responses.',
                        style: TextStyle(
                          fontFamily: AppTheme.uiFont,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.text,
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => context.push(AppRoutes.auth),
                      child: const Text('Sign in'),
                    ),
                  ],
                ),
              ),
            ),

          if (_showCodeContext) _buildCodeContextPanel(p),

          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState(p)
                : ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    itemCount: _messages.length + (_loading ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (_loading && index == _messages.length) {
                        return const AiTypingBubble(
                          label: 'Analyzing & drafting response...',
                        );
                      }
                      return AiChatBubble(
                        entry: _messages[index],
                        onApplyCode: (snippet) {
                          setState(() {
                            _codeController.text = snippet;
                            _showCodeContext = true;
                          });
                        },
                      );
                    },
                  ),
          ),

          AiChatComposer(
            key: const Key('ai-chat-composer'),
            controller: _inputController,
            inputKey: const Key('ai-chat-input'),
            sendButtonKey: const Key('ai-chat-send-btn'),
            isLoading: _loading,
            hintText: 'Ask anything about your code, bugs, or concepts...',
            onSend: () => _sendMessage(),
            quickPrompts: [
              AiQuickPrompt(
                label: 'Hint',
                icon: Icons.lightbulb_outline_rounded,
                onTap: () => _runMentorAction('hint'),
              ),
              AiQuickPrompt(
                label: 'Concept',
                icon: Icons.menu_book_rounded,
                onTap: () => _runMentorAction('concept'),
              ),
              AiQuickPrompt(
                label: 'Debug',
                icon: Icons.bug_report_outlined,
                onTap: () => _runMentorAction('debug'),
              ),
              AiQuickPrompt(
                label: 'Analyze',
                icon: Icons.analytics_outlined,
                onTap: () => _runMentorAction('analyze'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCodeContextPanel(AiChatPalette p) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(p.cardRadius),
        border: Border.all(color: p.border, width: p.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'CODE CONTEXT',
                style: TextStyle(
                  fontFamily: AppTheme.uiFont,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: p.primary,
                ),
              ),
              const Spacer(),
              DropdownButton<String>(
                value: _language,
                isDense: true,
                underline: const SizedBox.shrink(),
                style: TextStyle(
                  fontFamily: AppTheme.uiFont,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.text,
                ),
                dropdownColor: p.card,
                items: _languages
                    .map(
                      (l) => DropdownMenuItem(
                        value: l.id,
                        child: Text(l.label),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _language = v);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('ai-chat-context-code'),
            controller: _codeController,
            maxLines: 4,
            style: AppTheme.codeStyle(fontSize: 12, color: p.text),
            decoration: InputDecoration(
              hintText: 'Optional: paste code you want the assistant to inspect...',
              hintStyle: TextStyle(fontSize: 12, color: p.muted),
              isDense: true,
              contentPadding: const EdgeInsets.all(10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(AiChatPalette p) {
    final starters = [
      (
        icon: Icons.psychology_outlined,
        title: 'Explain a concept clearly',
        prompt: 'Explain how async/await works with a small practical example.',
      ),
      (
        icon: Icons.bug_report_outlined,
        title: 'Find bugs in my snippet',
        prompt: 'Review my attached code for bugs, edge cases, and fixes.',
      ),
      (
        icon: Icons.auto_fix_high_rounded,
        title: 'Refactor for readability',
        prompt: 'How can I make this code cleaner and more idiomatic?',
      ),
      (
        icon: Icons.quiz_outlined,
        title: 'Quiz me for active recall',
        prompt: 'Ask me 3 quick recall questions to test my understanding.',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        AiChatBanner(
          title: 'CodeRecall Coding Assistant',
          subtitle: widget.initialTopic != null
              ? 'Context: ${widget.initialTopic}'
              : 'Ask questions, debug snippets, or practice recall in your active theme.',
          trailing: IconButton(
            tooltip: 'Open Line-by-Line Explainer',
            onPressed: () => context.push(AppRoutes.explainCode),
            icon: Icon(Icons.open_in_new_rounded, size: 18, color: p.muted),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'SUGGESTED PROMPTS',
          style: TextStyle(
            fontFamily: AppTheme.uiFont,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: p.muted,
          ),
        ),
        const SizedBox(height: 10),
        ...starters.map(
          (s) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(p.cardRadius),
              onTap: () => _sendMessage(s.prompt),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(p.cardRadius),
                  border: Border.all(color: p.border, width: p.borderWidth),
                  boxShadow: p.smallShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.primary.withValues(alpha: p.isDark ? 0.14 : 0.22),
                        borderRadius: BorderRadius.circular(p.controlRadius),
                        border: p.isDark
                            ? null
                            : Border.all(color: p.border, width: 1.5),
                      ),
                      child: Icon(
                        s.icon,
                        size: 18,
                        color: p.isDark ? p.primary : p.text,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.title,
                            style: TextStyle(
                              fontFamily: AppTheme.uiFont,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: p.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.prompt,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTheme.uiFont,
                              fontSize: 12,
                              color: p.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: p.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
