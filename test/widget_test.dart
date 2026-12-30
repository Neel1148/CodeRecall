import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';
import 'package:coderecall/features/playground/data/project_repository.dart';
import 'package:coderecall/features/playground/state/playground_state.dart';
import 'package:coderecall/features/progress/state/progress_state.dart';
import 'package:coderecall/main.dart';
import 'package:coderecall/shared/models/project.dart';

class _InMemoryProjectRepository implements ProjectRepository {
  final Map<String, Project> _store = {};
  final Map<String, DateTime> _deletions = {};

  @override
  Directory? get rootDirectoryOverride => null;

  @override
  Future<List<Project>> loadAll() async => _store.values.toList();

  @override
  Future<Project?> loadById(String id) async => _store[id];

  @override
  Future<void> save(Project project) async => _store[project.id] = project;

  @override
  Future<void> delete(String id) async => _store.remove(id);

  @override
  Future<Map<String, DateTime>> loadDeletedTombstones() async =>
      Map.of(_deletions);

  @override
  Future<void> recordDeletion(String id, DateTime deletedAt) async =>
      _deletions[id] = deletedAt;

  @override
  Future<void> clearDeletion(String id) async => _deletions.remove(id);
}

class _InMemorySessionStorage implements SessionStorage {
  AuthState _state = const AuthState();

  @override
  Future<AuthState> load() async => _state;

  @override
  Future<void> save(AuthState state) async => _state = state;
}

class _InMemoryProgressStorage implements ProgressStorage {
  UserProgress _progress = const UserProgress();

  @override
  Future<UserProgress> load() async => _progress;

  @override
  Future<void> save(UserProgress progress) async => _progress = progress;
}

void main() {
  testWidgets('Bottom navigation switches across all 5 tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectRepositoryProvider.overrideWithValue(
            _InMemoryProjectRepository(),
          ),
          sessionStorageProvider.overrideWithValue(_InMemorySessionStorage()),
          progressStorageProvider.overrideWithValue(_InMemoryProgressStorage()),
        ],
        child: const CodeRecallApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Home dashboard elements
    expect(find.text('CodeRecall'), findsOneWidget);
    expect(find.text('Popular courses'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Responsive Navigation Bar'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Responsive Navigation Bar'), findsOneWidget);

    // Bottom navigation destinations
    final navBar = find.byType(NavigationBar);
    expect(navBar, findsOneWidget);

    await tester.tap(find.descendant(of: navBar, matching: find.text('Learn')));
    await tester.pumpAndSettle();
    expect(find.text('Semantic Navbar & Flexbox'), findsOneWidget);

    await tester.tap(find.descendant(of: navBar, matching: find.text('Code')));
    await tester.pumpAndSettle();
    expect(find.text('New Web'), findsOneWidget);
    expect(find.text('New React'), findsOneWidget);

    await tester.tap(
      find.descendant(of: navBar, matching: find.text('Recall')),
    );
    await tester.pumpAndSettle();
    expect(find.text('REQUIREMENTS'), findsOneWidget);

    await tester.tap(
      find.descendant(of: navBar, matching: find.text('Profile')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Recall Accuracy'), findsOneWidget);
    expect(find.text('Learning Preferences'), findsOneWidget);
  });
}
