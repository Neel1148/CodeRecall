import test from 'node:test';
import assert from 'node:assert/strict';
import request from 'supertest';
import { createApp } from '../src/app.js';
import { env } from '../src/config/env.js';

function createAiTestStore() {
  const users = [
    {
      id: '1',
      email: 'learner@example.com',
      passwordHash: 'unused',
      name: 'Learner',
      onboarding: { completed: true },
    },
  ];
  let quotaCount = 0;

  return {
    async findUserByEmail(email) {
      return users.find((u) => u.email === email.toLowerCase()) || null;
    },
    async findUserById(id) {
      return users.find((u) => u.id === id) || null;
    },
    async consumeAiQuota(_userId, limit) {
      quotaCount += 1;
      if (quotaCount > limit) {
        return { allowed: false, remaining: 0 };
      }
      return { allowed: true, remaining: Math.max(0, limit - quotaCount) };
    },
  };
}

test('local AI provider routes /ai/hint and /ai/explain without Gemini key and returns 503 when down', async () => {
  const store = createAiTestStore();
  const app = createApp({ store });

  const prevProvider = env.aiProvider;
  const prevGeminiKey = env.geminiApiKey;
  const prevFetch = globalThis.fetch;

  env.aiProvider = 'local';
  env.geminiApiKey = '';

  try {
    // Sign a valid JWT via auth helper? Use jwt directly via /auth/login or token
    const { signToken } = await import('../src/middleware/auth.js');
    const token = signToken({ id: '1', email: 'learner@example.com' });

    // 1. Mock healthy FastAPI response for /ai/hint
    globalThis.fetch = async (url, opts) => {
      assert.ok(String(url).endsWith('/hint'));
      const payload = JSON.parse(opts.body);
      assert.equal(payload.topic, 'Flutter');
      return new Response(
        JSON.stringify({
          success: true,
          text: 'Hint: Wrap your counter update inside setState().',
          model: 'coderecall-qwen3',
          mode: 'hint',
          latency_ms: 42,
        }),
        { status: 200, headers: { 'Content-Type': 'application/json' } }
      );
    };

    const hintRes = await request(app)
      .post('/ai/hint')
      .set('Authorization', `Bearer ${token}`)
      .send({ level: 'hint', topic: 'Flutter', code: 'count++;' });

    assert.equal(hintRes.status, 200);
    assert.equal(hintRes.body.source, 'local');
    assert.match(hintRes.body.message, /setState/);

    // 2. Simulate FastAPI server unavailable -> must return 503, not fall back to Gemini
    globalThis.fetch = async () => {
      throw new Error('ECONNREFUSED');
    };

    const downRes = await request(app)
      .post('/ai/explain')
      .set('Authorization', `Bearer ${token}`)
      .send({ code: 'const x = 1;', language: 'javascript' });

    assert.equal(downRes.status, 503);
    assert.match(downRes.body.error, /Local AI server is unavailable/);
    assert.equal(hintRes.body.remaining, env.aiDailyLimit - 1);
  } finally {
    env.aiProvider = prevProvider;
    env.geminiApiKey = prevGeminiKey;
    globalThis.fetch = prevFetch;
  }
});
