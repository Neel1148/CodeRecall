import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/features/playground/data/project_repository.dart';
import 'package:coderecall/shared/models/project.dart';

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
}
