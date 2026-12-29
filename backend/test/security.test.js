import test from 'node:test';
import assert from 'node:assert/strict';
import request from 'supertest';
import { createApp } from '../src/app.js';
import { runIsolatedJob } from '../src/workers/executionWorker.js';
import { validateProjectFiles } from '../src/utils/validation.js';

test('unauthenticated requests to protected routes return 401', async () => {
  const app = createApp({ store: {} });

  for (const [method, path] of [
    ['get', '/projects'],
    ['post', '/projects'],
    ['post', '/execution/run'],
    ['post', '/ai/hint'],
    ['get', '/progress'],
  ]) {
    const res = await request(app)[method](path).send({});
    assert.equal(res.status, 401, `${method.toUpperCase()} ${path} should require auth`);
  }
});

test('validateProjectFiles rejects traversal, absolute paths, and >256KB files', () => {
  assert.equal(
    validateProjectFiles([{ path: '../evil.js', content: '' }]).ok,
    false
  );
  assert.equal(
    validateProjectFiles([{ path: '/etc/passwd', content: '' }]).ok,
    false
  );
  assert.equal(
    validateProjectFiles([{ path: 'index.html', content: 'x'.repeat(260 * 1024) }]).ok,
    false
  );
  assert.equal(
    validateProjectFiles([{ path: 'index.html', content: '<h1>OK</h1>' }]).ok,
    true
  );
});

test('isolated worker terminates infinite loops without hanging API', async () => {
  const res = await runIsolatedJob({
    language: 'node',
    code: 'while (true) {}',
  });
  assert.notEqual(res.exitCode, 0);
});
