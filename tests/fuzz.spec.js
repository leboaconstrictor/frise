// 1 000 manipulations aléatoires, comme un utilisateur imprévisible.
// Après chaque série, on vérifie que rien n'est perdu ni corrompu.
const { test, expect } = require('@playwright/test');
const { ouvrir, normal } = require('./helpers');

test('1 000 manipulations aléatoires : aucune perte, aucune corruption', async ({ page }) => {
  test.setTimeout(240_000);
  const erreurs = await ouvrir(page, { exemple: false });
  const SERIES = 10, PAR_SERIE = 100;
  for (let s = 0; s < SERIES; s++) {
    const r = await page.evaluate(({ n, graine }) => {
      // Générateur pseudo-aléatoire reproductible (même graine = même scénario).
      let x = graine; const rnd = () => (x = (x * 1103515245 + 12345) % 2147483648) / 2147483648;
      const pick = a => a[Math.floor(rnd() * a.length)];
      const iso = () => toISO(Date.UTC(1990 + Math.floor(rnd() * 36), Math.floor(rnd() * 12), 1 + Math.floor(rnd() * 28)));
      const stats = { ops: 0, annulations: 0, imports: 0 };
      for (let i = 0; i < n; i++) {
        const all = [...data.eras.map(o => ['era', o]), ...data.arcs.map(o => ['arc', o]), ...data.events.map(o => ['event', o])];
        const op = pick(['creer', 'creer', 'titre', 'dates', 'humeur', 'piste', 'encours', 'supprimer', 'annuler', 'import', 'note']);
        const cible = all.length ? pick(all) : null;
        if (op === 'creer') createItem(pick(['era', 'arc', 'event']));
        else if (op === 'titre' && cible) { cible[1].title = pick(['', 'Lyon', 'Une très très longue période de ma vie avec un nom à rallonge', '👶 Enfance', '<b>pas du html</b>', "L'été \"2003\""]); changed(); }
        else if (op === 'note' && cible) { cible[1].note = 'n' + i; changed(); }
        else if (op === 'dates' && cible) {
          const o = cible[1];
          if (cible[0] === 'event') o.date = iso();
          else { o.start = iso(); if (o.end && o.end < o.start) o.end = o.start; }
          changed();
        }
        else if (op === 'humeur' && cible && cible[0] !== 'arc') { const v = pick([-2, -1, 0, 1, 2, undefined]); if (v === undefined) delete cible[1].mood; else cible[1].mood = v; changed(); }
        else if (op === 'piste' && cible && cible[0] !== 'era') { cible[1].laneId = pick(data.lanes).id; changed(); }
        else if (op === 'encours' && cible && cible[0] !== 'event') { setOngoing(cible[1], !!cible[1].end); changed(); }
        else if (op === 'supprimer' && cible) removeItem(cible[0], cible[1]);
        else if (op === 'annuler') { undo(); stats.annulations++; }
        else if (op === 'import') {
          // Un fichier abîmé au hasard ne doit jamais faire planter le nettoyage.
          const junk = pick([null, 42, 'texte', {}, { birth: '1999-01-01', eras: [{ start: 'x' }], arcs: 'non', events: [null] }, { birth: '2001-02-30' }]);
          sanitize(junk); stats.imports++;
        }
        stats.ops++;
      }
      // Invariants : ce qui est enregistré = ce qui est affiché, et la frise est déjà « propre ».
      const stocke = localStorage.getItem('frise.v2');
      const propre = sanitize(JSON.parse(stocke));
      return { stats, identiques: stocke === JSON.stringify(data), propre: JSON.stringify(propre), donnees: stocke, n: data.eras.length + data.arcs.length + data.events.length };
    }, { n: PAR_SERIE, graine: 1000 + s });

    expect(r.identiques, `série ${s} : l'enregistrement diffère de l'écran`).toBe(true);
    expect(normal(JSON.parse(r.propre)), `série ${s} : la frise enregistrée contient des données invalides`).toEqual(normal(JSON.parse(r.donnees)));

    // Tous les 3 séries : on recharge la page, tout doit être exactement là.
    if (s % 3 === 2) {
      await page.reload();
      expect(normal(await page.evaluate(() => data)), `série ${s} : différence après rechargement`).toEqual(normal(JSON.parse(r.donnees)));
    }
  }
  expect(erreurs).toEqual([]);
});

test('annuler restaure exactement l’état précédent, 50 fois de suite', async ({ page }) => {
  await ouvrir(page, { exemple: false });
  const ok = await page.evaluate(() => {
    for (let i = 0; i < 50; i++) {
      const avant = JSON.stringify(data);
      const all = [...data.eras.map(o => ['era', o]), ...data.arcs.map(o => ['arc', o]), ...data.events.map(o => ['event', o])];
      const [k, o] = all[i % all.length];
      removeItem(k, o);
      undo();
      if (JSON.stringify(data) !== avant) return i;
    }
    return 'ok';
  });
  expect(ok).toBe('ok');
});
