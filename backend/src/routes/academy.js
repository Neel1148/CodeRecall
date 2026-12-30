import express from 'express';
import {
  ACADEMY_COURSES,
  BADGE_DEFINITIONS,
  getCourseById,
  getExerciseById,
  getLessonById,
  getLessonsForModule,
  getModulesForCourse,
  getQuizById,
  getQuizForLesson,
  listCourses,
} from '../data/academy/index.js';
import { requireAuth } from '../middleware/auth.js';

function computeBadges({ completedLessonIds, quizResults, streakDays, certificates }) {
  const earned = [];
  if (completedLessonIds.length >= 1) earned.push('first-lesson');
  if (completedLessonIds.length >= 5) earned.push('five-lessons');
  if (quizResults.some((q) => q.total > 0 && q.score === q.total)) earned.push('quiz-ace');
  if (streakDays >= 3) earned.push('streak-3');
  if (certificates.length >= 1) earned.push('course-grad');

  return BADGE_DEFINITIONS.map((b) => ({
    ...b,
    earned: earned.includes(b.id),
  }));
}

function buildFallbackUserStore() {
  const enrollments = new Map();
  const completedLessons = new Map();
  const quizResults = new Map();
  const certificates = new Map();

  const ensureSet = (map, uid) => {
    if (!map.has(uid)) map.set(uid, new Map());
    return map.get(uid);
  };

  return {
    async enrollInCourse(userId, courseId) {
      const uid = String(userId);
      const userEnrollments = ensureSet(enrollments, uid);
      if (!userEnrollments.has(courseId)) {
        userEnrollments.set(courseId, {
          courseId,
          enrolledAt: new Date().toISOString(),
          completedAt: null,
          progressPercent: 0,
        });
      }
      return userEnrollments.get(courseId);
    },

    async completeLesson(userId, lessonId, { xpEarned = 50, completedAt } = {}) {
      const uid = String(userId);
      const lesson = getLessonById(lessonId);
      if (!lesson) return null;

      await this.enrollInCourse(uid, lesson.courseId);
      const userLessons = ensureSet(completedLessons, uid);
      if (!userLessons.has(lessonId)) {
        userLessons.set(lessonId, {
          lessonId,
          courseId: lesson.courseId,
          xpEarned,
          completedAt: completedAt || new Date().toISOString(),
        });
      }

      const course = getCourseById(lesson.courseId);
      const courseLessonsDone = [...userLessons.values()].filter(
        (l) => l.courseId === lesson.courseId
      ).length;
      const pct = course?.totalLessons
        ? Math.round((courseLessonsDone / course.totalLessons) * 100)
        : 0;

      const userEnrollments = ensureSet(enrollments, uid);
      const enr = userEnrollments.get(lesson.courseId);
      if (enr) {
        enr.progressPercent = pct;
        if (pct >= 100 && !enr.completedAt) {
          enr.completedAt = new Date().toISOString();
          const userCerts = ensureSet(certificates, uid);
          if (!userCerts.has(lesson.courseId)) {
            userCerts.set(lesson.courseId, {
              courseId: lesson.courseId,
              courseTitle: course.title,
              certificateCode: `CR-${lesson.courseId.toUpperCase()}-${uid.slice(-4)}`,
              issuedAt: new Date().toISOString(),
            });
          }
        }
      }

      return this.getUserAcademyProgress(uid);
    },

    async submitQuizResult(userId, quizId, { lessonId, courseId, answers, score, total, passed }) {
      const uid = String(userId);
      if (!quizResults.has(uid)) quizResults.set(uid, []);
      const list = quizResults.get(uid);
      const entry = {
        quizId,
        lessonId,
        courseId,
        answers,
        score,
        total,
        passed,
        submittedAt: new Date().toISOString(),
      };
      list.unshift(entry);
      return entry;
    },

    async getUserAcademyProgress(userId) {
      const uid = String(userId);
      const userEnrollments = [...(enrollments.get(uid)?.values() || [])];
      const userLessons = [...(completedLessons.get(uid)?.values() || [])];
      const userQuizzes = quizResults.get(uid) || [];
      const userCerts = [...(certificates.get(uid)?.values() || [])];
      const completedLessonIds = userLessons.map((l) => l.lessonId);
      const totalXp =
        userLessons.reduce((s, l) => s + (l.xpEarned || 50), 0) +
        userQuizzes.filter((q) => q.passed).length * 25;
      const streakDays = completedLessonIds.length > 0 ? 1 : 0;

      return {
        enrollments: userEnrollments,
        completedLessonIds,
        quizResults: userQuizzes,
        certificates: userCerts,
        totalXp,
        streakDays,
        badges: computeBadges({
          completedLessonIds,
          quizResults: userQuizzes,
          streakDays,
          certificates: userCerts,
        }),
      };
    },
  };
}

