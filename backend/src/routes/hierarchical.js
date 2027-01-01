import express from 'express';
import { requireAuth } from '../middleware/auth.js';
import {
  getConceptById,
  getLanguageTree,
  getRecommendations,
  getUserHierarchyProgress,
  listLanguages,
  submitPracticeAnswer,
  teachConcept,
} from '../services/hierarchicalKnowledgeService.js';

export function createHierarchicalRouter() {
  const router = express.Router();
  router.use(requireAuth);

  router.get('/languages', (_req, res) => {
    res.json({ languages: listLanguages() });
  });

  router.get('/tree/:languageId', (req, res) => {
    const tree = getLanguageTree(String(req.params.languageId || '').toLowerCase());
    if (!tree) {
      return res.status(404).json({ error: 'Language curriculum not found' });
    }
    return res.json(tree);
  });

  router.get('/concepts/:conceptId', (req, res) => {
    const concept = getConceptById(String(req.params.conceptId || ''));
    if (!concept) {
      return res.status(404).json({ error: 'Concept not found' });
    }
    return res.json(concept);
  });

  router.get('/progress', (req, res) => {
    const languageId = req.query.language ? String(req.query.language).toLowerCase() : null;
    return res.json(getUserHierarchyProgress(req.user.id, languageId));
  });

  router.get('/recommendations', (req, res) => {
    const languageId = String(req.query.language || 'dart').toLowerCase();
    const limit = Math.min(10, Math.max(1, Number(req.query.limit || 3)));
    return res.json(getRecommendations(req.user.id, languageId, limit));
  });

  router.post('/teach', async (req, res) => {
    const query = String(req.body?.query || '').trim();
    if (!query) {
      return res.status(400).json({ error: 'query is required' });
    }
    try {
      const plan = await teachConcept({
        userId: req.user.id,
        query,
        language: String(req.body?.language || 'auto'),
        conceptId: req.body?.conceptId ? String(req.body.conceptId) : null,
        level: req.body?.level ? String(req.body.level) : null,
      });
      return res.json(plan);
    } catch (err) {
      return res.status(400).json({ error: err.message });
    }
  });

  router.post('/practice/submit', (req, res) => {
    const conceptId = String(req.body?.conceptId || '').trim();
    const submittedAnswer = String(req.body?.submittedAnswer || '');
    if (!conceptId) {
      return res.status(400).json({ error: 'conceptId is required' });
    }
    const result = submitPracticeAnswer({
      userId: req.user.id,
      conceptId,
      submittedAnswer,
    });
    if (!result) {
      return res.status(404).json({ error: 'Concept or exercise not found' });
    }
    return res.json(result);
  });

  return router;
}
