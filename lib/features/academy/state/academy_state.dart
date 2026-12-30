import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/state/auth_state.dart';
import '../data/academy_repository.dart';
import '../models/academy_models.dart';

final academyStorageProvider = Provider<AcademyStorage>(
  (_) => const FileAcademyStorage(),
);

final academyRepositoryProvider = Provider<AcademyRepository>(
  (ref) => AcademyRepository(ref.read(apiClientProvider)),
);

final academyCoursesProvider = FutureProvider<List<AcademyCourse>>((ref) async {
  return ref.read(academyRepositoryProvider).loadAllCourses();
});

final academyProgressProvider =
    AsyncNotifierProvider<AcademyProgressNotifier, AcademyLocalData>(
      AcademyProgressNotifier.new,
    );

class AcademyProgressNotifier extends AsyncNotifier<AcademyLocalData> {
  @override
  Future<AcademyLocalData> build() async {
    return ref.read(academyStorageProvider).loadProgress();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _persist(AcademyLocalData next) async {
    state = AsyncData(next);
    await ref.read(academyStorageProvider).saveProgress(next);
  }

  Future<void> enrollInCourse(String courseId) async {
    final current = state.value ?? await future;
    if (current.enrolledCourseIds.contains(courseId)) return;
    final next = current.copyWith(
      enrolledCourseIds: [...current.enrolledCourseIds, courseId],
    );
    await _persist(next);
    await _trySync();
  }

  Future<void> completeLesson(AcademyLesson lesson) async {
    final current = state.value ?? await future;
    final enrolled = current.enrolledCourseIds.contains(lesson.courseId)
        ? current.enrolledCourseIds
        : [...current.enrolledCourseIds, lesson.courseId];

    final alreadyDone = current.completedLessonIds.contains(lesson.id);
    final completed = alreadyDone
        ? current.completedLessonIds
        : [...current.completedLessonIds, lesson.id];

    final pending = alreadyDone || current.pendingLessonIds.contains(lesson.id)
        ? current.pendingLessonIds
        : [...current.pendingLessonIds, lesson.id];

    final today = _todayKey();
    int streak = current.streakDays;
    if (current.lastActiveDate != today) {
      if (current.lastActiveDate == null) {
        streak = 1;
      } else {
        final prev = DateTime.tryParse(current.lastActiveDate!);
        final diff = prev != null ? DateTime.now().difference(prev).inDays : 99;
        streak = diff <= 1 ? streak + 1 : 1;
      }
    }

    final courses = await ref.read(academyCoursesProvider.future);
    final course = courses.where((c) => c.id == lesson.courseId).firstOrNull;
    var certs = current.certificates;
    if (course != null) {
      final courseLessonIds = course.allLessons.map((l) => l.id).toSet();
      final doneInCourse = completed.where(courseLessonIds.contains).length;
      if (doneInCourse >= course.totalLessons &&
          course.totalLessons > 0 &&
          !certs.any((c) => c.courseId == course.id)) {
        certs = [
          ...certs,
          AcademyCertificate(
            courseId: course.id,
            courseTitle: course.title,
            certificateCode: 'CR-${course.slug.toUpperCase()}-${completed.length}',
            issuedAt: DateTime.now(),
          ),
        ];
      }
    }

    final next = current.copyWith(
      enrolledCourseIds: enrolled,
      completedLessonIds: completed,
      pendingLessonIds: pending,
      certificates: certs,
      totalXp: alreadyDone ? current.totalXp : current.totalXp + 50,
      streakDays: streak,
      lastActiveDate: today,
    );
    await _persist(next);
    await _trySync();
  }

  Future<void> submitQuiz({
    required String quizId,
    required String lessonId,
    required String courseId,
    required List<int> answers,
    required int score,
    required int total,
    required bool passed,
  }) async {
    final current = state.value ?? await future;
    final record = QuizResultRecord(
      quizId: quizId,
      lessonId: lessonId,
      courseId: courseId,
      score: score,
      total: total,
      passed: passed,
      submittedAt: DateTime.now(),
    );

    final next = current.copyWith(
      quizResults: [record, ...current.quizResults],
      pendingQuizzes: [
        ...current.pendingQuizzes,
        PendingQuizSubmission(
          quizId: quizId,
          lessonId: lessonId,
          courseId: courseId,
          answers: answers,
        ),
      ],
      totalXp: current.totalXp + (passed ? 25 : 5),
    );
    await _persist(next);
    await _trySync();
  }

  Future<void> downloadLesson(AcademyLesson lesson) async {
    await ref.read(academyStorageProvider).saveOfflineLesson(lesson);
    final current = state.value ?? await future;
    if (current.downloadedLessonIds.contains(lesson.id)) return;
    await _persist(
      current.copyWith(
        downloadedLessonIds: [...current.downloadedLessonIds, lesson.id],
      ),
    );
  }

  Future<void> downloadModule(AcademyModule module) async {
    final storage = ref.read(academyStorageProvider);
    final current = state.value ?? await future;
    final nextDownloaded = {...current.downloadedLessonIds};
    for (final lesson in module.lessons) {
      await storage.saveOfflineLesson(lesson);
      nextDownloaded.add(lesson.id);
    }
    await _persist(
      current.copyWith(downloadedLessonIds: nextDownloaded.toList()),
    );
  }

  Future<void> removeDownload(String lessonId) async {
    await ref.read(academyStorageProvider).removeOfflineLesson(lessonId);
    final current = state.value ?? await future;
    await _persist(
      current.copyWith(
        downloadedLessonIds: current.downloadedLessonIds
            .where((id) => id != lessonId)
            .toList(),
      ),
    );
  }

  Future<bool> syncPendingProgress() async {
    final auth = ref.read(authProvider).value;
    if (auth == null || !auth.isSignedIn || auth.token == null) return false;
    final current = state.value ?? await future;
    try {
      await ref.read(academyRepositoryProvider).syncWithBackend(
            baseUrl: auth.baseUrl,
            token: auth.token!,
            local: current,
          );
      await _persist(
        current.copyWith(pendingLessonIds: const [], pendingQuizzes: const []),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _trySync() async {
    await syncPendingProgress();
  }

  List<AcademyBadge> computeBadges(AcademyLocalData data) {
    return [
      AcademyBadge(
        id: 'first-lesson',
        title: 'First Step',
        description: 'Complete your first academy lesson',
        icon: 'rocket',
        earned: data.completedLessonIds.isNotEmpty,
      ),
      AcademyBadge(
        id: 'five-lessons',
        title: 'Momentum Builder',
        description: 'Complete 5 academy lessons',
        icon: 'bolt',
        earned: data.completedLessonIds.length >= 5,
      ),
      AcademyBadge(
        id: 'quiz-ace',
        title: 'Quiz Ace',
        description: 'Score 100% on any lesson quiz',
        icon: 'verified',
        earned: data.quizResults.any((q) => q.total > 0 && q.score == q.total),
      ),
      AcademyBadge(
        id: 'streak-3',
        title: '3-Day Streak',
        description: 'Learn 3 days in a row',
        icon: 'flame',
        earned: data.streakDays >= 3,
      ),
      AcademyBadge(
        id: 'course-grad',
        title: 'Course Graduate',
        description: 'Complete 100% of any course',
        icon: 'trophy',
        earned: data.certificates.isNotEmpty,
      ),
    ];
  }
}
