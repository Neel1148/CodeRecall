import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/hierarchical_ai_service.dart';
import '../models/hierarchy_models.dart';

class HierarchicalTutorState {
  const HierarchicalTutorState({
    this.selectedLanguage = 'java',
    this.languages = const [],
    this.tree = const {},
    this.masteredConceptIds = const {},
    this.progressPercent = 0,
    this.currentPlan,
    this.lastEvaluation,
    this.isLoading = false,
    this.error,
  });

  final String selectedLanguage;
  final List<HierarchyLanguage> languages;
  final Map<String, dynamic> tree;
  final Set<String> masteredConceptIds;
  final double progressPercent;
  final TeachPlan? currentPlan;
  final PracticeEvaluationResult? lastEvaluation;
  final bool isLoading;
  final String? error;

  HierarchicalTutorState copyWith({
    String? selectedLanguage,
    List<HierarchyLanguage>? languages,
    Map<String, dynamic>? tree,
    Set<String>? masteredConceptIds,
    double? progressPercent,
    TeachPlan? currentPlan,
    PracticeEvaluationResult? lastEvaluation,
    bool clearEvaluation = false,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return HierarchicalTutorState(
      selectedLanguage: selectedLanguage ?? this.selectedLanguage,
      languages: languages ?? this.languages,
      tree: tree ?? this.tree,
      masteredConceptIds: masteredConceptIds ?? this.masteredConceptIds,
      progressPercent: progressPercent ?? this.progressPercent,
      currentPlan: currentPlan ?? this.currentPlan,
      lastEvaluation:
          clearEvaluation ? null : (lastEvaluation ?? this.lastEvaluation),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final hierarchicalTutorProvider =
    NotifierProvider<HierarchicalTutorNotifier, HierarchicalTutorState>(
  HierarchicalTutorNotifier.new,
);

class HierarchicalTutorNotifier extends Notifier<HierarchicalTutorState> {
  @override
  HierarchicalTutorState build() {
    return const HierarchicalTutorState();
  }

  Future<void> loadLanguage(String languageId) async {
    state = state.copyWith(
      selectedLanguage: languageId,
      isLoading: true,
      clearError: true,
    );
    try {
      final svc = ref.read(hierarchicalAiServiceProvider);
      final langs = state.languages.isEmpty
          ? await svc.fetchLanguages()
          : state.languages;
      final tree = await svc.fetchLanguageTree(languageId);
      final prog = await svc.fetchProgress(languageId);
      final mastered = (prog['completed_concept_ids'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet();
      final pct = ((prog['progress_percent'] as num?) ?? 0).toDouble();

      state = state.copyWith(
        languages: langs,
        tree: tree,
        masteredConceptIds: mastered,
        progressPercent: pct,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> askTutor({required String query, String? conceptId}) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearEvaluation: true,
    );
    try {
      final svc = ref.read(hierarchicalAiServiceProvider);
      final plan = await svc.teach(
        query: query,
        language: state.selectedLanguage,
        conceptId: conceptId,
      );
      state = state.copyWith(currentPlan: plan, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> submitPractice({
    required String conceptId,
    required String answer,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final svc = ref.read(hierarchicalAiServiceProvider);
      final evalResult = await svc.submitPractice(
        conceptId: conceptId,
        submittedAnswer: answer,
      );
      final updatedMastered = {...state.masteredConceptIds};
      if (evalResult.isMastered) {
        updatedMastered.add(conceptId);
      }
      state = state.copyWith(
        lastEvaluation: evalResult,
        masteredConceptIds: updatedMastered,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}
