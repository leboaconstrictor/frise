// Tests automatiques de Frise.
// Lancer : cd tests && npm test   (le serveur local démarre tout seul)
const { defineConfig, devices } = require('@playwright/test');

module.exports = defineConfig({
  testDir: '.',
  timeout: 120_000,
  fullyParallel: true,
  reporter: [['list'], ['json', { outputFile: 'test-results/resultats.json' }]],
  use: { baseURL: 'http://localhost:5190', locale: 'fr-FR', timezoneId: 'Europe/Paris' },
  webServer: {
    command: 'python3 -m http.server 5190 --directory ..',
    url: 'http://localhost:5190/index.html',
    reuseExistingServer: true,
  },
  projects: [
    // Safari (moteur WebKit) : la cible principale, comme sur iPhone.
    { name: 'safari-ordinateur', testIgnore: /hors-ligne/, use: { ...devices['Desktop Safari'], viewport: { width: 1400, height: 820 } } },
    { name: 'safari-iphone', testIgnore: /hors-ligne/, use: { ...devices['iPhone 13'] } },
    // Chromium uniquement pour le fonctionnement hors ligne (service worker).
    { name: 'chromium-hors-ligne', use: { ...devices['Desktop Chrome'] }, testMatch: /hors-ligne/ },
  ],
});
