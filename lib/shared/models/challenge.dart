/// A single deterministic DOM/behavior check for a Recall challenge.
class ChallengeCheck {
  const ChallengeCheck({
    required this.id,
    required this.label,
    required this.jsAssertion,
  });

  final String id;
  final String label;

  /// JavaScript function body returning a boolean when evaluated in the preview DOM.
  final String jsAssertion;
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
  });

  final String id;
  final String title;
  final String description;
  final List<String> requirements;
  final List<ChallengeCheck> checks;
  final String referenceHtml;
  final String referenceCss;
  final String referenceJs;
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
