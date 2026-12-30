import express from 'express';
import { env } from '../config/env.js';
import { requireAuth } from '../middleware/auth.js';
import {
  analyzeCodeAndGenerateQuestions,
  answerCodeFollowUp,
  explainCodeSection,
  generateMentorHint,
  generateRecallChallenge,
} from '../services/geminiService.js';

const VALID_LEVELS = ['hint', 'concept', 'debug', 'solution'];

export function createAiRouter(store) {
  const router = express.Router();
  router.use(requireAuth);

  router.post('/hint', async (req, res) => {
    const level = VALID_LEVELS.includes(req.body?.level)
      ? req.body.level
      : 'hint';
    const confirmSolution = req.body?.confirmSolution === true;

    if (level === 'solution' && !confirmSolution) {
      return res.status(400).json({
        error: 'Explicit confirmation required before showing a full solution.',
        requiresConfirmation: true,
      });
    }

    const quota = await store.consumeAiQuota(
      req.user.id,
      env.aiDailyLimit,
      '/ai/hint'
    );
    if (!quota.allowed) {
      return res.status(429).json({
        error: 'Daily AI mentor limit reached. Try again tomorrow.',
        remaining: 0,
        limit: env.aiDailyLimit,
      });
    }

    const result = await generateMentorHint({
      level,
      topic: String(req.body?.topic || ''),
      code: String(req.body?.code || ''),
      question: String(req.body?.question || ''),
    });

    return res.json({
      level,
      message: result.text,
      source: result.source,
      remaining: quota.remaining,
      limit: env.aiDailyLimit,
    });
  });

  router.post('/analyze', async (req, res) => {
    const code = String(req.body?.code || '');
    if (!code.trim()) {
      return res.status(400).json({ error: 'Code is required for analysis' });
    }

    const quota = await store.consumeAiQuota(
      req.user.id,
      env.aiDailyLimit,
      '/ai/analyze'
    );
    if (!quota.allowed) {
      return res.status(429).json({
        error: 'Daily AI mentor limit reached. Try again tomorrow.',
        remaining: 0,
        limit: env.aiDailyLimit,
      });
    }

    const analysis = await analyzeCodeAndGenerateQuestions({
      code,
      language: String(req.body?.language || 'html/css/js'),
    });

    return res.json({
      ...analysis,
      remaining: quota.remaining,
      limit: env.aiDailyLimit,
    });
  });

  router.post('/generate-challenge', async (req, res) => {
    const html = String(req.body?.html || '');
    const css = String(req.body?.css || '');
    const js = String(req.body?.js || '');
    const name = String(req.body?.name || 'Custom Challenge').trim().slice(0, 120);

    if (!html.trim() && !css.trim() && !js.trim()) {
      return res.status(400).json({ error: 'Project code is required' });
    }

    const quota = await store.consumeAiQuota(
      req.user.id,
      env.aiDailyLimit,
      '/ai/generate-challenge'
    );
    if (!quota.allowed) {
      return res.status(429).json({
        error: 'Daily AI mentor limit reached. Try again tomorrow.',
        remaining: 0,
        limit: env.aiDailyLimit,
      });
    }

    const generated = await generateRecallChallenge({ name, html, css, js });
    return res.json({
      ...generated,
      remaining: quota.remaining,
      limit: env.aiDailyLimit,
    });
  });

  router.post('/explain', async (req, res) => {
    const code = String(req.body?.code || '');
    if (!code.trim()) {
      return res.status(400).json({ error: 'Code is required to explain' });
    }
    const language = String(req.body?.language || 'auto').trim();
    const startLine = Number(req.body?.startLine || 1);

    const quota = await store.consumeAiQuota(
      req.user.id,
      env.aiDailyLimit,
      '/ai/explain'
    );
    if (!quota.allowed) {
      return res.status(429).json({
        error: 'Daily AI mentor limit reached. Try again tomorrow.',
        remaining: 0,
        limit: env.aiDailyLimit,
      });
    }

    const explained = await explainCodeSection({ code, language, startLine });
    return res.json({
      ...explained,
      remaining: quota.remaining,
      limit: env.aiDailyLimit,
    });
  });

  router.post('/followup', async (req, res) => {
    const question = String(req.body?.question || '').trim();
    if (!question) {
      return res.status(400).json({ error: 'Question is required' });
    }
    const code = String(req.body?.code || '');
    const language = String(req.body?.language || 'auto').trim();
    const lineNumber =
      typeof req.body?.lineNumber === 'number' ? req.body.lineNumber : null;
    const lineCode = String(req.body?.lineCode || '');

    const quota = await store.consumeAiQuota(
      req.user.id,
      env.aiDailyLimit,
      '/ai/followup'
    );
    if (!quota.allowed) {
      return res.status(429).json({
        error: 'Daily AI mentor limit reached. Try again tomorrow.',
        remaining: 0,
        limit: env.aiDailyLimit,
      });
    }

    const result = await answerCodeFollowUp({
      code,
      language,
      question,
      lineNumber,
      lineCode,
    });
    return res.json({
      ...result,
      remaining: quota.remaining,
      limit: env.aiDailyLimit,
    });
  });

  return router;
}
