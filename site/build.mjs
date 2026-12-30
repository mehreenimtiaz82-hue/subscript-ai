
import { writeFileSync } from 'node:fs';

// Fill these in when they exist. Empty means the link or button is not shown.
const APK_URL = '';
const SUPPORT_EMAIL = '';

const nav = [
  ['/', 'Home'],
  ['/features', 'Features'],
  ['/how-it-works', 'How It Works'],
  ['/pricing', 'Pricing'],
  ['/faq', 'FAQ'],
  ['/contact', 'Contact'],
];

const link = ([h, t], here) =>
  `<a href="${h}"${h === here ? ' aria-current="page"' : ''}>${t}</a>`;

const download = APK_URL
  ? `<a class="btn" href="${APK_URL}">Download Android app</a>`
  : '';

const cards = (list) =>
  `<div class="grid">${list
    .map(([t, p]) => `<article><h2>${t}</h2><p>${p}</p></article>`)
    .join('')}</div>`;

function page(path, title, body) {
  writeFileSync(
    `public/${path === '/' ? 'index' : path.slice(1)}.html`,
    `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title} | Subscript AI</title>
<link rel="stylesheet" href="/style.css">
</head>
<body>
<header>
<a class="brand" href="/"><img src="/logo.png" alt="" width="32">Subscript <b>AI</b></a>
<nav>${nav.map((n) => link(n, path)).join('')}</nav>
</header>
<main>${body}</main>
<footer>
<p>Subscript AI, a student project.</p>
<nav>${[...nav, ['/privacy', 'Privacy Policy'], ['/terms', 'Terms']]
  .map((n) => link(n))
  .join('')}</nav>
${SUPPORT_EMAIL ? `<p><a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a></p>` : ''}
</footer>
</body>
</html>`
  );
}

// Home page
page(
  '/',
  'Home',
  `<section class="hero">
<h1>Track. Manage. <b>Save.</b></h1>
<p>Record your subscriptions, see what they cost and get help reviewing them.</p>
${download}
<a class="btn alt" href="/how-it-works">See how it works</a>
</section>` +
    cards([
      ['Track', 'Keep prices and renewal dates in one place.'],
      ['Understand', 'See monthly and yearly totals from your own records.'],
      ['Ask', 'Ask the AI agent about your subscriptions.'],
    ])
);

// Features page
page(
  '/features',
  'Features',
  '<h1>Features</h1>' +
    cards([
      ['Subscription list', 'Add, edit, search and filter your records.'],
      ['Renewal calendar', 'See which payments fall in each month.'],
      ['Reminders', 'A phone notification before a renewal.'],
      ['Spending analytics', 'Cost by category and expected payments.'],
      ['AI agent', 'Answers from your saved records, after you allow it.'],
      ['Cancellation help', 'Steps and, for some services, an official help link.'],
    ])
);

// How it works page
page(
  '/how-it-works',
  'How It Works',
  '<h1>How It Works</h1>' +
    cards([
      ['1. Create an account', 'Sign up with email and verify it.'],
      ['2. Add subscriptions', 'Enter each one yourself. Nothing is read from your phone, email or bank.'],
      ['3. Review', 'Check totals, renewals and usage ratings.'],
      ['4. Act', 'Cancel with the provider, then confirm it in the app.'],
    ])
);

// Pricing page
page(
  '/pricing',
  'Pricing',
  `<h1>Free</h1>
<p>The app has one free version. There are no paid plans, in-app purchases or card details.</p>
<p>AI answers depend on free service limits, so they can be temporarily unavailable.</p>
${download}`
);

// FAQ page
const faq = [
  ['Does it cancel subscriptions for me?', 'No. You cancel with the provider and then update your record.'],
  ['Does it find subscriptions automatically?', 'No. You add them yourself.'],
  ['What does the AI receive?', 'Your messages and subscription records, only after you allow it. See the Privacy Policy.'],
  ['Which devices are supported?', 'Android.'],
  ['How do I delete my account?', 'Open Profile in the app and choose Delete account.'],
];

page(
  '/faq',
  'FAQ',
  '<h1>Questions</h1>' +
    faq
      .map(([q, a]) => `<details><summary>${q}</summary><p>${a}</p></details>`)
      .join('')
);

// Contact page
page(
  '/contact',
  'Contact',
  `<h1>Contact Us</h1>
<form id="f">
<label>Name<input name="name" required maxlength="80"></label>
<label>Email<input name="email" type="email" required maxlength="120"></label>
<label>Message<textarea name="message" required maxlength="2000" rows="6"></textarea></label>
<input class="hp" name="website" tabindex="-1" autocomplete="off" aria-hidden="true">
<p>We store your name, email and message so the project team can reply.</p>
<button class="btn">Send message</button>
<p id="s" role="status"></p>
</form>
<script src="/contact.js"></script>`
);

// Privacy Policy page
page(
  '/privacy',
  'Privacy Policy',
  `<h1>Privacy Policy</h1>
<p>Effective 30 December 2026.</p>

<h2>What is stored</h2>
<p>Firebase (Google) handles your name, email and password. Subscription records, reports and ratings are stored in Cloud Firestore, with a copy cached on your phone. Contact form messages are stored in Cloudflare D1, with a scrambled form of your network address to limit spam.</p>

<h2>AI</h2>
<p>If you allow it, AI messages and subscription records pass through Cloudflare to Google Gemini. On the free tier Google may use and review them. Do not include sensitive information.</p>

<h2>Usage and sign-in</h2>
<p>The app uses Firebase for usage events, crash reports and notification identifiers; analytics can be turned off in Settings. With Google Sign-In, Google shares your name and email.</p>
<p>If you allow it, the app reads billing email senders and subjects on your phone. They are not stored or sent to our servers or the AI.</p>

<h2>Deletion</h2>
<p>Deleting your account in the app removes your records, reports and sign-in account. It does not remove contact form messages or data already processed by Google or Cloudflare, which may keep logs or backups.</p>`
);

// Terms page
page(
  '/terms',
  'Terms',
  `<h1>Terms and Conditions</h1>
<p>Effective 30 December 2026.</p>
<p>Subscript AI is a student project provided without guarantees. You must be 18 or older.</p>
<p>Check amounts, dates and AI answers yourself. The app does not cancel subscriptions; confirm cancellation with your provider.</p>`
);

// 404 page
page(
  '/404',
  'Page not found',
  '<h1>Page not found</h1><a class="btn" href="/">Go to Home</a>'
);
