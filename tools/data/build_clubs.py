# -*- coding: utf-8 -*-
"""Dựng data/clubs.json từ thẻ eFootball đã cào (repo BenchBoss) + các CLB hư cấu trình độ thấp hơn.

    python tools/data/build_clubs.py [đường_dẫn_efootball_trending.json]

- Mỗi CLB: khử trùng theo tên (giữ thẻ mới nhất / OVR cao nhất).
- Cầu thủ xuất hiện ở nhiều CLB đã chọn → về CLB của thẻ mới nhất.
- CLB thiếu thủ môn (< 2) hoặc thiếu người (< 18) → bù từ pool CLB không chọn.
- Đội hình chính + chiến thuật mặc định khai báo trong CLUBS bên dưới.
- NAT_CLUBS: TUYỂN CHỌN HUYỀN THOẠI (Hà Lan / Anh / Brazil + national_teams.json) — thẻ Epic / Big Time / Legend cào từ efhub, chỉ số ở
  MAX CẤP (nút MAX + SMART trên trang thẻ efhub) → tools/data/efhub_legends.json. Vị trí thiếu huyền thoại được bù
  bằng thẻ Trending cùng quốc tịch (đánh dấu loan). Cào lại: xem mục "Đội tuyển huyền thoại" trong CLAUDE.md.
- GEN_CLUBS: CLB HƯ CẤU (tên cầu thủ hư cấu) OVR ~80 / ~70 để thấy chênh lệch trình độ — lấy "khuôn" chỉ số
  từ thẻ thật cùng vị trí (giữ playstyle), hạ đều về OVR mục tiêu: s' = 35 + (s − 35) × (mục tiêu − 35) / (OVR gốc − 35).
  Cầu thủ yếu có ít skill hơn, chân không thuận kém hơn. Ngẫu nhiên cố định theo key CLB (dựng lại ra y hệt).
"""
import random
import json
import os
from pathlib import Path
import sys
import collections

ROOT = Path(__file__).resolve().parents[2]
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
    ROOT, '..', 'BenchBoss', 'data', 'efootball_trending.json')
OUT = os.path.join(ROOT, 'data', 'clubs.json')
LEGENDS = os.path.join(ROOT, 'tools', 'data', 'efhub_legends.json')
FCO_LEGENDS = os.path.join(ROOT, 'tools', 'data', 'fco_legends.json')

STAT_KEYS = [
    ('offensiveAwareness', 'oaw'), ('ballControl', 'bct'), ('dribbling', 'dri'),
    ('tightPossession', 'tpo'), ('lowPass', 'lpa'), ('loftedPass', 'lof'),
    ('finishing', 'fin'), ('heading', 'hea'), ('setPieceTaking', 'spk'), ('curl', 'cur'),
    ('speed', 'spd'), ('acceleration', 'acc'), ('kickingPower', 'kpw'), ('jump', 'jmp'),
    ('physicalContact', 'phy'), ('balance', 'bal'), ('stamina', 'sta'),
    ('defensiveAwareness', 'daw'), ('ballWinning', 'bwi'), ('trackingBack', 'trb'),
    ('aggression', 'agg'), ('gkAwareness', 'gaw'), ('gkCatching', 'gca'),
    ('gkClearing', 'gcl'), ('gkReflexes', 'gre'), ('gkReach', 'gra'),
]

