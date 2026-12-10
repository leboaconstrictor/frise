// Audit d'accessibilité automatique (axe-core, règles WCAG 2.2 A et AA) sur les écrans clés.
// Les résultats bruts sont enregistrés dans research/raw/ pour le rapport.
const { test, expect } = require('@playwright/test');
const AxeBuilder = require('@axe-core/playwright').default;
const fs = require('fs');
const path = require('path');
const { ouvrir } = require('./helpers');

const ECRANS = {
  'vue-ensemble': async () => {},
  'carte-edition': async page => { await page.evaluate(() => select('era', data.eras[2].id)); await page.waitForTimeout(500); },
  'mise-en-route': async page => { await page.evaluate(() => { openGuide(); G.step = 2; drawGuide(); }); await page.waitForTimeout(600); },
  'relire': async page => { await page.evaluate(() => { openReader(); rGo(3); }); await page.waitForTimeout(800); },
  'pepin-bilan': async page => { await page.evaluate(() => pepinShow({ id: 'checkin:test', p: 80, text: 'Alors, comment s’est passé novembre ?', moods: () => {} })); await page.waitForTimeout(500); },
  'menu': async page => { await page.locator('#menuBtn').click(); await page.waitForTimeout(300); },
};

for (const [nom, preparer] of Object.entries(ECRANS)) {
  test(`accessibilité : ${nom}`, async ({ page }, info) => {
    await ouvrir(page);
    await page.waitForTimeout(400);
    await preparer(page);
    const res = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa']).analyze();
    const out = path.join(__dirname, '..', 'research', 'raw', 'axe');
    fs.mkdirSync(out, { recursive: true });
    const resume = res.violations.map(v => ({ regle: v.id, impact: v.impact, aide: v.help, elements: v.nodes.length, exemples: v.nodes.slice(0, 3).map(n => n.target.join(' ')) }));
    fs.writeFileSync(path.join(out, `${info.project.name}-${nom}.json`), JSON.stringify(resume, null, 1));
    const critiques = res.violations.filter(v => v.impact === 'critical');
    expect(critiques.map(v => `${v.id} (${v.nodes.length})`)).toEqual([]);
  });
}
