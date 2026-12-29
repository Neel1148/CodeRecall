import express from 'express';
import cors from 'cors';
import { createAiRouter } from './routes/ai.js';
import { createAuthRouter } from './routes/auth.js';
import { createExecutionRouter } from './routes/execution.js';
import { createLearningRouter } from './routes/learning.js';
import { createProgressRouter } from './routes/progress.js';
import { createProjectsRouter } from './routes/projects.js';
import { mongoStore } from './store/mongoStore.js';

export function createApp({ store = mongoStore } = {}) {
  const app = express();
  app.use(cors());
  app.use(express.json({ limit: '1mb' }));

  app.get('/health', (_req, res) => {
    res.json({ ok: true, service: 'coderecall-backend' });
  });

  app.use('/auth', createAuthRouter(store));
  app.use('/learning', createLearningRouter());
  app.use('/projects', createProjectsRouter(store));
  app.use('/ai', createAiRouter(store));
  app.use('/execution', createExecutionRouter(store));
  app.use('/', createProgressRouter(store));

  return app;
}
