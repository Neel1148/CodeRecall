import test from 'node:test';
import assert from 'node:assert/strict';
import request from 'supertest';
import { createApp } from '../src/app.js';
import { env } from '../src/config/env.js';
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
      return projects.filter(
        (p) => !p._execJob && p.userId === userId && !p.deletedAt
      );
    },
    async listDeletedProjects(userId) {
      return projects
        .filter((p) => !p._execJob && p.userId === userId && p.deletedAt)
        .map((p) => ({
          id: p.id,
          clientId: p.clientId || null,
          deletedAt: p.deletedAt,
        }));
    },
    async createProject(userId, { name, clientId, files, updatedAt }) {
      let existing = clientId
        ? projects.find(
            (p) => !p._execJob && p.userId === userId && p.clientId === clientId
          )
        : null;

      if (existing) {
        const clientTime = updatedAt ? new Date(updatedAt).getTime() : null;
        if (existing.deletedAt) {
          if (
            clientTime !== null &&
            clientTime > new Date(existing.deletedAt).getTime()
          ) {
            existing.deletedAt = null;
          } else {
            return existing;
          }
        } else if (
          clientTime !== null &&
          clientTime <= new Date(existing.updatedAt).getTime()
        ) {
          return existing;
        }

        if (name) existing.name = name;
        if (files && files.length > 0) existing.files = files;
        existing.updatedAt = (updatedAt || new Date()).toISOString();
        return existing;
      }

      const project = {
        id: String(seq++),
        userId,
        clientId: clientId || null,
        name,
        updatedAt: (updatedAt || new Date()).toISOString(),
        deletedAt: null,
        files: files || [],
      };
      projects.push(project);
      return project;
    },
    async upsertProjectFiles(userId, projectId, files, name, updatedAt) {
      const project = projects.find(
        (p) =>
          !p._execJob &&
          p.userId === userId &&
          !p.deletedAt &&
          (p.id === projectId || p.clientId === projectId)
      );
      if (!project) return null;
      if (
        updatedAt &&
        new Date(updatedAt).getTime() <= new Date(project.updatedAt).getTime()
      ) {
        return project;
      }
      if (name) project.name = name;
      project.files = files;
      project.updatedAt = (updatedAt || new Date()).toISOString();
      return project;
    },
    async deleteProject(userId, projectId, deletedAt) {
      const project = projects.find(
        (p) =>
          !p._execJob &&
          p.userId === userId &&
          (p.id === projectId || p.clientId === projectId)
      );
      if (!project) return false;
      if (project.deletedAt) return true;
      if (
        deletedAt &&
        new Date(deletedAt).getTime() < new Date(project.updatedAt).getTime()
      ) {
        return false;
      }
      const effective = (deletedAt || new Date()).toISOString();
      project.deletedAt = effective;
      project.updatedAt = effective;
      project.files = [];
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

test('auth, onboarding, project sync, ownership & file validation', async (t) => {
  const prevProvider = env.aiProvider;
  env.aiProvider = 'gemini';
  t.after(() => {
    env.aiProvider = prevProvider;
  });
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

  // AI Generate Recall Challenge from project code
  const genRes = await request(app)
    .post('/ai/generate-challenge')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({
      name: 'My Navbar',
      html: '<nav><button>Menu</button></nav>',
      css: '.nav { display: flex; } @media (max-width: 600px) {}',
      js: 'document.querySelector("button").addEventListener("click", () => {});',
    });
  assert.equal(genRes.status, 200);
  assert.equal(genRes.body.title, 'My Navbar');
  assert.ok(Array.isArray(genRes.body.requirements));
  assert.ok(genRes.body.requirements.length > 0);
  assert.ok(Array.isArray(genRes.body.checks));
  assert.ok(genRes.body.checks.some((c) => c.id === 'has-nav'));
  assert.ok(genRes.body.checks.every((c) => typeof c.jsAssertion === 'string'));

  // AI Explain Code (sectioned) & Follow-up
  const explainRes = await request(app)
    .post('/ai/explain')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({
      language: 'javascript',
      startLine: 26,
      code: 'const x = 1;\nconsole.log(x);',
    });
  assert.equal(explainRes.status, 200);
  assert.ok(explainRes.body.summary);
  assert.equal(explainRes.body.lines.length, 2);
  assert.equal(explainRes.body.lines[0].lineNumber, 26);
  assert.equal(explainRes.body.lines[1].lineNumber, 27);

  const followRes = await request(app)
    .post('/ai/followup')
    .set('Authorization', `Bearer ${tokenA}`)
    .send({
      language: 'javascript',
      code: 'const x = 1;\nconsole.log(x);',
      lineNumber: 27,
      lineCode: 'console.log(x);',
      question: 'What does this line print?',
    });
  assert.equal(followRes.status, 200);
  assert.ok(followRes.body.answer);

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

test('project sync prevents older copies from overwriting newer edits and syncs deletions', async () => {
  const app = createApp({ store: createMemoryStore() });
  const reg = await request(app).post('/auth/register').send({
    email: 'sync@example.com',
    password: 'password123',
    name: 'SyncUser',
  });
  const token = reg.body.token;

  const t1 = '2026-12-29T10:00:00.000Z';
  const t2 = '2026-12-29T12:00:00.000Z';
  const t3 = '2026-12-29T14:00:00.000Z';

  // Initial create at t2
  const created = await request(app)
    .post('/projects')
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'Server Newer',
      clientId: 'proj-sync-1',
      updatedAt: t2,
      files: [{ path: 'index.html', content: '<h1>v2</h1>' }],
    });
  assert.equal(created.status, 201);

  // Older local copy at t1 must NOT overwrite t2
  const stalePost = await request(app)
    .post('/projects')
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'Stale Local',
      clientId: 'proj-sync-1',
      updatedAt: t1,
      files: [{ path: 'index.html', content: '<h1>v1</h1>' }],
    });
  assert.equal(stalePost.status, 201);
  assert.equal(stalePost.body.project.name, 'Server Newer');
  assert.equal(stalePost.body.project.files[0].content, '<h1>v2</h1>');

  // Older PUT at t1 must NOT overwrite t2
  const stalePut = await request(app)
    .put('/projects/proj-sync-1/files')
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'Stale PUT',
      updatedAt: t1,
      files: [{ path: 'index.html', content: '<h1>v1</h1>' }],
    });
  assert.equal(stalePut.status, 200);
  assert.equal(stalePut.body.project.name, 'Server Newer');

  // Delete by clientId at t3
  const del = await request(app)
    .delete('/projects/proj-sync-1')
    .set('Authorization', `Bearer ${token}`)
    .send({ deletedAt: t3 });
  assert.equal(del.status, 200);

  // GET /projects excludes deleted project and lists it in deletedProjects
  const list = await request(app)
    .get('/projects')
    .set('Authorization', `Bearer ${token}`);
  assert.equal(list.status, 200);
  assert.equal(list.body.projects.length, 0);
  assert.equal(list.body.deletedProjects.length, 1);
  assert.equal(list.body.deletedProjects[0].clientId, 'proj-sync-1');

  // Older copy at t2 cannot resurrect deleted project
  await request(app)
    .post('/projects')
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'Zombie',
      clientId: 'proj-sync-1',
      updatedAt: t2,
      files: [{ path: 'index.html', content: '<h1>zombie</h1>' }],
    });
  const listAfter = await request(app)
    .get('/projects')
    .set('Authorization', `Bearer ${token}`);
  assert.equal(listAfter.body.projects.length, 0);
});

