# -*- coding: utf-8 -*-
"""Thu thập & cân bằng dữ liệu huyền thoại thiếu từ FC Online / FO4 (fcoplayers.com)
về đúng hệ quy chiếu chỉ số, OVR, playstyle và skill của TouchlineXI (eFootball MAX+SMART).

    python -X utf8 tools/data/fco_legends.py crawl
    python -X utf8 tools/data/fco_legends.py build
    python -X utf8 tools/data/fco_legends.py audit
"""
import argparse
import collections
import json
import math
import os
from pathlib import Path
import re
import statistics
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request

ROOT = Path(__file__).resolve().parents[2]
DATA = os.path.join(ROOT, 'tools', 'data')
MANIFEST = os.path.join(DATA, 'fco_manifest.json')
RAW = os.path.join(DATA, 'fco_raw.json')
EFHUB = os.path.join(DATA, 'efhub_legends.json')
OUT = os.path.join(DATA, 'fco_legends.json')

SEARCH_URL = 'https://fcoplayers.com/api/ajax/list-person'
BASE_URL = 'https://fcoplayers.com'

SEASON_PRIORITY = [
    'icontm', 'icon', 'iprm', 'bdo', 'ch', 'wg', 'uc', 'ws', 'ut', 'cu',
    'dc', 'le', 'ld', 'wb', 'no7', '25im-sp', '25im-fb', '26fsl', '25fsl',
    'dcb', 'ln', 'btb', 'cap', 'cc', 'fac', 'cfa', 'ebs', 'lh', 'vtr', 'hot',
    '21ucl', '23ucl', '22ucl', 'boe', '25hr', '23hr', '22hr', 'jnm', 'tc',
    'tt', 'tb', 'nhd', '26ts', '25ts', '24ts', '23ts', 'up', 'mc', 'hg',
    'rtn', 'mdl',
]
SEASON_RANK = {s: i for i, s in enumerate(SEASON_PRIORITY)}

NATION_ALIASES = {
    'England': {'england'},
    'Brazil': {'brazil'},
    'Netherlands': {'netherlands', 'holland'},
    'France': {'france'},
    'Germany': {'germany'},
    'Italy': {'italy'},
    'Spain': {'spain'},
    'Portugal': {'portugal'},
    'Argentina': {'argentina'},
    'Belgium': {'belgium'},
    'Croatia': {'croatia'},
    'Denmark': {'denmark'},
    'Uruguay': {'uruguay'},
    'Mexico': {'mexico'},
    'Turkiye': {'turkiye', 'turkey'},
    'Japan': {'japan'},
}

STAT_26 = [
    'offensiveAwareness', 'ballControl', 'dribbling', 'tightPossession',
    'lowPass', 'loftedPass', 'finishing', 'heading', 'setPieceTaking', 'curl',
    'speed', 'acceleration', 'kickingPower', 'jump', 'physicalContact',
    'balance', 'stamina', 'defensiveAwareness', 'ballWinning', 'defensiveEngagement',
    'aggression', 'gkAwareness', 'gkCatching', 'gkClearing', 'gkReflexes', 'gkReach',
]

GK_STATS = {'gkAwareness', 'gkCatching', 'gkClearing', 'gkReflexes', 'gkReach'}
PRIMARY_STATS = {
    'GK': {'gkAwareness', 'gkCatching', 'gkClearing', 'gkReflexes', 'gkReach', 'jump'},
    'CB': {'defensiveAwareness', 'ballWinning', 'defensiveEngagement', 'aggression', 'physicalContact', 'heading', 'jump'},
    'FB': {'speed', 'acceleration', 'stamina', 'loftedPass', 'lowPass', 'defensiveAwareness', 'ballWinning'},
    'MID': {'lowPass', 'loftedPass', 'ballControl', 'tightPossession', 'stamina', 'defensiveAwareness', 'ballWinning', 'kickingPower'},
    'ATT': {'ballControl', 'dribbling', 'tightPossession', 'lowPass', 'loftedPass', 'curl', 'finishing', 'acceleration', 'balance', 'offensiveAwareness'},
    'CF': {'offensiveAwareness', 'finishing', 'kickingPower', 'heading', 'acceleration', 'speed', 'ballControl', 'dribbling', 'physicalContact', 'balance'},
}

