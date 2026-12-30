import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/state/auth_state.dart';
import '../../playground/presentation/widgets/code_mirror_editor.dart';

/// Backend Sandbox: Node.js, Express routes, and MongoDB queries executed
/// in the backend's isolated worker process/container.
class BackendSandboxScreen extends ConsumerStatefulWidget {
  const BackendSandboxScreen({super.key});

  @override
  ConsumerState<BackendSandboxScreen> createState() =>
      _BackendSandboxScreenState();
}

class _BackendSandboxScreenState extends ConsumerState<BackendSandboxScreen> {
  static const Map<String, String> _templates = {
    'node': '''const items = ['HTML', 'CSS', 'JS', 'Node'];
console.log('Stack count:', items.length);
console.log(items.join(' -> '));''',
    'express': '''const app = express();

app.get('/api/status', (_req, res) => {
  res.json({ ok: true, service: 'coderecall-sandbox' });
});

const response = await app.simulate('GET', '/api/status');
console.log(JSON.stringify(response, null, 2));''',
    'mongodb': '''await db.collection('cards').insertOne({
  topic: 'Express Middleware',
  intervalDays: 3,
});

const due = await db.collection('cards').find({ topic: 'Express Middleware' });
console.log('Found docs:', JSON.stringify(due));''',
  };

  final CodeMirrorController _editorController = CodeMirrorController();
  String _selectedLang = 'express';
  String _code = _templates['express']!;
  String _output = 'Tap "Run Sandbox" to execute in the isolated backend worker.';
  bool _isError = false;
  bool _running = false;

  Future<void> _selectTemplate(String lang) async {
    setState(() {
      _selectedLang = lang;
      _code = _templates[lang]!;
    });
    await _editorController.setDocument(_code, 'js');
  }

  Future<void> _runSandbox() async {
    final auth = ref.read(authProvider).value;
    if (auth == null || !auth.isSignedIn || auth.token == null) {
      setState(() {
        _isError = false;
        _output =
            'Sign in on Profile to execute $_selectedLang code in the isolated backend worker.';
      });
      return;
    }

    setState(() {
      _running = true;
      _isError = false;
      _output = 'Running in isolated worker...';
    });

    try {
      final res = await ref.read(apiClientProvider).request(
        method: 'POST',
        baseUrl: auth.baseUrl,
        path: '/execution/run',
        token: auth.token,
        body: {'language': _selectedLang, 'code': _code},
      );
      final job = res['job'] as Map<String, dynamic>?;
      if (mounted && job != null) {
        final stdout = (job['stdout'] as String?) ?? '';
        final stderr = (job['stderr'] as String?) ?? '';
        final exitCode = (job['exitCode'] as int?) ?? 0;
        setState(() {
          _isError = exitCode != 0 || stderr.isNotEmpty;
          _output = [
            if (stdout.isNotEmpty) stdout.trim(),
            if (stderr.isNotEmpty) 'ERR: ${stderr.trim()}',
            if (stdout.isEmpty && stderr.isEmpty) '(no output, exit $exitCode)',
          ].join('\n');
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _output = 'Worker request failed: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backend Sandbox'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ElevatedButton.icon(
              onPressed: _running ? null : _runSandbox,
              icon: _running
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow_rounded, size: 18),
              label: const Text('Run Sandbox'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: ['node', 'express', 'mongodb'].map((lang) {
                final selected = _selectedLang == lang;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(lang.toUpperCase()),
                    selected: selected,
                    selectedColor: AppColors.accent.withValues(alpha: 0.25),
                    backgroundColor: AppColors.card,
                    side: BorderSide(
                      color: selected ? AppColors.accent : AppColors.border,
                    ),
                    onSelected: (_) => _selectTemplate(lang),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            flex: 6,
            child: CodeMirrorEditor(
              controller: _editorController,
              initialCode: _code,
              language: 'js',
              onChanged: (val) => _code = val,
            ),
          ),
          Container(
            height: 150,
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SingleChildScrollView(
              child: Text(
                _output,
                style: AppTheme.codeStyle(
                  fontSize: 12,
                  color: _isError ? AppColors.error : const Color(0xFF15803D),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
