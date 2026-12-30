import { env } from '../config/env.js';

const LEVEL_INSTRUCTIONS = {
  hint: 'Give ONE concise, encouraging hint pointing the learner in the right direction without giving away the code.',
  concept: 'Explain the underlying concept in 2-3 simple sentences without writing the full solution.',
  debug: 'Identify likely bugs or missing requirements in the user code and suggest what to check.',
  solution: 'Provide a clean, minimal working solution with a brief explanation.',
};

async function callGemini(prompt) {
  if (!env.geminiApiKey) {
    return null;
  }

  const url = `https://generativelanguage.googleapis.com/v1beta/models/${env.geminiModel}:generateContent?key=${encodeURIComponent(env.geminiApiKey)}`;
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: { temperature: 0.4, maxOutputTokens: 700 },
    }),
  });

  if (!res.ok) {
    throw new Error(`Gemini API error (${res.status})`);
  }
  const data = await res.json();
  return data?.candidates?.[0]?.content?.parts?.[0]?.text?.trim() || null;
}

export async function generateMentorHint({ level, topic, code, question }) {
  const instruction = LEVEL_INSTRUCTIONS[level] || LEVEL_INSTRUCTIONS.hint;
  const prompt = [
    'You are the CodeRecall AI Mentor for Flutter & MERN learners.',
    instruction,
    `Topic: ${topic || 'Web / App Development'}`,
    question ? `Learner question: ${question}` : '',
    code ? `Current code:\n${code.slice(0, 4000)}` : '',
  ]
    .filter(Boolean)
    .join('\n\n');

  const geminiText = await callGemini(prompt).catch(() => null);
  if (geminiText) {
    return { text: geminiText, source: 'gemini' };
  }

  // Deterministic offline/no-key fallback
  const fallbackByLevel = {
    hint: `Hint for ${topic || 'this task'}: Break the problem into structure (HTML/widgets), styling/layout, and event/state logic. Start with the smallest working piece first.`,
    concept: `Concept (${topic || 'core idea'}): Focus on how state or CSS classes change when the user interacts with an element, and keep your selectors or widget keys predictable.`,
    debug: `Debug checklist: Verify element selectors/class names match exactly, check the Console for runtime errors, and confirm your event listener or state update is wired.`,
    solution: `Reference approach for ${topic || 'this task'}: Define the semantic structure first, add responsive layout rules, and toggle an active/open class on click.`,
  };

  return {
    text: fallbackByLevel[level] || fallbackByLevel.hint,
    source: 'fallback',
  };
}

export async function analyzeCodeAndGenerateQuestions({ code, language }) {
  const prompt = [
    'Analyze the following code for a Flutter/MERN learner.',
    'Return strict JSON with keys: "summary" (string), "concepts" (array of 2-4 short strings), and "questions" (array of 2 objects with "question" and "answer").',
    `Language: ${language || 'html/css/js'}`,
    `Code:\n${(code || '').slice(0, 4000)}`,
  ].join('\n\n');

  const geminiText = await callGemini(prompt).catch(() => null);
  if (geminiText) {
    try {
      const cleaned = geminiText.replace(/```json|```/g, '').trim();
      const parsed = JSON.parse(cleaned);
      return {
        summary: String(parsed.summary || ''),
        concepts: Array.isArray(parsed.concepts) ? parsed.concepts : [],
        questions: Array.isArray(parsed.questions) ? parsed.questions : [],
        source: 'gemini',
      };
    } catch {
      // Fall through to structured fallback if model output isn't valid JSON
    }
  }

  const lower = (code || '').toLowerCase();
  const concepts = [];
  if (lower.includes('<nav') || lower.includes('flex')) {
    concepts.push('Semantic HTML & Flexbox');
  }
  if (lower.includes('@media')) {
    concepts.push('Responsive Media Queries');
  }
  if (lower.includes('addeventlistener') || lower.includes('usestate')) {
    concepts.push('Event Handling & State');
  }
  if (concepts.length === 0) {
    concepts.push('Code Structure & Syntax');
  }

  return {
    summary: `Identified ${concepts.length} core concept(s) in your ${language || 'code'}.`,
    concepts,
    questions: [
      {
        question: `Why is "${concepts[0]}" important in this snippet?`,
        answer: 'It keeps structure, styling, or state predictable and maintainable.',
      },
      {
        question: 'What would happen if the main event or selector failed to match?',
        answer: 'The interactive state change would not trigger when the user clicks.',
      },
    ],
    source: 'fallback',
  };
}

