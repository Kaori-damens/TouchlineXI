# -*- coding: utf-8 -*-
"""7 đội anime Blue Lock (NEL + U-20) cho build_clubs.py (dùng cá nhân, fan content).

Phân tầng OVR theo thiết kế ChatGPT Astra 6.3 × TouchlineXI:
- Tier S: Bastard München (bl_bm), Paris X Gen (bl_pxg)
- Tier A: Ubers (bl_ubers), Blue Lock Eleven (bl_eleven), Manshine City (bl_manshine)
- Tier B: Japan U-20 (bl_u20), FC Barcha (bl_barcha)

ID dải 98010001..98070023 — tách biệt hoàn toàn với CLB/ĐTQG thật và Captain Tsubasa (9900xxxx..9912xxxx).
"""
from tsubasa_team import (
    STAT_ORDER, T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK,
    scale_tpl, _load_valid_traits, _load_valid_playstyles, _VALID_POS,
)


def _bl_p(team_idx, seq, num, name, short, char_id, pos, alt, style, ovr, h, foot, tpl, ov,
          sk=(), ai=(), age=17, wfa=3, wfu=3, is_master=False):
    s = dict(tpl)
    s.update(ov)
    s = {k: max(25, min(99, int(s[k]))) for k in STAT_ORDER}
    return {
        'id': '98%02d%04d' % (team_idx, seq),
        'name': name,
        'short': short,
        'character_id': char_id,
        'is_master': bool(is_master),
        'num': int(num),
        'pos': pos,
        'alt': [list(a) for a in alt],
        'style': style,
        'ovr': int(ovr),
        'age': int(age),
        'h': int(h),
        'foot': foot,
        'wfa': int(wfa),
        'wfu': int(wfu),
        'form': 2,
        'inj': 2,
        's': s,
        'sk': list(sk),
        'ai': list(ai),
    }


def _make_bl_club(key, name, short, c1, c2, tier, arc, national, tac, featured, players, xi_names):
    ids = {p['name']: p['id'] for p in players}
    missing = [n for n in xi_names if n not in ids]
    if missing:
        raise ValueError(f'{key}: thiếu cầu thủ trong XI: {missing}')
    return {
        'key': key,
        'name': name,
        'short': short,
        'c1': c1,
        'c2': c2,
        'national': bool(national),
        'anime': True,
        'anime_series': 'blue_lock',
        'anime_tier': tier,
        'arc': arc,
        'featured_players': list(featured),
        'tac': dict(tac),
        'players': players,
        'xi': [ids[n] for n in xi_names],
    }


