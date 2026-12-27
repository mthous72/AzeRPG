// Receives reports of AI replies from the AzeRPG app (#656) and keeps them in
// a D1 database. It has no way to read reports back: the developer reads them
// in Cloudflare's dashboard.

import { keepDays, maxBody, maxPerDay, maxPerSender, readReport } from './report.js';

const answer = (status) => new Response(null, { status });

export default {
  async fetch(request, env) {
    if (new URL(request.url).pathname !== '/') return answer(404);
    if (request.method !== 'POST') return answer(405);
    if (!(request.headers.get('content-type') ?? '').startsWith('application/json')) {
      return answer(415);
    }
    const body = await readBody(request);
    if (body === null) return answer(413);
    const report = readReport(body);
    if (report === null) return answer(400);

    const now = new Date();
    const day = now.toISOString().slice(0, 10);
    const sender = await senderHash(request, env, day);
    const counts = await env.DB.prepare(
      "SELECT sender, count FROM senders WHERE day = ?1 AND sender IN (?2, '*')",
    )
      .bind(day, sender)
      .all();
    for (const row of counts.results) {
      if (row.count >= (row.sender === '*' ? maxPerDay : maxPerSender)) return answer(429);
    }
    const count = env.DB.prepare(
      'INSERT INTO senders (day, sender, count) VALUES (?1, ?2, 1) ' +
        'ON CONFLICT (day, sender) DO UPDATE SET count = count + 1',
    );
    await env.DB.batch([
      count.bind(day, sender),
      count.bind(day, '*'),
      // A report sent again, because the app never got the answer, is kept once.
      env.DB.prepare(
        'INSERT OR IGNORE INTO reports ' +
          '(id, received, reported, reason, note, reply, app, platform, provider, model) ' +
          'VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10)',
      ).bind(
        report.id,
        now.toISOString(),
        report.reported,
        report.reason,
        report.note,
        report.reply || null,
        report.app,
        report.platform,
        report.provider,
        report.model,
      ),
    ]);
    return answer(204);
  },

  async scheduled(_event, env) {
    const now = Date.now();
    const oldest = new Date(now - keepDays * 24 * 60 * 60 * 1000).toISOString();
    await env.DB.batch([
      env.DB.prepare('DELETE FROM reports WHERE received < ?1').bind(oldest),
      env.DB.prepare('DELETE FROM senders WHERE day < ?1').bind(
        new Date(now).toISOString().slice(0, 10),
      ),
    ]);
  },
};

/** The body as text, or null when it is longer than [maxBody]. */
async function readBody(request) {
  const chunks = [];
  let size = 0;
  for await (const chunk of request.body ?? []) {
    size += chunk.byteLength;
    if (size > maxBody) return null;
    chunks.push(chunk);
  }
  return await new Blob(chunks).text();
}

/** Names the sender for today only. The address itself is never kept. */
async function senderHash(request, env, day) {
  let address = request.headers.get('cf-connecting-ip') ?? 'unknown';
  // One household or phone has a whole /64 of IPv6 addresses.
  if (address.includes(':')) address = address.split(':').slice(0, 4).join(':');
  const salt = await env.DB.prepare('SELECT value FROM salt').first('value');
  const bytes = new TextEncoder().encode(`${salt}|${day}|${address}`);
  const hash = await crypto.subtle.digest('SHA-256', bytes);
  return [...new Uint8Array(hash)].map((b) => b.toString(16).padStart(2, '0')).join('');
}
