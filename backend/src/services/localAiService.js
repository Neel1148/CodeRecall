import { env } from '../config/env.js';

export class LocalAiUnavailableError extends Error {
  constructor(message, statusCode = 503) {
    super(message);
    this.name = 'LocalAiUnavailableError';
    this.statusCode = statusCode;
  }
}

const LEVEL_TO_ENDPOINT = {
  hint: '/hint',
  concept: '/explain',
  debug: '/debug',
  solution: '/hint',
};

const LEVEL_INSTRUCTIONS = {
  hint: 'Give ONE concise, encouraging hint pointing the learner in the right direction without giving away the code.',
  concept: 'Explain the underlying concept in 2-3 simple sentences without writing the full solution.',
  debug: 'Identify likely bugs or missing requirements in the user code and suggest what to check.',
  solution: 'Provide a clean, minimal working solution with a brief explanation.',
};

export async function callLocalAI(
  prompt,
  {
    endpoint = '/generate',
    code = '',
    language = 'auto',
    level = 'beginner',
    mode = undefined,
    topic = '',
    confirmSolution = false,
    maxNewTokens = 384,
  } = {}
) {
  const baseUrl = env.localAiUrl || 'http://127.0.0.1:8000';
  let response;
  try {
    response = await fetch(`${baseUrl}${endpoint}`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        prompt,
        code,
        language,
        level,
        mode,
        topic,
        confirm_solution: confirmSolution,
        max_new_tokens: maxNewTokens,
      }),
      signal: AbortSignal.timeout(120000),
    });
  } catch (err) {
    throw new LocalAiUnavailableError(
      `Local AI server is unavailable at ${baseUrl}. Start the Python FastAPI server and try again. (${err?.message || 'connection failed'})`,
      503
    );
  }

  if (!response.ok) {
    let detail = `Local AI error (${response.status})`;
    try {
      const errBody = await response.json();
      if (errBody?.detail) detail = String(errBody.detail);
    } catch {
      // Ignore non-JSON error body
    }
    throw new LocalAiUnavailableError(detail, response.status >= 500 ? 503 : response.status);
  }

  const data = await response.json();
  const text = data?.text?.trim();
  if (!text) {
    throw new LocalAiUnavailableError('Local AI server returned an empty response.', 502);
  }
  return text;
}

export async function generateMentorHint({ level, topic, code, question }) {
  const instruction = LEVEL_INSTRUCTIONS[level] || LEVEL_INSTRUCTIONS.hint;
  const prompt = [
    instruction,
    `Topic: ${topic || 'Web / App Development'}`,
    question ? `Learner question: ${question}` : '',
  ]
    .filter(Boolean)
    .join('\n\n');

  const endpoint = LEVEL_TO_ENDPOINT[level] || '/hint';
  const text = await callLocalAI(prompt, {
    endpoint,
    code: String(code || '').slice(0, 4000),
    topic: String(topic || ''),
    mode: level === 'concept' ? 'explain' : level === 'debug' ? 'debug' : 'hint',
    confirmSolution: level === 'solution',
  });

  return { text, source: 'local' };
}

function extractJsonObject(rawText) {
  const fenced = rawText.match(/```(?:json)?\s*([\s\S]*?)```/i);
  const candidate = fenced ? fenced[1].trim() : rawText.trim();
  const objMatch = candidate.match(/\{[\s\S]*\}/);
  return JSON.parse(objMatch ? objMatch[0] : candidate);
}

