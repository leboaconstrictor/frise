// L'app doit s'ouvrir sans réseau après une première visite (service worker).
const { test, expect } = require('@playwright/test');

test('fonctionne hors ligne après une première ouverture', async ({ page, context }) => {
  await page.goto('/index.html');
  await page.evaluate(() => navigator.serviceWorker.ready);
  await page.reload();                       // la page est maintenant servie par le service worker
  await page.evaluate(() => navigator.serviceWorker.ready);
  await context.setOffline(true);
  await page.reload();
  await expect(page.locator('.seg').first()).toBeVisible();
  await expect(page.locator('#pepin')).toBeVisible();
  await context.setOffline(false);
});