def _bl_bm():
    ti = 1
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, 2) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_CM, SUB_DM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -5) for t in (T_FW, T_CM, T_DM, T_CB, T_FB, T_GK))
    p = lambda seq, *a, **kw: _bl_p(ti, seq, *a, **kw)
    players = [
        # GK (3)
        p(1, 62, 'Gin Gagamaru', 'Gagamaru', 'gagamaru', 'GK', [], 'Offensive Goalkeeper', 101, 191, 'R', GK,
          dict(gaw=92, gca=88, gcl=86, gre=97, gra=96, jmp=95, acc=86, bal=90, phy=90),
          ['blWildReflex', 'blScorpionSave', 'blLastInstinct', 'gkLongThrow', 'gkPenaltySaver']),
        p(2, 1, 'Jonas Muller-BM', 'J. Muller', 'bm_gk2', 'GK', [], 'Defensive Goalkeeper', 86, 189, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(3, 12, 'Tobias Krauss', 'Krauss', 'bm_gk3', 'GK', [], 'Defensive Goalkeeper', 83, 186, 'R', SUB_GK, dict(), []),
        # DF (7)
        p(4, 15, 'Kenyu Yukimiya', 'Yukimiya', 'yukimiya', 'LB', [('LWF', 2), ('LMF', 2), ('RB', 1)], 'Full-back Finisher', 97, 184, 'R', FB,
          dict(dri=95, bct=92, acc=94, spd=92, fin=89, cur=93, sta=91, daw=72, bwi=72),
          ['blGyroShot', 'doubleTouch', 'flipFlap', 'scissorsFeint', 'outsideCurler'], ['mazingRun', 'trickster']),
        p(5, 5, 'Benedict Birkenstock', 'Birkenstock', 'birkenstock', 'CB', [], 'Destroyer', 95, 188, 'R', CB,
          dict(phy=92, daw=90, bwi=90, hea=88, jmp=88), ['blocker', 'aerialSuperiority', 'manMarking']),
        p(6, 4, 'Benedikt Mensah', 'Mensah', 'mensah', 'CB', [('RB', 1)], 'Build Up', 94, 185, 'R', CB,
          dict(daw=89, bwi=89, lpa=82, spd=84, acc=83), ['interception', 'manMarking']),
        p(7, 16, 'Ranze Kurona', 'Kurona', 'kurona', 'RB', [('RWF', 2), ('RMF', 2), ('CMF', 1)], 'Offensive Wingback', 97, 168, 'R', FB,
          dict(spd=94, acc=96, bal=94, bct=92, lpa=92, dri=90, sta=94, daw=78, bwi=78),
          ['blPlanetHotline', 'blChemicalReaction', 'oneTouchPass', 'throughPassing', 'trackBack'], ['incisiveRun']),
        p(8, 2, 'Jin Kiyora', 'Kiyora', 'kiyora', 'LB', [('LMF', 2), ('CMF', 1)], 'Offensive Wingback', 91, 165, 'R', SUB_FB,
          dict(bal=92, acc=90, dri=88, lpa=86), ['doubleTouch', 'oneTouchPass']),
        p(9, 25, 'Erik Schneider-BM', 'E. Weber', 'bm_df1', 'CB', [], 'Build Up', 88, 186, 'R', SUB_CB, dict(), ['interception']),
        p(10, 29, 'Lukas Brandt', 'Brandt', 'bm_df2', 'RB', [('LB', 2)], 'Defensive Full-back', 86, 181, 'R', SUB_FB, dict(), ['manMarking']),
        # MF (7)
        p(11, 22, 'Jingo Raichi', 'Raichi', 'raichi', 'DMF', [('CB', 2), ('CMF', 1)], 'Destroyer', 95, 182, 'R', DM,
          dict(sta=99, phy=94, agg=95, bwi=91, daw=90, trb=93),
          ['manMarking', 'interception', 'fightingSpirit', 'trackBack', 'blocker']),
        p(12, 8, 'Alexis Ness', 'Ness', 'ness', 'CMF', [('AMF', 2), ('RMF', 1)], 'Creative Playmaker', 100, 181, 'L', CM,
          dict(bct=96, dri=95, tpo=94, lpa=96, lof=93, cur=93, bal=93, sta=92, oaw=90),
          ['blMagicalPass', 'blChemicalReaction', 'oneTouchPass', 'throughPassing', 'weightedPass', 'noLookPass', 'doubleTouch'], ['trickster']),
        p(13, 23, 'Yo Hiori', 'Hiori', 'hiori', 'CMF', [('AMF', 2), ('RB', 1), ('RMF', 1)], 'Orchestrator', 99, 183, 'L', CM,
          dict(oaw=94, bct=95, tpo=93, lpa=97, lof=95, cur=94, dri=91, sta=90, daw=76),
          ['blMetavision', 'blReflexPass', 'blChemicalReaction', 'throughPassing', 'oneTouchPass', 'weightedPass', 'noLookPass']),
        p(14, 11, 'Yoichi Isagi', 'Isagi', 'isagi', 'AMF', [('SS', 2), ('CF', 2), ('CMF', 2)], 'Hole Player', 105, 175, 'R', CM,
          dict(oaw=99, bct=94, tpo=92, lpa=94, lof=88, fin=95, spk=88, cur=86, spd=89, acc=92, kpw=90, bal=90, sta=95, daw=82, bwi=78),
          ['blMetavision', 'blDirectShot', 'blChemicalReaction', 'blTwoGunVolley', 'firstTimeShot', 'oneTouchPass', 'throughPassing', 'interception', 'fightingSpirit'],
          ['incisiveRun'], wfa=4, wfu=4),
        p(15, 20, 'Simon Birnbaum', 'Birnbaum', 'bm_mf1', 'DMF', [('CMF', 2)], 'Anchor Man', 89, 183, 'R', SUB_DM, dict(), ['interception']),
        p(16, 21, 'Moritz Hahn', 'Hahn', 'bm_mf2', 'CMF', [('AMF', 1)], 'Box To Box', 87, 178, 'R', SUB_CM, dict(), ['oneTouchPass']),
        p(17, 27, 'Felix Vogel', 'Vogel', 'bm_mf3', 'RMF', [('RWF', 2)], 'Cross Specialist', 85, 176, 'R', scale_tpl(T_WG, -6), dict(), ['pinpointCrossing']),
        # FW (6)
        p(18, 50, 'Rensuke Kunigami', 'Kunigami', 'kunigami', 'CF', [('SS', 1), ('AMF', 1)], 'Goal Poacher', 100, 188, 'L', FW,
          dict(phy=98, kpw=99, fin=94, hea=90, jmp=90, spd=91, acc=89, bal=88, oaw=92, sta=92),
          ['blHeroCannon', 'blAmbidexterity', 'longRangeDrive', 'firstTimeShot', 'heading', 'fightingSpirit'],
          ['incisiveRun'], wfa=4, wfu=4),
        p(19, 10, 'Michael Kaiser', 'Kaiser', 'kaiser', 'CF', [('SS', 2), ('AMF', 1)], 'Goal Poacher', 107, 186, 'R', FW,
          dict(oaw=98, bct=95, dri=94, tpo=92, fin=98, kpw=99, spk=95, cur=95, spd=95, acc=96, phy=89, bal=92, sta=94, hea=86, jmp=88),
          ['blKaiserImpact', 'blKaiserMagnus', 'blMetavision', 'blChemicalReaction', 'firstTimeShot', 'risingShots', 'outsideCurler', 'longRangeShooting', 'doubleTouch', 'captaincy'],
          ['incisiveRun', 'mazingRun'], age=19, wfa=4, wfu=4),
        p(20, 9, 'Noel Noa', 'Noa', 'noa', 'CF', [('SS', 2), ('AMF', 1)], 'Fox In The Box', 108, 187, 'R', FW,
          dict(oaw=99, bct=97, dri=95, tpo=96, lpa=92, fin=99, kpw=97, spd=95, acc=95, phy=96, bal=96, sta=94, hea=90, jmp=90),
          ['blRationalFinish', 'blAmbidexterity', 'blMetavision', 'firstTimeShot', 'acrobaticFinishing', 'oneTouchPass', 'captaincy', 'fightingSpirit'],
          ['incisiveRun'], age=31, wfa=4, wfu=4, is_master=True),
        p(21, 36, 'Gurimu Igarashi', 'Igarashi', 'igarashi', 'CF', [('SS', 1)], 'Dummy Runner', 85, 172, 'R', SUB_FW, dict(agg=94, oaw=82), ['gamesmanship', 'fightingSpirit']),
        p(22, 19, 'Teppei Neru', 'Neru', 'neru', 'RWF', [('RB', 2)], 'Prolific Winger', 89, 174, 'R', scale_tpl(T_WG, -4), dict(spd=94, acc=94), ['trackBack']),
        p(23, 30, 'Ali Gesner', 'Gesner', 'gesner', 'CF', [('LWF', 1)], 'Goal Poacher', 88, 180, 'R', SUB_FW, dict(), ['firstTimeShot']),
    ]
    # 4-1-2-1-2: GK, LB, CB, CB, RB, DMF, CMF, CMF, AMF, CF, CF
    xi = [
        'Gin Gagamaru', 'Kenyu Yukimiya', 'Benedict Birkenstock', 'Benedikt Mensah', 'Ranze Kurona',
        'Jingo Raichi', 'Alexis Ness', 'Yo Hiori', 'Yoichi Isagi', 'Rensuke Kunigami', 'Michael Kaiser',
    ]
    return _make_bl_club(
        'bl_bm', 'Bastard München', 'BM', '#B71C1C', '#171A22', 'S', 'nel', False,
        {'fm': '41212', 'style': 'quick_counter', 'adv': ['gegenpress'], 'line': 7, 'compact': 7, 'width': 6, 'press': 8},
        ['Isagi', 'Kaiser', 'Kunigami'], players, xi,
    )


def _bl_pxg():
    ti = 2
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, 2) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_CM, SUB_DM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -5) for t in (T_FW, T_CM, T_DM, T_CB, T_FB, T_GK))
    p = lambda seq, *a, **kw: _bl_p(ti, seq, *a, **kw)
    players = [
        # GK (3)
        p(1, 1, 'Bastien Dupont', 'Dupont', 'pxg_gk1', 'GK', [], 'Offensive Goalkeeper', 97, 190, 'R', GK,
          dict(gaw=91, gca=90, gcl=88, gre=93, gra=92, jmp=90), ['gkHighPunt', 'gkPenaltySaver']),
        p(2, 16, 'Mathis Moreau', 'Moreau', 'pxg_gk2', 'GK', [], 'Defensive Goalkeeper', 85, 188, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(3, 30, 'Luc Bernard', 'Bernard', 'pxg_gk3', 'GK', [], 'Defensive Goalkeeper', 82, 185, 'R', SUB_GK, dict(), []),
        # DF (7)
        p(4, 3, 'Hugo Laurent', 'Laurent', 'pxg_lb', 'LB', [('LWB', 2)], 'Offensive Wingback', 95, 179, 'L', FB,
          dict(spd=91, acc=91, lof=86, daw=86, bwi=86), ['pinpointCrossing', 'interception']),
        p(5, 4, 'Jean Girard', 'Girard', 'pxg_cb1', 'CB', [], 'Destroyer', 97, 188, 'R', CB,
          dict(phy=94, daw=91, bwi=91, hea=90, jmp=90), ['blocker', 'aerialSuperiority', 'manMarking']),
        p(6, 5, 'Antoine Lefevre', 'Lefevre', 'pxg_cb2', 'CB', [('DMF', 1)], 'Build Up', 96, 186, 'R', CB,
          dict(daw=90, bwi=90, lpa=84, spd=85, acc=84), ['interception', 'manMarking']),
        p(7, 2, 'Remi Marchand', 'Marchand', 'pxg_rb', 'RB', [('RWB', 2)], 'Defensive Full-back', 96, 181, 'R', FB,
          dict(spd=91, acc=90, bwi=89, daw=88, sta=93), ['manMarking', 'slidingTackle', 'interception']),
        p(8, 12, 'Nicolas Roux', 'Roux', 'pxg_df3', 'CB', [], 'Destroyer', 89, 187, 'R', SUB_CB, dict(), ['blocker']),
        p(9, 14, 'Julien Mercier', 'Mercier', 'pxg_df4', 'LB', [('RB', 2)], 'Defensive Full-back', 87, 178, 'L', SUB_FB, dict(), ['trackBack']),
        p(10, 21, 'Damien Petit', 'Petit', 'pxg_df5', 'CB', [], 'Build Up', 85, 185, 'R', SUB_CB, dict(), ['interception']),
        # MF (7)
        p(11, 69, 'Tabito Karasu', 'Karasu', 'karasu', 'DMF', [('CMF', 2)], 'Anchor Man', 99, 183, 'R', DM,
          dict(bct=92, dri=90, tpo=94, lpa=92, lof=88, daw=92, bwi=93, trb=92, sta=94, phy=88),
          ['blWeaknessHunter', 'interception', 'manMarking', 'oneTouchPass', 'throughPassing', 'captaincy']),
        p(12, 20, 'Aoshi Tokimitsu', 'Tokimitsu', 'tokimitsu', 'CMF', [('DMF', 2), ('LB', 1)], 'Box To Box', 97, 182, 'R', CM,
          dict(sta=99, phy=96, spd=91, acc=92, bwi=90, trb=92, agg=92, dri=88),
          ['trackBack', 'fightingSpirit', 'interception', 'manMarking']),
        p(13, 18, 'Nijiro Nanase', 'Nanase', 'nanase', 'CMF', [('AMF', 1), ('LMF', 1)], 'Box To Box', 96, 178, 'R', CM,
          dict(sta=95, lpa=90, bct=91, oaw=90, bal=89, trb=86),
          ['oneTouchPass', 'trackBack', 'fightingSpirit', 'throughPassing'], wfa=4, wfu=4),
        p(14, 15, 'Charles Chevalier', 'Charles', 'charles', 'AMF', [('CMF', 2), ('SS', 1)], 'Creative Playmaker', 103, 174, 'R', CM,
          dict(oaw=96, bct=96, dri=95, tpo=93, lpa=98, lof=97, cur=95, fin=84, spk=90, acc=92, bal=94, sta=91),
          ['blContrarianPass', 'blChemicalReaction', 'noLookPass', 'throughPassing', 'oneTouchPass', 'weightedPass', 'lowLoftedPass', 'doubleTouch'],
          ['trickster', 'incisiveRun'], age=15),
        p(15, 19, 'Pierre Colin', 'Colin', 'pxg_mf1', 'DMF', [('CMF', 1)], 'Anchor Man', 89, 182, 'R', SUB_DM, dict(), ['interception']),
        p(16, 22, 'Enzo Garnier', 'Garnier', 'pxg_mf2', 'CMF', [('AMF', 1)], 'Orchestrator', 87, 177, 'R', SUB_CM, dict(), ['weightedPass']),
        p(17, 24, 'Louis Faure', 'Faure', 'pxg_mf3', 'LMF', [('LWF', 2)], 'Prolific Winger', 86, 175, 'L', scale_tpl(T_WG, -5), dict(), ['doubleTouch']),
        # FW (6)
        p(18, 9, 'Rin Itoshi', 'Rin', 'rin', 'CF', [('SS', 2), ('AMF', 2)], 'Goal Poacher', 106, 186, 'R', FW,
          dict(oaw=98, bct=96, dri=96, tpo=94, lpa=92, lof=88, fin=97, cur=97, spk=95, kpw=95, spd=93, acc=94, phy=88, bal=93, sta=95),
          ['blDestroyerShot', 'blDestroyerFlow', 'blChemicalReaction', 'outsideCurler', 'longRangeShooting', 'firstTimeShot', 'doubleTouch', 'marseilleTurn', 'fightingSpirit'],
          ['incisiveRun', 'mazingRun'], wfa=4, wfu=4),
        p(19, 99, 'Ryusei Shidou', 'Shidou', 'shidou', 'CF', [('SS', 1)], 'Fox In The Box', 104, 185, 'R', FW,
          dict(oaw=98, bct=92, dri=90, fin=97, hea=92, jmp=97, kpw=96, spd=94, acc=96, phy=93, bal=95, agg=96, sta=92),
          ['blDragonDrive', 'blBigBangDrive', 'blChemicalReaction', 'acrobaticFinishing', 'firstTimeShot', 'heading', 'risingShots', 'fightingSpirit'],
          ['incisiveRun']),
        p(20, 7, 'Julian Loki', 'Loki', 'loki', 'CF', [('RWF', 2), ('LWF', 2), ('SS', 2)], 'Goal Poacher', 107, 178, 'R', FW,
          dict(oaw=97, bct=95, dri=97, tpo=92, fin=96, kpw=94, spd=99, acc=99, bal=95, sta=93, phy=84),
          ['blGodspeed', 'firstTimeShot', 'doubleTouch', 'stepOnSkillControl', 'outsideCurler', 'captaincy'],
          ['mazingRun', 'incisiveRun'], age=17, is_master=True),
        p(21, 56, 'Tsurugi Zantetsu', 'Zantetsu', 'zantetsu', 'RWF', [('RMF', 2), ('CF', 1)], 'Prolific Winger', 94, 180, 'L', scale_tpl(T_WG, 1),
          dict(acc=99, spd=97, fin=88, cur=88, kpw=91), ['outsideCurler', 'firstTimeShot', 'trackBack'], ['mazingRun']),
        p(22, 17, 'Theo Chevalier-PXG', 'Theo', 'pxg_fw1', 'CF', [], 'Goal Poacher', 87, 181, 'R', SUB_FW, dict(), ['firstTimeShot']),
        p(23, 27, 'Hugo Bonnet', 'Bonnet', 'pxg_fw2', 'LWF', [('RWF', 1)], 'Prolific Winger', 85, 176, 'R', scale_tpl(T_WG, -6), dict(), ['doubleTouch']),
    ]
    xi = [
        'Bastien Dupont', 'Hugo Laurent', 'Jean Girard', 'Antoine Lefevre', 'Remi Marchand',
        'Tabito Karasu', 'Aoshi Tokimitsu', 'Nijiro Nanase', 'Charles Chevalier', 'Rin Itoshi', 'Ryusei Shidou',
    ]
    return _make_bl_club(
        'bl_pxg', 'Paris X Gen', 'PXG', '#16254A', '#FF365E', 'S', 'nel', False,
        {'fm': '41212', 'style': 'quick_counter', 'adv': ['gegenpress', 'attacking_fullbacks'], 'line': 8, 'compact': 6, 'width': 7, 'press': 9},
        ['Rin', 'Shidou', 'Charles'], players, xi,
    )


def _bl_ubers():
    ti = 3
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, 0) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_CM, SUB_DM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -6) for t in (T_FW, T_CM, T_DM, T_CB, T_FB, T_GK))
    p = lambda seq, *a, **kw: _bl_p(ti, seq, *a, **kw)
    players = [
        # GK (3)
        p(1, 1, 'Gen Fukaku', 'Fukaku', 'fukaku', 'GK', [], 'Defensive Goalkeeper', 93, 188, 'R', GK,
          dict(gaw=90, gca=89, gcl=86, gre=90, gra=89), ['gkHighPunt']),
        p(2, 12, 'Matteo Conti', 'Conti', 'ub_gk2', 'GK', [], 'Defensive Goalkeeper', 84, 187, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(3, 22, 'Davide Rossi-UB', 'D. Rossi', 'ub_gk3', 'GK', [], 'Defensive Goalkeeper', 80, 184, 'R', SUB_GK, dict(), []),
        # DF (8)
        p(4, 3, 'Jyubei Aryu', 'Aryu', 'aryu', 'CB', [('DMF', 1)], 'Build Up', 96, 195, 'R', CB,
          dict(jmp=99, hea=95, daw=91, bwi=91, phy=89, lpa=82),
          ['blAerialDominance', 'aerialSuperiority', 'heading', 'blocker', 'acrobaticClear']),
        p(5, 2, 'Don Lorenzo', 'Lorenzo', 'lorenzo', 'CB', [('DMF', 2), ('CMF', 1)], 'Extra Frontman', 105, 190, 'R', CB,
          dict(daw=98, bwi=98, trb=95, agg=94, phy=94, spd=92, acc=93, dri=94, bct=93, lpa=92, sta=96),
          ['blAceEater', 'blZombieDribble', 'manMarking', 'interception', 'blocker', 'slidingTackle', 'marseilleTurn'],
          ['mazingRun'], age=19),
        p(6, 19, 'Oliver Aiku', 'Aiku', 'aiku', 'CB', [('DMF', 1)], 'Destroyer', 101, 190, 'R', CB,
          dict(daw=96, bwi=95, phy=95, hea=93, jmp=95, spd=90, acc=89, lpa=85, sta=95, agg=90),
          ['blDefensiveMeta', 'blSerpentBlock', 'captaincy', 'blocker', 'interception', 'aerialSuperiority', 'manMarking', 'heading'], age=19),
        p(7, 25, 'Ikki Niko', 'Niko', 'niko', 'DMF', [('CB', 2), ('CMF', 1)], 'Anchor Man', 98, 173, 'R', DM,
          dict(daw=94, bwi=93, lpa=93, lof=90, oaw=88, bct=89, sta=94, agg=88),
          ['blDefensiveMeta', 'interception', 'manMarking', 'weightedPass', 'throughPassing']),
        p(8, 28, 'Drago', 'Drago', 'drago', 'CB', [], 'Destroyer', 87, 187, 'R', SUB_CB, dict(), ['blocker']),
        p(9, 14, 'Andrea Gallo', 'Gallo', 'ub_df1', 'CB', [], 'Build Up', 86, 186, 'R', SUB_CB, dict(), ['interception']),
        p(10, 16, 'Marco Lombardi', 'Lombardi', 'ub_df2', 'RB', [('RWB', 2)], 'Defensive Full-back', 86, 180, 'R', SUB_FB, dict(), ['manMarking']),
        p(11, 21, 'Lorenzo Serra', 'Serra', 'ub_df3', 'LB', [('LWB', 2)], 'Defensive Full-back', 85, 179, 'L', SUB_FB, dict(), ['trackBack']),
        # MF (7)
        p(12, 11, 'Luca Ferri', 'Ferri', 'ub_lwb', 'LWB', [('LB', 2), ('LMF', 2)], 'Offensive Wingback', 91, 178, 'L', FB,
          dict(sta=92, spd=87, lof=84, bwi=84), ['pinpointCrossing', 'trackBack']),
        p(13, 8, 'Federico Bruno', 'Bruno', 'ub_cm1', 'CMF', [('DMF', 2)], 'Box To Box', 92, 180, 'R', CM,
          dict(sta=92, lpa=87, bwi=82), ['oneTouchPass', 'interception', 'trackBack']),
        p(14, 10, 'Riccardo Moretti', 'Moretti', 'ub_cm2', 'CMF', [('AMF', 1)], 'Orchestrator', 92, 178, 'R', CM,
          dict(lpa=90, lof=88, bct=88), ['throughPassing', 'weightedPass']),
        p(15, 7, 'Paolo Greco', 'Greco', 'ub_rwb', 'RWB', [('RB', 2), ('RMF', 2)], 'Offensive Wingback', 91, 179, 'R', FB,
          dict(sta=92, spd=88, lof=84, bwi=84), ['pinpointCrossing', 'trackBack']),
        p(16, 17, 'Abdi', 'Abdi', 'abdi', 'RWB', [('RMF', 1)], 'Defensive Full-back', 87, 178, 'R', SUB_FB, dict(spd=88), ['manMarking']),
        p(17, 23, 'Rico Esposito', 'Esposito', 'ub_mf1', 'DMF', [('CMF', 2)], 'Anchor Man', 85, 181, 'R', SUB_DM, dict(), ['interception']),
        p(18, 24, 'Giulio Ricci', 'Ricci', 'ub_mf2', 'CMF', [], 'Box To Box', 84, 177, 'R', SUB_CM, dict(), ['oneTouchPass']),
        # FW (5)
        p(19, 9, 'Shuto Sendou', 'Sendou', 'sendou', 'CF', [('SS', 2), ('AMF', 2)], 'Dummy Runner', 92, 178, 'R', FW,
          dict(oaw=89, fin=88, sta=92, spd=87, acc=88, bwi=72),
          ['firstTimeShot', 'trackBack', 'fightingSpirit']),
        p(20, 13, 'Shoei Barou', 'Barou', 'barou', 'CF', [('SS', 1)], 'Goal Poacher', 104, 187, 'R', FW,
          dict(oaw=97, bct=93, dri=93, fin=97, kpw=99, spk=94, cur=92, phy=96, bal=92, spd=92, acc=93, hea=88, jmp=88, agg=96, sta=93),
          ['blKingsShot', 'blPredatorEye', 'blChemicalReaction', 'longRangeDrive', 'risingShots', 'firstTimeShot', 'doubleTouch', 'fightingSpirit'],
          ['incisiveRun', 'mazingRun']),
        p(21, 5, 'Marc Snuffy', 'Snuffy', 'snuffy', 'CF', [('AMF', 2), ('CMF', 2), ('SS', 2)], 'Deep-Lying Forward', 106, 188, 'R', FW,
          dict(oaw=99, bct=96, dri=94, tpo=96, lpa=97, lof=95, fin=94, phy=95, bal=94, sta=96, daw=88, bwi=86, spd=89, acc=90),
          ['blTacticalBlueprint', 'blMetavision', 'blChemicalReaction', 'oneTouchPass', 'throughPassing', 'weightedPass', 'captaincy', 'fightingSpirit'],
          age=30, wfa=4, wfu=4, is_master=True),
        p(22, 18, 'Peron', 'Peron', 'peron', 'CF', [], 'Target Man', 86, 186, 'R', SUB_FW, dict(phy=89, hea=86), ['heading']),
        p(23, 27, 'Rico Rinaldi', 'Rinaldi', 'ub_fw1', 'SS', [('AMF', 1)], 'Goal Poacher', 83, 178, 'R', SUB_FW, dict(), ['firstTimeShot']),
    ]
    # 3-5-2: GK, CB, CB, CB, LWB, DMF, CMF, CMF, RWB, CF, CF
    xi = [
        'Gen Fukaku', 'Jyubei Aryu', 'Don Lorenzo', 'Oliver Aiku',
        'Luca Ferri', 'Ikki Niko', 'Federico Bruno', 'Riccardo Moretti', 'Paolo Greco',
        'Shuto Sendou', 'Shoei Barou',
    ]
    return _make_bl_club(
        'bl_ubers', 'Ubers', 'UBR', '#191C24', '#F3F4F6', 'A', 'nel', False,
        {'fm': '352', 'style': 'long_ball_counter', 'adv': ['deep_line', 'tight_marking'], 'line': 4, 'compact': 9, 'width': 5, 'press': 6},
        ['Barou', 'Lorenzo', 'Aiku'], players, xi,
    )


def _bl_manshine():
    ti = 4
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -1) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_CM, SUB_DM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -6) for t in (T_FW, T_CM, T_DM, T_CB, T_FB, T_GK))
    p = lambda seq, *a, **kw: _bl_p(ti, seq, *a, **kw)
    players = [
        # GK (3)
        p(1, 1, 'Arthur Hayes', 'Hayes', 'mc_gk1', 'GK', [], 'Offensive Goalkeeper', 92, 189, 'R', GK,
          dict(gaw=89, gca=87, gcl=86, gre=90, gra=90), ['gkHighPunt']),
        p(2, 13, 'Callum Price', 'Price', 'mc_gk2', 'GK', [], 'Defensive Goalkeeper', 83, 186, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(3, 25, 'Owen Turner', 'Turner', 'mc_gk3', 'GK', [], 'Defensive Goalkeeper', 80, 184, 'R', SUB_GK, dict(), []),
        # DF (7)
        p(4, 3, 'Alfie Ward', 'Ward', 'mc_lb', 'LB', [('LWB', 2)], 'Offensive Wingback', 91, 179, 'L', FB,
          dict(spd=88, acc=88, sta=90), ['pinpointCrossing', 'trackBack']),
        p(5, 5, 'Harry Cooper', 'Cooper', 'mc_cb1', 'CB', [], 'Destroyer', 92, 188, 'R', CB,
          dict(phy=92, hea=88, daw=87, bwi=87), ['blocker', 'aerialSuperiority']),
        p(6, 6, 'Ben Collins', 'Collins', 'mc_cb2', 'CB', [('DMF', 1)], 'Build Up', 92, 186, 'R', CB,
          dict(daw=87, bwi=87, lpa=80), ['interception', 'manMarking']),
        p(7, 2, 'Jack Bennett', 'Bennett', 'mc_rb', 'RB', [('RWB', 2)], 'Defensive Full-back', 91, 180, 'R', FB,
          dict(daw=85, bwi=86, sta=90), ['manMarking', 'interception']),
        p(8, 12, 'Sam Hughes', 'Hughes', 'mc_df3', 'CB', [], 'Destroyer', 85, 187, 'R', SUB_CB, dict(), ['blocker']),
        p(9, 24, 'Daniel Morris', 'Morris', 'mc_df4', 'LB', [('RB', 2)], 'Defensive Full-back', 84, 178, 'L', SUB_FB, dict(), ['trackBack']),
        p(10, 19, 'George Bailey', 'Bailey', 'mc_df5', 'CB', [], 'Build Up', 82, 185, 'R', SUB_CB, dict(), ['interception']),
        # MF (7)
        p(11, 18, 'Liam Foster', 'Foster', 'mc_dm', 'DMF', [('CMF', 2)], 'Anchor Man', 91, 182, 'R', DM,
          dict(bwi=87, daw=86, sta=91), ['interception', 'manMarking']),
        p(12, 14, 'Reo Mikage', 'Reo', 'reo', 'CMF', [('AMF', 2), ('DMF', 2), ('CB', 2), ('RB', 1)], 'Box To Box', 100, 185, 'R', CM,
          dict(oaw=93, bct=94, dri=92, tpo=93, lpa=94, lof=92, fin=88, spk=86, cur=88, spd=90, acc=91, phy=88, bal=90, sta=95, daw=88, bwi=88),
          ['blChameleonCopy', 'blChemicalReaction', 'oneTouchPass', 'throughPassing', 'weightedPass', 'interception', 'manMarking', 'captaincy'],
          ['incisiveRun']),
        p(13, 8, 'Ethan Brooks', 'Brooks', 'mc_cm2', 'CMF', [('AMF', 1)], 'Box To Box', 92, 180, 'R', CM,
          dict(sta=92, lpa=86), ['oneTouchPass', 'trackBack']),
        p(14, 16, 'Reiji Hiiragi', 'Hiiragi', 'hiiragi', 'AMF', [('CMF', 2), ('SS', 1)], 'Creative Playmaker', 90, 182, 'R', SUB_CM,
          dict(bct=89, lpa=88, oaw=87), ['throughPassing', 'oneTouchPass']),
        p(15, 22, 'Kengo Wanima', 'Wanima', 'wanima', 'CMF', [('RMF', 2)], 'Box To Box', 87, 177, 'R', SUB_CM, dict(), ['oneTouchPass']),
        p(16, 20, 'Toby Barker', 'Barker', 'mc_mf1', 'DMF', [], 'Anchor Man', 84, 181, 'R', SUB_DM, dict(), ['interception']),
        p(17, 23, 'Oliver Bell', 'Bell', 'mc_mf2', 'LMF', [('LWF', 1)], 'Prolific Winger', 82, 175, 'L', scale_tpl(T_WG, -6), dict(), ['doubleTouch']),
        # FW (6)
        p(18, 4, 'Hyoma Chigiri', 'Chigiri', 'chigiri', 'LWF', [('LMF', 2), ('LB', 2), ('RWF', 1)], 'Prolific Winger', 101, 177, 'R', WG,
          dict(spd=99, acc=98, dri=94, bct=90, fin=90, cur=93, sta=93, bal=92, oaw=92, lof=86),
          ['blPantherSprint', 'blPantherSniper', 'outsideCurler', 'doubleTouch', 'pinpointCrossing', 'firstTimeShot'],
          ['mazingRun', 'incisiveRun']),
        p(19, 7, 'Seishiro Nagi', 'Nagi', 'nagi', 'CF', [('SS', 2), ('AMF', 2)], 'Fox In The Box', 102, 190, 'R', FW,
          dict(oaw=96, bct=99, tpo=95, fin=95, hea=90, jmp=94, phy=88, bal=94, kpw=91, spd=85, acc=87, sta=84),
          ['blZeroTrap', 'blFiveVolley', 'blChemicalReaction', 'stepOnSkillControl', 'acrobaticFinishing', 'firstTimeShot', 'sombrero', 'heading'],
          ['incisiveRun']),
        p(20, 10, 'Agi', 'Agi', 'agi', 'RWF', [('CF', 2), ('AMF', 1)], 'Target Man', 94, 190, 'R', WG,
          dict(phy=90, jmp=92, hea=88, lpa=86, oaw=88), ['aerialSuperiority', 'heading', 'oneTouchPass']),
        p(21, 9, 'Chris Prince', 'Prince', 'prince', 'CF', [('SS', 2), ('RWF', 1)], 'Goal Poacher', 107, 191, 'R', FW,
          dict(oaw=97, bct=94, dri=93, fin=97, kpw=99, spk=95, spd=96, acc=96, phy=99, bal=94, jmp=97, hea=93, sta=96),
          ['blPerfectKnuckle', 'knuckleShot', 'longRangeDrive', 'risingShots', 'aerialSuperiority', 'captaincy'],
          ['incisiveRun'], age=28, is_master=True),
        p(22, 15, 'Junichi Wanima', 'J. Wanima', 'j_wanima', 'RWF', [('RMF', 2)], 'Cross Specialist', 88, 179, 'R', scale_tpl(T_WG, -4), dict(), ['pinpointCrossing']),
        p(23, 21, 'Ryan Shaw', 'Shaw', 'mc_fw1', 'CF', [], 'Goal Poacher', 84, 182, 'R', SUB_FW, dict(), ['firstTimeShot']),
    ]
    xi = [
        'Arthur Hayes', 'Alfie Ward', 'Harry Cooper', 'Ben Collins', 'Jack Bennett',
        'Liam Foster', 'Reo Mikage', 'Ethan Brooks',
        'Hyoma Chigiri', 'Seishiro Nagi', 'Agi',
    ]
    return _make_bl_club(
        'bl_manshine', 'Manshine City', 'MSC', '#6CC9EF', '#FFFFFF', 'A', 'nel', False,
        {'fm': '433', 'style': 'out_wide', 'adv': ['attacking_fullbacks', 'centering_targets'], 'line': 6, 'compact': 6, 'width': 9, 'press': 7},
        ['Nagi', 'Reo', 'Chigiri'], players, xi,
    )


def _bl_barcha():
    ti = 5
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -2) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_CM, SUB_DM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -7) for t in (T_FW, T_CM, T_DM, T_CB, T_FB, T_GK))
    p = lambda seq, *a, **kw: _bl_p(ti, seq, *a, **kw)
    players = [
        # GK (3)
        p(1, 1, 'Carlos Navarro', 'Navarro', 'bc_gk1', 'GK', [], 'Offensive Goalkeeper', 89, 187, 'R', GK,
          dict(gaw=87, gca=85, gcl=85, gre=88, gra=88), ['gkLowPunt']),
        p(2, 13, 'Jordi Blanco', 'Blanco', 'bc_gk2', 'GK', [], 'Defensive Goalkeeper', 81, 185, 'R', SUB_GK, dict(), []),
        p(3, 25, 'Diego Torres-BC', 'Torres', 'bc_gk3', 'GK', [], 'Defensive Goalkeeper', 78, 183, 'R', SUB_GK, dict(), []),
        # DF (7)
        p(4, 3, 'Miroku Darai', 'Darai', 'darai', 'LB', [('RB', 2), ('CB', 1)], 'Defensive Full-back', 89, 178, 'L', FB,
          dict(spd=88, acc=88, daw=84, bwi=85), ['manMarking', 'interception']),
        p(5, 4, 'Pablo Ruiz', 'Ruiz', 'bc_cb1', 'CB', [], 'Build Up', 90, 184, 'R', CB,
          dict(lpa=82, bct=82, daw=85), ['interception']),
        p(6, 5, 'Javier Molina', 'Molina', 'bc_cb2', 'CB', [('DMF', 1)], 'Destroyer', 90, 186, 'R', CB,
          dict(daw=86, bwi=86, phy=86), ['blocker', 'manMarking']),
        p(7, 2, 'Sergio Vega', 'Vega', 'bc_rb', 'RB', [('RWB', 2)], 'Offensive Wingback', 89, 176, 'R', FB,
          dict(lpa=82, dri=83, spd=87), ['oneTouchPass', 'pinpointCrossing']),
        p(8, 15, 'Adrian Castro', 'Castro', 'bc_df3', 'CB', [], 'Build Up', 83, 185, 'R', SUB_CB, dict(), ['interception']),
        p(9, 16, 'Marcos Vidal', 'Vidal', 'bc_df4', 'LB', [('RB', 1)], 'Offensive Wingback', 82, 175, 'L', SUB_FB, dict(), ['trackBack']),
        p(10, 18, 'Ivan Delgado', 'Delgado', 'bc_df5', 'CB', [], 'Destroyer', 80, 184, 'R', SUB_CB, dict(), ['blocker']),
        # MF (7)
        p(11, 6, 'Haru Hayate', 'Hayate', 'hayate', 'DMF', [('CMF', 2)], 'Anchor Man', 90, 180, 'R', DM,
          dict(lpa=86, sta=89, bwi=85, daw=84), ['interception', 'oneTouchPass']),
        p(12, 14, 'Raul Serrano', 'Serrano', 'bc_cm1', 'CMF', [('AMF', 1)], 'Orchestrator', 89, 174, 'R', CM,
          dict(lpa=89, bct=89, tpo=86), ['oneTouchPass', 'throughPassing']),
        p(13, 17, 'Miguel Ortiz', 'Ortiz', 'bc_cm2', 'CMF', [('AMF', 2)], 'Creative Playmaker', 90, 175, 'L', CM,
          dict(lpa=90, bct=90, dri=88), ['oneTouchPass', 'throughPassing', 'weightedPass']),
        p(14, 19, 'Tetsuya Himizu', 'Himizu', 'himizu', 'CMF', [('AMF', 2)], 'Creative Playmaker', 86, 174, 'R', SUB_CM, dict(dri=88), ['doubleTouch']),
        p(15, 20, 'Kento Wakatsuki', 'Wakatsuki', 'wakatsuki', 'DMF', [], 'Box To Box', 84, 177, 'R', SUB_DM, dict(), ['trackBack']),
        p(16, 21, 'Hugo Romero', 'Romero', 'bc_mf1', 'LMF', [('LWF', 1)], 'Roaming Flank', 82, 173, 'L', scale_tpl(T_WG, -7), dict(), ['doubleTouch']),
        p(17, 22, 'Mateo Cano', 'Cano', 'bc_mf2', 'CMF', [], 'Orchestrator', 81, 175, 'R', SUB_CM, dict(), ['oneTouchPass']),
        # FW (6)
        p(18, 8, 'Meguru Bachira', 'Bachira', 'bachira', 'LWF', [('CF', 2), ('AMF', 2), ('RWF', 2)], 'Roaming Flank', 103, 176, 'R', WG,
          dict(oaw=94, bct=97, dri=99, tpo=97, lpa=92, lof=90, fin=91, cur=92, spd=92, acc=95, bal=97, sta=93),
          ['blMonsterDribble', 'blChemicalReaction', 'doubleTouch', 'flipFlap', 'scissorsFeint', 'sombrero', 'hellTrick', 'marseilleTurn', 'noLookPass', 'throughPassing'],
          ['mazingRun', 'trickster']),
        p(19, 9, 'Ignacio Ruiz', 'Ignacio', 'ignacio', 'CF', [('SS', 1)], 'Goal Poacher', 91, 181, 'R', FW,
          dict(fin=88, bct=86, oaw=88), ['firstTimeShot', 'oneTouchPass']),
        p(20, 7, 'Eita Otoya', 'Otoya', 'otoya', 'RWF', [('RMF', 2), ('CF', 2), ('SS', 2)], 'Roaming Flank', 96, 177, 'R', WG,
          dict(oaw=94, spd=94, acc=95, fin=89, bct=89, dri=89, bal=90, sta=91),
          ['blShadowStep', 'blChemicalReaction', 'firstTimeShot', 'oneTouchPass', 'doubleTouch'],
          ['incisiveRun']),
        p(21, 10, 'Lavinho', 'Lavinho', 'lavinho', 'LWF', [('RWF', 2), ('CF', 2), ('AMF', 2)], 'Prolific Winger', 106, 180, 'R', WG,
          dict(oaw=96, bct=99, dri=99, tpo=99, lpa=92, fin=94, cur=95, spd=94, acc=97, bal=99, sta=91),
          ['blGingaFreedom', 'doubleTouch', 'flipFlap', 'sombrero', 'hellTrick', 'marseilleTurn', 'rabona', 'outsideCurler', 'captaincy'],
          ['mazingRun', 'trickster'], age=29, is_master=True),
        p(22, 11, 'Kento Kitsunezato', 'Kitsunezato', 'kitsunezato', 'RWF', [('CF', 1)], 'Prolific Winger', 85, 174, 'R', scale_tpl(T_WG, -6), dict(), ['doubleTouch']),
        p(23, 23, 'Alvaro Diaz', 'A. Diaz', 'bc_fw1', 'CF', [], 'Fox In The Box', 81, 179, 'R', SUB_FW, dict(), ['firstTimeShot']),
    ]
    xi = [
        'Carlos Navarro', 'Miroku Darai', 'Pablo Ruiz', 'Javier Molina', 'Sergio Vega',
        'Haru Hayate', 'Raul Serrano', 'Miguel Ortiz',
        'Meguru Bachira', 'Ignacio Ruiz', 'Eita Otoya',
    ]
    return _make_bl_club(
        'bl_barcha', 'FC Barcha', 'BAR', '#243FA3', '#B52651', 'B', 'nel', False,
        {'fm': '433', 'style': 'possession', 'adv': ['tiki_taka', 'attacking_fullbacks'], 'line': 7, 'compact': 6, 'width': 8, 'press': 7},
        ['Bachira', 'Otoya', 'Lavinho'], players, xi,
    )


