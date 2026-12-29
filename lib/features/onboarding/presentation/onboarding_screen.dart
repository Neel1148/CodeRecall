import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../auth/state/auth_state.dart';

/// Onboarding screen: experience level, interests, daily target, learning goal.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const List<String> _levels = ['beginner', 'intermediate', 'advanced'];
  static const List<int> _targets = [10, 15, 30, 60];
  static const List<String> _allInterests = [
    'dart',
    'flutter',
    'html_css',
    'javascript',
    'react',
    'node',
    'express',
    'mongodb',
  ];

  late String _level;
  late int _dailyTarget;
  late Set<String> _interests;
  late TextEditingController _goalController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(authProvider).value?.activeOnboarding;
    _level = existing?.experienceLevel ?? 'beginner';
    _dailyTarget = existing?.dailyTargetMinutes ?? 15;
    _interests = {...(existing?.interests ?? const ['flutter', 'mern'])};
    _goalController = TextEditingController(text: existing?.learningGoal ?? '');
  }

  @override
  void dispose() {
    _goalController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(authProvider.notifier).saveOnboarding(
        OnboardingProfile(
          experienceLevel: _level,
          interests: _interests.toList(),
          dailyTargetMinutes: _dailyTarget,
          learningGoal: _goalController.text.trim(),
          completed: true,
        ),
      );
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Learning Setup')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EXPERIENCE LEVEL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: _levels.map((lvl) {
                    return ChoiceChip(
                      label: Text(lvl),
                      selected: _level == lvl,
                      selectedColor: AppColors.accent.withValues(alpha: 0.25),
                      onSelected: (_) => setState(() => _level = lvl),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Text(
                  'DAILY TARGET',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: _targets.map((mins) {
                    return ChoiceChip(
                      label: Text('$mins min'),
                      selected: _dailyTarget == mins,
                      selectedColor: AppColors.secondary.withValues(alpha: 0.25),
                      onSelected: (_) => setState(() => _dailyTarget = mins),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Text(
                  'INTERESTS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _allInterests.map((item) {
                    final selected = _interests.contains(item);
                    return FilterChip(
                      label: Text(item),
                      selected: selected,
                      selectedColor: AppColors.accent.withValues(alpha: 0.25),
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _interests.add(item);
                          } else {
                            _interests.remove(item);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _goalController,
                  decoration: const InputDecoration(
                    labelText: 'Learning goal (optional)',
                    hintText: 'e.g. Build full-stack apps from memory',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Saving...' : 'Save Preferences'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
