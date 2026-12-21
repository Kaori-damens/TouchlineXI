"""Đội Tsubasa Japan (Captain Tsubasa) — dữ liệu dựng tay cho build_clubs.py (dùng cá nhân, fan content).

Chỉ số cùng thang thẻ eFootball 0–99 (đội tuyển huyền thoại ~90–99 ở chỉ số mạnh) để đá ngang tầm Hà Lan / Anh / Brazil.
Mỗi cầu thủ = khuôn theo vai trò + chỉnh riêng. Tuyệt chiêu là trait cat "sp" trong scripts/data/traits.gd:
driveShot (Tsubasa) · goldenCombi (Tsubasa + Misaki) · tigerShot (Hyuga) · skylabHurricane (2 anh em Tachibana) ·
sggk (Wakabayashi) · faceBlock (Ishizaki) · razorTackle (Soda) · eagleShot (Matsuyama).
"""

STAT_ORDER = ['oaw', 'bct', 'dri', 'tpo', 'lpa', 'lof', 'fin', 'hea', 'spk', 'cur', 'spd', 'acc', 'kpw', 'jmp', 'phy', 'bal',
              'sta', 'daw', 'bwi', 'trb', 'agg', 'gaw', 'gca', 'gcl', 'gre', 'gra']

_GK0 = dict(gaw=40, gca=40, gcl=40, gre=40, gra=40)
T_FW = dict(oaw=92, bct=86, dri=84, tpo=80, lpa=70, lof=66, fin=92, hea=82, spk=84, cur=78, spd=88, acc=88, kpw=90, jmp=80,
            phy=82, bal=80, sta=82, daw=45, bwi=50, trb=55, agg=70, **_GK0)
T_WG = dict(oaw=86, bct=88, dri=90, tpo=82, lpa=78, lof=80, fin=84, hea=76, spk=78, cur=82, spd=92, acc=92, kpw=80, jmp=82,
            phy=72, bal=88, sta=86, daw=50, bwi=55, trb=66, agg=62, **_GK0)
T_CM = dict(oaw=88, bct=92, dri=90, tpo=86, lpa=92, lof=88, fin=84, hea=70, spk=86, cur=86, spd=86, acc=88, kpw=86, jmp=72,
            phy=74, bal=86, sta=90, daw=70, bwi=72, trb=78, agg=72, **_GK0)
T_DM = dict(oaw=72, bct=85, dri=80, tpo=84, lpa=88, lof=86, fin=74, hea=76, spk=80, cur=76, spd=82, acc=82, kpw=90, jmp=78,
            phy=84, bal=78, sta=92, daw=88, bwi=88, trb=90, agg=85, **_GK0)
T_CB = dict(oaw=55, bct=75, dri=70, tpo=76, lpa=74, lof=72, fin=50, hea=86, spk=60, cur=60, spd=80, acc=78, kpw=80, jmp=86,
            phy=90, bal=70, sta=84, daw=90, bwi=90, trb=85, agg=88, **_GK0)
T_FB = dict(oaw=70, bct=80, dri=80, tpo=76, lpa=80, lof=82, fin=60, hea=72, spk=70, cur=74, spd=88, acc=88, kpw=76, jmp=76,
            phy=78, bal=80, sta=90, daw=84, bwi=86, trb=88, agg=82, **_GK0)
T_GK = dict(oaw=45, bct=60, dri=50, tpo=55, lpa=70, lof=75, fin=40, hea=50, spk=55, cur=55, spd=70, acc=72, kpw=82, jmp=85,
            phy=82, bal=60, sta=70, daw=45, bwi=45, trb=45, agg=50, gaw=90, gca=88, gcl=85, gre=90, gra=88)


