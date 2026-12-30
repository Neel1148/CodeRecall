import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/core/router/app_router.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';
import 'package:coderecall/features/home/presentation/home_screen.dart';
import 'package:coderecall/features/learn/presentation/lesson_detail_screen.dart';
import 'package:coderecall/features/progress/presentation/progress_dashboard_screen.dart';
import 'package:coderecall/features/progress/state/active_time_tracker.dart';
import 'package:coderecall/features/progress/state/progress_state.dart';
import 'package:coderecall/features/recall/presentation/due_review_screen.dart';

class _MemProgressStorage implements ProgressStorage {
  _MemProgressStorage([UserProgress? initial])
    : _p = initial ?? const UserProgress();

  UserProgress _p;
  @override
  Future<UserProgress> load() async => _p;
  @override
  Future<void> save(UserProgress progress) async => _p = progress;
}

class _MemSessionStorage implements SessionStorage {
  final AuthState _s = const AuthState();
  @override
  Future<AuthState> load() async => _s;
  @override
  Future<void> save(AuthState state) async {}
}

void main() {
  test('ProgressNotifier tracks lessons, accuracy, and weak review cards', () async {
    final container = ProviderContainer(
      overrides: [
        progressStorageProvider.overrideWithValue(_MemProgressStorage()),
        sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(progressProvider.future);
    final notifier = container.read(progressProvider.notifier);

    await notifier.completeLesson('dart-null-safety');
    await notifier.recordRecall(
      topicId: 'navbar',
      title: 'Responsive Navigation Bar',
      passed: 3,
      total: 5,
      hintsUsed: 0,
    );

    final p = container.read(progressProvider).value!;
    expect(p.completedLessonIds, contains('dart-null-safety'));
    expect(p.recallAccuracy, 60);
    expect(p.dueOrWeakCards.length, 1);
    expect(p.dueOrWeakCards.first.intervalDays, 1);
    expect(p.streakDays, 1);
    expect(p.lastActiveDate, isNotNull);
  });

  test(
    'Streak increments on consecutive local days, stays same-day, and resets after missed day',
    () async {
      var now = DateTime(2026, 12, 1, 23, 30);
      final storage = _MemProgressStorage();

      final container = ProviderContainer(
        overrides: [
          progressStorageProvider.overrideWithValue(storage),
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(container.dispose);

      final initial = await container.read(progressProvider.future);
      expect(initial.streakDays, 0);
      expect(initial.lastActiveDate, isNull);

      final notifier = container.read(progressProvider.notifier);

      // Day 1: first activity sets streak to 1.
      await notifier.completeLesson('dart-null-safety');
      expect(container.read(progressProvider).value!.streakDays, 1);
      expect(
        container.read(progressProvider).value!.lastActiveDate,
        DateTime(2026, 12, 1, 23, 30),
      );

      // Day 1 (earlier/same local day): keeps streak at 1.
      now = DateTime(2026, 12, 1, 23, 45);
      await notifier.recordRecall(
        topicId: 'navbar',
        title: 'Responsive Navigation Bar',
        passed: 4,
        total: 5,
      );
      expect(container.read(progressProvider).value!.streakDays, 1);

      // Day 2 (consecutive local day, < 24h later): increments streak to 2.
      now = DateTime(2026, 12, 2, 8, 0);
      await notifier.completeLesson('flutter-layout');
      expect(container.read(progressProvider).value!.streakDays, 2);

      // Day 3 (consecutive local day): increments streak to 3.
      now = DateTime(2026, 12, 3, 10, 0);
      await notifier.recordRecall(
        topicId: 'navbar',
        title: 'Responsive Navigation Bar',
        passed: 5,
        total: 5,
      );
      expect(container.read(progressProvider).value!.streakDays, 3);

      // Skip Day 4; load on Day 5 before any new activity -> resets to 0.
      now = DateTime(2026, 12, 5, 9, 0);
      final containerAfterGap = ProviderContainer(
        overrides: [
          progressStorageProvider.overrideWithValue(storage),
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(containerAfterGap.dispose);

      final reloaded = await containerAfterGap.read(progressProvider.future);
      expect(reloaded.streakDays, 0);

      // Activity on Day 5 restarts streak at 1.
      await containerAfterGap
          .read(progressProvider.notifier)
          .completeLesson('dart-async');
      expect(containerAfterGap.read(progressProvider).value!.streakDays, 1);
    },
  );

  test('UserProgress.fromJson loads legacy data without lastActiveDate and round-trips', () {
    final legacy = UserProgress.fromJson({
      'completedLessonIds': ['dart-null-safety'],
      'streakDays': 1,
    });
    expect(legacy.completedLessonIds, ['dart-null-safety']);
    expect(legacy.streakDays, 1);
    expect(legacy.lastActiveDate, isNull);

    final updated = legacy.recordActivityAt(DateTime(2026, 12, 10, 12, 0));
    expect(updated.streakDays, 1);
    expect(updated.lastActiveDate, DateTime(2026, 12, 10, 12, 0));

    final roundTrip = UserProgress.fromJson(updated.toJson());
    expect(roundTrip.streakDays, 1);
    expect(roundTrip.lastActiveDate, DateTime(2026, 12, 10, 12, 0));
  });

  testWidgets('HomeScreen shows reset 0d streak before any new activity after a missed day', (
    WidgetTester tester,
  ) async {
    final now = DateTime(2026, 12, 10, 9, 0);
    final storage = _MemProgressStorage(
      UserProgress(
        streakDays: 4,
        lastActiveDate: DateTime(2026, 12, 7, 18, 0),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          progressStorageProvider.overrideWithValue(storage),
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lv. 1 • 0d'), findsOneWidget);
  });

  test('dailyMinutes does not add flat 5 per action, accumulates active time, and resets on new local day', () async {
    var now = DateTime(2026, 12, 10, 10, 0);
    final storage = _MemProgressStorage();

    final container = ProviderContainer(
      overrides: [
        progressStorageProvider.overrideWithValue(storage),
        sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);

    await container.read(progressProvider.future);
    final notifier = container.read(progressProvider.notifier);

    // Completing a lesson or recall no longer adds a flat 5 minutes.
    await notifier.completeLesson('dart-null-safety');
    await notifier.recordRecall(
      topicId: 'navbar',
      title: 'Responsive Navigation Bar',
      passed: 4,
      total: 5,
    );
    expect(container.read(progressProvider).value!.dailyMinutes, 0);

    // Sub-minute sessions accumulate across visits.
    await notifier.recordActiveTime(const Duration(seconds: 40));
    expect(container.read(progressProvider).value!.dailyMinutes, 0);
    await notifier.recordActiveTime(const Duration(seconds: 35));
    expect(container.read(progressProvider).value!.dailyMinutes, 1);
    await notifier.recordActiveTime(const Duration(seconds: 105));
    expect(container.read(progressProvider).value!.dailyMinutes, 3);

    // New local day resets dailyMinutes to 0 while keeping consecutive streak.
    now = DateTime(2026, 12, 11, 8, 0);
    final nextDayContainer = ProviderContainer(
      overrides: [
        progressStorageProvider.overrideWithValue(storage),
        sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(nextDayContainer.dispose);

    final nextDay = await nextDayContainer.read(progressProvider.future);
    expect(nextDay.dailyMinutes, 0);
    expect(nextDay.streakDays, 1);
  });

  testWidgets('LessonDetailScreen measures active foreground time and pauses in background', (
    WidgetTester tester,
  ) async {
    var now = DateTime(2026, 12, 10, 14, 0, 0);
    final storage = _MemProgressStorage();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          progressStorageProvider.overrideWithValue(storage),
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(
          home: LessonDetailScreen(lessonId: 'dart-null-safety'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Spend 90s in foreground -> paused when app goes to background.
    now = now.add(const Duration(seconds: 90));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    // Spend 10 minutes in background -> should NOT be counted.
    now = now.add(const Duration(minutes: 10));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    // Spend 45s more in foreground -> total 135s = 2 whole minutes.
    now = now.add(const Duration(seconds: 45));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    final saved = await storage.load();
    expect(saved.dailyMinutes, 2);
  });

  testWidgets('ActiveTimeTracker pauses on background and resumes in foreground', (
    WidgetTester tester,
  ) async {
    var now = DateTime(2026, 12, 10, 15, 0, 0);
    final recorded = <Duration>[];
    final tracker = ActiveTimeTracker(
      now: () => now,
      onFlush: recorded.add,
    )..start();

    now = now.add(const Duration(seconds: 25));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    now = now.add(const Duration(minutes: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    now = now.add(const Duration(seconds: 35));
    tracker.dispose();

    expect(recorded, [
      const Duration(seconds: 25),
      const Duration(seconds: 35),
    ]);
  });

  test('dueOrWeakCardsAt orders due and weak cards by nextReviewAt then lastScore', () {
    final now = DateTime(2026, 12, 10, 12, 0);
    final progress = UserProgress(
      memoryCards: [
        MemoryCard(
          topicId: 'navbar',
          title: 'Responsive Navigation Bar',
          intervalDays: 1,
          easeFactor: 2.5,
          nextReviewAt: DateTime(2026, 12, 10, 10, 0),
          lastScore: 0.9,
        ),
        MemoryCard(
          topicId: 'dart-null-safety',
          title: 'Null Safety & Async/Await',
          intervalDays: 1,
          easeFactor: 2.3,
          nextReviewAt: DateTime(2026, 12, 9, 10, 0),
          lastScore: 0.0,
        ),
        MemoryCard(
          topicId: 'login-form',
          title: 'Login Form',
          intervalDays: 3,
          easeFactor: 2.6,
          nextReviewAt: DateTime(2026, 12, 15, 10, 0),
          lastScore: 1.0, // not due and not weak
        ),
      ],
    );

    final ordered = progress.dueOrWeakCardsAt(now);
    expect(ordered.map((c) => c.topicId).toList(), [
      'dart-null-safety',
      'navbar',
    ]);
  });

  testWidgets('HomeScreen Due today button runs through due lesson quiz and challenge cards in order', (
    WidgetTester tester,
  ) async {
    final now = DateTime(2026, 12, 10, 12, 0);
    final storage = _MemProgressStorage(
      UserProgress(
        streakDays: 2,
        lastActiveDate: now,
        memoryCards: [
          MemoryCard(
            topicId: 'dart-null-safety',
            title: 'Null Safety & Async/Await',
            intervalDays: 1,
            easeFactor: 2.3,
            nextReviewAt: DateTime(2026, 12, 9, 9, 0),
            lastScore: 0.0,
          ),
          MemoryCard(
            topicId: 'modal',
            title: 'Modal Dialog',
            intervalDays: 1,
            easeFactor: 2.4,
            nextReviewAt: DateTime(2026, 12, 10, 9, 0),
            lastScore: 0.5,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          progressStorageProvider.overrideWithValue(storage),
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp.router(routerConfig: appRouter),
      ),
    );
    await tester.pumpAndSettle();

    final dueBtn = find.byKey(const Key('due-today-button'));
    await tester.scrollUntilVisible(
      dueBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(dueBtn);
    await tester.pumpAndSettle();
    expect(find.text('Due today (2)'), findsOneWidget);

    await tester.tap(dueBtn);
    await tester.pumpAndSettle();

    expect(find.byType(DueReviewScreen), findsOneWidget);
    expect(find.text('Card 1 of 2'), findsOneWidget);
    expect(find.text('What does the ?? operator do in Dart?'), findsOneWidget);

    // Answer the lesson quiz card correctly and advance to card 2.
    await tester.tap(
      find.text('Returns the right-hand value if the left-hand side is null'),
    );
    await tester.pump();
    await tester.tap(find.text('Check Answer'));
    await tester.pumpAndSettle();
    expect(find.text('Correct! Interval updated.'), findsOneWidget);

    await tester.tap(find.text('Next Card'));
    await tester.pumpAndSettle();

    expect(find.text('Card 2 of 2'), findsOneWidget);
    expect(find.text('Modal Dialog'), findsOneWidget);
  });

  test('ProgressNotifier retains more than 20 history entries and aggregates dashboard metrics', () async {
    final now = DateTime(2026, 12, 30, 10, 0);
    final storage = _MemProgressStorage();
    final container = ProviderContainer(
      overrides: [
        progressStorageProvider.overrideWithValue(storage),
        sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);

    await container.read(progressProvider.future);
    final notifier = container.read(progressProvider.notifier);

    for (var i = 0; i < 25; i++) {
      await notifier.recordRecall(
        topicId: i < 20 ? 'navbar' : 'login-form',
        title: i < 20 ? 'Responsive Navigation Bar' : 'Login Form',
        passed: i < 20 ? 5 : 1,
        total: 5,
      );
    }

    final p = container.read(progressProvider).value!;
    expect(p.history.length, 25);

    final dayCounts = p.activityByLocalDay(now, days: 84);
    expect(dayCounts[DateTime(2026, 12, 30)], 25);

    final topics = p.accuracyByTopic();
    expect(topics.first.topicId, 'navbar');
    expect(topics.first.accuracyPercent, 100);
    expect(topics.last.topicId, 'login-form');
    expect(topics.last.accuracyPercent, 20);

    final weakest = p.weakestConcepts(limit: 1);
    expect(weakest.length, 1);
    expect(weakest.first.topicId, 'login-form');
    expect(weakest.first.accuracyPercent, 20);
  });

  testWidgets('ProgressDashboardScreen renders heatmap, accuracy by topic, and weakest concepts', (
    WidgetTester tester,
  ) async {
    final now = DateTime(2026, 12, 30, 12, 0);
    final storage = _MemProgressStorage(
      UserProgress(
        lastActiveDate: now,
        history: [
          ReviewHistoryEntry(
            topicId: 'navbar',
            title: 'Responsive Navigation Bar',
            passed: 5,
            total: 5,
            timestamp: now,
          ),
          ReviewHistoryEntry(
            topicId: 'modal',
            title: 'Modal Dialog',
            passed: 2,
            total: 5,
            timestamp: now.subtract(const Duration(days: 2)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          progressStorageProvider.overrideWithValue(storage),
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(home: ProgressDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ACTIVITY HEATMAP (LAST 12 WEEKS)'), findsOneWidget);
    expect(
      find.byKey(Key('heatmap-${now.year}-${now.month}-${now.day}')),
      findsOneWidget,
    );
    expect(find.text('ACCURACY BY TOPIC'), findsOneWidget);
    expect(find.text('100% (5/5)'), findsOneWidget);
    expect(find.text('40% (2/5)'), findsOneWidget);
    expect(find.text('WEAKEST CONCEPTS'), findsOneWidget);
    expect(find.text('Modal Dialog'), findsWidgets);
  });
}
