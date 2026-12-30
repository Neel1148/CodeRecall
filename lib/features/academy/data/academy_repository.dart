import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/network/api_client.dart';
import '../models/academy_models.dart';

class PendingQuizSubmission {
  const PendingQuizSubmission({
    required this.quizId,
    required this.lessonId,
    required this.courseId,
    required this.answers,
  });

  final String quizId;
  final String lessonId;
  final String courseId;
  final List<int> answers;

  Map<String, dynamic> toJson() => {
    'quizId': quizId,
    'lessonId': lessonId,
    'courseId': courseId,
    'answers': answers,
  };

  factory PendingQuizSubmission.fromJson(Map<String, dynamic> json) {
    return PendingQuizSubmission(
      quizId: (json['quizId'] as String?) ?? '',
      lessonId: (json['lessonId'] as String?) ?? '',
      courseId: (json['courseId'] as String?) ?? '',
      answers: ((json['answers'] as List<dynamic>?) ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
    );
  }
}

class AcademyLocalData {
  const AcademyLocalData({
    this.enrolledCourseIds = const [],
    this.completedLessonIds = const [],
    this.quizResults = const [],
    this.certificates = const [],
    this.downloadedLessonIds = const [],
    this.pendingLessonIds = const [],
    this.pendingQuizzes = const [],
    this.totalXp = 0,
    this.streakDays = 0,
    this.lastActiveDate,
  });

  final List<String> enrolledCourseIds;
  final List<String> completedLessonIds;
  final List<QuizResultRecord> quizResults;
  final List<AcademyCertificate> certificates;
  final List<String> downloadedLessonIds;
  final List<String> pendingLessonIds;
  final List<PendingQuizSubmission> pendingQuizzes;
  final int totalXp;
  final int streakDays;
  final String? lastActiveDate;

  int get level => (totalXp ~/ 200) + 1;

  AcademyLocalData copyWith({
    List<String>? enrolledCourseIds,
    List<String>? completedLessonIds,
    List<QuizResultRecord>? quizResults,
    List<AcademyCertificate>? certificates,
    List<String>? downloadedLessonIds,
    List<String>? pendingLessonIds,
    List<PendingQuizSubmission>? pendingQuizzes,
    int? totalXp,
    int? streakDays,
    String? lastActiveDate,
  }) {
    return AcademyLocalData(
      enrolledCourseIds: enrolledCourseIds ?? this.enrolledCourseIds,
      completedLessonIds: completedLessonIds ?? this.completedLessonIds,
      quizResults: quizResults ?? this.quizResults,
      certificates: certificates ?? this.certificates,
      downloadedLessonIds: downloadedLessonIds ?? this.downloadedLessonIds,
      pendingLessonIds: pendingLessonIds ?? this.pendingLessonIds,
      pendingQuizzes: pendingQuizzes ?? this.pendingQuizzes,
      totalXp: totalXp ?? this.totalXp,
      streakDays: streakDays ?? this.streakDays,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
    );
  }

  Map<String, dynamic> toJson() => {
    'enrolledCourseIds': enrolledCourseIds,
    'completedLessonIds': completedLessonIds,
    'quizResults': quizResults.map((q) => q.toJson()).toList(),
    'certificates': certificates.map((c) => c.toJson()).toList(),
    'downloadedLessonIds': downloadedLessonIds,
    'pendingLessonIds': pendingLessonIds,
    'pendingQuizzes': pendingQuizzes.map((q) => q.toJson()).toList(),
    'totalXp': totalXp,
    'streakDays': streakDays,
    'lastActiveDate': lastActiveDate,
  };

  factory AcademyLocalData.fromJson(Map<String, dynamic> json) {
    return AcademyLocalData(
      enrolledCourseIds:
          ((json['enrolledCourseIds'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString())
              .toSet()
              .toList(),
      completedLessonIds:
          ((json['completedLessonIds'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString())
              .toSet()
              .toList(),
      quizResults: ((json['quizResults'] as List<dynamic>?) ?? const [])
          .map((e) => QuizResultRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      certificates: ((json['certificates'] as List<dynamic>?) ?? const [])
          .map((e) => AcademyCertificate.fromJson(e as Map<String, dynamic>))
          .toList(),
      downloadedLessonIds:
          ((json['downloadedLessonIds'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString())
              .toSet()
              .toList(),
      pendingLessonIds:
          ((json['pendingLessonIds'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString())
              .toSet()
              .toList(),
      pendingQuizzes: ((json['pendingQuizzes'] as List<dynamic>?) ?? const [])
          .map(
            (e) => PendingQuizSubmission.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      totalXp: (json['totalXp'] as int?) ?? 0,
      streakDays: (json['streakDays'] as int?) ?? 0,
      lastActiveDate: json['lastActiveDate'] as String?,
    );
  }
}

abstract class AcademyStorage {
  Future<AcademyLocalData> loadProgress();
  Future<void> saveProgress(AcademyLocalData data);
  Future<void> saveOfflineLesson(AcademyLesson lesson);
  Future<AcademyLesson?> loadOfflineLesson(String lessonId);
  Future<void> removeOfflineLesson(String lessonId);
}

class FileAcademyStorage implements AcademyStorage {
  const FileAcademyStorage();

  Future<Directory> _baseDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/academy_offline');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  @override
  Future<AcademyLocalData> loadProgress() async {
    try {
      final dir = await _baseDir();
      final file = File('${dir.path}/academy_progress.json');
      if (!await file.exists()) return const AcademyLocalData();
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return const AcademyLocalData();
      return AcademyLocalData.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return const AcademyLocalData();
    }
  }

  @override
  Future<void> saveProgress(AcademyLocalData data) async {
    final dir = await _baseDir();
    final file = File('${dir.path}/academy_progress.json');
    await file.writeAsString(jsonEncode(data.toJson()));
  }

  @override
  Future<void> saveOfflineLesson(AcademyLesson lesson) async {
    final dir = await _baseDir();
    final file = File('${dir.path}/lesson_${lesson.id}.json');
    await file.writeAsString(jsonEncode(lesson.toJson()));
  }

  @override
  Future<AcademyLesson?> loadOfflineLesson(String lessonId) async {
    try {
      final dir = await _baseDir();
      final file = File('${dir.path}/lesson_$lessonId.json');
      if (!await file.exists()) return null;
      final raw = await file.readAsString();
      return AcademyLesson.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> removeOfflineLesson(String lessonId) async {
    try {
      final dir = await _baseDir();
      final file = File('${dir.path}/lesson_$lessonId.json');
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}

class AcademyRepository {
  AcademyRepository(this._api);

  final ApiClient _api;
  List<AcademyCourse>? _cachedCourses;

  Future<List<AcademyCourse>> loadAllCourses() async {
    if (_cachedCourses != null) return _cachedCourses!;
    final raw = await rootBundle.loadString(
      'assets/academy/courses_bundle.json',
    );
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = (decoded['courses'] as List<dynamic>? ?? const []);
    _cachedCourses = list
        .map((e) => AcademyCourse.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _cachedCourses!;
  }

  Future<Map<String, dynamic>> syncWithBackend({
    required String baseUrl,
    required String token,
    required AcademyLocalData local,
  }) async {
    return _api.request(
      method: 'POST',
      baseUrl: baseUrl,
      path: '/api/progress/sync',
      token: token,
      body: {
        'enrolledCourseIds': local.enrolledCourseIds,
        'completedLessons': local.pendingLessonIds,
        'quizSubmissions': local.pendingQuizzes.map((q) => q.toJson()).toList(),
      },
    );
  }
}
