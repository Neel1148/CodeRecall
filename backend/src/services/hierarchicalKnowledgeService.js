import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { env } from '../config/env.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const GRAPH_PATH = path.resolve(
  __dirname,
  '../../../coderecall-ai/knowledge_db/knowledge_graph.json'
);
const MASTERY_PATH = path.resolve(
  __dirname,
  '../../../coderecall-ai/knowledge_db/user_mastery.json'
);

const MASTERY_THRESHOLD = 0.75;

const LANGUAGE_ALIASES = {
  java: 'java',
  javascript: 'javascript',
  js: 'javascript',
  html: 'html',
  css: 'css',
  react: 'react',
  reactjs: 'react',
  node: 'nodejs',
  nodejs: 'nodejs',
  'node.js': 'nodejs',
  express: 'nodejs',
  mongodb: 'mongodb',
  mongo: 'mongodb',
  mongoose: 'mongodb',
  dart: 'dart',
  flutter: 'flutter',
};

let cachedGraph = null;
const userMasteryStore = new Map(); // userId -> Map<conceptId, MasteryRecord>
let masteryLoaded = false;

function ensureMasteryLoaded() {
  if (masteryLoaded) return;
  masteryLoaded = true;
  try {
    if (fs.existsSync(MASTERY_PATH)) {
      const parsed = JSON.parse(fs.readFileSync(MASTERY_PATH, 'utf8'));
      for (const [uid, concepts] of Object.entries(parsed || {})) {
        const inner = new Map();
        for (const [cid, rec] of Object.entries(concepts || {})) {
          inner.set(cid, rec);
        }
        userMasteryStore.set(uid, inner);
      }
    }
  } catch {
    // Ignore corrupt mastery cache and start clean
  }
}

function persistMastery() {
  try {
    const out = {};
    for (const [uid, map] of userMasteryStore.entries()) {
      out[uid] = Object.fromEntries(map.entries());
    }
    fs.mkdirSync(path.dirname(MASTERY_PATH), { recursive: true });
    fs.writeFileSync(MASTERY_PATH, JSON.stringify(out, null, 2), 'utf8');
  } catch {
    // Non-fatal persistence error
  }
}

function loadKnowledgeGraph() {
  if (cachedGraph) return cachedGraph;
  const raw = fs.readFileSync(GRAPH_PATH, 'utf8');
  const parsed = JSON.parse(raw);

  const conceptMap = new Map();
  const conceptsByLanguage = new Map();

  for (const lang of parsed.languages || []) {
    const langConcepts = [];
    for (const subj of lang.subjects || []) {
      for (const topic of subj.topics || []) {
        for (const sub of topic.subtopics || []) {
          for (const c of sub.concepts || []) {
            const hydrated = {
              ...c,
              subject_title: subj.title,
              topic_title: topic.title,
              subtopic_title: sub.title,
            };
            conceptMap.set(c.concept_id, hydrated);
            langConcepts.push(hydrated);
          }
        }
      }
    }
    conceptsByLanguage.set(lang.language_id, langConcepts);
  }

  cachedGraph = {
    stats: parsed.stats || {},
    languages: parsed.languages || [],
    conceptMap,
    conceptsByLanguage,
  };
  return cachedGraph;
}

function getUserMasteryMap(userId) {
  ensureMasteryLoaded();
  const key = String(userId || 'default-learner');
  if (!userMasteryStore.has(key)) {
    userMasteryStore.set(key, new Map());
  }
  return userMasteryStore.get(key);
}

function getConceptMastery(userId, conceptId) {
  const map = getUserMasteryMap(userId);
  return (
    map.get(conceptId) || {
      user_id: String(userId),
      concept_id: conceptId,
      mastery_score: 0,
      is_mastered: false,
      correct_attempts: 0,
      incorrect_attempts: 0,
      total_attempts: 0,
      explained_count: 0,
    }
  );
}

export function listLanguages() {
  const { languages } = loadKnowledgeGraph();
  return languages.map((l) => ({
    language_id: l.language_id,
    name: l.name,
    description: l.description,
  }));
}

