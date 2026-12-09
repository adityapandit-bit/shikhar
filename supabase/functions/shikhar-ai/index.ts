// SHIKHAR AI — admin assistant for the SHIKHAR learning platform.
//
// Contract with the Flutter app (lib/features/ai/ai_assistant_screen.dart):
//   Request:  POST { "messages": [{ "role": "user" | "assistant", "text": "..." }] }
//   Response: { "reply": string, "proposal"?: object } | { "error": string }
//
// Proposals are DRAFT previews only — the app saves them as unpublished rows
// after an explicit admin confirmation, never directly from this function.
import { createClient } from 'npm:@supabase/supabase-js@2';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const GEMINI_API_KEY = Deno.env.get('GEMINI_API_KEY')!;
// Keep this current — retired Gemini models return 404 and take the assistant down.
const GEMINI_MODEL = Deno.env.get('GEMINI_MODEL') || 'gemini-3.6-flash';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, 'Content-Type': 'application/json' },
  });
}

function friendlyGeminiError(status: number, raw: string): string {
  let detail = raw;
  try {
    const parsed = JSON.parse(raw);
    detail = parsed?.error?.message ?? raw;
  } catch (_) {
    // keep raw text
  }
  detail = String(detail).replace(/\s+/g, ' ').trim().slice(0, 300);
  if (status === 404) {
    return `The configured Gemini model (${GEMINI_MODEL}) is unavailable for this API key. Update the GEMINI_MODEL secret. (${detail})`;
  }
  if (status === 429) {
    return `The AI provider is rate-limiting requests right now. Please wait a moment and try again. (${detail})`;
  }
  return `The AI provider rejected the request (HTTP ${status}). ${detail}`;
}

function extractJsonObject(text: string): Record<string, unknown> | null {
  if (!text) return null;
  let candidate = text.trim();
  const fence = candidate.match(/```(?:json)?\s*([\s\S]*?)```/i);
  if (fence) candidate = fence[1].trim();
  const first = candidate.indexOf('{');
  const last = candidate.lastIndexOf('}');
  if (first === -1 || last === -1 || last <= first) return null;
  try {
    const parsed = JSON.parse(candidate.slice(first, last + 1));
    return parsed && typeof parsed === 'object' && !Array.isArray(parsed)
      ? (parsed as Record<string, unknown>)
      : null;
  } catch (_) {
    return null;
  }
}

function asString(value: unknown, maxLength: number): string {
  return String(value ?? '').trim().slice(0, maxLength);
}

function asInt(value: unknown, fallback: number, min: number, max: number): number {
  const n = Number.parseInt(String(value ?? ''), 10);
  if (Number.isNaN(n)) return fallback;
  return Math.min(max, Math.max(min, n));
}

function normalizeOptionKey(value: unknown): string | null {
  const v = String(value ?? '').trim().toLowerCase();
  if (['a', 'b', 'c', 'd'].includes(v)) return v;
  const first = v.charAt(0);
  return ['a', 'b', 'c', 'd'].includes(first) ? first : null;
}

interface Snapshot {
  classes: Array<{ id: string; name: string }>;
  subjects: Array<{ id: string; name: string; class_id: string | null; class_name: string | null; is_active: boolean | null }>;
  chapters: Array<{ id: string; subject_id: string | null; subject_name: string | null; title: string; chapter_number: number | null; is_published: boolean | null }>;
  topics: Array<{ id: string; chapter_id: string | null; title: string; topic_order: number | null; is_published: boolean | null }>;
  tests: Array<{ id: string; subject_id: string; subject_name: string | null; chapter_id: string | null; chapter_title: string | null; title: string; test_type: string; is_published: boolean }>;
}

function findById<T extends { id: string }>(rows: T[], id: unknown): T | undefined {
  const key = String(id ?? '').trim();
  return UUID_RE.test(key) ? rows.find((row) => row.id === key) : undefined;
}

function fuzzyFind<T>(rows: T[], query: unknown, fields: Array<(row: T) => string | null | undefined>): T | undefined {
  const q = String(query ?? '').trim().toLowerCase();
  if (!q) return undefined;
  const exact = rows.find((row) => fields.some((f) => (f(row) ?? '').trim().toLowerCase() === q));
  if (exact) return exact;
  return rows.find((row) =>
    fields.some((f) => {
      const field = (f(row) ?? '').trim().toLowerCase();
      return field.length > 2 && (field.includes(q) || q.includes(field));
    }),
  );
}

