import test from 'node:test';
import assert from 'node:assert/strict';
import request from 'supertest';
import { createApp } from '../src/app.js';
import { runIsolatedJob } from '../src/workers/executionWorker.js';

function createMemoryStore() {
  let seq = 1;
  const users = [];
  const projects = [];

  return {
    async findUserByEmail(email) {
      return users.find((u) => u.email === email.toLowerCase()) || null;
    },
    async findUserById(id) {
      return users.find((u) => u.id === id) || null;
    },
    async createUser({ email, passwordHash, name }) {
      const user = {
        id: String(seq++),
        email: email.toLowerCase(),
        passwordHash,
        name,
        onboarding: {
          experienceLevel: 'beginner',
          interests: ['flutter', 'mern'],
          dailyTargetMinutes: 15,
          learningGoal: '',
          completed: false,
        },
      };
      users.push(user);
      return user;
    },
    async updateOnboarding(userId, onboarding) {
      const user = users.find((u) => u.id === userId);
      if (!user) return null;
      user.onboarding = onboarding;
      return user;
    },
    async listProjects(userId) {
      return projects.filter((p) => p.userId === userId);
    },
    async createProject(userId, { name, clientId, files }) {
      const project = {
        id: String(seq++),
        userId,
        clientId: clientId || null,
        name,
        updatedAt: new Date().toISOString(),
        files: files || [],
      };
      projects.push(project);
      return project;
    },
    async upsertProjectFiles(userId, projectId, files, name) {
      const project = projects.find(
        (p) => p.id === projectId && p.userId === userId
      );
      if (!project) return null;
      if (name) project.name = name;
      project.files = files;
      project.updatedAt = new Date().toISOString();
      return project;
    },
    async deleteProject(userId, projectId) {
      const idx = projects.findIndex(
        (p) => p.id === projectId && p.userId === userId
      );
      if (idx === -1) return false;
      projects.splice(idx, 1);
      return true;
    },
    async recordRecallSubmission(userId, { topicId, passed, total, hintsUsed }) {
      const user = users.find((u) => u.id === userId);
      user.progress = user.progress || {
        completedLessonIds: [],
        recallAccuracy: 0,
        independentRate: 0,
        totalHintsUsed: 0,
        streakDays: 1,
        dailyMinutes: 10,
        memoryCards: [],
      };
      user.progress.recallAccuracy = Math.round((passed / total) * 100);
      user.progress.independentRate = hintsUsed === 0 ? 100 : 0;
      user.progress.totalHintsUsed += hintsUsed;
      user.progress.memoryCards.push({
        topicId,
        intervalDays: passed / total < 0.8 ? 1 : 3,
        lastScore: passed / total,
      });
      return user.progress;
    },
    async getProgress(userId) {
      const user = users.find((u) => u.id === userId);
      return user?.progress || { memoryCards: [] };
    },
    async consumeAiQuota(userId, dailyLimit) {
      const user = users.find((u) => u.id === userId);
      user.aiCount = (user.aiCount || 0) + 1;
      if (user.aiCount > dailyLimit) {
        return { allowed: false, remaining: 0 };
      }
      return { allowed: true, remaining: dailyLimit - user.aiCount };
    },
    async createExecutionJob(userId, { language }) {
      const job = {
        id: String(seq++),
        userId,
        language,
        status: 'completed',
        stdout: 'No issues found!',
        stderr: '',
        exitCode: 0,
      };
      projects.push({ _execJob: true, ...job });
      return job;
    },
    async getExecutionJob(userId, jobId) {
      const found = projects.find(
        (j) => j._execJob && j.id === jobId && j.userId === userId
      );
      return found || null;
    },
  };
}

