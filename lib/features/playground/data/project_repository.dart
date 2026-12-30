import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../../shared/models/project.dart';

/// Persists projects as JSON files inside the app's local documents directory.
class ProjectRepository {
  const ProjectRepository({this.rootDirectoryOverride});

  final Directory? rootDirectoryOverride;

  Future<Directory> _projectsDir() async {
    final base =
        rootDirectoryOverride ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}projects');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  String _safeFileName(String id) {
    return id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  }

  Future<List<Project>> loadAll() async {
    final dir = await _projectsDir();
    final entities = await dir.list().toList();
    final projects = <Project>[];

    for (final entity in entities) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final raw = await entity.readAsString();
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          projects.add(Project.fromJson(decoded));
        } catch (_) {
          // Skip malformed files rather than crashing the project list.
        }
      }
    }

    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  Future<Project?> loadById(String id) async {
    final dir = await _projectsDir();
    final file = File(
      '${dir.path}${Platform.pathSeparator}${_safeFileName(id)}.json',
    );
    if (!await file.exists()) return null;
    final raw = await file.readAsString();
    return Project.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> save(Project project) async {
    final dir = await _projectsDir();
    final file = File(
      '${dir.path}${Platform.pathSeparator}${_safeFileName(project.id)}.json',
    );
    await file.writeAsString(jsonEncode(project.toJson()));
  }

  Future<File> _deletionsFile() async {
    final base =
        rootDirectoryOverride ?? await getApplicationDocumentsDirectory();
    if (!await base.exists()) {
      await base.create(recursive: true);
    }
    return File('${base.path}${Platform.pathSeparator}deleted_projects.json');
  }

  Future<Map<String, DateTime>> loadDeletedTombstones() async {
    try {
      final file = await _deletionsFile();
      if (!await file.exists()) return {};
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, DateTime>{};
      for (final entry in decoded.entries) {
        final parsed = DateTime.tryParse(entry.value.toString());
        if (parsed != null) {
          result[entry.key] = parsed;
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> recordDeletion(String id, DateTime deletedAt) async {
    final tombstones = await loadDeletedTombstones();
    tombstones[id] = deletedAt;
    await _saveTombstones(tombstones);
  }

  Future<void> clearDeletion(String id) async {
    final tombstones = await loadDeletedTombstones();
    if (tombstones.remove(id) != null) {
      await _saveTombstones(tombstones);
    }
  }

  Future<void> _saveTombstones(Map<String, DateTime> tombstones) async {
    final file = await _deletionsFile();
    final encoded = {
      for (final entry in tombstones.entries)
        entry.key: entry.value.toUtc().toIso8601String(),
    };
    await file.writeAsString(jsonEncode(encoded));
  }

  Future<void> delete(String id) async {
    final dir = await _projectsDir();
    final file = File(
      '${dir.path}${Platform.pathSeparator}${_safeFileName(id)}.json',
    );
    if (await file.exists()) {
      await file.delete();
    }
  }
}
