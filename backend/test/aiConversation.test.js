import test from 'node:test';
import assert from 'node:assert/strict';
import request from 'supertest';
import { createApp } from '../src/app.js';
import { env } from '../src/config/env.js';
import { signToken } from '../src/middleware/auth.js';
import {
  classifyUserIntent,
  normalizeHistory,
  shouldAttachCodeContext,
  validateAiResponse,
} from '../src/services/aiConversation.js';

function createStore() {
  let quotaCount = 0;
  return {
    async findUserById(id) {
      return id === '1'
        ? { id: '1', email: 'learner@example.com', name: 'Learner', onboarding: { completed: true } }
        : null;
    },
    async consumeAiQuota(_userId, limit) {
      quotaCount += 1;
      return quotaCount <= limit
        ? { allowed: true, remaining: limit - quotaCount }
        : { allowed: false, remaining: 0 };
    },
  };
}

test('classifyUserIntent handles all 10 required learner message types', () => {
  const dartCode = "import 'package:flutter/material.dart';";
  const history = [{ role: 'assistant', content: 'This imports Material widgets.' }];

  assert.equal(classifyUserIntent('What is a variable?', { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'new_topic');
  assert.equal(classifyUserIntent("I don't understand", { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'clarify_confusion');
  assert.equal(classifyUserIntent('i do not understand what are you saying', { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'clarify_confusion');
  assert.equal(classifyUserIntent('Give me an example', { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'example');
  assert.equal(classifyUserIntent('Explain line by line', { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'line_by_line');
  assert.equal(classifyUserIntent('Why is this used?', { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'why');
  assert.equal(classifyUserIntent('Explain in simple English', { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'simplify');
  assert.equal(classifyUserIntent('What is React?', { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'new_topic');
  assert.equal(classifyUserIntent('Explain this code', { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'explain_code');
  assert.equal(classifyUserIntent('Are you sure?', { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'recheck');
  assert.equal(classifyUserIntent('Give me another example', { hasCode: true, hasHistory: true, currentLanguage: 'dart' }), 'another_example');

  // Stale code context must NOT be attached to unrelated new topics
  assert.equal(shouldAttachCodeContext('new_topic', 'What is React?', true), false);
  assert.equal(shouldAttachCodeContext('why', 'Why is this used?', true), true);
  assert.equal(shouldAttachCodeContext('clarify_confusion', "I don't understand", Boolean(dartCode)), true);
  assert.equal(history.length, 1);
});

test('normalizeHistory keeps chronological order and deduplicates consecutive/trailing duplicates', () => {
  const result = normalizeHistory(
    [
      { role: 'user', content: 'Explain imports' },
      { role: 'user', content: 'Explain imports' },
      { role: 'assistant', content: 'Imports bring packages into your file.' },
      { role: 'user', content: "I don't understand" },
    ],
    "I don't understand",
    8
  );
  assert.deepEqual(result, [
    { role: 'user', content: 'Explain imports' },
    { role: 'assistant', content: 'Imports bring packages into your file.' },
  ]);
});

test('validateAiResponse rejects hallucinated Material Design/Scaffold template leaks and repeats', () => {
  const importsCode = "import 'package:flutter/material.dart';\nimport 'package:flutter/services.dart';";
  const history = [
    { role: 'assistant', content: 'This line loads the Flutter Material package so you can use its classes.' },
  ];

  const badHallucination = validateAiResponse(
    'Concept: Material Design (Scaffold, AppBar, Card, ElevatedButton) follows the 12-Point Design System.',
    {
      intent: 'clarify_confusion',
      history,
      code: importsCode,
      question: 'i do not understand what are you saying',
    }
  );
  assert.equal(badHallucination.ok, false);
  assert.ok(badHallucination.errors.some((e) => e.startsWith('off_topic_template:')));

  const badRepeat = validateAiResponse(
    'This line loads the Flutter Material package so you can use its classes.',
    {
      intent: 'clarify_confusion',
      history,
      code: importsCode,
      question: "I don't understand",
    }
  );
  assert.equal(badRepeat.ok, false);
  assert.ok(badRepeat.errors.includes('repeated_response'));

  const goodReply = validateAiResponse(
    'Sorry about that! Think of `import` like opening a toolbox before building. Line 1 opens Flutter\'s widget toolbox so your file can use ready-made pieces. Does that make sense?',
    {
      intent: 'clarify_confusion',
      history,
      code: importsCode,
      question: "I don't understand",
    }
  );
  assert.equal(goodReply.ok, true);
});

test('/ai/followup sends history, disables RAG on confusion, retries off-topic output, and returns 502 if still invalid', async () => {
  const app = createApp({ store: createStore() });
  const token = signToken({ id: '1', email: 'learner@example.com' });
  const prevProvider = env.aiProvider;
  const prevFetch = globalThis.fetch;
  env.aiProvider = 'local';

  try {
    const captured = [];
    let attempt = 0;
    globalThis.fetch = async (url, opts) => {
      const body = JSON.parse(opts.body);
      captured.push({ url: String(url), body });
      attempt += 1;
      if (attempt === 1) {
        // First response leaks unrelated Material Design / Scaffold template
        return new Response(
          JSON.stringify({
            success: true,
            text: 'Concept: Material Design (Scaffold, AppBar, Card) follows the 12-Point Design System.',
          }),
          { status: 200, headers: { 'Content-Type': 'application/json' } }
        );
      }
      return new Response(
        JSON.stringify({
          success: true,
          text: 'No worries! An import line is like borrowing a toolbox from another file. Here, line 1 brings in Flutter UI tools. Does that make sense?',
        }),
        { status: 200, headers: { 'Content-Type': 'application/json' } }
      );
    };

    const res = await request(app)
      .post('/ai/followup')
      .set('Authorization', `Bearer ${token}`)
      .send({
        conversationId: 'conv-test-1',
        language: 'dart',
        selectedCode: "1: import 'package:flutter/material.dart';",
        question: 'i do not understand what are you saying',
        history: [
          { role: 'user', content: 'Lines 1-1: Why is this block used?' },
          { role: 'assistant', content: 'Imports bring external libraries into scope.' },
        ],
      });

    assert.equal(res.status, 200);
    assert.equal(res.body.intent, 'clarify_confusion');
    assert.equal(captured.length, 2);
    assert.ok(captured[0].url.endsWith('/generate'));
    assert.equal(captured[0].body.mode, 'clarify');
    assert.equal(captured[0].body.use_rag, false);
    assert.equal(captured[0].body.history.length, 2);
    assert.match(res.body.answer, /toolbox/i);

    // Persistent off-topic output must return 502 instead of silently returning garbage
    globalThis.fetch = async () =>
      new Response(
        JSON.stringify({
          success: true,
          text: 'Concept: Material Design (Scaffold, AppBar) follows the 12-Point Design System.',
        }),
        { status: 200, headers: { 'Content-Type': 'application/json' } }
      );

    const failRes = await request(app)
      .post('/ai/followup')
      .set('Authorization', `Bearer ${token}`)
      .send({
        language: 'dart',
        selectedCode: "1: import 'package:flutter/material.dart';",
        question: "I don't understand",
        history: [{ role: 'assistant', content: 'Imports load packages.' }],
      });

    assert.equal(failRes.status, 502);
    assert.match(failRes.body.error, /invalid or off-topic/i);

    // New topic ("What is React?") must drop stale Dart code context
    const newTopicCaptured = [];
    globalThis.fetch = async (_url, opts) => {
      newTopicCaptured.push(JSON.parse(opts.body));
      return new Response(
        JSON.stringify({
          success: true,
          text: 'React is a JavaScript library for building user interfaces with reusable components.',
        }),
        { status: 200, headers: { 'Content-Type': 'application/json' } }
      );
    };

    const topicRes = await request(app)
      .post('/ai/followup')
      .set('Authorization', `Bearer ${token}`)
      .send({
        language: 'dart',
        selectedCode: "1: import 'package:flutter/material.dart';",
        question: 'What is React?',
        history: [{ role: 'assistant', content: 'Imports load packages.' }],
      });

    assert.equal(topicRes.status, 200);
    assert.equal(topicRes.body.intent, 'new_topic');
    assert.equal(newTopicCaptured[0].code, '');
    assert.equal(newTopicCaptured[0].language, 'react');
    assert.equal(newTopicCaptured[0].use_rag, true);
  } finally {
    env.aiProvider = prevProvider;
    globalThis.fetch = prevFetch;
  }
});
