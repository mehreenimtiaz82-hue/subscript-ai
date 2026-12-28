import { test } from 'node:test';
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertSucceeds, assertFails }
  from '@firebase/rules-unit-testing';
import { doc, setDoc, getDoc } from 'firebase/firestore';

test('only verified owners can write valid records', async () => {
  const env = await initializeTestEnvironment({
    projectId: 'demo-subscript',
    firestore: { rules: readFileSync(
      new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
  const db = (uid, verified = true) =>
    env.authenticatedContext(uid, { email_verified: verified }).firestore();
  const path = 'users/a/subscriptions/1';
  const good = { name: 'Test', priceMinor: 100, currency: 'USD',
    cycle: 'Monthly', category: 'Other', renewal: new Date(),
    status: 'Active', cancelledAt: null };
  await assertSucceeds(setDoc(doc(db('a'), path), good));
  await assertSucceeds(getDoc(doc(db('a'), path)));
  await assertFails(getDoc(doc(db('b'), path)));
  await assertFails(setDoc(doc(db('b'), path), good));
  await assertFails(setDoc(doc(db('a', false), path), good));
  await assertFails(setDoc(doc(db('a'), path), { ...good, priceMinor: -1 }));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), path)));
  await env.cleanup();
});
test('reports are private and validated', async () => {
  const env = await initializeTestEnvironment({
    projectId: 'demo-subscript',
    firestore: { rules: readFileSync(
      new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
  const db = (uid) =>
    env.authenticatedContext(uid, { email_verified: true }).firestore();
  const path = 'users/a/reports/1';
  const good = { type: 'Problem', message: 'x', aiReply: '',
    createdAt: new Date() };
  await assertSucceeds(setDoc(doc(db('a'), path), good));
  await assertFails(getDoc(doc(db('b'), path)));
  await assertFails(setDoc(doc(db('b'), path), good));
  await assertFails(setDoc(doc(db('a'), path), good));
  await assertFails(setDoc(doc(db('a'), 'users/a/reports/2'),
    { ...good, message: 'x'.repeat(1001) }));
  await env.cleanup();
});