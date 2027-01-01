import crypto from 'node:crypto';

const LANGUAGE_PATTERNS = [
  ['javascript', /\b(javascript|js|es6|promise|async\/await|dom)\b/i],
  ['react', /\b(react|reactjs|jsx|useState|useEffect|useReducer|component)\b/i],
  ['flutter', /\b(flutter|scaffold|widget|statelesswidget|statefulwidget|materialapp)\b/i],
  ['dart', /\b(dart|pubspec|null safety|future<)\b/i],
  ['python', /\b(python|pip|django|flask|def\s+)\b/i],
  ['java', /\b(java|jvm|system\.out|public static void main)\b/i],
  ['html', /\b(html|html5|semantic tag|<nav|<div)\b/i],
  ['css', /\b(css|flexbox|css grid|media query)\b/i],
  ['nodejs', /\b(node\.?js|nodejs|express|middleware|npm)\b/i],
  ['mongodb', /\b(mongodb|mongo|mongoose|nosql|collection)\b/i],
];

const REDACTED_KEYS = /key|token|password|secret|authorization|cookie/i;

export function createConversationId() {
  return `conv-${crypto.randomBytes(6).toString('hex')}`;
}

export function detectQuestionLanguage(text) {
  const s = String(text || '');
  for (const [lang, pattern] of LANGUAGE_PATTERNS) {
    if (pattern.test(s)) return lang;
  }
  return null;
}

export function normalizeHistory(history, currentQuestion = '', maxTurns = 8) {
  if (!Array.isArray(history)) return [];
  const cleaned = [];
  for (const item of history) {
    if (!item || typeof item !== 'object') continue;
    const role = item.role === 'assistant' || item.role === 'model' ? 'assistant' : item.role === 'user' ? 'user' : null;
    const content = String(item.content ?? item.text ?? '').trim();
    if (!role || !content) continue;
    // Strip exact consecutive duplicates
    const prev = cleaned[cleaned.length - 1];
    if (prev && prev.role === role && prev.content === content) continue;
    cleaned.push({ role, content: content.slice(0, 2500) });
  }

  // Drop trailing duplicate of the current user question if caller already appended it
  const latest = String(currentQuestion || '').trim();
  if (
    latest &&
    cleaned.length > 0 &&
    cleaned[cleaned.length - 1].role === 'user' &&
    cleaned[cleaned.length - 1].content === latest
  ) {
    cleaned.pop();
  }

  return cleaned.slice(-maxTurns);
}

export function getPreviousAssistantMessage(history) {
  for (let i = history.length - 1; i >= 0; i -= 1) {
    if (history[i].role === 'assistant') {
      return history[i].content;
    }
  }
  return '';
}