def _p(num, name, short, pos, alt, style, ovr, h, foot, tpl, ov, sk, ai=(), age=17, wfa=3, wfu=3):
    s = dict(tpl)
    s.update(ov)
    s = {k: min(99, int(s[k])) for k in STAT_ORDER}
    return {
        'id': '9900%04d' % num, 'name': name, 'short': short, 'num': num, 'pos': pos,
        'alt': [list(a) for a in alt], 'style': style, 'ovr': ovr, 'age': age, 'h': h, 'foot': foot,
        'wfa': wfa, 'wfu': wfu, 'form': 2, 'inj': 2, 's': s, 'sk': list(sk), 'ai': list(ai),
    }


PLAYERS = [
    # ── Thủ môn ──
    _p(1, 'Wakabayashi Genzo', 'Wakabayashi', 'GK', [], 'Defensive Goalkeeper', 105, 185, 'R', T_GK,
       dict(gaw=97, gca=97, gcl=90, gre=98, gra=96, jmp=92, phy=90), ['sggk', 'gkHighPunt', 'gkPenaltySaver']),
    _p(17, 'Wakashimazu Ken', 'Wakashimazu', 'GK', [], 'Offensive Goalkeeper', 98, 184, 'R', T_GK,
       dict(gaw=88, gca=86, gcl=86, gre=95, gra=97, jmp=96, acc=82), ['shutoDefense', 'gkLongThrow']),
    _p(21, 'Morisaki Yuzo', 'Morisaki', 'GK', [], 'Defensive Goalkeeper', 82, 180, 'R', T_GK,
       dict(gaw=80, gca=80, gcl=78, gre=80, gra=78), []),
    # ── Hậu vệ ──
    _p(2, 'Ishizaki Ryo', 'Ishizaki', 'RB', [('LB', 2), ('CB', 1)], 'Defensive Full-back', 92, 165, 'R', T_FB,
       dict(bwi=88, daw=84, agg=96, sta=98, spd=86, bal=78), ['faceBlock', 'blocker', 'fightingSpirit', 'manMarking', 'trackBack']),
    _p(4, 'Jito Hiroshi', 'Jito', 'CB', [('DMF', 1)], 'Destroyer', 96, 190, 'R', T_CB,
       dict(phy=98, hea=92, jmp=92, kpw=92, bwi=92, daw=90, agg=95), ['powerBlock', 'aerialSuperiority', 'blocker', 'heading', 'fightingSpirit']),
    _p(5, 'Soda Makoto', 'Soda', 'LB', [('CB', 2), ('RB', 2)], 'Destroyer', 95, 175, 'L', T_FB,
       dict(bwi=97, agg=95, acc=93, spd=90, daw=88, phy=86), ['razorTackle', 'slidingTackle', 'interception', 'manMarking']),
    _p(3, 'Nakanishi Taichi', 'Nakanishi', 'CB', [], 'Build Up', 92, 188, 'R', T_CB,
       dict(hea=90, jmp=90, phy=94, lpa=80), ['aerialSuperiority', 'blocker']),
    _p(12, 'Takasugi Shingo', 'Takasugi', 'CB', [], 'Destroyer', 88, 186, 'R', T_CB, dict(), ['blocker', 'heading']),
    _p(13, 'Nakayama Masao', 'Nakayama', 'CB', [('LB', 2)], 'Build Up', 88, 180, 'L', T_CB,
       dict(spd=84, acc=84, lpa=80), ['interception', 'manMarking']),
    # ── Tiền vệ ──
    _p(10, 'Ozora Tsubasa', 'Tsubasa', 'CMF', [('AMF', 2), ('SS', 2), ('CF', 1), ('LWF', 1), ('RWF', 1)], 'Hole Player',
       106, 170, 'R', T_CM,
       dict(oaw=95, bct=98, dri=97, tpo=92, lpa=95, lof=92, fin=94, spk=96, cur=95, spd=92, acc=95, kpw=97, bal=96, sta=96, jmp=88),
       ['driveShot', 'goldenCombi', 'captaincy', 'doubleTouch', 'sombrero', 'oneTouchPass', 'throughPassing',
        'longRangeShooting', 'acrobaticFinishing', 'fightingSpirit', 'marseilleTurn'], ['mazingRun', 'incisiveRun'], wfa=4, wfu=4),
    _p(11, 'Misaki Taro', 'Misaki', 'CMF', [('RMF', 2), ('AMF', 2), ('RWF', 1)], 'Creative Playmaker', 103, 168, 'R', T_CM,
       dict(lpa=96, lof=94, tpo=90, oaw=92, bct=95, dri=92, fin=86, cur=90, bal=94, sta=92, spd=88, acc=92),
       ['goldenCombi', 'oneTouchPass', 'throughPassing', 'weightedPass', 'pinpointCrossing', 'noLookPass', 'hellTrick',
        'acrobaticFinishing', 'firstTimeShot'], ['incisiveRun', 'earlyCross'], wfa=4),
    _p(6, 'Matsuyama Hikaru', 'Matsuyama', 'DMF', [('CMF', 2)], 'Box To Box', 99, 175, 'R', T_DM,
       dict(sta=98, kpw=97, spk=93, fin=84, lpa=90, bwi=88, daw=88, phy=88),
       ['eagleShot', 'longRangeDrive', 'interception', 'fightingSpirit', 'weightedPass'], ['longBallExpert']),
    _p(14, 'Misugi Jun', 'Misugi', 'CMF', [('AMF', 2), ('DMF', 1)], 'Orchestrator', 101, 174, 'R', T_CM,
       dict(oaw=96, tpo=95, lpa=97, lof=93, bct=95, dri=92, fin=86, spk=88, cur=88, sta=58, daw=80, bwi=80),
       ['fieldPrince', 'oneTouchPass', 'throughPassing', 'noLookPass', 'weightedPass', 'interception']),
    _p(20, 'Aoi Shingo', 'Aoi', 'CMF', [('AMF', 2), ('LMF', 1), ('RMF', 1)], 'Hole Player', 96, 166, 'L', T_CM,
       dict(dri=95, acc=96, spd=94, bal=95, sta=96, bct=93), ['chokkakuFeint', 'doubleTouch', 'flipFlap', 'scissorsFeint', 'trackBack'],
       ['mazingRun', 'trickster']),
    _p(15, 'Sawada Takeshi', 'Sawada', 'CMF', [('DMF', 1), ('AMF', 1)], 'Box To Box', 90, 165, 'R', T_CM,
       dict(sta=94, bwi=80), ['oneTouchPass', 'trackBack']),
    _p(16, 'Izawa Mamoru', 'Izawa', 'DMF', [('CMF', 1)], 'Anchor Man', 89, 178, 'R', T_DM, dict(), ['interception', 'blocker']),
    # ── Tiền đạo ──
    _p(9, 'Hyuga Kojiro', 'Hyuga', 'CF', [('SS', 1)], 'Goal Poacher', 105, 176, 'R', T_FW,
       dict(fin=95, kpw=99, spk=97, phy=97, bal=92, spd=92, acc=93, agg=93, hea=84, jmp=86, oaw=94),
       ['tigerShot', 'longRangeDrive', 'fightingSpirit', 'firstTimeShot', 'heading', 'acrobaticFinishing'], ['incisiveRun']),
    _p(7, 'Tachibana Masao', 'Masao', 'LWF', [('RWF', 2), ('CF', 1), ('SS', 1)], 'Prolific Winger', 97, 165, 'R', T_WG,
       dict(jmp=99, acc=95, spd=92, hea=88, fin=86, bal=96, phy=74),
       ['skylabHurricane', 'acrobaticFinishing', 'heading', 'oneTouchPass', 'firstTimeShot'], ['incisiveRun']),
    _p(8, 'Tachibana Kazuo', 'Kazuo', 'RWF', [('LWF', 2), ('CF', 1), ('SS', 1)], 'Prolific Winger', 97, 165, 'L', T_WG,
       dict(jmp=99, acc=95, spd=92, hea=88, fin=86, bal=96, phy=74),
       ['skylabHurricane', 'acrobaticFinishing', 'heading', 'oneTouchPass', 'firstTimeShot'], ['incisiveRun']),
    _p(18, 'Nitta Shun', 'Nitta', 'CF', [('SS', 1)], 'Goal Poacher', 94, 172, 'R', T_FW,
       dict(spd=97, acc=97, fin=88), ['hayabusaShot', 'firstTimeShot', 'acrobaticFinishing'], ['incisiveRun']),
    _p(19, 'Sorimachi Kazuki', 'Sorimachi', 'CF', [('SS', 1)], 'Goal Poacher', 89, 174, 'R', T_FW,
       dict(fin=86, oaw=88, spd=86, acc=86, sta=88), ['firstTimeShot', 'acrobaticFinishing']),
    _p(22, 'Taki Hajime', 'Taki', 'RWF', [('RMF', 2)], 'Cross Specialist', 88, 170, 'R', T_WG,
       dict(lof=88, cur=86), ['pinpointCrossing'], ['earlyCross']),
    _p(23, 'Kisugi Teppei', 'Kisugi', 'CF', [], 'Fox In The Box', 87, 175, 'R', T_FW, dict(), ['firstTimeShot']),
]

