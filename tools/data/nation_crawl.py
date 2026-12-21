# -*- coding: utf-8 -*-
"""Mở rộng tuyển: plan → crawl trang công khai → nhập MAX+SMART → finalize.

python -X utf8 tools/data/nation_crawl.py plan [trending.json]
python -X utf8 tools/data/nation_crawl.py crawl
python -X utf8 tools/data/nation_crawl.py finalize

Không suy diễn chỉ số MAX từ OVR. Cần dữ liệu MAX+SMART đọc trên trang thẻ,
lưu tools/data/nations_max.json; không đủ 26 chỉ số thì dừng trước khi ghép.
"""
import argparse
import collections
import datetime
import hashlib
import json
from pathlib import Path
import re
import time
import urllib.error
import urllib.request

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / 'tools' / 'data'
REGISTRY = DATA / 'national_teams.json'
PLAN = DATA / 'nations_plan.json'
RAW = DATA / 'nations_raw.json'
MAX = DATA / 'nations_max.json'
FICTIONAL = {'Castolo', 'Minanda', 'Ordaz', 'Espimas', 'Ximelez', 'Ivarov'}
# 23 người: 2 TM + 8 hậu vệ + 6 tiền vệ + 4 cánh + 3 trung phong.
QUOTAS = [(['GK'], 2), (['CB'], 4), (['LB'], 2), (['RB'], 2),
          (['DMF'], 2), (['CMF'], 2), (['AMF', 'SS'], 2),
          (['LWF', 'LMF'], 2), (['RWF', 'RMF'], 2), (['CF'], 3)]


def read(path):
    return json.loads(Path(path).read_text(encoding='utf-8-sig'))


def write(path, data):
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    Path(path).write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding='utf-8')


def plan(trending=None):
    pool = read(trending or ROOT.parent / 'BenchBoss' / 'data' / 'efootball_trending.json')
    extra = DATA / 'nations_extra.json'
    if extra.exists(): pool += read(extra)
    dump = read(DATA / 'legends_dump.json')
    known = {p['name']: p['countryId'] for p in pool}
    known.update({p['name']: p['countryId'] for p in dump['D'].values()})
    teams = []
    existing = {t['key']: t for t in read(PLAN)['teams']} if PLAN.exists() else {}
    for nation in read(REGISTRY):
        if nation['key'] in existing:
            teams.append(existing[nation['key']])
            continue
        name, cid = nation['nation'], nation['country_id']
        legends, fills = {}, {}
        for card in dump['L']:
            if card['playerType'] not in {4, 5, 7} or card['name'] in FICTIONAL:
                continue
            country = known.get(card['name'])
            if country != cid and not (country is None and card['team'] == name):
                continue
            old = legends.get(card['name'])
            score = (card['overallRating'], card['playerType'] != 4, int(card['id']))
            if old is None or score > (old['overallRating'], old['playerType'] != 4, int(old['id'])):
                legends[card['name']] = card
        for card in pool:
            if card.get('countryId') != cid or card['name'] in FICTIONAL:
                continue
            old = fills.get(card['name'])
            if old is None or (card['overallRating'], card.get('datapackId', 0)) > (old['overallRating'], old.get('datapackId', 0)):
                fills[card['name']] = card
        selected, used = [], set()
        for positions, count in QUOTAS:
            candidates = [dict(p, fill=False) for p in legends.values() if p['position'] in positions]
            candidates += [dict(p, fill=True) for p in fills.values() if p['name'] not in legends and (p['position'] in positions or any(a['position'] in positions and a['familiarity'] == 2 for a in p.get('additionalPositions', [])))]
            candidates.sort(key=lambda p: (p['fill'], p['position'] not in positions, -p['overallRating'], p['name']))
            for card in candidates:
                if count <= 0:
                    break
                if card['name'] in used:
                    continue
                selected.append({'id': card['id'], 'name': card['name'], 'pos': card['position'], 'fill': card['fill']})
                used.add(card['name'])
                count -= 1
            if count:
                print(f'{name}: bù dự bị linh hoạt cho nhóm {positions} (còn {count})')
        remaining = [dict(p, fill=False) for p in legends.values()] + [dict(p, fill=True) for p in fills.values() if p['name'] not in legends]
        remaining.sort(key=lambda p: (p['fill'], -p['overallRating'], p['name']))
        for card in remaining:
            if len(selected) >= 23: break
            if card['name'] in used: continue
            selected.append({'id': card['id'], 'name': card['name'], 'pos': card['position'], 'fill': card['fill']})
            used.add(card['name'])
        if len(selected) != 23 or sum(p['pos'] == 'GK' for p in selected) < 2:
            raise ValueError(f'{name}: không đủ 23 người / 2 thủ môn')
        assert len(used) == 23
        teams.append(dict(nation=name, key=nation['key'], country_id=cid, players=selected))
        print(name, str(len(selected)) + ' người;', sum(not p['fill'] for p in selected), 'huyền thoại;', dict(collections.Counter(p['pos'] for p in selected)))
    write(PLAN, {'source': 'legends_dump.json + efootball_trending.json', 'teams': teams})


