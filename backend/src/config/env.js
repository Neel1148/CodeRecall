import dotenv from 'dotenv';

dotenv.config();

export const env = {
  port: Number(process.env.PORT || 4000),
  dbClient: (process.env.DB_CLIENT || 'mariadb').toLowerCase(),
  mariadbHost: process.env.MARIADB_HOST || '127.0.0.1',
  mariadbPort: Number(process.env.MARIADB_PORT || 3306),
  mariadbUser: process.env.MARIADB_USER || 'root',
  mariadbPassword: process.env.MARIADB_PASSWORD || '',
  mariadbDatabase: process.env.MARIADB_DATABASE || 'coderecall',
  mongodbUri: process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/coderecall',
  jwtSecret:
    process.env.JWT_SECRET ||
    (process.env.NODE_ENV === 'production'
      ? (() => {
          throw new Error('JWT_SECRET must be set in production');
        })()
      : 'coderecall-dev-secret-change-me'),
  nodeEnv: process.env.NODE_ENV || 'development',
  tunnelDiscoveryUrl: process.env.TUNNEL_DISCOVERY_URL || '',
  geminiApiKey: process.env.GEMINI_API_KEY || '',
  geminiModel: process.env.GEMINI_MODEL || 'gemini-2.5-flash',
  aiProvider: (process.env.AI_PROVIDER || 'gemini').toLowerCase(),
  localAiUrl: (process.env.LOCAL_AI_URL || 'http://127.0.0.1:8000').replace(/\/+$/, ''),
  aiDailyLimit: Number(
    (process.env.AI_PROVIDER || '').toLowerCase() === 'local'
      ? process.env.LOCAL_AI_DAILY_LIMIT || process.env.AI_DAILY_LIMIT || 100
      : process.env.AI_DAILY_LIMIT || 20
  ),
};