# 4-3-3: GK LB CB CB RB DMF CMF CMF LWF CF RWF
XI = ['Wakabayashi Genzo', 'Soda Makoto', 'Nakanishi Taichi', 'Jito Hiroshi', 'Ishizaki Ryo', 'Matsuyama Hikaru',
      'Ozora Tsubasa', 'Misaki Taro', 'Tachibana Masao', 'Hyuga Kojiro', 'Tachibana Kazuo']

CLUB = {
    'key': 'tsubasa', 'name': 'Tsubasa Japan', 'short': 'JPN', 'c1': '#1f5fbf', 'c2': '#ffffff',
    'national': True, 'anime': True, 'anime_series': 'tsubasa', 'anime_tier': 'S',
    'tac': {'fm': '433', 'style': 'possession', 'adv': ['attacking_fullbacks'], 'line': 7, 'compact': 6, 'width': 8, 'press': 7},
}


def scale_tpl(tpl, delta):
    """Dịch chuyển chỉ số khuôn theo delta (giữ GK stats ở mức 40 nếu khuôn không phải thủ môn)."""
    is_gk = tpl is T_GK
    out = {}
    for k, v in tpl.items():
        if not is_gk and k.startswith('g'):
            out[k] = v
        else:
            out[k] = max(25, min(99, int(v + delta)))
    return out


