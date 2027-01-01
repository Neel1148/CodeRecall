import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/hierarchical_ai_service.dart';

class AiTrainingDashboardSheet extends ConsumerStatefulWidget {
  const AiTrainingDashboardSheet({super.key});

  @override
  ConsumerState<AiTrainingDashboardSheet> createState() =>
      _AiTrainingDashboardSheetState();
}

class _AiTrainingDashboardSheetState
    extends ConsumerState<AiTrainingDashboardSheet> {
  Map<String, dynamic>? _status;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data =
          await ref.read(hierarchicalAiServiceProvider).fetchTrainingStatus();
      if (mounted) setState(() => _status = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _runAction(String action) async {
    try {
      await ref.read(hierarchicalAiServiceProvider).triggerTrainingAction(action);
      await _refresh();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _status ?? const {};
    final ds = (s['dataset_size'] as Map<String, dynamic>?) ?? const {};
    final versions = (s['versions'] as List<dynamic>?) ?? const [];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                shrinkWrap: true,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('AI Training Dashboard',
                          style: Theme.of(context).textTheme.titleLarge),
                      IconButton(
                          icon: const Icon(Icons.refresh), onPressed: _refresh),
                    ],
                  ),
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 8),
                  _kv('Foundation Model', '${s['foundation_model'] ?? 'Qwen/Qwen3-1.7B'}'),
                  _kv('Active Version', '${s['current_version'] ?? 'base'}'),
                  _kv('Training Status', '${s['training_status'] ?? 'idle'}'),
                  _kv('Dataset (Train / Val / Test)',
                      '${ds['train'] ?? 0} / ${ds['validation'] ?? 0} / ${ds['test'] ?? 0}'),
                  _kv('Epoch / Step', '${s['epoch'] ?? '-'} / ${s['global_step'] ?? '-'}'),
                  _kv('Train / Val Loss',
                      '${s['training_loss'] ?? '-'} / ${s['validation_loss'] ?? '-'}'),
                  _kv('GPU / VRAM (MB)',
                      '${s['gpu_device'] ?? '-'} (${s['vram_allocated_mb'] ?? 0} MB)'),
                  _kv('RAM Usage',
                      '${s['ram_used_gb'] ?? 0} / ${s['ram_total_gb'] ?? 0} GB (${s['ram_used_percent'] ?? 0}%)'),
                  _kv('Adapter Path', '${s['adapter_path'] ?? '-'}'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _runAction('start'),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Start Training'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _runAction('stop'),
                        icon: const Icon(Icons.stop),
                        label: const Text('Stop'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _runAction('evaluate'),
                        icon: const Icon(Icons.assessment),
                        label: const Text('Evaluate'),
                      ),
                    ],
                  ),
                  if (versions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('Adapter Versions',
                        style: Theme.of(context).textTheme.titleSmall),
                    for (final v in versions)
                      ListTile(
                        dense: true,
                        title: Text('${v['version']}'),
                        subtitle: Text('Examples: ${v['train_examples'] ?? 0}'),
                        trailing: TextButton(
                          onPressed: () async {
                            await ref
                                .read(hierarchicalAiServiceProvider)
                                .switchModelVersion('${v['version']}');
                            await _refresh();
                          },
                          child: const Text('Activate'),
                        ),
                      ),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                flex: 2,
                child: Text(k,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
            Expanded(flex: 3, child: Text(v)),
          ],
        ),
      );
}