# Ánh xạ trait FC Online -> skill/AI eFootball trong scripts/data/traits.gd
FCO_TRAIT_MAP = {
    'Sút xoáy': ['outsideCurler'],
    'Sút má ngoài': ['outsideCurler'],
    'Sút xa ( AI )': ['longRangeShooting', 'longRangeDrive'],
    'Sút xa': ['longRangeShooting'],
    'Bấm bóng ( AI )': ['chipShotControl'],
    'Bấm bóng': ['chipShotControl'],
    'Đánh đầu mạnh': ['heading', 'aerialSuperiority'],
    'Tinh tế': ['acrobaticFinishing', 'hellTrick'],
    'Ma tốc độ ( AI )': ['mazingRun'],
    'Qua người ( AI )': ['doubleTouch', 'trickster'],
    'Kiến tạo ( AI )': ['throughPassing', 'incisiveRun'],
    'Thánh chuyền bóng': ['oneTouchPass', 'weightedPass'],
    'Chuyền dài ( AI )': ['longBallExpert', 'weightedPass'],
    'Tạt bóng sớm ( AI )': ['earlyCross', 'pinpointCrossing'],
    'Ném biên xa': ['longThrow'],
    'Xoạc bóng ( AI )': ['slidingTackle'],
    'Siêu cản phá': ['blocker', 'interception'],
    'Nỗ lực đến cùng': ['fightingSpirit'],
    'Lãnh đạo': ['captaincy'],
    'Đội trưởng': ['captaincy'],
    'Ăn vạ': ['gamesmanship'],
    'TM ném xa': ['gkLongThrow'],
    'TM phát bóng': ['gkLowPunt', 'gkHighPunt'],
    'TM cản tạt bóng': ['gkHighPunt'],
    'TM đối mặt': ['gkPenaltySaver'],
    'TM đấm bóng': ['gkHighPunt'],
    'TM bắt phạt đền': ['gkPenaltySaver'],
    'Cứng như thép': ['fightingSpirit'],
    'Sút phạt uy lực': ['knuckleShot', 'risingShots'],
    'Chuyền một chạm': ['oneTouchPass'],
}

FCO_SKILL_IDS = {
    'doubleTouch', 'flipFlap', 'cutBehindTurn', 'stepOnSkillControl', 'hellTrick',
    'scissorsFeint', 'marseilleTurn', 'crossOverTurn', 'scotchMove', 'sombrero', 'rabona',
    'oneTouchPass', 'throughPassing', 'weightedPass', 'lowLoftedPass', 'pinpointCrossing', 'noLookPass', 'longThrow',
    'firstTimeShot', 'longRangeShooting', 'longRangeDrive', 'outsideCurler', 'risingShots',
    'dippingShot', 'knuckleShot', 'chipShotControl', 'acrobaticFinishing', 'heading', 'penaltySpecialist',
    'aerialSuperiority', 'interception', 'manMarking', 'blocker', 'slidingTackle', 'trackBack', 'acrobaticClear',
    'fightingSpirit', 'superSub', 'captaincy', 'gamesmanship',
    'gkLongThrow', 'gkLowPunt', 'gkHighPunt', 'gkPenaltySaver',
}
FCO_AI_IDS = {'earlyCross', 'incisiveRun', 'mazingRun', 'longBallExpert', 'trickster'}


def norm(s):
    s = unicodedata.normalize('NFKD', s).encode('ascii', 'ignore').decode('ascii').lower()
    return re.sub(r'[^a-z0-9]+', ' ', s).strip()


def pos_group(pos):
    if pos == 'GK':
        return 'GK'
    if pos == 'CB':
        return 'CB'
    if pos in ('LB', 'RB', 'LWB', 'RWB'):
        return 'FB'
    if pos in ('DMF', 'CMF'):
        return 'MID'
    if pos in ('AMF', 'SS', 'LWF', 'RWF', 'LMF', 'RMF'):
        return 'ATT'
    return 'CF'


def read_json(path, default=None):
    if not os.path.exists(path):
        return default
    with open(path, encoding='utf-8') as f:
        return json.load(f)


def write_json(path, data, indent=1):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=indent)


def http_req(url, data=None, timeout=18):
    headers = {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/124.0.0.0 Safari/537.36',
    }
    if data is not None:
        headers['X-Requested-With'] = 'XMLHttpRequest'
        data = urllib.parse.urlencode(data).encode('utf-8')
    for attempt in range(4):
        try:
            req = urllib.request.Request(url, data=data, headers=headers)
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return r.read().decode('utf-8', 'ignore')
        except urllib.error.HTTPError as e:
            if e.code == 404 or attempt == 3:
                raise
            time.sleep(1.5 * (attempt + 1))
        except Exception:
            if attempt == 3:
                raise
            time.sleep(1.2 * (attempt + 1))


