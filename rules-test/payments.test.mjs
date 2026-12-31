import { test } from 'node:test';
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertSucceeds, assertFails }
  from '@firebase/rules-unit-testing';
import { doc, setDoc, serverTimestamp } from 'firebase/firestore';

test('payments cannot be faked, reused or self-approved', async () => {
  const env = await initializeTestEnvironment({
    projectId: 'demo-subscript',
    firestore: { rules: readFileSync(
      new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
  const db = (uid) => env.authenticatedContext(uid,
    { email: `${uid}@x.com`, email_verified: true }).firestore();
  const pay = (uid, extra = {}) => ({ uid, email: `${uid}@x.com`,
    plan: 'Pro Monthly', amount: 299, status: 'Pending',
    createdAt: serverTimestamp(), ...extra });
  await assertSucceeds(setDoc(doc(db('a'), 'payments/TXN123456'), pay('a')));
  await assertFails(setDoc(doc(db('b'), 'payments/TXN123456'), pay('b')));
  await assertFails(setDoc(doc(db('a'), 'payments/TXN999999'), pay('a', { amount: 1 })));
  await assertFails(setDoc(doc(db('a'), 'payments/TXN888888'), pay('a', { status: 'Approved' })));
  await assertFails(setDoc(doc(db('a'), 'plans/a'), { until: new Date('2999-01-01') }));
  await env.cleanup();
});
