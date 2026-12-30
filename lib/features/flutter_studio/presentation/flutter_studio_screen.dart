import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/state/auth_state.dart';
import '../../playground/presentation/widgets/code_mirror_editor.dart';
import '../data/dart_analyzer.dart';
import 'widgets/limited_widget_preview.dart';

/// Flutter Studio: offline Dart analysis, limited widget preview, and isolated
/// server-side Dart/Flutter Web builds when signed in.
class FlutterStudioScreen extends ConsumerStatefulWidget {
  const FlutterStudioScreen({super.key});

  @override
  ConsumerState<FlutterStudioScreen> createState() =>
      _FlutterStudioScreenState();
}

class _FlutterStudioScreenState extends ConsumerState<FlutterStudioScreen> {
  static const String _starterDart = '''import 'package:flutter/material.dart';

class HelloCard extends StatelessWidget {
  const HelloCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flutter Studio')),
      body: Center(
        child: Card(
          child: Column(
            children: [
              const Text('Write Flutter UI from memory'),
              ElevatedButton(
                onPressed: () {},
                child: const Text('Run Check'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}''';

  final CodeMirrorController _editorController = CodeMirrorController();
  String _code = _starterDart;
  String _previewCode = _starterDart;
  List<DartDiagnostic> _diagnostics = const [];
  bool _runningRemote = false;

  @override
  void initState() {
    super.initState();
    _diagnostics = LocalDartAnalyzer.analyze(_code);
  }

  Future<void> _analyzeAndPreview() async {
    final local = LocalDartAnalyzer.analyze(_code);
    setState(() {
      _diagnostics = local;
      _previewCode = _code;
    });

    final auth = ref.read(authProvider).value;
    if (auth != null && auth.isSignedIn && auth.token != null) {
      setState(() => _runningRemote = true);
      try {
        final res = await ref.read(apiClientProvider).request(
          method: 'POST',
          baseUrl: auth.baseUrl,
          path: '/execution/run',
          token: auth.token,
          body: {'language': 'dart', 'code': _code},
        );
        final job = res['job'] as Map<String, dynamic>?;
        if (mounted && job != null) {
          final out =
              '${job['stdout'] ?? ''}\n${job['stderr'] ?? ''}'.trim();
          setState(() {
            _diagnostics = [
              ...local,
              DartDiagnostic(
                severity: (job['exitCode'] ?? 0) == 0 ? 'info' : 'error',
                message:
                    'Server Worker (${job['status']}): ${out.isEmpty ? 'OK' : out}',
              ),
            ];
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _diagnostics = [
              ...local,
              DartDiagnostic(
                severity: 'warning',
                message: 'Remote worker unavailable: $e',
              ),
            ];
          });
        }
      } finally {
        if (mounted) setState(() => _runningRemote = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flutter Studio'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ElevatedButton.icon(
              onPressed: _runningRemote ? null : _analyzeAndPreview,
              icon: _runningRemote
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow_rounded, size: 18),
              label: const Text('Analyze & Preview'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: CodeMirrorEditor(
              controller: _editorController,
              initialCode: _code,
              language: 'js',
              onChanged: (val) => _code = val,
            ),
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: LimitedWidgetPreview(dartCode: _previewCode),
            ),
          ),
          Container(
            height: 92,
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: ListView.builder(
              itemCount: _diagnostics.length,
              itemBuilder: (context, index) {
                final d = _diagnostics[index];
                final color = switch (d.severity) {
                  'error' => AppColors.error,
                  'warning' => const Color(0xFFB45309),
                  _ => const Color(0xFF15803D),
                };
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '[${d.severity.toUpperCase()}] ${d.message}',
                    style: AppTheme.codeStyle(fontSize: 11.5, color: color),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
