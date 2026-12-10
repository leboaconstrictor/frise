// Filet de sécurité, promesse et repères temporels (dates simulées).
const { test, expect } = require('@playwright/test');
const { ouvrir } = require('./helpers');

test.describe('filet de sécurité', () => {
  test('3 bilans « Très dur » d’affilée : Pépin parle du 3114, une seule fois', async ({ page }) => {
    await page.clock.setFixedTime(new Date('2026-12-10T10:00:00'));
    await ouvrir(page, { exemple: false });
    await page.evaluate(() => { checkin(-2, { y: 2026, m: 9 }); checkin(-2, { y: 2026, m: 10 }); });
    await expect(page.locator('#pText')).not.toContainText('3114');
    await page.evaluate(() => checkin(-2, { y: 2026, m: 11 }));
    await expect(page.locator('#pepin')).toHaveClass(/talk/);
    await expect(page.locator('#pText')).toContainText('3114');
    await expect(page.locator('#pText')).toContainText('15 ou le 112');
    await expect(page.getByRole('button', { name: 'Appeler le 3114' })).toBeVisible();
    // Fermé : il ne revient pas pour le même épisode.
    await page.locator('#pClose').click();
    expect(await page.evaluate(() => pepinTips().some(t => t.id.startsWith('care:')))).toBe(false);
  });

  test('une humeur meilleure entre-temps ne déclenche rien', async ({ page }) => {
    await page.clock.setFixedTime(new Date('2026-12-10T10:00:00'));
    await ouvrir(page, { exemple: false });
    await page.evaluate(() => { checkin(-2, { y: 2026, m: 9 }); checkin(0, { y: 2026, m: 10 }); checkin(-2, { y: 2026, m: 11 }); });
    expect(await page.evaluate(() => careNeeded())).toBeNull();
  });

  test('des souvenirs durs anciens (plus de 90 jours) ne déclenchent rien', async ({ page }) => {
    await page.clock.setFixedTime(new Date('2026-12-10T10:00:00'));
    await ouvrir(page, { exemple: false });
    const r = await page.evaluate(() => {
      data.events = data.events.filter(v => v.mood == null);
      for (const d of ['2010-02-01', '2010-03-01', '2010-04-01']) data.events.push({ id: uid(), laneId: data.lanes[0].id, title: 'Deuil', date: d, mood: -2, note: '' });
      return careNeeded();
    });
    expect(r).toBeNull();
  });
});

test('la promesse est visible dans la mise en route et dans le menu', async ({ page }) => {
  await ouvrir(page);
  await page.locator('.cta').click();
  await expect(page.locator('.g-in .promise li')).toHaveCount(4);
  await expect(page.locator('.g-in .promise')).toContainText('Aucune IA ne lit ta frise');
  await page.locator('#gClose').click();
  await page.locator('#menuBtn').click();
  await page.locator('#promise').click();
  await expect(page.locator('#pText')).toContainText('aucune publicité');
});

test.describe('repères temporels', () => {
  test('anniversaire : Pépin le souhaite et propose d’écrire l’année passée', async ({ page }) => {
    await page.clock.setFixedTime(new Date('2027-03-14T10:00:00'));      // naissance de l'exemple : 14 mars 1997
    await ouvrir(page, { exemple: false });
    const tip = await page.evaluate(() => pepinTips().find(t => t.id === 'bday:2027'));
    expect(tip).toBeTruthy();
    expect(tip.text).toContain('30 ans');
    await page.evaluate(() => pepinShow(pepinTips().find(t => t.id === 'bday:2027')));
    await page.getByRole('button', { name: 'L’écrire' }).click();
    expect(await page.evaluate(() => data.events.some(v => v.title === 'Mes 30 ans' && v.date === '2027-03-14'))).toBe(true);
  });

  test('pas d’anniversaire un autre jour', async ({ page }) => {
    await page.clock.setFixedTime(new Date('2027-03-20T10:00:00'));
    await ouvrir(page, { exemple: false });
    expect(await page.evaluate(() => pepinTips().some(t => t.id.startsWith('bday:')))).toBe(false);
  });

  test('Nouvel An : Pépin demande un titre pour l’année écoulée', async ({ page }) => {
    await page.clock.setFixedTime(new Date('2027-01-03T10:00:00'));
    await ouvrir(page, { exemple: false });
    await page.evaluate(() => pepinShow(pepinTips().find(t => t.id === 'newyear:2027')));
    await expect(page.locator('#pText')).toContainText('Si 2026 était un chapitre');
    await page.getByRole('button', { name: 'Lui donner un titre' }).click();
    expect(await page.evaluate(() => data.events.some(v => v.date === '2026-12-31' && v.title.startsWith('2026')))).toBe(true);
  });

  test('début d’ère : Pépin demande ce qui l’a marqué', async ({ page }) => {
    await ouvrir(page, { exemple: false });
    const tip = await page.evaluate(() => pepinTips().find(t => t.id.startsWith('start:')));
    expect(tip.text).toContain('Adolescence');            // aucune entrée dans les 6 premiers mois de l'adolescence
    await page.evaluate(() => pepinShow(pepinTips().find(t => t.id.startsWith('start:'))));
    await page.getByRole('button', { name: 'Ajouter ce souvenir' }).click();
    expect(await page.evaluate(() => data.events.some(v => v.date === '2009-09-01'))).toBe(true);
  });
});
