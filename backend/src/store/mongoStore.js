import mongoose from 'mongoose';
import { User } from '../models/User.js';
import { Project } from '../models/Project.js';
import { ProjectFile } from '../models/ProjectFile.js';
import { Progress } from '../models/Progress.js';
import { AiSession } from '../models/AiSession.js';
import { ExecutionJob } from '../models/ExecutionJob.js';
import {
  CertificateModel,
  LessonProgressModel,
  QuizResultModel,
  UserEnrollmentModel,
} from '../models/Academy.js';
import { BADGE_DEFINITIONS, getCourseById, getLessonById } from '../data/academy/index.js';
import { runIsolatedJob } from '../workers/executionWorker.js';

export const mongoStore = {
  async findUserByEmail(email) {
    return User.findOne({ email: email.toLowerCase().trim() }).lean();
  },

  async findUserById(id) {
    return User.findById(id).lean();
  },

  async createUser({ email, passwordHash, name }) {
    const user = await User.create({ email, passwordHash, name });
    return user.toObject();
  },

  async updateOnboarding(userId, onboarding) {
    return User.findByIdAndUpdate(
      userId,
      { $set: { onboarding } },
      { new: true }
    ).lean();
  },

  async listProjects(userId) {
    const projects = await Project.find({ userId, deletedAt: null })
      .sort({ updatedAt: -1 })
      .lean();
    const projectIds = projects.map((p) => p._id);
    const files = await ProjectFile.find({
      projectId: { $in: projectIds },
      userId,
    }).lean();

    const filesByProject = new Map();
    for (const f of files) {
      const key = String(f.projectId);
      if (!filesByProject.has(key)) filesByProject.set(key, []);
      filesByProject.get(key).push({ path: f.path, content: f.content });
    }

    return projects.map((p) => ({
      id: String(p._id),
      clientId: p.clientId || null,
      name: p.name,
      updatedAt: p.updatedAt,
      files: filesByProject.get(String(p._id)) || [],
    }));
  },

  async listDeletedProjects(userId) {
    const projects = await Project.find({
      userId,
      deletedAt: { $ne: null },
    }).lean();
    return projects.map((p) => ({
      id: String(p._id),
      clientId: p.clientId || null,
      deletedAt: p.deletedAt,
    }));
  },

  async createProject(userId, { name, clientId, files, updatedAt }) {
    let project = null;
    if (clientId) {
      project = await Project.findOne({ userId, clientId });
    }

    if (project) {
      const serverDeletedAt = project.deletedAt
        ? new Date(project.deletedAt).getTime()
        : null;
      const clientTime = updatedAt ? new Date(updatedAt).getTime() : null;

      if (serverDeletedAt !== null) {
        if (clientTime !== null && clientTime > serverDeletedAt) {
          project.deletedAt = null;
        } else {
          return {
            id: String(project._id),
            clientId: project.clientId || null,
            name: project.name,
            updatedAt: project.updatedAt,
            deletedAt: project.deletedAt,
            files: [],
          };
        }
      } else {
        const serverTime = new Date(project.updatedAt).getTime();
        if (clientTime !== null && clientTime <= serverTime) {
          const savedFiles = await ProjectFile.find({
            projectId: project._id,
            userId,
          }).lean();
          return {
            id: String(project._id),
            clientId: project.clientId || null,
            name: project.name,
            updatedAt: project.updatedAt,
            files: savedFiles.map((f) => ({ path: f.path, content: f.content })),
          };
        }
      }

      if (name) {
        project.name = name;
      }
      project.updatedAt = updatedAt || new Date();
      await project.save({ timestamps: false });
    } else {
      const effectiveUpdatedAt = updatedAt || new Date();
      project = new Project({
        userId,
        clientId,
        name,
        createdAt: effectiveUpdatedAt,
        updatedAt: effectiveUpdatedAt,
      });
      await project.save({ timestamps: false });
    }

    if (files && files.length > 0) {
      for (const f of files) {
        await ProjectFile.findOneAndUpdate(
          { projectId: project._id, userId, path: f.path },
          { $set: { content: f.content } },
          { upsert: true, new: true }
        );
      }
    }

    const savedFiles = await ProjectFile.find({
      projectId: project._id,
      userId,
    }).lean();

    return {
      id: String(project._id),
      clientId: project.clientId || null,
      name: project.name,
      updatedAt: project.updatedAt,
      files: savedFiles.map((f) => ({ path: f.path, content: f.content })),
    };
  },

  async findProjectOwnedBy(userId, projectId) {
    const query = mongoose.Types.ObjectId.isValid(projectId)
      ? { userId, deletedAt: null, $or: [{ _id: projectId }, { clientId: projectId }] }
      : { userId, deletedAt: null, clientId: projectId };
    return Project.findOne(query).lean();
  },

  async upsertProjectFiles(userId, projectId, files, name, updatedAt) {
    const query = mongoose.Types.ObjectId.isValid(projectId)
      ? { userId, deletedAt: null, $or: [{ _id: projectId }, { clientId: projectId }] }
      : { userId, deletedAt: null, clientId: projectId };
    const project = await Project.findOne(query);
    if (!project) return null;

    if (
      updatedAt &&
      project.updatedAt &&
      new Date(updatedAt).getTime() <= new Date(project.updatedAt).getTime()
    ) {
      const savedFiles = await ProjectFile.find({
        projectId: project._id,
        userId,
      }).lean();
      return {
        id: String(project._id),
        clientId: project.clientId || null,
        name: project.name,
        updatedAt: project.updatedAt,
        files: savedFiles.map((f) => ({ path: f.path, content: f.content })),
      };
    }

    if (name) {
      project.name = name;
    }
    project.updatedAt = updatedAt || new Date();
    await project.save({ timestamps: false });

    for (const f of files) {
      await ProjectFile.findOneAndUpdate(
        { projectId: project._id, userId, path: f.path },
        { $set: { content: f.content } },
        { upsert: true, new: true }
      );
    }

    const savedFiles = await ProjectFile.find({
      projectId: project._id,
      userId,
    }).lean();

    return {
      id: String(project._id),
      clientId: project.clientId || null,
      name: project.name,
      updatedAt: project.updatedAt,
      files: savedFiles.map((f) => ({ path: f.path, content: f.content })),
    };
  },

  async deleteProject(userId, projectId, deletedAt) {
    const query = mongoose.Types.ObjectId.isValid(projectId)
      ? { userId, $or: [{ _id: projectId }, { clientId: projectId }] }
      : { userId, clientId: projectId };
    const project = await Project.findOne(query);
    if (!project) return false;

    if (project.deletedAt != null) {
      return true;
    }

    const effectiveDeletedAt = deletedAt || new Date();
    if (
      deletedAt &&
      project.updatedAt &&
      new Date(deletedAt).getTime() < new Date(project.updatedAt).getTime()
    ) {
      return false;
    }

    project.deletedAt = effectiveDeletedAt;
    project.updatedAt = effectiveDeletedAt;
    await project.save({ timestamps: false });
    await ProjectFile.deleteMany({ projectId: project._id, userId });
    return true;
  },

  async recordRecallSubmission(userId, { topicId, passed, total, hintsUsed }) {
    const score = passed / total;
    const isIndependent = score >= 0.8 && hintsUsed === 0;
    let doc = await Progress.findOne({ userId });
    if (!doc) {
      doc = await Progress.create({ userId });
    }

    doc.totalSubmissions += 1;
    doc.totalChecksPassed += passed;
    doc.totalChecksAttempted += total;
    doc.totalHintsUsed += hintsUsed;
    if (isIndependent) doc.independentCompletions += 1;

    const existingIdx = doc.memoryCards.findIndex((c) => c.topicId === topicId);
    const prevInterval =
      existingIdx >= 0 ? doc.memoryCards[existingIdx].intervalDays : 1;
    const prevEase =
      existingIdx >= 0 ? doc.memoryCards[existingIdx].easeFactor : 2.5;

    const nextInterval =
      score < 0.8
        ? 1
        : Math.max(1, Math.round(prevInterval * prevEase));
    const nextEase = Math.max(
      1.3,
      prevEase + (score >= 0.8 ? 0.1 : -0.2)
    );
    const nextReviewAt = new Date(
      Date.now() + nextInterval * 24 * 60 * 60 * 1000
    );

    const card = {
      topicId,
      intervalDays: nextInterval,
      easeFactor: nextEase,
      nextReviewAt,
      lastScore: score,
    };
    if (existingIdx >= 0) {
      doc.memoryCards[existingIdx] = card;
    } else {
      doc.memoryCards.push(card);
    }

    await doc.save();
    return this.getProgress(userId);
  },

  async getProgress(userId) {
    const doc = (await Progress.findOne({ userId }).lean()) || {
      completedLessonIds: [],
      totalSubmissions: 0,
      totalChecksPassed: 0,
      totalChecksAttempted: 0,
      independentCompletions: 0,
      totalHintsUsed: 0,
      streakDays: 0,
      dailyMinutes: 0,
      memoryCards: [],
    };
    const accuracy =
      doc.totalChecksAttempted > 0
        ? Math.round((doc.totalChecksPassed / doc.totalChecksAttempted) * 100)
        : 0;
    const independentRate =
      doc.totalSubmissions > 0
        ? Math.round((doc.independentCompletions / doc.totalSubmissions) * 100)
        : 0;
    return {
      completedLessonIds: doc.completedLessonIds,
      recallAccuracy: accuracy,
      independentRate,
      totalHintsUsed: doc.totalHintsUsed,
      streakDays: doc.streakDays,
      dailyMinutes: doc.dailyMinutes,
      memoryCards: doc.memoryCards,
    };
  },

  async consumeAiQuota(userId, dailyLimit, endpoint) {
    const dateKey = new Date().toISOString().slice(0, 10);
    let session = await AiSession.findOne({ userId, dateKey });
    if (!session) {
      session = await AiSession.create({ userId, dateKey, requestCount: 0 });
    }
    if (session.requestCount >= dailyLimit) {
      return { allowed: false, remaining: 0 };
    }
    session.requestCount += 1;
    session.lastEndpoint = endpoint;
    await session.save();
    return {
      allowed: true,
      remaining: Math.max(0, dailyLimit - session.requestCount),
    };
  },

  async createExecutionJob(userId, { language, code }) {
    const job = await ExecutionJob.create({
      userId,
      language,
      status: 'running',
    });

    const outcome = await runIsolatedJob({ language, code });
    job.status = outcome.status;
    job.stdout = outcome.stdout;
    job.stderr = outcome.stderr;
    job.exitCode = outcome.exitCode;
    await job.save();

    return {
      id: String(job._id),
      language: job.language,
      status: job.status,
      stdout: job.stdout,
      stderr: job.stderr,
      exitCode: job.exitCode,
    };
  },

  async getExecutionJob(userId, jobId) {
    const job = await ExecutionJob.findOne({ _id: jobId, userId }).lean();
    if (!job) return null;
    return {
      id: String(job._id),
      language: job.language,
      status: job.status,
      stdout: job.stdout,
      stderr: job.stderr,
      exitCode: job.exitCode,
    };
  },

  async enrollInCourse(userId, courseId) {
    const doc = await UserEnrollmentModel.findOneAndUpdate(
      { userId, courseId },
      { $setOnInsert: { userId, courseId, enrolledAt: new Date(), progressPercent: 0 } },
      { upsert: true, new: true }
    ).lean();
    return {
      courseId: doc.courseId,
      enrolledAt: doc.enrolledAt,
      completedAt: doc.completedAt,
      progressPercent: doc.progressPercent,
    };
  },

  async completeLesson(userId, lessonId, { xpEarned = 50, completedAt } = {}) {
    const lesson = getLessonById(lessonId);
    if (!lesson) return null;

    await this.enrollInCourse(userId, lesson.courseId);
    await LessonProgressModel.findOneAndUpdate(
      { userId, lessonId },
      {
        $setOnInsert: {
          userId,
          lessonId,
          courseId: lesson.courseId,
          completed: true,
          xpEarned,
          completedAt: completedAt ? new Date(completedAt) : new Date(),
        },
      },
      { upsert: true }
    );

    const doneCount = await LessonProgressModel.countDocuments({ userId, courseId: lesson.courseId });
    const course = getCourseById(lesson.courseId);
    const pct = course?.totalLessons ? Math.round((doneCount / course.totalLessons) * 100) : 0;

    await UserEnrollmentModel.findOneAndUpdate(
      { userId, courseId: lesson.courseId },
      {
        $set: {
          progressPercent: pct,
          ...(pct >= 100 ? { completedAt: new Date() } : {}),
        },
      }
    );

    if (pct >= 100) {
      await CertificateModel.findOneAndUpdate(
        { userId, courseId: lesson.courseId },
        {
          $setOnInsert: {
            userId,
            courseId: lesson.courseId,
            certificateCode: `CR-${lesson.courseId.toUpperCase()}-${String(userId).slice(-6)}`,
            issuedAt: new Date(),
          },
        },
        { upsert: true }
      );
    }

    return this.getUserAcademyProgress(userId);
  },

  async submitQuizResult(userId, quizId, { lessonId, courseId, answers, score, total, passed }) {
    const doc = await QuizResultModel.create({
      userId,
      quizId,
      lessonId,
      courseId,
      score,
      total,
      passed,
      answers,
    });
    return {
      quizId: doc.quizId,
      lessonId: doc.lessonId,
      courseId: doc.courseId,
      answers: doc.answers,
      score: doc.score,
      total: doc.total,
      passed: doc.passed,
      submittedAt: doc.submittedAt,
    };
  },

  async getUserAcademyProgress(userId) {
    const [enrollments, lpDocs, qrDocs, certDocs] = await Promise.all([
      UserEnrollmentModel.find({ userId }).lean(),
      LessonProgressModel.find({ userId }).lean(),
      QuizResultModel.find({ userId }).sort({ submittedAt: -1 }).lean(),
      CertificateModel.find({ userId }).lean(),
    ]);

    const completedLessonIds = lpDocs.map((d) => d.lessonId);
    const quizResults = qrDocs.map((r) => ({
      quizId: r.quizId,
      lessonId: r.lessonId,
      courseId: r.courseId,
      score: r.score,
      total: r.total,
      passed: r.passed,
      answers: r.answers || [],
      submittedAt: r.submittedAt,
    }));
    const certificates = certDocs.map((c) => ({
      courseId: c.courseId,
      courseTitle: getCourseById(c.courseId)?.title || c.courseId,
      certificateCode: c.certificateCode,
      issuedAt: c.issuedAt,
    }));

    const totalXp =
      lpDocs.reduce((s, d) => s + (d.xpEarned || 50), 0) +
      quizResults.filter((q) => q.passed).length * 25;
    const streakDays = completedLessonIds.length > 0 ? 1 : 0;

    return {
      enrollments: enrollments.map((e) => ({
        courseId: e.courseId,
        enrolledAt: e.enrolledAt,
        completedAt: e.completedAt,
        progressPercent: e.progressPercent,
      })),
      completedLessonIds,
      quizResults,
      certificates,
      totalXp,
      streakDays,
      badges: BADGE_DEFINITIONS.map((b) => ({
        ...b,
        earned:
          (b.id === 'first-lesson' && completedLessonIds.length >= 1) ||
          (b.id === 'five-lessons' && completedLessonIds.length >= 5) ||
          (b.id === 'quiz-ace' && quizResults.some((q) => q.total > 0 && q.score === q.total)) ||
          (b.id === 'streak-3' && streakDays >= 3) ||
          (b.id === 'course-grad' && certificates.length >= 1),
      })),
    };
  },
};