# key, tên hiển thị, tên trong DB, viết tắt, màu áo chính, màu viền/số, sơ đồ, lối chơi, chỉ dẫn, thanh trượt
CLUBS = [
    dict(key='barca', name='Barcelona', ef='FC Barcelona', short='BAR', c1='#a50044', c2='#edbb00',
         fm='433', style='possession', adv=['tiki_taka', 'offside_trap'],
         line=8, compact=7, width=6, press=8),
    dict(key='mc', name='Manchester City', ef='Manchester B', short='MCI', c1='#6cabdd', c2='#1c2c5b',
         fm='4231', style='possession', adv=['tiki_taka', 'gegenpress'],
         line=7, compact=7, width=7, press=7),
    dict(key='real', name='Real Madrid', ef='Madrid Chamartin B', short='RMA', c1='#f4f4f4', c2='#c9a227',
         fm='433', style='quick_counter', adv=['counter_target'],
         line=5, compact=6, width=6, press=5),
    dict(key='liverpool', name='Liverpool', ef='Liverpool R', short='LIV', c1='#c8102e', c2='#f6eb61',
         fm='433', style='quick_counter', adv=['attacking_fullbacks', 'gegenpress'],
         line=7, compact=6, width=7, press=8),
    dict(key='psg', name='Paris SG', ef='Paris Saint-Germain', short='PSG', c1='#004170', c2='#da291c',
         fm='433', style='quick_counter', adv=['gegenpress'],
         line=6, compact=6, width=6, press=7),
    dict(key='arsenal', name='Arsenal', ef='Arsenal FC', short='ARS', c1='#ef0107', c2='#ffffff',
         fm='433', style='out_wide', adv=['centering_targets'],
         line=6, compact=6, width=8, press=6),
    dict(key='bayern', name='Bayern München', ef='Munchen RW', short='BAY', c1='#dc052d', c2='#0066b2',
         fm='4231', style='out_wide', adv=['attacking_fullbacks'],
         line=6, compact=5, width=8, press=6),
    dict(key='inter', name='Inter', ef='Internazionale Milano', short='INT', c1='#0a2a8a', c2='#111111',
         fm='352', style='long_ball_counter', adv=['deep_line'],
         line=3, compact=7, width=5, press=4),
    dict(key='atletico', name='Atlético Madrid', ef='Madrid Rosas RB', short='ATM', c1='#cb3524', c2='#272e61',
         fm='442', style='long_ball_counter', adv=['deep_line', 'swarm_box'],
         line=2, compact=9, width=4, press=4),
]

# Đội tuyển huyền thoại: key, tên, quốc gia (khớp trường "nation" trong efhub_legends.json), viết tắt, màu, sơ đồ, lối chơi…
NAT_CLUBS = [
    dict(key='ned', name='Netherlands', nation='Netherlands', short='NED', c1='#f36c21', c2='#ffffff',
         fm='433', style='possession', adv=['tiki_taka', 'offside_trap'], line=8, compact=6, width=7, press=8),
    dict(key='eng', name='England', nation='England', short='ENG', c1='#f2f2f2', c2='#1d2b5c',
         fm='442', style='out_wide', adv=['centering_targets'], line=6, compact=6, width=8, press=6),
    dict(key='bra', name='Brazil', nation='Brazil', short='BRA', c1='#ffdf00', c2='#009c3b',
         fm='4231', style='possession', adv=['attacking_fullbacks', 'tiki_taka'], line=6, compact=5, width=8, press=6,
         # Đội hình xuất phát cố định (thứ tự slot 4-2-3-1: GK LB CB CB RB DMF DMF LMF AMF RMF CF) — máy tự xếp theo OVR × độ hợp
         # vị trí sẽ để Pelé / Ronaldinho / Neymar dự bị (Martinelli 105 > Neymar 103 ở cánh trái, Gilberto CMF thành thạo > Ronaldinho)
         xi=['Dida', 'Roberto Carlos', 'Lucio', 'Aldair', 'Cafu', 'Edmilson', 'Gilberto Silva',
             'Ronaldinho Gaucho', 'Pele', 'Kaka', 'Ronaldo']),
]

# Tuyển mở rộng có đủ 23 thẻ thật, chỉ số MAX + SMART đã đối chiếu.
NAT_REGISTRY = os.path.join(ROOT, 'tools', 'data', 'national_teams.json')
if os.path.exists(NAT_REGISTRY):
    NAT_CLUBS.extend(json.load(open(NAT_REGISTRY, encoding='utf-8')))
