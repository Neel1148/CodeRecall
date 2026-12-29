import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../state/ai_mentor_state.dart';

Future<void> showAiMentorSheet(
  BuildContext context, {
  required String topic,
  required String code,
  String language = 'html/css/js',
  VoidCallback? onHintUsed,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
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
  String _level = 'hint';
  bool _loading = false;
  String? _message;
  int? _remaining;
  AiAnalysisResult? _analysis;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHint('hint');
  }

  Future<void> _loadHint(String level, {bool confirmSolution = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      _analysis = null;
      _level = level;
    });
    try {
      final res = await ref.read(aiMentorServiceProvider).requestHint(
        level: level,
        topic: widget.topic,
        code: widget.code,
        confirmSolution: confirmSolution,
      );
      widget.onHintUsed?.call();
      if (mounted) {
        setState(() {
          _message = res.message;
          _remaining = res.remaining;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _askSolution() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Show Full Solution?'),
        content: const Text(
          'Try a Hint, Concept, or Debug check first for stronger recall. Are you sure you want the full solution?',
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
      _error = null;
    });
    try {
      final res = await ref.read(aiMentorServiceProvider).analyzeCode(
        code: widget.code.isEmpty ? '<nav></nav>' : widget.code,
        language: widget.language,
      );
      if (mounted) {
        setState(() {
          _analysis = res;
          _remaining = res.remaining;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.accent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'AI Mentor',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const Spacer(),
                if (_remaining != null)
                  Text(
                    '$_remaining left today',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Hint'),
                  selected: _level == 'hint' && _analysis == null,
                  onSelected: (_) => _loadHint('hint'),
                ),
                ChoiceChip(
                  label: const Text('Concept'),
                  selected: _level == 'concept' && _analysis == null,
                  onSelected: (_) => _loadHint('concept'),
                ),
                ChoiceChip(
                  label: const Text('Debug'),
                  selected: _level == 'debug' && _analysis == null,
                  onSelected: (_) => _loadHint('debug'),
                ),
                ActionChip(
                  label: const Text('Solution'),
                  onPressed: _askSolution,
                ),
                ActionChip(
                  label: const Text('Analyze'),
                  onPressed: _runAnalyze,
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppCard(
              child: _loading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : _error != null
                  ? Text(
                      _error!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12.5,
                      ),
                    )
                  : _analysis != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _analysis!.summary,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.text,
                          ),
                        ),
                        if (_analysis!.concepts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _analysis!.concepts
                                .map(
                                  (c) => Chip(
                                    label: Text(
                                      c,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                        ..._analysis!.questions.map(
                          (q) => Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Q: ${q.question}\nA: ${q.answer}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Text(
                      _message ?? '',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.text,
                        height: 1.45,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