function normalizeProposal(raw: unknown, snapshot: Snapshot): Record<string, unknown> | null {
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return null;
  const proposal = raw as Record<string, unknown>;
  const type = String(proposal.type ?? '').trim();
  const summary = asString(proposal.summary, 500);

  if (type === 'add_topics') {
    const chapter =
      findById(snapshot.chapters, proposal.chapter_id) ??
      fuzzyFind(snapshot.chapters, proposal.chapter_title ?? proposal.chapter, (c) => c.title);
    if (!chapter) return null;
    const topicsRaw = Array.isArray(proposal.topics) ? proposal.topics : [];
    const topics = topicsRaw
      .map((t) => {
        if (!t || typeof t !== 'object') return null;
        const entry = t as Record<string, unknown>;
        const title = asString(entry.title, 200);
        const content = asString(entry.content, 4000);
        return title ? { title, content } : null;
      })
      .filter(Boolean)
      .slice(0, 12);
    if (topics.length === 0) return null;
    return {
      type: 'add_topics',
      chapter_id: chapter.id,
      chapter_title: chapter.title,
      topics,
      summary: summary || `Draft ${topics.length} topic(s) for "${chapter.title}"`,
    };
  }

  if (type === 'add_test') {
    const subject =
      findById(snapshot.subjects, proposal.subject_id) ??
      fuzzyFind(snapshot.subjects, proposal.subject_name ?? proposal.subject, (s) => s.name);
    if (!subject) return null;
    const chapter =
      findById(snapshot.chapters, proposal.chapter_id) ??
      fuzzyFind(
        snapshot.chapters.filter((c) => c.subject_id === subject.id),
        proposal.chapter_title ?? proposal.chapter,
        (c) => c.title,
      );
    const title = asString(proposal.title, 200);
    if (!title) return null;
    const questionsRaw = Array.isArray(proposal.questions) ? proposal.questions : [];
    const questions = questionsRaw
      .map((q) => {
        if (!q || typeof q !== 'object') return null;
        const entry = q as Record<string, unknown>;
        const isMcq = String(entry.type ?? '').toLowerCase() === 'mcq';
        const text = asString(entry.text, 1000);
        if (!text) return null;
        if (isMcq) {
          const rawOptions = entry.options && typeof entry.options === 'object'
            ? (entry.options as Record<string, unknown>)
            : {};
          const options = {
            a: asString(rawOptions.a, 500),
            b: asString(rawOptions.b, 500),
            c: asString(rawOptions.c, 500),
            d: asString(rawOptions.d, 500),
          };
          const correct = normalizeOptionKey(entry.correct);
          if (!options.a || !options.b || !options.c || !options.d || !correct) return null;
          return {
            type: 'mcq',
            text,
            options,
            correct,
            model_answer: null,
            marks: asInt(entry.marks, 1, 1, 10),
          };
        }
        return {
          type: 'written',
          text,
          options: null,
          correct: null,
          model_answer: asString(entry.model_answer, 4000),
          marks: asInt(entry.marks, 5, 1, 20),
        };
      })
      .filter(Boolean)
      .slice(0, 40);
    if (questions.length === 0) return null;
    return {
      type: 'add_test',
      subject_id: subject.id,
      subject_name: subject.name,
      chapter_id: chapter?.id ?? null,
      chapter_title: chapter?.title ?? null,
      title,
      description: asString(proposal.description, 500),
      test_type: asString(proposal.test_type, 50) || 'practice',
      questions,
      summary: summary || `Draft test "${title}" (${questions.length} question(s))`,
    };
  }

  return null;
}

