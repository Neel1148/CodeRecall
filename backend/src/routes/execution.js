import express from 'express';
import { requireAuth } from '../middleware/auth.js';

const ALLOWED_LANGUAGES = ['dart', 'flutter_web', 'node', 'express', 'mongodb'];
const MAX_CODE_BYTES = 128 * 1024;

export function createExecutionRouter(store) {
  const router = express.Router();
  router.use(requireAuth);

  router.post('/run', async (req, res) => {
    const language = String(req.body?.language || 'dart').trim();
    const code = String(req.body?.code || '');

    if (!ALLOWED_LANGUAGES.includes(language)) {
      return res.status(400).json({ error: `Unsupported language: ${language}` });
    }
    if (!code.trim()) {
      return res.status(400).json({ error: 'Code is required' });
    }
    if (Buffer.byteLength(code, 'utf8') > MAX_CODE_BYTES) {
      return res.status(400).json({ error: 'Code exceeds 128 KB limit' });
    }

    const job = await store.createExecutionJob(req.user.id, { language, code });
    return res.status(202).json({ job });
  });

  router.get('/:id', async (req, res) => {
    const job = await store.getExecutionJob(req.user.id, req.params.id);
    if (!job) {
      return res.status(404).json({ error: 'Execution job not found' });
    }
    return res.json({ job });
  });

  return router;
}