def _p_team(team_idx, num, name, short, pos, alt, style, ovr, h, foot, tpl, ov, sk, ai=(), age=18, wfa=3, wfu=3):
    s = dict(tpl)
    s.update(ov)
    s = {k: max(25, min(99, int(s[k]))) for k in STAT_ORDER}
    return {
        'id': '99%02d%04d' % (team_idx, num), 'name': name, 'short': short, 'num': num, 'pos': pos,
        'alt': [list(a) for a in alt], 'style': style, 'ovr': ovr, 'age': age, 'h': h, 'foot': foot,
        'wfa': wfa, 'wfu': wfu, 'form': 2, 'inj': 2, 's': s, 'sk': list(sk), 'ai': list(ai),
    }


def _load_valid_traits():
    import os, re
    tpath = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'scripts', 'data', 'traits.gd')
    txt = open(tpath, encoding='utf-8').read()
    m = re.search(r'const DEFS := \{(.*?)\n\}', txt, re.S)
    if not m:
        raise ValueError('Không đọc được Traits.DEFS từ traits.gd')
    return set(re.findall(r'^\s*"([a-zA-Z0-9_]+)"\s*:\s*\{', m.group(1), re.M))


def _load_valid_playstyles():
    import os, re
    tpath = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'scripts', 'data', 'tac.gd')
    txt = open(tpath, encoding='utf-8').read()
    m = re.search(r'const PLAYSTYLES := \{(.*?)\n\}', txt, re.S)
    if not m:
        raise ValueError('Không đọc được Tac.PLAYSTYLES từ tac.gd')
    return set(re.findall(r'^\s*"([^"]+)"\s*:\s*\{', m.group(1), re.M))


