import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:coderecall/core/network/api_client.dart';
import 'package:coderecall/core/theme/app_theme.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';
import 'package:coderecall/features/playground/data/project_repository.dart';
import 'package:coderecall/features/playground/state/playground_state.dart';
import 'package:coderecall/features/recall/data/challenge_generator_service.dart';
import 'package:coderecall/features/recall/data/custom_challenge_repository.dart';
import 'package:coderecall/features/recall/presentation/create_challenge_screen.dart';
import 'package:coderecall/features/recall/presentation/widgets/recall_check_runner.dart';
import 'package:coderecall/features/recall/state/recall_state.dart';
import 'package:coderecall/shared/models/challenge.dart';
import 'package:coderecall/shared/models/project.dart';

class _MemSessionStorage implements SessionStorage {
  AuthState _s = const AuthState();
  @override
  Future<AuthState> load() async => _s;
  @override
  Future<void> save(AuthState state) async => _s = state;
}

class _FakeCheckRunnerController extends RecallCheckRunnerController {
  _FakeCheckRunnerController({required this.passAll});

  bool passAll;
  int evalCount = 0;

  @override
  Future<List<CheckResult>> evaluate({
    required Challenge challenge,
    required String html,
    required String css,
    required String js,
  }) async {
    evalCount += 1;
    return [
      for (var i = 0; i < challenge.checks.length; i++)
        CheckResult(
          check: challenge.checks[i],
          passed: passAll || i == 0,
        ),
    ];
  }
}

class _FakeAiApiClient extends ApiClient {
  @override
  Future<Map<String, dynamic>> request({
    required String method,
    required String baseUrl,
    required String path,
    String? token,
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 150),
  }) async {
    if (method == 'POST' && path == '/ai/generate-challenge') {
      return {
        'title': 'AI Navbar',
        'description': 'Generated from project',
        'requirements': ['Use <nav>', 'Add toggle button'],
        'checks': [
          {
            'id': 'has-nav',
            'label': 'Contains <nav>',
            'jsAssertion': 'return document.querySelector("nav") !== null;',
          },
          {
            'id': 'has-button',
            'label': 'Contains <button>',
            'jsAssertion': 'return document.querySelector("button") !== null;',
          },
        ],
      };
    }
    throw UnimplementedError('$method $path');
  }
}

void main() {
  late Directory tempDir;
  late ProjectRepository projectRepo;
  late CustomChallengeRepository customRepo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('coderecall_challenge_');
    projectRepo = ProjectRepository(rootDirectoryOverride: tempDir);
    customRepo = CustomChallengeRepository(rootDirectoryOverride: tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('ChallengeGeneratorService uses backend AI when signed in and falls back offline', () async {
    final p = Project(
      id: 'p1',
      name: 'My Nav',
      updatedAt: DateTime(2026, 12, 30),
      html: '<nav><button>Menu</button></nav>',
      css: '.nav { display: flex; }',
      js: '',
    );

    final svc = ChallengeGeneratorService(_FakeAiApiClient());
    final aiDraft = await svc.generateFromProject(
      project: p,
      baseUrl: 'http://localhost:4000',
      token: 'tok',
    );
    expect(aiDraft.title, 'AI Navbar');
    expect(aiDraft.checks.length, 2);

    final offlineDraft = await svc.generateFromProject(project: p);
    expect(offlineDraft.title, 'My Nav');
    expect(offlineDraft.checks.any((c) => c.id == 'has-nav'), isTrue);
  });

  testWidgets('CreateChallengeScreen validates original code in sandbox, gates Save, and saves reviewed challenge', (
    WidgetTester tester,
  ) async {
    final project = Project(
      id: 'proj-42',
      name: 'Custom Nav',
      updatedAt: DateTime(2026, 12, 30),
      html: '<nav><button>Menu</button></nav>',
      css: '.nav { display: flex; }',
      js: '',
    );
    await projectRepo.save(project);

    final fakeRunner = _FakeCheckRunnerController(passAll: false);
    final router = GoRouter(
      initialLocation: '/create',
      routes: [
        GoRoute(
          path: '/create',
          builder: (_, _) => CreateChallengeScreen(
            projectId: 'proj-42',
            checkRunnerController: fakeRunner,
          ),
        ),
        GoRoute(
          path: '/recall',
          builder: (_, state) => Scaffold(
            body: Text('Recall:${state.uri.queryParameters['id']}'),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectRepositoryProvider.overrideWithValue(projectRepo),
          customChallengeRepositoryProvider.overrideWithValue(customRepo),
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
        ],
        child: MaterialApp.router(
          theme: AppTheme.darkTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Runner evaluated original code, and Save is disabled because not all checks passed.
    expect(fakeRunner.evalCount, greaterThanOrEqualTo(1));
    var saveBtn = tester.widget<ElevatedButton>(
      find.byKey(const Key('save-challenge-button')),
    );
    expect(saveBtn.onPressed, isNull);

    // Fix validation to pass all checks and tap Re-check.
    fakeRunner.passAll = true;
    await tester.tap(find.text('Re-check'));
    await tester.pumpAndSettle();

    saveBtn = tester.widget<ElevatedButton>(
      find.byKey(const Key('save-challenge-button')),
    );
    expect(saveBtn.onPressed, isNotNull);

    // User edits title before saving.
    await tester.enterText(
      find.byKey(const Key('challenge-title-field')),
      'Reviewed Nav Challenge',
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('save-challenge-button')));
    await tester.pumpAndSettle();

    final saved = await customRepo.loadAll();
    expect(saved.length, 1);
    expect(saved.first.id, 'custom-proj-42');
    expect(saved.first.title, 'Reviewed Nav Challenge');
    expect(find.text('Recall:custom-proj-42'), findsOneWidget);
  });
}