def search_fco(query):
    html = http_req(SEARCH_URL, {'q': query, 'slug': ''})
    slugs = []
    seen = set()
    for m in re.finditer(r'href=["\'](/players/([^"\'?#]+))["\']', html):
        full, slug = m.group(1), m.group(2)
        if full not in seen:
            seen.add(full)
            slugs.append(full)
    return slugs


def slug_season(path):
    m = re.search(r'-mua-([a-z0-9-]+)$', path)
    return m.group(1) if m else ''


def slug_player_part(path):
    base = path.rsplit('/', 1)[-1]
    return re.sub(r'-mua-[a-z0-9-]+$', '', base)


def score_slug(path, entry):
    p_part = slug_player_part(path).replace('-', ' ')
    tokens = norm(entry.get('name', entry.get('query', ''))).split()
    q_tokens = norm(entry.get('query', '')).split()
    for ex in entry.get('exclude', []):
        if norm(ex) in p_part:
            return (999, 999, path)
    req_matches = entry.get('match', [])
    if req_matches and not all(norm(rm) in p_part for rm in req_matches):
        return (998, 998, path)
    p_words = set(p_part.split())
    overlap = sum(1 for t in set(tokens + q_tokens) if t in p_words)
    if overlap == 0 and not req_matches:
        return (997, 997, path)
    last_tok = (tokens or q_tokens)[-1]
    exact_last = 0 if last_tok in p_words else 1
    exact_all = 0 if all(t in p_words for t in tokens) else 1
    season = slug_season(path)
    if season == 'icontmb':
        s_rank = 500
    elif season in ('17', '18', '18s', '19', '19a', '19s', '20', '20a', '21', '22', '23'):
        s_rank = 700
    else:
        s_rank = SEASON_RANK.get(season, 350)
    # Ưu tiên khớp hết tên + đúng họ + mùa thẻ huyền thoại cao nhất
    return (exact_all, exact_last, -overlap, len(p_words), s_rank)


def parse_fco_page(path):
    html = http_req(BASE_URL + path)
    h1 = re.search(r'<h1[^>]*>(.*?)</h1>', html, re.S)
    pos = re.findall(r'<div class="fo4-pos-box">\s*<span>([^<]+)</span>\s*<b>(\d+)</b>', html)
    stats = dict((k.strip(), int(v)) for k, v in re.findall(
        r'<span>([^<]+)</span>\s*<b class="stat-number[^"]*" data-base="(\d+)">', html))
    traits = re.findall(r'<div class="fo4-trait-item"[^>]*>.*?alt="([^"]+)"', html, re.S)
    meta = re.search(r'<div class="fo4-meta-row">(.*?)</div>', html, re.S)
    meta_txt = re.sub(r'\s+', ' ', re.sub(r'<[^>]+>', ' ', meta.group(1))).strip() if meta else ''
    nation_m = re.search(r'<span class="text-up">\s*([^<]+?)\s*</span>', meta.group(1) if meta else '', re.S)
    nation = nation_m.group(1).strip() if nation_m else ''
    height_m = re.search(r'(\d{3})cm', meta_txt)
    age_m = re.search(r'\((\d{2,3})\)', meta_txt)
    foot_m = re.search(r'<span class="fo4-foot">\s*<i class="left">(\d+)</i>\s*<i class="right">(\d+)</i>', html)
    stars = len(re.findall(r'<img src="/assets/images/star\.svg"', html))
    season = slug_season(path)
    return {
        'slug': path,
        'fco_name': re.sub(r'\s+', ' ', h1.group(1)).strip() if h1 else '',
        'season': season,
        'nation': nation,
        'positions': [[p.strip(), int(o)] for p, o in pos],
        'ovr': int(pos[0][1]) if pos else 0,
        'height': int(height_m.group(1)) if height_m else 180,
        'age': int(age_m.group(1)) if age_m else 28,
        'foot_l': int(foot_m.group(1)) if foot_m else 3,
        'foot_r': int(foot_m.group(2)) if foot_m else 5,
        'stars': stars,
        'stats': stats,
        'traits': traits,
    }


def nation_matches(got, expected):
    g = norm(got)
    if not g:
        return True
    allowed = NATION_ALIASES.get(expected, {norm(expected)})
    return g in allowed