export async function analyzeCodeAndGenerateQuestions({ code, language }) {
  const prompt = [
    'Analyze the following code for a Flutter/MERN learner.',
    'Return strict JSON with keys: "summary" (string), "concepts" (array of 2-4 short strings), and "questions" (array of 2 objects with "question" and "answer").',
  ].join('\n\n');

  const rawText = await callLocalAI(prompt, {
    endpoint: '/explain',
    code: String(code || '').slice(0, 4000),
    language: language || 'html/css/js',
    mode: 'explain',
    maxNewTokens: 450,
  });

  try {
    const parsed = extractJsonObject(rawText);
    return {
      summary: String(parsed.summary || rawText),
      concepts: Array.isArray(parsed.concepts) ? parsed.concepts : [],
      questions: Array.isArray(parsed.questions) ? parsed.questions : [],
      source: 'local',
    };
  } catch {
    return {
      summary: rawText,
      concepts: [language || 'Code Analysis'],
      questions: [],
      source: 'local',
    };
  }
}

export async function generateRecallChallenge({ name, html, css, js }) {
  const prompt = [
    'Convert this HTML/CSS/JS project into a deterministic coding recall challenge.',
    'Return strict JSON with keys:',
    '- "title": short string',
    '- "description": 1-sentence string',
    '- "requirements": array of 3-5 concise requirement strings',
    '- "checks": array of 3-5 objects { "id": string, "label": string, "jsAssertion": string } where jsAssertion is a JS function body returning a boolean using document.querySelector/querySelectorAll.',
    `Project name: ${name || 'Custom Challenge'}`,
  ].join('\n\n');

  const combinedCode = [
    html ? `HTML:\n${html.slice(0, 2500)}` : '',
    css ? `CSS:\n${css.slice(0, 2000)}` : '',
    js ? `JS:\n${js.slice(0, 2500)}` : '',
  ]
    .filter(Boolean)
    .join('\n\n');

  const rawText = await callLocalAI(prompt, {
    endpoint: '/challenge',
    code: combinedCode,
    language: 'html/css/js',
    mode: 'challenge',
    maxNewTokens: 512,
  });

  try {
    const parsed = extractJsonObject(rawText);
    const rawChecks = Array.isArray(parsed.checks) ? parsed.checks : [];
    const checks = rawChecks
      .filter(
        (c) =>
          c &&
          typeof c.id === 'string' &&
          typeof c.label === 'string' &&
          typeof c.jsAssertion === 'string' &&
          c.jsAssertion.trim().length > 0
      )
      .slice(0, 6)
      .map((c) => ({
        id: c.id.trim(),
        label: c.label.trim(),
        jsAssertion: c.jsAssertion,
      }));
    const requirements = Array.isArray(parsed.requirements)
      ? parsed.requirements.map((r) => String(r).trim()).filter(Boolean).slice(0, 6)
      : [];
    if (checks.length > 0 && requirements.length > 0) {
      return {
        title: String(parsed.title || name || 'Custom Challenge').trim(),
        description: String(
          parsed.description || 'Rebuild this project from memory.'
        ).trim(),
        requirements,
        checks,
        source: 'local',
      };
    }
  } catch {
    // Fall through to structured error if model output isn't valid JSON
  }

  throw new LocalAiUnavailableError(
    'Local AI could not produce valid challenge JSON. Try again or refine the project code.',
    502
  );
}

