// Loads sample records into ONE TEST ACCOUNT. Never run it on a real account.
import { readFileSync } from 'node:fs';
import { initializeApp } from 'firebase/app';
import { getAuth, signInWithEmailAndPassword } from 'firebase/auth';
import { getFirestore, collection, getDocs, writeBatch, doc, terminate }
  from 'firebase/firestore';

const { TEST_EMAIL, TEST_PASSWORD } = process.env;
if (!TEST_EMAIL?.includes('+test'))
  throw new Error('Use a test address containing +test, e.g. name+test@gmail.com');
const config = JSON.parse(readFileSync(
  new URL('../android/app/google-services.json', import.meta.url), 'utf8'));
const app = initializeApp({
  apiKey: config.client[0].api_key[0].current_key,
  projectId: config.project_info.project_id,
});
const { user } = await signInWithEmailAndPassword(getAuth(app), TEST_EMAIL, TEST_PASSWORD);
const db = getFirestore(app);
const records = collection(db, `users/${user.uid}/subscriptions`);
if (!(await getDocs(records)).empty) throw new Error('This account already has records.');

const day = (n) => new Date(Date.now() + n * 86400000);
const rows = [
  ['Netflix', 15, 'Monthly', 'Streaming', 'Rarely', 3],
  ['Spotify', 11, 'Monthly', 'Music', 'Often', 12],
  ['Google One', 9.99, 'Monthly', 'Cloud Storage', 'Sometimes', 20],
  ['Learning Platform', 20, 'Monthly', 'Education', 'Sometimes', 6],
  ['Antivirus', 30, 'Yearly', 'Software', 'Not sure', 45],
  ['Gym App', 8, 'Monthly', 'Fitness', 'Rarely', 9],
  ['Canva', 14.99, 'Monthly', 'Software', 'Often', 18, 'Cancelled'],
];
const batch = writeBatch(db);
for (const [name, price, cycle, category, usage, due, status = 'Active'] of rows)
  batch.set(doc(records), {
    name, priceMinor: Math.round(price * 100), currency: 'USD', cycle, category,
    usage, renewal: day(due), status,
    cancelledAt: status === 'Cancelled' ? day(-5) : null, cancelUrl: '',
  });
await batch.commit();
console.log(`Added ${rows.length} test records.`);
await terminate(db);
process.exit(0);