export function createAcademyRouter(store) {
  const router = express.Router();
  const fallbackStore = buildFallbackUserStore();

  const useStoreMethod = (name) =>
    typeof store?.[name] === 'function'
      ? store[name].bind(store)
      : fallbackStore[name].bind(fallbackStore);

  // Public catalog endpoints
  router.get('/courses', (req, res) => {
    const courses = listCourses({
      language: req.query.language,
      difficulty: req.query.difficulty,
      search: req.query.search,
    });
    res.json({ courses });
  });

  router.get('/courses/:id', (req, res) => {
    const course = getCourseById(req.params.id);
    if (!course) {
      return res.status(404).json({ error: 'Course not found' });
    }
    return res.json({ course });
  });

  router.get('/courses/:id/modules', (req, res) => {
    const modules = getModulesForCourse(req.params.id);
    if (!modules) {
      return res.status(404).json({ error: 'Course not found' });
    }
    return res.json({ modules });
  });

  router.get('/modules/:id/lessons', (req, res) => {
    const lessons = getLessonsForModule(req.params.id);
    if (!lessons) {
      return res.status(404).json({ error: 'Module not found' });
    }
    return res.json({ lessons });
  });

  router.get('/lessons/:id', (req, res) => {
    const lesson = getLessonById(req.params.id);
    if (!lesson) {
      return res.status(404).json({ error: 'Lesson not found' });
    }
    return res.json({ lesson });
  });

  router.get('/lessons/:id/quiz', (req, res) => {
    const quiz = getQuizForLesson(req.params.id);
    if (!quiz) {
      return res.status(404).json({ error: 'Quiz not found for lesson' });
    }
    return res.json({ quiz });
  });

  // Authenticated user endpoints
  router.post('/courses/:id/enroll', requireAuth, async (req, res) => {
    const course = getCourseById(req.params.id);
    if (!course) {
      return res.status(404).json({ error: 'Course not found' });
    }
    const enrollment = await useStoreMethod('enrollInCourse')(req.user.id, course.id);
    return res.status(201).json({ enrollment });
  });

  router.get('/user/courses', requireAuth, async (req, res) => {
    const progress = await useStoreMethod('getUserAcademyProgress')(req.user.id);
    const enrolledMap = new Map(
      (progress.enrollments || []).map((e) => [e.courseId, e])
    );
    const courses = ACADEMY_COURSES.filter((c) => enrolledMap.has(c.id)).map(
      ({ modules, ...summary }) => ({
        ...summary,
        enrollment: enrolledMap.get(summary.id),
      })
    );
    return res.json({ courses });
  });

  router.get('/user/progress', requireAuth, async (req, res) => {
    const progress = await useStoreMethod('getUserAcademyProgress')(req.user.id);
    return res.json(progress);
  });

  router.post('/lessons/:id/complete', requireAuth, async (req, res) => {
    const lesson = getLessonById(req.params.id);
    if (!lesson) {
      return res.status(404).json({ error: 'Lesson not found' });
    }
    const progress = await useStoreMethod('completeLesson')(req.user.id, lesson.id, {
      xpEarned: 50,
      completedAt: req.body?.completedAt,
    });
    return res.status(201).json({ ok: true, progress });
  });

  router.post('/quizzes/:id/submit', requireAuth, async (req, res) => {
    const quiz = getQuizById(req.params.id);
    if (!quiz) {
      return res.status(404).json({ error: 'Quiz not found' });
    }

    const answers = Array.isArray(req.body?.answers)
      ? req.body.answers.map((a) => Number(a))
      : [];
    const total = quiz.questions.length;
    let score = 0;
    const review = quiz.questions.map((q, idx) => {
      const selected = answers[idx] ?? -1;
      const correct = selected === q.correctIndex;
      if (correct) score += 1;
      return {
        questionId: q.id,
        selectedIndex: selected,
        correctIndex: q.correctIndex,
        correct,
        explanation: q.explanation,
      };
    });

    const percent = total > 0 ? Math.round((score / total) * 100) : 0;
    const passed = percent >= (quiz.passingScore || 70);

    const result = await useStoreMethod('submitQuizResult')(req.user.id, quiz.id, {
      lessonId: quiz.lessonId,
      courseId: quiz.courseId,
      answers,
      score,
      total,
      passed,
    });

    return res.status(201).json({
      result: {
        ...result,
        percent,
        review,
      },
    });
  });

  router.post('/progress/sync', requireAuth, async (req, res) => {
    const completedLessons = Array.isArray(req.body?.completedLessons)
      ? req.body.completedLessons
      : [];
    const quizSubmissions = Array.isArray(req.body?.quizSubmissions)
      ? req.body.quizSubmissions
      : [];
    const courseIds = Array.isArray(req.body?.enrolledCourseIds)
      ? req.body.enrolledCourseIds
      : [];

    for (const cid of courseIds) {
      if (getCourseById(cid)) {
        await useStoreMethod('enrollInCourse')(req.user.id, cid);
      }
    }
    for (const item of completedLessons) {
      const lid = typeof item === 'string' ? item : item?.lessonId;
      if (lid && getLessonById(lid)) {
        await useStoreMethod('completeLesson')(req.user.id, lid, {
          xpEarned: 50,
          completedAt: item?.completedAt,
        });
      }
    }
    for (const sub of quizSubmissions) {
      const quiz = sub?.quizId ? getQuizById(sub.quizId) : null;
      if (quiz) {
        const answers = Array.isArray(sub.answers) ? sub.answers.map(Number) : [];
        let score = 0;
        quiz.questions.forEach((q, idx) => {
          if (answers[idx] === q.correctIndex) score += 1;
        });
        const total = quiz.questions.length;
        const passed = total > 0 && Math.round((score / total) * 100) >= (quiz.passingScore || 70);
        await useStoreMethod('submitQuizResult')(req.user.id, quiz.id, {
          lessonId: quiz.lessonId,
          courseId: quiz.courseId,
          answers,
          score,
          total,
          passed,
        });
      }
    }

    const progress = await useStoreMethod('getUserAcademyProgress')(req.user.id);
    return res.json({ ok: true, syncedLessons: completedLessons.length, progress });
  });

  router.post('/exercises/:id/check', requireAuth, async (req, res) => {
    const exercise = getExerciseById(req.params.id);
    if (!exercise) {
      return res.status(404).json({ error: 'Exercise not found' });
    }
    const code = String(req.body?.code || '');
    if (!code.trim()) {
      return res.status(400).json({ error: 'Code is required' });
    }

    const rules = exercise.validationRules || {};
    const lower = code.toLowerCase();
    const missing = [];

    for (const tag of rules.requiredTags || []) {
      if (!lower.includes(`<${tag.toLowerCase()}`)) {
        missing.push(`Missing <${tag}> tag`);
      }
    }
    for (const kw of rules.requiredKeywords || []) {
      if (!lower.includes(kw.toLowerCase())) {
        missing.push(`Expected "${kw}" in your solution`);
      }
    }

    let execution = null;
    if (
      typeof store?.createExecutionJob === 'function' &&
      ['dart', 'node', 'express', 'mongodb'].includes(exercise.language)
    ) {
      try {
        execution = await store.createExecutionJob(req.user.id, {
          language: exercise.language,
          code,
        });
      } catch {
        execution = null;
      }
    }

    return res.json({
      passed: missing.length === 0 && (execution ? execution.exitCode === 0 : true),
      feedback: missing.length === 0 ? ['All checks passed!'] : missing,
      execution,
    });
  });

  return router;
}
