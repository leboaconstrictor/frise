// Parcours principaux, joués comme un utilisateur (clics et frappes réels).
const { test, expect } = require('@playwright/test');
const { ouvrir, normal } = require('./helpers');

test('l’app s’ouvre sans erreur', async ({ page }) => {
  const erreurs = await ouvrir(page);
  await expect(page.locator('.seg').first()).toBeVisible();
  expect(erreurs).toEqual([]);
});

test('mise en route complète, de l’exemple à ma frise, et elle survit au rechargement', async ({ page }) => {
  const erreurs = await ouvrir(page);
  await page.locator('.cta').click();
  await expect(page.locator('#guide')).toHaveClass(/open/);
  await page.locator('#gNext').click();                                   // Commencer
  await page.locator('.g-in input.df').pressSequentially('04061999');     // date de naissance, tapée d'une traite
  await expect(page.locator('.g-in input.df')).toHaveValue('04 / 06 / 1999');
  await page.locator('#gNext').click();
  // Lieux
  await page.locator('.g-row .g-t').first().fill('Bordeaux');
  await page.locator('.g-row').first().locator('.g-y').nth(1).fill('2017');
  await page.locator('.g-add').click();
  await page.locator('.g-row').nth(1).locator('.g-t').fill('Paris');
  await page.locator('.g-row').nth(1).locator('.g-y').first().fill('2017');
  await page.locator('#gNext').click();
  // Études & travail
  await page.locator('.g-row .g-t').first().fill('Lycée');
  await page.locator('.g-row').first().locator('.g-y').first().fill('2013');
  await page.locator('.g-row').first().locator('.g-y').nth(1).fill('2017');
  await page.locator('#gNext').click();
  await page.locator('#gSkip').click();                                   // Amour : facultatif
  // Moments
  await page.locator('.g-row .g-t').first().fill('Bac');
  await page.locator('.g-row').first().locator('input.df').pressSequentially('05072017');
  await page.locator('#gNext').click();
  // Chapitres proposés
  await expect(page.locator('.g-era')).toHaveCount(3);
  await page.locator('#gNext').click();                                   // Voir ma frise
  await expect(page.locator('#guide')).not.toHaveClass(/open/);

  const avant = await page.evaluate(() => JSON.stringify(data));
  const d = JSON.parse(avant);
  expect(d.birth).toBe('1999-06-04');
  // Bordeaux s'arrête à 18 ans : ce n'est pas un chapitre adulte. Paris commence au même moment.
  expect(d.eras.map(e => e.title)).toEqual(['Enfance', 'Adolescence', 'Les années Paris']);
  expect(d.arcs.map(a => a.title).sort()).toEqual(['Bordeaux', 'Lycée', 'Paris']);
  expect(d.events.map(e => e.title)).toEqual(['Naissance', 'Bac']);
  expect(d.sample).toBeUndefined();

  await page.reload();
  expect(normal(await page.evaluate(() => data))).toEqual(normal(JSON.parse(avant)));
  expect(erreurs).toEqual([]);
});

test('créer une ère, la nommer, la retrouver après rechargement', async ({ page }) => {
  await ouvrir(page, { exemple: false });
  await page.locator('#addBtn').click();
  await page.locator('[data-add="era"]').click();
  await expect(page.locator('#card')).toHaveClass(/open/);
  await page.keyboard.type('Mon année sabbatique');
  await page.locator('#card .c-done').click();
  await page.reload();
  expect(await page.evaluate(() => data.eras.some(e => e.title === 'Mon année sabbatique'))).toBe(true);
});

test('supprimer puis annuler avec le message', async ({ page }) => {
  await ouvrir(page, { exemple: false });
  const avant = await page.evaluate(() => JSON.stringify(data));
  await page.evaluate(() => { const e = data.eras[2]; clickItem({ kind: 'era', id: e.id }); });
  await page.locator('#card .c-del').click();
  await expect(page.locator('#toast')).toHaveClass(/open/);
  expect(await page.evaluate(() => data.eras.length)).toBe(4);
  await page.locator('#toastAct').click();
  expect(await page.evaluate(() => JSON.stringify(data))).toBe(avant);
});

