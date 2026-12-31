import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import { generateKeyPair, SignJWT } from 'jose';
import { handle } from '../src/handler.js';

test('auth, validation and limits', async () => {
  const { publicKey, privateKey } = await generateKeyPair('RS256');
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  const DB = { prepare: (sql) => ({ bind: (...v) => {
    const args = Object.fromEntries(v.map((x, i) => [`?${i + 1}`, x]));
    return { first: async () => db.prepare(sql).get(args) ?? null,
      run: async () => db.prepare(sql).run(args) };
  } }) };
  const env = { FIREBASE_PROJECT_ID: 'p', DB, MAX_USER_PER_MINUTE: '100',
    MAX_USER_PER_DAY: '3', MAX_GLOBAL_PER_MINUTE: '100', MAX_GLOBAL_PER_DAY: '100' };
  const sign = (verified, user = 'u') => new SignJWT({ email_verified: verified })
    .setProtectedHeader({ alg: 'RS256' }).setSubject(user).setAudience('p')
    .setIssuer('https://securetoken.google.com/p').setExpirationTime('5m')
    .sign(privateKey);
  const call = async (token, body) => (await handle(new Request('https://x/chat',
    { method: 'POST', headers: { Authorization: `Bearer ${token}` }, body }),
    env, publicKey)).status;
  assert.equal(await call('bad', '{}'), 401);
  assert.equal(await call(await sign(false), '{}'), 401);
  globalThis.fetch = async () => new Response(null, { status: 404 });
  const good = await sign(true);
  assert.equal(await call(good, '{}'), 400);
  assert.equal(await call(good, 'x'.repeat(13000)), 413);
  assert.equal(await call(good, '{}'), 400);
  assert.equal(await call(good, '{}'), 429);
  globalThis.fetch = async () => Response.json({ fields: { until: { timestampValue: '2999-01-01T00:00:00Z' } } });
  env.MAX_PRO_PER_DAY = '5';
  assert.equal(await call(good, '{}'), 400); // Pro raises the daily limit
  env.MAX_GLOBAL_PER_DAY = '3';
  assert.equal(await call(await sign(true, 'other'), '{}'), 429);
});