def _bl_eleven():
    ti = 6
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -1) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_CM, SUB_DM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -5) for t in (T_FW, T_CM, T_DM, T_CB, T_FB, T_GK))
    p = lambda seq, *a, **kw: _bl_p(ti, seq, *a, **kw)
    players = [
        # GK (3)
        p(1, 1, 'Gin Gagamaru', 'Gagamaru', 'gagamaru', 'GK', [], 'Offensive Goalkeeper', 96, 191, 'R', GK,
          dict(gaw=89, gca=85, gcl=84, gre=94, gra=93, jmp=93, bal=88),
          ['blWildReflex', 'blScorpionSave', 'blLastInstinct', 'gkLongThrow']),
        p(2, 22, 'Gen Fukaku', 'Fukaku', 'fukaku', 'GK', [], 'Defensive Goalkeeper', 85, 188, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(3, 21, 'Yudai Imamura', 'Imamura', 'imamura', 'GK', [], 'Defensive Goalkeeper', 79, 180, 'R', SUB_GK, dict(), []),
        # DF (7)
        p(4, 8, 'Meguru Bachira', 'Bachira', 'bachira', 'LB', [('LWF', 2), ('LMF', 2), ('RB', 1)], 'Offensive Wingback', 98, 176, 'R', FB,
          dict(dri=97, bct=95, tpo=94, lpa=90, acc=93, spd=90, bal=95, daw=70, bwi=72),
          ['blMonsterDribble', 'blChemicalReaction', 'doubleTouch', 'flipFlap', 'sombrero', 'noLookPass', 'throughPassing'],
          ['mazingRun', 'trickster']),
        p(5, 3, 'Ikki Niko', 'Niko', 'niko', 'CB', [('DMF', 2)], 'Build Up', 93, 173, 'R', CB,
          dict(daw=90, bwi=89, lpa=88, oaw=82, sta=91),
          ['blDefensiveMeta', 'interception', 'manMarking', 'weightedPass']),
        p(6, 2, 'Jyubei Aryu', 'Aryu', 'aryu', 'CB', [], 'Destroyer', 93, 195, 'R', CB,
          dict(jmp=97, hea=93, daw=88, bwi=88, phy=86),
          ['blAerialDominance', 'aerialSuperiority', 'heading', 'blocker']),
        p(7, 4, 'Hyoma Chigiri', 'Chigiri', 'chigiri', 'RB', [('RWF', 2), ('LWF', 2), ('LB', 2)], 'Offensive Wingback', 96, 177, 'R', FB,
          dict(spd=98, acc=97, dri=91, lof=84, fin=84, sta=88, daw=72, bwi=72),
          ['blPantherSprint', 'pinpointCrossing', 'doubleTouch'], ['mazingRun']),
        p(8, 20, 'Ranze Kurona', 'Kurona', 'kurona', 'RB', [('RWF', 2)], 'Offensive Wingback', 90, 168, 'R', SUB_FB,
          dict(spd=91, acc=92, lpa=86), ['blPlanetHotline', 'oneTouchPass']),
        p(9, 19, 'Jingo Raichi', 'Raichi', 'raichi', 'CB', [('DMF', 2)], 'Destroyer', 89, 182, 'R', SUB_CB, dict(sta=95, agg=92), ['manMarking', 'fightingSpirit']),
        p(10, 23, 'Aoshi Tokimitsu', 'Tokimitsu', 'tokimitsu', 'LB', [('DMF', 2), ('CB', 1)], 'Destroyer', 90, 182, 'R', SUB_FB, dict(phy=92, sta=95), ['trackBack', 'fightingSpirit']),
        # MF (7)
        p(11, 6, 'Tabito Karasu', 'Karasu', 'karasu', 'DMF', [('CMF', 2)], 'Anchor Man', 95, 183, 'R', DM,
          dict(tpo=92, bct=90, lpa=90, daw=89, bwi=90, trb=89, sta=92),
          ['blWeaknessHunter', 'interception', 'manMarking', 'oneTouchPass', 'captaincy']),
        p(12, 5, 'Kenyu Yukimiya', 'Yukimiya', 'yukimiya', 'LMF', [('LWF', 2), ('LB', 1)], 'Roaming Flank', 95, 184, 'R', WG,
          dict(dri=94, bct=91, acc=92, spd=90, fin=87, cur=91),
          ['blGyroShot', 'doubleTouch', 'flipFlap', 'outsideCurler'], ['mazingRun', 'trickster']),
        p(13, 7, 'Seishiro Nagi', 'Nagi', 'nagi', 'CMF', [('AMF', 2), ('CF', 2), ('SS', 2)], 'Hole Player', 99, 190, 'R', CM,
          dict(bct=98, tpo=93, fin=94, oaw=94, jmp=92, hea=88, bal=92, sta=84),
          ['blZeroTrap', 'blChemicalReaction', 'stepOnSkillControl', 'acrobaticFinishing', 'firstTimeShot', 'sombrero'], ['incisiveRun']),
        p(14, 11, 'Yoichi Isagi', 'Isagi', 'isagi', 'CMF', [('AMF', 2), ('SS', 2), ('CF', 2)], 'Hole Player', 99, 175, 'R', CM,
          dict(oaw=96, bct=91, tpo=89, lpa=92, fin=92, spd=87, acc=89, sta=93, daw=78, bwi=74),
          ['blMetavision', 'blDirectShot', 'blChemicalReaction', 'firstTimeShot', 'oneTouchPass', 'throughPassing', 'fightingSpirit'],
          ['incisiveRun']),
        p(15, 9, 'Eita Otoya', 'Otoya', 'otoya', 'RMF', [('RWF', 2), ('CF', 1)], 'Prolific Winger', 94, 177, 'R', WG,
          dict(oaw=92, spd=93, acc=94, fin=87, bct=87), ['blShadowStep', 'firstTimeShot', 'oneTouchPass'], ['incisiveRun']),
        p(16, 14, 'Reo Mikage', 'Reo', 'reo', 'CMF', [('AMF', 2), ('DMF', 2), ('CB', 2)], 'Box To Box', 94, 185, 'R', SUB_CM,
          dict(lpa=90, bct=90, daw=84, bwi=84, sta=92), ['blChameleonCopy', 'blChemicalReaction', 'oneTouchPass', 'interception']),
        p(17, 16, 'Yo Hiori', 'Hiori', 'hiori', 'CMF', [('AMF', 2), ('RMF', 1)], 'Orchestrator', 93, 183, 'L', SUB_CM,
          dict(lpa=94, lof=92, cur=91, oaw=89), ['blReflexPass', 'throughPassing', 'oneTouchPass', 'weightedPass']),
        # FW (6)
        p(18, 10, 'Rin Itoshi', 'Rin', 'rin', 'CF', [('SS', 2), ('AMF', 2)], 'Goal Poacher', 102, 186, 'R', FW,
          dict(oaw=96, bct=94, dri=94, lpa=91, fin=95, cur=96, spk=94, kpw=93, spd=91, acc=92, bal=91, sta=93),
          ['blDestroyerShot', 'blChemicalReaction', 'outsideCurler', 'longRangeShooting', 'firstTimeShot', 'doubleTouch', 'captaincy'],
          ['incisiveRun']),
        p(19, 13, 'Shoei Barou', 'Barou', 'barou', 'CF', [('SS', 1)], 'Goal Poacher', 96, 187, 'R', SUB_FW,
          dict(kpw=96, fin=93, phy=93, agg=94, oaw=92), ['blKingsShot', 'superSub', 'longRangeDrive', 'fightingSpirit']),
        p(20, 15, 'Nijiro Nanase', 'Nanase', 'nanase', 'SS', [('CMF', 2)], 'Dummy Runner', 87, 178, 'R', SUB_CM, dict(), ['oneTouchPass', 'trackBack']),
        p(21, 17, 'Tsurugi Zantetsu', 'Zantetsu', 'zantetsu', 'RWF', [('RMF', 2)], 'Prolific Winger', 90, 180, 'L', scale_tpl(T_WG, -3), dict(acc=96, spd=95), ['outsideCurler']),
        p(22, 18, 'Gurimu Igarashi', 'Igarashi', 'igarashi', 'CF', [], 'Dummy Runner', 80, 172, 'R', scale_tpl(T_FW, -8), dict(agg=90), ['gamesmanship']),
        p(23, 12, 'Jin Kiyora', 'Kiyora', 'kiyora', 'LMF', [('LB', 2)], 'Roaming Flank', 85, 165, 'R', scale_tpl(T_WG, -6), dict(), ['doubleTouch']),
    ]
    # 4-1-4-1: GK, LB, CB, CB, RB, DMF, LMF, CMF, CMF, RMF, CF
    xi = [
        'Gin Gagamaru', 'Meguru Bachira', 'Ikki Niko', 'Jyubei Aryu', 'Hyoma Chigiri',
        'Tabito Karasu',
        'Kenyu Yukimiya', 'Seishiro Nagi', 'Yoichi Isagi', 'Eita Otoya',
        'Rin Itoshi',
    ]
    return _make_bl_club(
        'bl_eleven', 'Blue Lock Eleven', 'BLX', '#174BDA', '#101D3B', 'A', 'u20', True,
        {'fm': '4141', 'style': 'quick_counter', 'adv': ['gegenpress', 'attacking_fullbacks'], 'line': 7, 'compact': 7, 'width': 7, 'press': 8},
        ['Isagi', 'Rin', 'Nagi'], players, xi,
    )


def _bl_u20():
    ti = 7
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -2) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_CM, SUB_DM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -6) for t in (T_FW, T_CM, T_DM, T_CB, T_FB, T_GK))
    p = lambda seq, *a, **kw: _bl_p(ti, seq, *a, **kw)
    players = [
        # GK (3)
        p(1, 1, 'Gen Fukaku', 'Fukaku', 'fukaku', 'GK', [], 'Defensive Goalkeeper', 91, 188, 'R', GK,
          dict(gaw=88, gca=87, gcl=85, gre=89, gra=88), ['gkHighPunt']),
        p(2, 12, 'Koji Saito', 'Saito', 'u20_gk2', 'GK', [], 'Defensive Goalkeeper', 81, 185, 'R', SUB_GK, dict(), []),
        p(3, 21, 'Yuto Mori', 'Mori', 'u20_gk3', 'GK', [], 'Defensive Goalkeeper', 78, 183, 'R', SUB_GK, dict(), []),
        # DF (7)
        p(4, 3, 'Miroku Darai', 'Darai', 'darai', 'LB', [('RB', 2)], 'Defensive Full-back', 91, 178, 'L', FB,
          dict(spd=90, acc=90, daw=87, bwi=88), ['manMarking', 'interception']),
        p(5, 2, 'Oliver Aiku', 'Aiku', 'aiku', 'CB', [('DMF', 1)], 'Destroyer', 99, 190, 'R', CB,
          dict(daw=95, bwi=94, phy=94, hea=92, jmp=94, spd=89, acc=88, sta=94),
          ['blDefensiveMeta', 'blSerpentBlock', 'captaincy', 'blocker', 'interception', 'aerialSuperiority', 'manMarking', 'heading'], age=19),
        p(6, 5, 'Teppei Neru', 'Neru', 'neru', 'CB', [('RB', 2)], 'Destroyer', 90, 174, 'R', CB,
          dict(spd=94, acc=95, bwi=86, daw=84), ['manMarking', 'slidingTackle']),
        p(7, 4, 'Kazuma Nio', 'Nio', 'nio', 'RB', [('CB', 2)], 'Defensive Full-back', 91, 186, 'R', FB,
          dict(phy=92, daw=86, bwi=88, agg=90), ['blocker', 'manMarking', 'slidingTackle']),
        p(8, 14, 'Daiki Tanaka-U20', 'Tanaka', 'u20_df3', 'CB', [], 'Build Up', 84, 185, 'R', SUB_CB, dict(), ['interception']),
        p(9, 15, 'Riku Sato', 'Sato', 'u20_df4', 'LB', [('RB', 1)], 'Defensive Full-back', 83, 176, 'L', SUB_FB, dict(), ['trackBack']),
        p(10, 16, 'Sota Kato', 'Kato', 'u20_df5', 'CB', [], 'Destroyer', 81, 184, 'R', SUB_CB, dict(), ['blocker']),
        # MF (7)
        p(11, 6, 'Haru Hayate', 'Hayate', 'hayate', 'DMF', [('CMF', 2)], 'Anchor Man', 90, 180, 'R', DM,
          dict(lpa=86, bwi=86, daw=85, sta=90), ['interception', 'oneTouchPass']),
        p(12, 8, 'Kento Wakatsuki', 'Wakatsuki', 'wakatsuki', 'DMF', [('CMF', 2)], 'Box To Box', 89, 177, 'R', DM,
          dict(sta=92, bwi=85, lpa=82), ['interception', 'trackBack']),
        p(13, 17, 'Shota Fujii', 'Fujii', 'u20_lm', 'LMF', [('LWF', 2)], 'Prolific Winger', 89, 175, 'L', WG,
          dict(spd=89, acc=89, lof=84), ['pinpointCrossing', 'trackBack']),
        p(14, 10, 'Sae Itoshi', 'Sae', 'sae', 'AMF', [('CMF', 2), ('SS', 1), ('RMF', 1)], 'Creative Playmaker', 105, 180, 'L', CM,
          dict(oaw=97, bct=98, dri=97, tpo=96, lpa=99, lof=97, fin=91, cur=97, spk=94, spd=89, acc=92, bal=94, sta=93),
          ['blBeautifulDestruction', 'blMetavision', 'blChemicalReaction', 'throughPassing', 'oneTouchPass', 'weightedPass', 'noLookPass', 'outsideCurler', 'doubleTouch', 'marseilleTurn'],
          ['trickster', 'incisiveRun'], age=18, wfa=4, wfu=4),
        p(15, 7, 'Kento Kitsunezato', 'Kitsunezato', 'kitsunezato', 'RMF', [('RWF', 2)], 'Cross Specialist', 89, 174, 'R', WG,
          dict(spd=89, acc=90, lof=86), ['pinpointCrossing']),
        p(16, 18, 'Renji Suzuki', 'Suzuki', 'u20_mf1', 'CMF', [('AMF', 1)], 'Orchestrator', 84, 177, 'R', SUB_CM, dict(), ['oneTouchPass']),
        p(17, 19, 'Toma Kobayashi', 'Kobayashi', 'u20_mf2', 'DMF', [], 'Anchor Man', 82, 181, 'R', SUB_DM, dict(), ['interception']),
        # FW (6)
        p(18, 9, 'Shuto Sendou', 'Sendou', 'sendou', 'CF', [('SS', 2), ('AMF', 2)], 'Goal Poacher', 91, 178, 'R', FW,
          dict(oaw=89, fin=88, sta=91, spd=88, acc=88), ['firstTimeShot', 'trackBack', 'fightingSpirit']),
        p(19, 13, 'Ryusei Shidou', 'Shidou', 'shidou', 'CF', [('SS', 1)], 'Fox In The Box', 102, 185, 'R', SUB_FW,
          dict(oaw=97, bct=91, fin=96, hea=91, jmp=96, kpw=95, spd=93, acc=95, phy=92, bal=94, agg=96, sta=91),
          ['blDragonDrive', 'blBigBangDrive', 'blChemicalReaction', 'acrobaticFinishing', 'firstTimeShot', 'superSub', 'heading', 'fightingSpirit']),
        p(20, 11, 'Teru Kitsunezato', 'T. Kitsune', 'u20_fw1', 'LWF', [('CF', 1)], 'Prolific Winger', 85, 176, 'R', scale_tpl(T_WG, -5), dict(), ['doubleTouch']),
        p(21, 20, 'Hinata Chou', 'Chou', 'u20_fw2', 'CF', [], 'Target Man', 86, 192, 'R', SUB_FW, dict(hea=90, jmp=90, phy=90), ['heading']),
        p(22, 22, 'Takumi Ito', 'Ito', 'u20_fw3', 'SS', [('AMF', 1)], 'Dummy Runner', 82, 175, 'R', SUB_FW, dict(), ['oneTouchPass']),
        p(23, 23, 'Ryohei Nakamura', 'Nakamura', 'u20_fw4', 'RWF', [], 'Cross Specialist', 80, 173, 'R', scale_tpl(T_WG, -7), dict(), ['pinpointCrossing']),
    ]
    # 4-2-3-1: GK, LB, CB, CB, RB, DMF, DMF, LMF, AMF, RMF, CF
    xi = [
        'Gen Fukaku', 'Miroku Darai', 'Oliver Aiku', 'Teppei Neru', 'Kazuma Nio',
        'Haru Hayate', 'Kento Wakatsuki',
        'Shota Fujii', 'Sae Itoshi', 'Kento Kitsunezato',
        'Shuto Sendou',
    ]
    return _make_bl_club(
        'bl_u20', 'Japan U-20', 'J20', '#F5F7FA', '#222831', 'B', 'u20', True,
        {'fm': '4231', 'style': 'long_ball_counter', 'adv': ['deep_line'], 'line': 4, 'compact': 8, 'width': 6, 'press': 5},
        ['Sae', 'Aiku', 'Shidou'], players, xi,
    )


