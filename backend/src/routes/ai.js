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
    if (err && typeof err.statusCode === 'number' && err.statusCode >= 400 && err.statusCode < 600) {
      return res.status(err.statusCode).json({ error: err.message || 'AI request failed.' });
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
    const selectedCode = String(req.body?.selectedCode || '');
    const language = String(req.body?.language || 'auto').trim();
    const lineNumber =
      typeof req.body?.lineNumber === 'number' ? req.body.lineNumber : null;
    const lineCode = String(req.body?.lineCode || '');
    const conversationId = String(req.body?.conversationId || '').trim();
    const history = Array.isArray(req.body?.history) ? req.body.history : [];

    return handleAiRequest(req, res, '/ai/followup', () =>
      answerCodeFollowUp({
        code,
        selectedCode,
        language,
        question,
        lineNumber,
        lineCode,
        conversationId,
        history,
      })
    );
  });

  async function proxyPython(res, path, method = 'GET', body = undefined) {
    const baseUrl = env.localAiUrl || 'http://127.0.0.1:8000';
    try {
      const response = await fetch(`${baseUrl}${path}`, {
        method,
        headers: { 'Content-Type': 'application/json' },
        body: body !== undefined ? JSON.stringify(body) : undefined,
        signal: AbortSignal.timeout(30000),
      });
      const data = await response.json().catch(() => ({}));
      return res.status(response.status).json(data);
    } catch (err) {
      return res.status(503).json({
        error: `Local AI server unavailable at ${baseUrl}: ${err?.message || 'connection failed'}`,
      });
    }
  }

  router.post('/verify-code', (req, res) =>
    proxyPython(res, '/verify-code', 'POST', {
      language: String(req.body?.language || 'javascript'),
      code: String(req.body?.code || ''),
      expected_output: req.body?.expectedOutput ?? null,
      run_execution: req.body?.runExecution !== false,
    })
  );

  router.post('/feedback/report', (req, res) =>
    proxyPython(res, '/feedback/report', 'POST', {
      user_id: String(req.user?.id || 'default-learner'),
      question: String(req.body?.question || ''),
      ai_response: String(req.body?.aiResponse || req.body?.ai_response || ''),
      error_category: String(req.body?.errorCategory || 'inaccurate_explanation'),
      language: String(req.body?.language || 'auto'),
      topic: String(req.body?.topic || ''),
      candidate_correction: String(req.body?.candidateCorrection || ''),
    })
  );

  router.get('/feedback/list', (req, res) => {
    const status = req.query.status ? `?status=${encodeURIComponent(String(req.query.status))}` : '';
    return proxyPython(res, `/feedback/list${status}`, 'GET');
  });

  router.get('/training/status', (_req, res) => proxyPython(res, '/training/status', 'GET'));
  router.post('/training/start', (_req, res) => proxyPython(res, '/training/start', 'POST', {}));
  router.post('/training/stop', (_req, res) => proxyPython(res, '/training/stop', 'POST', {}));
  router.post('/training/evaluate', (_req, res) => proxyPython(res, '/training/evaluate', 'POST', {}));
  router.post('/training/switch-version', (req, res) =>
    proxyPython(res, '/training/switch-version', 'POST', {
      version: String(req.body?.version || ''),
    })
  );

  return router;
}