def fetch_entry(entry):
    candidates = search_fco(entry['query'])
    if not candidates and entry.get('name') and entry['name'] != entry['query']:
        candidates = search_fco(entry['name'])
    scored = sorted((score_slug(c, entry), c) for c in candidates)
    for sc, path in scored[:6]:
        if sc[0] >= 997:
            continue
        card = parse_fco_page(path)
        if len(card['stats']) < 34 or card['ovr'] < 85:
            continue
        if not nation_matches(card['nation'], entry['nation']):
            continue
        return card
    return None


def cmd_crawl(force=False):
    manifest = read_json(MANIFEST)
    raw = read_json(RAW, {'anchors': {}, 'imports': {}})
    for section in ('anchors', 'imports'):
        bucket = raw.setdefault(section, {})
        for entry in manifest[section]:
            key = entry.get('key') or f"{entry['nation']}:{entry['name']}"
            if not force and key in bucket and len(bucket[key].get('stats', {})) == 34:
                continue
            card = fetch_entry(entry)
            if card is None:
                print(f'  ⚠ KHÔNG TÌM THẤY / THIẾU DATA: {key} ({entry["nation"]})')
                continue
            bucket[key] = card
            write_json(RAW, raw, indent=1)
            print(f'  ✓ {section[:-1]:6} {key:28} -> {card["fco_name"]} [{card["season"]}] OVR={card["ovr"]} ({card["nation"]}) traits={len(card["traits"])}')
            time.sleep(0.35)
    print(f'Xong crawl: anchors={len(raw["anchors"])}/{len(manifest["anchors"])}, imports={len(raw["imports"])}/{len(manifest["imports"])}')


def raw_fco_to_26(st, is_gk=False):
    def g(k, default=50):
        return float(st.get(k, default))

    out = {
        'offensiveAwareness': 0.70 * g('Chọn vị trí') + 0.30 * g('Phản ứng'),
        'ballControl': g('Giữ bóng'),
        'dribbling': g('Rê bóng'),
        'tightPossession': 0.40 * g('Giữ bóng') + 0.35 * g('Khéo léo') + 0.25 * g('Bình tĩnh'),
        'lowPass': 0.65 * g('Chuyền ngắn') + 0.35 * g('Tầm nhìn'),
        'loftedPass': 0.60 * g('Chuyền dài') + 0.40 * g('Tạt bóng'),
        'finishing': g('Dứt điểm'),
        'heading': g('Đánh đầu'),
        'setPieceTaking': 0.75 * g('Đá phạt') + 0.25 * g('Penalty'),
        'curl': g('Sút xoáy'),
        'speed': g('Tốc độ'),
        'acceleration': g('Tăng tốc'),
        'kickingPower': (0.70 * g('TM phát bóng') + 0.30 * g('Lực sút')) if is_gk else (0.75 * g('Lực sút') + 0.25 * g('Sút xa')),
        'jump': g('Nhảy'),
        'physicalContact': g('Sức mạnh'),
        'balance': 0.70 * g('Thăng bằng') + 0.30 * g('Khéo léo'),
        'stamina': g('Thể lực'),
        'defensiveAwareness': 0.55 * g('Kèm người') + 0.45 * g('Cắt bóng'),
        'ballWinning': 0.60 * g('Lấy bóng') + 0.40 * g('Xoạc bóng'),
        'defensiveEngagement': 0.40 * g('Cắt bóng') + 0.35 * g('Quyết đoán') + 0.25 * g('Thể lực'),
        'aggression': g('Quyết đoán'),
        'gkAwareness': g('TM chọn vị trí'),
        'gkCatching': g('TM bắt bóng'),
        'gkClearing': 0.55 * g('TM đổ người') + 0.45 * g('TM phản xạ'),
        'gkReflexes': g('TM phản xạ'),
        'gkReach': g('TM đổ người'),
    }
    return out


def ef_stat(card, key):
    s = card['stats']
    if key == 'defensiveEngagement':
        v = s.get('defensiveEngagement', s.get('trackingBack', 40))
    else:
        v = s.get(key, 40)
    return min(99.0, float(v))