function buildFallbackChallenge({ name, html, css, js }) {
  const lowerHtml = (html || '').toLowerCase();
  const lowerCss = (css || '').toLowerCase();
  const lowerJs = (js || '').toLowerCase();

  const requirements = [];
  const checks = [];

  if (lowerHtml.includes('<nav')) {
    requirements.push('Include a <nav> element for navigation');
    checks.push({
      id: 'has-nav',
      label: 'Contains a <nav> element',
      jsAssertion: 'return document.querySelector("nav") !== null;',
    });
  }
  if (lowerHtml.includes('<form')) {
    requirements.push('Include a <form> element');
    checks.push({
      id: 'has-form',
      label: 'Contains a <form> element',
      jsAssertion: 'return document.querySelector("form") !== null;',
    });
  }
  if (lowerHtml.includes('<button')) {
    requirements.push('Include at least one interactive <button>');
    checks.push({
      id: 'has-button',
      label: 'Contains a <button> element',
      jsAssertion: 'return document.querySelector("button") !== null;',
    });
  }
  if (lowerHtml.includes('<input')) {
    requirements.push('Include an <input> field');
    checks.push({
      id: 'has-input',
      label: 'Contains an <input> element',
      jsAssertion: 'return document.querySelector("input") !== null;',
    });
  }
  if (lowerHtml.includes('<h1') || lowerHtml.includes('<h2') || lowerHtml.includes('<h3')) {
    requirements.push('Include a heading element (<h1>-<h3>)');
    checks.push({
      id: 'has-heading',
      label: 'Contains a heading element',
      jsAssertion: 'return document.querySelector("h1, h2, h3") !== null;',
    });
  }
  if (lowerCss.includes('@media')) {
    requirements.push('Include a responsive @media query in CSS');
    checks.push({
      id: 'has-media-query',
      label: 'Includes a @media CSS rule',
      jsAssertion:
        'return Array.from(document.querySelectorAll("style")).some((s) => /@media\\s*\\(/i.test(s.textContent || ""));',
    });
  }
  if (lowerCss.includes('display: flex') || lowerCss.includes('display:flex')) {
    requirements.push('Use Flexbox (display: flex) in CSS');
    checks.push({
      id: 'uses-flexbox',
      label: 'Uses Flexbox in CSS',
      jsAssertion:
        'return Array.from(document.querySelectorAll("style")).some((s) => /display\\s*:\\s*flex/i.test(s.textContent || ""));',
    });
  }
  if (lowerCss.includes('display: grid') || lowerCss.includes('display:grid')) {
    requirements.push('Use CSS Grid (display: grid) in CSS');
    checks.push({
      id: 'uses-grid',
      label: 'Uses CSS Grid in CSS',
      jsAssertion:
        'return Array.from(document.querySelectorAll("style")).some((s) => /display\\s*:\\s*grid/i.test(s.textContent || ""));',
    });
  }
  if (lowerJs.includes('addeventlistener')) {
    requirements.push('Wire interactive behavior with addEventListener in JS');
  }

  if (checks.length === 0) {
    requirements.push('Render visible content inside the document body');
    checks.push({
      id: 'has-content',
      label: 'Renders non-empty content',
      jsAssertion: 'return (document.body.textContent || "").trim().length > 0 || document.body.children.length > 0;',
    });
  }

  const title = (name || 'Custom Challenge').trim() || 'Custom Challenge';
  return {
    title,
    description: `Rebuild "${title}" from memory and pass all DOM checks.`,
    requirements: requirements.slice(0, 5),
    checks: checks.slice(0, 5),
    source: 'fallback',
  };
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
    `HTML:\n${(html || '').slice(0, 2500)}`,
    `CSS:\n${(css || '').slice(0, 2000)}`,
    `JS:\n${(js || '').slice(0, 2500)}`,
  ].join('\n\n');

  const geminiText = await callGemini(prompt).catch(() => null);
  if (geminiText) {
    try {
      const cleaned = geminiText.replace(/```json|```/g, '').trim();
      const parsed = JSON.parse(cleaned);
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
          source: 'gemini',
        };
      }
    } catch {
      // Fall through to deterministic fallback
    }
  }

  return buildFallbackChallenge({ name, html, css, js });
}

