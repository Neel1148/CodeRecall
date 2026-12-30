import test from 'node:test';
import assert from 'node:assert/strict';
import request from 'supertest';
import { createApp } from '../src/app.js';

function createTestStore() {
  const users = new Map();
  let seq = 1;
  return {
    async findUserByEmail(email) {
      return [...users.values()].find((u) => u.email === email) || null;
    },
    async findUserById(id) {
      return users.get(String(id)) || null;
    },
    async createUser({ email, passwordHash, name }) {
      const id = String(seq++);
      const user = { id, _id: id, email, passwordHash, name };
      users.set(id, user);
      return user;
    },
  };
}

test('academy courses, modules, lessons, enrollment, completion, quizzes, and offline sync', async () => {
  const app = createApp({ store: createTestStore() });

  // 1. List all 6 courses
  const coursesRes = await request(app).get('/api/courses').expect(200);
  assert.equal(coursesRes.body.courses.length, 6);
  const slugs = coursesRes.body.courses.map((c) => c.slug);
  assert.deepEqual(slugs, ['html', 'css', 'javascript', 'mern', 'dart', 'flutter']);

  // Filter by difficulty & search
  const filtered = await request(app).get('/api/courses?language=dart&search=dart').expect(200);
  assert.equal(filtered.body.courses.length, 1);

  // 2. Course details & modules
  const htmlCourse = await request(app).get('/api/courses/course-html').expect(200);
  assert.equal(htmlCourse.body.course.modules.length, 14);

  const mernModules = await request(app).get('/api/courses/course-mern/modules').expect(200);
  assert.equal(mernModules.body.modules.length, 53);

  const flModules = await request(app).get('/api/courses/course-flutter/modules').expect(200);
  assert.equal(flModules.body.modules.length, 37);

  // 3. Lesson detail & quiz
  const lessonRes = await request(app).get('/api/lessons/html-1-1').expect(200);
  assert.ok(lessonRes.body.lesson.simpleExplanation);
  assert.ok(lessonRes.body.lesson.codeExamples.length > 0);
  assert.ok(lessonRes.body.lesson.quiz.length > 0);

  const quizRes = await request(app).get('/api/lessons/html-1-1/quiz').expect(200);
  assert.equal(quizRes.body.quiz.id, 'quiz-html-1-1');

  // 4. Register user & test authenticated flows
  const reg = await request(app)
    .post('/auth/register')
    .send({ email: 'academy@test.dev', password: 'password123', name: 'Learner' })
    .expect(201);
  const token = reg.body.token;

  await request(app)
    .post('/api/courses/course-html/enroll')
    .set('Authorization', `Bearer ${token}`)
    .expect(201);

  // Idempotent lesson completion
  await request(app)
    .post('/api/lessons/html-1-1/complete')
    .set('Authorization', `Bearer ${token}`)
    .expect(201);
  const dupComplete = await request(app)
    .post('/api/lessons/html-1-1/complete')
    .set('Authorization', `Bearer ${token}`)
    .expect(201);
  assert.equal(dupComplete.body.progress.completedLessonIds.length, 1);

  // Submit quiz
  const quizSubmit = await request(app)
    .post('/api/quizzes/quiz-html-1-1/submit')
    .set('Authorization', `Bearer ${token}`)
    .send({ answers: [0, 1] })
    .expect(201);
  assert.equal(quizSubmit.body.result.score, 2);
  assert.equal(quizSubmit.body.result.passed, true);

  // Batch offline sync without duplicates
  const syncRes = await request(app)
    .post('/api/progress/sync')
    .set('Authorization', `Bearer ${token}`)
    .send({
      enrolledCourseIds: ['course-html'],
      completedLessons: ['html-1-1', 'html-2-1'],
    })
    .expect(200);
  assert.equal(syncRes.body.progress.completedLessonIds.length, 2);

  // Check exercise validation
  const exCheck = await request(app)
    .post('/api/exercises/html-1-1-ex1/check')
    .set('Authorization', `Bearer ${token}`)
    .send({ code: '<h1>Alex</h1><p>Learning HTML</p>' })
    .expect(200);
  assert.equal(exCheck.body.passed, true);
});