def parse_player(html, player_id):
    """Đọc dữ liệu public được server dựng cùng trang; không gọi API bị chặn.

    React Flight có tham chiếu $id:props:path. Giải từng tham chiếu data,
    không thực thi JavaScript và không lấy token hay trạng thái đăng nhập.
    """
    chunks = []
    for match in re.finditer(r'self\.__next_f\.push\((.*?)\)</script>', html, re.S):
        try:
            part = json.loads(match[1])
            if len(part) > 1 and isinstance(part[1], str):
                chunks.append(part[1])
        except ValueError:
            continue
    text = ''.join(chunks)
    records = {}
    decoder = json.JSONDecoder()
    for match in re.finditer(r'(?:^|\n)([0-9a-f]+):(?=[\[{])', text):
        try:
            records[match[1]], _ = decoder.raw_decode(text[match.end():])
        except ValueError:
            continue

    def resolve(value, depth=0):
        if depth > 30:
            raise ValueError('Tham chiếu dữ liệu quá sâu')
        if isinstance(value, str) and re.match(r'^\$[0-9a-f]+:', value):
            rid, *keys = value[1:].split(':')
            value = records[rid]
            for key in keys:
                if isinstance(value, list) and len(value) == 4 and value[0] == '$' and key == 'props':
                    value = value[3]
                else:
                    value = value[int(key)] if isinstance(value, list) else value[key]
            return resolve(value, depth + 1)
        if isinstance(value, dict):
            return {k: resolve(v, depth + 1) for k, v in value.items()}
        if isinstance(value, list):
            return [resolve(v, depth + 1) for v in value]
        return value

    for match in re.finditer(r'\{"id":' + re.escape(json.dumps(str(player_id))), text):
        try:
            card, _ = decoder.raw_decode(text[match.start():])
        except ValueError:
            continue
        if 'countryId' not in card or 'stats' not in card:
            continue
        card = resolve(card)
        if not isinstance(card['stats'], dict) or len(card['stats']) != 26:
            raise ValueError(f'{player_id}: không đủ 26 chỉ số gốc')
        if not isinstance(card['skills'], list) or not isinstance(card['additionalPositions'], list):
            raise ValueError(f'{player_id}: skills/vị trí phụ không hợp lệ')
        return card
    raise ValueError(f'{player_id}: trang không có dữ liệu thẻ được yêu cầu')


def crawl():
    data = read(RAW) if RAW.exists() else {'source': 'https://efhub.com/players/', 'cards': {}}
    plan_data = read(PLAN)
    total = sum(len(t['players']) for t in plan_data['teams'])
    for team in plan_data['teams']:
        for p in team['players']:
            pid = p['id']
            if pid in data['cards']:
                continue
            url = f'https://efhub.com/players/{pid}'
            for attempt in range(4):
                try:
                    with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0 TouchlineXI public data importer'}), timeout=35) as response:
                        html = response.read().decode('utf-8')
                    card = parse_player(html, pid)
                    if card['countryId'] != team['country_id'] or card['position'] != p['pos']:
                        raise ValueError(f'{pid}: quốc tịch/tên/vị trí không khớp kế hoạch: {card["name"]}')
                    if card['name'] != p['name']:
                        print('Tên trên nguồn được cập nhật:', p['name'], '→', card['name'], flush=True)
                        p['name'] = card['name']
                        write(PLAN, plan_data)
                    card['_source'] = url
                    card['_crawled_at'] = datetime.datetime.now(datetime.timezone.utc).isoformat()
                    card['_page_sha256'] = hashlib.sha256(html.encode()).hexdigest()
                    data['cards'][pid] = card
                    write(RAW, data)
                    print(f'{len(data["cards"])}/{total} {team["nation"]}: {card["name"]}', flush=True)
                    time.sleep(1.2)
                    break
                except urllib.error.HTTPError as error:
                    if error.code not in {429, 500, 502, 503, 504} or attempt == 3:
                        raise
                    time.sleep(min(30, max(6 * (attempt + 1), int(error.headers.get('Retry-After', '0')))))
                except (TimeoutError, urllib.error.URLError):
                    if attempt == 3:
                        raise
                    time.sleep(3 * (attempt + 1))


def finalize():
    import legends
    raw, mx = read(RAW)['cards'], read(MAX)
    picks = read(DATA / 'legends_picks.json')
    cache = read(DATA / 'legends_max.json')
    for team in read(PLAN)['teams']:
        for p in team['players']:
            pid = p['id']
            c, result = raw[pid], mx[pid]
            if c['countryId'] != team['country_id'] or c['name'] != p['name']:
                raise ValueError(f'{pid}: thẻ sai quốc tịch hoặc tên')
            if result.get('n') != 26 or set(result['stats']) != set(c['stats']) or not result.get('ovrMax'):
                raise ValueError(f'{pid}: thiếu chỉ số MAX+SMART')
            if any(not isinstance(v, int) or not 0 < v < 150 for v in result['stats'].values()):
                raise ValueError(f'{pid}: giá trị chỉ số không hợp lệ')
            cache['DET'][pid] = {k: v for k, v in c.items() if not k.startswith('_')}
            cache['MAX'][pid] = result
        picks[team['nation']] = team['players']
    write(DATA / 'legends_picks.json', picks)
    write(DATA / 'legends_max.json', cache)
    legends.merge(DATA / 'legends_picks.json', DATA / 'legends_max.json')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command', choices=['plan', 'crawl', 'finalize'])
    parser.add_argument('trending', nargs='?')
    args = parser.parse_args()
    if args.command == 'plan':
        plan(args.trending)
    elif args.command == 'crawl':
        crawl()
    else:
        finalize()
