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
