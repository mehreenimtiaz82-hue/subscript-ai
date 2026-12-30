const GUIDES = [
  [/netflix/i, 'https://help.netflix.com/en/node/407'],
  [/spotify/i, 'https://support.spotify.com/article/cancel-premium/'],
  [/youtube.*(premium|music)/i, 'https://support.google.com/youtube/answer/6308278'],
];

export async function loadSubs(env, uid, token, offset) {
  const base = `https://firestore.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents/users/${encodeURIComponent(uid)}/subscriptions?pageSize=100`;
  const local = (ms) => new Date(ms + offset * 60000);
  const items = [];
  let page = '';
  do {
    // The user's own token, so Firestore security rules still apply.
    const res = await fetch(base + page, { headers: { Authorization: `Bearer ${token}` } });
    if (!res.ok) throw new Error('records');
    const data = await res.json();
    for (const d of data.documents || []) {
      const f = d.fields;
      const s = {
        id: d.name.split('/').pop(), name: f.name.stringValue,
        category: f.category.stringValue, amount: Number(f.priceMinor.integerValue) / 100,
        currency: f.currency.stringValue, cycle: f.cycle.stringValue,
        status: f.status.stringValue, usage: f.usage?.stringValue || 'Not sure',
        cancelUrl: f.cancelUrl?.stringValue || '',
      };
      if (s.status === 'Active')
        s.nextRenewal = nextRenewal(local(Date.parse(f.renewal.timestampValue)), s.cycle, local(Date.now()));
      items.push(s);
    }
    page = data.nextPageToken ? `&pageToken=${encodeURIComponent(data.nextPageToken)}` : '';
  } while (page && items.length < 300);
  return items;
}

export function nextRenewal(first, cycle, now) {
  const today = Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate());
  const y = first.getUTCFullYear(), m = first.getUTCMonth(), day = first.getUTCDate();
  let t = Date.UTC(y, m, day);
  for (let n = 1; t < today; n++) {
    const month = m + n * (cycle === 'Monthly' ? 1 : 12);
    t = Date.UTC(y, month, Math.min(day, new Date(Date.UTC(y, month + 1, 0)).getUTCDate()));
  }
  return new Date(t).toISOString().slice(0, 10);
}

function totals(list, months) {
  const out = {};
  for (const s of list) out[s.currency] = (out[s.currency] || 0) + s.amount * (s.cycle === 'Monthly' ? 12 : 1);
  for (const c in out) out[c] = Math.round((out[c] / 12) * months * 100) / 100;
  return out;
}

export function runTool(name, args, subs, actions, offset) {
  const active = subs.filter((s) => s.status === 'Active');
  const safe = active.map(({ cancelUrl, ...s }) => s);
  const one = active.find((s) => s.id === args.id);
  switch (name) {
    // Saved links stay out of the AI request.
    case 'get_user_subscriptions': return subs.map(({ cancelUrl, ...s }) => s);
    case 'calculate_monthly_spending': return totals(active, 1);
    case 'calculate_yearly_spending': return totals(active, 12);
    case 'get_upcoming_renewals': {
      const days = Math.min(Math.max(Number(args.days) || 30, 1), 366);
      const end = new Date(Date.now() + offset * 60000 + days * 86400000).toISOString().slice(0, 10);
      return safe.filter((s) => s.nextRenewal <= end).sort((a, b) => a.nextRenewal.localeCompare(b.nextRenewal));
    }
    case 'analyse_subscription_usage':
      return Object.fromEntries(['Often', 'Sometimes', 'Rarely', 'Not sure'].map((u) => [u, safe.filter((s) => s.usage === u)]));
    case 'calculate_potential_savings': {
      const chosen = active.filter((s) => (args.ids || []).includes(s.id));
      return { services: chosen.map((s) => s.name), monthly: totals(chosen, 1), yearly: totals(chosen, 12) };
    }
    case 'get_cancellation_guidance': {
      if (!one) return { error: 'No active subscription with that id.' };
      const url = GUIDES.find(([re]) => re.test(one.name))?.[1];
      if (url) actions.push({ type: 'open', label: `${one.name} cancellation help`, url });
      if (one.cancelUrl?.startsWith('https://'))
        actions.push({ type: 'open', label: `${one.name}: my saved link`, url: one.cancelUrl });
      return { officialLinkShownAsButton: !!url,
        advice: url ? 'Follow the official page. If billed through an app store or partner, cancel there.'
          : 'No verified link is stored. Check who bills you and use the provider\'s official website or app.' };
    }
    case 'update_cancellation_status':
      if (!one) return { error: 'No active subscription with that id.' };
      actions.push({ type: 'cancel', id: one.id, label: `I've cancelled ${one.name}` });
      return { updated: false, note: 'A confirmation button is shown. Nothing changes until the user confirms.' };
    default: return { error: 'Unknown tool.' };
  }
}

const tool = (name, description, properties = {}) =>
  ({ name, description, parameters: { type: 'object', properties } });
const id = { id: { type: 'string' } };
export const declarations = [
  tool('get_user_subscriptions', 'All saved subscriptions of this user.'),
  tool('calculate_monthly_spending', 'Monthly equivalent of active subscriptions, per currency.'),
  tool('calculate_yearly_spending', 'Yearly total of active subscriptions, per currency.'),
  tool('get_upcoming_renewals', 'Renewals within a number of days.', { days: { type: 'integer' } }),
  tool('analyse_subscription_usage', 'Active subscriptions grouped by user-rated usage.'),
  tool('calculate_potential_savings', 'Savings if these subscriptions are cancelled.', { ids: { type: 'array', items: { type: 'string' } } }),
  tool('get_cancellation_guidance', 'Official cancellation help for one subscription.', id),
  tool('update_cancellation_status', 'Offer a button to record a cancellation the user completed.', id),
];
