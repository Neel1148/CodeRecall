import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/project.dart';
import '../../ai_mentor/presentation/ai_mentor_sheet.dart';
import '../state/playground_state.dart';
import 'widgets/code_mirror_editor.dart';
import 'widgets/console_panel.dart';
import 'widgets/preview_webview.dart';

enum _PaneMode { split, editorExpanded, previewExpanded }

/// Full-featured HTML/CSS/JS Playground with CodeMirror 6, sandboxed preview,
/// console output, resizable/expandable split, Stop button, and autosave.
class PlaygroundScreen extends ConsumerStatefulWidget {
  const PlaygroundScreen({super.key, this.projectId});

  final String? projectId;

  @override
  ConsumerState<PlaygroundScreen> createState() => _PlaygroundScreenState();
}

class _PlaygroundScreenState extends ConsumerState<PlaygroundScreen> {
  static const List<({String name, String lang})> _files = [
    (name: 'index.html', lang: 'html'),
    (name: 'style.css', lang: 'css'),
    (name: 'script.js', lang: 'js'),
  ];

  final CodeMirrorController _editorController = CodeMirrorController();
  final PreviewController _previewController = PreviewController();

  Project? _project;
  int _selectedFileIndex = 0;
  _PaneMode _paneMode = _PaneMode.split;
  double _splitRatio = 0.52;

  int _previewGeneration = 0;
  bool _consoleExpanded = false;
  final List<ConsoleEntry> _consoleEntries = [];

  Timer? _autosaveTimer;
  String _saveStatus = 'Saved';

  @override
  void initState() {
    super.initState();
    _initProject();
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    super.dispose();
  }

  Future<void> _initProject() async {
    Project? loaded;
    if (widget.projectId != null && widget.projectId!.isNotEmpty) {
      loaded = await ref
          .read(projectRepositoryProvider)
          .loadById(widget.projectId!);
    }
    loaded ??= await ref.read(projectsProvider.notifier).createProject();
    if (!mounted) return;
    setState(() {
      _project = loaded;
    });
    await _editorController.setDocument(
      _codeForFile(_selectedFileIndex),
      _files[_selectedFileIndex].lang,
    );
    await _runCode();
  }

  String _codeForFile(int index) {
    final p = _project;
    if (p == null) return '';
    return switch (index) {
      0 => p.html,
      1 => p.css,
      _ => p.js,
    };
  }

