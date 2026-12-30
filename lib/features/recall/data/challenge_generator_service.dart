import '../../../core/network/api_client.dart';
import '../../../shared/models/challenge.dart';
import '../../../shared/models/lesson.dart';
import '../../../shared/models/project.dart';

/// A chapter-specific multiple-choice practice question.
class ChapterPracticeQuestion {
  const ChapterPracticeQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation = '',
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  factory ChapterPracticeQuestion.fromJson(Map<String, dynamic> json) {
    final opts = (json['options'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    final rawIdx = (json['correctIndex'] as num?)?.toInt() ?? 0;
    final safeIdx = opts.isEmpty ? 0 : rawIdx.clamp(0, opts.length - 1);
    return ChapterPracticeQuestion(
      question: (json['question'] as String?) ?? '',
      options: opts,
      correctIndex: safeIdx,
      explanation: (json['explanation'] as String?) ?? '',
    );
  }
}

/// Bundle containing a generated [Challenge] and chapter [ChapterPracticeQuestion]s.
class GeneratedChapterPractice {
  const GeneratedChapterPractice({
    required this.challenge,
    required this.practiceQuestions,
    this.source = 'offline',
  });

  final Challenge challenge;
  final List<ChapterPracticeQuestion> practiceQuestions;
  final String source;
}

/// Generates Recall challenge requirements and checks from a saved [Project]
/// or from a [Lesson] (course + chapter). Uses backend AI endpoints when signed
/// in and falls back deterministically offline otherwise.
class ChallengeGeneratorService {
  const ChallengeGeneratorService(this._api);

  final ApiClient _api;

  Future<GeneratedChapterPractice> generateFromLesson({
    required Lesson lesson,
    String focusPrompt = '',
    String? baseUrl,
    String? token,
  }) async {
    final customFocus = focusPrompt.trim();
    final id =
        'chapter-${lesson.id}-${DateTime.now().millisecondsSinceEpoch}';

    if (baseUrl != null && token != null && token.isNotEmpty) {
      try {
        final res = await _api.request(
          method: 'POST',
          baseUrl: baseUrl,
          path: '/ai/generate-chapter-challenge',
          token: token,
          body: {
            'courseId': lesson.trackId,
            'courseTitle': lesson.trackTitle,
            'chapterTitle': lesson.chapterTitle,
            'lessonTitle': lesson.title,
            'explanation': lesson.explanation,
            'example': lesson.example,
            'kind': lesson.practiceKind.name,
            'backendLanguage': lesson.backendLanguage,
            'focusPrompt': customFocus,
          },
        );
        final rawReqs = (res['requirements'] as List<dynamic>?) ?? const [];
        final rawChecks = (res['checks'] as List<dynamic>?) ?? const [];
        final checks = rawChecks
            .map((e) => ChallengeCheck.fromJson(e as Map<String, dynamic>))
            .where((c) =>
                lesson.practiceKind == ChallengeKind.web
                    ? c.jsAssertion.trim().isNotEmpty
                    : (c.expectedOutput ?? '').trim().isNotEmpty ||
                        c.id == 'valid-dart-structure' ||
                        c.id == 'exit-zero')
            .toList();
        final reqs = rawReqs.map((e) => e.toString()).toList();
        final questions = ((res['practiceQuestions'] as List<dynamic>?) ??
                const [])
            .map((e) =>
                ChapterPracticeQuestion.fromJson(e as Map<String, dynamic>))
            .where((q) => q.question.trim().isNotEmpty && q.options.length >= 2)
            .toList();

        if (checks.isNotEmpty && reqs.isNotEmpty) {
          final kindName = res['kind'] as String?;
          final kind = ChallengeKind.values.firstWhere(
            (k) => k.name == kindName,
            orElse: () => lesson.practiceKind,
          );
          final challenge = Challenge(
            id: id,
            title: (res['title'] as String?)?.trim().isNotEmpty == true
                ? (res['title'] as String).trim()
                : '${lesson.trackTitle}: ${lesson.title}',
            description:
                (res['description'] as String?)?.trim().isNotEmpty == true
                    ? (res['description'] as String).trim()
                    : lesson.exercise,
            kind: kind,
            backendLanguage:
                (res['backendLanguage'] as String?) ?? lesson.backendLanguage,
            requirements: reqs,
            checks: checks,
            referenceHtml: (res['referenceHtml'] as String?) ?? '',
            referenceCss: (res['referenceCss'] as String?) ?? '',
            referenceJs: (res['referenceJs'] as String?) ?? lesson.example,
          );
          return GeneratedChapterPractice(
            challenge: challenge,
            practiceQuestions: questions.isNotEmpty
                ? questions
                : _offlineQuestionsForLesson(lesson, customFocus),
            source: (res['source'] as String?) ?? 'ai',
          );
        }
      } catch (_) {
        // Offline or server error: fall back to deterministic local generation.
      }
    }

    return generateOfflineFromLesson(lesson, focusPrompt: customFocus, id: id);
  }

  GeneratedChapterPractice generateOfflineFromLesson(
    Lesson lesson, {
    String focusPrompt = '',
    String? id,
  }) {
    final topic =
        focusPrompt.trim().isNotEmpty ? focusPrompt.trim() : lesson.title;
    final challengeId =
        id ?? 'chapter-${lesson.id}-${DateTime.now().millisecondsSinceEpoch}';
    final lower = '${lesson.title} ${lesson.explanation} $focusPrompt'
        .toLowerCase();

    late final Challenge challenge;
    switch (lesson.practiceKind) {
      case ChallengeKind.flutter:
        final isRiverpod =
            lower.contains('riverpod') || lower.contains('consumer');
        final isLayout = lower.contains('row') ||
            lower.contains('column') ||
            lower.contains('expanded') ||
            lower.contains('layout');
        final isList =
            lower.contains('listview') || lower.contains('listtile');
        final isForm =
            lower.contains('form') || lower.contains('textfield');

        final checks = <ChallengeCheck>[
          const ChallengeCheck(
            id: 'valid-dart-structure',
            label: 'Valid Dart syntax & Widget build() method',
            expectedOutput: r'Widget build\(',
          ),
          ChallengeCheck(
            id: 'has-widget-class',
            label: isRiverpod
                ? 'Defines a ConsumerWidget'
                : 'Defines a StatelessWidget or StatefulWidget',
            expectedOutput: isRiverpod
                ? 'ConsumerWidget'
                : 'StatelessWidget|StatefulWidget',
          ),
          ChallengeCheck(
            id: 'has-chapter-widgets',
            label: isLayout
                ? 'Uses Column, Row, or Expanded layout widgets'
                : isList
                    ? 'Uses ListView or Card widgets'
                    : isForm
                        ? 'Uses Form, TextField, or TextFormField'
                        : 'Uses Scaffold, Card, or Text widgets',
            expectedOutput: isLayout
                ? r'Column\(|Row\(|Expanded\('
                : isList
                    ? r'ListView|Card\('
                    : isForm
                        ? r'Form\(|TextField\(|TextFormField\('
                        : r'Scaffold\(|Card\(|Text\(',
          ),
        ];

        challenge = Challenge(
          id: challengeId,
          title: '${lesson.trackTitle}: $topic',
          description:
              'Practice ${lesson.chapterTitle.isNotEmpty ? lesson.chapterTitle : lesson.title} by building a Flutter widget from memory.',
          kind: ChallengeKind.flutter,
          requirements: [
            isRiverpod
                ? 'Create a ConsumerWidget and read state with ref.watch()'
                : 'Create a StatelessWidget or StatefulWidget with Widget build(BuildContext context)',
            lesson.exercise,
            if (focusPrompt.trim().isNotEmpty)
              'Include custom focus: ${focusPrompt.trim()}',
          ],
          checks: checks,
          referenceHtml: '',
          referenceCss: '',
          referenceJs: lesson.example,
          easyJs:
              'class PracticeWidget extends StatelessWidget {\n  const PracticeWidget({super.key});\n\n  @override\n  Widget build(BuildContext context) {\n    // TODO: ${lesson.exercise}\n    return const Scaffold(body: Center(child: Text("TODO")));\n  }\n}',
        );

      case ChallengeKind.backend:
        challenge = Challenge(
          id: challengeId,
          title: '${lesson.trackTitle}: $topic',
          description:
              'Practice ${lesson.chapterTitle.isNotEmpty ? lesson.chapterTitle : lesson.title} in the isolated ${lesson.backendLanguage} worker.',
          kind: ChallengeKind.backend,
          backendLanguage: lesson.backendLanguage,
          requirements: [
            'Run cleanly with exit code 0',
            lesson.exercise,
            'Print structured JSON output using console.log(JSON.stringify(...))',
            if (focusPrompt.trim().isNotEmpty)
              'Include custom focus: ${focusPrompt.trim()}',
          ],
          checks: const [
            ChallengeCheck(
              id: 'exit-zero',
              label: 'Runs cleanly with exit code 0',
            ),
            ChallengeCheck(
              id: 'prints-json',
              label: 'Prints JSON or status output to stdout',
              expectedOutput: r'\{.*\}|ok|200|items',
            ),
          ],
          referenceHtml: '',
          referenceCss: '',
          referenceJs: lesson.example,
          easyJs:
              '// ${lesson.exercise}\nconsole.log(JSON.stringify({ ok: true }));',
        );

      case ChallengeKind.web:
        final isGrid = lower.contains('grid');
        final isForm = lower.contains('form') ||
            lower.contains('box-sizing') ||
            lower.contains('input');
        final isNav = lower.contains('nav') || lower.contains('flex');

        final checks = <ChallengeCheck>[
          const ChallengeCheck(
            id: 'has-content',
            label: 'Renders visible semantic HTML content',
            jsAssertion:
                'return (document.body.textContent || "").trim().length > 0 && document.body.children.length > 0;',
          ),
          if (isNav)
            const ChallengeCheck(
              id: 'has-nav',
              label: 'Includes a semantic <nav> element',
              jsAssertion: 'return document.querySelector("nav") !== null;',
            )
          else if (isForm)
            const ChallengeCheck(
              id: 'has-form-control',
              label: 'Includes <form>, <input>, or <button>',
              jsAssertion:
                  'return document.querySelector("form, input, button") !== null;',
            )
          else
            const ChallengeCheck(
              id: 'has-interactive',
              label: 'Includes semantic section/card or button',
              jsAssertion:
                  'return document.querySelector("section, main, article, .card, button") !== null;',
            ),
          if (isGrid)
            const ChallengeCheck(
              id: 'uses-grid',
              label: 'Uses CSS Grid (display: grid)',
              jsAssertion:
                  'return Array.from(document.querySelectorAll("style")).some((s) => /display\\s*:\\s*grid/i.test(s.textContent || ""));',
            )
          else
            const ChallengeCheck(
              id: 'has-css',
              label: 'Includes CSS rules in style.css',
              jsAssertion:
                  'return Array.from(document.querySelectorAll("style")).some((s) => (s.textContent || "").trim().length > 5);',
            ),
        ];

        challenge = Challenge(
          id: challengeId,
          title: '${lesson.trackTitle}: $topic',
          description:
              'Practice ${lesson.chapterTitle.isNotEmpty ? lesson.chapterTitle : lesson.title} from memory.',
          kind: ChallengeKind.web,
          requirements: [
            'Write clean, semantic HTML',
            lesson.exercise,
            if (focusPrompt.trim().isNotEmpty)
              'Include custom focus: ${focusPrompt.trim()}',
          ],
          checks: checks,
          referenceHtml: lesson.example.contains('<')
              ? lesson.example
              : '<section class="card">\n  <h2>$topic</h2>\n  <button class="btn">Action</button>\n</section>',
          referenceCss:
              '.card { padding: 16px; border: 2px solid #27324a; }\n.btn { padding: 8px 12px; }',
          referenceJs: lesson.example.contains('<') ? '' : lesson.example,
        );
    }

    return GeneratedChapterPractice(
      challenge: challenge,
      practiceQuestions: _offlineQuestionsForLesson(lesson, focusPrompt),
      source: 'offline',
    );
  }

  List<ChapterPracticeQuestion> _offlineQuestionsForLesson(
    Lesson lesson,
    String focusPrompt,
  ) {
    final topic =
        focusPrompt.trim().isNotEmpty ? focusPrompt.trim() : lesson.title;
    final questions = <ChapterPracticeQuestion>[
      ChapterPracticeQuestion(
        question: lesson.recallCheck.question,
        options: lesson.recallCheck.options,
        correctIndex: lesson.recallCheck.correctIndex,
        explanation: lesson.explanation,
      ),
    ];

    if (lesson.practiceKind == ChallengeKind.flutter) {
      questions.add(
        ChapterPracticeQuestion(
          question:
              'When building "$topic" in ${lesson.trackTitle}, what does Widget build(BuildContext context) return?',
          options: const [
            'The widget subtree describing the UI for this component',
            'A compiled native binary',
            'A JSON HTTP response',
            'A database migration script',
          ],
          correctIndex: 0,
          explanation:
              'Every Flutter widget implements build() to return the widget tree rendered on screen.',
        ),
      );
    } else if (lesson.practiceKind == ChallengeKind.backend) {
      questions.add(
        ChapterPracticeQuestion(
          question:
              'In ${lesson.trackTitle} (${lesson.chapterTitle}), why should handlers validate inputs before querying or responding?',
          options: const [
            'To reject invalid payloads early with 400 Bad Request',
            'To bypass authentication checks',
            'To disable async/await',
            'To prevent JSON serialization',
          ],
          correctIndex: 0,
          explanation:
              'Early input validation prevents malformed data from reaching your business logic or database.',
        ),
      );
    } else {
      questions.add(
        ChapterPracticeQuestion(
          question:
              'When practicing "$topic" in ${lesson.trackTitle}, why keep HTML structure, CSS layout, and JS behavior separated?',
          options: const [
            'It makes components easier to debug, style, and test',
            'Browsers cannot parse inline JS',
            'CSS Grid only works without HTML',
            'It turns static HTML into Dart',
          ],
          correctIndex: 0,
          explanation:
              'Separating structure, presentation, and behavior keeps web components maintainable.',
        ),
      );
    }
    return questions;
  }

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
