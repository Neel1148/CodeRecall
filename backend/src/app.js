import express from 'express';
import cors from 'cors';
import { createAcademyRouter } from './routes/academy.js';
import { createAiRouter } from './routes/ai.js';
import { createAuthRouter } from './routes/auth.js';
import { createExecutionRouter } from './routes/execution.js';
import { createHierarchicalRouter } from './routes/hierarchical.js';
import { createLearningRouter } from './routes/learning.js';
import { createProgressRouter } from './routes/progress.js';
import { createProjectsRouter } from './routes/projects.js';
import { env } from './config/env.js';
import { mariadbStore } from './store/mariadbStore.js';
import { mongoStore } from './store/mongoStore.js';

export function createApp({
  store = env.dbClient === 'mongodb' ? mongoStore : mariadbStore,
} = {}) {
  const app = express();
  app.use(cors());
  app.use(express.json({ limit: '1mb' }));

  app.get('/health', (_req, res) => {
    res.json({ ok: true, service: 'coderecall-backend' });
  });

  app.use('/auth', createAuthRouter(store));
  app.use('/learning', createLearningRouter());
  app.use('/api/hierarchy', createHierarchicalRouter());
  app.use('/api', createAcademyRouter(store));
  app.use('/projects', createProjectsRouter(store));
  app.use('/ai', createAiRouter(store));
  app.use('/execution', createExecutionRouter(store));
  app.use('/', createProgressRouter(store));

  return app;
}
