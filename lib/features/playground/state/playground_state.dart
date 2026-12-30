import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../shared/models/project.dart';
import '../../auth/state/auth_state.dart';
import '../data/project_repository.dart';
import '../data/project_sync_service.dart';

const _uuid = Uuid();

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return ProjectRepository();
});

/// Manages the list of locally saved projects.
final projectsProvider =
    AsyncNotifierProvider<ProjectsNotifier, List<Project>>(
      ProjectsNotifier.new,
    );

class ProjectsNotifier extends AsyncNotifier<List<Project>> {
  @override
  Future<List<Project>> build() async {
    return ref.read(projectRepositoryProvider).loadAll();
  }

  Future<Project> createProject({
    String name = 'Untitled Project',
    String projectType = 'web',
  }) async {
    final project = projectType == 'react'
        ? Project.reactStarter(id: _uuid.v4(), name: name)
        : Project.starter(id: _uuid.v4(), name: name);
    await ref.read(projectRepositoryProvider).save(project);
    final current = state.value ?? [];
    state = AsyncData([project, ...current]);
    return project;
  }

  Future<void> saveProject(Project project) async {
    final updated = project.copyWith(updatedAt: DateTime.now());
    await ref.read(projectRepositoryProvider).save(updated);
    final current = state.value ?? [];
    final index = current.indexWhere((p) => p.id == updated.id);
    final next = [...current];
    if (index >= 0) {
      next[index] = updated;
    } else {
      next.insert(0, updated);
    }
    next.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    state = AsyncData(next);
  }

  Future<void> deleteProject(String id) async {
    final repo = ref.read(projectRepositoryProvider);
    await repo.delete(id);
    await repo.recordDeletion(id, DateTime.now());
    final current = state.value ?? [];
    state = AsyncData(current.where((p) => p.id != id).toList());
  }

  Future<int> syncWithBackend() async {
    final auth = ref.read(authProvider).value;
    if (auth == null || !auth.isSignedIn || auth.token == null) {
      return 0;
    }
    final repo = ref.read(projectRepositoryProvider);
    final local = state.value ?? await repo.loadAll();
    final localDeletions = await repo.loadDeletedTombstones();
    final syncService = ProjectSyncService(ref.read(apiClientProvider));
    final result = await syncService.syncAll(
      baseUrl: auth.baseUrl,
      token: auth.token!,
      localProjects: local,
      localDeletions: localDeletions,
    );
    for (final id in result.deletedLocalIds) {
      await repo.delete(id);
    }
    for (final p in result.projectsToSave) {
      await repo.save(p);
    }
    for (final id in result.clearedTombstoneIds) {
      await repo.clearDeletion(id);
    }
    final merged = await repo.loadAll();
    state = AsyncData(merged);
    return merged.length;
  }
}

/// Single console output entry from the sandboxed preview.
class ConsoleEntry {
  const ConsoleEntry({
    required this.level,
    required this.message,
    required this.timestamp,
  });

  final String level; // 'log' | 'info' | 'warn' | 'error'
  final String message;
  final DateTime timestamp;
}
