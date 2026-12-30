import mongoose from 'mongoose';

const { Schema } = mongoose;

const courseSchema = new Schema({
  _id: { type: String, required: true },
  slug: { type: String, required: true, unique: true },
  title: { type: String, required: true },
  description: { type: String, required: true },
  language: { type: String, required: true, index: true },
  difficulty: { type: String, required: true, index: true },
  estimatedHours: { type: Number, default: 1 },
  iconKey: { type: String, default: 'code' },
  whatYouLearn: { type: [String], default: [] },
  prerequisites: { type: [String], default: [] },
  totalModules: { type: Number, default: 0 },
  totalLessons: { type: Number, default: 0 },
  isPopular: { type: Boolean, default: false },
});

const moduleSchema = new Schema({
  _id: { type: String, required: true },
  courseId: { type: String, ref: 'Course', required: true, index: true },
  sectionTitle: { type: String, default: null },
  title: { type: String, required: true },
  description: { type: String, default: '' },
  orderIndex: { type: Number, default: 0 },
  isProjectModule: { type: Boolean, default: false },
});

const lessonSchema = new Schema({
  _id: { type: String, required: true },
  moduleId: { type: String, ref: 'Module', required: true, index: true },
  courseId: { type: String, ref: 'Course', required: true, index: true },
  title: { type: String, required: true },
  difficulty: { type: String, default: 'beginner' },
  estimatedMinutes: { type: Number, default: 12 },
  orderIndex: { type: Number, default: 0 },
  prerequisiteLessonId: { type: String, default: null },
  nextLessonId: { type: String, default: null },
});

const lessonContentSchema = new Schema({
  lessonId: { type: String, ref: 'Lesson', required: true, unique: true },
  objectives: { type: [String], default: [] },
  simpleExplanation: { type: String, required: true },
  detailedExplanation: { type: String, required: true },
  syntaxExplanation: { type: String, default: '' },
  codeExamples: { type: [Schema.Types.Mixed], default: [] },
  lineByLineExplanation: { type: [Schema.Types.Mixed], default: [] },
  expectedOutput: { type: String, default: '' },
  commonMistakes: { type: [String], default: [] },
  practicalExamples: { type: [Schema.Types.Mixed], default: [] },
  summary: { type: String, default: '' },
  nextLessonRecommendation: { type: String, default: '' },
});

const exerciseSchema = new Schema({
  _id: { type: String, required: true },
  lessonId: { type: String, ref: 'Lesson', required: true, index: true },
  title: { type: String, required: true },
  description: { type: String, required: true },
  difficulty: { type: String, default: 'beginner' },
  language: { type: String, default: 'html' },
  starterCode: { type: String, default: '' },
  expectedOutput: { type: String, default: '' },
  hints: { type: [String], default: [] },
  solutionCode: { type: String, default: '' },
  solutionExplanation: { type: String, default: '' },
  validationRules: { type: Schema.Types.Mixed, default: {} },
});

const quizSchema = new Schema({
  _id: { type: String, required: true },
  lessonId: { type: String, ref: 'Lesson', required: true, index: true },
  title: { type: String, required: true },
  passingScore: { type: Number, default: 70 },
});

const quizQuestionSchema = new Schema({
  _id: { type: String, required: true },
  quizId: { type: String, ref: 'Quiz', required: true, index: true },
  question: { type: String, required: true },
  options: { type: [String], required: true },
  correctIndex: { type: Number, required: true },
  explanation: { type: String, default: '' },
  orderIndex: { type: Number, default: 0 },
});

const userEnrollmentSchema = new Schema({
  userId: { type: Schema.Types.ObjectId, ref: 'User', required: true },
  courseId: { type: String, required: true },
  enrolledAt: { type: Date, default: Date.now },
  completedAt: { type: Date, default: null },
  progressPercent: { type: Number, default: 0 },
});
userEnrollmentSchema.index({ userId: 1, courseId: 1 }, { unique: true });

const lessonProgressSchema = new Schema({
  userId: { type: Schema.Types.ObjectId, ref: 'User', required: true },
  lessonId: { type: String, required: true },
  courseId: { type: String, required: true },
  completed: { type: Boolean, default: true },
  xpEarned: { type: Number, default: 50 },
  completedAt: { type: Date, default: Date.now },
});
lessonProgressSchema.index({ userId: 1, lessonId: 1 }, { unique: true });

const quizResultSchema = new Schema({
  userId: { type: Schema.Types.ObjectId, ref: 'User', required: true, index: true },
  quizId: { type: String, required: true },
  lessonId: { type: String, required: true },
  courseId: { type: String, required: true },
  score: { type: Number, required: true },
  total: { type: Number, required: true },
  passed: { type: Boolean, required: true },
  answers: { type: [Number], default: [] },
  submittedAt: { type: Date, default: Date.now },
});

const certificateSchema = new Schema({
  userId: { type: Schema.Types.ObjectId, ref: 'User', required: true },
  courseId: { type: String, required: true },
  certificateCode: { type: String, required: true, unique: true },
  issuedAt: { type: Date, default: Date.now },
});
certificateSchema.index({ userId: 1, courseId: 1 }, { unique: true });

export const CourseModel = mongoose.model('Course', courseSchema);
export const ModuleModel = mongoose.model('Module', moduleSchema);
export const LessonModel = mongoose.model('Lesson', lessonSchema);
export const LessonContentModel = mongoose.model('LessonContent', lessonContentSchema);
export const ExerciseModel = mongoose.model('Exercise', exerciseSchema);
export const QuizModel = mongoose.model('Quiz', quizSchema);
export const QuizQuestionModel = mongoose.model('QuizQuestion', quizQuestionSchema);
export const UserEnrollmentModel = mongoose.model('UserEnrollment', userEnrollmentSchema);
export const LessonProgressModel = mongoose.model('LessonProgress', lessonProgressSchema);
export const QuizResultModel = mongoose.model('QuizResult', quizResultSchema);
export const CertificateModel = mongoose.model('Certificate', certificateSchema);