async function loadSnapshot(admin: ReturnType<typeof createClient>): Promise<Snapshot> {
  const [classesRes, subjectsRes, chaptersRes, topicsRes, testsRes] = await Promise.all([
    admin.from('learning_classes').select('id, name').order('name'),
    admin.from('learning_subjects').select('id, name, class_id, is_active').order('name'),
    admin.from('learning_chapters').select('id, subject_id, title, chapter_number, is_published').order('chapter_number'),
    admin.from('learning_topics').select('id, chapter_id, title, topic_order, is_published').order('topic_order'),
    admin.from('learning_tests').select('id, subject_id, chapter_id, title, test_type, is_published'),
  ]);

  for (const res of [classesRes, subjectsRes, chaptersRes, topicsRes, testsRes]) {
    if (res.error) throw new Error(`Failed to read syllabus data: ${res.error.message}`);
  }

  const classById = new Map((classesRes.data ?? []).map((c) => [c.id, c.name]));
  const subjectById = new Map((subjectsRes.data ?? []).map((s) => [s.id, s.name]));
  const chapterById = new Map((chaptersRes.data ?? []).map((c) => [c.id, c.title]));

  return {
    classes: (classesRes.data ?? []).map((c) => ({ id: c.id, name: c.name })),
    subjects: (subjectsRes.data ?? []).map((s) => ({
      id: s.id,
      name: s.name,
      class_id: s.class_id,
      class_name: s.class_id ? classById.get(s.class_id) ?? null : null,
      is_active: s.is_active,
    })),
    chapters: (chaptersRes.data ?? []).map((c) => ({
      id: c.id,
      subject_id: c.subject_id,
      subject_name: c.subject_id ? subjectById.get(c.subject_id) ?? null : null,
      title: c.title,
      chapter_number: c.chapter_number,
      is_published: c.is_published,
    })),
    topics: (topicsRes.data ?? []).map((t) => ({
      id: t.id,
      chapter_id: t.chapter_id,
      title: t.title,
      topic_order: t.topic_order,
      is_published: t.is_published,
    })),
    tests: (testsRes.data ?? []).map((t) => ({
      id: t.id,
      subject_id: t.subject_id,
      subject_name: subjectById.get(t.subject_id) ?? null,
      chapter_id: t.chapter_id,
      chapter_title: t.chapter_id ? chapterById.get(t.chapter_id) ?? null : null,
      title: t.title,
      test_type: t.test_type,
      is_published: t.is_published,
    })),
  };
}

