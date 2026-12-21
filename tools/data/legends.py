# -*- coding: utf-8 -*-
"""Đội tuyển huyền thoại từ efhub — bước offline (phần cào chạy trong tab efhub, xem tools/data/efhub_scrape.js).

    python -X utf8 tools/data/legends.py pick   tools/data/legends_dump.json  tools/data/legends_picks.json
    python -X utf8 tools/data/legends.py merge  tools/data/legends_picks.json tools/data/legends_max.json

- pick : từ danh sách thẻ Legend / Epic / Big Time / Show Time (L) + chi tiết (D, lấy countryId) → chọn 23 người / đội
         theo khung vị trí, mỗi người 1 thẻ OVR cao nhất; chỉ người có thẻ huyền thoại (Legend / Epic / Big Time).
         FILL / DROP bên dưới: bù vị trí efhub không có huyền thoại bằng thẻ Trending cùng quốc tịch, bỏ cầu thủ hư cấu.
- Các tuyển mở rộng: tools/data/nation_crawl.py; pick giữ thêm đội đã có trong nations_plan.json.
- merge: picks + chi tiết API + chỉ số MAX CẤP (nút MAX + SMART trên trang thẻ) → tools/data/efhub_legends.json,
         rồi chạy `python -X utf8 tools/data/build_clubs.py` để dựng lại data/clubs.json.
"""
import collections
import json
import os
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
OUT = os.path.join(ROOT, 'tools', 'data', 'efhub_legends.json')
NATIONS = ['Netherlands', 'England', 'Brazil']
LEGEND_TYPES = {4, 5, 7}            # 4 Legend · 5 Epic · 7 Big Time (8 Show Time chỉ lấy khi người đó có thẻ huyền thoại)
QUOTA = [(['GK'], 3), (['CB'], 4), (['LB'], 2), (['RB'], 2), (['DMF'], 2), (['CMF'], 3), (['AMF', 'SS'], 2),
         (['LWF', 'LMF'], 2), (['RWF', 'RMF'], 2), (['CF'], 2)]
SQUAD = 23
# Bỏ: cầu thủ hư cấu của PES (Castolo) + người dư khi đã bù đủ vị trí
DROP = {'Netherlands': {'Roy Makaay', 'Phillip Cocu'}, 'England': {'Gareth Barry', 'Declan Rice'},
        'Brazil': {'Castolo', 'Giovane Elber'}}
# Bù vị trí efhub không có huyền thoại: thẻ Trending (id efhub) cùng quốc tịch
FILL = {'Netherlands': [('52875610953180', 'Bart Verbruggen', 'GK'), ('56162871522674', 'Denzel Dumfries', 'RB'),
                        ('56162871532700', 'Cody Gakpo', 'LWF')],
        'England': [('52888227330230', 'Jordan Pickford', 'GK'), ('55070607587294', 'Luke Shaw', 'LB')],
        'Brazil': [('52887422015749', 'Thiago Silva', 'CB'), ('52895475086249', 'Marquinhos', 'CB')]}


def pick(src, out):
    d = json.load(open(src, encoding='utf-8'))
    L, D = d['L'], d['D']
    cid = {}
    for n in NATIONS:
        c = collections.Counter(D[p['id']]['countryId'] for p in L if p['team'] == n and p['id'] in D)
        cid[n] = c.most_common(1)[0][0] if c else None
    nat_of = {}
    for p in L:
        if p['team'] in NATIONS:
            nat_of.setdefault(p['name'], p['team'])
    for x in D.values():
        for n in NATIONS:
            if x.get('countryId') == cid[n]:
                nat_of.setdefault(x['name'], n)
    by_name = collections.defaultdict(list)
    for p in L:
        by_name[p['name']].append(p)
    picks = {}
    for n in NATIONS:
        people = []
        for name, cards in by_name.items():
            if nat_of.get(name) != n or name in DROP[n] or not any(c['playerType'] in LEGEND_TYPES for c in cards):
                continue
            people.append(max(cards, key=lambda c: (c['overallRating'], c['playerType'] != 4)))
        people.sort(key=lambda c: -c['overallRating'])
        chosen, used = [], set()
        fill = [{'id': i, 'name': nm, 'position': ps, 'fill': True} for i, nm, ps in FILL[n]]
        for groups, k in QUOTA:
            k -= sum(1 for f in fill if f['position'] in groups)
            for c in [c for c in people if c['position'] in groups and c['name'] not in used][:max(0, k)]:
                chosen.append(c)
                used.add(c['name'])
        for c in people:
            if len(chosen) + len(fill) >= SQUAD:
                break
            if c['name'] not in used and c['position'] != 'GK':
                chosen.append(c)
                used.add(c['name'])
        picks[n] = [{'id': c['id'], 'name': c['name'], 'pos': c['position']} for c in chosen] + \
                   [{'id': f['id'], 'name': f['name'], 'pos': f['position'], 'fill': True} for f in fill]
        print(n, len(picks[n]), dict(collections.Counter(x['pos'] for x in picks[n])))
    expanded_path = os.path.join(ROOT, 'tools', 'data', 'nations_plan.json')
    if os.path.exists(expanded_path):
        expanded = json.load(open(expanded_path, encoding='utf-8'))
        for team in expanded['teams']:
            picks[team['nation']] = team['players']
    json.dump(picks, open(out, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)


def merge(picks_path, max_path):
    picks = json.load(open(picks_path, encoding='utf-8'))
    m = json.load(open(max_path, encoding='utf-8'))
    det, mx = m['DET'], m['MAX']
    out = []
    for n, lst in picks.items():
        for x in lst:
            card = dict(det[x['id']])
            r = mx.get(x['id']) or {}
            st = dict(card['stats'])
            if r.get('n', 0) >= 20:
                st.update(r['stats'])
            else:
                print('  ⚠ thiếu chỉ số max cấp:', x['name'])
            card['ovrLv1'] = card['overallRating']
            card['overallRating'] = r.get('ovrMax') or card['overallRating']
            card['stats'] = st
            card['nation'] = n
            if x.get('fill'):
                card['fill'] = True
            card.pop('playerModel', None)
            out.append(card)
        ovr = sorted((c['overallRating'] for c in out if c['nation'] == n), reverse=True)
        print('%-12s %d thẻ · OVR max cấp: cao nhất %d, 11 người đầu TB %.1f' % (n, len(lst), ovr[0], sum(ovr[:11]) / 11))
    json.dump(out, open(OUT, 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
    print('→', OUT, os.path.getsize(OUT), 'bytes')


if __name__ == '__main__':
    {'pick': pick, 'merge': merge}[sys.argv[1]](*sys.argv[2:])
