const reply = (status, body) => Response.json(body, { status });

export default {
  async fetch(request, env) {
    if (new URL(request.url).pathname !== '/api/contact') return env.ASSETS.fetch(request);
    if (request.method !== 'POST') return reply(405, { error: 'Not allowed.' });
    try {
      const raw = await request.text();
      if (raw.length > 5000) return reply(413, { error: 'Message is too long.' });
      let d;
      try { d = JSON.parse(raw); } catch { return reply(400, { error: 'Invalid request.' }); }
      const [name, email, message] = ['name', 'email', 'message'].map((k) => String(d?.[k] ?? '').trim());
      if (d?.website || !name || name.length > 80 || email.length > 120 ||
          !/^\S+@\S+\.\S+$/.test(email) || !message || message.length > 2000)
        return reply(400, { error: 'Check your name, email and message.' });
      const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(
        `${new Date().toISOString().slice(0, 10)}:${request.headers.get('CF-Connecting-IP')}`));
      const sender = [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, '0')).join('');
      const count = await env.DB.prepare(
        "SELECT COUNT(*) AS total, COALESCE(SUM(sender = ?), 0) AS mine FROM messages WHERE created > datetime('now','-1 day')",
      ).bind(sender).first();
      if (count.mine >= 3 || count.total >= 100) return reply(429, { error: 'Too many messages. Try tomorrow.' });
      await env.DB.prepare('INSERT INTO messages (name, email, message, sender) VALUES (?, ?, ?, ?)')
        .bind(name, email, message, sender).run();
      return reply(200, { ok: true });
    } catch {
      return reply(500, { error: 'Could not save the message. Try later.' });
    }
  },
};
