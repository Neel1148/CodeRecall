import express from 'express';
import { env } from '../config/env.js';
import { requireAuth } from '../middleware/auth.js';
import {
  analyzeCodeAndGenerateQuestions,
  answerCodeFollowUp,
  explainCodeSection,
  generateChapterChallenge,
  generateMentorHint,
  generateRecallChallenge,
} from '../services/aiService.js';
import { LocalAiUnavailableError } from '../services/localAiService.js';

const VALID_LEVELS = ['hint', 'concept', 'debug', 'solution'];

async function handleAiRequest(req, res, endpoint, action) {
  try {
    const payload = await action();
    if (env.aiDailyLimit > 0) {
      const quota = await req.app.locals.store.consumeAiQuota(
        req.user.id,
        env.aiDailyLimit,
        endpoint
      );
      if (!quota.allowed) {
        return res.status(429).json({
          error: 'Daily AI mentor limit reached. Try again tomorrow.',
          remaining: 0,
          limit: env.aiDailyLimit,
        });
      }
      return res.json({
        ...payload,
        remaining: quota.remaining,
        limit: env.aiDailyLimit,
      });
    }
    return res.json({
      ...payload,
      remaining: null,
      limit: 0,
    });
  } catch (err) {
    if (err instanceof LocalAiUnavailableError) {
      return res.status(err.statusCode).json({ error: err.message });
    }
    throw err;
  }
}

export function createAiRouter(store) {
  const router = express.Router();
  router.use(requireAuth);
  router.use((req, _res, next) => {
    req.app.locals.store = store;
    next();
  });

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

    return handleAiRequest(req, res, '/ai/hint', async () => {
      const result = await generateMentorHint({
        level,
        topic: String(req.body?.topic || ''),
        code: String(req.body?.code || ''),
        question: String(req.body?.question || ''),
      });
      return {
        level,
        message: result.text,
        source: result.source,
      };
    });
  });

  router.post('/analyze', async (req, res) => {
    const code = String(req.body?.code || '');
    if (!code.trim()) {
      return res.status(400).json({ error: 'Code is required for analysis' });
    }

    return handleAiRequest(req, res, '/ai/analyze', () =>
      analyzeCodeAndGenerateQuestions({
        code,
        language: String(req.body?.language || 'html/css/js'),
      })
    );
  });

  router.post('/generate-challenge', async (req, res) => {
    const html = String(req.body?.html || '');
    const css = String(req.body?.css || '');
    const js = String(req.body?.js || '');
    const name = String(req.body?.name || 'Custom Challenge').trim().slice(0, 120);

    if (!html.trim() && !css.trim() && !js.trim()) {
      return res.status(400).json({ error: 'Project code is required' });
    }

    return handleAiRequest(req, res, '/ai/generate-challenge', () =>
      generateRecallChallenge({ name, html, css, js })
    );
  });

  router.post('/generate-chapter-challenge', async (req, res) => {
    const courseId = String(req.body?.courseId || '').trim();
    const courseTitle = String(req.body?.courseTitle || '').trim();
    const chapterTitle = String(req.body?.chapterTitle || '').trim();
    const lessonTitle = String(req.body?.lessonTitle || '').trim();
    const explanation = String(req.body?.explanation || '').trim();
    const example = String(req.body?.example || '').trim();
    const kind = String(req.body?.kind || 'web').trim();
    const backendLanguage = String(req.body?.backendLanguage || 'express').trim();
    const focusPrompt = String(req.body?.focusPrompt || '').trim().slice(0, 200);

    if (!courseTitle && !lessonTitle && !chapterTitle) {
      return res.status(400).json({
        error: 'Course or chapter details are required',
      });
    }

    return handleAiRequest(req, res, '/ai/generate-chapter-challenge', () =>
      generateChapterChallenge({
        courseId,
        courseTitle: courseTitle || 'CodeRecall Course',
        chapterTitle,
        lessonTitle: lessonTitle || chapterTitle || courseTitle,
        explanation,
        example,
        kind,
        backendLanguage,
        focusPrompt,
      })
    );
  });

  router.post('/explain', async (req, res) => {
    const code = String(req.body?.code || '');
    if (!code.trim()) {
      return res.status(400).json({ error: 'Code is required to explain' });
    }
    const language = String(req.body?.language || 'auto').trim();
    const startLine = Number(req.body?.startLine || 1);

    return handleAiRequest(req, res, '/ai/explain', () =>
      explainCodeSection({ code, language, startLine })
    );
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

    return handleAiRequest(req, res, '/ai/followup', () =>
      answerCodeFollowUp({
        code,
        language,
        question,
        lineNumber,
        lineCode,
      })
    );
  });

  return router;
}
