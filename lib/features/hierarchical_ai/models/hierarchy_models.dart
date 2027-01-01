/// Models for CodeRecall's hierarchical programming AI tutor.

class HierarchyLanguage {
  const HierarchyLanguage({
    required this.languageId,
    required this.name,
    required this.description,
  });

  final String languageId;
  final String name;
  final String description;

  factory HierarchyLanguage.fromJson(Map<String, dynamic> json) {
    return HierarchyLanguage(
      languageId: (json['language_id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
    );
  }
}

class HierarchyRecommendation {
  const HierarchyRecommendation({
    required this.conceptId,
    required this.title,
    required this.topicTitle,
    required this.reason,
    required this.priority,
  });

  final String conceptId;
  final String title;
  final String topicTitle;
  final String reason;
  final String priority;

  factory HierarchyRecommendation.fromJson(Map<String, dynamic> json) {
    return HierarchyRecommendation(
      conceptId: (json['concept_id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      topicTitle: (json['topic_title'] as String?) ?? '',
      reason: (json['reason'] as String?) ?? '',
      priority: (json['priority'] as String?) ?? 'next_unlocked',
    );
  }
}

class HierarchyPracticeExercise {
  const HierarchyPracticeExercise({
    required this.exerciseId,
    required this.prompt,
    required this.starterCode,
    required this.hints,
  });

  final String exerciseId;
  final String prompt;
  final String starterCode;
  final List<String> hints;

  factory HierarchyPracticeExercise.fromJson(Map<String, dynamic> json) {
    return HierarchyPracticeExercise(
      exerciseId: (json['exercise_id'] as String?) ?? '',
      prompt: (json['prompt'] as String?) ?? '',
      starterCode: (json['starter_code'] as String?) ?? '',
      hints: (json['hints'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class TeachPlan {
  const TeachPlan({
    required this.identifiedLanguage,
    required this.identifiedSubject,
    required this.identifiedTopic,
    required this.identifiedSubtopic,
    required this.learnerLevel,
    required this.requestedConceptId,
    required this.taughtConceptId,
    required this.taughtConceptTitle,
    required this.redirectedToPrerequisite,
    required this.missingPrerequisites,
    required this.explanation,
    required this.codeExample,
    required this.lineByLine,
    required this.expectedOutput,
    required this.realWorldApplication,
    this.practiceExercise,
    required this.nextRecommendations,
    this.aiCoachNote,
  });

  final String identifiedLanguage;
  final String identifiedSubject;
  final String identifiedTopic;
  final String identifiedSubtopic;
  final String learnerLevel;
  final String requestedConceptId;
  final String taughtConceptId;
  final String taughtConceptTitle;
  final bool redirectedToPrerequisite;
  final List<String> missingPrerequisites;
  final String explanation;
  final String codeExample;
  final List<String> lineByLine;
  final String expectedOutput;
  final String realWorldApplication;
  final HierarchyPracticeExercise? practiceExercise;
  final List<HierarchyRecommendation> nextRecommendations;
  final String? aiCoachNote;

  factory TeachPlan.fromJson(Map<String, dynamic> json) {
    final missing = (json['missing_prerequisites'] as List<dynamic>? ?? [])
        .map((e) => (e as Map<String, dynamic>)['title']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    final exRaw = json['practice_exercise'];
    return TeachPlan(
      identifiedLanguage: (json['identified_language'] as String?) ?? '',
      identifiedSubject: (json['identified_subject'] as String?) ?? '',
      identifiedTopic: (json['identified_topic'] as String?) ?? '',
      identifiedSubtopic: (json['identified_subtopic'] as String?) ?? '',
      learnerLevel: (json['learner_level'] as String?) ?? 'beginner',
      requestedConceptId: (json['requested_concept_id'] as String?) ?? '',
      taughtConceptId: (json['taught_concept_id'] as String?) ?? '',
      taughtConceptTitle: (json['taught_concept_title'] as String?) ?? '',
      redirectedToPrerequisite:
          (json['redirected_to_prerequisite'] as bool?) ?? false,
      missingPrerequisites: missing,
      explanation: (json['explanation'] as String?) ?? '',
      codeExample: (json['code_example'] as String?) ?? '',
      lineByLine: (json['line_by_line'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      expectedOutput: (json['expected_output'] as String?) ?? '',
      realWorldApplication: (json['real_world_application'] as String?) ?? '',
      practiceExercise: exRaw is Map<String, dynamic>
          ? HierarchyPracticeExercise.fromJson(exRaw)
          : null,
      nextRecommendations:
          (json['next_recommendations'] as List<dynamic>? ?? [])
              .map(
                (e) => HierarchyRecommendation.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList(),
      aiCoachNote: json['ai_coach_note'] as String?,
    );
  }
}

class PracticeEvaluationResult {
  const PracticeEvaluationResult({
    required this.conceptId,
    required this.isCorrect,
    required this.score,
    required this.feedback,
    required this.expectedOutput,
    required this.isMastered,
    required this.masteryScore,
    required this.nextRecommendations,
  });

  final String conceptId;
  final bool isCorrect;
  final double score;
  final String feedback;
  final String expectedOutput;
  final bool isMastered;
  final double masteryScore;
  final List<HierarchyRecommendation> nextRecommendations;

  factory PracticeEvaluationResult.fromJson(Map<String, dynamic> json) {
    final mastery = (json['mastery'] as Map<String, dynamic>?) ?? {};
    return PracticeEvaluationResult(
      conceptId: (json['concept_id'] as String?) ?? '',
      isCorrect: (json['is_correct'] as bool?) ?? false,
      score: ((json['score'] as num?) ?? 0).toDouble(),
      feedback: (json['feedback'] as String?) ?? '',
      expectedOutput: (json['expected_output'] as String?) ?? '',
      isMastered: (mastery['is_mastered'] as bool?) ?? false,
      masteryScore: ((mastery['mastery_score'] as num?) ?? 0).toDouble(),
      nextRecommendations:
          (json['next_recommendations'] as List<dynamic>? ?? [])
              .map(
                (e) => HierarchyRecommendation.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList(),
    );
  }
}
