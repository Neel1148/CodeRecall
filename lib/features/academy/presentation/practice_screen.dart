import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../ai_mentor/presentation/ai_mentor_sheet.dart';
import '../../auth/state/auth_state.dart';
import '../../flutter_studio/data/dart_analyzer.dart';
import '../../flutter_studio/presentation/widgets/limited_widget_preview.dart';
import '../../playground/presentation/widgets/code_mirror_editor.dart';
import '../../playground/presentation/widgets/preview_webview.dart';
import '../../playground/state/playground_state.dart';
import '../models/academy_models.dart';
import '../state/academy_state.dart';
import 'widgets/academy_widgets.dart';

/// F. Practice Screen: coding challenge, code editor, Run Code (live preview /
/// Dart analyzer / backend sandbox), Submit Solution, Hints, Solution explanation,
/// Save Practice Code, and AI Tutor integration.
class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  final CodeMirrorController _editorController = CodeMirrorController();
  final PreviewController _previewController = PreviewController();
  final TextEditingController _fallbackCtrl = TextEditingController();

  String _code = '';
  bool _initialized = false;
  int _revealedHints = 0;
  bool _showSolution = false;
  bool _running = false;
  bool? _passed;
  List<String> _feedback = const [];
  String _runOutput = '';
  int _previewGen = 0;

  @override
  void dispose() {
    _fallbackCtrl.dispose();
    super.dispose();
  }

  void _initFromExercise(AcademyExercise ex) {
    if (_initialized) return;
    _initialized = true;
    _code = ex.starterCode;
    _fallbackCtrl.text = ex.starterCode;
  }

  String _editorLang(String lang) {
    return switch (lang.toLowerCase()) {
      'css' => 'css',
      'javascript' || 'js' => 'js',
      _ => 'html',
    };
  }

  Future<void> _runCode(AcademyExercise ex) async {
    setState(() {
      _running = true;
      _runOutput = '';
    });

    final lang = ex.language.toLowerCase();
    try {
      if (lang == 'html' || lang == 'css' || lang == 'javascript' || lang == 'js') {
        _previewGen++;
        if (WebViewPlatform.instance != null) {
          await _previewController.run(
            html: lang == 'html' ? _code : '<div id="app"></div>',
            css: lang == 'css' ? _code : '',
            js: (lang == 'javascript' || lang == 'js') ? _code : '',
          );
        }
        setState(() {
          _runOutput = 'Preview updated (${_code.length} chars).';
        });
      } else if (lang == 'dart') {
        final diagnostics = LocalDartAnalyzer.analyze(_code);
        final localMsgs = diagnostics.isEmpty
            ? ['Local Dart Analyzer: No static errors found.']
            : diagnostics.map((d) => '[${d.severity}] ${d.message}').toList();

        final auth = ref.read(authProvider).value;
        if (auth != null && auth.isSignedIn && auth.token != null) {
          final res = await ref.read(apiClientProvider).request(
            method: 'POST',
            baseUrl: auth.baseUrl,
            path: '/execution/run',
            token: auth.token,
            body: {'language': 'dart', 'code': _code},
          );
          final job = res['job'] as Map<String, dynamic>?;
          if (job != null) {
            localMsgs.add(
              'Server Dart Worker (${job['status']}): ${job['stdout'] ?? ''} ${job['stderr'] ?? ''}'
                  .trim(),
            );
          }
        }
        setState(() => _runOutput = localMsgs.join('\n'));
      } else {
        final auth = ref.read(authProvider).value;
        if (auth != null && auth.isSignedIn && auth.token != null) {
          final res = await ref.read(apiClientProvider).request(
            method: 'POST',
            baseUrl: auth.baseUrl,
            path: '/execution/run',
            token: auth.token,
            body: {'language': 'node', 'code': _code},
          );
          final job = res['job'] as Map<String, dynamic>?;
          setState(() {
            _runOutput =
                '${job?['stdout'] ?? ''}\n${job?['stderr'] ?? ''}'.trim();
          });
        } else {
          setState(() {
            _runOutput =
                'Sign in on Profile to execute backend code on the isolated server worker.';
          });
        }
      }
    } catch (e) {
      setState(() => _runOutput = 'Execution note: $e');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _submitSolution(AcademyLesson lesson, AcademyExercise ex) async {
    final lower = _code.toLowerCase();
    final missing = <String>[];

    for (final tag in ex.requiredTags) {
      if (!lower.contains('<${tag.toLowerCase()}')) {
        missing.add('Missing <$tag> tag');
      }
    }
    for (final kw in ex.requiredKeywords) {
      if (!lower.contains(kw.toLowerCase())) {
        missing.add('Expected "$kw" in your solution');
      }
    }
    if (_code.trim().isEmpty) {
      missing.add('Write your solution before submitting.');
    }

    final passed = missing.isEmpty;
    setState(() {
      _passed = passed;
      _feedback = passed ? ['All checks passed! Great job.'] : missing;
    });

    if (passed) {
      await ref.read(academyProgressProvider.notifier).completeLesson(lesson);
    }
  }

  Future<void> _savePracticeCode(AcademyExercise ex) async {
    final lang = ex.language.toLowerCase();
    final project = await ref.read(projectsProvider.notifier).createProject(
          name: 'Practice: ${ex.title}',
          projectType: lang == 'react' ? 'react' : 'web',
        );
    final updated = switch (lang) {
      'css' => project.copyWith(css: _code),
      'javascript' || 'js' => project.copyWith(js: _code),
      _ => project.copyWith(html: _code),
    };
    await ref.read(projectsProvider.notifier).saveProject(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved "${updated.name}" to your Code tab')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AcademyPalette.of(context);
    final coursesAsync = ref.watch(academyCoursesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Practice Challenge')),
      body: coursesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (courses) {
          final lesson = courses
              .expand((c) => c.allLessons)
              .firstWhere(
                (l) => l.id == widget.lessonId,
                orElse: () => courses.first.allLessons.first,
              );
          if (lesson.exercises.isEmpty) {
            return const Center(
              child: Text('No practice exercise for this lesson.'),
            );
          }
          final ex = lesson.exercises.first;
          _initFromExercise(ex);
          final isWeb = ['html', 'css', 'javascript', 'js']
              .contains(ex.language.toLowerCase());
          final isDart = ex.language.toLowerCase() == 'dart';
          final hasWebView = WebViewPlatform.instance != null;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              AcademyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DifficultyPill(difficulty: ex.difficulty),
                        const SizedBox(width: 8),
                        Text(
                          ex.language.toUpperCase(),
                          style: AppTheme.codeStyle(
                            fontSize: 11,
                            color: p.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ex.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ex.description,
                      style: TextStyle(fontSize: 13.5, color: p.text),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Expected Output: ${ex.expectedOutput}',
                      style: AppTheme.codeStyle(
                        fontSize: 12,
                        color: p.success,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Code Editor
              SizedBox(
                height: 220,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF090D16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                  child: hasWebView
                      ? CodeMirrorEditor(
                          controller: _editorController,
                          initialCode: _code,
                          language: _editorLang(ex.language),
                          onChanged: (val) => _code = val,
                        )
                      : TextField(
                          controller: _fallbackCtrl,
                          maxLines: null,
                          expands: true,
                          style: AppTheme.codeStyle(
                            fontSize: 13,
                            color: const Color(0xFFE2E8F0),
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.all(12),
                            filled: false,
                          ),
                          onChanged: (val) => _code = val,
                        ),
                ),
              ),
              const SizedBox(height: 12),

              // Action Buttons
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: _running ? null : () => _runCode(ex),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(_running ? 'Running...' : 'Run Code'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _submitSolution(lesson, ex),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Submit Solution'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _savePracticeCode(ex),
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: const Text('Save'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showAiMentorSheet(
                      context,
                      topic: '${ex.title}: ${ex.description}',
                      code: _code,
                      language: ex.language,
                    ),
                    icon: Icon(Icons.auto_awesome_rounded, size: 18, color: p.accent),
                    label: const Text('AI Tutor'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Submission feedback
              if (_passed != null)
                AcademyCard(
                  borderColor: _passed! ? p.success : p.error,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _passed! ? 'Challenge Passed! (+50 XP)' : 'Needs Attention',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _passed! ? p.success : p.error,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ..._feedback.map(
                        (f) => Text('• $f', style: TextStyle(color: p.text)),
                      ),
                    ],
                  ),
                ),

              // Live Web Preview or Flutter/Dart Preview
              if (isWeb && hasWebView) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 180,
                  child: PreviewWebView(
                    generation: _previewGen,
                    controller: _previewController,
                    onConsoleEntry: (_) {},
                  ),
                ),
              ] else if (isDart && _code.contains('Widget build')) ...[
                const SizedBox(height: 12),
                LimitedWidgetPreview(dartCode: _code),
              ],

              if (_runOutput.isNotEmpty) ...[
                const SizedBox(height: 12),
                AcademyCard(
                  child: Text(
                    _runOutput,
                    style: AppTheme.codeStyle(fontSize: 12, color: p.text),
                  ),
                ),
              ],

              const SizedBox(height: 12),
              // Hints & Solution Explanation
              Row(
                children: [
                  if (_revealedHints < ex.hints.length)
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _revealedHints++),
                      icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                      label: Text('Hint ($_revealedHints/${ex.hints.length})'),
                    ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() => _showSolution = !_showSolution),
                    child: Text(_showSolution ? 'Hide Solution' : 'Show Solution'),
                  ),
                ],
              ),
              if (_revealedHints > 0) ...[
                const SizedBox(height: 8),
                AcademyCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < _revealedHints && i < ex.hints.length; i++)
                        Text(
                          'Hint ${i + 1}: ${ex.hints[i]}',
                          style: TextStyle(fontSize: 13, color: p.text),
                        ),
                    ],
                  ),
                ),
              ],
              if (_showSolution) ...[
                const SizedBox(height: 8),
                AcademyCodeBlock(
                  title: 'Solution',
                  language: ex.language,
                  code: ex.solutionCode,
                ),
                const SizedBox(height: 8),
                AcademyCard(
                  child: Text(
                    ex.solutionExplanation,
                    style: TextStyle(fontSize: 13, color: p.text),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
