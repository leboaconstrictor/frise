// Audit Lighthouse (mobile et ordinateur) de Frise, servie en local.
// Lancer : cd tests && npm run lighthouse   (rapports dans research/raw/lighthouse/)
import lighthouse from 'lighthouse';
import * as chromeLauncher from 'chrome-launcher';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.join(here, '..', 'research', 'raw', 'lighthouse');
fs.mkdirSync(out, { recursive: true });

const server = spawn('python3', ['-m', 'http.server', '5191', '--directory', '..'], { cwd: here, stdio: 'ignore' });
await new Promise(r => setTimeout(r, 800));
const chrome = await chromeLauncher.launch({ chromeFlags: ['--headless=new'] });
const url = 'http://localhost:5191/index.html';
const resume = {};
try {
  for (const mode of ['mobile', 'ordinateur']) {
    const config = mode === 'ordinateur' ? (await import('lighthouse/core/config/desktop-config.js')).default : undefined;
    const res = await lighthouse(url, { port: chrome.port, output: ['html', 'json'], logLevel: 'error', onlyCategories: ['performance', 'accessibility', 'best-practices', 'seo'] }, config);
    fs.writeFileSync(path.join(out, `${mode}.html`), res.report[0]);
    const lhr = res.lhr;
    resume[mode] = {
      scores: Object.fromEntries(Object.entries(lhr.categories).map(([k, c]) => [k, Math.round(c.score * 100)])),
      mesures: Object.fromEntries(['first-contentful-paint', 'largest-contentful-paint', 'total-blocking-time', 'cumulative-layout-shift', 'speed-index', 'interactive']
        .map(id => [id, lhr.audits[id]?.displayValue])),
      a_corriger: Object.values(lhr.audits).filter(a => a.score !== null && a.score < 0.9 && a.scoreDisplayMode !== 'informative' && a.scoreDisplayMode !== 'manual')
        .map(a => `${a.id} — ${a.title}${a.displayValue ? ' (' + a.displayValue + ')' : ''}`),
    };
  }
} finally {
  await chrome.kill();
  server.kill();
}
fs.writeFileSync(path.join(out, 'resume.json'), JSON.stringify(resume, null, 1));
console.log(JSON.stringify(resume, null, 1));
