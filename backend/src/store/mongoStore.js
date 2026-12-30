import mongoose from 'mongoose';
import { User } from '../models/User.js';
import { Project } from '../models/Project.js';
import { ProjectFile } from '../models/ProjectFile.js';
import { Progress } from '../models/Progress.js';
import { AiSession } from '../models/AiSession.js';
import { ExecutionJob } from '../models/ExecutionJob.js';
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
};
