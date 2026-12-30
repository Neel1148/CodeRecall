// Data models for the CodeRecall Programming Learning Academy.

class CodeExample {
  const CodeExample({
    required this.title,
    required this.language,
    required this.code,
    required this.expectedOutput,
  });

  final String title;
  final String language;
  final String code;
  final String expectedOutput;

  factory CodeExample.fromJson(Map<String, dynamic> json) {
    return CodeExample(
      title: (json['title'] as String?) ?? 'Example',
      language: (json['language'] as String?) ?? 'text',
      code: (json['code'] as String?) ?? '',
      expectedOutput: (json['expectedOutput'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'language': language,
    'code': code,
    'expectedOutput': expectedOutput,
  };
}

class LineExplanation {
  const LineExplanation({required this.line, required this.explanation});

  final String line;
  final String explanation;

  factory LineExplanation.fromJson(Map<String, dynamic> json) {
    return LineExplanation(
      line: (json['line'] as String?) ?? '',
      explanation: (json['explanation'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'line': line, 'explanation': explanation};
}

class PracticalExample {
  const PracticalExample({required this.title, required this.code});

  final String title;
  final String code;

  factory PracticalExample.fromJson(Map<String, dynamic> json) {
    return PracticalExample(
      title: (json['title'] as String?) ?? 'Practical Example',
      code: (json['code'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'title': title, 'code': code};
}

class AcademyExercise {
  const AcademyExercise({
    required this.id,
    required this.title,
    required this.description,
    required this.difficulty,
    required this.language,
    required this.starterCode,
    required this.expectedOutput,
    required this.hints,
    required this.solutionCode,
    required this.solutionExplanation,
    this.requiredTags = const [],
    this.requiredKeywords = const [],
  });

  final String id;
  final String title;
  final String description;
  final String difficulty;
  final String language;
  final String starterCode;
  final String expectedOutput;
  final List<String> hints;
  final String solutionCode;
  final String solutionExplanation;
  final List<String> requiredTags;
  final List<String> requiredKeywords;

  factory AcademyExercise.fromJson(Map<String, dynamic> json) {
    final rules = (json['validationRules'] as Map<String, dynamic>?) ?? const {};
    return AcademyExercise(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Practice Exercise',
      description: (json['description'] as String?) ?? '',
      difficulty: (json['difficulty'] as String?) ?? 'beginner',
      language: (json['language'] as String?) ?? 'html',
      starterCode: (json['starterCode'] as String?) ?? '',
      expectedOutput: (json['expectedOutput'] as String?) ?? '',
      hints: ((json['hints'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      solutionCode: (json['solutionCode'] as String?) ?? '',
      solutionExplanation: (json['solutionExplanation'] as String?) ?? '',
      requiredTags: ((rules['requiredTags'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      requiredKeywords:
          ((rules['requiredKeywords'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString())
              .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'difficulty': difficulty,
    'language': language,
    'starterCode': starterCode,
    'expectedOutput': expectedOutput,
    'hints': hints,
    'solutionCode': solutionCode,
    'solutionExplanation': solutionExplanation,
    'validationRules': {
      'requiredTags': requiredTags,
      'requiredKeywords': requiredKeywords,
    },
  };
}

class AcademyQuizQuestion {
  const AcademyQuizQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  factory AcademyQuizQuestion.fromJson(Map<String, dynamic> json) {
    return AcademyQuizQuestion(
      id: (json['id'] as String?) ?? '',
      question: (json['question'] as String?) ?? '',
      options: ((json['options'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      correctIndex: (json['correctIndex'] as int?) ?? 0,
      explanation: (json['explanation'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'question': question,
    'options': options,
    'correctIndex': correctIndex,
    'explanation': explanation,
  };
}

class AcademyLesson {
  const AcademyLesson({
    required this.id,
    required this.courseId,
    required this.moduleId,
    required this.title,
    required this.difficulty,
    required this.estimatedMinutes,
    required this.orderIndex,
    this.prerequisiteLessonId,
    this.nextLessonId,
    required this.objectives,
    required this.simpleExplanation,
    required this.detailedExplanation,
    required this.syntaxExplanation,
    required this.codeExamples,
    required this.lineByLineExplanation,
    required this.expectedOutput,
    required this.commonMistakes,
    required this.practicalExamples,
    required this.exercises,
    required this.quiz,
    required this.summary,
    required this.nextLessonRecommendation,
  });

  final String id;
  final String courseId;
  final String moduleId;
  final String title;
  final String difficulty;
  final int estimatedMinutes;
  final int orderIndex;
  final String? prerequisiteLessonId;
  final String? nextLessonId;
  final List<String> objectives;
  final String simpleExplanation;
  final String detailedExplanation;
  final String syntaxExplanation;
  final List<CodeExample> codeExamples;
  final List<LineExplanation> lineByLineExplanation;
  final String expectedOutput;
  final List<String> commonMistakes;
  final List<PracticalExample> practicalExamples;
  final List<AcademyExercise> exercises;
  final List<AcademyQuizQuestion> quiz;
  final String summary;
  final String nextLessonRecommendation;

  String get quizId => 'quiz-$id';

  factory AcademyLesson.fromJson(Map<String, dynamic> json) {
    return AcademyLesson(
      id: (json['id'] as String?) ?? '',
      courseId: (json['courseId'] as String?) ?? '',
      moduleId: (json['moduleId'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      difficulty: (json['difficulty'] as String?) ?? 'beginner',
      estimatedMinutes: (json['estimatedMinutes'] as int?) ?? 12,
      orderIndex: (json['orderIndex'] as int?) ?? 1,
      prerequisiteLessonId: json['prerequisiteLessonId'] as String?,
      nextLessonId: json['nextLessonId'] as String?,
      objectives: ((json['objectives'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      simpleExplanation: (json['simpleExplanation'] as String?) ?? '',
      detailedExplanation: (json['detailedExplanation'] as String?) ?? '',
      syntaxExplanation: (json['syntaxExplanation'] as String?) ?? '',
      codeExamples: ((json['codeExamples'] as List<dynamic>?) ?? const [])
          .map((e) => CodeExample.fromJson(e as Map<String, dynamic>))
          .toList(),
      lineByLineExplanation:
          ((json['lineByLineExplanation'] as List<dynamic>?) ?? const [])
              .map((e) => LineExplanation.fromJson(e as Map<String, dynamic>))
              .toList(),
      expectedOutput: (json['expectedOutput'] as String?) ?? '',
      commonMistakes: ((json['commonMistakes'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      practicalExamples:
          ((json['practicalExamples'] as List<dynamic>?) ?? const [])
              .map((e) => PracticalExample.fromJson(e as Map<String, dynamic>))
              .toList(),
      exercises: ((json['exercises'] as List<dynamic>?) ?? const [])
          .map((e) => AcademyExercise.fromJson(e as Map<String, dynamic>))
          .toList(),
      quiz: ((json['quiz'] as List<dynamic>?) ?? const [])
          .map((e) => AcademyQuizQuestion.fromJson(e as Map<String, dynamic>))
          .toList(),
      summary: (json['summary'] as String?) ?? '',
      nextLessonRecommendation:
          (json['nextLessonRecommendation'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'courseId': courseId,
    'moduleId': moduleId,
    'title': title,
    'difficulty': difficulty,
    'estimatedMinutes': estimatedMinutes,
    'orderIndex': orderIndex,
    'prerequisiteLessonId': prerequisiteLessonId,
    'nextLessonId': nextLessonId,
    'objectives': objectives,
    'simpleExplanation': simpleExplanation,
    'detailedExplanation': detailedExplanation,
    'syntaxExplanation': syntaxExplanation,
    'codeExamples': codeExamples.map((e) => e.toJson()).toList(),
    'lineByLineExplanation':
        lineByLineExplanation.map((e) => e.toJson()).toList(),
    'expectedOutput': expectedOutput,
    'commonMistakes': commonMistakes,
    'practicalExamples': practicalExamples.map((e) => e.toJson()).toList(),
    'exercises': exercises.map((e) => e.toJson()).toList(),
    'quiz': quiz.map((e) => e.toJson()).toList(),
    'summary': summary,
    'nextLessonRecommendation': nextLessonRecommendation,
  };
}

class AcademyModule {
  const AcademyModule({
    required this.id,
    this.sectionTitle,
    required this.title,
    required this.description,
    this.isProjectModule = false,
    required this.lessons,
  });

  final String id;
  final String? sectionTitle;
  final String title;
  final String description;
  final bool isProjectModule;
  final List<AcademyLesson> lessons;

  factory AcademyModule.fromJson(Map<String, dynamic> json) {
    return AcademyModule(
      id: (json['id'] as String?) ?? '',
      sectionTitle: json['sectionTitle'] as String?,
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      isProjectModule: (json['isProjectModule'] as bool?) ?? false,
      lessons: ((json['lessons'] as List<dynamic>?) ?? const [])
          .map((e) => AcademyLesson.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AcademyCourse {
  const AcademyCourse({
    required this.id,
    required this.slug,
    required this.title,
    required this.language,
    required this.difficulty,
    required this.iconKey,
    required this.description,
    required this.whatYouLearn,
    required this.prerequisites,
    required this.modules,
    required this.totalModules,
    required this.totalLessons,
    required this.estimatedHours,
    this.isPopular = false,
  });

  final String id;
  final String slug;
  final String title;
  final String language;
  final String difficulty;
  final String iconKey;
  final String description;
  final List<String> whatYouLearn;
  final List<String> prerequisites;
  final List<AcademyModule> modules;
  final int totalModules;
  final int totalLessons;
  final int estimatedHours;
  final bool isPopular;

  List<AcademyLesson> get allLessons =>
      modules.expand((m) => m.lessons).toList(growable: false);

  factory AcademyCourse.fromJson(Map<String, dynamic> json) {
    final mods = ((json['modules'] as List<dynamic>?) ?? const [])
        .map((e) => AcademyModule.fromJson(e as Map<String, dynamic>))
        .toList();
    return AcademyCourse(
      id: (json['id'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      language: (json['language'] as String?) ?? '',
      difficulty: (json['difficulty'] as String?) ?? 'beginner',
      iconKey: (json['iconKey'] as String?) ?? 'code',
      description: (json['description'] as String?) ?? '',
      whatYouLearn: ((json['whatYouLearn'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      prerequisites: ((json['prerequisites'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      modules: mods,
      totalModules: (json['totalModules'] as int?) ?? mods.length,
      totalLessons:
          (json['totalLessons'] as int?) ??
          mods.fold<int>(0, (s, m) => s + m.lessons.length),
      estimatedHours: (json['estimatedHours'] as int?) ?? 4,
      isPopular: (json['isPopular'] as bool?) ?? false,
    );
  }
}

class QuizResultRecord {
  const QuizResultRecord({
    required this.quizId,
    required this.lessonId,
    required this.courseId,
    required this.score,
    required this.total,
    required this.passed,
    required this.submittedAt,
  });

  final String quizId;
  final String lessonId;
  final String courseId;
  final int score;
  final int total;
  final bool passed;
  final DateTime submittedAt;

  int get percent => total > 0 ? ((score / total) * 100).round() : 0;

  Map<String, dynamic> toJson() => {
    'quizId': quizId,
    'lessonId': lessonId,
    'courseId': courseId,
    'score': score,
    'total': total,
    'passed': passed,
    'submittedAt': submittedAt.toIso8601String(),
  };

  factory QuizResultRecord.fromJson(Map<String, dynamic> json) {
    return QuizResultRecord(
      quizId: (json['quizId'] as String?) ?? '',
      lessonId: (json['lessonId'] as String?) ?? '',
      courseId: (json['courseId'] as String?) ?? '',
      score: (json['score'] as int?) ?? 0,
      total: (json['total'] as int?) ?? 1,
      passed: (json['passed'] as bool?) ?? false,
      submittedAt:
          DateTime.tryParse((json['submittedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class AcademyCertificate {
  const AcademyCertificate({
    required this.courseId,
    required this.courseTitle,
    required this.certificateCode,
    required this.issuedAt,
  });

  final String courseId;
  final String courseTitle;
  final String certificateCode;
  final DateTime issuedAt;

  Map<String, dynamic> toJson() => {
    'courseId': courseId,
    'courseTitle': courseTitle,
    'certificateCode': certificateCode,
    'issuedAt': issuedAt.toIso8601String(),
  };

  factory AcademyCertificate.fromJson(Map<String, dynamic> json) {
    return AcademyCertificate(
      courseId: (json['courseId'] as String?) ?? '',
      courseTitle: (json['courseTitle'] as String?) ?? '',
      certificateCode: (json['certificateCode'] as String?) ?? '',
      issuedAt:
          DateTime.tryParse((json['issuedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class AcademyBadge {
  const AcademyBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.earned,
  });

  final String id;
  final String title;
  final String description;
  final String icon;
  final bool earned;
}
