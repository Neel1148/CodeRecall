import { env } from '../config/env.js';
import * as geminiService from './geminiService.js';
import * as localAiService from './localAiService.js';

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

export function explainCodeSection(args) {
  return getProvider().explainCodeSection(args);
}

export function answerCodeFollowUp(args) {
  return getProvider().answerCodeFollowUp(args);
}