test('supprimer au clavier puis annuler avec ⌘Z', async ({ page, isMobile }) => {
  test.skip(isMobile, 'raccourcis clavier : ordinateur seulement');
  await ouvrir(page, { exemple: false });
  const avant = await page.evaluate(() => JSON.stringify(data));
  await page.evaluate(() => select('event', data.events[3].id));
  await page.locator('#stage').focus().catch(() => {});
  await page.evaluate(() => document.activeElement.blur());
  await page.keyboard.press('Delete');
  expect(await page.evaluate(() => data.events.length)).toBe(10);
  await page.keyboard.press('Meta+z');
  expect(await page.evaluate(() => JSON.stringify(data))).toBe(avant);
});

test('un fichier importé abîmé est réparé, sans planter', async ({ page }) => {
  const erreurs = await ouvrir(page);
  const abime = {
    birth: '1990-05-02',
    lanes: [{ id: 'l1', name: 'Lieux', hue: 'pas un nombre' }],
    eras: [{ title: 'Fin avant début', start: '2000-01-01', end: '1999-01-01' }, { title: 'Sans date' }, null, 42],
    arcs: [{ title: 'Piste disparue', laneId: 'inconnue', start: '2005-01-01' }],
    events: [{ title: 'Date impossible', date: '2001-13-45' }, { title: 'Bon', date: '2002-02-02', mood: 9 }],
  };
  await page.locator('#file').setInputFiles({ name: 'abime.json', mimeType: 'application/json', buffer: Buffer.from(JSON.stringify(abime)) });
  await expect(page.locator('#toast')).toHaveClass(/open/);
  const d = await page.evaluate(() => data);
  expect(d.eras).toHaveLength(1);
  expect(d.eras[0].end).toBe('2000-01-01');
  expect(d.arcs[0].laneId).toBe('l1');
  expect(d.events.map(e => e.title)).toEqual(['Bon']);
  expect(d.events[0].mood).toBeUndefined();
  expect(erreurs).toEqual([]);
});

test('un fichier qui n’est pas une frise est refusé', async ({ page }) => {
  await ouvrir(page);
  const avant = await page.evaluate(() => JSON.stringify(data));
  page.once('dialog', d => d.accept());
  await page.locator('#file').setInputFiles({ name: 'x.json', mimeType: 'application/json', buffer: Buffer.from('{"bonjour": true}') });
  await page.waitForTimeout(300);
  expect(await page.evaluate(() => JSON.stringify(data))).toBe(avant);
});

test('le choix d’orientation est mémorisé', async ({ page }) => {
  await ouvrir(page);
  const avant = await page.evaluate(() => isV);
  await page.locator('#orient').click();
  expect(await page.evaluate(() => isV)).toBe(!avant);
  await page.reload();
  expect(await page.evaluate(() => isV)).toBe(!avant);
});

test('les statistiques ne contiennent jamais le contenu de la frise', async ({ page }) => {
  await ouvrir(page, { exemple: false });
  await page.evaluate(() => {
    createItem('era');
    const e = data.eras[data.eras.length - 1]; e.title = 'SECRET-TITRE-42'; e.note = 'note intime SECRET'; changed();
    checkin(-2, { y: 2026, m: 10 });
    exportData = () => {};
  });
  const log = await page.evaluate(() => JSON.stringify(friseMetrics()));
  expect(log).toContain('Élément créé');
  expect(log).toContain('Bilan du mois');
  expect(log).not.toMatch(/SECRET|intime|1997-03-14|Rupture|Nantes/);
});

test('Pépin ne parle spontanément qu’une fois par jour', async ({ page }) => {
  await ouvrir(page, { pepin: true });
  await expect(page.locator('#pepin')).toHaveClass(/talk/, { timeout: 4000 });
  await page.reload();
  await page.waitForTimeout(2000);
  await expect(page.locator('#pepin')).not.toHaveClass(/talk/);
});
