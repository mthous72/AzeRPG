// Run with: node --test   (Node 22.5 or later; nothing to install)
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import { beforeEach, test } from 'node:test';

import { keepDays, maxBody, maxPerDay, maxPerSender } from '../src/report.js';
import worker from '../src/worker.js';

const schema = readFileSync(new URL('../schema.sql', import.meta.url), 'utf8');

/** The part of D1 the Worker uses, on SQLite in memory. */
function d1(sqlite) {
  const statement = (sql, values = []) => {
    const named = Object.fromEntries(values.map((value, index) => [`?${index + 1}`, value]));
    return {
      bind: (...bound) => statement(sql, bound),
      all: async () => ({ results: sqlite.prepare(sql).all(named) }),
      first: async (column) => sqlite.prepare(sql).get(named)?.[column] ?? null,
      run: async () => sqlite.prepare(sql).run(named),
    };
  };
  return {
    prepare: (sql) => statement(sql),
    batch: async (statements) => {
      for (const each of statements) await each.run();
    },
  };
}

let sqlite;
let env;
beforeEach(() => {
  sqlite = new DatabaseSync(':memory:');
  sqlite.exec(schema);
  env = { DB: d1(sqlite) };
});

const id = (n = 1) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
const report = (extra = {}) => ({
  id: id(),
  reported: '2026-12-26T10:00:00.000Z',
  reason: 'offensive',
  note: 'Not nice',
  app: '0.5.5',
  platform: 'android',
  provider: 'openrouter',
  model: 'a/b',
  ...extra,
});
const post = (body, { ip = '192.0.2.1', method = 'POST', path = '/', type = 'application/json' } = {}) =>
  worker.fetch(
    new Request(`https://reports.example${path}`, {
      method,
      headers: { 'content-type': type, 'cf-connecting-ip': ip },
      body: method === 'POST' ? (typeof body === 'string' ? body : JSON.stringify(body)) : undefined,
    }),
    env,
  );
const rows = () => sqlite.prepare('SELECT * FROM reports').all();

test('keeps a report, without the address it came from', async () => {
  assert.equal((await post(report())).status, 204);
  const [row] = rows();
  assert.equal(row.reason, 'offensive');
  assert.equal(row.note, 'Not nice');
  assert.equal(row.reply, null);
  const kept = JSON.stringify([rows(), sqlite.prepare('SELECT * FROM senders').all()]);
  assert.ok(!kept.includes('192.0.2.1'));
});

test('keeps a report sent twice once', async () => {
  await post(report());
  assert.equal((await post(report())).status, 204);
  assert.equal(rows().length, 1);
});

test('drops fields it does not know and cuts long text', async () => {
  await post(report({ api_key: 'secret', reply: 'x'.repeat(9000) }));
  assert.equal(rows()[0].reply.length, 8000);
  assert.ok(!JSON.stringify(rows()).includes('secret'));
});

test('refuses what is not a report', async () => {
  for (const bad of [
    'no',
    'null',
    '[]',
    report({ id: 'x' }),
    report({ reason: 'x' }),
    report({ note: 5 }),
  ]) {
    assert.equal((await post(bad)).status, 400);
  }
  assert.equal((await post('x'.repeat(maxBody + 1))).status, 413);
  assert.equal((await post(report(), { type: 'text/plain' })).status, 415);
  assert.equal((await post(null, { method: 'GET' })).status, 405);
  assert.equal((await post(report(), { path: '/reports' })).status, 404);
  assert.equal(rows().length, 0);
});

test('limits one sender, and lets others through', async () => {
  for (let n = 1; n <= maxPerSender; n++) {
    assert.equal((await post(report({ id: id(n) }))).status, 204);
  }
  assert.equal((await post(report({ id: id(100) }))).status, 429);
  assert.equal((await post(report({ id: id(101) }), { ip: '192.0.2.2' })).status, 204);
  assert.equal(rows().length, maxPerSender + 1);
});

test('counts one IPv6 network as one sender', async () => {
  for (let n = 1; n <= maxPerSender; n++) {
    await post(report({ id: id(n) }), { ip: `2001:db8:1:2::${n}` });
  }
  assert.equal((await post(report({ id: id(100) }), { ip: '2001:db8:1:2::ff' })).status, 429);
});

test('limits everyone together', async () => {
  const day = new Date().toISOString().slice(0, 10);
  sqlite.prepare("INSERT INTO senders VALUES (?, '*', ?)").run(day, maxPerDay);
  assert.equal((await post(report())).status, 429);
});

test('the daily clean-up deletes old reports and counts', async () => {
  await post(report());
  const old = new Date(Date.now() - (keepDays + 1) * 86400000).toISOString();
  sqlite
    .prepare("INSERT INTO reports (id, received, reported, reason) VALUES ('old', ?, '', 'other')")
    .run(old);
  sqlite.exec("INSERT INTO senders VALUES ('2020-01-01', 'x', 1)");
  await worker.scheduled({}, env);
  assert.deepEqual(rows().map((row) => row.id), [id()]);
  assert.equal(sqlite.prepare("SELECT COUNT(*) n FROM senders WHERE day = '2020-01-01'").get().n, 0);
});
