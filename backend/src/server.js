import mongoose from 'mongoose';
import { env } from './config/env.js';
import { createApp } from './app.js';
import { mariadbStore } from './store/mariadbStore.js';

async function start() {
  if (env.dbClient === 'mongodb') {
    await mongoose.connect(env.mongodbUri);
    console.log('Connected to MongoDB');
  } else {
    await mariadbStore.init();
    console.log(
      `Connected to MariaDB (${env.mariadbHost}:${env.mariadbPort}/${env.mariadbDatabase})`
    );
  }

  const app = createApp();
  app.listen(env.port, () => {
    console.log(`CodeRecall API listening on http://localhost:${env.port}`);
  });
}

start().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});