EXPANDED_NATIONS = {c['nation'] for c in NAT_CLUBS[3:]}

# CLB hư cấu: key, tên, viết tắt, màu, OVR mục tiêu (đá chính), sơ đồ, lối chơi, chỉ dẫn, thanh trượt.
# TẮT từ 2026-11-07 (user: "xoá các đội yếu tạo ra để test, quá chênh lệch") — bản clubs.json còn 4 đội này ở
# tools/data/backup/clubs_2026-11-07_co_4_doi_hu_cau.json; bật lại = GEN_ENABLED True rồi chạy lại build.
GEN_ENABLED = False
GEN_CLUBS = [
    dict(key='rongxanh', name='Blue Dragons FC', short='BDF', c1='#1565c0', c2='#90caf9', target=80,
         fm='433', style='possession', adv=['tiki_taka'], line=6, compact=6, width=6, press=6),
    dict(key='baolua', name='Firestorm United', short='FSU', c1='#ff6a13', c2='#1a1a1a', target=80,
         fm='4231', style='quick_counter', adv=['gegenpress'], line=6, compact=6, width=6, press=7),
    dict(key='doithong', name='Pinewood FC', short='PWF', c1='#6a1b9a', c2='#ffd166', target=70,
         fm='442', style='long_ball', adv=[], line=4, compact=6, width=5, press=4),
    dict(key='saobien', name='Seastar FC', short='SSF', c1='#e84393', c2='#ffffff', target=70,
         fm='532', style='long_ball_counter', adv=['deep_line'], line=3, compact=8, width=4, press=4),
]
# Khung đội hình 23 người: (nhóm vị trí lấy khuôn, số người, số người đá chính)
GEN_SLOTS = [(['GK'], 2, 1), (['CB'], 4, 3), (['LB'], 2, 1), (['RB'], 2, 1), (['DMF'], 2, 1), (['CMF'], 3, 2),
             (['AMF'], 1, 1), (['LWF', 'LMF'], 2, 1), (['RWF', 'RMF'], 2, 1), (['CF'], 3, 2)]
VN_HO = ['Nguyễn', 'Trần', 'Lê', 'Phạm', 'Hoàng', 'Huỳnh', 'Phan', 'Vũ', 'Võ', 'Đặng', 'Bùi', 'Đỗ', 'Hồ', 'Ngô', 'Dương',
         'Lý', 'Trịnh', 'Đinh', 'Mai', 'Lương']
VN_DEM = ['Văn', 'Hữu', 'Đức', 'Minh', 'Quang', 'Thành', 'Công', 'Xuân', 'Tiến', 'Hoàng', 'Ngọc', 'Gia', 'Trọng', 'Thanh', 'Bảo']
VN_TEN = ['Anh', 'Bình', 'Cường', 'Dũng', 'Hải', 'Hùng', 'Khoa', 'Long', 'Nam', 'Phong', 'Quân', 'Sơn', 'Tài', 'Thắng', 'Toàn',
          'Trung', 'Tuấn', 'Việt', 'Vinh', 'Hiếu', 'Khang', 'Lâm', 'Đạt', 'Huy', 'Kiên', 'Lộc', 'Nhân', 'Phúc', 'Thịnh', 'Tú',
          'Hưng', 'Duy', 'Khải', 'Mạnh', 'Nghĩa', 'Quyết', 'Tâm', 'Thái', 'Uy', 'Vũ']
SCALE_BASE = 35

MIN_SQUAD = 18
MAX_SQUAD = 23


