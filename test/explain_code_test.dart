import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/core/network/api_client.dart';
import 'package:coderecall/core/theme/app_theme.dart';
import 'package:coderecall/features/ai_mentor/data/explain_code_service.dart';
import 'package:coderecall/features/ai_mentor/presentation/explain_code_screen.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';
import 'package:coderecall/features/progress/state/progress_state.dart';

class _MemSessionStorage implements SessionStorage {
  _MemSessionStorage([this._s = const AuthState()]);
  AuthState _s;
  @override
  Future<AuthState> load() async => _s;
  @override
  Future<void> save(AuthState state) async => _s = state;
}

class _MemProgressStorage implements ProgressStorage {
  UserProgress _p = const UserProgress();
  @override
  Future<UserProgress> load() async => _p;
  @override
  Future<void> save(UserProgress progress) async => _p = progress;
}

class _FakeExplainApiClient extends ApiClient {
  final List<({String path, Map<String, dynamic>? body})> calls = [];

  @override
  Future<Map<String, dynamic>> request({
    required String method,
    required String baseUrl,
    required String path,
    String? token,
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 150),
  }) async {
    calls.add((path: path, body: body));
    if (path == '/ai/explain') {
      final startLine = (body?['startLine'] as int?) ?? 1;
      final code = (body?['code'] as String?) ?? '';
      final rawLines = code.split('\n');
      return {
        'summary': 'Explained lines $startLine-${startLine + rawLines.length - 1}.',
        'remaining': 18,
        'lines': [
          for (var i = 0; i < rawLines.length; i++)
            {
              'lineNumber': startLine + i,
              'code': rawLines[i],
              'explanation': 'Explains line ${startLine + i} simply.',
            },
        ],
      };
    }
    if (path == '/ai/followup') {
      return {
        'answer': 'Line ${body?['lineNumber']}: prints the value to console.',
        'remaining': 17,
      };
    }
    throw UnimplementedError('$method $path');
  }
}