export function getLanguageTree(languageId) {
  const { languages } = loadKnowledgeGraph();
  return languages.find((l) => l.language_id === languageId) || null;
}

export function getConceptById(conceptId) {
  const { conceptMap } = loadKnowledgeGraph();
  return conceptMap.get(conceptId) || null;
}

function detectLanguage(query, explicitLanguage = 'auto') {
  if (explicitLanguage && explicitLanguage.toLowerCase() !== 'auto') {
    const mapped = LANGUAGE_ALIASES[explicitLanguage.toLowerCase().trim()];
    if (mapped) return mapped;
  }
  const tokens = String(query || '')
    .toLowerCase()
    .split(/[^a-z0-9.+]+/);
  for (const tok of tokens) {
    if (LANGUAGE_ALIASES[tok]) return LANGUAGE_ALIASES[tok];
  }
  return 'dart';
}

function findConceptByQuery(query, languageId) {
  const { conceptsByLanguage } = loadKnowledgeGraph();
  const concepts = conceptsByLanguage.get(languageId) || [];
  if (concepts.length === 0) return null;

  const q = String(query || '').trim().toLowerCase();
  for (const c of concepts) {
    if (c.concept_id.toLowerCase() === q || c.title.toLowerCase() === q) {
      return c;
    }
  }

  const tokens = q.replace(/[-_]/g, ' ').split(/\s+/).filter((t) => t.length > 1);
  let best = concepts[0];
  let bestScore = 0;

  for (const c of concepts) {
    const haystack = `${c.title} ${c.topic_title} ${c.subtopic_title} ${c.explanation}`.toLowerCase();
    let score = 0;
    for (const tok of tokens) {
      if (c.title.toLowerCase().includes(tok) || c.topic_title.toLowerCase().includes(tok)) {
        score += 3;
      } else if (haystack.includes(tok)) {
        score += 1;
      }
    }
    if (score > bestScore) {
      bestScore = score;
      best = c;
    }
  }
  return best;
}

export function getUserHierarchyProgress(userId, languageId = null) {
  const { conceptMap, conceptsByLanguage } = loadKnowledgeGraph();
  const concepts = languageId
    ? conceptsByLanguage.get(languageId) || []
    : Array.from(conceptMap.values());

  const completedIds = [];
  const weakConcepts = [];
  let correctAnswers = 0;
  let incorrectAnswers = 0;
  let practiceAttempts = 0;

  for (const c of concepts) {
    const m = getConceptMastery(userId, c.concept_id);
    correctAnswers += m.correct_attempts;
    incorrectAnswers += m.incorrect_attempts;
    practiceAttempts += m.total_attempts;

    if (m.is_mastered) {
      completedIds.push(c.concept_id);
    } else if (
      m.total_attempts > 0 &&
      (m.mastery_score < MASTERY_THRESHOLD || m.incorrect_attempts > m.correct_attempts)
    ) {
      weakConcepts.push({
        concept_id: c.concept_id,
        title: c.title,
        topic_title: c.topic_title,
        mastery_score: m.mastery_score,
        incorrect_attempts: m.incorrect_attempts,
      });
    }
  }

  const totalConcepts = concepts.length;
  const progressPercent = totalConcepts
    ? Number(((completedIds.length / totalConcepts) * 100).toFixed(1))
    : 0;

  return {
    user_id: String(userId),
    language_id: languageId,
    completed_concept_ids: completedIds,
    completed_count: completedIds.length,
    total_concepts: totalConcepts,
    progress_percent: progressPercent,
    correct_answers: correctAnswers,
    incorrect_answers: incorrectAnswers,
    practice_attempts: practiceAttempts,
    weak_concepts: weakConcepts,
  };
}

