import mongoose from 'mongoose';
import { env } from './config/env.js';
import { createApp } from './app.js';

async function start() {
  await mongoose.connect(env.mongodbUri);
  console.log('Connected to MongoDB');

  const app = createApp();
  app.listen(env.port, () => {
    console.log(`CodeRecall API listening on http://localhost:${env.port}`);
  });
}

start().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});
