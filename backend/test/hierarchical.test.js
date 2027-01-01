import test from 'node:test';
import assert from 'node:assert/strict';
import jwt from 'jsonwebtoken';
import request from 'supertest';
import { createApp } from '../src/app.js';
import { env } from '../src/config/env.js';

function makeAuthHeader(userId = 'hier-user-1') {
  const token = jwt.sign({ id: userId, email: `${userId}@test.dev` }, env.jwtSecret);
  return `Bearer ${token}`;
}

test('hierarchical API lists all 9 languages and full Java tree', async () => {
  const app = createApp({ store: {} });
  const auth = makeAuthHeader('hier-user-tree');

  const langsRes = await request(app)
    .get('/api/hierarchy/languages')
    .set('Authorization', auth);
  assert.equal(langsRes.status, 200);
  const ids = langsRes.body.languages.map((l) => l.language_id).sort();
  assert.deepEqual(ids, [
    'css',
    'dart',
    'flutter',
    'html',
    'java',
    'javascript',
    'mongodb',
    'nodejs',
    'react',
  ]);

  const javaRes = await request(app)
    .get('/api/hierarchy/tree/java')
    .set('Authorization', auth);
  assert.equal(javaRes.status, 200);
  assert.equal(javaRes.body.language_id, 'java');
  assert.ok(javaRes.body.subjects.length >= 3);
});

test('teach redirects missing prerequisites and never marks explained topic as mastered', async () => {
  const app = createApp({ store: {} });
  const auth = makeAuthHeader('hier-user-prereq');

  // Ask for Java Inheritance without mastering prerequisites
  const teachRes = await request(app)
    .post('/api/hierarchy/teach')
    .set('Authorization', auth)
    .send({
      query: 'Explain inheritance in Java',
      language: 'java',
      conceptId: 'java.inheritance.extends_super',
    });

  assert.equal(teachRes.status, 200);
  assert.equal(teachRes.body.redirected_to_prerequisite, true);
  assert.notEqual(teachRes.body.taught_concept_id, 'java.inheritance.extends_super');
  assert.ok(teachRes.body.missing_prerequisites.length >= 1);

  // Confirm explaining alone did NOT mark the concept as mastered
  const progRes = await request(app)
    .get('/api/hierarchy/progress?language=java')
    .set('Authorization', auth);
  assert.equal(progRes.status, 200);
  assert.equal(progRes.body.completed_count, 0);
});

test('practice submission updates mastery and adaptive recommendations', async () => {
  const app = createApp({ store: {} });
  const auth = makeAuthHeader('hier-user-practice');

  // Fetch concept to get solution
  const conceptRes = await request(app)
    .get('/api/hierarchy/concepts/java.fundamentals.main_method')
    .set('Authorization', auth);
  assert.equal(conceptRes.status, 200);
  const solution = conceptRes.body.exercises[0].solution;

  // Submit correct practice answer
  const submitRes = await request(app)
    .post('/api/hierarchy/practice/submit')
    .set('Authorization', auth)
    .send({
      conceptId: 'java.fundamentals.main_method',
      submittedAnswer: solution,
    });
  assert.equal(submitRes.status, 200);
  assert.equal(submitRes.body.is_correct, true);
  assert.equal(submitRes.body.mastery.is_mastered, true);

  // Progress now shows 1 mastered concept
  const progRes = await request(app)
    .get('/api/hierarchy/progress?language=java')
    .set('Authorization', auth);
  assert.equal(progRes.body.completed_count, 1);
  assert.ok(progRes.body.completed_concept_ids.includes('java.fundamentals.main_method'));
});
