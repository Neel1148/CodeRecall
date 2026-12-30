import '../../../core/network/api_client.dart';
import '../../../shared/models/project.dart';

/// Result of reconciling local projects and deletion tombstones with the server.
class ProjectSyncResult {
  const ProjectSyncResult({
    required this.projectsToSave,
    required this.deletedLocalIds,
    required this.clearedTombstoneIds,
  });

  final List<Project> projectsToSave;
  final List<String> deletedLocalIds;
  final List<String> clearedTombstoneIds;
}

/// Syncs local [Project] instances with the Node/Express/MongoDB backend.
class ProjectSyncService {
  const ProjectSyncService(this._api);

  final ApiClient _api;

  Project _projectFromServerMap(Map<String, dynamic> map) {
    final files = (map['files'] as List<dynamic>?) ?? const [];
    String contentFor(String path, String fallback) {
      for (final f in files) {
        final fm = f as Map<String, dynamic>;
        if (fm['path'] == path) return (fm['content'] as String?) ?? fallback;
      }
      return fallback;
    }

    return Project(
      id: (map['clientId'] as String?) ?? (map['id'] as String),
      name: (map['name'] as String?) ?? 'Untitled Project',
      updatedAt:
          DateTime.tryParse((map['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
      html: contentFor('index.html', ''),
      css: contentFor('style.css', ''),
      js: contentFor('script.js', ''),
    );
  }

  Future<ProjectSyncResult> syncAll({
    required String baseUrl,
    required String token,
    required List<Project> localProjects,
    Map<String, DateTime> localDeletions = const {},
  }) async {
    // 1. Pull server state (active projects and server-side deletion tombstones).
    final res = await _api.request(
      method: 'GET',
      baseUrl: baseUrl,
      path: '/projects',
      token: token,
    );

    final rawList = (res['projects'] as List<dynamic>?) ?? const [];
    final serverProjects = <String, Project>{};
    for (final item in rawList) {
      final proj = _projectFromServerMap(item as Map<String, dynamic>);
      serverProjects[proj.id] = proj;
    }

    final rawDeleted = (res['deletedProjects'] as List<dynamic>?) ?? const [];
    final serverDeletions = <String, DateTime>{};
    for (final item in rawDeleted) {
      final map = item as Map<String, dynamic>;
      final key = (map['clientId'] as String?) ?? (map['id'] as String?);
      final deletedAt = DateTime.tryParse((map['deletedAt'] as String?) ?? '');
      if (key != null && deletedAt != null) {
        serverDeletions[key] = deletedAt;
      }
    }

    final localMap = {for (final p in localProjects) p.id: p};
    final deletedLocalIds = <String>[];
    final clearedTombstoneIds = <String>[];

    // 2. Apply server deletions to older/equal local projects.
    for (final local in localProjects) {
      final serverDeletedAt = serverDeletions[local.id];
      if (serverDeletedAt != null && !local.updatedAt.isAfter(serverDeletedAt)) {
        deletedLocalIds.add(local.id);
      }
    }

    // 3. Push local offline deletions unless server has a newer edit.
    for (final entry in localDeletions.entries) {
      final id = entry.key;
      final deletedAt = entry.value;
      final serverProj = serverProjects[id];

      if (serverProj != null && serverProj.updatedAt.isAfter(deletedAt)) {
        clearedTombstoneIds.add(id);
        continue;
      }

      if (serverProj != null) {
        try {
          await _api.request(
            method: 'DELETE',
            baseUrl: baseUrl,
            path: '/projects/$id',
            token: token,
            body: {'deletedAt': deletedAt.toUtc().toIso8601String()},
          );
        } on ApiException catch (e) {
          if (e.statusCode != 404) rethrow;
        }
        serverProjects.remove(id);
      }
      clearedTombstoneIds.add(id);
    }

    // 4. Push local projects only when new or newer than the server copy.
    for (final local in localProjects) {
      if (deletedLocalIds.contains(local.id) ||
          localDeletions.containsKey(local.id)) {
        continue;
      }
      final serverProj = serverProjects[local.id];
      if (serverProj != null && !local.updatedAt.isAfter(serverProj.updatedAt)) {
        continue;
      }

      final pushRes = await _api.request(
        method: 'POST',
        baseUrl: baseUrl,
        path: '/projects',
        token: token,
        body: {
          'clientId': local.id,
          'name': local.name,
          'updatedAt': local.updatedAt.toUtc().toIso8601String(),
          'files': [
            {'path': 'index.html', 'content': local.html},
            {'path': 'style.css', 'content': local.css},
            {'path': 'script.js', 'content': local.js},
          ],
        },
      );
      final returned = pushRes['project'];
      if (returned is Map<String, dynamic>) {
        final merged = _projectFromServerMap(returned);
        serverProjects[merged.id] = merged;
      }
    }

    // 5. Save server projects that are missing locally or newer than local.
    final projectsToSave = <Project>[];
    for (final serverProj in serverProjects.values) {
      final localDeletedAt = localDeletions[serverProj.id];
      if (localDeletedAt != null && !serverProj.updatedAt.isAfter(localDeletedAt)) {
        continue;
      }
      final local = localMap[serverProj.id];
      if (local == null || serverProj.updatedAt.isAfter(local.updatedAt)) {
        projectsToSave.add(serverProj);
      }
    }

    return ProjectSyncResult(
      projectsToSave: projectsToSave,
      deletedLocalIds: deletedLocalIds,
      clearedTombstoneIds: clearedTombstoneIds,
    );
  }
}