def compute_ef_profile(ef_cards):
    by_g = collections.defaultdict(list)
    for c in ef_cards:
        if c.get('fill'):
            continue
        by_g[pos_group(c['position'])].append(c)
    prof = {}
    for g, ps in by_g.items():
        prof[g] = {
            'ovr_mean': statistics.mean(p['overallRating'] for p in ps),
            'mean': {k: statistics.mean(ef_stat(p, k) for p in ps) for k in STAT_26},
            'std': {k: max(3.5, statistics.pstdev(ef_stat(p, k) for p in ps)) for k in STAT_26},
            'skill_avg': statistics.mean(len(p.get('skills', [])) for p in ps),
            'ai_avg': statistics.mean(len(p.get('comSkills', [])) for p in ps),
        }
    return prof


def estimate_ovr(fco_card, entry):
    if entry.get('ovr'):
        return int(entry['ovr'])
    s = fco_card['season']
    o = fco_card['ovr']
    if s in ('icontm', 'iprm'):
        est = 101 + round((o - 120) * 1.1)
    elif s in ('icon', 'bdo', 'ch', 'wg', 'uc', 'ws'):
        est = 100 + round((o - 113) * 0.75)
    else:
        est = 99 + round((o - 108) * 0.5)
    return max(99, min(108, int(est)))


def calibrate_stats(fco_card, pos, target_ovr, ef_prof, fco_deltas):
    g = pos_group(pos)
    is_gk = (g == 'GK')
    raw26 = raw_fco_to_26(fco_card['stats'], is_gk=is_gk)
    fco_ovr = float(fco_card['ovr'])
    ef_g = ef_prof[g]
    delta_g = fco_deltas.get(g)
    if not delta_g or delta_g['n'] < 3:
        delta_g = fco_deltas['OUTFIELD' if not is_gk else 'GK']
    out = {}
    for k in STAT_26:
        if not is_gk and k in GK_STATS:
            out[k] = 40
            continue
        d = raw26[k] - fco_ovr
        dm = delta_g['mean'][k]
        ds = max(4.5, delta_g['std'][k])
        z = max(-2.0, min(2.0, (d - dm) / ds))
        prim = 0.75 if k in PRIMARY_STATS[g] else 0.25
        tier_shift = (target_ovr - ef_g['ovr_mean']) * prim
        val = int(round(ef_g['mean'][k] + z * ef_g['std'][k] + tier_shift))
        if is_gk and k not in GK_STATS:
            val = max(40, min(78, val))
        else:
            val = max(40, min(99, val))
        out[k] = val
    return out


