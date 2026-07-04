import type { VercelRequest, VercelResponse } from '@vercel/node';

/** Maps bible_books.json ids to YouVersion USFM book codes. */
const BOOK_USFM: Record<string, string> = {
  genesis: 'GEN',
  exodus: 'EXO',
  leviticus: 'LEV',
  numbers: 'NUM',
  deuteronomy: 'DEU',
  joshua: 'JOS',
  judges: 'JDG',
  ruth: 'RUT',
  '1 samuel': '1SA',
  '2 samuel': '2SA',
  '1 kings': '1KI',
  '2 kings': '2KI',
  '1 chronicles': '1CH',
  '2 chronicles': '2CH',
  ezra: 'EZR',
  nehemiah: 'NEH',
  esther: 'EST',
  job: 'JOB',
  psalms: 'PSA',
  proverbs: 'PRO',
  ecclesiastes: 'ECC',
  'song of solomon': 'SNG',
  isaiah: 'ISA',
  jeremiah: 'JER',
  lamentations: 'LAM',
  ezekiel: 'EZK',
  daniel: 'DAN',
  hosea: 'HOS',
  joel: 'JOL',
  amos: 'AMO',
  obadiah: 'OBA',
  jonah: 'JON',
  micah: 'MIC',
  nahum: 'NAM',
  habakkuk: 'HAB',
  zephaniah: 'ZEP',
  haggai: 'HAG',
  zechariah: 'ZEC',
  malachi: 'MAL',
  matthew: 'MAT',
  mark: 'MRK',
  luke: 'LUK',
  john: 'JHN',
  acts: 'ACT',
  romans: 'ROM',
  '1 corinthians': '1CO',
  '2 corinthians': '2CO',
  galatians: 'GAL',
  ephesians: 'EPH',
  philippians: 'PHP',
  colossians: 'COL',
  '1 thessalonians': '1TH',
  '2 thessalonians': '2TH',
  '1 timothy': '1TI',
  '2 timothy': '2TI',
  titus: 'TIT',
  philemon: 'PHM',
  hebrews: 'HEB',
  james: 'JAS',
  '1 peter': '1PE',
  '2 peter': '2PE',
  '1 john': '1JN',
  '2 john': '2JN',
  '3 john': '3JN',
  jude: 'JUD',
  revelation: 'REV',
};

const YVP_API = 'https://api.youversion.com/v1';
const DEFAULT_NIV_BIBLE_ID = 111;
const VERSE_CONCURRENCY = 10;
const FETCH_TIMEOUT_MS = 15_000;
const NIV_TRANSLATION = 'New International Version';
const NIV_COPYRIGHT =
  'The Holy Bible, New International Version® NIV®\nCopyright © 1973, 1978, 1984, 2011 by Biblica, Inc.®\nUsed by Permission of Biblica, Inc.® All rights reserved worldwide.';

type YvpPassage = {
  id: string;
  content: string;
  reference: string;
};

type VersePayload = {
  book_name: string;
  chapter: number;
  verse: number;
  text: string;
};

function bookIdToUsfm(bookId: string): string | null {
  return BOOK_USFM[bookId.trim().toLowerCase()] ?? null;
}

function queryValue(value: string | string[] | undefined): string | undefined {
  if (Array.isArray(value)) return value[0];
  return value;
}

function parseReference(reference: string): { book: string; chapter: number; verse: number } | null {
  const match = /^(.+?)\s+(\d+):(\d+)$/.exec(reference.trim());
  if (!match) return null;
  return {
    book: match[1],
    chapter: Number.parseInt(match[2], 10),
    verse: Number.parseInt(match[3], 10),
  };
}

