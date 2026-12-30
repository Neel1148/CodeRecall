import 'package:coderecall/core/theme/app_theme.dart';
import 'package:coderecall/features/academy/data/academy_repository.dart';
import 'package:coderecall/features/academy/models/academy_models.dart';
import 'package:coderecall/features/academy/presentation/academy_lesson_screen.dart';
import 'package:coderecall/features/academy/presentation/academy_progress_screen.dart';
import 'package:coderecall/features/academy/presentation/all_courses_screen.dart';
import 'package:coderecall/features/academy/presentation/course_detail_screen.dart';
import 'package:coderecall/features/academy/presentation/module_screen.dart';
import 'package:coderecall/features/academy/presentation/practice_screen.dart';
import 'package:coderecall/features/academy/presentation/quiz_screen.dart';
import 'package:coderecall/features/academy/state/academy_state.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';
import 'package:coderecall/features/home/presentation/home_screen.dart';
import 'package:coderecall/features/progress/state/progress_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemAcademyStorage implements AcademyStorage {
  AcademyLocalData data = const AcademyLocalData();
  final Map<String, AcademyLesson> offline = {};

  @override
  Future<AcademyLocalData> loadProgress() async => data;

  @override
  Future<void> saveProgress(AcademyLocalData next) async => data = next;

  @override
  Future<void> saveOfflineLesson(AcademyLesson lesson) async =>
      offline[lesson.id] = lesson;

  @override
  Future<AcademyLesson?> loadOfflineLesson(String lessonId) async =>
      offline[lessonId];

  @override
  Future<void> removeOfflineLesson(String lessonId) async =>
      offline.remove(lessonId);
}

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Academy bundle loads all 6 complete courses with 14-part lessons', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final repo = AcademyRepository(container.read(apiClientProvider));
    final courses = await repo.loadAllCourses();
    expect(courses.length, 6);
    expect(
      courses.map((c) => c.slug).toList(),
      equals(['html', 'css', 'javascript', 'mern', 'dart', 'flutter']),
    );
    expect(courses[0].totalModules, 14);
    expect(courses[1].totalModules, 18);
    expect(courses[2].totalModules, 23);
    expect(courses[3].totalModules, 53);
    expect(courses[4].totalModules, 27);
    expect(courses[5].totalModules, 37);

    for (final c in courses) {
      for (final l in c.allLessons) {
        expect(l.title, isNotEmpty);
        expect(l.objectives, isNotEmpty);
        expect(l.simpleExplanation, isNotEmpty);
        expect(l.detailedExplanation, isNotEmpty);
        expect(l.codeExamples, isNotEmpty);
        expect(l.exercises, isNotEmpty);
        expect(l.quiz, isNotEmpty);
        expect(l.summary, isNotEmpty);
      }
    }
  });

  test('AcademyProgressNotifier handles idempotent completion, XP, and offline download', () async {
    final mem = _MemAcademyStorage();
    final container = ProviderContainer(
      overrides: [
        academyStorageProvider.overrideWithValue(mem),
        sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
      ],
    );
    addTearDown(container.dispose);

    final courses = await container.read(academyCoursesProvider.future);
    final firstLesson = courses.first.allLessons.first;
    final notifier = container.read(academyProgressProvider.notifier);

    await notifier.completeLesson(firstLesson);
    await notifier.completeLesson(firstLesson); // duplicate should not double XP

    final state = container.read(academyProgressProvider).value!;
    expect(state.completedLessonIds, equals([firstLesson.id]));
    expect(state.totalXp, 50);

    await notifier.downloadLesson(firstLesson);
    expect(mem.offline.containsKey(firstLesson.id), isTrue);
  });

  testWidgets('Academy screens render cleanly in dark theme', (tester) async {
    final mem = _MemAcademyStorage();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final courses = await tester.runAsync(
      () => AcademyRepository(container.read(apiClientProvider)).loadAllCourses(),
    );

    Widget wrap(Widget child) => ProviderScope(
      overrides: [
        academyCoursesProvider.overrideWith((_) async => courses!),
        academyStorageProvider.overrideWithValue(mem),
        progressStorageProvider.overrideWithValue(_MemProgressStorage()),
        sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
      ],
      child: MaterialApp(
        theme: AppTheme.modernDarkTheme,
        home: child,
      ),
    );

    await tester.pumpWidget(wrap(const HomeScreen()));
    await tester.pumpAndSettle();
    expect(find.text('CodeRecall'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('All 6 programming paths'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('All 6 programming paths'), findsOneWidget);

    await tester.pumpWidget(wrap(const AllCoursesScreen()));
    await tester.pumpAndSettle();
    expect(find.text('All Courses'), findsOneWidget);
    expect(find.text('HTML5 Complete Mastery'), findsOneWidget);

    await tester.pumpWidget(wrap(const CourseDetailScreen(courseId: 'course-html')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Course Curriculum'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Course Curriculum'), findsOneWidget);

    await tester.pumpWidget(wrap(const ModuleScreen(courseId: 'course-html', moduleId: 'html-mod-1')));
    await tester.pumpAndSettle();
    expect(find.text('Introduction to HTML'), findsOneWidget);

    await tester.pumpWidget(wrap(const AcademyLessonScreen(lessonId: 'html-1-1')));
    await tester.pumpAndSettle();
    expect(find.text('LEARNING OBJECTIVES'), findsOneWidget);
    expect(find.text('SIMPLE EXPLANATION'), findsOneWidget);

    await tester.pumpWidget(wrap(const PracticeScreen(lessonId: 'html-1-1')));
    await tester.pumpAndSettle();
    expect(find.text('Practice Challenge'), findsOneWidget);

    await tester.pumpWidget(wrap(const QuizScreen(lessonId: 'html-1-1')));
    await tester.pumpAndSettle();
    expect(find.text('Lesson Quiz'), findsOneWidget);

    await tester.pumpWidget(wrap(const AcademyProgressScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Learning Progress'), findsOneWidget);
  });
}
