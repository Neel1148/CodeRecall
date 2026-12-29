import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';
import 'package:coderecall/features/progress/state/progress_state.dart';

class _MemProgressStorage implements ProgressStorage {
  UserProgress _p = const UserProgress();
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
  });
}