void main() {
  test('detectCodeLanguage and splitCodeIntoSections handle long code without truncation', () {
    expect(detectCodeLanguage('class A extends StatelessWidget {}'), 'dart');
    expect(detectCodeLanguage('<nav><a href="#">Home</a></nav>'), 'html');
    expect(detectCodeLanguage('const app = express();'), 'express');
    expect(detectCodeLanguage('def greet():\n  print("hi")'), 'python');

    final longCode = List.generate(60, (i) => 'const v$i = $i;').join('\n');
    final sections = splitCodeIntoSections(longCode, maxLinesPerSection: 25);
    expect(sections.length, 3);
    expect(sections[0].startLine, 1);
    expect(sections[1].startLine, 26);
    expect(sections[2].startLine, 51);
  });

  test('Practice evaluators accept valid alternative code', () {
    expect(isBlankAnswerValid('let', 'const'), isTrue);
    expect(isBlankAnswerValid('"hello"', "'hello'"), isTrue);
    expect(isBlankAnswerValid('', 'const'), isFalse);

    expect(
      evaluateFullRewrite(
        "let greeting = 'hi'\nconsole.log(greeting)",
        'const greeting = "hi";\nconsole.log(greeting);',
      ),
      isTrue,
    );
  });

  testWidgets('ExplainCodeScreen explains code, handles line-tap follow-ups, and saves weak practice to spaced review', (
    WidgetTester tester,
  ) async {
    final fakeApi = _FakeExplainApiClient();
    final sessionStorage = _MemSessionStorage(
      const AuthState(
        token: 'tok-123',
        user: AuthUser(
          id: 'u1',
          email: 'dev@example.com',
          name: 'Dev',
          onboarding: OnboardingProfile(),
        ),
      ),
    );
    final progressStorage = _MemProgressStorage();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(fakeApi),
          sessionStorageProvider.overrideWithValue(sessionStorage),
          progressStorageProvider.overrideWithValue(progressStorage),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ExplainCodeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Secret warning is visible
    expect(
      find.text('Do not paste passwords, API keys, or secrets.'),
      findsOneWidget,
    );

    // Paste code and explain
    await tester.enterText(
      find.byKey(const Key('explain-code-input')),
      'const msg = "hi";\nconsole.log(msg);',
    );
    await tester.tap(find.byKey(const Key('explain-submit-btn')));
    await tester.pumpAndSettle();

    expect(find.text('Explained lines 1-2.'), findsOneWidget);
    expect(find.byKey(const Key('explain-block-1-2')), findsOneWidget);
    expect(find.text('18 left today'), findsOneWidget);

    // Tap code block 1-2 and send follow-up
    final block12 = find.byKey(const Key('explain-block-1-2'));
    await tester.ensureVisible(block12);
    await tester.pumpAndSettle();
    await tester.tap(block12);
    await tester.pumpAndSettle();

    final sendBtn = find.byKey(const Key('followup-send-btn'));
    await tester.ensureVisible(sendBtn);
    await tester.pumpAndSettle();
    await tester.tap(sendBtn);
    await tester.pumpAndSettle();

    expect(
      find.text('AI: Line 1: prints the value to console.'),
      findsOneWidget,
    );

    // Close the floating popup before entering Practice Mode
    await tester.tap(find.byKey(const Key('followup-close-btn')));
    await tester.pumpAndSettle();

    // Enter Practice Mode ("Do you want to practice this code?")
    final practiceBtn = find.byKey(const Key('start-practice-btn'));
    await tester.scrollUntilVisible(
      practiceBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(practiceBtn);
    await tester.pumpAndSettle();
    await tester.tap(practiceBtn);
    await tester.pumpAndSettle();

    // Original explanation is hidden; practice modes are available
    expect(find.text('PRACTICE MODE (ORIGINAL HIDDEN)'), findsOneWidget);
    expect(find.byKey(const Key('practice-blanks')), findsOneWidget);
    expect(find.byKey(const Key('practice-ordering')), findsOneWidget);
    expect(find.byKey(const Key('practice-rewrite')), findsOneWidget);

    // Submit empty blanks -> weak score saved to spaced review
    await tester.tap(find.byKey(const Key('practice-check-btn')));
    await tester.pumpAndSettle();

    final savedProgress = await progressStorage.load();
    expect(savedProgress.dueOrWeakCards.length, 1);
    expect(savedProgress.dueOrWeakCards.first.topicId, 'explain-javascript');
  });

  test('ExplainCodeService falls back to built-in explainer on 503', () async {
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(
          _MemSessionStorage(
            const AuthState(
              baseUrl: 'http://127.0.0.1:4000',
              token: 'jwt',
              user: AuthUser(
                id: '1',
                email: 'a@b.com',
                name: 'Dev',
                onboarding: OnboardingProfile(),
              ),
            ),
          ),
        ),
        apiClientProvider.overrideWithValue(_Down503ApiClient()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.future);
    final res = await container.read(explainCodeServiceProvider).explainCode(
          code: 'child: Icon(icon, size: 26),',
          language: 'auto',
        );
    expect(res.lines.length, 1);
    expect(res.lines.first.explanation, contains('Material icon'));
  });

  test('ExplainCodeService.askFollowUp throws on 503 instead of fabricating unrelated fallback text', () async {
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(
          _MemSessionStorage(
            const AuthState(
              baseUrl: 'http://127.0.0.1:4000',
              token: 'jwt',
              user: AuthUser(
                id: '1',
                email: 'a@b.com',
                name: 'Dev',
                onboarding: OnboardingProfile(),
              ),
            ),
          ),
        ),
        apiClientProvider.overrideWithValue(_Down503ApiClient()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.future);
    expect(
      () => container.read(explainCodeServiceProvider).askFollowUp(
            code: "import 'package:flutter/material.dart';",
            selectedCode: "import 'package:flutter/material.dart';",
            language: 'dart',
            question: "I don't understand",
            conversationId: 'conv-1',
            history: const [
              AiConversationTurn(
                role: 'assistant',
                content: 'Imports load packages into the file.',
              ),
            ],
          ),
      throwsA(isA<ApiException>()),
    );
  });

  test('ExplainCodeService.askFollowUp sends selectedCode, conversationId, and history', () async {
    final fakeApi = _FakeExplainApiClient();
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(
          _MemSessionStorage(
            const AuthState(
              baseUrl: 'http://127.0.0.1:4000',
              token: 'jwt',
              user: AuthUser(
                id: '1',
                email: 'a@b.com',
                name: 'Dev',
                onboarding: OnboardingProfile(),
              ),
            ),
          ),
        ),
        apiClientProvider.overrideWithValue(fakeApi),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.future);
    await container.read(explainCodeServiceProvider).askFollowUp(
          code: 'FULL FILE WITH SCAFFOLD',
          selectedCode: "1: import 'package:flutter/material.dart';",
          language: 'dart',
          question: "I don't understand",
          conversationId: 'conv-block-1',
          history: const [
            AiConversationTurn(role: 'user', content: 'Why is line 1 used?'),
            AiConversationTurn(role: 'assistant', content: 'It imports packages.'),
          ],
        );

    final call = fakeApi.calls.last;
    expect(call.path, '/ai/followup');
    expect(call.body?['selectedCode'], "1: import 'package:flutter/material.dart';");
    expect(call.body?['code'], "1: import 'package:flutter/material.dart';");
    expect(call.body?['conversationId'], 'conv-block-1');
    expect((call.body?['history'] as List).length, 2);
  });
}

class _Down503ApiClient extends ApiClient {
  @override
  Future<Map<String, dynamic>> request({
    required String method,
    required String baseUrl,
    required String path,
    String? token,
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 150),
  }) async {
    throw const ApiException(503, 'Local AI server is unavailable');
  }
}
