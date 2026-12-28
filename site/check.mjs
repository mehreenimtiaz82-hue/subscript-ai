import { readFileSync, readdirSync, existsSync } from 'node:fs';
let bad = 0;
for (const f of readdirSync('public').filter((x) => x.endsWith('.html')))
  for (const [, l] of readFileSync(`public/${f}`, 'utf8').matchAll(/(?:href|src)="(\/[^"]*)"/g)) {
    const file = l === '/' ? 'index.html' : l.slice(1);
    if (!existsSync(`public/${file}`) && !existsSync(`public/${file}.html`)) { console.log('Broken', f, l); bad++; }
  }
console.log(bad ? `${bad} broken links` : 'All internal links resolve');
process.exit(bad ? 1 : 0);