def map_skills_and_ai(fco_card, pos, stats26):
    g = pos_group(pos)
    skills = []
    ai = []

    def add_sk(sid):
        if sid in FCO_SKILL_IDS and sid not in skills:
            skills.append(sid)

    def add_ai(aid):
        if aid in FCO_AI_IDS and aid not in ai:
            ai.append(aid)

    for tr in fco_card.get('traits', []):
        for mapped in FCO_TRAIT_MAP.get(tr, []):
            if mapped in FCO_AI_IDS:
                add_ai(mapped)
            else:
                add_sk(mapped)

    stars = int(fco_card.get('stars', 3))
    if g != 'GK':
        if stars >= 5:
            add_sk('doubleTouch')
            add_sk('flipFlap')
            add_sk('marseilleTurn')
            add_ai('trickster')
        elif stars >= 4:
            add_sk('doubleTouch')
            add_sk('cutBehindTurn')
        elif stars >= 3 and stats26['dribbling'] >= 82:
            add_sk('doubleTouch')

    if g == 'GK':
        if stats26['kickingPower'] >= 74:
            add_sk('gkLowPunt')
        if stats26['gkCatching'] >= 88:
            add_sk('gkPenaltySaver')
        if stats26['gkAwareness'] >= 88:
            add_sk('gkLongThrow')
        if stats26['gkClearing'] >= 88:
            add_sk('gkHighPunt')
        for fb in ('gkLowPunt', 'gkLongThrow', 'gkHighPunt', 'gkPenaltySaver', 'captaincy', 'fightingSpirit'):
            if len(skills) >= 4:
                break
            add_sk(fb)
        return skills[:6], ai[:1]

    # Bổ sung theo chỉ số thực sau hiệu chuẩn để cân bằng đúng mặt bằng 9-10 skill + 1-2 AI của thẻ Legend eFootball
    if g in ('CF', 'ATT', 'MID', 'FB'):
        if stats26['finishing'] >= 86:
            add_sk('firstTimeShot')
        if stats26['lowPass'] >= 85:
            add_sk('oneTouchPass')
            add_sk('throughPassing')
        if stats26['loftedPass'] >= 85:
            add_sk('weightedPass')
        if stats26['loftedPass'] >= 84 and pos in ('LB', 'RB', 'LMF', 'RMF', 'LWF', 'RWF'):
            add_sk('pinpointCrossing')
            add_ai('earlyCross')
        if stats26['kickingPower'] >= 88 and stats26['finishing'] >= 80:
            add_sk('longRangeShooting')
            add_sk('longRangeDrive')
        if stats26['curl'] >= 85:
            add_sk('outsideCurler')
        if stats26['heading'] >= 82 and stats26['jump'] >= 82:
            add_sk('heading')
            add_sk('aerialSuperiority')
        if stats26['dribbling'] >= 88 and stats26['tightPossession'] >= 88:
            add_sk('stepOnSkillControl')
            add_sk('scissorsFeint')
        if stats26['ballControl'] >= 88 and stats26['balance'] >= 84:
            add_sk('acrobaticFinishing')
        if stats26['setPieceTaking'] >= 86 and stats26['kickingPower'] >= 88:
            add_sk('risingShots')
        if stats26['setPieceTaking'] >= 86 and stats26['curl'] >= 85:
            add_sk('dippingShot')
        if stats26['setPieceTaking'] >= 85 and stats26['finishing'] >= 84:
            add_sk('penaltySpecialist')
        if stats26['speed'] >= 88 and stats26['dribbling'] >= 86:
            add_ai('mazingRun')
        if stats26['offensiveAwareness'] >= 87 and g in ('CF', 'ATT'):
            add_ai('incisiveRun')
        if stats26['loftedPass'] >= 88 and g in ('MID', 'FB'):
            add_ai('longBallExpert')

    if g in ('CB', 'FB') or (g == 'MID' and pos == 'DMF'):
        if stats26['defensiveAwareness'] >= 86:
            add_sk('manMarking')
            add_sk('interception')
        if stats26['ballWinning'] >= 86:
            add_sk('slidingTackle')
            add_sk('blocker')
        if stats26['heading'] >= 82:
            add_sk('aerialSuperiority')
            add_sk('heading')
        if stats26['aggression'] >= 84:
            add_sk('acrobaticClear')
        if stats26['stamina'] >= 84 and g in ('FB', 'MID'):
            add_sk('trackBack')
        if stats26['loftedPass'] >= 82:
            add_sk('weightedPass')
            add_sk('lowLoftedPass')
            add_ai('longBallExpert')
        if stats26['lowPass'] >= 82:
            add_sk('oneTouchPass')

    # Pool dự phòng đúng vai trò để đủ mặt bằng 9-10 skill của thẻ Legend eFootball (chỉ khi thiếu)
    fallback_by_g = {
        'CF': ['firstTimeShot', 'acrobaticFinishing', 'heading', 'oneTouchPass', 'outsideCurler', 'longRangeShooting', 'fightingSpirit', 'penaltySpecialist', 'chipShotControl', 'doubleTouch'],
        'ATT': ['oneTouchPass', 'throughPassing', 'doubleTouch', 'outsideCurler', 'firstTimeShot', 'stepOnSkillControl', 'longRangeShooting', 'weightedPass', 'fightingSpirit', 'cutBehindTurn'],
        'MID': ['oneTouchPass', 'throughPassing', 'weightedPass', 'interception', 'longRangeShooting', 'lowLoftedPass', 'fightingSpirit', 'captaincy', 'outsideCurler', 'trackBack'],
        'FB': ['pinpointCrossing', 'interception', 'manMarking', 'slidingTackle', 'oneTouchPass', 'weightedPass', 'trackBack', 'fightingSpirit', 'outsideCurler', 'acrobaticClear'],
        'CB': ['manMarking', 'interception', 'blocker', 'slidingTackle', 'aerialSuperiority', 'heading', 'acrobaticClear', 'fightingSpirit', 'weightedPass', 'captaincy'],
    }
    for fb in fallback_by_g.get(g, []):
        if len(skills) >= 10:
            break
        add_sk(fb)

    if not ai:
        if g == 'CF':
            add_ai('incisiveRun')
        elif g == 'ATT':
            add_ai('mazingRun')
        elif g == 'FB':
            add_ai('earlyCross')
        else:
            add_ai('longBallExpert')

    return skills[:10], ai[:3]


