import express from 'express';
import { requireAuth } from '../middleware/auth.js';

export function createProgressRouter(store) {
  const router = express.Router();
  router.use(requireAuth);

  router.post('/recall/submit', async (req, res) => {
    const topicId = String(req.body?.topicId || 'navbar').trim();
    const passed = Number(req.body?.passed ?? 0);
    const total = Number(req.body?.total ?? 1);
    const hintsUsed = Number(req.body?.hintsUsed ?? 0);

    if (total <= 0 || passed < 0 || passed > total) {
      return res.status(400).json({ error: 'Invalid passed/total counts' });
    }

    const result = await store.recordRecallSubmission(req.user.id, {
      topicId,
      passed,
      total,
      hintsUsed,
    });
    return res.status(201).json(result);
  });

  router.get('/progress', async (req, res) => {
    const progress = await store.getProgress(req.user.id);
    return res.json(progress);
  });

  return router;
}
