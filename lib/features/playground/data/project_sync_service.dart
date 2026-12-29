import '../../../core/network/api_client.dart';
import '../../../shared/models/project.dart';

/// Syncs local [Project] instances with the Node/Express/MongoDB backend.
class ProjectSyncService {
  const ProjectSyncService(this._api);

  final ApiClient _api;

  Future<List<Project>> syncAll({
    required String baseUrl,
    required String token,
    required List<Project> localProjects,
  }) async {
    // 1. Push each local project up to the backend (idempotent via clientId).
    for (final local in localProjects) {
      await _api.request(
        method: 'POST',
        baseUrl: baseUrl,
        path: '/projects',
        token: token,
        body: {
          'clientId': local.id,
          'name': local.name,
          'files': [
            {'path': 'index.html', 'content': local.html},
            {'path': 'style.css', 'content': local.css},
            {'path': 'script.js', 'content': local.js},
          ],
        },
      );
    }

    // 2. Pull the authoritative list from the server.
    final res = await _api.request(
      method: 'GET',
      baseUrl: baseUrl,
      path: '/projects',
      token: token,
    );

    final rawList = (res['projects'] as List<dynamic>?) ?? const [];
    return rawList.map((item) {
      final map = item as Map<String, dynamic>;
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
    }).toList();
  }
}
