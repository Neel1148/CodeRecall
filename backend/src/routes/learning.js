import express from 'express';
import { LEARNING_PATHS } from '../data/learningPaths.js';

export function createLearningRouter() {
  const router = express.Router();

  router.get('/paths', (_req, res) => {
    res.json({ paths: LEARNING_PATHS });
  });

  return router;
}