def slim(x):
    s = x['stats']
    return {
        'id': x['id'],
        'name': x['name'],
        'pos': x['position'],
        'alt': [[a['position'], a['familiarity']] for a in x.get('additionalPositions', [])],
        'style': x.get('playingStyle') or '',
        'ovr': x['overallRating'],
        'age': x.get('age', 25),
        'h': x.get('height', 180),
        'foot': 'L' if x.get('preferredFoot') == 'Left' else 'R',
        'wfa': x.get('weakFootAccuracy', 1),
        'wfu': x.get('weakFootUsage', 1),
        'form': x.get('form', 1),
        'inj': x.get('injuryResistance', 1),
        # Thẻ max cấp + booster có thể > 99 → chặn 99 (công thức engine giả định thang 0–99)
        's': {short: min(99, s.get(long, s.get('defensiveEngagement', 40) if long == 'trackingBack' else 40)) for long, short in STAT_KEYS},
        'sk': ['heading' if skill == 'headingSkill' and x.get('nation') in EXPANDED_NATIONS else skill for skill in x.get('skills', [])],
        'ai': list(x.get('comSkills', [])),
    }


def main():
    cards = json.load(open(SRC, encoding='utf-8'))
    chosen = {c['ef'] for c in CLUBS}
    # Thẻ tốt nhất mỗi (CLB, tên)
    best = {}
    for x in cards:
        k = (x['team'], x['name'])
        if k not in best or (x['datapackId'], x['overallRating']) > (best[k]['datapackId'], best[k]['overallRating']):
            best[k] = x
    # Tên → CLB đã chọn có thẻ mới nhất
    home = {}
    for (team, name), x in best.items():
        if team not in chosen:
            continue
        if name not in home or (x['datapackId'], x['overallRating']) > (home[name]['datapackId'], home[name]['overallRating']):
            home[name] = x
    used = set(home.keys())
    # Pool bù: CLB không chọn, mỗi tên lấy thẻ OVR cao nhất
    pool = {}
    for (team, name), x in best.items():
        if team in chosen or name in used:
            continue
        if name not in pool or x['overallRating'] > pool[name]['overallRating']:
            pool[name] = x
    pool = sorted(pool.values(), key=lambda p: -p['overallRating'])

    out = []
    for c in CLUBS:
        ps = sorted([x for x in home.values() if x['team'] == c['ef']], key=lambda p: -p['overallRating'])
        gks = [p for p in ps if p['position'] == 'GK']
        while len(gks) < 2:
            g = next(p for p in pool if p['position'] == 'GK' and p['name'] not in used)
            used.add(g['name'])
            g = dict(g)
            g['_fill'] = True
            ps.append(g)
            gks.append(g)
        # Giữ tối đa 3 GK
        if len(gks) > 3:
            drop = sorted(gks, key=lambda p: -p['overallRating'])[3:]
            ps = [p for p in ps if p not in drop]
        while len(ps) < MIN_SQUAD:
            cnt = collections.Counter(p['position'] for p in ps)
            need = None
            for pos_group in (['CB'], ['LB', 'RB'], ['CMF', 'DMF'], ['CF'], ['LWF', 'RWF', 'LMF', 'RMF'], ['AMF']):
                if sum(cnt[q] for q in pos_group) < 2:
                    need = pos_group
                    break
            need = need or ['CMF', 'CB', 'CF']
            f = next(p for p in pool if p['position'] in need and p['name'] not in used)
            used.add(f['name'])
            f = dict(f)
            f['_fill'] = True
            ps.append(f)
        ps = sorted(ps, key=lambda p: -p['overallRating'])[:MAX_SQUAD]
        players = []
        for p in ps:
            sp = slim(p)
            if p.get('_fill'):
                sp['loan'] = True
            players.append(sp)
        out.append({
            'key': c['key'], 'name': c['name'], 'short': c['short'],
            'c1': c['c1'], 'c2': c['c2'],
            'tac': {'fm': c['fm'], 'style': c['style'], 'adv': c['adv'],
                    'line': c['line'], 'compact': c['compact'], 'width': c['width'], 'press': c['press']},
            'players': players,
        })
        print(f"{c['name']:<18} {len(players)} cầu thủ, OVR TB {sum(p['ovr'] for p in players)/len(players):.1f}"
              f"{'  (bù ' + str(sum(1 for p in players if p.get('loan'))) + ')' if any(p.get('loan') for p in players) else ''}")
    out.extend(nat_clubs())
    # Các đội anime Captain Tsubasa (dữ liệu dựng tay + tuyệt chiêu, tools/data/tsubasa_team.py + tsubasa_rivals.py)
    import tsubasa_team
    for tc in tsubasa_team.clubs():
        out.append(tc)
        top11 = sorted(p['ovr'] for p in tc['players'])[-11:]
        print(f"{tc['name']:<18} {len(tc['players'])} cầu thủ (anime, tuyệt chiêu), OVR TB 11 cao nhất {sum(top11)/11:.1f}")
    # 7 đội anime Blue Lock (NEL + U-20, hệ thống Ego Weapons, tools/data/blue_lock_team.py)
    import blue_lock_team
    for bc in blue_lock_team.clubs():
        out.append(bc)
        top11 = sorted(p['ovr'] for p in bc['players'])[-11:]
        print(f"{bc['name']:<18} {len(bc['players'])} cầu thủ (blue lock, tier {bc['anime_tier']}), OVR TB 11 cao nhất {sum(top11)/11:.1f}")
    if GEN_ENABLED:
        out.extend(gen_clubs(pool))
    with open(OUT, 'w', encoding='utf-8') as f:
        json.dump({'v': 1, 'source': 'eFootballHub + FC Online (calibrated to MAX/SMART)', 'clubs': out}, f, ensure_ascii=False, separators=(',', ':'))
    print('→', OUT, os.path.getsize(OUT), 'bytes')