test('isolated worker executes Express and MongoDB recall challenge solutions with expected stdout', async () => {
  const expressOut = await runIsolatedJob({
    language: 'express',
    code: `
      const app = express();
      app.get('/api/items', (_req, res) => {
        res.json({ items: ['dart', 'node'] });
      });
      const res = await app.simulate('GET', '/api/items');
      console.log(JSON.stringify(res));
    `,
  });
  assert.equal(expressOut.exitCode, 0);
  assert.match(expressOut.stdout, /"status"\s*:\s*200/);
  assert.match(expressOut.stdout, /"items"\s*:\s*\[.*"dart"/);

  const mongoOut = await runIsolatedJob({
    language: 'mongodb',
    code: `
      await db.collection('cards').insertOne({ topic: 'Recall', intervalDays: 1 });
      const docs = await db.collection('cards').find({ topic: 'Recall' });
      console.log(JSON.stringify(docs));
    `,
  });
  assert.equal(mongoOut.exitCode, 0);
  assert.match(mongoOut.stdout, /"topic"\s*:\s*"Recall"/);
});

test('learning paths include full multi-chapter courses and /ai/generate-chapter-challenge creates chapter tasks', async (t) => {
  const prevProvider = env.aiProvider;
  env.aiProvider = 'gemini';
  t.after(() => {
    env.aiProvider = prevProvider;
  });

  const store = createMemoryStore();
  const app = createApp({ store });

  const pathsRes = await request(app).get('/learning/paths');
  assert.equal(pathsRes.status, 200);
  assert.equal(pathsRes.body.paths.length, 8);
  const flutterPath = pathsRes.body.paths.find((p) => p.id === 'flutter');
  assert.ok(flutterPath);
  assert.ok(flutterPath.lessons.length >= 5);

  const reg = await request(app).post('/auth/register').send({
    email: 'chapter@example.com',
    password: 'password123',
    name: 'Chapter Tester',
  });
  const token = reg.body.token;

  const flutterChallengeRes = await request(app)
    .post('/ai/generate-chapter-challenge')
    .set('Authorization', `Bearer ${token}`)
    .send({
      courseId: 'flutter',
      courseTitle: 'Flutter',
      chapterTitle: 'Widgets & Widget Tree',
      lessonTitle: 'Widgets: Stateless vs Stateful',
      explanation: 'StatelessWidget and StatefulWidget build UI trees.',
      kind: 'flutter',
      focusPrompt: 'Counter widget with ElevatedButton',
    });

  assert.equal(flutterChallengeRes.status, 200);
  assert.equal(flutterChallengeRes.body.kind, 'flutter');
  assert.ok(Array.isArray(flutterChallengeRes.body.requirements));
  assert.ok(flutterChallengeRes.body.requirements.length >= 2);
  assert.ok(Array.isArray(flutterChallengeRes.body.checks));
  assert.ok(
    flutterChallengeRes.body.checks.some((c) => c.id === 'valid-dart-structure')
  );
  assert.ok(Array.isArray(flutterChallengeRes.body.practiceQuestions));
  assert.ok(flutterChallengeRes.body.practiceQuestions.length >= 2);
});