def weak_foot_map(fl, fr):
    if fl >= fr and fl > 3:
        pref = 'Left'
        wf = fr
    else:
        pref = 'Right'
        wf = fl
    if wf >= 5:
        wfa, wfu = 3, 3
    elif wf == 4:
        wfa, wfu = 2, 2
    elif wf == 3:
        wfa, wfu = 1, 1
    else:
        wfa, wfu = 0, 0
    return pref, wfa, wfu


def build_fco_deltas(raw_cards, manifest):
    by_g = collections.defaultdict(list)
    by_all = {'OUTFIELD': [], 'GK': []}
    entries = {}
    for e in manifest['anchors']:
        entries[e['key']] = e
    for e in manifest['imports']:
        entries[f"{e['nation']}:{e['name']}"] = e
    for sec in ('anchors', 'imports'):
        for k, fc in raw_cards.get(sec, {}).items():
            e = entries.get(k)
            if not e:
                continue
            g = pos_group(e['pos'])
            r26 = raw_fco_to_26(fc['stats'], is_gk=(g == 'GK'))
            delta = {stat_k: r26[stat_k] - float(fc['ovr']) for stat_k in STAT_26}
            by_g[g].append(delta)
            by_all['GK' if g == 'GK' else 'OUTFIELD'].append(delta)

    out = {}
    for g, lst in list(by_g.items()) + list(by_all.items()):
        out[g] = {
            'n': len(lst),
            'mean': {k: statistics.mean(d[k] for d in lst) for k in STAT_26},
            'std': {k: max(4.5, statistics.pstdev(d[k] for d in lst)) for k in STAT_26},
        }
    return out


def make_card(fco_card, entry, ef_prof, fco_deltas):
    pos = entry['pos']
    target_ovr = estimate_ovr(fco_card, entry)
    stats26 = calibrate_stats(fco_card, pos, target_ovr, ef_prof, fco_deltas)
    skills, ai = map_skills_and_ai(fco_card, pos, stats26)
    pref, wfa, wfu = weak_foot_map(fco_card['foot_l'], fco_card['foot_r'])
    slug_id = re.sub(r'[^a-z0-9_]+', '_', norm(entry.get('name', fco_card['fco_name'])))
    return {
        'id': f'fco_{slug_id}',
        'name': entry.get('name', fco_card['fco_name']),
        'nation': entry['nation'],
        'position': pos,
        'additionalPositions': [{'position': ap, 'familiarity': fam} for ap, fam in entry.get('alt', [])],
        'playingStyle': entry['style'],
        'overallRating': target_ovr,
        'age': min(36, max(21, int(fco_card.get('age', 27)))),
        'height': int(fco_card.get('height', 180)),
        'preferredFoot': pref,
        'weakFootAccuracy': wfa,
        'weakFootUsage': wfu,
        'form': 2,
        'injuryResistance': 2,
        'stats': stats26,
        'skills': skills,
        'comSkills': ai,
        'replace': entry.get('replace', ''),
        'source': 'fconline',
        'fcoSeason': fco_card.get('season', ''),
        'fcoOvr': fco_card.get('ovr', 0),
    }


def cmd_build():
    manifest = read_json(MANIFEST)
    raw = read_json(RAW)
    if not raw:
        raise SystemExit('Thiếu tools/data/fco_raw.json — chạy crawl trước.')
    ef_cards = read_json(EFHUB)
    ef_prof = compute_ef_profile(ef_cards)
    fco_deltas = build_fco_deltas(raw, manifest)

    out_imports = []
    for entry in manifest['imports']:
        key = f"{entry['nation']}:{entry['name']}"
        fc = raw.get('imports', {}).get(key)
        if not fc:
            print(f'  (bỏ qua chưa có raw): {key}')
            continue
        out_imports.append(make_card(fc, entry, ef_prof, fco_deltas))

    out_anchors = []
    for entry in manifest['anchors']:
        fc = raw.get('anchors', {}).get(entry['key'])
        if not fc:
            continue
        c = make_card(fc, entry, ef_prof, fco_deltas)
        c['ef_name'] = entry['ef_name']
        out_anchors.append(c)

    payload = {'source': 'fcoplayers.com (calibrated to eFootball MAX+SMART)', 'imports': out_imports, 'anchors': out_anchors}
    write_json(OUT, payload, indent=1)
    print(f'→ {OUT}: {len(out_imports)} huyền thoại nhập mới, {len(out_anchors)} mẫu đối chiếu')