test('auth, onboarding, project sync, ownership & file validation', async () => {
  const app = createApp({ store: createMemoryStore() });

  // Register user A
  const regA = await request(app).post('/auth/register').send({
    email: 'alice@example.com',
    password: 'password123',
    name: 'Alice',
  });
  assert.equal(regA.status, 201);
  assert.ok(regA.body.token);
  const tokenA = regA.body.token;

  // Login user A
  const loginA = await request(app).post('/auth/login').send({
    email: 'alice@example.com',
    password: 'password123',
  });
  assert.equal(loginA.status, 200);
  assert.ok(loginA.body.token);

  // Onboarding
  const obRes = await request(app)
    .put('/auth/onboarding')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({
      experienceLevel: 'intermediate',
      interests: ['flutter', 'react', 'mongodb'],
      dailyTargetMinutes: 30,
      learningGoal: 'Build full-stack apps from memory',
    });
  assert.equal(obRes.status, 200);
  assert.equal(obRes.body.user.onboarding.dailyTargetMinutes, 30);
  assert.equal(obRes.body.user.onboarding.completed, true);

  // Create project
  const projRes = await request(app)
    .post('/projects')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({
      name: 'Navbar',
      clientId: 'local-1',
      files: [{ path: 'index.html', content: '<nav></nav>' }],
    });
  assert.equal(projRes.status, 201);
  const projectId = projRes.body.project.id;

  // Path traversal rejected
  const badPath = await request(app)
    .put(`/projects/${projectId}/files`)
    .set('Authorization', `Bearer ${tokenA}`)
    .send({ files: [{ path: '../secret.txt', content: 'x' }] });
  assert.equal(badPath.status, 400);

  // Oversized file rejected
  const bigContent = 'a'.repeat(260 * 1024);
  const bigFile = await request(app)
    .put(`/projects/${projectId}/files`)
    .set('Authorization', `Bearer ${tokenA}`)
    .send({ files: [{ path: 'index.html', content: bigContent }] });
  assert.equal(bigFile.status, 400);

  // Register user B and verify ownership isolation
  const regB = await request(app).post('/auth/register').send({
    email: 'bob@example.com',
    password: 'password123',
  });
  const tokenB = regB.body.token;

  const updateByB = await request(app)
    .put(`/projects/${projectId}/files`)
    .set('Authorization', `Bearer ${tokenB}`)
    .send({ files: [{ path: 'index.html', content: 'hacked' }] });
  assert.equal(updateByB.status, 404);

  // Learning paths (public catalog)
  const pathsRes = await request(app).get('/learning/paths');
  assert.equal(pathsRes.status, 200);
  assert.equal(pathsRes.body.paths.length, 8);

  // Recall submit + progress
  const submitRes = await request(app)
    .post('/recall/submit')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({ topicId: 'navbar', passed: 3, total: 5, hintsUsed: 0 });
  assert.equal(submitRes.status, 201);
  assert.equal(submitRes.body.recallAccuracy, 60);

  const progRes = await request(app)
    .get('/progress')
    .set('Authorization', `Bearer ${tokenA}`);
  assert.equal(progRes.status, 200);
  assert.equal(progRes.body.memoryCards.length, 1);
  assert.equal(progRes.body.memoryCards[0].intervalDays, 1);

  // AI Mentor: hint works, solution requires explicit confirmation
  const hintRes = await request(app)
    .post('/ai/hint')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({ level: 'hint', topic: 'Responsive Navbar' });
  assert.equal(hintRes.status, 200);
  assert.equal(hintRes.body.level, 'hint');
  assert.ok(hintRes.body.message);

  const unconfirmedSol = await request(app)
    .post('/ai/hint')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({ level: 'solution', topic: 'Responsive Navbar' });
  assert.equal(unconfirmedSol.status, 400);
  assert.equal(unconfirmedSol.body.requiresConfirmation, true);

  const confirmedSol = await request(app)
    .post('/ai/hint')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({
      level: 'solution',
      confirmSolution: true,
      topic: 'Responsive Navbar',
    });
  assert.equal(confirmedSol.status, 200);

  // AI Analyze & generated questions
  const analyzeRes = await request(app)
    .post('/ai/analyze')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({
      language: 'html/css/js',
      code: '<nav class="nav"></nav><style>@media(max-width:600px){}</style>',
    });
  assert.equal(analyzeRes.status, 200);
  assert.ok(Array.isArray(analyzeRes.body.concepts));
  assert.ok(Array.isArray(analyzeRes.body.questions));

  // Execution job + ownership check
  const execRes = await request(app)
    .post('/execution/run')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({ language: 'dart', code: 'void main() { print(1); }' });
  assert.equal(execRes.status, 202);
  const jobId = execRes.body.job.id;

  const jobByB = await request(app)
    .get(`/execution/${jobId}`)
    .set('Authorization', `Bearer ${tokenB}`);
  assert.equal(jobByB.status, 404);
});

test('isolated Node/Express/MongoDB worker executes safely and strips env', async () => {
  const res = await runIsolatedJob({
    language: 'express',
    code: `
      const app = express();
      app.get('/hello', (_req, res) => res.json({ msg: 'hi', hasSecret: Boolean(process.env.JWT_SECRET) }));
      await db.collection('users').insertOne({ name: 'Alice' });
      const users = await db.collection('users').find({ name: 'Alice' });
      const out = await app.simulate('GET', '/hello');
      console.log(JSON.stringify({ out, usersCount: users.length }));
    `,
  });
  assert.equal(res.exitCode, 0);
  const parsed = JSON.parse(res.stdout.trim());
  assert.equal(parsed.out.body.msg, 'hi');
  assert.equal(parsed.out.body.hasSecret, false);
  assert.equal(parsed.usersCount, 1);
});
