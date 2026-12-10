// Outils communs aux tests.
const { expect } = require('@playwright/test');

/** Ouvre l'app sur une frise neuve, sans conseil spontané de Pépin (pour ne pas gêner les clics). */
async function ouvrir(page, { exemple = true, pepin = false } = {}) {
  const erreurs = [];
  page.on('pageerror', e => erreurs.push(e.message));
  page.on('console', m => { if (m.type() === 'error' && !/service ?worker|sw\.js|favicon/i.test(m.text())) erreurs.push(m.text()); });
  await page.addInitScript(({ pepin }) => {
    if (sessionStorage.getItem('init')) return;
    sessionStorage.setItem('init', '1');
    localStorage.clear();
    if (!pepin) {
      const d = new Date(); const iso = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate())).toISOString().slice(0, 10);
      localStorage.setItem('frise.pepin', JSON.stringify({ dismissed: {}, lastAuto: iso }));
    }
  }, { pepin });
  await page.goto('/index.html');
  await expect(page.locator('#world')).not.toBeEmpty();
  if (!exemple) await page.evaluate(() => { delete data.sample; save(true); render(); });
  return erreurs;
}

/** Compare deux frises sans tenir compte de l'ordre des clés. */
function normal(v) {
  if (Array.isArray(v)) return v.map(normal);
  if (v && typeof v === 'object') return Object.fromEntries(Object.keys(v).sort().map(k => [k, normal(v[k])]));
  return v;
}

module.exports = { ouvrir, normal };
