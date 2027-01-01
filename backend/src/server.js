import mongoose from 'mongoose';
import { env } from './config/env.js';
import { createApp } from './app.js';
import { mariadbStore } from './store/mariadbStore.js';
import {
  getLanUrls,
  publishDiscoveryUrls,
  startAdbReverseWatcher,
} from './utils/mobileConnectivity.js';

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
    const lanUrls = getLanUrls(env.port);
    if (lanUrls.length > 0) {
      console.log(`CodeRecall LAN URL(s): ${lanUrls.join(', ')}`);
      if (env.tunnelDiscoveryUrl) {
        void publishDiscoveryUrls(env.tunnelDiscoveryUrl, lanUrls, {
          title: 'CodeRecall LAN',
        });
        const lanTimer = setInterval(() => {
          void publishDiscoveryUrls(env.tunnelDiscoveryUrl, getLanUrls(env.port), {
            title: 'CodeRecall LAN',
          });
        }, 20 * 60 * 1000);
        if (typeof lanTimer.unref === 'function') lanTimer.unref();
      }
    }
    startAdbReverseWatcher(env.port);
  });
}

start().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});
