import { env } from '../config/env.js';
import * as geminiService from './geminiService.js';
import * as localAiService from './localAiService.js';

const EXPLAIN_CACHE_MAX = 100;
const EXPLAIN_CACHE_TTL_MS = 10 * 60 * 1000;
const explainCache = new Map();

function getProvider() {
  return env.aiProvider === 'local' ? localAiService : geminiService;
}

export function generateMentorHint(args) {
  return getProvider().generateMentorHint(args);
}

export function analyzeCodeAndGenerateQuestions(args) {
  return getProvider().analyzeCodeAndGenerateQuestions(args);
}

export function generateRecallChallenge(args) {
  return getProvider().generateRecallChallenge(args);
}

export function generateChapterChallenge(args) {
  return getProvider().generateChapterChallenge(args);
}

export async function explainCodeSection(args) {
  const key = `${env.aiProvider}:${args.language || 'auto'}:${args.startLine || 1}:${args.code || ''}`;
  const cached = explainCache.get(key);
  if (cached && Date.now() - cached.ts < EXPLAIN_CACHE_TTL_MS) {
    return { ...cached.value, cached: true };
  }
  const result = await getProvider().explainCodeSection(args);
  if (explainCache.size >= EXPLAIN_CACHE_MAX) {
    const oldestKey = explainCache.keys().next().value;
    if (oldestKey !== undefined) explainCache.delete(oldestKey);
  }
  explainCache.set(key, { value: result, ts: Date.now() });
  return result;
}

export function answerCodeFollowUp(args) {
  return getProvider().answerCodeFollowUp(args);
}