_VALID_POS = {'GK', 'CB', 'LB', 'RB', 'LWB', 'RWB', 'DMF', 'CMF', 'LMF', 'RMF', 'AMF', 'LWF', 'RWF', 'SS', 'CF'}


def validate_clubs(all_clubs):
    valid_traits = _load_valid_traits()
    valid_styles = _load_valid_playstyles()
    seen_keys = set()
    seen_ids = set()
    for c in all_clubs:
        key = c['key']
        if '-' in key or key in seen_keys:
            raise ValueError(f'Key không hợp lệ hoặc trùng: {key}')
        seen_keys.add(key)
        ps = c['players']
        if len(ps) != 23:
            raise ValueError(f'{key}: cần đúng 23 cầu thủ, hiện có {len(ps)}')
        gks = sum(1 for p in ps if p['pos'] == 'GK')
        if gks < 2:
            raise ValueError(f'{key}: cần >= 2 GK, hiện có {gks}')
        seen_names = set()
        seen_nums = set()
        ids = {}
        for p in ps:
            if p['id'] in seen_ids:
                raise ValueError(f"{key}: trùng id toàn cục {p['id']} ({p['name']})")
            seen_ids.add(p['id'])
            if p['name'] in seen_names:
                raise ValueError(f"{key}: trùng tên {p['name']}")
            seen_names.add(p['name'])
            if not (1 <= p['num'] <= 23) or p['num'] in seen_nums:
                raise ValueError(f"{key}: số áo không hợp lệ hoặc trùng {p['num']} ({p['name']})")
            seen_nums.add(p['num'])
            ids[p['id']] = p
            if p['pos'] not in _VALID_POS:
                raise ValueError(f"{key}: pos không hợp lệ {p['pos']} ({p['name']})")
            for ap, _lvl in p['alt']:
                if ap not in _VALID_POS:
                    raise ValueError(f"{key}: alt pos không hợp lệ {ap} ({p['name']})")
            if p['style'] not in valid_styles:
                raise ValueError(f"{key}: playstyle không hợp lệ {p['style']} ({p['name']})")
            if set(p['s'].keys()) != set(STAT_ORDER):
                raise ValueError(f"{key}: thiếu stat ở {p['name']}")
            for sk_k, sk_v in p['s'].items():
                if not (25 <= sk_v <= 99):
                    raise ValueError(f"{key}: stat {sk_k}={sk_v} ngoài [25,99] ở {p['name']}")
            for tid in list(p['sk']) + list(p['ai']):
                if tid not in valid_traits:
                    raise ValueError(f"{key}: trait không tồn tại '{tid}' ở {p['name']}")
        xi = c.get('xi', [])
        if len(xi) != 11 or len(set(xi)) != 11 or any(i not in ids for i in xi):
            raise ValueError(f'{key}: xi không hợp lệ')
        if ids[xi[0]]['pos'] != 'GK':
            raise ValueError(f'{key}: xi[0] phải là GK')


def club():
    ids = {p['name']: p['id'] for p in PLAYERS}
    c = dict(CLUB)
    c['players'] = [dict(p) for p in PLAYERS]
    c['xi'] = [ids[n] for n in XI]
    return c


def clubs():
    import tsubasa_rivals
    all_clubs = [club()] + tsubasa_rivals.rivals()
    validate_clubs(all_clubs)
    return all_clubs
