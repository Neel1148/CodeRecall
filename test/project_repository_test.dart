import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/core/network/api_client.dart';
import 'package:coderecall/features/playground/data/project_repository.dart';
import 'package:coderecall/features/playground/data/project_sync_service.dart';
import 'package:coderecall/shared/models/project.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient({
    required this.serverProjects,
    required this.serverDeletions,
  });

  final List<Map<String, dynamic>> serverProjects;
  final List<Map<String, dynamic>> serverDeletions;
  final List<({String method, String path, Map<String, dynamic>? body})> calls =
      [];

  @override
  Future<Map<String, dynamic>> request({
    required String method,
    required String baseUrl,
    required String path,
    String? token,
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 150),
  }) async {
    calls.add((method: method, path: path, body: body));
    if (method == 'GET' && path == '/projects') {
      return {
        'projects': serverProjects,
        'deletedProjects': serverDeletions,
      };
    }
    if (method == 'POST' && path == '/projects') {
      return {
        'project': {
          'id': 'srv-${body?['clientId']}',
          'clientId': body?['clientId'],
          'name': body?['name'],
          'updatedAt': body?['updatedAt'],
          'files': body?['files'],
        },
      };
    }
    if (method == 'DELETE' && path.startsWith('/projects/')) {
      return {'ok': true};
    }
    throw UnimplementedError('$method $path');
  }
}

void main() {
  late Directory tempDir;
  late ProjectRepository repo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('coderecall_test_');
    repo = ProjectRepository(rootDirectoryOverride: tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('saves, loads, updates, and deletes projects locally', () async {
    final starter = Project.starter(id: 'proj-1', name: 'Navbar Demo');
    await repo.save(starter);

    final loaded = await repo.loadById('proj-1');
    expect(loaded, isNotNull);
    expect(loaded!.name, 'Navbar Demo');
    expect(loaded.html, starter.html);

    final updated = loaded.copyWith(
      html: '<h1>Updated</h1>',
      updatedAt: DateTime.now().add(const Duration(seconds: 5)),
    );
    await repo.save(updated);

    final all = await repo.loadAll();
    expect(all.length, 1);
    expect(all.first.html, '<h1>Updated</h1>');

    await repo.delete('proj-1');
    expect(await repo.loadById('proj-1'), isNull);
    expect(await repo.loadAll(), isEmpty);
  });

  test('saves and loads React starter projects with projectType', () async {
    final reactProj = Project.reactStarter(id: 'react-1');
    await repo.save(reactProj);

    final loaded = await repo.loadById('react-1');
    expect(loaded, isNotNull);
    expect(loaded!.projectType, 'react');
    expect(loaded.js.contains('useState'), isTrue);
  });

  test('persists and clears deletion tombstones without affecting loadAll', () async {
    final p = Project.starter(id: 'proj-del-1', name: 'To Delete');
    await repo.save(p);
    await repo.delete('proj-del-1');
    final deletedAt = DateTime.utc(2026, 12, 29, 12, 0);
    await repo.recordDeletion('proj-del-1', deletedAt);

    expect(await repo.loadAll(), isEmpty);
    final tombstones = await repo.loadDeletedTombstones();
    expect(tombstones['proj-del-1']?.toUtc(), deletedAt);

    await repo.clearDeletion('proj-del-1');
    expect(await repo.loadDeletedTombstones(), isEmpty);
  });

  test('ProjectSyncService respects timestamps and syncs local and server deletions', () async {
    final t1 = DateTime.utc(2026, 12, 29, 10, 0);
    final t2 = DateTime.utc(2026, 12, 29, 12, 0);
    final t3 = DateTime.utc(2026, 12, 29, 14, 0);

    final api = _FakeApiClient(
      serverProjects: [
        {
          'id': 'srv-1',
          'clientId': 'older-local',
          'name': 'Server Newer',
          'updatedAt': t2.toIso8601String(),
          'files': [
            {'path': 'index.html', 'content': '<h1>server</h1>'},
          ],
        },
        {
          'id': 'srv-2',
          'clientId': 'newer-local',
          'name': 'Server Older',
          'updatedAt': t1.toIso8601String(),
          'files': [
            {'path': 'index.html', 'content': '<h1>old</h1>'},
          ],
        },
        {
          'id': 'srv-3',
          'clientId': 'deleted-offline',
          'name': 'Should Be Deleted',
          'updatedAt': t1.toIso8601String(),
          'files': [],
        },
      ],
      serverDeletions: [
        {
          'id': 'srv-4',
          'clientId': 'deleted-on-server',
          'deletedAt': t2.toIso8601String(),
        },
      ],
    );

    final service = ProjectSyncService(api);
    final result = await service.syncAll(
      baseUrl: 'http://localhost:4000',
      token: 'tok',
      localProjects: [
        Project(
          id: 'older-local',
          name: 'Stale Local',
          updatedAt: t1,
          html: '<h1>stale</h1>',
          css: '',
          js: '',
        ),
        Project(
          id: 'newer-local',
          name: 'Fresh Local',
          updatedAt: t3,
          html: '<h1>fresh</h1>',
          css: '',
          js: '',
        ),
        Project(
          id: 'deleted-on-server',
          name: 'Deleted Remotely',
          updatedAt: t1,
          html: '',
          css: '',
          js: '',
        ),
      ],
      localDeletions: {'deleted-offline': t2},
    );

    // Older local copy was NOT pushed; only newer-local was pushed.
    final postCalls = api.calls.where((c) => c.method == 'POST').toList();
    expect(postCalls.length, 1);
    expect(postCalls.first.body?['clientId'], 'newer-local');
    expect(postCalls.first.body?['updatedAt'], t3.toIso8601String());

    // Offline deletion was pushed via DELETE.
    final deleteCalls = api.calls.where((c) => c.method == 'DELETE').toList();
    expect(deleteCalls.length, 1);
    expect(deleteCalls.first.path, '/projects/deleted-offline');

    // Server-deleted project is marked for local deletion, and newer server edit is saved.
    expect(result.deletedLocalIds, ['deleted-on-server']);
    expect(result.clearedTombstoneIds, ['deleted-offline']);
    expect(result.projectsToSave.map((p) => p.id).toList(), ['older-local']);
    expect(result.projectsToSave.first.name, 'Server Newer');
  });
}
