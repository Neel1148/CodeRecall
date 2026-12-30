import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';
import 'package:coderecall/features/notifications/data/reminder_notification_service.dart';
import 'package:coderecall/features/profile/presentation/profile_screen.dart';
import 'package:coderecall/features/progress/state/progress_state.dart';

class _MemSessionStorage implements SessionStorage {
  AuthState _state = const AuthState();
  @override
  Future<AuthState> load() async => _state;
  @override
  Future<void> save(AuthState state) async => _state = state;
}

class _MemProgressStorage implements ProgressStorage {
  _MemProgressStorage([this._progress = const UserProgress()]);
  final UserProgress _progress;
  @override
  Future<UserProgress> load() async => _progress;
  @override
  Future<void> save(UserProgress progress) async {}
}

class _FakeReminderService implements ReminderNotificationService {
  _FakeReminderService({this.allowPermission = true});

  final bool allowPermission;
  final List<({String time, int dueCount})> scheduled = [];
  int cancelCount = 0;

  @override
  Future<ReminderScheduleStatus> scheduleDailyReviewReminder({
    required String time,
    required int dueCount,
    DateTime? now,
  }) async {
    if (!allowPermission) {
      cancelCount += 1;
      return ReminderScheduleStatus.permissionDenied;
    }
    scheduled.add((time: time, dueCount: dueCount));
    return ReminderScheduleStatus.scheduled;
  }

  @override
  Future<void> cancelDailyReminder() async {
    cancelCount += 1;
  }
}

void main() {
  test('formatDueReminderBody and parseReminderTime format expected values', () {
    expect(formatDueReminderBody(3), '3 reviews due');
    expect(formatDueReminderBody(1), '1 review due');
    expect(
      formatDueReminderBody(0),
      'Keep your coding streak alive with a quick recall!',
    );
    expect(parseReminderTime('08:30'), (hour: 8, minute: 30));
    expect(parseReminderTime('invalid'), (hour: 19, minute: 0));
  });

  testWidgets('ProfileScreen schedules reminder with due count, changes time, and cancels when disabled', (
    WidgetTester tester,
  ) async {
    final fakeNotifications = _FakeReminderService(allowPermission: true);
    final progress = UserProgress(
      memoryCards: [
        for (var i = 0; i < 3; i++)
          MemoryCard(
            topicId: 'topic-$i',
            title: 'Topic $i',
            intervalDays: 1,
            easeFactor: 2.5,
            nextReviewAt: DateTime(2026, 12, 1),
            lastScore: 0.5,
          ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
          progressStorageProvider.overrideWithValue(
            _MemProgressStorage(progress),
          ),
          reminderNotificationServiceProvider.overrideWithValue(
            fakeNotifications,
          ),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final chip0800 = find.text('08:00');
    await tester.scrollUntilVisible(chip0800, 300);
    await tester.ensureVisible(chip0800);
    await tester.pumpAndSettle();
    await tester.tap(chip0800);
    await tester.pumpAndSettle();

    expect(fakeNotifications.scheduled.length, 1);
    expect(fakeNotifications.scheduled.first.time, '08:00');
    expect(fakeNotifications.scheduled.first.dueCount, 3);
    expect(find.text('Scheduled daily at 08:00'), findsOneWidget);

    // Turn reminders off
    final toggle = find.byType(Switch);
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(fakeNotifications.cancelCount, 1);
    expect(find.text('Reminders paused'), findsOneWidget);
  });

  testWidgets('ProfileScreen handles denied notification permission gracefully', (
    WidgetTester tester,
  ) async {
    final fakeNotifications = _FakeReminderService(allowPermission: false);
    final sessionStorage = _MemSessionStorage();
    sessionStorage._state = const AuthState(
      localOnboarding: OnboardingProfile(remindersEnabled: false),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStorageProvider.overrideWithValue(sessionStorage),
          progressStorageProvider.overrideWithValue(_MemProgressStorage()),
          reminderNotificationServiceProvider.overrideWithValue(
            fakeNotifications,
          ),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final toggle = find.byType(Switch);
    await tester.scrollUntilVisible(toggle, 300);
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(fakeNotifications.scheduled, isEmpty);
    expect(
      find.text(
        'Notifications are blocked. Allow permission in system settings to enable reminders.',
      ),
      findsOneWidget,
    );
    expect(find.text('Reminders paused'), findsOneWidget);
  });
}
