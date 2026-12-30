import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/challenge.dart';
import '../../../shared/models/project.dart';
import '../../../shared/widgets/app_card.dart';
import '../../auth/state/auth_state.dart';
import '../../playground/state/playground_state.dart';
import '../data/challenge_generator_service.dart';
import '../state/recall_state.dart';
import 'widgets/recall_check_runner.dart';

/// Generates a Recall challenge from a saved [Project], validates every check
/// against the original code inside the sandboxed WebView, and lets the user
/// review/edit before saving.
class CreateChallengeScreen extends ConsumerStatefulWidget {
  const CreateChallengeScreen({
    super.key,
    required this.projectId,
    this.checkRunnerController,
  });

  final String projectId;
  final RecallCheckRunnerController? checkRunnerController;

  @override
  ConsumerState<CreateChallengeScreen> createState() =>
      _CreateChallengeScreenState();
}

class _CreateChallengeScreenState extends ConsumerState<CreateChallengeScreen> {
  late final RecallCheckRunnerController _checkRunnerController =
      widget.checkRunnerController ?? RecallCheckRunnerController();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _newReqController = TextEditingController();

  Project? _project;
  bool _loading = true;
  bool _validating = false;
  String? _error;

  List<String> _requirements = [];
  List<ChallengeCheck> _checks = [];
  List<CheckResult>? _validationResults;

  @override
  void initState() {
    super.initState();
    _loadAndGenerate();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _newReqController.dispose();
    super.dispose();
  }

  Future<void> _loadAndGenerate() async {
    final project = await ref
        .read(projectRepositoryProvider)
        .loadById(widget.projectId);
    if (!mounted) return;
    if (project == null) {
      setState(() {
        _loading = false;
        _error = 'Project not found.';
      });
      return;
    }

    final auth = ref.read(authProvider).value;
    final generator = ChallengeGeneratorService(ref.read(apiClientProvider));
    final draft = await generator.generateFromProject(
      project: project,
      baseUrl: auth?.isSignedIn == true ? auth?.baseUrl : null,
      token: auth?.isSignedIn == true ? auth?.token : null,
    );
    if (!mounted) return;

    _titleController.text = draft.title;
    _descController.text = draft.description;
    setState(() {
      _project = project;
      _requirements = [...draft.requirements];
      _checks = [...draft.checks];
      _loading = false;
    });

    // Defer sandboxed validation until RecallCheckRunner mounts.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _validateOriginalCode();
      }
    });
  }

  Challenge _buildDraftChallenge() {
    final p = _project!;
    return Challenge(
      id: 'custom-${p.id}',
      title: _titleController.text.trim().isEmpty
          ? p.name
          : _titleController.text.trim(),
      description: _descController.text.trim(),
      requirements: _requirements,
      checks: _checks,
      referenceHtml: p.html,
      referenceCss: p.css,
      referenceJs: p.js,
    );
  }

  Future<void> _validateOriginalCode() async {
    final p = _project;
    if (p == null || _checks.isEmpty || _validating) return;
    setState(() => _validating = true);

    final results = await _checkRunnerController.evaluate(
      challenge: _buildDraftChallenge(),
      html: p.html,
      css: p.css,
      js: p.js,
    );
    if (!mounted) return;
    setState(() {
      _validating = false;
      _validationResults = results;
    });
  }

  bool get _allChecksPassed {
    final results = _validationResults;
    if (_checks.isEmpty || results == null || results.length != _checks.length) {
      return false;
    }
    return results.every((r) => r.passed);
  }

  Future<void> _saveChallenge() async {
    if (!_allChecksPassed) return;
    final challenge = _buildDraftChallenge();
    await ref.read(customChallengesProvider.notifier).saveChallenge(challenge);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved recall challenge "${challenge.title}"')),
    );
    context.go('${AppRoutes.recall}?id=${challenge.id}');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Create Recall Challenge')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _project == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Create Recall Challenge')),
        body: Center(
          child: Text(
            _error ?? 'Unable to load project.',
            style: const TextStyle(color: AppColors.error),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Recall Challenge'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton(
              key: const Key('save-challenge-button'),
              onPressed: _allChecksPassed ? _saveChallenge : null,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Sandboxed WebView runner (all generated checks run exclusively here)
          RecallCheckRunner(controller: _checkRunnerController),

          AppCard(
            borderColor: (_allChecksPassed ? AppColors.success : AppColors.error)
                .withValues(alpha: 0.5),
            child: Row(
              children: [
                Icon(
                  _validating
                      ? Icons.hourglass_top_rounded
                      : (_allChecksPassed
                            ? Icons.verified_rounded
                            : Icons.warning_amber_rounded),
                  color: _validating
                      ? AppColors.secondary
                      : (_allChecksPassed
                            ? AppColors.success
                            : AppColors.error),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _validating
                        ? 'Validating original project code in sandbox...'
                        : (_allChecksPassed
                              ? 'Original code passed all ${_checks.length} sandboxed checks. Ready to save.'
                              : 'Every check must pass against the original code in the sandboxed preview before saving.'),
                    style: const TextStyle(fontSize: 12.5, color: AppColors.text),
                  ),
                ),
                TextButton(
                  onPressed: _validating ? null : _validateOriginalCode,
                  child: const Text('Re-check'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CHALLENGE DETAILS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('challenge-title-field'),
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('challenge-description-field'),
                  controller: _descController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'REQUIREMENTS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                ...List.generate(_requirements.length, (i) {
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          '• ${_requirements[i]}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          setState(() => _requirements.removeAt(i));
                        },
                      ),
                    ],
                  );
                }),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newReqController,
                        decoration: const InputDecoration(
                          hintText: 'Add requirement...',
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_rounded),
                      onPressed: () {
                        final text = _newReqController.text.trim();
                        if (text.isEmpty) return;
                        setState(() {
                          _requirements.add(text);
                          _newReqController.clear();
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SANDBOXED DOM CHECKS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                ...List.generate(_checks.length, (i) {
                  final check = _checks[i];
                  final result =
                      _validationResults != null &&
                          i < _validationResults!.length
                      ? _validationResults![i]
                      : null;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                result == null
                                    ? Icons.help_outline_rounded
                                    : (result.passed
                                          ? Icons.check_circle_rounded
                                          : Icons.cancel_rounded),
                                size: 18,
                                color: result == null
                                    ? AppColors.muted
                                    : (result.passed
                                          ? AppColors.success
                                          : AppColors.error),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  check.label,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.text,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _checks.removeAt(i);
                                    _validationResults = null;
                                  });
                                  _validateOriginalCode();
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            check.jsAssertion,
                            style: AppTheme.codeStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
