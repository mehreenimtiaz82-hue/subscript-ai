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
const old = await getDocs(records);
if (!old.empty) {
  if (process.env.RESET !== '1')
    throw new Error('Account has records. Set RESET=1 to replace them.');
  const clear = writeBatch(db);
  old.forEach((d) => clear.delete(d.ref));
  await clear.commit();
}

const day = (n) => new Date(Date.now() + n * 86400000);
// Sample prices for testing only, not real provider prices.
const rows = `Netflix,1100,M,Streaming,Rarely,3
YouTube Premium,479,M,Streaming,Often,8
Disney+,900,M,Streaming,Sometimes,27
Spotify,349,M,Music,Often,12
Apple Music,300,M,Music,Rarely,19
Google One,210,M,Cloud Storage,Sometimes,20
Dropbox,3300,Y,Cloud Storage,Not sure,70
Coursera Plus,4500,M,Education,Sometimes,6
Duolingo Super,2400,Y,Education,Often,95
Canva Pro,1500,M,Software,Often,18
ChatGPT Plus,5600,M,Software,Often,2
Antivirus,3000,Y,Software,Not sure,45
Microsoft 365,9000,Y,Software,Sometimes,150
Gym Membership,4000,M,Fitness,Rarely,9
Fitness App,800,M,Fitness,Rarely,22
Food Delivery Pass,399,M,Shopping,Sometimes,5
Home Internet,3500,M,Other,Often,14
Mobile Package,1200,M,Other,Often,1
Adobe Photography,2800,M,Software,Rarely,11,C
Gaming Pass,1400,M,Other,Rarely,16,C
News Website,600,M,Other,Rarely,25,C`
  .split('\n').map((line) => {
    const [name, price, cycle, category, usage, due, cancelled] = line.split(',');
    return [name, Number(price), cycle === 'M' ? 'Monthly' : 'Yearly', category,
      usage, Number(due), cancelled ? 'Cancelled' : 'Active'];
  });
const batch = writeBatch(db);
for (const [name, price, cycle, category, usage, due, status] of rows)
  batch.set(doc(records), {
    name, priceMinor: Math.round(price * 100), currency: 'PKR', cycle, category,
    usage, renewal: day(due), status,
    cancelledAt: status === 'Cancelled' ? day(-5) : null, cancelUrl: '',
  });
await batch.commit();
console.log(`Added ${rows.length} test records.`);
await terminate(db);
process.exit(0);
