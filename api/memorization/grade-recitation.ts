import { generateObject } from 'ai';
import { z } from 'zod';

const gradeSchema = z.object({
  verdict: z.enum(['correct', 'close', 'incorrect']),
  similarity: z.number().min(0).max(1),
  feedback: z.string(),
  improvementTips: z.array(z.string()).default([]),
});

export default async function handler(req: Request): Promise<Response> {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  let body: {
    expected?: string;
    attempt?: string;
    voiceMode?: boolean;
  };
  try {
    body = await req.json();
  } catch {
    return new Response(JSON.stringify({ error: 'Invalid JSON' }), {
      status: 400,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  const expected = body.expected?.trim();
  const attempt = body.attempt?.trim();
  if (!expected || !attempt) {
    return new Response(JSON.stringify({ error: 'expected and attempt required' }), {
      status: 400,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  const voiceMode = body.voiceMode ?? false;

  try {
    const { object } = await generateObject({
      model: 'google/gemini-2.0-flash',
      schema: gradeSchema,
      prompt: voiceMode
        ? `You grade spoken scripture memorization. Compare the user's spoken transcript to the expected text.
Allow minor filler words, punctuation, and capitalization differences.
Return 2-4 short improvementTips highlighting specific words or phrases to work on (quote the expected wording).
If nearly perfect, improvementTips can be empty or praise a small polish item.
Be encouraging in feedback.

Expected: """${expected}"""
Spoken transcript: """${attempt}"""`
        : `You grade scripture memorization attempts. Compare the user's attempt to the expected text.
Allow minor punctuation, capitalization, and word-order differences if meaning is preserved.
Be encouraging in feedback.

Expected: """${expected}"""
Attempt: """${attempt}"""`,
    });

    return new Response(JSON.stringify(object), {
      status: 200,
      headers: {
        'Content-Type': 'application/json',
        'Cache-Control': 'no-store',
      },
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Grading failed';
    return new Response(JSON.stringify({ error: message }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    });
  }
}