async function yvpFetch<T>(path: string, appKey: string): Promise<T> {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), FETCH_TIMEOUT_MS);
  try {
    const response = await fetch(`${YVP_API}${path}`, {
      headers: { 'X-YVP-App-Key': appKey },
      signal: controller.signal,
    });
    if (!response.ok) {
      const text = await response.text();
      throw new Error(`YouVersion API ${response.status}: ${text}`);
    }
    return (await response.json()) as T;
  } finally {
    clearTimeout(timeout);
  }
}

async function fetchVerse(
  bibleId: number,
  bookUsfm: string,
  chapter: number,
  verse: number,
  appKey: string,
): Promise<VersePayload> {
  const passageId = `${bookUsfm}.${chapter}.${verse}`;
  const data = await yvpFetch<YvpPassage>(
    `/bibles/${bibleId}/passages/${passageId}`,
    appKey,
  );
  const parsed = parseReference(data.reference);
  return {
    book_name: parsed?.book ?? bookUsfm,
    chapter: parsed?.chapter ?? chapter,
    verse: parsed?.verse ?? verse,
    text: data.content.trim(),
  };
}

async function fetchVersesInRange(
  bibleId: number,
  bookUsfm: string,
  chapter: number,
  verseStart: number,
  verseEnd: number,
  appKey: string,
): Promise<VersePayload[]> {
  const verses: number[] = [];
  for (let v = verseStart; v <= verseEnd; v++) {
    verses.push(v);
  }

  const results: VersePayload[] = [];
  for (let i = 0; i < verses.length; i += VERSE_CONCURRENCY) {
    const batch = verses.slice(i, i + VERSE_CONCURRENCY);
    const batchResults = await Promise.all(
      batch.map((verse) => fetchVerse(bibleId, bookUsfm, chapter, verse, appKey)),
    );
    results.push(...batchResults);
  }

  return results.sort((a, b) => a.verse - b.verse);
}

export default async function handler(req: VercelRequest, res: VercelResponse) {
  res.setHeader('Cache-Control', 'public, max-age=86400');

  if (req.method !== 'GET') {
    return res.status(405).json({ error: 'Method not allowed' });
  }

  const appKey = process.env.YVP_APP_KEY;
  if (!appKey) {
    return res.status(503).json({ error: 'YouVersion API not configured' });
  }

  const bookId = queryValue(req.query.bookId)?.trim();
  const bookName = queryValue(req.query.bookName)?.trim() ?? '';
  const chapter = Number.parseInt(queryValue(req.query.chapter) ?? '', 10);
  const verseStart = Number.parseInt(queryValue(req.query.verseStart) ?? '', 10);
  const verseEnd = Number.parseInt(queryValue(req.query.verseEnd) ?? '', 10);

  if (!bookId || !bookName || Number.isNaN(chapter) || Number.isNaN(verseStart) || Number.isNaN(verseEnd)) {
    return res.status(400).json({
      error: 'bookId, bookName, chapter, verseStart, and verseEnd are required',
    });
  }

  if (verseStart < 1 || verseEnd < verseStart) {
    return res.status(400).json({ error: 'Invalid verse range' });
  }

  const bookUsfm = bookIdToUsfm(bookId);
  if (!bookUsfm) {
    return res.status(400).json({ error: `Unknown book id: ${bookId}` });
  }

  const bibleId = Number.parseInt(process.env.YVP_NIV_BIBLE_ID ?? '', 10) || DEFAULT_NIV_BIBLE_ID;

  try {
    const verses = await fetchVersesInRange(
      bibleId,
      bookUsfm,
      chapter,
      verseStart,
      verseEnd,
      appKey,
    );

    if (verses.length === 0) {
      return res.status(404).json({ error: 'No verses returned' });
    }

    return res.status(200).json({
      translation_name: NIV_TRANSLATION,
      copyright: NIV_COPYRIGHT,
      verses,
      title: `${bookName} ${chapter}:${verseStart}${verseEnd !== verseStart ? `-${verseEnd}` : ''}`,
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Passage fetch failed';
    return res.status(502).json({ error: message });
  }
}
