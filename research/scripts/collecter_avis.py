# Récupère les avis App Store (flux public RSS JSON d'Apple) pour plusieurs apps et pays.
import json, sys, time, urllib.request
out_dir = sys.argv[1]
APPS = {
    'day-one': 1044867788, 'apple-journal': 6447391597, 'journey': 1300202543, 'daylio': 1194023242,
    'dailybean': 1553223828, 'stoic': 1312926037, 'how-we-feel': 1562706384, 'finch': 1528595748,
}
COUNTRIES = ['us', 'fr', 'gb']
allrev = []
for name, app_id in APPS.items():
    n = 0
    for cc in COUNTRIES:
        for page in range(1, 11):
            url = f'https://itunes.apple.com/{cc}/rss/customerreviews/page={page}/id={app_id}/sortby=mostrecent/json'
            try:
                with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'}), timeout=15) as r:
                    feed = json.load(r)['feed']
            except Exception as e:
                break
            entries = feed.get('entry', [])
            if isinstance(entries, dict): entries = [entries]
            entries = [e for e in entries if 'im:rating' in e]
            if not entries: break
            for e in entries:
                allrev.append({'app': name, 'pays': cc, 'note': int(e['im:rating']['label']), 'titre': e['title']['label'],
                               'texte': e['content']['label'], 'version': e.get('im:version', {}).get('label', ''), 'date': e.get('updated', {}).get('label', '')})
                n += 1
            time.sleep(0.25)
    print(name, n, file=sys.stderr)
json.dump(allrev, open(f'{out_dir}/avis-app-store.json', 'w'), ensure_ascii=False, indent=1)
neg = [r for r in allrev if r['note'] <= 3]
print('total', len(allrev), 'négatifs (1-3)', len(neg))
