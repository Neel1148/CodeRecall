/**
 * Helper utilities to construct and validate CodeRecall Academy courses,
 * modules, lessons, exercises, and quizzes without empty placeholders.
 */

export function makeLesson({
  id,
  title,
  difficulty = 'beginner',
  estimatedMinutes = 12,
  objectives,
  simpleExplanation,
  detailedExplanation,
  syntaxExplanation,
  codeExamples,
  lineByLineExplanation,
  expectedOutput,
  commonMistakes,
  practicalExamples,
  exercises,
  quiz,
  summary,
  nextLessonRecommendation,
}) {
  if (!id || !title || !simpleExplanation || !detailedExplanation) {
    throw new Error(`Invalid lesson definition: ${id || title}`);
  }
  return {
    id,
    title,
    difficulty,
    estimatedMinutes,
    objectives,
    simpleExplanation,
    detailedExplanation,
    syntaxExplanation,
    codeExamples,
    lineByLineExplanation,
    expectedOutput,
    commonMistakes,
    practicalExamples,
    exercises,
    quiz,
    summary,
    nextLessonRecommendation,
  };
}

export function makeQuizQuestion({
  id,
  question,
  options,
  correctIndex,
  explanation,
}) {
  if (!Array.isArray(options) || options.length !== 4) {
    throw new Error(`Quiz question ${id} must have exactly 4 options`);
  }
  return {
    id,
    question,
    options,
    correctIndex,
    explanation,
  };
}

export function finalizeCourse(course) {
  const allLessons = [];
  for (const mod of course.modules) {
    for (const lesson of mod.lessons) {
      allLessons.push({ mod, lesson });
    }
  }

  for (let i = 0; i < allLessons.length; i++) {
    const { mod, lesson } = allLessons[i];
    lesson.courseId = course.id;
    lesson.moduleId = mod.id;
    lesson.orderIndex = i + 1;
    lesson.prerequisiteLessonId = i > 0 ? allLessons[i - 1].lesson.id : null;
    lesson.nextLessonId =
      i < allLessons.length - 1 ? allLessons[i + 1].lesson.id : null;
    if (!lesson.nextLessonRecommendation) {
      lesson.nextLessonRecommendation =
        i < allLessons.length - 1
          ? `Continue to "${allLessons[i + 1].lesson.title}" to build on what you just learned.`
          : `You have reached the final lesson of ${course.title}! Put everything together in the capstone project.`;
    }
  }

  const totalMinutes = allLessons.reduce(
    (sum, item) => sum + (item.lesson.estimatedMinutes || 12),
    0
  );

  return {
    ...course,
    totalModules: course.modules.length,
    totalLessons: allLessons.length,
    estimatedHours: Math.max(1, Math.round(totalMinutes / 60)),
  };
}