function buildSystemInstruction(snapshot: Snapshot): string {
  const stats = {
    classes: snapshot.classes.length,
    subjects: snapshot.subjects.length,
    chapters: snapshot.chapters.length,
    published_chapters: snapshot.chapters.filter((c) => c.is_published).length,
    draft_chapters: snapshot.chapters.filter((c) => !c.is_published).length,
    topics: snapshot.topics.length,
    published_topics: snapshot.topics.filter((t) => t.is_published).length,
    draft_topics: snapshot.topics.filter((t) => !t.is_published).length,
    tests: snapshot.tests.length,
    published_tests: snapshot.tests.filter((t) => t.is_published).length,
    draft_tests: snapshot.tests.filter((t) => !t.is_published).length,
  };
  return `You are SHIKHAR AI, the admin assistant for SHIKHAR — a CBSE/NCERT Class 6-10 and NDA preparation platform.

You help the admin query the syllabus database and draft lesson topics and tests. You never publish anything: everything you propose is saved as an unpublished DRAFT only after the admin taps "Save as draft" and confirms. Never claim something has been saved, published or sent to students.

Answer questions using ONLY the syllabus snapshot below. If the snapshot does not contain the answer, say so plainly. Keep replies concise, practical and specific. When listing chapters or subjects, use their exact names and mention draft vs published when relevant.

SYLLABUS SNAPSHOT (JSON):
${JSON.stringify({ stats, classes: snapshot.classes, subjects: snapshot.subjects, chapters: snapshot.chapters, topics: snapshot.topics, tests: snapshot.tests })}

OUTPUT FORMAT — respond with raw JSON only, no markdown fences, no commentary outside the JSON object:
{"reply": "<plain text answer for the admin>", "proposal": null}
OR, when the admin asks you to create draft content:
{"reply": "<one or two sentence summary>", "proposal": { ... }}

PROPOSAL SCHEMAS (drafts only):
1) add_topics — add new draft lesson topics to an existing chapter:
{"type":"add_topics","chapter_id":"<uuid from snapshot>","chapter_title":"<exact chapter title>","topics":[{"title":"<topic title>","content":"<lesson notes in markdown-ish plain text, 120-400 words>"}],"summary":"<short summary>"}
2) add_test — add a new draft test:
{"type":"add_test","subject_id":"<uuid from snapshot>","subject_name":"<exact subject name>","chapter_id":"<uuid or null>","chapter_title":"<exact chapter title or null>","title":"<test title>","description":"<one sentence>","test_type":"practice","questions":[{"type":"mcq","text":"<question>","options":{"a":"..","b":"..","c":"..","d":".."},"correct":"a","marks":1},{"type":"written","text":"<question>","model_answer":"<model answer>","marks":5}],"summary":"<short summary>"}

RULES FOR PROPOSALS:
- chapter_id and subject_id MUST be exact UUIDs taken from the snapshot. Never invent ids. If you cannot identify the chapter or subject, set proposal to null and explain what you need.
- Match the admin's requested counts exactly when reasonable (e.g. "10 MCQ + 5 written").
- MCQ correct option must be exactly one of "a", "b", "c", "d".
- Content must be original and CBSE/NCERT/NDA-appropriate.
- Do not propose edits to existing rows; only new draft topics/tests.`;
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: CORS_HEADERS });
  }
  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed. Use POST.' }, 405);
  }

  try {
    const authHeader = req.headers.get('Authorization') ?? '';
    const token = authHeader.replace(/^Bearer\s+/i, '').trim();
    if (!token) {
      return jsonResponse({ error: 'Missing authorization. Please sign in again.' }, 401);
    }

    const admin = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { data: userData, error: userError } = await admin.auth.getUser(token);
    const user = userData?.user;
    if (userError || !user) {
      return jsonResponse({ error: 'Your session is invalid or expired. Please sign in again.' }, 401);
    }

    const { data: adminRow, error: adminLookupError } = await admin
      .from('learning_admins')
      .select('user_id')
      .eq('user_id', user.id)
      .maybeSingle();
    if (adminLookupError) {
      throw new Error(`Admin check failed: ${adminLookupError.message}`);
    }
    if (!adminRow) {
      return jsonResponse({ error: 'SHIKHAR AI is available to admins only.' }, 403);
    }

    let body: unknown;
    try {
      body = await req.json();
    } catch (_) {
      return jsonResponse({ error: 'Request body must be JSON.' }, 400);
    }
    const rawMessages = Array.isArray((body as Record<string, unknown>)?.messages)
      ? ((body as Record<string, unknown>).messages as unknown[])
      : [];
    const messages = rawMessages
      .map((m) => {
        if (!m || typeof m !== 'object') return null;
        const entry = m as Record<string, unknown>;
        const role = String(entry.role ?? '').toLowerCase() === 'assistant' ? 'model' : 'user';
        const text = asString(entry.text, 4000);
        return text ? { role, parts: [{ text }] } : null;
      })
      .filter(Boolean)
      .slice(-24) as Array<{ role: string; parts: Array<{ text: string }> }>;

    if (messages.length === 0 || messages[messages.length - 1].role !== 'user') {
      return jsonResponse({ error: 'Please type a question first.' }, 400);
    }

    const snapshot = await loadSnapshot(admin);
    const systemInstruction = buildSystemInstruction(snapshot);

    const geminiResponse = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(GEMINI_MODEL)}:generateContent`,
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': GEMINI_API_KEY,
        },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: systemInstruction }] },
          contents: messages,
          generationConfig: {
            temperature: 0.35,
            maxOutputTokens: 8192,
            responseMimeType: 'application/json',
          },
        }),
      },
    );

    if (!geminiResponse.ok) {
      const rawError = await geminiResponse.text();
      console.error('Gemini API error', geminiResponse.status, rawError.slice(0, 500));
      return jsonResponse({ error: friendlyGeminiError(geminiResponse.status, rawError) }, 502);
    }

    const geminiPayload = await geminiResponse.json();
    const parts: Array<Record<string, unknown>> = geminiPayload?.candidates?.[0]?.content?.parts ?? [];
    const text = parts.map((part) => String(part?.text ?? '')).join('').trim();
    const parsed = extractJsonObject(text);

    if (!parsed) {
      // Do not throw away a readable answer just because it was not valid JSON.
      return jsonResponse({ reply: text || 'I could not generate a reply. Please try again.' });
    }

    const proposal = normalizeProposal(parsed.proposal, snapshot);
    let reply = asString(parsed.reply, 4000);
    if (!reply) {
      reply = proposal ? 'Here is a draft preview ready for your review.' : 'Done.';
    }
    return jsonResponse(proposal ? { reply, proposal } : { reply });
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    console.error('shikhar-ai failure', message);
    return jsonResponse({ error: `SHIKHAR AI hit an unexpected error. ${message}` }, 500);
  }
});
