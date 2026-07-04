import type { VercelRequest, VercelResponse } from '@vercel/node';
import { createOpenAI } from '@ai-sdk/openai';
import { experimental_generateSpeech as generateSpeech } from 'ai';

const ALLOWED_VOICES = new Set([
  'alloy',
  'ash',
  'coral',
  'echo',
  'fable',
  'nova',
  'onyx',
  'sage',
  'shimmer',
]);

const openai = createOpenAI({
  apiKey: process.env.AI_GATEWAY_API_KEY,
  baseURL: 'https://ai-gateway.vercel.sh/v1',
});

export default async function handler(req: VercelRequest, res: VercelResponse) {
  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method not allowed' });
  }

  if (!process.env.AI_GATEWAY_API_KEY) {
    return res.status(503).json({ error: 'AI speech not configured' });
  }

  let body: { text?: string; voice?: string };
  try {
    body = typeof req.body === 'string' ? JSON.parse(req.body) : req.body;
  } catch {
    return res.status(400).json({ error: 'Invalid JSON' });
  }

  const text = body.text?.trim();
  const voice = (body.voice?.trim() ?? 'nova').toLowerCase();

  if (!text) {
    return res.status(400).json({ error: 'text is required' });
  }

  if (!ALLOWED_VOICES.has(voice)) {
    return res.status(400).json({ error: `Unsupported voice: ${voice}` });
  }

  if (text.length > 4096) {
    return res.status(400).json({ error: 'text too long (max 4096 characters)' });
  }

  try {
    const result = await generateSpeech({
      model: openai.speech('tts-1-hd'),
      text,
      voice,
      outputFormat: 'mp3',
      instructions:
        'Speak clearly and calmly at a measured pace, as if helping someone memorize scripture.',
      abortSignal: AbortSignal.timeout(25_000),
    });

    const audio = result.audio.uint8Array;
    if (!audio || audio.length === 0) {
      return res.status(502).json({ error: 'No audio generated' });
    }

    res.setHeader('Content-Type', 'audio/mpeg');
    res.setHeader('Cache-Control', 'public, max-age=31536000, immutable');
    return res.status(200).send(Buffer.from(audio));
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Speech generation failed';
    return res.status(502).json({ error: message });
  }
}
