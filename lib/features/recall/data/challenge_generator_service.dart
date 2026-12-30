import '../../../core/network/api_client.dart';
import '../../../shared/models/challenge.dart';
import '../../../shared/models/project.dart';

/// Generates Recall challenge requirements and DOM checks from a saved [Project].
/// Uses `/ai/generate-challenge` when signed in and falls back offline otherwise.
class ChallengeGeneratorService {
  const ChallengeGeneratorService(this._api);

  final ApiClient _api;

  Future<Challenge> generateFromProject({
    required Project project,
    String? baseUrl,
    String? token,
  }) async {
    if (baseUrl != null && token != null && token.isNotEmpty) {
      try {
        final res = await _api.request(
          method: 'POST',
          baseUrl: baseUrl,
          path: '/ai/generate-challenge',
          token: token,
          body: {
            'name': project.name,
            'html': project.html,
            'css': project.css,
            'js': project.js,
          },
        );
        final rawReqs = (res['requirements'] as List<dynamic>?) ?? const [];
        final rawChecks = (res['checks'] as List<dynamic>?) ?? const [];
        final checks = rawChecks
            .map((e) => ChallengeCheck.fromJson(e as Map<String, dynamic>))
            .where((c) => c.jsAssertion.trim().isNotEmpty)
            .toList();
        final reqs = rawReqs.map((e) => e.toString()).toList();
        if (checks.isNotEmpty && reqs.isNotEmpty) {
          return Challenge(
            id: 'custom-${project.id}',
            title: (res['title'] as String?)?.trim().isNotEmpty == true
                ? (res['title'] as String).trim()
                : project.name,
            description:
                (res['description'] as String?)?.trim().isNotEmpty == true
                    ? (res['description'] as String).trim()
                    : 'Rebuild "${project.name}" from memory.',
            requirements: reqs,
            checks: checks,
            referenceHtml: project.html,
            referenceCss: project.css,
            referenceJs: project.js,
          );
        }
      } catch (_) {
        // Offline or server error: fall back to deterministic local generation.
      }
    }

    return generateOffline(project);
  }

  Challenge generateOffline(Project project) {
    final lowerHtml = project.html.toLowerCase();
    final lowerCss = project.css.toLowerCase();
    final lowerJs = project.js.toLowerCase();

    final requirements = <String>[];
    final checks = <ChallengeCheck>[];

    if (lowerHtml.contains('<nav')) {
      requirements.add('Include a <nav> element for navigation');
      checks.add(
        const ChallengeCheck(
          id: 'has-nav',
          label: 'Contains a <nav> element',
          jsAssertion: 'return document.querySelector("nav") !== null;',
        ),
      );
    }
    if (lowerHtml.contains('<form')) {
      requirements.add('Include a <form> element');
      checks.add(
        const ChallengeCheck(
          id: 'has-form',
          label: 'Contains a <form> element',
          jsAssertion: 'return document.querySelector("form") !== null;',
        ),
      );
    }
    if (lowerHtml.contains('<button')) {
      requirements.add('Include at least one <button> element');
      checks.add(
        const ChallengeCheck(
          id: 'has-button',
          label: 'Contains a <button> element',
          jsAssertion: 'return document.querySelector("button") !== null;',
        ),
      );
    }
    if (lowerHtml.contains('<input')) {
      requirements.add('Include an <input> element');
      checks.add(
        const ChallengeCheck(
          id: 'has-input',
          label: 'Contains an <input> element',
          jsAssertion: 'return document.querySelector("input") !== null;',
        ),
      );
    }
    if (lowerHtml.contains('<h1') ||
        lowerHtml.contains('<h2') ||
        lowerHtml.contains('<h3')) {
      requirements.add('Include a heading element (<h1>-<h3>)');
      checks.add(
        const ChallengeCheck(
          id: 'has-heading',
          label: 'Contains a heading element',
          jsAssertion: 'return document.querySelector("h1, h2, h3") !== null;',
        ),
      );
    }
    if (lowerCss.contains('@media')) {
      requirements.add('Include a responsive @media query in CSS');
      checks.add(
        const ChallengeCheck(
          id: 'has-media-query',
          label: 'Includes a @media CSS rule',
          jsAssertion:
              'return Array.from(document.querySelectorAll("style")).some((s) => /@media\\s*\\(/i.test(s.textContent || ""));',
        ),
      );
    }
    if (lowerCss.contains('display: flex') ||
        lowerCss.contains('display:flex')) {
      requirements.add('Use Flexbox (display: flex) in CSS');
      checks.add(
        const ChallengeCheck(
          id: 'uses-flexbox',
          label: 'Uses Flexbox in CSS',
          jsAssertion:
              'return Array.from(document.querySelectorAll("style")).some((s) => /display\\s*:\\s*flex/i.test(s.textContent || ""));',
        ),
      );
    }
    if (lowerCss.contains('display: grid') ||
        lowerCss.contains('display:grid')) {
      requirements.add('Use CSS Grid (display: grid) in CSS');
      checks.add(
        const ChallengeCheck(
          id: 'uses-grid',
          label: 'Uses CSS Grid in CSS',
          jsAssertion:
              'return Array.from(document.querySelectorAll("style")).some((s) => /display\\s*:\\s*grid/i.test(s.textContent || ""));',
        ),
      );
    }
    if (lowerJs.contains('addeventlistener')) {
      requirements.add('Wire interactive behavior with addEventListener in JS');
    }

    if (checks.isEmpty) {
      requirements.add('Render visible content inside the document body');
      checks.add(
        const ChallengeCheck(
          id: 'has-content',
          label: 'Renders non-empty content',
          jsAssertion:
              'return (document.body.textContent || "").trim().length > 0 || document.body.children.length > 0;',
        ),
      );
    }

    return Challenge(
      id: 'custom-${project.id}',
      title: project.name,
      description: 'Rebuild "${project.name}" from memory and pass all checks.',
      requirements: requirements.take(5).toList(),
      checks: checks.take(5).toList(),
      referenceHtml: project.html,
      referenceCss: project.css,
      referenceJs: project.js,
    );
  }
}