export async function explainCodeSection({
  code,
  language = 'auto',
  startLine = 1,
}) {
  const rawLines = String(code || '').replace(/\r\n/g, '\n').split('\n');
  const start = Math.max(1, Number(startLine) || 1);
  const isTrivial = (l) => {
    const t = l.trim();
    return !t || t === '}' || t === '});' || t === ');' || t === '];' || t === '{';
  };
  const activeLines = rawLines
    .map((text, idx) => ({ lineNumber: start + idx, text }))
    .filter((item) => !isTrivial(item.text));

  const numbered = (activeLines.length > 0
    ? activeLines.map((l) => `${l.lineNumber}: ${l.text}`)
    : rawLines.map((l, i) => `${start + i}: ${l}`)
  ).join('\n');

  const prompt = [
    'Briefly explain this code in simple English (1 short sentence summary, <=12 words per line).',
    'Return strict JSON: {"summary": string, "lines": [{"lineNumber": number, "explanation": string}]}.',
    `StartLine: ${start}`,
  ].join('\n\n');

  const dynamicMaxTokens = Math.min(256, Math.max(96, 64 + activeLines.length * 22));
  const rawText = await callLocalAI(prompt, {
    endpoint: '/explain',
    code: numbered.slice(0, 6000),
    language,
    mode: 'explain',
    maxNewTokens: dynamicMaxTokens,
  });

  try {
    const parsed = extractJsonObject(rawText);
    const parsedLines = Array.isArray(parsed.lines) ? parsed.lines : [];
    const byNum = new Map();
    for (const item of parsedLines) {
      if (item && typeof item.lineNumber === 'number') {
        byNum.set(item.lineNumber, String(item.explanation || '').trim());
      }
    }
    const lines = rawLines.map((text, idx) => {
      const lineNumber = start + idx;
      const fallback = !text.trim()
        ? 'Blank line separating sections.'
        : isTrivial(text)
          ? 'Closes or opens a code block.'
          : `Line ${lineNumber} in ${language}.`;
      return {
        lineNumber,
        code: text,
        explanation: byNum.get(lineNumber) || fallback,
      };
    });
    return {
      summary: String(
        parsed.summary || `Explained ${rawLines.length} line(s) of ${language} code.`
      ).trim(),
      lines,
      source: 'local',
    };
  } catch {
    return {
      summary: rawText,
      lines: rawLines.map((text, idx) => ({
        lineNumber: start + idx,
        code: text,
        explanation: idx === 0 ? rawText : '',
      })),
      source: 'local',
    };
  }
}

export async function answerCodeFollowUp({
  code,
  language = 'auto',
  question,
  lineNumber = null,
  lineCode = '',
}) {
  const prompt = [
    'Answer a learner follow-up question about their code in simple English (2-4 sentences).',
    lineNumber ? `Focused line ${lineNumber}: ${lineCode}` : '',
    `Question: ${question}`,
  ]
    .filter(Boolean)
    .join('\n\n');

  const answer = await callLocalAI(prompt, {
    endpoint: '/explain',
    code: String(code || '').slice(0, 4000),
    language,
    mode: 'explain',
  });

  return { answer, source: 'local' };
}

export async function generateChapterChallenge({
  courseTitle,
  chapterTitle,
  lessonTitle,
  explanation,
  example,
  kind = 'web',
  backendLanguage = 'express',
  focusPrompt = '',
}) {
  const normalizedKind = ['web', 'flutter', 'backend'].includes(kind) ? kind : 'web';
  const prompt = [
    `Create a coding recall challenge and 2 multiple-choice practice questions for ${courseTitle} (${chapterTitle || lessonTitle}).`,
    focusPrompt ? `Focus: ${focusPrompt}` : '',
    `Explanation: ${(explanation || '').slice(0, 600)}`,
    'Return strict JSON with keys: "title", "description", "requirements" (array), "checks" (array), "practiceQuestions" (array).',
  ]
    .filter(Boolean)
    .join('\n\n');

  const rawText = await callLocalAI(prompt, {
    endpoint: '/challenge',
    code: String(example || '').slice(0, 2000),
    language: normalizedKind === 'flutter' ? 'dart' : normalizedKind === 'backend' ? 'js' : 'html/css/js',
    mode: 'challenge',
    maxNewTokens: 512,
  });

  const parsed = extractJsonObject(rawText);
  return {
    title: String(parsed.title || `${courseTitle}: ${lessonTitle}`).trim(),
    description: String(parsed.description || 'Practice this chapter from memory.').trim(),
    kind: normalizedKind,
    backendLanguage,
    requirements: Array.isArray(parsed.requirements) ? parsed.requirements : [],
    checks: Array.isArray(parsed.checks) ? parsed.checks : [],
    practiceQuestions: Array.isArray(parsed.practiceQuestions) ? parsed.practiceQuestions : [],
    source: 'local',
  };
}