export function getRecommendations(userId, languageId, limit = 3) {
  const { conceptsByLanguage } = loadKnowledgeGraph();
  const progress = getUserHierarchyProgress(userId, languageId);
  const masteredSet = new Set(progress.completed_concept_ids);
  const recommendations = [];

  for (const w of progress.weak_concepts.slice(0, limit)) {
    recommendations.push({
      concept_id: w.concept_id,
      title: w.title,
      topic_title: w.topic_title,
      reason: `Reinforce weak concept (mastery ${Math.round(w.mastery_score * 100)}%) before advancing.`,
      priority: 'reinforce',
    });
  }

  if (recommendations.length < limit) {
    const concepts = conceptsByLanguage.get(languageId) || [];
    for (const c of concepts) {
      if (
        masteredSet.has(c.concept_id) ||
        recommendations.some((r) => r.concept_id === c.concept_id)
      ) {
        continue;
      }
      const prereqsMet = (c.prerequisite_ids || []).every((p) => masteredSet.has(p));
      if (prereqsMet) {
        recommendations.push({
          concept_id: c.concept_id,
          title: c.title,
          topic_title: c.topic_title,
          reason: 'All prerequisites mastered; ready for next step.',
          priority: 'next_unlocked',
        });
        if (recommendations.length >= limit) break;
      }
    }
  }

  return {
    language_id: languageId,
    progress_percent: progress.progress_percent,
    weak_concepts: progress.weak_concepts,
    recommendations,
  };
}

export async function teachConcept({
  userId,
  query,
  language = 'auto',
  conceptId = null,
  level = null,
}) {
  const { conceptMap } = loadKnowledgeGraph();
  const resolvedLang = detectLanguage(query, language);
  const targetConcept = conceptId
    ? conceptMap.get(conceptId)
    : findConceptByQuery(query, resolvedLang);

  if (!targetConcept) {
    throw new Error(`No concepts found for language '${resolvedLang}'`);
  }

  const progress = getUserHierarchyProgress(userId, resolvedLang);
  const inferredLevel =
    level ||
    (progress.progress_percent >= 65
      ? 'advanced'
      : progress.progress_percent >= 25
        ? 'intermediate'
        : 'beginner');

  const missingPrereqs = [];
  for (const pid of targetConcept.prerequisite_ids || []) {
    const m = getConceptMastery(userId, pid);
    if (!m.is_mastered) {
      const pConcept = conceptMap.get(pid);
      missingPrereqs.push({
        concept_id: pid,
        title: pConcept ? pConcept.title : pid,
        mastery_score: m.mastery_score,
      });
    }
  }

  let taughtConcept = targetConcept;
  let redirectedToPrereq = false;
  if (missingPrereqs.length > 0) {
    const firstMissing = conceptMap.get(missingPrereqs[0].concept_id);
    if (firstMissing) {
      taughtConcept = firstMissing;
      redirectedToPrereq = true;
    }
  }

  // Record explanation viewed ONLY — NEVER marks concept as mastered!
  const map = getUserMasteryMap(userId);
  const existing = getConceptMastery(userId, taughtConcept.concept_id);
  map.set(taughtConcept.concept_id, {
    ...existing,
    explained_count: existing.explained_count + 1,
  });

  const recs = getRecommendations(userId, resolvedLang, 3);
  const ex = taughtConcept.code_examples?.[0] || null;
  const exercise = taughtConcept.exercises?.[0] || null;

  let aiCoachNote = null;
  if (env.aiProvider === 'local') {
    try {
      const baseUrl = env.localAiUrl || 'http://127.0.0.1:8000';
      const res = await fetch(`${baseUrl}/teach`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          user_id: String(userId),
          query,
          language: resolvedLang,
          concept_id: taughtConcept.concept_id,
          level: inferredLevel,
          use_llm: true,
        }),
        signal: AbortSignal.timeout(8000),
      });
      if (res.ok) {
        const data = await res.json();
        aiCoachNote = data.ai_coach_note || null;
      }
    } catch {
      // Grounded Knowledge DB response remains available even when local GPU server is offline.
    }
  }

  return {
    identified_language: resolvedLang,
    identified_subject: taughtConcept.subject_title,
    identified_topic: taughtConcept.topic_title,
    identified_subtopic: taughtConcept.subtopic_title,
    learner_level: inferredLevel,
    requested_concept_id: targetConcept.concept_id,
    taught_concept_id: taughtConcept.concept_id,
    taught_concept_title: taughtConcept.title,
    redirected_to_prerequisite: redirectedToPrereq,
    missing_prerequisites: missingPrereqs,
    explanation: taughtConcept.explanation,
    code_example: ex ? ex.code : '',
    line_by_line: ex ? ex.line_by_line : [],
    expected_output: ex ? ex.expected_output : '',
    real_world_application: taughtConcept.real_world_application,
    practice_exercise: exercise
      ? {
          exercise_id: exercise.exercise_id,
          prompt: exercise.prompt,
          starter_code: exercise.starter_code,
          hints: exercise.hints || [],
        }
      : null,
    weak_concepts: progress.weak_concepts,
    next_recommendations: recs.recommendations,
    ai_coach_note: aiCoachNote,
  };
}

