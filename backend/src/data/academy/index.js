import { htmlCourse } from './htmlCourse.js';
import { cssCourse } from './cssCourse.js';
import { jsCourse } from './jsCourse.js';
import { mernCourse } from './mernCourse.js';
import { dartCourse } from './dartCourse.js';
import { flutterCourse } from './flutterCourse.js';

export const ACADEMY_COURSES = [
  htmlCourse,
  cssCourse,
  jsCourse,
  mernCourse,
  dartCourse,
  flutterCourse,
];

const courseById = new Map();
const moduleById = new Map();
const lessonById = new Map();
const exerciseById = new Map();
const quizById = new Map();

for (const course of ACADEMY_COURSES) {
  courseById.set(course.id, course);
  courseById.set(course.slug, course);
  for (const mod of course.modules) {
    moduleById.set(mod.id, { ...mod, courseId: course.id });
    for (const lesson of mod.lessons) {
      lessonById.set(lesson.id, {
        ...lesson,
        courseTitle: course.title,
        courseLanguage: course.language,
        moduleTitle: mod.title,
        sectionTitle: mod.sectionTitle || null,
      });
      for (const ex of lesson.exercises || []) {
        exerciseById.set(ex.id, { ...ex, lessonId: lesson.id, courseId: course.id });
      }
      if (lesson.quiz && lesson.quiz.length > 0) {
        const quizId = `quiz-${lesson.id}`;
        quizById.set(quizId, {
          id: quizId,
          lessonId: lesson.id,
          courseId: course.id,
          title: `${lesson.title} Quiz`,
          passingScore: 70,
          questions: lesson.quiz,
        });
      }
    }
  }
}

export function listCourses({ language, difficulty, search } = {}) {
  const q = (search || '').trim().toLowerCase();
  const lang = (language || '').trim().toLowerCase();
  const diff = (difficulty || '').trim().toLowerCase();

  return ACADEMY_COURSES.filter((c) => {
    if (lang && lang !== 'all' && c.language.toLowerCase() !== lang) return false;
    if (diff && diff !== 'all' && c.difficulty.toLowerCase() !== diff) return false;
    if (q) {
      const hay = `${c.title} ${c.description} ${c.language}`.toLowerCase();
      if (!hay.includes(q)) return false;
    }
    return true;
  }).map(({ modules, ...summary }) => summary);
}

export function getCourseById(id) {
  return courseById.get(id) || null;
}

export function getModulesForCourse(courseId) {
  const course = courseById.get(courseId);
  if (!course) return null;
  return course.modules.map((m) => ({
    id: m.id,
    courseId: course.id,
    sectionTitle: m.sectionTitle || null,
    title: m.title,
    description: m.description,
    isProjectModule: Boolean(m.isProjectModule),
    totalLessons: m.lessons.length,
    lessons: m.lessons.map((l) => ({
      id: l.id,
      title: l.title,
      difficulty: l.difficulty,
      estimatedMinutes: l.estimatedMinutes,
      orderIndex: l.orderIndex,
      prerequisiteLessonId: l.prerequisiteLessonId,
    })),
  }));
}

export function getLessonsForModule(moduleId) {
  const mod = moduleById.get(moduleId);
  if (!mod) return null;
  return mod.lessons;
}

export function getLessonById(lessonId) {
  return lessonById.get(lessonId) || null;
}

export function getQuizForLesson(lessonId) {
  return quizById.get(`quiz-${lessonId}`) || null;
}

export function getQuizById(quizId) {
  return quizById.get(quizId) || null;
}

export function getExerciseById(exerciseId) {
  return exerciseById.get(exerciseId) || null;
}

export const BADGE_DEFINITIONS = [
  { id: 'first-lesson', title: 'First Step', description: 'Complete your first academy lesson', icon: 'rocket' },
  { id: 'five-lessons', title: 'Momentum Builder', description: 'Complete 5 academy lessons', icon: 'bolt' },
  { id: 'quiz-ace', title: 'Quiz Ace', description: 'Score 100% on any lesson quiz', icon: 'verified' },
  { id: 'streak-3', title: '3-Day Streak', description: 'Learn 3 days in a row', icon: 'flame' },
  { id: 'course-grad', title: 'Course Graduate', description: 'Complete 100% of any course', icon: 'trophy' },
];
