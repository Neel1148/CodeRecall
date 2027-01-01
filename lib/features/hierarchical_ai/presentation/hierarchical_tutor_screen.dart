import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/widgets/app_card.dart';
import '../data/hierarchical_ai_service.dart';
import '../state/hierarchical_ai_state.dart';
import 'ai_training_dashboard_sheet.dart';

/// Hierarchical Programming AI Tutor screen:
/// 1) 9-language selector + progress bar
/// 2) Expandable Subject -> Topic -> Concept tree with mastery badges
/// 3) Prerequisite-aware 12-step AI Tutor + Practice Evaluation
class HierarchicalTutorScreen extends ConsumerStatefulWidget {
  const HierarchicalTutorScreen({super.key});

  @override
  ConsumerState<HierarchicalTutorScreen> createState() =>
      _HierarchicalTutorScreenState();
}

class _HierarchicalTutorScreenState
    extends ConsumerState<HierarchicalTutorScreen> {
  final _queryController = TextEditingController();
  final _answerController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(hierarchicalTutorProvider.notifier).loadLanguage('java'),
    );
  }

  @override
  void dispose() {
    _queryController.dispose();
    _answerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(hierarchicalTutorProvider);
    final notifier = ref.read(hierarchicalTutorProvider.notifier);
    final subjects = (state.tree['subjects'] as List<dynamic>? ?? []);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hierarchical AI Tutor'),
        actions: [
          IconButton(
            tooltip: 'AI Training Dashboard',
            icon: const Icon(Icons.model_training),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const AiTrainingDashboardSheet(),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Language chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final lang in state.languages)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(lang.name),
                      selected: state.selectedLanguage == lang.languageId,
                      onSelected: (_) => notifier.loadLanguage(lang.languageId),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Progress banner
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${state.selectedLanguage.toUpperCase()} Mastery: ${state.progressPercent.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: (state.progressPercent / 100).clamp(0.0, 1.0),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Ask AI Tutor input
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _queryController,
                  decoration: const InputDecoration(
                    hintText: 'Ask any concept (e.g. Inheritance, useEffect)...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: state.isLoading
                    ? null
                    : () {
                        final q = _queryController.text.trim();
                        if (q.isNotEmpty) {
                          notifier.askTutor(query: q);
                        }
                      },
                child: const Text('Teach'),
              ),
            ],
          ),
          if (state.isLoading) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(),
          ],
          if (state.error != null) ...[
            const SizedBox(height: 10),
            Text(
              state.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],

          // Active 12-Step Teaching Plan
          if (state.currentPlan != null) ...[
            const SizedBox(height: 16),
            _TeachingPlanCard(
              plan: state.currentPlan!,
              answerController: _answerController,
              evaluation: state.lastEvaluation,
              onSubmitAnswer: (conceptId, answer) {
                notifier.submitPractice(conceptId: conceptId, answer: answer);
              },
              onSelectConcept: (conceptId, title) {
                notifier.askTutor(query: title, conceptId: conceptId);
              },
            ),
          ],

          // Hierarchical Curriculum Tree
          const SizedBox(height: 16),
          Text(
            'Curriculum Hierarchy',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final subj in subjects)
            AppCard(
              padding: const EdgeInsets.all(8),
              child: ExpansionTile(
                title: Text((subj['title'] as String?) ?? ''),
                children: [
                  for (final topic in (subj['topics'] as List<dynamic>? ?? []))
                    ExpansionTile(
                      title: Text((topic['title'] as String?) ?? ''),
                      subtitle: Text((topic['difficulty'] as String?) ?? ''),
                      children: [
                        for (final sub
                            in (topic['subtopics'] as List<dynamic>? ?? []))
                          for (final c
                              in (sub['concepts'] as List<dynamic>? ?? []))
                            ListTile(
                              dense: true,
                              leading: Icon(
                                state.masteredConceptIds
                                        .contains(c['concept_id'])
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: state.masteredConceptIds
                                        .contains(c['concept_id'])
                                    ? Colors.green
                                    : null,
                              ),
                              title: Text((c['title'] as String?) ?? ''),
                              subtitle: Text(
                                '${c['difficulty']} • ${(c['prerequisite_ids'] as List?)?.length ?? 0} prereq(s)',
                              ),
                              onTap: () {
                                notifier.askTutor(
                                  query: (c['title'] as String?) ?? '',
                                  conceptId: c['concept_id'] as String?,
                                );
                              },
                            ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TeachingPlanCard extends StatelessWidget {
  const _TeachingPlanCard({
    required this.plan,
    required this.answerController,
    required this.evaluation,
    required this.onSubmitAnswer,
    required this.onSelectConcept,
  });

  final dynamic plan;
  final TextEditingController answerController;
  final dynamic evaluation;
  final void Function(String conceptId, String answer) onSubmitAnswer;
  final void Function(String conceptId, String title) onSelectConcept;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (plan.redirectedToPrerequisite)
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Prerequisite Check: Missing ${plan.missingPrerequisites.join(", ")}. Teaching this prerequisite first!',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          Text(
            plan.taughtConceptTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            '${plan.identifiedLanguage.toUpperCase()} • ${plan.identifiedSubject} • ${plan.identifiedTopic} (${plan.learnerLevel})',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Text(plan.explanation),
          if (plan.codeExample.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Code Block:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0B0F10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF1F2937)),
              ),
              child: Text(
                plan.codeExample,
                style: const TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 13.5,
                  color: Color(0xFF4ADE80),
                ),
              ),
            ),
          ],
          if (plan.expectedOutput.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Expected Output: ${plan.expectedOutput}'),
          ],
          const SizedBox(height: 8),
          const Text(
            'Why It Is Used:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(plan.realWorldApplication),
          if (plan.practiceExercise != null) ...[
            const Divider(height: 24),
            const Text(
              'Practice Exercise (Required for Mastery)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(plan.practiceExercise.prompt),
            const SizedBox(height: 8),
            TextField(
              controller: answerController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: plan.practiceExercise.starterCode,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => onSubmitAnswer(
                plan.taughtConceptId,
                answerController.text,
              ),
              icon: const Icon(Icons.check_rounded),
              label: const Text('Submit Practice Answer'),
            ),
          ],
          if (evaluation != null) ...[
            const SizedBox(height: 10),
            Text(
              '${evaluation.isCorrect ? "Correct!" : "Needs Practice"} (Mastery: ${(evaluation.masteryScore * 100).toStringAsFixed(0)}%, Mastered: ${evaluation.isMastered ? "Yes" : "No"}) — ${evaluation.feedback}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: evaluation.isCorrect ? Colors.green : Colors.orange,
              ),
            ),
          ],
          if (plan.nextRecommendations.isNotEmpty) ...[
            const Divider(height: 24),
            const Text(
              'Recommended Next Topics:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final rec in plan.nextRecommendations)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(rec.title),
                subtitle: Text(rec.reason),
                trailing: const Icon(Icons.arrow_forward_rounded, size: 18),
                onTap: () => onSelectConcept(rec.conceptId, rec.title),
              ),
          ],
        ],
      ),
    );
  }
}
