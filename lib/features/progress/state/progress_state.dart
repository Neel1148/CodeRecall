import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../../auth/state/auth_state.dart';
import '../../learn/data/lesson_catalog.dart';

class MemoryCard {
  const MemoryCard({
    required this.topicId,
    required this.title,
    required this.intervalDays,
    required this.easeFactor,
    required this.nextReviewAt,
    required this.lastScore,
  });

  final String topicId;
  final String title;
  final int intervalDays;
  final double easeFactor;
  final DateTime nextReviewAt;
  final double lastScore;

  bool get isWeakOrDue => isWeakOrDueAt(DateTime.now());

  bool isWeakOrDueAt(DateTime now) =>
      lastScore < 0.8 || now.isAfter(nextReviewAt);

  Map<String, dynamic> toJson() => {
    'topicId': topicId,
    'title': title,
    'intervalDays': intervalDays,
    'easeFactor': easeFactor,
    'nextReviewAt': nextReviewAt.toIso8601String(),
    'lastScore': lastScore,
  };

  factory MemoryCard.fromJson(Map<String, dynamic> json) {
    return MemoryCard(
      topicId: (json['topicId'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Topic',
      intervalDays: (json['intervalDays'] as int?) ?? 1,
      easeFactor: (json['easeFactor'] as num?)?.toDouble() ?? 2.5,
      nextReviewAt:
          DateTime.tryParse((json['nextReviewAt'] as String?) ?? '') ??
          DateTime.now(),
      lastScore: (json['lastScore'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ReviewHistoryEntry {
  const ReviewHistoryEntry({
    required this.topicId,
    required this.title,
    required this.passed,
    required this.total,
    required this.timestamp,
  });

  final String topicId;
  final String title;
  final int passed;
  final int total;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
    'topicId': topicId,
    'title': title,
    'passed': passed,
    'total': total,
    'timestamp': timestamp.toIso8601String(),
  };

  factory ReviewHistoryEntry.fromJson(Map<String, dynamic> json) {
    return ReviewHistoryEntry(
      topicId: (json['topicId'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      passed: (json['passed'] as int?) ?? 0,
      total: (json['total'] as int?) ?? 1,
      timestamp:
          DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class TopicAccuracy {
  const TopicAccuracy({
    required this.topicId,
    required this.title,
    required this.passed,
    required this.total,
    required this.attempts,
  });

  final String topicId;
  final String title;
  final int passed;
  final int total;
  final int attempts;

  int get accuracyPercent =>
      total > 0 ? ((passed / total) * 100).round() : 0;
}

class UserProgress {
  static const int maxHistoryEntries = 500;

  const UserProgress({
    this.completedLessonIds = const [],
    this.totalSubmissions = 0,
    this.totalChecksPassed = 0,
    this.totalChecksAttempted = 0,
    this.independentCompletions = 0,
    this.totalHintsUsed = 0,
    this.streakDays = 0,
    this.lastActiveDate,
    this.dailyMinutes = 0,
    this.memoryCards = const [],
    this.history = const [],
  });

  final List<String> completedLessonIds;
  final int totalSubmissions;
  final int totalChecksPassed;
  final int totalChecksAttempted;
  final int independentCompletions;
  final int totalHintsUsed;
  final int streakDays;
  final DateTime? lastActiveDate;
  final int dailyMinutes;
  final List<MemoryCard> memoryCards;
  final List<ReviewHistoryEntry> history;

  int get recallAccuracy => totalChecksAttempted > 0
      ? ((totalChecksPassed / totalChecksAttempted) * 100).round()
      : 0;

  int get independentRate => totalSubmissions > 0
      ? ((independentCompletions / totalSubmissions) * 100).round()
      : 0;

  int get retentionRate {
    if (memoryCards.isEmpty) return 0;
    final avg =
        memoryCards.map((c) => c.lastScore).reduce((a, b) => a + b) /
        memoryCards.length;
    return (avg * 100).round();
  }

  int get level => 1 + (completedLessonIds.length + totalSubmissions) ~/ 3;

  double trackProgress(String category) {
    final total = LessonCatalog.all
        .where((l) => l.category == category)
        .length;
    if (total == 0) return 0;
    final done = LessonCatalog.all
        .where((l) => l.category == category && completedLessonIds.contains(l.id))
        .length;
    return done / total;
  }

  List<MemoryCard> get dueOrWeakCards => dueOrWeakCardsAt(DateTime.now());

  /// Returns due and weak cards ordered by earliest [nextReviewAt], then lowest [lastScore].
  List<MemoryCard> dueOrWeakCardsAt(DateTime now) {
    final due = memoryCards.where((c) => c.isWeakOrDueAt(now)).toList();
    due.sort((a, b) {
      final byDate = a.nextReviewAt.compareTo(b.nextReviewAt);
      if (byDate != 0) return byDate;
      return a.lastScore.compareTo(b.lastScore);
    });
    return due;
  }

  /// Returns review counts keyed by local calendar day for the last [days] days.
  Map<DateTime, int> activityByLocalDay(DateTime now, {int days = 84}) {
    final today = DateTime(now.year, now.month, now.day);
    final cutoff = today.subtract(Duration(days: days - 1));
    final counts = <DateTime, int>{};
    for (final entry in history) {
      final local = entry.timestamp.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      if (day.isBefore(cutoff) || day.isAfter(today)) continue;
      counts[day] = (counts[day] ?? 0) + 1;
    }
    return counts;
  }

  /// Aggregates accuracy across all recorded history grouped by topic.
  List<TopicAccuracy> accuracyByTopic() {
    final byTopic =
        <String, ({String title, int passed, int total, int attempts})>{};

    for (final entry in history) {
      final prev = byTopic[entry.topicId];
      if (prev == null) {
        byTopic[entry.topicId] = (
          title: entry.title.isNotEmpty ? entry.title : entry.topicId,
          passed: entry.passed,
          total: entry.total,
          attempts: 1,
        );
      } else {
        byTopic[entry.topicId] = (
          title: prev.title,
          passed: prev.passed + entry.passed,
          total: prev.total + entry.total,
          attempts: prev.attempts + 1,
        );
      }
    }

    // Include legacy memory cards that predate history entries.
    for (final card in memoryCards) {
      if (!byTopic.containsKey(card.topicId)) {
        byTopic[card.topicId] = (
          title: card.title,
          passed: (card.lastScore * 100).round(),
          total: 100,
          attempts: 1,
        );
      }
    }

    final list = byTopic.entries
        .map(
          (e) => TopicAccuracy(
            topicId: e.key,
            title: e.value.title,
            passed: e.value.passed,
            total: e.value.total,
            attempts: e.value.attempts,
          ),
        )
        .toList();
    list.sort((a, b) => b.accuracyPercent.compareTo(a.accuracyPercent));
    return list;
  }

  /// Returns up to [limit] topics with the lowest accuracy.
  List<TopicAccuracy> weakestConcepts({int limit = 5}) {
    final topics = accuracyByTopic()
      ..sort((a, b) => a.accuracyPercent.compareTo(b.accuracyPercent));
    return topics.take(limit).toList();
  }

  UserProgress copyWith({
    List<String>? completedLessonIds,
    int? totalSubmissions,
    int? totalChecksPassed,
    int? totalChecksAttempted,
    int? independentCompletions,
    int? totalHintsUsed,
    int? streakDays,
    DateTime? lastActiveDate,
    int? dailyMinutes,
    List<MemoryCard>? memoryCards,
    List<ReviewHistoryEntry>? history,
  }) {
    return UserProgress(
      completedLessonIds: completedLessonIds ?? this.completedLessonIds,
      totalSubmissions: totalSubmissions ?? this.totalSubmissions,
      totalChecksPassed: totalChecksPassed ?? this.totalChecksPassed,
      totalChecksAttempted: totalChecksAttempted ?? this.totalChecksAttempted,
      independentCompletions:
          independentCompletions ?? this.independentCompletions,
      totalHintsUsed: totalHintsUsed ?? this.totalHintsUsed,
      streakDays: streakDays ?? this.streakDays,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      dailyMinutes: dailyMinutes ?? this.dailyMinutes,
      memoryCards: memoryCards ?? this.memoryCards,
      history: history ?? this.history,
    );
  }

  /// Resets [dailyMinutes] on a new local day and [streakDays] after a missed day.
  UserProgress normalizeForDate(DateTime now) {
    final last = lastActiveDate;
    if (last == null) return this;
    final diff = _localDayDifference(last, now);
    if (diff <= 0) return this;
    return copyWith(
      streakDays: diff > 1 ? 0 : streakDays,
      dailyMinutes: 0,
    );
  }

  /// Updates [streakDays], [dailyMinutes], and [lastActiveDate] for activity at [now].
  UserProgress recordActivityAt(DateTime now, {int activeMinutes = 0}) {
    final last = lastActiveDate;
    final minutesToAdd = activeMinutes > 0 ? activeMinutes : 0;
    if (last == null) {
      return copyWith(
        streakDays: 1,
        dailyMinutes: dailyMinutes + minutesToAdd,
        lastActiveDate: now,
      );
    }
    final diff = _localDayDifference(last, now);
    if (diff == 0) {
      return copyWith(
        streakDays: streakDays > 0 ? streakDays : 1,
        dailyMinutes: dailyMinutes + minutesToAdd,
        lastActiveDate: now,
      );
    }
    if (diff == 1) {
      return copyWith(
        streakDays: streakDays + 1,
        dailyMinutes: minutesToAdd,
        lastActiveDate: now,
      );
    }
    if (diff > 1) {
      return copyWith(
        streakDays: 1,
        dailyMinutes: minutesToAdd,
        lastActiveDate: now,
      );
    }
    // Clock moved backwards: preserve existing streak without moving lastActiveDate back.
    return copyWith(
      streakDays: streakDays > 0 ? streakDays : 1,
      dailyMinutes: dailyMinutes + minutesToAdd,
    );
  }

  Map<String, dynamic> toJson() => {
    'completedLessonIds': completedLessonIds,
    'totalSubmissions': totalSubmissions,
    'totalChecksPassed': totalChecksPassed,
    'totalChecksAttempted': totalChecksAttempted,
    'independentCompletions': independentCompletions,
    'totalHintsUsed': totalHintsUsed,
    'streakDays': streakDays,
    'lastActiveDate': lastActiveDate?.toIso8601String(),
    'dailyMinutes': dailyMinutes,
    'memoryCards': memoryCards.map((c) => c.toJson()).toList(),
    'history': history.map((h) => h.toJson()).toList(),
  };

  factory UserProgress.fromJson(Map<String, dynamic> json) {
    final rawLastActive = json['lastActiveDate'] as String?;
    return UserProgress(
      completedLessonIds: (json['completedLessonIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      totalSubmissions: (json['totalSubmissions'] as int?) ?? 0,
      totalChecksPassed: (json['totalChecksPassed'] as int?) ?? 0,
      totalChecksAttempted: (json['totalChecksAttempted'] as int?) ?? 0,
      independentCompletions: (json['independentCompletions'] as int?) ?? 0,
      totalHintsUsed: (json['totalHintsUsed'] as int?) ?? 0,
      streakDays: (json['streakDays'] as int?) ?? 0,
      lastActiveDate: rawLastActive != null
          ? DateTime.tryParse(rawLastActive)
          : null,
      dailyMinutes: (json['dailyMinutes'] as int?) ?? 0,
      memoryCards: (json['memoryCards'] as List<dynamic>?)
              ?.map((e) => MemoryCard.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      history: (json['history'] as List<dynamic>?)
              ?.map(
                (e) => ReviewHistoryEntry.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );
  }
}

abstract class ProgressStorage {
  Future<UserProgress> load();
  Future<void> save(UserProgress progress);
}

class FileProgressStorage implements ProgressStorage {
  const FileProgressStorage();

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}${Platform.pathSeparator}progress.json');
  }

  @override
  Future<UserProgress> load() async {
    try {
      final f = await _file();
      if (!await f.exists()) return const UserProgress();
      final raw = await f.readAsString();
      return UserProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const UserProgress();
    }
  }

  @override
  Future<void> save(UserProgress progress) async {
    final f = await _file();
    await f.writeAsString(jsonEncode(progress.toJson()));
  }
}

DateTime _localDayAsUtc(DateTime dt) {
  final local = dt.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}

int _localDayDifference(DateTime from, DateTime to) {
  return _localDayAsUtc(to).difference(_localDayAsUtc(from)).inDays;
}

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final progressStorageProvider = Provider<ProgressStorage>((ref) {
  return const FileProgressStorage();
});

final progressProvider =
    AsyncNotifierProvider<ProgressNotifier, UserProgress>(
      ProgressNotifier.new,
    );

class ProgressNotifier extends AsyncNotifier<UserProgress> {
  int _pendingActiveSeconds = 0;
  DateTime? _pendingActiveDate;

  @override
  Future<UserProgress> build() async {
    _pendingActiveSeconds = 0;
    _pendingActiveDate = null;
    final loaded = await ref.read(progressStorageProvider).load();
    final now = ref.read(clockProvider)();
    final normalized = loaded.normalizeForDate(now);
    if (normalized.streakDays != loaded.streakDays ||
        normalized.dailyMinutes != loaded.dailyMinutes) {
      await ref.read(progressStorageProvider).save(normalized);
    }
    return normalized;
  }

  /// Accumulates active foreground time and adds whole minutes to [UserProgress.dailyMinutes].
  Future<void> recordActiveTime(Duration elapsed) async {
    if (elapsed <= Duration.zero || !ref.mounted) return;
    final now = ref.read(clockProvider)();
    if (_pendingActiveDate != null &&
        _localDayDifference(_pendingActiveDate!, now) > 0) {
      _pendingActiveSeconds = 0;
    }
    _pendingActiveDate = now;
    _pendingActiveSeconds += elapsed.inSeconds;

    final wholeMinutes = _pendingActiveSeconds ~/ 60;
    _pendingActiveSeconds %= 60;
    if (wholeMinutes <= 0) return;

    final current = (state.value ?? const UserProgress()).normalizeForDate(now);
    final next = current.recordActivityAt(now, activeMinutes: wholeMinutes);
    if (!ref.mounted) return;
    state = AsyncData(next);
    await ref.read(progressStorageProvider).save(next);
  }

  Future<void> completeLesson(String lessonId) async {
    final current = state.value ?? const UserProgress();
    if (current.completedLessonIds.contains(lessonId)) return;
    final now = ref.read(clockProvider)();
    final next = current
        .copyWith(
          completedLessonIds: [...current.completedLessonIds, lessonId],
        )
        .recordActivityAt(now);
    state = AsyncData(next);
    await ref.read(progressStorageProvider).save(next);
  }

  Future<void> recordRecall({
    required String topicId,
    required String title,
    required int passed,
    required int total,
    int hintsUsed = 0,
  }) async {
    final current = state.value ?? const UserProgress();
    final now = ref.read(clockProvider)();
    final score = total > 0 ? passed / total : 0.0;
    final isIndependent = score >= 0.8 && hintsUsed == 0;

    final cards = [...current.memoryCards];
    final idx = cards.indexWhere((c) => c.topicId == topicId);
    final prevInterval = idx >= 0 ? cards[idx].intervalDays : 1;
    final prevEase = idx >= 0 ? cards[idx].easeFactor : 2.5;
    final nextInterval =
        score < 0.8 ? 1 : (prevInterval * prevEase).round().clamp(1, 30);
    final nextEase = (prevEase + (score >= 0.8 ? 0.1 : -0.2)).clamp(1.3, 3.0);

    final updatedCard = MemoryCard(
      topicId: topicId,
      title: title,
      intervalDays: nextInterval,
      easeFactor: nextEase,
      nextReviewAt: now.add(Duration(days: nextInterval)),
      lastScore: score,
    );
    if (idx >= 0) {
      cards[idx] = updatedCard;
    } else {
      cards.add(updatedCard);
    }

    final nextHistory = [
      ReviewHistoryEntry(
        topicId: topicId,
        title: title,
        passed: passed,
        total: total,
        timestamp: now,
      ),
      ...current.history,
    ].take(UserProgress.maxHistoryEntries).toList();

    final next = current
        .copyWith(
          totalSubmissions: current.totalSubmissions + 1,
          totalChecksPassed: current.totalChecksPassed + passed,
          totalChecksAttempted: current.totalChecksAttempted + total,
          independentCompletions:
              current.independentCompletions + (isIndependent ? 1 : 0),
          totalHintsUsed: current.totalHintsUsed + hintsUsed,
          memoryCards: cards,
          history: nextHistory,
        )
        .recordActivityAt(now);

    state = AsyncData(next);
    await ref.read(progressStorageProvider).save(next);

    // Best-effort sync with backend when signed in.
    final auth = ref.read(authProvider).value;
    if (auth != null && auth.isSignedIn && auth.token != null) {
      try {
        await ref.read(apiClientProvider).request(
          method: 'POST',
          baseUrl: auth.baseUrl,
          path: '/recall/submit',
          token: auth.token,
          body: {
            'topicId': topicId,
            'passed': passed,
            'total': total,
            'hintsUsed': hintsUsed,
          },
        );
      } catch (_) {}
    }
  }
}