  void _onEditorChanged(String code) {
    final p = _project;
    if (p == null) return;
    final updated = switch (_selectedFileIndex) {
      0 => p.copyWith(html: code),
      1 => p.copyWith(css: code),
      _ => p.copyWith(js: code),
    };
    _project = updated;
    if (_saveStatus != 'Saving...') {
      setState(() => _saveStatus = 'Saving...');
    }
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 500), () async {
      final current = _project;
      if (current == null) return;
      await ref.read(projectsProvider.notifier).saveProject(current);
      if (mounted) {
        setState(() => _saveStatus = 'Saved');
      }
    });
  }

  Future<void> _selectTab(int index) async {
    if (index == _selectedFileIndex) return;
    setState(() => _selectedFileIndex = index);
    await _editorController.setDocument(
      _codeForFile(index),
      _files[index].lang,
    );
  }

  Future<void> _runCode() async {
    final p = _project;
    if (p == null) return;
    setState(() => _consoleEntries.clear());
    await _previewController.run(
      html: p.html,
      css: p.css,
      js: p.js,
      isReact: p.projectType == 'react',
    );
  }

  void _stopPreview() {
    setState(() {
      _previewGeneration += 1;
      _consoleEntries.add(
        ConsoleEntry(
          level: 'info',
          message: 'Preview stopped and reset.',
          timestamp: DateTime.now(),
        ),
      );
    });
  }

  Future<void> _renameProject() async {
    final p = _project;
    if (p == null) return;
    final controller = TextEditingController(text: p.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Rename Project'),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: AppColors.text),
          decoration: const InputDecoration(hintText: 'Project name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (newName != null && newName.isNotEmpty) {
      final updated = p.copyWith(name: newName);
      setState(() => _project = updated);
      await ref.read(projectsProvider.notifier).saveProject(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = _project;
    if (project == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: _renameProject,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                project.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              Text(
                _saveStatus,
                style: TextStyle(
                  fontSize: 11,
                  color: _saveStatus == 'Saved'
                      ? AppColors.success
                      : AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Turn into Recall Challenge',
            onPressed: () async {
              _autosaveTimer?.cancel();
              await ref.read(projectsProvider.notifier).saveProject(project);
              if (!context.mounted) return;
              context.push(
                '${AppRoutes.createChallenge}?projectId=${project.id}',
              );
            },
            icon: const Icon(
              Icons.quiz_outlined,
              color: AppColors.secondary,
              size: 20,
            ),
          ),
          IconButton(
            tooltip: 'AI Mentor',
            onPressed: () => showAiMentorSheet(
              context,
              topic: project.name,
              code: '${project.html}\n${project.css}\n${project.js}',
            ),
            icon: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.accent,
              size: 20,
            ),
          ),
          IconButton(
            tooltip: 'Find & Replace',
            onPressed: () => _editorController.toggleSearch(),
            icon: const Icon(Icons.search_rounded, size: 20),
          ),
          IconButton(
            tooltip: 'Stop & Reset Preview',
            onPressed: _stopPreview,
            icon: const Icon(
              Icons.stop_circle_outlined,
              color: AppColors.error,
              size: 22,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ElevatedButton.icon(
              onPressed: _runCode,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: const Text('Run'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // File tabs
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: List.generate(_files.length, (index) {
                final file = _files[index];
                final label =
                    index == 2 && project.projectType == 'react'
                        ? 'App.jsx'
                        : file.name;
                final selected = index == _selectedFileIndex;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      label,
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

          // Vertically stacked, resizable & expandable Editor + Preview
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final totalHeight = constraints.maxHeight;
                const dividerHeight = 22.0;

                final showEditor = _paneMode != _PaneMode.previewExpanded;
                final showPreview = _paneMode != _PaneMode.editorExpanded;

                double editorHeight;
                double previewHeight;
                if (_paneMode == _PaneMode.editorExpanded) {
                  editorHeight = totalHeight;
                  previewHeight = 0;
                } else if (_paneMode == _PaneMode.previewExpanded) {
                  editorHeight = 0;
                  previewHeight = totalHeight;
                } else {
                  final usable = (totalHeight - dividerHeight).clamp(
                    120.0,
                    totalHeight,
                  );
                  editorHeight = usable * _splitRatio;
                  previewHeight = usable - editorHeight;
                }

                return Column(
                  children: [
                    if (showEditor)
                      SizedBox(
                        height: editorHeight,
                        child: Column(
                          children: [
                            _PaneHeader(
                              title: 'EDITOR',
                              isExpanded: _paneMode == _PaneMode.editorExpanded,
                              onToggleExpand: () {
                                setState(() {
                                  _paneMode =
                                      _paneMode == _PaneMode.editorExpanded
                                      ? _PaneMode.split
                                      : _PaneMode.editorExpanded;
                                });
                              },
                            ),
                            Expanded(
                              child: CodeMirrorEditor(
                                controller: _editorController,
                                initialCode: _codeForFile(_selectedFileIndex),
                                language: _files[_selectedFileIndex].lang,
                                onChanged: _onEditorChanged,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_paneMode == _PaneMode.split)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragUpdate: (details) {
                          setState(() {
                            final next =
                                _splitRatio + (details.delta.dy / totalHeight);
                            _splitRatio = next.clamp(0.22, 0.78);
                          });
                        },
                        child: Container(
                          height: dividerHeight,
                          color: AppColors.surface,
                          child: Center(
                            child: Container(
                              width: 44,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.muted.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (showPreview)
                      SizedBox(
                        height: previewHeight,
                        child: Column(
                          children: [
                            _PaneHeader(
                              title: 'PREVIEW',
                              isExpanded:
                                  _paneMode == _PaneMode.previewExpanded,
                              onToggleExpand: () {
                                setState(() {
                                  _paneMode =
                                      _paneMode == _PaneMode.previewExpanded
                                      ? _PaneMode.split
                                      : _PaneMode.previewExpanded;
                                });
                              },
                            ),
                            Expanded(
                              child: PreviewWebView(
                                key: ValueKey('preview_$_previewGeneration'),
                                generation: _previewGeneration,
                                controller: _previewController,
                                onConsoleEntry: (entry) {
                                  if (!mounted) return;
                                  setState(() {
                                    _consoleEntries.add(entry);
                                    if (entry.level == 'error') {
                                      _consoleExpanded = true;
                                    }
                                  });
                                },
                              ),
                            ),
                            ConsolePanel(
                              entries: _consoleEntries,
                              isExpanded: _consoleExpanded,
                              onToggleExpand: () {
                                setState(
                                  () => _consoleExpanded = !_consoleExpanded,
                                );
                              },
                              onClear: () {
                                setState(() => _consoleEntries.clear());
                              },
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PaneHeader extends StatelessWidget {
  const _PaneHeader({
    required this.title,
    required this.isExpanded,
    required this.onToggleExpand,
  });

  final String title;
  final bool isExpanded;
  final VoidCallback onToggleExpand;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: AppColors.muted,
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: onToggleExpand,
            child: Icon(
              isExpanded
                  ? Icons.close_fullscreen_rounded
                  : Icons.open_in_full_rounded,
              size: 15,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
