import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../../shared/models/challenge.dart';

/// Persists user-created Recall challenges locally as JSON.
class CustomChallengeRepository {
  const CustomChallengeRepository({this.rootDirectoryOverride});

  final Directory? rootDirectoryOverride;

  Future<File> _file() async {
    final base =
        rootDirectoryOverride ?? await getApplicationDocumentsDirectory();
    if (!await base.exists()) {
      await base.create(recursive: true);
    }
    return File('${base.path}${Platform.pathSeparator}custom_challenges.json');
  }

  Future<List<Challenge>> loadAll() async {
    try {
      final f = await _file();
      if (!await f.exists()) return const [];
      final raw = await f.readAsString();
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => Challenge.fromJson(e as Map<String, dynamic>))
          .where((c) => c.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(Challenge challenge) async {
    final existing = await loadAll();
    final next = [
      challenge,
      ...existing.where((c) => c.id != challenge.id),
    ];
    final f = await _file();
    await f.writeAsString(jsonEncode(next.map((c) => c.toJson()).toList()));
  }

  Future<void> delete(String id) async {
    final existing = await loadAll();
    final next = existing.where((c) => c.id != id).toList();
    final f = await _file();
    await f.writeAsString(jsonEncode(next.map((c) => c.toJson()).toList()));
  }
}
