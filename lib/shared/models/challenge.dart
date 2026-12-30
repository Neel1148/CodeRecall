/// A single deterministic DOM/behavior check for a Recall challenge.
class ChallengeCheck {
  const ChallengeCheck({
    required this.id,
    required this.label,
    this.jsAssertion = '',
    this.expectedOutput,
  });

  final String id;
  final String label;

  /// JavaScript function body returning a boolean when evaluated in the preview DOM.
  final String jsAssertion;

  /// Pattern matched against Dart widget code or backend worker stdout.
  final String? expectedOutput;

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'jsAssertion': jsAssertion,
    if (expectedOutput != null) 'expectedOutput': expectedOutput,
  };

  factory ChallengeCheck.fromJson(Map<String, dynamic> json) {
    return ChallengeCheck(
      id: (json['id'] as String?) ?? 'check',
      label: (json['label'] as String?) ?? 'DOM Check',
      jsAssertion: (json['jsAssertion'] as String?) ?? '',
      expectedOutput: json['expectedOutput'] as String?,
    );
  }
}

/// Result of running a [ChallengeCheck] against the user's rendered output.
class CheckResult {
  const CheckResult({
    required this.check,
    required this.passed,
    this.detail,
  });

  final ChallengeCheck check;
  final bool passed;
  final String? detail;
}

/// Execution/grading mode for a Recall challenge.
enum ChallengeKind {
  web('HTML / CSS / JS'),
  flutter('Flutter Widget'),
  backend('Node / Express / MongoDB');

  const ChallengeKind(this.label);
  final String label;
}

/// Difficulty / scaffolding level for a Recall challenge.
enum RecallLevel {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  const RecallLevel(this.label);
  final String label;
}

/// A Recall challenge with requirements, deterministic checks, and hidden reference code.
class Challenge {
  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.requirements,
    required this.checks,
    required this.referenceHtml,
    required this.referenceCss,
    required this.referenceJs,
    this.kind = ChallengeKind.web,
    this.backendLanguage = 'express',
    this.easyHtml = '',
    this.easyCss = '',
    this.easyJs = '',
    this.mediumHtml = '',
    this.mediumCss = '',
    this.mediumJs = '',
  });

  final String id;
  final String title;
  final String description;
  final List<String> requirements;
  final List<ChallengeCheck> checks;
  final String referenceHtml;
  final String referenceCss;
  final String referenceJs;
  final ChallengeKind kind;
  final String backendLanguage;
  final String easyHtml;
  final String easyCss;
  final String easyJs;
  final String mediumHtml;
  final String mediumCss;
  final String mediumJs;

  ({String html, String css, String js}) starterFor(RecallLevel level) {
    return switch (level) {
      RecallLevel.easy => (html: easyHtml, css: easyCss, js: easyJs),
      RecallLevel.medium => (html: mediumHtml, css: mediumCss, js: mediumJs),
      RecallLevel.hard => (html: '', css: '', js: ''),
    };
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'kind': kind.name,
    'backendLanguage': backendLanguage,
    'requirements': requirements,
    'checks': checks.map((c) => c.toJson()).toList(),
    'referenceHtml': referenceHtml,
    'referenceCss': referenceCss,
    'referenceJs': referenceJs,
    'easyHtml': easyHtml,
    'easyCss': easyCss,
    'easyJs': easyJs,
    'mediumHtml': mediumHtml,
    'mediumCss': mediumCss,
    'mediumJs': mediumJs,
  };

  factory Challenge.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String?;
    final kind = ChallengeKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => ChallengeKind.web,
    );
    return Challenge(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Custom Challenge',
      description: (json['description'] as String?) ?? '',
      kind: kind,
      backendLanguage: (json['backendLanguage'] as String?) ?? 'express',
      requirements: (json['requirements'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      checks: (json['checks'] as List<dynamic>?)
              ?.map((e) => ChallengeCheck.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      referenceHtml: (json['referenceHtml'] as String?) ?? '',
      referenceCss: (json['referenceCss'] as String?) ?? '',
      referenceJs: (json['referenceJs'] as String?) ?? '',
      easyHtml: (json['easyHtml'] as String?) ?? '',
      easyCss: (json['easyCss'] as String?) ?? '',
      easyJs: (json['easyJs'] as String?) ?? '',
      mediumHtml: (json['mediumHtml'] as String?) ?? '',
      mediumCss: (json['mediumCss'] as String?) ?? '',
      mediumJs: (json['mediumJs'] as String?) ?? '',
    );
  }
}

/// Holds the user's submitted code and check results for the Result screen.
class RecallSubmission {
  const RecallSubmission({
    required this.challenge,
    required this.userHtml,
    required this.userCss,
    required this.userJs,
    required this.results,
  });

  final Challenge challenge;
  final String userHtml;
  final String userCss;
  final String userJs;
  final List<CheckResult> results;

  int get passedCount => results.where((r) => r.passed).length;
}