def cmd_audit():
    ef_cards = read_json(EFHUB)
    fco_data = read_json(OUT)
    ef_by_name = {c['name']: c for c in ef_cards if not c.get('fill')}
    ef_prof = compute_ef_profile(ef_cards)

    print('=== 1. ĐỐI CHIẾU CẦU THỦ TRÙNG (ANCHORS: FCO calibrated vs eFootball MAX+SMART) ===')
    all_mae = []
    prim_mae = []
    for ac in fco_data['anchors']:
        ef = ef_by_name.get(ac['ef_name'])
        if not ef:
            continue
        g = pos_group(ac['position'])
        keys = GK_STATS if g == 'GK' else [k for k in STAT_26 if k not in GK_STATS]
        errs = [abs(ac['stats'][k] - ef_stat(ef, k)) for k in keys]
        perrs = [abs(ac['stats'][k] - ef_stat(ef, k)) for k in PRIMARY_STATS[g]]
        all_mae.append(statistics.mean(errs))
        prim_mae.append(statistics.mean(perrs))
        print(f"  {ac['name']:20} [{g:3}] OVR cal={ac['overallRating']:3} vs eF={ef['overallRating']:3} | MAE={statistics.mean(errs):4.1f} | PrimMAE={statistics.mean(perrs):4.1f} | sk={len(ac['skills'])} vs {len(ef['skills'])}")
    if all_mae:
        print(f'  -> TỔNG ANCHOR: All-stat MAE={statistics.mean(all_mae):.2f} · Primary-stat MAE={statistics.mean(prim_mae):.2f}')

    print('\n=== 2. CÂN BẰNG NHÓM VỊ TRÍ (eFootball Legends vs FCO Imports) ===')
    imp_by_g = collections.defaultdict(list)
    for c in fco_data['imports']:
        imp_by_g[pos_group(c['position'])].append(c)
    for g in ('GK', 'CB', 'FB', 'MID', 'ATT', 'CF'):
        efg = ef_prof[g]
        imps = imp_by_g.get(g, [])
        if not imps:
            continue
        ovr_i = statistics.mean(c['overallRating'] for c in imps)
        sk_i = statistics.mean(len(c['skills']) for c in imps)
        ai_i = statistics.mean(len(c['comSkills']) for c in imps)
        p_keys = sorted(PRIMARY_STATS[g])
        p_ef = statistics.mean(efg['mean'][k] for k in p_keys)
        p_im = statistics.mean(c['stats'][k] for c in imps for k in p_keys)
        print(f"  [{g:3}] n={len(imps):2} | OVR: FCO={ovr_i:5.1f} vs eF={efg['ovr_mean']:5.1f} | PrimStats: FCO={p_im:4.1f} vs eF={p_ef:4.1f} | Skills: {sk_i:4.1f} vs {efg['skill_avg']:4.1f} | AI: {ai_i:3.1f} vs {efg['ai_avg']:3.1f}")

    # Kiểm tra hợp lệ schema + trait + playstyle
    traits_gd = open(os.path.join(ROOT, 'scripts', 'data', 'traits.gd'), encoding='utf-8').read()
    valid_traits = set(re.findall(r'^\t"([^"]+)":\s*\{', traits_gd, re.M))
    tac_gd = open(os.path.join(ROOT, 'scripts', 'data', 'tac.gd'), encoding='utf-8').read()
    valid_styles = set(re.findall(r'^\t"([^"]+)":\s*\{"vi":', tac_gd, re.M))

    bad = []
    for c in fco_data['imports']:
        if c['playingStyle'] not in valid_styles:
            bad.append(f"{c['name']}: playstyle '{c['playingStyle']}' không hợp lệ")
        for s in c['skills'] + c['comSkills']:
            if s not in valid_traits:
                bad.append(f"{c['name']}: skill '{s}' không có trong traits.gd")
        for k, v in c['stats'].items():
            if not (25 <= v <= 99):
                bad.append(f"{c['name']}: {k}={v} ngoài 25..99")
    if bad:
        print('\nLỖI VALIDATION:', bad[:10])
        raise SystemExit(1)
    print('\nAUDIT OK: toàn bộ chỉ số, playstyle và skill hợp lệ!')


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('command', choices=['crawl', 'build', 'audit'])
    ap.add_argument('--force', action='store_true')
    args = ap.parse_args()
    if args.command == 'crawl':
        cmd_crawl(force=args.force)
    elif args.command == 'build':
        cmd_build()
    else:
        cmd_audit()
