// What a report may hold and how many are taken. Apart from worker.js, whose
// exports Cloudflare takes to be handlers.

export const reasons = ['offensive', 'sexual', 'hidden_text', 'broken', 'other'];

export const maxBody = 64 * 1024;
export const maxPerSender = 20;
export const maxPerDay = 2000;
export const keepDays = 90;

// The longest each text may be, in characters. The app sends less.
const limits = {
  reported: 40,
  note: 1000,
  reply: 8000,
  app: 80,
  platform: 20,
  provider: 80,
  model: 200,
};

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** The report in [body] with only the fields known here, or null. */
export function readReport(body) {
  let json;
  try {
    json = JSON.parse(body);
  } catch {
    return null;
  }
  if (json === null || typeof json !== 'object' || Array.isArray(json)) return null;
  if (typeof json.id !== 'string' || !uuid.test(json.id)) return null;
  if (!reasons.includes(json.reason)) return null;
  const report = { id: json.id.toLowerCase(), reason: json.reason };
  for (const [field, longest] of Object.entries(limits)) {
    const value = json[field] ?? '';
    if (typeof value !== 'string') return null;
    report[field] = value.slice(0, longest);
  }
  return report;
}
