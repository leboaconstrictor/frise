import json, re, sys, csv, collections
d = sys.argv[1]
rev = json.load(open(f'{d}/avis-app-store.json'))
neg = [r for r in rev if r['note'] <= 3]
CATS = {
 'Prix, abonnement, paywall': r"subscri|paywall|premium|price|pricing|expensive|pay (for|to)|paid|money|\$|€|abonnement|payant|prix|cher|gratuit|free version|free trial|trial|charged|refund|rembours",
 'Perte de données, synchro, sauvegarde': r"\blost\b|\blose\b|losing|deleted|disappear|gone|vanish|\bsync|backup|back up|restore|data loss|wiped|perdu|perte|disparu|synchro|sauvegard|effac",
 'Bugs, plantages, lenteur': r"crash|bug|glitch|freez|slow|lag|doesn.?t work|does not work|not working|broken|won.?t (open|load|save)|error|plante|bug|lent\b|ne marche|fonctionne pas",
 'Mise à jour qui casse ou change tout': r"update|new version|redesign|changed|used to|ruined|mise à jour|maj\b|nouvelle version",
 'Notifications, rappels': r"notif|reminder|remind|alert|rappel",
 'Trop complexe, encombré': r"complicat|cluttered|confus|overwhelm|too many|hard to (use|navigate|find)|not intuitive|unintuitive|bloat|complexe|compliqu|pas intuitif",
 'Vie privée, sécurité, IA': r"privacy|private|\bai\b|artificial|security|encrypt|data (is|are|being)|sell|tracking|confidentialit|vie privée|chiffr|\bia\b",
 'Ton infantilisant, culpabilisation, série': r"childish|cringe|guilt|shame|pressure|streak|nag|patroniz|condescend|infantil|culpabil|toxic|annoying pet|baby",
 'Export, import, dépendance': r"export|import|pdf|print|lock(ed)? in|transfer|switch(ing)? (to|from)|migrat|exporter|importer",
 'Fonction manquante': r"wish|would be nice|please add|missing|lack|should (have|add|be able)|feature request|j.aimerais|manque|il faudrait",
 'Humeur, effet négatif sur le moral': r"depress|triggering|made me feel|anxious|anxiety|worse|sad|negative|mental health|moral|déprim|anxi",
}
counts = collections.Counter(); per_app = collections.defaultdict(collections.Counter); rows = []
for r in neg:
    txt = (r['titre'] + ' ' + r['texte']).lower()
    cats = [c for c, pat in CATS.items() if re.search(pat, txt)]
    for c in cats: counts[c] += 1; per_app[r['app']][c] += 1
    if not cats: counts['(non classé)'] += 1
    rows.append({**r, 'categories': ' | '.join(cats)})
with open(f'{d}/avis-negatifs-classes.csv', 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=['app', 'pays', 'note', 'version', 'date', 'categories', 'titre', 'texte']); w.writeheader(); w.writerows(rows)
print('Négatifs :', len(neg))
for c, n in counts.most_common(): print(f'{n:4d}  {100*n/len(neg):4.1f}%  {c}')
print()
apps = collections.Counter(r['app'] for r in neg)
for a, n in apps.most_common():
    top = ', '.join(f'{c.split(",")[0]} {m}' for c, m in per_app[a].most_common(3))
    print(f'{a:14s} {n:4d} négatifs — {top}')
