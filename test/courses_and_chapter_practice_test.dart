import 'package:coderecall/core/network/api_client.dart';
import 'package:coderecall/core/theme/app_theme.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';
import 'package:coderecall/features/learn/data/lesson_catalog.dart';
import 'package:coderecall/features/learn/presentation/learn_screen.dart';
import 'package:coderecall/features/learn/presentation/lesson_detail_screen.dart';
import 'package:coderecall/features/progress/state/progress_state.dart';
import 'package:coderecall/features/recall/data/challenge_generator_service.dart';
import 'package:coderecall/features/recall/data/custom_challenge_repository.dart';
import 'package:coderecall/features/recall/data/recall_check_evaluator.dart';
import 'package:coderecall/features/recall/state/recall_state.dart';
import 'package:coderecall/shared/models/challenge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemProgressStorage implements ProgressStorage {
  UserProgress _p = const UserProgress();
  @override
  Future<UserProgress> load() async => _p;
  @override
  Future<void> save(UserProgress progress) async => _p = progress;
}

class _MemSessionStorage implements SessionStorage {
  @override
  Future<AuthState> load() async => const AuthState();
  @override
  Future<void> save(AuthState state) async {}
}

class _MemCustomChallengeRepo extends CustomChallengeRepository {
  final List<Challenge> items = [];

  @override
  Future<List<Challenge>> loadAll() async => List.of(items);

  @override
  Future<void> save(Challenge challenge) async {
    items.removeWhere((c) => c.id == challenge.id);
    items.insert(0, challenge);
  }
}

void main() {
  test('LessonCatalog includes full multi-chapter courses for all tracks', () {
    final courses = LessonCatalog.courses;
    expect(courses.length, 8);
    expect(
      courses.map((c) => c.id).toSet(),
      equals({
        'html-css',
        'javascript',
        'dart',
        'flutter',
        'react',
        'node',
        'express',
        'mongodb',
      }),
    );
    expect(LessonCatalog.all.length, 30);

    final flutter = courses.firstWhere((c) => c.id == 'flutter');
    expect(flutter.chapters.length, 5);
    expect(flutter.chapters.first.id, 'flutter-widgets-basics');
  });

  test('ChallengeGeneratorService generates chapter tasks & quiz offline', () async {
    final service = ChallengeGeneratorService(ApiClient());
    final flutterWidgets = LessonCatalog.byId('flutter-widgets-basics');

    final generated = await service.generateFromLesson(
      lesson: flutterWidgets,
      focusPrompt: 'Greeting card with ElevatedButton',
    );

    expect(generated.challenge.kind, ChallengeKind.flutter);
    expect(generated.challenge.title, contains('Flutter'));
    expect(generated.challenge.checks, isNotEmpty);
    expect(generated.practiceQuestions.length, greaterThanOrEqualTo(2));

    // Verify generated Flutter checks pass against valid Dart widget code
    final results = RecallCheckEvaluator.evaluateFlutter(
      generated.challenge,
      flutterWidgets.example,
    );
    expect(results.every((r) => r.passed), isTrue);
  });

  testWidgets('LearnScreen shows courses & chapters with filter', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          progressStorageProvider.overrideWithValue(_MemProgressStorage()),
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const LearnScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HTML & CSS'), findsOneWidget);
    expect(find.text('Semantic Navbar & Flexbox'), findsOneWidget);

    await tester.tap(find.text('Flutter & Dart'));
    await tester.pumpAndSettle();
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('Widgets: Stateless vs Stateful'), findsOneWidget);
  });

  testWidgets(
    'LessonDetailScreen generates custom challenge & practice questions',
    (tester) async {
      final repo = _MemCustomChallengeRepo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            progressStorageProvider.overrideWithValue(_MemProgressStorage()),
            sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
            customChallengeRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const LessonDetailScreen(lessonId: 'flutter-widgets-basics'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('generate-chapter-challenge-button')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byKey(const Key('custom-focus-field')),
        'Profile Card Widget',
      );
      await tester.tap(
        find.byKey(const Key('generate-chapter-challenge-button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Flutter: Profile Card Widget'), findsOneWidget);
      expect(find.text('PRACTICE QUESTIONS'), findsOneWidget);
      expect(
        find.byKey(const Key('launch-custom-challenge-button')),
        findsOneWidget,
      );
      expect(repo.items.length, 1);
      expect(repo.items.first.kind, ChallengeKind.flutter);
    },
  );
}