def nat_clubs():
    """Đội tuyển huyền thoại: thẻ đã chọn sẵn + chỉ số max cấp (efhub_legends.json + fco_legends.json)."""
    if not os.path.exists(LEGENDS):
        print('(bỏ qua đội tuyển: thiếu', LEGENDS, ')')
        return []
    cards = json.load(open(LEGENDS, encoding='utf-8'))
    fco_by_nation = collections.defaultdict(list)
    if os.path.exists(FCO_LEGENDS):
        fco_data = json.load(open(FCO_LEGENDS, encoding='utf-8'))
        for fc in fco_data.get('imports', []):
            fco_by_nation[fc['nation']].append(fc)
    out = []
    for c in NAT_CLUBS:
        ps = [x for x in cards if x['nation'] == c['nation']]
        fco_added = 0
        for fc in fco_by_nation.get(c['nation'], []):
            rep = fc.get('replace', '')
            idx = next((i for i, p in enumerate(ps) if p['name'] == rep), None)
            if idx is None:
                continue
            if any(p['name'] == fc['name'] and i != idx for i, p in enumerate(ps)):
                continue
            if ps[idx]['position'] == 'GK' and fc['position'] != 'GK' and sum(p['position'] == 'GK' for p in ps) <= 2:
                continue
            ps[idx] = fc
            fco_added += 1
        ps = sorted(ps, key=lambda p: -p['overallRating'])
        if len(ps) != 23 or len({p['id'] for p in ps}) != 23 or len({p['name'] for p in ps}) != 23:
            raise ValueError(c['nation'] + ': cần đúng 23 người khác nhau')
        if sum(p['position'] == 'GK' for p in ps) < 2:
            raise ValueError(c['nation'] + ': thiếu thủ môn dự bị')
        players = []
        for p in ps:
            sp = slim(p)
            if p.get('fill'):
                sp['loan'] = True
            players.append(sp)
        club = {
            'key': c['key'], 'name': c['name'], 'short': c['short'], 'c1': c['c1'], 'c2': c['c2'], 'national': True,
            'tac': {'fm': c['fm'], 'style': c['style'], 'adv': c['adv'],
                    'line': c['line'], 'compact': c['compact'], 'width': c['width'], 'press': c['press']},
            'players': players,
        }
        if c.get('xi'):
            ids = {q['name']: q['id'] for q in players}
            missing = [n for n in c['xi'] if n not in ids]
            if missing:
                raise SystemExit('XI %s thiếu: %s' % (c['key'], missing))
            club['xi'] = [ids[n] for n in c['xi']]
        out.append(club)
        top11 = sorted(q['ovr'] for q in players)[-11:]
        print(f"{c['name']:<18} {len(players)} cầu thủ (huyền thoại +{fco_added} FCO, bù {sum(1 for q in players if q.get('loan'))}), "
              f"OVR TB {sum(q['ovr'] for q in players)/len(players):.1f}, 11 người cao nhất {sum(top11)/11:.1f}")
    return out