def validate_blue_lock(all_clubs):
    valid_traits = _load_valid_traits()
    valid_styles = _load_valid_playstyles()
    seen_keys = set()
    seen_ids = set()
    tiers = {'S': [], 'A': [], 'B': []}
    for c in all_clubs:
        key = c['key']
        if '-' in key or key in seen_keys:
            raise ValueError(f'Blue Lock key lỗi/trùng: {key}')
        seen_keys.add(key)
        ps = c['players']
        if len(ps) != 23:
            raise ValueError(f'{key}: cần 23 cầu thủ, hiện có {len(ps)}')
        if sum(1 for p in ps if p['pos'] == 'GK') < 2:
            raise ValueError(f'{key}: thiếu thủ môn dự bị')
        seen_names = set()
        seen_nums = set()
        ids = {}
        for p in ps:
            if p['id'] in seen_ids:
                raise ValueError(f"{key}: trùng id {p['id']} ({p['name']})")
            seen_ids.add(p['id'])
            if p['name'] in seen_names:
                raise ValueError(f"{key}: trùng tên {p['name']}")
            seen_names.add(p['name'])
            if not (1 <= p['num'] <= 99) or p['num'] in seen_nums:
                raise ValueError(f"{key}: số áo không hợp lệ/trùng {p['num']} ({p['name']})")
            seen_nums.add(p['num'])
            ids[p['id']] = p
            if p['pos'] not in _VALID_POS:
                raise ValueError(f"{key}: pos lỗi {p['pos']} ({p['name']})")
            for ap, _lvl in p['alt']:
                if ap not in _VALID_POS:
                    raise ValueError(f"{key}: alt pos lỗi {ap} ({p['name']})")
            if p['style'] not in valid_styles:
                raise ValueError(f"{key}: playstyle lỗi {p['style']} ({p['name']})")
            if set(p['s'].keys()) != set(STAT_ORDER):
                raise ValueError(f"{key}: thiếu stat ở {p['name']}")
            for sk_k, sk_v in p['s'].items():
                if not (25 <= sk_v <= 99):
                    raise ValueError(f"{key}: stat {sk_k}={sk_v} ngoài [25,99] ở {p['name']}")
            for tid in list(p['sk']) + list(p['ai']):
                if tid not in valid_traits:
                    raise ValueError(f"{key}: trait không tồn tại '{tid}' ở {p['name']}")
        xi = c['xi']
        if len(xi) != 11 or len(set(xi)) != 11 or any(i not in ids for i in xi):
            raise ValueError(f'{key}: xi không hợp lệ')
        if ids[xi[0]]['pos'] != 'GK':
            raise ValueError(f'{key}: xi[0] phải là GK')
        if c['arc'] == 'nel':
            masters = [p for p in ps if p.get('is_master')]
            if len(masters) != 1 or masters[0]['id'] in xi:
                raise ValueError(f"{key}: Master Striker phải đúng 1 người và dự bị mặc định")
        top11 = sorted(p['ovr'] for p in ps)[-11:]
        tiers[c['anime_tier']].append(sum(top11) / 11.0)
    avg_s = sum(tiers['S']) / len(tiers['S'])
    avg_a = sum(tiers['A']) / len(tiers['A'])
    avg_b = sum(tiers['B']) / len(tiers['B'])
    if not (avg_s > avg_a > avg_b):
        raise ValueError(f'Phân tầng Blue Lock sai: S={avg_s:.2f}, A={avg_a:.2f}, B={avg_b:.2f}')


def clubs():
    all_clubs = [
        _bl_bm(), _bl_pxg(),
        _bl_ubers(), _bl_eleven(), _bl_manshine(),
        _bl_u20(), _bl_barcha(),
    ]
    validate_blue_lock(all_clubs)
    return all_clubs