function explainLineFallback(lineText, language) {
  const t = lineText.trim();
  if (!t) return 'Blank line separating sections.';
  if (t.startsWith('//') || t.startsWith('#') || t.startsWith('/*')) {
    return 'A comment explaining the code for humans; ignored at runtime.';
  }
  if (/^import\s+/.test(t)) {
    return 'Imports a module or package so its functions can be used here.';
  }
  if (/^(const|let|var|final)\s+/.test(t)) {
    return 'Declares a variable to store a value in memory.';
  }
  if (/^function\s+|=>\s*\{/.test(t)) {
    return 'Defines a reusable function or callback.';
  }
  if (/^if\s*\(/.test(t)) {
    return 'Checks a condition and runs the block only when it is true.';
  }
  if (/^(for|while)\s*\(/.test(t)) {
    return 'Starts a loop to repeat actions over multiple items.';
  }
  if (/^return\b/.test(t)) {
    return 'Returns a result from the current function.';
  }
  if (/console\.log|print\(/.test(t)) {
    return 'Prints output to the console for inspection.';
  }
  if (/addEventListener|onPressed|onClick/.test(t)) {
    return 'Attaches an event handler that runs when the user interacts.';
  }
  if (/^<\/?[a-zA-Z]/.test(t)) {
    return 'Defines an HTML/UI element in the page structure.';
  }
  if (t === '}' || t === '});' || t === ');') {
    return 'Closes the current code block or call.';
  }
  return `Executes this ${language || 'code'} statement.`;
}

async function explainSingleChunk({
  rawLines,
  language = 'auto',
  startLine = 1,
}) {
  const start = Math.max(1, Number(startLine) || 1);

  const prompt = [
    'Explain this code section in simple English for a learner.',
    'Return strict JSON with keys: "summary" (1-2 simple sentences) and "lines" (array of { "lineNumber": number, "explanation": string } covering EVERY line starting at startLine).',
    `Language: ${language}`,
    `StartLine: ${start}`,
    rawLines.map((l, i) => `${start + i}: ${l}`).join('\n'),
  ].join('\n\n');

  const geminiText = await callGemini(prompt).catch(() => null);
  if (geminiText) {
    try {
      const cleaned = geminiText.replace(/```json|```/g, '').trim();
      const parsed = JSON.parse(cleaned);
      const parsedLines = Array.isArray(parsed.lines) ? parsed.lines : [];
      const byNum = new Map();
      for (const item of parsedLines) {
        if (item && typeof item.lineNumber === 'number') {
          byNum.set(item.lineNumber, String(item.explanation || '').trim());
        }
      }
      const lines = rawLines.map((text, idx) => {
        const lineNumber = start + idx;
        return {
          lineNumber,
          code: text,
          explanation:
            byNum.get(lineNumber) || explainLineFallback(text, language),
        };
      });
      return {
        summary: String(
          parsed.summary ||
            `Explained ${rawLines.length} line(s) of ${language} code.`
        ).trim(),
        lines,
        source: 'gemini',
      };
    } catch {
      // Fall through to deterministic fallback
    }
  }

  const lines = rawLines.map((text, idx) => ({
    lineNumber: start + idx,
    code: text,
    explanation: explainLineFallback(text, language),
  }));

  const nonEmptyCount = rawLines.filter((l) => l.trim().length > 0).length;
  return {
    summary: `This ${language} section has ${nonEmptyCount} active line(s) (lines ${start}-${start + rawLines.length - 1}).`,
    lines,
    source: 'fallback',
  };
}

export async function explainCodeSection({
  code,
  language = 'auto',
  startLine = 1,
}) {
  const rawLines = String(code || '').replace(/\r\n/g, '\n').split('\n');
  const start = Math.max(1, Number(startLine) || 1);
  const chunkSize = 25;

  if (rawLines.length <= chunkSize || !env.geminiApiKey) {
    return explainSingleChunk({ rawLines, language, startLine: start });
  }

  const summaries = [];
  const allLines = [];
  let source = 'fallback';
  for (let i = 0; i < rawLines.length; i += chunkSize) {
    const chunk = rawLines.slice(i, i + chunkSize);
    const res = await explainSingleChunk({
      rawLines: chunk,
      language,
      startLine: start + i,
    });
    if (res.summary) summaries.push(res.summary);
    allLines.push(...res.lines);
    if (res.source === 'gemini') source = 'gemini';
  }

  return {
    summary: summaries.join(' '),
    lines: allLines,
    source,
  };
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
    `Language: ${language}`,
    lineNumber ? `Focused line ${lineNumber}: ${lineCode}` : '',
    `Question: ${question}`,
    `Code:\n${String(code || '').slice(0, 4000)}`,
  ]
    .filter(Boolean)
    .join('\n\n');

  const geminiText = await callGemini(prompt).catch(() => null);
  if (geminiText) {
    return { answer: geminiText, source: 'gemini' };
  }

  const lineCtx = lineNumber
    ? `On line ${lineNumber} (${lineCode.trim() || 'empty line'}), `
    : '';
  return {
    answer: `${lineCtx}${explainLineFallback(lineCode || code, language)} In ${language}, this works together with the surrounding lines to produce the expected behavior.`,
    source: 'fallback',
  };
}