def _scale(p, target):
    """Hạ chỉ số thẻ khuôn về OVR mục tiêu (giữ hình dáng chỉ số)."""
    k = (target - SCALE_BASE) / max(1.0, p['overallRating'] - SCALE_BASE)
    st = {}
    for long, v in p['stats'].items():
        st[long] = int(round(SCALE_BASE + (v - SCALE_BASE) * k)) if isinstance(v, (int, float)) and v > SCALE_BASE else v
    return st


def gen_clubs(pool):
    """CLB hư cấu: khuôn chỉ số từ thẻ thật cùng vị trí, tên cầu thủ hư cấu."""
    out = []
    taken = set()
    for c in GEN_CLUBS:
        rnd = random.Random(c['key'])
        names = set()
        players = []
        star_done = False
        idx = 0
        for groups, n, first in GEN_SLOTS:
            cands = [p for p in pool if p['position'] in groups and p['id'] not in taken]
            for j in range(n):
                tpl = rnd.choice(cands[:max(8, len(cands) // 2)] if len(cands) > 8 else cands)
                cands.remove(tpl)
                taken.add(tpl['id'])
                tgt = c['target'] + (rnd.uniform(-1.0, 4.0) if j < first else rnd.uniform(-7.0, 0.0))
                if j < first and not star_done and groups[0] != 'GK' and rnd.random() < 0.25:
                    tgt += 6.0
                    star_done = True
                tgt = int(round(tgt))
                x = dict(tpl)
                x['stats'] = _scale(tpl, tgt)
                x['overallRating'] = tgt
                keep = max(0.1, min(0.8, (tgt - 62) / 35.0))
                sk = list(tpl.get('skills', []))
                ai = list(tpl.get('comSkills', []))
                x['skills'] = rnd.sample(sk, int(round(len(sk) * keep))) if sk else []
                x['comSkills'] = rnd.sample(ai, int(round(len(ai) * keep))) if ai else []
                if tgt < 75:
                    x['weakFootAccuracy'] = max(1, x.get('weakFootAccuracy', 1) - 1)
                    x['weakFootUsage'] = max(1, x.get('weakFootUsage', 1) - 1)
                x['age'] = rnd.randint(18, 34)
                while True:
                    nm = '%s %s %s' % (rnd.choice(VN_HO), rnd.choice(VN_DEM), rnd.choice(VN_TEN))
                    short = ' '.join(nm.split(' ')[-2:])
                    if short not in names:
                        names.add(short)
                        break
                x['name'] = nm
                x['id'] = 'gen_%s_%d' % (c['key'], idx)
                idx += 1
                players.append(slim(x))
        players.sort(key=lambda q: -q['ovr'])
        out.append({
            'key': c['key'], 'name': c['name'], 'short': c['short'], 'c1': c['c1'], 'c2': c['c2'], 'fictional': True,
            'tac': {'fm': c['fm'], 'style': c['style'], 'adv': c['adv'],
                    'line': c['line'], 'compact': c['compact'], 'width': c['width'], 'press': c['press']},
            'players': players,
        })
        top11 = sorted(q['ovr'] for q in players)[-11:]
        print(f"{c['name']:<18} {len(players)} cầu thủ (hư cấu), OVR TB {sum(q['ovr'] for q in players)/len(players):.1f}, 11 người cao nhất {sum(top11)/11:.1f}")
    return out


if __name__ == '__main__':
    main()