export function classifyUserIntent(question, { hasCode = false, hasHistory = false, currentLanguage = 'auto' } = {}) {
  const raw = String(question || '').trim();
  const q = raw.toLowerCase();
  if (!q) return 'general_followup';

  if (
    /\b(do not understand|don't understand|dont understand|didn't understand|didnt understand|not understand|not clear|still unclear|what are you saying|what do you mean|confused|don't get it|dont get it|makes no sense|lost me|explain again|say that again)\b/i.test(q)
  ) {
    return 'clarify_confusion';
  }

  if (
    /\b(simple english|simple words|in simple|simpler|eli5|like i'?m (?:5|five|a beginner)|plain english|easy words|easier way|beginner friendly|easier to understand)\b/i.test(q)
  ) {
    return 'simplify';
  }

  if (/\b(another example|different example|one more example|second example|more examples)\b/i.test(q)) {
    return 'another_example';
  }

  if (/\b(give (?:me )?(?:an )?example|show (?:me )?(?:an )?example|example please|with an example|for example|can you give an example)\b/i.test(q)) {
    return 'example';
  }

  if (/\b(are you sure|double check|is that (?:right|correct|true)|is this (?:right|correct)|that'?s wrong|that looks wrong|you sure)\b/i.test(q)) {
    return 'recheck';
  }

  if (/\b(line[\s-]+by[\s-]+line|each line|every line|one line at a time|step[\s-]+by[\s-]+step)\b/i.test(q)) {
    return 'line_by_line';
  }

  if (
    /\b(why (?:is|are|do|does|would|should)|what is the purpose|why use|why this|why is this used|why is it used|why do we need)\b/i.test(q)
  ) {
    return 'why';
  }

  if (
    /\b(explain (?:this|the|these|my) (?:code|block|lines?|snippet)|explain me|can you explain|please explain|what does (?:this|the|these|line) .*(?:do|mean)|what is this|what are these|what do these do)\b/i.test(q)
  ) {
    return 'explain_code';
  }

  const referencesCurrentContext = /\b(this|these|that|it|above|previous|here|line|lines|block|code|snippet|my )\b/i.test(q);
  const questionLang = detectQuestionLanguage(q);
  const explicitLanguageSwitch =
    questionLang &&
    currentLanguage &&
    currentLanguage !== 'auto' &&
    questionLang !== currentLanguage.toLowerCase();

  if (
    explicitLanguageSwitch ||
    (!referencesCurrentContext && /^(what is|what are|who is|how does|how do|define|difference between|tell me about)\b/i.test(q))
  ) {
    return 'new_topic';
  }

  if (hasCode && !hasHistory) return 'explain_code';
  return 'general_followup';
}

export function shouldAttachCodeContext(intent, question, hasCode) {
  if (!hasCode) return false;
  if (intent === 'new_topic') return false;
  const q = String(question || '').toLowerCase();
  if (/\b(this|these|line|lines|block|code|snippet|import|here|above)\b/i.test(q)) {
    return true;
  }
  return ['explain_code', 'why', 'line_by_line', 'clarify_confusion', 'simplify', 'recheck', 'example', 'another_example'].includes(intent);
}

export function buildFollowUpSystemPrompt() {
  return [
    'You are CodeRecall AI, a clear, accurate, beginner-friendly coding tutor.',
    'Follow these rules strictly:',
    '1. Always prioritize and directly answer the user\'s LATEST message.',
    '2. Read the previous conversation messages before answering follow-up questions.',
    '3. Never invent code, filenames, classes, methods, variables, or project architecture the user did not supply.',
    '4. Never assume concepts (such as Scaffold, AppBar, Card, or Material Design) exist in the user\'s code unless they appear in the supplied code.',
    '5. Clearly distinguish between the user\'s actual code and illustrative examples.',
    '6. If the user says they do not understand: acknowledge the confusion warmly, re-explain ONLY the previous concept/code in simpler English without heavy jargon, give ONE tiny step-by-step example, and ask if they understand before moving on.',
    '7. Do NOT repeat the previous explanation verbatim without adding clarity.',
    '8. Do NOT output an 11-part tutorial template or unrelated sections for short follow-up questions.',
    '9. If the user asks about a brand-new topic, answer that new topic directly without dragging in unrelated old code.',
    '10. If a question is genuinely ambiguous, ask one short clarification question.',
  ].join('\n');
}

export function buildFollowUpUserPrompt({
  intent,
  question,
  language,
  code,
  lineNumber,
  lineCode,
  previousAssistant,
}) {
  const directives = {
    clarify_confusion:
      'Task: The learner did NOT understand your previous reply. Acknowledge their confusion briefly, explain ONLY the exact previous concept or selected code in simpler everyday English (no heavy jargon), show ONE tiny beginner-friendly example step by step, and end by asking if that makes sense.',
    simplify:
      'Task: Rewrite ONLY the previous explanation (or selected code meaning) in very simple English using familiar everyday words and a short analogy.',
    example:
      'Task: Provide ONE short, clear example of the EXACT concept discussed previously (no unrelated concepts) and explain it step by step.',
    another_example:
      'Task: Provide a DIFFERENT, simple example of the EXACT same concept from the previous message. Do not repeat the earlier example.',
    why:
      'Task: Explain clearly why the selected code or concept is used (its practical purpose) in 2-4 simple sentences.',
    line_by_line:
      'Task: Explain ONLY the supplied code lines one line at a time in simple English.',
    recheck:
      'Task: Double-check the previous AI explanation against the actual code and language facts. Honestly correct anything wrong or unclear.',
    new_topic:
      'Task: The user is asking about a NEW topic. Answer this new question directly and ignore any unrelated earlier code or topic.',
    explain_code:
      'Task: Explain ONLY the supplied code accurately in simple beginner-friendly English. Cover: (1) what the key syntax/keyword means (for example, what `import` does if these are imports), (2) why it is used, and (3) what each specific line/package/statement in the supplied block does. Clearly mark any unknown custom/local package path instead of guessing its internals.',
    general_followup:
      'Task: Answer the user\'s latest question directly and concisely using the conversation context when relevant.',
  };

  const parts = [directives[intent] || directives.general_followup];
  if (language && language !== 'auto') {
    parts.push(`Language: ${language}`);
  }
  if (previousAssistant && ['clarify_confusion', 'simplify', 'example', 'another_example', 'recheck'].includes(intent)) {
    parts.push(`Previous AI explanation (for context only—do not copy verbatim):\n${previousAssistant.slice(0, 1200)}`);
  }
  if (lineNumber && lineCode) {
    parts.push(`Selected Code Block (starting at line ${lineNumber}):\n${lineCode.slice(0, 2500)}`);
  } else if (code) {
    parts.push(`Selected Code Context:\n${code.slice(0, 2500)}`);
  }
  parts.push(`Latest User Message:\n${question.trim()}`);
  return parts.join('\n\n');
}

function normalizeForSimilarity(text) {
  return String(text || '')
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function jaccardSimilarity(a, b) {
  const tokensA = new Set(normalizeForSimilarity(a).split(' ').filter((w) => w.length > 2));
  const tokensB = new Set(normalizeForSimilarity(b).split(' ').filter((w) => w.length > 2));
  if (tokensA.size === 0 || tokensB.size === 0) return 0;
  let intersection = 0;
  for (const t of tokensA) {
    if (tokensB.has(t)) intersection += 1;
  }
  return intersection / (tokensA.size + tokensB.size - intersection);
}

const KNOWN_HALLUCINATED_CONCEPTS = [
  '12-point design system',
  'material design',
  'scaffold(',
  'appbar(',
  'elevatedbutton(',
  'compile-time immutable field',
  'dart2js',
  'future.value(42)',
  'dio.read(',
];

export function validateAiResponse(answer, { intent, history = [], code = '', question = '' } = {}) {
  const trimmed = String(answer || '').trim();
  const errors = [];
  const warnings = [];

  if (!trimmed) {
    errors.push('empty_response');
    return { ok: false, errors, warnings };
  }

  const previousAssistant = getPreviousAssistantMessage(history);
  if (
    ['clarify_confusion', 'simplify'].includes(intent) &&
    !previousAssistant &&
    !String(code || '').trim()
  ) {
    warnings.push('missing_context');
  }

  if (
    previousAssistant &&
    ['clarify_confusion', 'simplify', 'another_example'].includes(intent)
  ) {
    const sim = jaccardSimilarity(trimmed, previousAssistant);
    if (sim >= 0.85) {
      errors.push('repeated_response');
    }
  }

  // Catch ungrounded template leaks (like dumping Scaffold / 12-Point Design System when user asked about imports)
  if (['clarify_confusion', 'simplify', 'why', 'line_by_line', 'recheck', 'example', 'another_example', 'explain_code'].includes(intent)) {
    const lowerAnswer = trimmed.toLowerCase();
    const groundTruth = `${code}\n${previousAssistant}\n${question}`.toLowerCase();
    for (const term of KNOWN_HALLUCINATED_CONCEPTS) {
      if (term === 'material design' && groundTruth.includes('material.dart')) {
        continue;
      }
      if (lowerAnswer.includes(term) && !groundTruth.includes(term.replace('(', ''))) {
        errors.push(`off_topic_template:${term}`);
      }
    }
  }

  // Catch forced 11-part tutorial format leaking into confusion/simplification turns
  if (
    ['clarify_confusion', 'simplify'].includes(intent) &&
    /1\.\s*\*\*topic name/i.test(trimmed) &&
    /10\.\s*\*\*common mistakes/i.test(trimmed)
  ) {
    errors.push('unprompted_tutorial_template');
  }

  return {
    ok: errors.length === 0,
    errors,
    warnings,
  };
}

function sanitizeMeta(meta) {
  const out = {};
  for (const [k, v] of Object.entries(meta || {})) {
    if (REDACTED_KEYS.test(k)) {
      out[k] = '[REDACTED]';
    } else if (typeof v === 'string' && v.length > 240) {
      out[k] = `${v.slice(0, 240)}...`;
    } else {
      out[k] = v;
    }
  }
  return out;
}

export function logAiEvent(event, meta = {}) {
  if (process.env.NODE_ENV === 'test') return;
  console.info(JSON.stringify({
    scope: 'coderecall-ai',
    event,
    ts: new Date().toISOString(),
    ...sanitizeMeta(meta),
  }));
}
