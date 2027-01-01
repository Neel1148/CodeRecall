import { env } from '../config/env.js';
import {
  buildFollowUpSystemPrompt,
  buildFollowUpUserPrompt,
  classifyUserIntent,
  createConversationId,
  detectQuestionLanguage,
  getPreviousAssistantMessage,
  logAiEvent,
  normalizeHistory,
  shouldAttachCodeContext,
  validateAiResponse,
} from './aiConversation.js';

const LEVEL_INSTRUCTIONS = {
  hint: 'Give ONE concise, encouraging hint pointing the learner in the right direction without giving away the code.',
  concept: 'Explain the underlying concept in 2-3 simple sentences without writing the full solution.',
  debug: 'Identify likely bugs or missing requirements in the user code and suggest what to check.',
  solution: 'Provide a clean, minimal working solution with a brief explanation.',
};

async function callGemini(
  prompt,
  {
    maxOutputTokens = 700,
    systemInstruction = undefined,
    history = [],
    temperature = 0.3,
  } = {}
) {
  if (!env.geminiApiKey) {
    return null;
  }

  const contents = [];
  for (const msg of history) {
    contents.push({
      role: msg.role === 'assistant' ? 'model' : 'user',
      parts: [{ text: msg.content }],
    });
  }
  contents.push({ role: 'user', parts: [{ text: prompt }] });

  const body = {
    contents,
    generationConfig: { temperature, maxOutputTokens },
  };
  if (systemInstruction) {
    body.systemInstruction = { parts: [{ text: systemInstruction }] };
  }

  const url = `https://generativelanguage.googleapis.com/v1beta/models/${env.geminiModel}:generateContent?key=${encodeURIComponent(env.geminiApiKey)}`;
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });

  if (!res.ok) {
    const err = new Error(`Gemini API error (${res.status})`);
    err.statusCode = res.status;
    throw err;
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

function isTrivialLine(lineText) {
  const t = lineText.trim();
  return !t || t === '}' || t === '});' || t === ');' || t === '];' || t === '{';
}

async function explainSingleChunk({
  rawLines,
  language = 'auto',
  startLine = 1,
}) {
  const start = Math.max(1, Number(startLine) || 1);
  const activeLines = rawLines
    .map((text, idx) => ({ lineNumber: start + idx, text }))
    .filter((item) => !isTrivialLine(item.text));

  if (activeLines.length === 0) {
    return {
      summary: `Blank or structural ${language} lines.`,
      lines: rawLines.map((text, idx) => ({
        lineNumber: start + idx,
        code: text,
        explanation: explainLineFallback(text, language),
      })),
      source: 'fallback',
    };
  }

  const prompt = [
    'Briefly explain this code in simple English (1 short sentence for summary, <=12 words per line).',
    'Return strict JSON: {"summary": string, "lines": [{"lineNumber": number, "explanation": string}]} for the listed lines only.',
    `Language: ${language}`,
    activeLines.map((l) => `${l.lineNumber}: ${l.text}`).join('\n'),
  ].join('\n\n');

  const maxOutputTokens = Math.min(450, Math.max(150, 80 + activeLines.length * 24));
  const geminiText = await callGemini(prompt, { maxOutputTokens }).catch(() => null);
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

  const chunks = [];
  for (let i = 0; i < rawLines.length; i += chunkSize) {
    chunks.push({
      chunk: rawLines.slice(i, i + chunkSize),
      startLine: start + i,
    });
  }

  const results = await Promise.all(
    chunks.map(({ chunk, startLine: chunkStart }) =>
      explainSingleChunk({
        rawLines: chunk,
        language,
        startLine: chunkStart,
      })
    )
  );

  const summaries = [];
  const allLines = [];
  let source = 'fallback';
  for (const res of results) {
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
  code = '',
  selectedCode = '',
  language = 'auto',
  question,
  lineNumber = null,
  lineCode = '',
  conversationId = '',
  history = [],
}) {
  const convId = conversationId || createConversationId();
  const normalizedHistory = normalizeHistory(history, question, 8);
  const previousAssistant = getPreviousAssistantMessage(normalizedHistory);

  const effectiveCode = String(selectedCode || lineCode || code || '').trim();
  const intent = classifyUserIntent(question, {
    hasCode: Boolean(effectiveCode),
    hasHistory: normalizedHistory.length > 0,
    currentLanguage: language,
  });

  const attachCode = shouldAttachCodeContext(intent, question, Boolean(effectiveCode));
  const codeForPrompt = attachCode ? effectiveCode.slice(0, 2500) : '';
  const detectedLang = intent === 'new_topic' ? (detectQuestionLanguage(question) || 'auto') : (language || 'auto');

  const prompt = buildFollowUpUserPrompt({
    intent,
    question,
    language: detectedLang,
    code: codeForPrompt,
    lineNumber: attachCode ? lineNumber : null,
    lineCode: attachCode && lineCode ? lineCode.slice(0, 2500) : '',
    previousAssistant,
  });

  logAiEvent('followup_request', {
    provider: 'gemini',
    model: env.geminiModel,
    conversationId: convId,
    intent,
    language: detectedLang,
    historyCount: normalizedHistory.length,
    attachCode,
    codeChars: codeForPrompt.length,
    question,
  });

  if (env.geminiApiKey) {
    const answer = await callGemini(prompt, {
      systemInstruction: buildFollowUpSystemPrompt(),
      history: normalizedHistory,
      temperature: ['clarify_confusion', 'simplify', 'recheck'].includes(intent) ? 0.2 : 0.3,
      maxOutputTokens: ['clarify_confusion', 'simplify', 'why'].includes(intent) ? 450 : 700,
    });

    if (!answer) {
      const err = new Error('Gemini returned an empty response. Please retry.');
      err.statusCode = 502;
      throw err;
    }

    const validation = validateAiResponse(answer, {
      intent,
      history: normalizedHistory,
      code: codeForPrompt,
      question,
    });

    logAiEvent('followup_response', {
      provider: 'gemini',
      model: env.geminiModel,
      conversationId: convId,
      intent,
      validationOk: validation.ok,
      errors: validation.errors,
      warnings: validation.warnings,
      responseChars: answer.length,
    });

    return {
      answer,
      source: 'gemini',
      conversationId: convId,
      intent,
      validation,
    };
  }

  // Clear, honest no-key fallback (never fabricates unrelated concepts)
  let answer;
  if (intent === 'clarify_confusion' || intent === 'simplify') {
    answer = previousAssistant
      ? 'No live AI provider is configured to rewrite the previous explanation right now. Please add a Gemini API key or start the local AI server, then tap Retry.'
      : 'No live AI provider is configured right now, and there is no previous explanation to simplify. Please configure the AI provider and retry.';
  } else {
    const lineCtx = attachCode && lineNumber
      ? `On line ${lineNumber} (${lineCode.trim() || 'empty line'}), `
      : '';
    answer = `${lineCtx}${explainLineFallback(codeForPrompt || question, detectedLang)} (Note: live AI provider is not configured on the backend.)`;
  }

  logAiEvent('followup_fallback', {
    provider: 'fallback',
    conversationId: convId,
    intent,
    reason: 'missing_api_key',
  });

  return {
    answer,
    source: 'fallback',
    conversationId: convId,
    intent,
    validation: { ok: true, errors: [], warnings: ['fallback_no_api_key'] },
  };
}

export async function generateLessonPractice({
  trackTitle = 'CodeRecall',
  chapterTitle = '',
  title = '',
  exercise = '',
  practiceKind = 'web',
  practiceKeywords = [],
  focusPrompt = '',
}) {
  const topicLabel = (focusPrompt || '').trim() || chapterTitle || title || trackTitle;
  const kw = Array.isArray(practiceKeywords) && practiceKeywords.length > 0
    ? practiceKeywords
    : [topicLabel];

  return {
    title: `${trackTitle}: ${topicLabel} Practice`,
    description: exercise || `Practice ${topicLabel} in ${trackTitle}.`,
    requirements: [
      `Apply ${topicLabel} concepts`,
      ...kw.slice(0, 2).map((k) => `Include ${k} in your solution`),
    ],
    checks:
      practiceKind === 'flutter' || practiceKind === 'backend'
        ? [
            {
              id: 'topic-check',
              label: `Uses ${kw[0]} in solution`,
              jsAssertion: '',
              expectedOutput: String(kw[0]),
            },
          ]
        : [
            {
              id: 'has-content',
              label: 'Renders visible output',
              jsAssertion:
                'return (document.body.textContent || "").trim().length > 0 || document.body.children.length > 0;',
            },
          ],
    practiceQuestions: [
      {
        question: `What is the main goal of "${topicLabel}" in ${trackTitle}?`,
        options: [
          `Apply ${kw[0]} cleanly and predictably`,
          'Avoid modular code',
          'Ignore state and edge cases',
          'Hardcode all outputs',
        ],
        correctIndex: 0,
        explanation: `${topicLabel} helps you write clean, maintainable ${trackTitle} code.`,
      },
    ],
    source: 'fallback',
  };
}

function buildFallbackChapterChallenge({
  courseId = 'flutter',
  courseTitle = 'Flutter',
  chapterTitle = '',
  lessonTitle = '',
  explanation = '',
  example = '',
  kind = 'web',
  backendLanguage = 'express',
  focusPrompt = '',
}) {
  const topic = focusPrompt.trim() || lessonTitle || chapterTitle || courseTitle;
  const normalizedKind = ['web', 'flutter', 'backend'].includes(kind) ? kind : 'web';

  if (normalizedKind === 'flutter') {
    const isState =
      /riverpod|consumer|state|ref\.watch/i.test(`${topic} ${explanation}`) ||
      courseId === 'flutter' && /riverpod/i.test(lessonTitle);
    const isLayout = /row|column|expanded|layout|stack/i.test(`${topic} ${explanation}`);
    const isList = /list|card|tile/i.test(`${topic} ${explanation}`);

    const checks = [
      {
        id: 'valid-dart-structure',
        label: 'Valid Dart syntax & Widget build() method',
        jsAssertion: '',
        expectedOutput: 'Widget build\\(',
      },
      {
        id: 'has-widget-class',
        label: isState
          ? 'Defines a ConsumerWidget or StatefulWidget'
          : 'Defines a StatelessWidget or StatefulWidget',
        jsAssertion: '',
        expectedOutput: isState
          ? 'ConsumerWidget|StatefulWidget'
          : 'StatelessWidget|StatefulWidget',
      },
      {
        id: 'has-chapter-widgets',
        label: isLayout
          ? 'Uses Row, Column, or Expanded layout widgets'
          : isList
            ? 'Uses ListView or Card widgets'
            : 'Uses Scaffold, Card, or Text widgets',
        jsAssertion: '',
        expectedOutput: isLayout
          ? 'Row\\(|Column\\(|Expanded\\('
          : isList
            ? 'ListView|Card\\('
            : 'Scaffold\\(|Card\\(|Text\\(',
      },
    ];

    return {
      title: `${courseTitle}: ${topic}`,
      description: `Build a Flutter widget from memory for "${topic}".`,
      kind: 'flutter',
      backendLanguage: 'express',
      requirements: [
        isState
          ? 'Extend ConsumerWidget (or StatefulWidget) and implement build()'
          : 'Extend StatelessWidget or StatefulWidget and implement Widget build(BuildContext context)',
        isLayout
          ? 'Arrange UI with Column, Row, and Expanded widgets'
          : 'Use Material widgets like Scaffold, Card, Text, or ElevatedButton',
        focusPrompt.trim()
          ? `Include custom focus: ${focusPrompt.trim()}`
          : `Apply concepts from ${chapterTitle || lessonTitle}`,
      ],
      checks,
      referenceHtml: '',
      referenceCss: '',
      referenceJs:
        example ||
        'class PracticeWidget extends StatelessWidget {\n  const PracticeWidget({super.key});\n\n  @override\n  Widget build(BuildContext context) {\n    return Scaffold(\n      appBar: AppBar(title: const Text("Practice")),\n      body: const Center(child: Card(child: Padding(padding: EdgeInsets.all(16), child: Text("Hello Widget")))),\n    );\n  }\n}',
      practiceQuestions: [
        {
          question: `In ${courseTitle} (${chapterTitle || lessonTitle}), what is the purpose of Widget build(BuildContext context)?`,
          options: [
            'It describes the part of the user interface represented by the widget',
            'It compiles Dart code to SQL',
            'It starts an Express HTTP server',
            'It deletes unused state variables',
          ],
          correctIndex: 0,
          explanation: 'build() returns the widget subtree that Flutter renders for this widget.',
        },
        {
          question: `When practicing "${topic}", when does Flutter re-run build()?`,
          options: [
            'Only once when the phone boots',
            'When state changes via setState() or watched providers update',
            'Every millisecond on a background thread',
            'Never after first render',
          ],
          correctIndex: 1,
          explanation: 'Calling setState() or updating a watched provider schedules a rebuild.',
        },
      ],
      source: 'fallback',
    };
  }

  if (normalizedKind === 'backend') {
    const isMongo = courseId === 'mongodb' || backendLanguage === 'mongodb';
    return {
      title: `${courseTitle}: ${topic}`,
      description: `Write a ${courseTitle} script from memory for "${topic}".`,
      kind: 'backend',
      backendLanguage: backendLanguage || (isMongo ? 'mongodb' : 'express'),
      requirements: [
        'Execute without runtime errors (exit code 0)',
        isMongo
          ? 'Query or filter documents and print JSON output with console.log'
          : 'Define route/handler logic and print expected JSON output with console.log',
        focusPrompt.trim()
          ? `Address custom focus: ${focusPrompt.trim()}`
          : `Demonstrate ${chapterTitle || lessonTitle}`,
      ],
      checks: [
        {
          id: 'exit-zero',
          label: 'Runs cleanly with exit code 0',
          jsAssertion: '',
          expectedOutput: '',
        },
        {
          id: 'has-output',
          label: 'Prints structured JSON or status output',
          jsAssertion: '',
          expectedOutput: '\\{.*\\}|ok|200|items',
        },
      ],
      referenceHtml: '',
      referenceCss: '',
      referenceJs:
        example ||
        'console.log(JSON.stringify({ ok: true, topic: "practice", status: 200 }));',
      practiceQuestions: [
        {
          question: `In ${courseTitle} (${chapterTitle || lessonTitle}), why is input validation important before processing?`,
          options: [
            'It prevents malformed payloads and returns clear 400 errors early',
            'It disables JSON parsing',
            'It skips authentication',
            'It slows down database indexes',
          ],
          correctIndex: 0,
          explanation: 'Validating inputs early protects handlers and databases from invalid data.',
        },
        {
          question: `Which HTTP status code indicates a client sent invalid or missing request fields?`,
          options: ['200 OK', '400 Bad Request', '301 Moved', '503 Unavailable'],
          correctIndex: 1,
          explanation: '400 Bad Request signals a client validation error.',
        },
      ],
      source: 'fallback',
    };
  }

  // Web (HTML / CSS / JS / React)
  const needsGrid = /grid/i.test(`${topic} ${explanation}`);
  const needsForm = /form|input|box model|validation/i.test(`${topic} ${explanation}`);
  const checks = [
    {
      id: 'has-content',
      label: 'Renders visible semantic HTML content',
      jsAssertion:
        'return (document.body.textContent || "").trim().length > 0 && document.body.children.length > 0;',
    },
    needsForm
      ? {
          id: 'has-form-controls',
          label: 'Includes form/input or button controls',
          jsAssertion:
            'return document.querySelector("form, input, button") !== null;',
        }
      : {
          id: 'has-interactive-or-nav',
          label: 'Includes semantic container or interactive element',
          jsAssertion:
            'return document.querySelector("nav, main, section, .card, button") !== null;',
        },
    needsGrid
      ? {
          id: 'uses-grid-css',
          label: 'Uses CSS Grid in <style>',
          jsAssertion:
            'return Array.from(document.querySelectorAll("style")).some((s) => /display\\s*:\\s*grid/i.test(s.textContent || ""));',
        }
      : {
          id: 'uses-css-rules',
          label: 'Includes CSS styling rules',
          jsAssertion:
            'return Array.from(document.querySelectorAll("style")).some((s) => (s.textContent || "").trim().length > 10);',
        },
  ];

  return {
    title: `${courseTitle}: ${topic}`,
    description: `Build a web component from memory for "${topic}".`,
    kind: 'web',
    backendLanguage: 'express',
    requirements: [
      'Use semantic HTML elements for structure',
      needsGrid ? 'Style layout with CSS Grid (display: grid)' : 'Apply clean CSS layout and spacing',
      focusPrompt.trim()
        ? `Include custom focus: ${focusPrompt.trim()}`
        : `Demonstrate ${chapterTitle || lessonTitle}`,
    ],
    checks,
    referenceHtml:
      '<section class="card">\n  <h2>Practice Task</h2>\n  <p>Built from memory.</p>\n  <button class="action-btn">Run</button>\n</section>',
    referenceCss:
      '.card { padding: 16px; border: 2px solid #27324a; border-radius: 8px; }\n.action-btn { margin-top: 8px; padding: 8px 12px; }',
    referenceJs:
      'const btn = document.querySelector(".action-btn");\nif (btn) btn.addEventListener("click", () => btn.classList.toggle("active"));',
    practiceQuestions: [
      {
        question: `In ${courseTitle} (${chapterTitle || lessonTitle}), why prefer semantic HTML tags over generic <div>s?`,
        options: [
          'They improve accessibility, SEO, and code readability',
          'They make JavaScript run 10x faster',
          'They remove the need for CSS',
          'They automatically connect to MongoDB',
        ],
        correctIndex: 0,
        explanation: 'Semantic tags convey meaning to assistive tech, browsers, and developers.',
      },
      {
        question: `What is the cleanest way to wire a click handler in modern JavaScript?`,
        options: [
          'element.addEventListener("click", handler)',
          'element.onTap = handler',
          'window.click(element)',
          'document.listen("click")',
        ],
        correctIndex: 0,
        explanation: 'addEventListener supports multiple listeners without overwriting existing handlers.',
      },
    ],
    source: 'fallback',
  };
}

export async function generateChapterChallenge({
  courseId,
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
    `Create a coding recall challenge and 2 multiple-choice practice questions for a learner studying ${courseTitle} (${chapterTitle || lessonTitle}).`,
    focusPrompt ? `Learner custom focus: ${focusPrompt}` : '',
    `Lesson explanation: ${(explanation || '').slice(0, 800)}`,
    `Lesson example:\n${(example || '').slice(0, 800)}`,
    'Return strict JSON with keys:',
    '- "title": short string',
    '- "description": 1-sentence string',
    '- "requirements": array of 3-4 concise strings',
    normalizedKind === 'web'
      ? '- "checks": array of 3 objects { "id": string, "label": string, "jsAssertion": string } where jsAssertion is a JS function body returning a boolean.'
      : '- "checks": array of 3 objects { "id": string, "label": string, "expectedOutput": string } where expectedOutput is a regex pattern.',
    '- "practiceQuestions": array of 2 objects { "question": string, "options": array of 4 strings, "correctIndex": number, "explanation": string }',
  ]
    .filter(Boolean)
    .join('\n\n');

  const geminiText = await callGemini(prompt).catch(() => null);
  if (geminiText) {
    try {
      const cleaned = geminiText.replace(/```json|```/g, '').trim();
      const parsed = JSON.parse(cleaned);
      const rawChecks = Array.isArray(parsed.checks) ? parsed.checks : [];
      const checks = rawChecks
        .filter((c) => c && typeof c.id === 'string' && typeof c.label === 'string')
        .slice(0, 5)
        .map((c) => ({
          id: c.id.trim(),
          label: c.label.trim(),
          jsAssertion: typeof c.jsAssertion === 'string' ? c.jsAssertion : '',
          expectedOutput: typeof c.expectedOutput === 'string' ? c.expectedOutput : undefined,
        }))
        .filter((c) =>
          normalizedKind === 'web'
            ? c.jsAssertion.trim().length > 0
            : (c.expectedOutput || '').trim().length > 0 || c.id === 'valid-dart-structure' || c.id === 'exit-zero'
        );

      const requirements = Array.isArray(parsed.requirements)
        ? parsed.requirements.map((r) => String(r).trim()).filter(Boolean).slice(0, 5)
        : [];
      const practiceQuestions = Array.isArray(parsed.practiceQuestions)
        ? parsed.practiceQuestions
            .filter(
              (q) =>
                q &&
                typeof q.question === 'string' &&
                Array.isArray(q.options) &&
                q.options.length >= 2 &&
                typeof q.correctIndex === 'number'
            )
            .slice(0, 3)
        : [];

      if (checks.length > 0 && requirements.length > 0) {
        const fallback = buildFallbackChapterChallenge({
          courseId,
          courseTitle,
          chapterTitle,
          lessonTitle,
          explanation,
          example,
          kind: normalizedKind,
          backendLanguage,
          focusPrompt,
        });
        return {
          title: String(parsed.title || fallback.title).trim(),
          description: String(parsed.description || fallback.description).trim(),
          kind: normalizedKind,
          backendLanguage: backendLanguage || fallback.backendLanguage,
          requirements,
          checks,
          referenceHtml: fallback.referenceHtml,
          referenceCss: fallback.referenceCss,
          referenceJs: fallback.referenceJs,
          practiceQuestions:
            practiceQuestions.length > 0 ? practiceQuestions : fallback.practiceQuestions,
          source: 'gemini',
        };
      }
    } catch {
      // Fall through to deterministic fallback
    }
  }

  return buildFallbackChapterChallenge({
    courseId,
    courseTitle,
    chapterTitle,
    lessonTitle,
    explanation,
    example,
    kind: normalizedKind,
    backendLanguage,
    focusPrompt,
  });
}