export function submitPracticeAnswer({ userId, conceptId, submittedAnswer }) {
  const { conceptMap } = loadKnowledgeGraph();
  const concept = conceptMap.get(conceptId);
  if (!concept) return null;

  const exercise = concept.exercises?.[0];
  if (!exercise) return null;

  const ansNorm = String(submittedAnswer || '').trim().toLowerCase().replace(/\s+/g, ' ');
  const solNorm = String(exercise.solution || '').trim().toLowerCase().replace(/\s+/g, ' ');

  let isCorrect = false;
  let score = 0;
  let feedback = '';

  if (!ansNorm) {
    feedback = 'Please submit an answer before evaluating.';
  } else if (ansNorm === solNorm) {
    isCorrect = true;
    score = 1.0;
    feedback = 'Exact match! You applied the concept accurately.';
  } else {
    const tokenize = (s) =>
      new Set(
        s
          .replace(/[();{}]/g, ' ')
          .split(/\s+/)
          .filter((t) => t.length > 1)
      );
    const solTokens = tokenize(solNorm);
    const ansTokens = tokenize(ansNorm);
    let overlapCount = 0;
    for (const t of solTokens) {
      if (ansTokens.has(t)) overlapCount += 1;
    }
    const overlap = overlapCount / Math.max(1, solTokens.size);
    if (overlap >= 0.6) {
      isCorrect = true;
      score = Number(Math.min(0.95, 0.7 + overlap * 0.25).toFixed(2));
      feedback = 'Good solution! Your answer covers the key syntax and logic.';
    } else {
      isCorrect = false;
      score = Number((overlap * 0.6).toFixed(2));
      feedback = `Not quite there yet. Hint: ${exercise.hints?.[0] || 'Review the example.'}`;
    }
  }

  const map = getUserMasteryMap(userId);
  const prev = getConceptMastery(userId, conceptId);
  const newCorrect = prev.correct_attempts + (isCorrect ? 1 : 0);
  const newIncorrect = prev.incorrect_attempts + (isCorrect ? 0 : 1);
  const newTotal = prev.total_attempts + 1;
  const newMastery =
    prev.total_attempts === 0
      ? Number(score.toFixed(4))
      : Number((0.4 * prev.mastery_score + 0.6 * score).toFixed(4));
  const isMastered = newMastery >= MASTERY_THRESHOLD && newCorrect >= 1;

  const updatedMastery = {
    ...prev,
    mastery_score: newMastery,
    is_mastered: isMastered,
    correct_attempts: newCorrect,
    incorrect_attempts: newIncorrect,
    total_attempts: newTotal,
  };
  map.set(conceptId, updatedMastery);
  persistMastery();

  const recs = getRecommendations(userId, concept.language_id, 3);
  return {
    concept_id: conceptId,
    is_correct: isCorrect,
    score,
    feedback,
    expected_output: exercise.expected_output,
    mastery: updatedMastery,
    weak_concepts: recs.weak_concepts,
    next_recommendations: recs.recommendations,
  };
}
