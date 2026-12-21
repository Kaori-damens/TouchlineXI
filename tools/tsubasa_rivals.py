"""12 đội tuyển quốc gia biểu tượng trong Captain Tsubasa cho build_clubs.py (fan content, dùng cá nhân).

Phân tầng OVR theo manga:
- Tier S (top-11 TB ~100–103): CT Germany, CT Brazil, CT Spain (cùng Tsubasa Japan ở tsubasa_team.py).
- Tier A (top-11 TB ~97–99.5): CT France, CT Argentina, CT Italy, CT Netherlands, CT Sweden.
- Tier B (top-11 TB ~93–96.5): CT Uruguay, CT China, CT Mexico, CT Thailand.
"""
from tsubasa_team import T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK, scale_tpl, _p_team


def _make_club(team_idx, key, name, short, c1, c2, tac, players, xi_names):
    ids = {p['name']: p['id'] for p in players}
    missing = [n for n in xi_names if n not in ids]
    if missing:
        raise ValueError(f'{key}: thiếu cầu thủ trong XI: {missing}')
    tier = 'S' if team_idx <= 3 else ('A' if team_idx <= 8 else 'B')
    return {
        'key': key, 'name': name, 'short': short, 'c1': c1, 'c2': c2,
        'national': True, 'anime': True, 'anime_series': 'tsubasa', 'anime_tier': tier,
        'tac': dict(tac),
        'players': players,
        'xi': [ids[n] for n in xi_names],
    }


def _ct_ger():
    ti = 1
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, 1) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -5) for t in (T_FW, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Deuter Muller', 'Muller', 'GK', [], 'Defensive Goalkeeper', 105, 198, 'R', GK,
          dict(gaw=97, gca=98, gcl=91, gre=96, gra=99, jmp=94, phy=96), ['phantomKeeper', 'gkHighPunt', 'gkPenaltySaver']),
        p(12, 'Dieter Stein', 'Stein', 'GK', [], 'Defensive Goalkeeper', 90, 188, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(21, 'Karl Bauer', 'Bauer', 'GK', [], 'Offensive Goalkeeper', 86, 185, 'R', SUB_GK, dict(), []),
        # DF
        p(3, 'Lukas Mayer', 'Mayer', 'LB', [('LWB', 2), ('CB', 1)], 'Defensive Full-back', 95, 182, 'L', FB,
          dict(daw=88, bwi=88, phy=86, sta=92), ['manMarking', 'interception']),
        p(15, 'Kevin Schmidt', 'K. Schmidt', 'CB', [('DMF', 1)], 'Destroyer', 98, 187, 'R', CB,
          dict(daw=93, bwi=94, phy=94, hea=91, jmp=91, agg=91), ['blocker', 'manMarking', 'interception']),
        p(16, 'Eric Schmidt', 'E. Schmidt', 'CB', [('RB', 1)], 'Build Up', 98, 186, 'R', CB,
          dict(daw=93, bwi=92, lpa=86, spd=85, phy=92, hea=90), ['blocker', 'aerialSuperiority', 'interception']),
        p(2, 'Hans Briegel', 'Briegel', 'RB', [('RWB', 2)], 'Offensive Wingback', 96, 184, 'R', FB,
          dict(spd=92, acc=90, phy=90, sta=94, bwi=88), ['slidingTackle', 'trackBack', 'pinpointCrossing']),
        p(4, 'Werner Schulz', 'Schulz', 'CB', [], 'Destroyer', 91, 189, 'R', SUB_CB, dict(phy=90), ['blocker', 'heading']),
        p(13, 'Jorg Meier', 'Meier', 'LB', [('RB', 2)], 'Defensive Full-back', 89, 180, 'L', SUB_FB, dict(), ['manMarking']),
        p(14, 'Stefan Klein', 'Klein', 'CB', [], 'Build Up', 89, 186, 'R', SUB_CB, dict(), ['interception']),
        # MF
        p(5, 'Hermann Kaltz', 'Kaltz', 'DMF', [('CMF', 2), ('CB', 1)], 'Box To Box', 102, 178, 'R', DM,
          dict(sta=99, daw=95, bwi=96, trb=96, lpa=92, lof=90, agg=93, phy=90, kpw=91),
          ['workhorseIntercept', 'interception', 'fightingSpirit', 'slidingTackle', 'oneTouchPass'], ['longBallExpert']),
        p(8, 'Teigerbran', 'Teigerbran', 'CMF', [('AMF', 1), ('DMF', 1)], 'Box To Box', 99, 180, 'R', CM,
          dict(kpw=97, sta=95, phy=89, bwi=86, fin=88, lpa=90), ['eagleShot', 'longRangeDrive', 'fightingSpirit']),
        p(7, 'Goethe', 'Goethe', 'CMF', [('AMF', 2), ('LMF', 1)], 'Creative Playmaker', 98, 179, 'L', CM,
          dict(bct=94, dri=93, lpa=94, lof=91, cur=90, spd=89, acc=90), ['throughPassing', 'oneTouchPass', 'weightedPass']),
        p(10, 'Franz Schester', 'Schester', 'AMF', [('CMF', 2), ('SS', 1)], 'Creative Playmaker', 102, 176, 'R', CM,
          dict(bct=96, dri=95, tpo=94, lpa=98, lof=95, oaw=93, fin=86, cur=92, bal=92),
          ['fieldPrince', 'throughPassing', 'oneTouchPass', 'weightedPass', 'noLookPass', 'doubleTouch'], ['incisiveRun', 'trickster']),
        p(6, 'Helmut Becker', 'Becker', 'DMF', [('CMF', 2)], 'Anchor Man', 91, 183, 'R', scale_tpl(DM, -4), dict(), ['interception', 'blocker']),
        p(17, 'Lothar Weber', 'Weber', 'CMF', [('AMF', 1)], 'Box To Box', 91, 178, 'R', SUB_CM, dict(), ['oneTouchPass', 'trackBack']),
        p(18, 'Max Richter', 'Richter', 'LMF', [('LWF', 2)], 'Prolific Winger', 90, 176, 'L', scale_tpl(WG, -5), dict(), ['pinpointCrossing']),
        p(19, 'Timo Hoffmann', 'Hoffmann', 'RMF', [('RWF', 2)], 'Cross Specialist', 89, 177, 'R', scale_tpl(WG, -5), dict(), ['pinpointCrossing']),
        # FW
        p(11, 'Karl Heinz Schneider', 'Schneider', 'CF', [('SS', 2), ('AMF', 1)], 'Goal Poacher', 107, 182, 'R', FW,
          dict(oaw=97, bct=93, dri=92, fin=97, kpw=99, spk=94, cur=90, spd=95, acc=95, phy=94, bal=93, sta=93, hea=88, jmp=88),
          ['fireShot', 'captaincy', 'longRangeDrive', 'firstTimeShot', 'acrobaticFinishing', 'fightingSpirit', 'doubleTouch'],
          ['incisiveRun', 'mazingRun'], wfa=4, wfu=4),
        p(9, 'Manfred Margus', 'Margus', 'CF', [('SS', 1)], 'Target Man', 99, 194, 'R', FW,
          dict(hea=97, jmp=97, phy=96, fin=92, kpw=92, oaw=92), ['heading', 'aerialSuperiority', 'firstTimeShot']),
        p(20, 'Marco Vogel', 'Vogel', 'CF', [('SS', 1)], 'Fox In The Box', 91, 181, 'R', SUB_FW, dict(), ['firstTimeShot']),
        p(22, 'Felix Brandt', 'Brandt', 'LWF', [('RWF', 2)], 'Prolific Winger', 90, 175, 'R', scale_tpl(WG, -5), dict(), ['doubleTouch']),
        p(23, 'Tobias Kruger', 'Kruger', 'CF', [], 'Target Man', 88, 188, 'R', SUB_FW, dict(hea=89, phy=88), ['heading']),
    ]
    xi = ['Deuter Muller', 'Lukas Mayer', 'Kevin Schmidt', 'Eric Schmidt', 'Hans Briegel',
          'Hermann Kaltz', 'Teigerbran', 'Goethe', 'Franz Schester', 'Karl Heinz Schneider', 'Manfred Margus']
    return _make_club(ti, 'ct_ger', 'CT Germany', 'GER', '#f1f1f1', '#1c1c1c',
                      {'fm': '41212', 'style': 'quick_counter', 'adv': ['gegenpress'], 'line': 7, 'compact': 7, 'width': 6, 'press': 8},
                      players, xi)


def _ct_bra():
    ti = 2
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, 1) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -5) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Salinas', 'Salinas', 'GK', [], 'Offensive Goalkeeper', 105, 192, 'R', GK,
          dict(gaw=96, gca=97, gcl=92, gre=98, gra=98, jmp=95, phy=92), ['phantomKeeper', 'gkHighPunt', 'gkLongThrow']),
        p(12, 'Claudio Silva', 'C. Silva', 'GK', [], 'Defensive Goalkeeper', 90, 187, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(21, 'Marcos Costa', 'Costa', 'GK', [], 'Defensive Goalkeeper', 86, 186, 'R', SUB_GK, dict(), []),
        # DF
        p(2, 'Roberto Carolus', 'Carolus', 'LB', [('LWB', 2), ('LMF', 1)], 'Offensive Wingback', 101, 168, 'L', FB,
          dict(spd=98, acc=97, kpw=99, spk=96, cur=95, sta=96, lof=90, bwi=86),
          ['eagleShot', 'longRangeDrive', 'pinpointCrossing', 'outsideCurler'], ['mazingRun']),
        p(4, 'Alberto', 'Alberto', 'CB', [('DMF', 1)], 'Build Up', 100, 188, 'R', CB,
          dict(daw=95, bwi=94, phy=95, hea=93, jmp=93, lpa=88, agg=90),
          ['powerBlock', 'captaincy', 'blocker', 'aerialSuperiority', 'interception']),
        p(5, 'Casa Grande', 'Casa Grande', 'CB', [], 'Destroyer', 97, 193, 'R', CB,
          dict(phy=97, hea=94, jmp=94, bwi=92, daw=90, agg=92), ['blocker', 'aerialSuperiority', 'heading']),
        p(3, 'Senardo', 'Senardo', 'RB', [('RWB', 2)], 'Offensive Wingback', 97, 176, 'R', FB,
          dict(spd=93, acc=93, sta=95, lof=88, bwi=88, dri=86), ['pinpointCrossing', 'interception', 'trackBack']),
        p(14, 'Giorgi', 'Giorgi', 'CB', [], 'Build Up', 92, 185, 'R', SUB_CB, dict(), ['blocker', 'interception']),
        p(15, 'Marccio', 'Marccio', 'RB', [('LB', 1)], 'Defensive Full-back', 90, 178, 'R', SUB_FB, dict(), ['manMarking']),
        p(16, 'Dugo', 'Dugo', 'CB', [('DMF', 1)], 'Destroyer', 91, 186, 'R', SUB_CB, dict(), ['slidingTackle', 'blocker']),
        # MF
        p(6, 'Radunga', 'Radunga', 'DMF', [('CMF', 2)], 'Anchor Man', 100, 181, 'R', DM,
          dict(sta=96, daw=94, bwi=95, trb=95, lpa=92, phy=92, agg=91),
          ['workhorseIntercept', 'interception', 'blocker', 'fightingSpirit', 'oneTouchPass']),
        p(9, 'Rivaul', 'Rivaul', 'CMF', [('AMF', 2), ('SS', 2), ('CF', 1)], 'Hole Player', 106, 184, 'R', CM,
          dict(oaw=96, bct=98, dri=97, tpo=96, lpa=96, lof=93, fin=96, spk=95, cur=96, kpw=98, spd=92, acc=93, phy=94, bal=96, sta=94),
          ['skywingShot', 'angelicGlide', 'doubleTouch', 'marseilleTurn', 'throughPassing', 'oneTouchPass', 'outsideCurler', 'longRangeShooting'],
          ['mazingRun', 'trickster'], wfa=4, wfu=4),
        p(10, 'Natureza', 'Natureza', 'CMF', [('AMF', 2), ('SS', 2), ('CF', 1)], 'Creative Playmaker', 106, 175, 'R', CM,
          dict(oaw=97, bct=98, dri=98, tpo=95, lpa=96, lof=93, fin=96, spk=94, cur=96, kpw=97, spd=97, acc=98, bal=98, jmp=95, sta=94),
          ['miracleDrive', 'fullMetalPhantom', 'doubleTouch', 'sombrero', 'flipFlap', 'acrobaticFinishing', 'firstTimeShot', 'oneTouchPass'],
          ['mazingRun', 'incisiveRun', 'trickster'], wfa=4, wfu=4),
        p(17, 'Branco', 'Branco', 'CMF', [('DMF', 2)], 'Orchestrator', 92, 179, 'L', SUB_CM, dict(), ['weightedPass', 'throughPassing']),
        p(18, 'Silva Souza', 'Souza', 'DMF', [('CMF', 1)], 'Destroyer', 91, 181, 'R', scale_tpl(DM, -4), dict(), ['interception']),
        p(19, 'Tavares', 'Tavares', 'AMF', [('CMF', 2)], 'Classic No. 10', 92, 174, 'R', SUB_CM, dict(), ['noLookPass', 'throughPassing']),
        # FW
        p(13, 'Pepe', 'Pepe', 'LWF', [('LMF', 2), ('CF', 1)], 'Prolific Winger', 96, 172, 'L', WG,
          dict(spd=94, acc=95, dri=93, bal=94, fin=88, lof=86), ['doubleTouch', 'scissorsFeint', 'pinpointCrossing'], ['incisiveRun']),
        p(11, 'Carlos Santana', 'Santana', 'CF', [('SS', 2), ('AMF', 1)], 'Goal Poacher', 105, 178, 'R', FW,
          dict(oaw=96, bct=97, dri=96, tpo=95, fin=97, kpw=97, cur=95, spd=94, acc=96, bal=95, sta=93, hea=88, jmp=92),
          ['skywingShot', 'fullMetalPhantom', 'doubleTouch', 'acrobaticFinishing', 'firstTimeShot', 'longRangeShooting', 'sombrero'],
          ['incisiveRun', 'mazingRun'], wfa=4, wfu=4),
        p(8, 'Leo', 'Leo', 'RWF', [('RMF', 2), ('AMF', 2)], 'Roaming Flank', 96, 173, 'R', WG,
          dict(lpa=92, bct=94, dri=92, lof=88, acc=93, bal=92), ['oneTouchPass', 'throughPassing', 'pinpointCrossing']),
        p(7, 'Paulo', 'Paulo', 'CF', [('SS', 1)], 'Fox In The Box', 91, 180, 'R', SUB_FW, dict(), ['firstTimeShot']),
        p(20, 'Fabio', 'Fabio', 'LWF', [('RWF', 2)], 'Prolific Winger', 90, 174, 'L', SUB_WG, dict(), ['flipFlap']),
        p(22, 'Junior Santos', 'J. Santos', 'RWF', [('RMF', 2)], 'Cross Specialist', 89, 175, 'R', SUB_WG, dict(), ['pinpointCrossing']),
        p(23, 'Henrique', 'Henrique', 'CF', [], 'Target Man', 90, 186, 'R', SUB_FW, dict(phy=90, hea=88), ['heading']),
    ]
    xi = ['Salinas', 'Roberto Carolus', 'Alberto', 'Casa Grande', 'Senardo',
          'Radunga', 'Rivaul', 'Natureza', 'Pepe', 'Carlos Santana', 'Leo']
    return _make_club(ti, 'ct_bra', 'CT Brazil', 'BRA', '#ffdf00', '#009c3b',
                      {'fm': '433', 'style': 'possession', 'adv': ['tiki_taka', 'attacking_fullbacks'], 'line': 7, 'compact': 6, 'width': 8, 'press': 7},
                      players, xi)


def _ct_esp():
    ti = 3
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, 1) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -5) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Callusias', 'Callusias', 'GK', [], 'Offensive Goalkeeper', 103, 186, 'R', GK,
          dict(gaw=95, gca=95, gcl=91, gre=98, gra=96, jmp=93, acc=84), ['phantomKeeper', 'gkHighPunt', 'gkPenaltySaver']),
        p(13, 'Valdez', 'Valdez', 'GK', [], 'Offensive Goalkeeper', 90, 184, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(21, 'Diego Martin', 'D. Martin', 'GK', [], 'Defensive Goalkeeper', 86, 188, 'R', SUB_GK, dict(), []),
        # DF
        p(3, 'Robi', 'Robi', 'LB', [('LWB', 2)], 'Offensive Wingback', 95, 173, 'L', FB,
          dict(spd=92, acc=92, lpa=88, lof=88, sta=93), ['pinpointCrossing', 'interception']),
        p(5, 'Payol', 'Payol', 'CB', [], 'Destroyer', 100, 182, 'R', CB,
          dict(daw=94, bwi=95, phy=96, hea=93, jmp=95, agg=97, sta=96),
          ['powerBlock', 'captaincy', 'blocker', 'fightingSpirit', 'manMarking']),
        p(4, 'Blueno', 'Blueno', 'CB', [('RB', 1)], 'Extra Frontman', 99, 184, 'R', CB,
          dict(daw=93, bwi=94, phy=93, hea=93, jmp=92, agg=94, lpa=86),
          ['razorTackle', 'slidingTackle', 'blocker', 'heading']),
        p(2, 'Sergio', 'Sergio', 'RB', [('RWB', 2)], 'Offensive Wingback', 95, 176, 'R', FB,
          dict(spd=91, acc=91, lpa=88, lof=88, bwi=86), ['interception', 'trackBack']),
        p(14, 'Albiol', 'Albiol', 'CB', [], 'Build Up', 91, 189, 'R', SUB_CB, dict(), ['blocker']),
        p(15, 'Piquez', 'Piquez', 'CB', [], 'Build Up', 92, 192, 'R', SUB_CB, dict(lpa=84, hea=88), ['aerialSuperiority']),
        p(16, 'Alba Cruz', 'A. Cruz', 'LB', [('LMF', 1)], 'Offensive Wingback', 90, 170, 'L', SUB_FB, dict(spd=91), ['pinpointCrossing']),
        # MF
        p(6, 'Xavii', 'Xavii', 'DMF', [('CMF', 2)], 'Orchestrator', 101, 171, 'R', DM,
          dict(bct=96, dri=93, tpo=96, lpa=98, lof=95, sta=93, daw=86, bwi=85),
          ['oneTouchPass', 'throughPassing', 'weightedPass', 'noLookPass', 'interception']),
        p(12, 'Michael', 'Michael', 'CMF', [('AMF', 2), ('DMF', 1), ('SS', 1)], 'Hole Player', 106, 178, 'R', CM,
          dict(oaw=96, bct=99, dri=99, tpo=98, lpa=96, lof=93, fin=95, spk=94, cur=96, kpw=96, spd=95, acc=97, bal=98, sta=98, daw=88, bwi=88),
          ['angelicGlide', 'miracleDrive', 'doubleTouch', 'marseilleTurn', 'sombrero', 'oneTouchPass', 'throughPassing', 'fightingSpirit'],
          ['mazingRun', 'trickster', 'incisiveRun'], wfa=4, wfu=4),
        p(10, 'Raphael', 'Raphael', 'CMF', [('AMF', 2), ('DMF', 2)], 'Creative Playmaker', 101, 174, 'R', CM,
          dict(oaw=92, bct=96, dri=94, tpo=95, lpa=97, lof=94, fin=86, cur=91, bal=94, sta=95, daw=84, bwi=84),
          ['fieldPrince', 'oneTouchPass', 'throughPassing', 'weightedPass', 'noLookPass', 'interception'], ['trickster']),
        p(17, 'Iniesta Ruiz', 'Ruiz', 'CMF', [('AMF', 2)], 'Creative Playmaker', 93, 171, 'R', SUB_CM, dict(dri=92, lpa=93), ['doubleTouch', 'oneTouchPass']),
        p(18, 'Busque', 'Busque', 'DMF', [], 'Anchor Man', 92, 189, 'R', scale_tpl(DM, -4), dict(), ['interception', 'blocker']),
        p(19, 'Gavira', 'Gavira', 'CMF', [('AMF', 1)], 'Box To Box', 90, 173, 'R', SUB_CM, dict(sta=94), ['trackBack', 'fightingSpirit']),
        # FW
        p(8, 'Grandios', 'Grandios', 'LWF', [('AMF', 2), ('CMF', 2)], 'Creative Playmaker', 98, 177, 'R', WG,
          dict(bct=94, dri=93, lpa=93, lof=90, fin=89, cur=90, spd=92, acc=92),
          ['oneTouchPass', 'throughPassing', 'outsideCurler', 'doubleTouch']),
        p(9, 'Torres', 'Torres', 'CF', [('SS', 1)], 'Goal Poacher', 99, 184, 'R', FW,
          dict(oaw=94, fin=94, spd=95, acc=94, kpw=92, hea=88, jmp=88, phy=86),
          ['firstTimeShot', 'acrobaticFinishing', 'heading'], ['incisiveRun']),
        p(7, 'Rail', 'Rail', 'RWF', [('CF', 2), ('SS', 2)], 'Prolific Winger', 100, 180, 'L', WG,
          dict(oaw=95, fin=95, bct=94, dri=93, spd=94, acc=94, bal=92),
          ['hayabusaShot', 'firstTimeShot', 'acrobaticFinishing', 'doubleTouch'], ['incisiveRun']),
        p(11, 'Pedro Villa', 'Villa', 'CF', [('LWF', 2)], 'Goal Poacher', 92, 175, 'R', SUB_FW, dict(fin=91), ['firstTimeShot']),
        p(20, 'Silva Mora', 'S. Mora', 'RWF', [('AMF', 2)], 'Roaming Flank', 91, 173, 'L', SUB_WG, dict(), ['throughPassing']),
        p(22, 'Morata Gil', 'Gil', 'CF', [], 'Target Man', 89, 188, 'R', SUB_FW, dict(hea=89), ['heading']),
        p(23, 'Alonso', 'Alonso', 'LWF', [('LMF', 2)], 'Cross Specialist', 89, 176, 'L', SUB_WG, dict(), ['pinpointCrossing']),
    ]
    xi = ['Callusias', 'Robi', 'Payol', 'Blueno', 'Sergio',
          'Xavii', 'Michael', 'Raphael', 'Grandios', 'Torres', 'Rail']
    return _make_club(ti, 'ct_esp', 'CT Spain', 'ESP', '#c60b1e', '#ffc400',
                      {'fm': '433', 'style': 'possession', 'adv': ['tiki_taka', 'gegenpress'], 'line': 8, 'compact': 7, 'width': 7, 'press': 8},
                      players, xi)


def _ct_fra():
    ti = 4
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -2) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -7) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Amoros', 'Amoros', 'GK', [], 'Defensive Goalkeeper', 96, 187, 'R', GK,
          dict(gaw=91, gca=90, gcl=89, gre=92, gra=91, jmp=88), ['gkHighPunt', 'gkPenaltySaver']),
        p(16, 'Fabien Bart', 'Bart', 'GK', [], 'Offensive Goalkeeper', 89, 183, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(21, 'Hugo Lory', 'Lory', 'GK', [], 'Defensive Goalkeeper', 85, 188, 'L', SUB_GK, dict(), []),
        # DF
        p(3, 'Marcel', 'Marcel', 'LB', [('CB', 1)], 'Defensive Full-back', 93, 179, 'L', FB, dict(bwi=86, daw=86), ['manMarking']),
        p(15, 'Thoram', 'Thoram', 'CB', [('RB', 2)], 'Destroyer', 98, 186, 'R', CB,
          dict(daw=93, bwi=94, phy=94, spd=86, acc=86, hea=90, jmp=91),
          ['powerBlock', 'blocker', 'interception', 'manMarking']),
        p(4, 'Jean', 'Jean', 'CB', [], 'Destroyer', 96, 185, 'R', CB,
          dict(daw=91, bwi=93, agg=92, phy=91), ['razorTackle', 'slidingTackle', 'blocker']),
        p(2, 'Bravo', 'Bravo', 'RB', [('RWB', 2)], 'Offensive Wingback', 93, 177, 'R', FB, dict(spd=90, acc=90), ['pinpointCrossing']),
        p(5, 'Laurent', 'Laurent', 'CB', [], 'Build Up', 90, 188, 'R', SUB_CB, dict(), ['blocker']),
        p(13, 'Bixente', 'Bixente', 'LB', [('LMF', 1)], 'Offensive Wingback', 89, 172, 'L', SUB_FB, dict(), ['trackBack']),
        p(14, 'Willy', 'Willy', 'RB', [], 'Defensive Full-back', 88, 180, 'R', SUB_FB, dict(), ['manMarking']),
        # MF
        p(12, 'Ferreri', 'Ferreri', 'LMF', [('LWF', 2), ('CMF', 1)], 'Cross Specialist', 93, 176, 'L', WG,
          dict(lof=90, cur=88, spd=91, acc=91), ['pinpointCrossing', 'oneTouchPass']),
        p(10, 'Elle Sid Pierre', 'Pierre', 'CMF', [('AMF', 2), ('DMF', 1)], 'Creative Playmaker', 103, 177, 'R', CM,
          dict(oaw=94, bct=97, dri=96, tpo=95, lpa=96, lof=95, fin=93, spk=95, cur=98, kpw=94, spd=91, acc=92, bal=95, sta=94),
          ['sliderShot', 'eiffelAttack', 'captaincy', 'outsideCurler', 'oneTouchPass', 'throughPassing', 'weightedPass', 'doubleTouch'],
          ['mazingRun', 'trickster'], wfa=4, wfu=4),
        p(8, 'Zedane', 'Zedane', 'CMF', [('AMF', 2)], 'Creative Playmaker', 101, 185, 'R', CM,
          dict(bct=98, dri=96, tpo=96, lpa=96, lof=94, fin=88, cur=92, phy=88, bal=94),
          ['fieldPrince', 'marseilleTurn', 'oneTouchPass', 'throughPassing', 'weightedPass', 'noLookPass'], ['trickster'], wfa=4),
        p(11, 'Bossi', 'Bossi', 'RMF', [('RWF', 2), ('CMF', 1)], 'Prolific Winger', 94, 178, 'R', WG,
          dict(spd=92, acc=92, lof=88, dri=90), ['pinpointCrossing', 'doubleTouch']),
        p(6, 'Claude Mak', 'Mak', 'DMF', [], 'Anchor Man', 91, 174, 'R', scale_tpl(DM, -5), dict(bwi=89, sta=92), ['interception']),
        p(7, 'Didier Des', 'Des', 'DMF', [('CMF', 2)], 'Box To Box', 90, 176, 'R', scale_tpl(DM, -5), dict(), ['fightingSpirit', 'trackBack']),
        p(17, 'Patrick Vi', 'Vi', 'CMF', [('DMF', 2)], 'Box To Box', 91, 191, 'R', SUB_CM, dict(phy=89), ['interception']),
        p(18, 'Robert Pir', 'Pir', 'LMF', [('LWF', 2)], 'Roaming Flank', 90, 185, 'R', SUB_WG, dict(), ['outsideCurler']),
        # FW
        p(20, 'Louis Napoleon', 'Napoleon', 'CF', [('SS', 1)], 'Goal Poacher', 101, 180, 'R', FW,
          dict(oaw=94, fin=94, kpw=97, spk=90, cur=92, spd=94, acc=95, phy=92, agg=95, bal=90, sta=92),
          ['cannonShot', 'eiffelAttack', 'longRangeDrive', 'firstTimeShot', 'fightingSpirit', 'acrobaticFinishing'],
          ['incisiveRun']),
        p(9, 'Pippin', 'Pippin', 'CF', [], 'Target Man', 94, 188, 'R', FW,
          dict(hea=90, jmp=90, phy=91, fin=89), ['heading', 'aerialSuperiority']),
        p(19, 'Thierry', 'Thierry', 'CF', [('LWF', 2)], 'Goal Poacher', 92, 187, 'R', SUB_FW, dict(spd=94, acc=93), ['firstTimeShot']),
        p(22, 'David Trez', 'Trez', 'CF', [], 'Fox In The Box', 90, 189, 'R', SUB_FW, dict(hea=89), ['heading', 'firstTimeShot']),
        p(23, 'Sylvain', 'Sylvain', 'RWF', [('RMF', 2)], 'Prolific Winger', 88, 175, 'R', SUB_WG, dict(), ['doubleTouch']),
    ]
    xi = ['Amoros', 'Marcel', 'Thoram', 'Jean', 'Bravo',
          'Ferreri', 'Elle Sid Pierre', 'Zedane', 'Bossi', 'Louis Napoleon', 'Pippin']
    return _make_club(ti, 'ct_fra', 'CT France', 'FRA', '#1b3d96', '#ffffff',
                      {'fm': '442', 'style': 'possession', 'adv': ['attacking_fullbacks'], 'line': 6, 'compact': 6, 'width': 7, 'press': 6},
                      players, xi)


def _ct_arg():
    ti = 5
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -2) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -7) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Golzza', 'Golzza', 'GK', [], 'Defensive Goalkeeper', 95, 187, 'R', GK,
          dict(gaw=90, gca=90, gcl=88, gre=92, gra=90), ['gkHighPunt']),
        p(13, 'Sergio Goya', 'Goya', 'GK', [], 'Defensive Goalkeeper', 88, 186, 'R', SUB_GK, dict(), ['gkPenaltySaver']),
        p(21, 'Roberto Abb', 'Abb', 'GK', [], 'Offensive Goalkeeper', 85, 185, 'R', SUB_GK, dict(), []),
        # DF
        p(3, 'Gareya', 'Gareya', 'LB', [('CB', 1)], 'Defensive Full-back', 93, 178, 'L', FB, dict(bwi=86), ['manMarking']),
        p(5, 'Luis Galvan', 'Galvan', 'CB', [('DMF', 1)], 'Destroyer', 98, 192, 'R', CB,
          dict(phy=97, hea=94, jmp=94, bwi=94, daw=91, agg=95, kpw=91),
          ['powerBlock', 'blocker', 'aerialSuperiority', 'fightingSpirit', 'heading']),
        p(4, 'Esnander', 'Esnander', 'CB', [], 'Destroyer', 94, 184, 'R', CB, dict(agg=90, bwi=89), ['slidingTackle', 'blocker']),
        p(2, 'Rugeri', 'Rugeri', 'RB', [('RWB', 2)], 'Offensive Wingback', 93, 178, 'R', FB, dict(spd=89, acc=89), ['interception', 'trackBack']),
        p(15, 'Oscar Ayala', 'Ayala', 'CB', [], 'Build Up', 89, 185, 'R', SUB_CB, dict(), ['interception']),
        p(16, 'Matias Sosa', 'Sosa', 'LB', [('LMF', 1)], 'Offensive Wingback', 88, 174, 'L', SUB_FB, dict(), ['pinpointCrossing']),
        p(17, 'Diego Paz', 'Paz', 'CB', [], 'Destroyer', 89, 186, 'R', SUB_CB, dict(), ['blocker']),
        # MF
        p(6, 'Sembia', 'Sembia', 'DMF', [('CMF', 2)], 'Anchor Man', 94, 179, 'R', DM, dict(bwi=90, daw=89, sta=92), ['interception', 'blocker']),
        p(8, 'Babington', 'Babington', 'CMF', [('AMF', 2)], 'Creative Playmaker', 96, 176, 'R', CM,
          dict(lpa=94, lof=91, bct=93, dri=91, tpo=92), ['fieldPrince', 'oneTouchPass', 'throughPassing', 'weightedPass']),
        p(14, 'Aimor', 'Aimor', 'CMF', [('AMF', 2), ('RMF', 1)], 'Hole Player', 95, 172, 'R', CM,
          dict(dri=93, acc=93, bct=93, bal=94, lpa=91), ['doubleTouch', 'throughPassing', 'oneTouchPass']),
        p(10, 'Juan Diaz', 'Diaz', 'AMF', [('CMF', 2), ('SS', 2), ('CF', 1)], 'Creative Playmaker', 104, 168, 'L', CM,
          dict(oaw=96, bct=98, dri=98, tpo=96, lpa=94, lof=91, fin=95, spk=95, cur=96, kpw=95, spd=95, acc=97, bal=98, jmp=92, sta=93),
          ['diazDribble', 'driveShot', 'goldenCombi', 'captaincy', 'doubleTouch', 'sombrero', 'acrobaticFinishing', 'oneTouchPass', 'marseilleTurn'],
          ['mazingRun', 'trickster', 'incisiveRun'], wfa=4, wfu=4),
        p(7, 'Fernando Redo', 'Redo', 'DMF', [('CMF', 2)], 'Orchestrator', 91, 186, 'L', scale_tpl(DM, -4), dict(), ['weightedPass']),
        p(18, 'Ariel Ortega', 'Ortega', 'AMF', [('RWF', 2)], 'Roaming Flank', 91, 171, 'R', SUB_CM, dict(dri=92), ['flipFlap']),
        p(19, 'Esteban Camb', 'Camb', 'CMF', [('DMF', 2)], 'Box To Box', 90, 177, 'L', SUB_CM, dict(), ['interception', 'trackBack']),
        p(20, 'Kily Gonz', 'Kily', 'LMF', [('LWF', 2)], 'Cross Specialist', 88, 175, 'L', SUB_WG, dict(), ['pinpointCrossing']),
        # FW
        p(12, 'Alan Pascal', 'Pascal', 'CF', [('SS', 2), ('LWF', 1)], 'Goal Poacher', 99, 172, 'R', FW,
          dict(oaw=93, fin=92, spd=94, acc=95, bal=93, dri=91, bct=91, lpa=88),
          ['goldenCombi', 'hayabusaShot', 'firstTimeShot', 'oneTouchPass', 'acrobaticFinishing'], ['incisiveRun']),
        p(9, 'Satrustegui', 'Satrustegui', 'CF', [], 'Fox In The Box', 95, 183, 'R', FW,
          dict(fin=92, kpw=91, hea=88, phy=88), ['firstTimeShot', 'heading']),
        p(11, 'Claudio Lopez', 'C. Lopez', 'LWF', [('CF', 2)], 'Goal Poacher', 91, 178, 'L', SUB_WG, dict(spd=94), ['doubleTouch']),
        p(22, 'Hernan Cres', 'Cres', 'CF', [], 'Goal Poacher', 91, 184, 'R', SUB_FW, dict(fin=90), ['firstTimeShot', 'heading']),
        p(23, 'Gabriel Bat', 'Bat', 'CF', [], 'Target Man', 92, 185, 'R', SUB_FW, dict(kpw=93, phy=90), ['longRangeDrive']),
    ]
    xi = ['Golzza', 'Gareya', 'Luis Galvan', 'Esnander', 'Rugeri',
          'Sembia', 'Babington', 'Aimor', 'Juan Diaz', 'Alan Pascal', 'Satrustegui']
    return _make_club(ti, 'ct_arg', 'CT Argentina', 'ARG', '#6cb4ee', '#ffffff',
                      {'fm': '41212', 'style': 'quick_counter', 'adv': ['tiki_taka'], 'line': 6, 'compact': 6, 'width': 6, 'press': 7},
                      players, xi)


def _ct_ita():
    ti = 6
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -2) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -7) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Gino Hernandez', 'Hernandez', 'GK', [], 'Defensive Goalkeeper', 102, 188, 'R', GK,
          dict(gaw=96, gca=95, gcl=91, gre=98, gra=96, jmp=93, phy=90),
          ['goldenRightHand', 'captaincy', 'gkPenaltySaver', 'gkHighPunt']),
        p(12, 'Angelo Peruz', 'Peruz', 'GK', [], 'Defensive Goalkeeper', 90, 181, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(21, 'Gianluca Pag', 'Pag', 'GK', [], 'Defensive Goalkeeper', 86, 189, 'R', SUB_GK, dict(), []),
        # DF
        p(3, 'Zambro', 'Zambro', 'LWB', [('LB', 2), ('RB', 2), ('LMF', 1)], 'Offensive Wingback', 95, 181, 'R', FB,
          dict(spd=91, acc=91, sta=95, bwi=88, daw=87, lof=86), ['interception', 'trackBack', 'pinpointCrossing']),
        p(6, 'Salvatore Gentile', 'Gentile', 'CB', [('DMF', 1)], 'Destroyer', 101, 189, 'R', CB,
          dict(daw=96, bwi=97, phy=96, hea=92, jmp=92, agg=94, spd=85, lpa=84),
          ['rightAngleDef', 'manMarking', 'blocker', 'interception', 'slidingTackle', 'fightingSpirit']),
        p(4, 'Rossi', 'Rossi', 'CB', [], 'Destroyer', 96, 184, 'R', CB,
          dict(daw=92, bwi=94, agg=94, phy=90), ['razorTackle', 'slidingTackle', 'manMarking']),
        p(5, 'Maldor', 'Maldor', 'CB', [('LB', 1)], 'Build Up', 96, 186, 'L', CB,
          dict(daw=94, bwi=93, lpa=85, spd=85, hea=90), ['blocker', 'interception', 'manMarking']),
        p(2, 'Panuc', 'Panuc', 'RWB', [('RB', 2), ('RMF', 1)], 'Defensive Full-back', 94, 184, 'R', FB,
          dict(daw=88, bwi=88, sta=92, lof=86), ['manMarking', 'interception']),
        p(13, 'Cannavaro B.', 'Canna B.', 'CB', [], 'Destroyer', 91, 176, 'R', SUB_CB, dict(jmp=92), ['blocker', 'manMarking']),
        p(14, 'Alessandro N.', 'N. Rossi', 'CB', [], 'Build Up', 91, 187, 'R', SUB_CB, dict(), ['interception', 'slidingTackle']),
        # MF
        p(8, 'Tardelli', 'Tardelli', 'CMF', [('DMF', 2)], 'Box To Box', 96, 178, 'R', CM,
          dict(sta=95, bwi=90, daw=89, trb=92, agg=90), ['workhorseIntercept', 'interception', 'trackBack', 'fightingSpirit']),
        p(7, 'Alberti', 'Alberti', 'DMF', [('CMF', 2)], 'Anchor Man', 95, 180, 'R', DM,
          dict(daw=91, bwi=90, lpa=88, sta=92), ['interception', 'blocker']),
        p(10, 'Conti', 'Conti', 'CMF', [('AMF', 2)], 'Orchestrator', 97, 178, 'R', CM,
          dict(lpa=95, lof=93, bct=94, dri=92, cur=90, spk=90), ['fieldPrince', 'oneTouchPass', 'throughPassing', 'weightedPass']),
        p(15, 'Gattuso M.', 'Gattuso', 'DMF', [], 'Destroyer', 90, 177, 'R', scale_tpl(DM, -5), dict(agg=95, sta=94), ['fightingSpirit']),
        p(16, 'Pirlo A.', 'Pirlo A.', 'CMF', [('DMF', 2)], 'Orchestrator', 92, 177, 'R', SUB_CM, dict(lpa=95, lof=94), ['weightedPass', 'lowLoftedPass']),
        p(17, 'Daniele De R.', 'De R.', 'DMF', [('CB', 1)], 'Box To Box', 90, 184, 'R', scale_tpl(DM, -4), dict(), ['interception']),
        p(18, 'Simone Per', 'Per', 'LMF', [('CMF', 2)], 'Box To Box', 88, 179, 'R', SUB_CM, dict(), ['trackBack']),
        # FW
        p(9, 'Rusciano', 'Rusciano', 'CF', [('SS', 1)], 'Goal Poacher', 98, 183, 'R', FW,
          dict(fin=94, kpw=94, oaw=93, spd=91, acc=91, phy=89),
          ['cannonShot', 'longRangeDrive', 'firstTimeShot', 'heading'], ['incisiveRun']),
        p(11, 'Matteo', 'Matteo', 'CF', [('SS', 2), ('LWF', 1)], 'Goal Poacher', 96, 176, 'R', FW,
          dict(spd=94, acc=95, fin=91, dri=90, oaw=92),
          ['hayabusaShot', 'firstTimeShot', 'doubleTouch'], ['incisiveRun']),
        p(19, 'Baggio R.', 'Baggio R.', 'SS', [('AMF', 2), ('CF', 1)], 'Creative Playmaker', 93, 174, 'R', SUB_FW, dict(bct=93, cur=92), ['doubleTouch']),
        p(20, 'Filippo Inz', 'Inz', 'CF', [], 'Fox In The Box', 90, 181, 'R', SUB_FW, dict(oaw=93, fin=89), ['firstTimeShot']),
        p(22, 'Christian V.', 'Vieri C.', 'CF', [], 'Target Man', 90, 185, 'L', SUB_FW, dict(phy=92, hea=89), ['heading']),
        p(23, 'Gianfranco', 'Zola G.', 'SS', [('RWF', 1)], 'Creative Playmaker', 89, 168, 'R', SUB_WG, dict(), ['outsideCurler']),
    ]
    xi = ['Gino Hernandez', 'Zambro', 'Salvatore Gentile', 'Rossi', 'Maldor', 'Panuc',
          'Tardelli', 'Alberti', 'Conti', 'Rusciano', 'Matteo']
    return _make_club(ti, 'ct_ita', 'CT Italy', 'ITA', '#1565c0', '#ffffff',
                      {'fm': '532', 'style': 'long_ball_counter', 'adv': ['deep_line', 'swarm_box'], 'line': 3, 'compact': 9, 'width': 4, 'press': 5},
                      players, xi)


def _ct_ned():
    ti = 7
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -2) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -7) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Hans Doleman', 'Doleman', 'GK', [], 'Offensive Goalkeeper', 97, 200, 'R', GK,
          dict(gaw=91, gca=91, gcl=89, gre=92, gra=96, jmp=90), ['gkHighPunt', 'gkLongThrow']),
        p(12, 'Edwin VdS', 'VdS', 'GK', [], 'Offensive Goalkeeper', 90, 197, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(21, 'Maarten Stek', 'Stek', 'GK', [], 'Defensive Goalkeeper', 85, 197, 'R', SUB_GK, dict(), []),
        # DF
        p(3, 'Van Bronk', 'Van Bronk', 'LB', [('LWB', 2)], 'Offensive Wingback', 93, 178, 'L', FB, dict(lof=87, spd=89), ['pinpointCrossing']),
        p(4, 'Leon Dick', 'Dick', 'CB', [('DMF', 1)], 'Destroyer', 98, 194, 'R', CB,
          dict(phy=97, hea=94, jmp=94, bwi=94, daw=91, agg=93),
          ['powerBlock', 'blocker', 'aerialSuperiority', 'heading']),
        p(5, 'De Boe', 'De Boe', 'CB', [], 'Build Up', 94, 180, 'L', CB, dict(lpa=87, lof=86, daw=90), ['interception', 'blocker']),
        p(2, 'Reizi', 'Reizi', 'RB', [('RWB', 2)], 'Defensive Full-back', 92, 178, 'R', FB, dict(spd=90, acc=89), ['manMarking']),
        p(15, 'Jaap Sta', 'Sta', 'CB', [], 'Destroyer', 91, 191, 'R', SUB_CB, dict(phy=93), ['blocker']),
        p(16, 'Winston Bog', 'Bog', 'CB', [('LB', 1)], 'Destroyer', 88, 185, 'L', SUB_CB, dict(), ['slidingTackle']),
        p(17, 'Arthur Num', 'Num', 'LB', [], 'Defensive Full-back', 89, 177, 'L', SUB_FB, dict(), ['manMarking']),
        # MF
        p(6, 'Davi', 'Davi', 'DMF', [('CMF', 2)], 'Destroyer', 98, 169, 'L', DM,
          dict(sta=97, bwi=94, daw=91, agg=95, spd=90, acc=91, bal=92),
          ['workhorseIntercept', 'interception', 'fightingSpirit', 'slidingTackle']),
        p(10, 'Ruud Klismann', 'Klismann', 'CMF', [('AMF', 2)], 'Creative Playmaker', 98, 181, 'R', CM,
          dict(bct=94, dri=93, lpa=95, lof=93, cur=91, fin=88),
          ['fieldPrince', 'oneTouchPass', 'throughPassing', 'weightedPass']),
        p(14, 'Brian Cruyfford', 'Cruyfford', 'CMF', [('AMF', 2), ('SS', 2), ('CF', 1)], 'Hole Player', 104, 182, 'R', CM,
          dict(oaw=96, bct=97, dri=97, tpo=96, lpa=96, lof=94, fin=95, spk=94, cur=95, kpw=97, spd=94, acc=95, bal=95, sta=94),
          ['spiralShot', 'angelicGlide', 'captaincy', 'doubleTouch', 'marseilleTurn', 'oneTouchPass', 'throughPassing', 'longRangeShooting'],
          ['mazingRun', 'incisiveRun', 'trickster'], wfa=4, wfu=4),
        p(18, 'Clarence S.', 'Clarence', 'CMF', [('AMF', 1)], 'Box To Box', 91, 176, 'R', SUB_CM, dict(kpw=90), ['longRangeDrive']),
        p(19, 'Phillip Cocu', 'Cocu', 'DMF', [('CMF', 2)], 'Box To Box', 90, 184, 'L', scale_tpl(DM, -4), dict(), ['interception']),
        p(20, 'Wesley Sn.', 'Wesley', 'AMF', [('CMF', 2)], 'Creative Playmaker', 91, 170, 'R', SUB_CM, dict(spk=90), ['throughPassing']),
        # FW
        p(11, 'Johan Rensenbrink', 'Rensenbrink', 'LWF', [('LMF', 2), ('SS', 1)], 'Prolific Winger', 98, 178, 'L', WG,
          dict(spd=95, acc=95, dri=94, fin=91, cur=90, bal=92),
          ['hayabusaShot', 'doubleTouch', 'firstTimeShot', 'outsideCurler'], ['incisiveRun']),
        p(9, 'Gert Kaiser', 'Kaiser', 'CF', [], 'Goal Poacher', 97, 184, 'R', FW,
          dict(fin=93, kpw=94, hea=89, phy=89, oaw=92), ['cannonShot', 'firstTimeShot', 'heading']),
        p(7, 'Overma', 'Overma', 'RWF', [('LWF', 2), ('RMF', 2)], 'Prolific Winger', 95, 173, 'R', WG,
          dict(spd=96, acc=97, dri=92, bal=93, lof=86), ['doubleTouch', 'pinpointCrossing'], ['mazingRun']),
        p(8, 'Dennis Berg', 'Berg', 'SS', [('CF', 2)], 'Deep-Lying Forward', 92, 183, 'R', SUB_FW, dict(bct=94), ['chipShotControl']),
        p(13, 'Patrick Klu', 'Klu', 'CF', [], 'Target Man', 91, 188, 'R', SUB_FW, dict(hea=90), ['heading']),
        p(22, 'Arjen Rob', 'Rob', 'RWF', [], 'Roaming Flank', 92, 180, 'L', SUB_WG, dict(spd=95, cur=91), ['outsideCurler']),
        p(23, 'Ruud van N.', 'Ruud vN', 'CF', [], 'Fox In The Box', 91, 188, 'R', SUB_FW, dict(fin=92), ['firstTimeShot']),
    ]
    xi = ['Hans Doleman', 'Van Bronk', 'Leon Dick', 'De Boe', 'Reizi',
          'Davi', 'Ruud Klismann', 'Brian Cruyfford', 'Johan Rensenbrink', 'Gert Kaiser', 'Overma']
    return _make_club(ti, 'ct_ned', 'CT Netherlands', 'NED', '#ff6f00', '#ffffff',
                      {'fm': '433', 'style': 'possession', 'adv': ['tiki_taka', 'offside_trap'], 'line': 8, 'compact': 6, 'width': 8, 'press': 8},
                      players, xi)


def _ct_swe():
    ti = 8
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -2) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -7) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Galeri', 'Galeri', 'GK', [], 'Defensive Goalkeeper', 95, 190, 'R', GK,
          dict(gaw=90, gca=89, gcl=88, gre=91, gra=92, jmp=89), ['gkHighPunt']),
        p(13, 'Thomas Rav', 'Rav', 'GK', [], 'Defensive Goalkeeper', 89, 186, 'R', SUB_GK, dict(), ['gkPenaltySaver']),
        p(21, 'Andreas Isak', 'Isak', 'GK', [], 'Offensive Goalkeeper', 85, 199, 'R', SUB_GK, dict(), []),
        # DF
        p(5, 'Nilsson', 'Nilsson', 'LB', [('CB', 1)], 'Defensive Full-back', 94, 182, 'L', FB,
          dict(bwi=91, agg=91, daw=87), ['razorTackle', 'slidingTackle', 'manMarking']),
        p(4, 'Brolin', 'Brolin', 'CB', [('DMF', 1)], 'Destroyer', 98, 191, 'R', CB,
          dict(phy=97, hea=94, jmp=93, bwi=94, daw=92, agg=95),
          ['powerBlock', 'blocker', 'aerialSuperiority', 'heading', 'fightingSpirit']),
        p(3, 'Tomas', 'Tomas', 'CB', [], 'Build Up', 92, 187, 'R', CB, dict(daw=88, hea=88), ['blocker', 'interception']),
        p(2, 'Eriksson', 'Eriksson', 'RB', [('RWB', 2)], 'Defensive Full-back', 92, 180, 'R', FB, dict(sta=92, bwi=86), ['manMarking', 'trackBack']),
        p(14, 'Olof Mell', 'Mell', 'CB', [], 'Destroyer', 90, 187, 'R', SUB_CB, dict(), ['blocker']),
        p(15, 'Patrik And', 'P. And', 'CB', [], 'Build Up', 89, 185, 'R', SUB_CB, dict(), ['interception']),
        p(16, 'Pontus Kam', 'Kam', 'LB', [('RB', 1)], 'Defensive Full-back', 87, 179, 'L', SUB_FB, dict(), ['trackBack']),
        # MF
        p(6, 'Svensson', 'Svensson', 'DMF', [('CMF', 2)], 'Anchor Man', 93, 185, 'R', DM, dict(bwi=89, daw=88, phy=88), ['interception', 'blocker']),
        p(8, 'Holm', 'Holm', 'DMF', [('CMF', 2)], 'Box To Box', 92, 182, 'R', DM, dict(sta=93, lpa=87), ['trackBack', 'interception']),
        p(11, 'Larsson', 'Larsson', 'LMF', [('LWF', 2), ('CF', 1)], 'Prolific Winger', 98, 177, 'R', WG,
          dict(spd=96, acc=97, dri=94, fin=90, bal=94, sta=93),
          ['chokkakuFeint', 'hayabusaShot', 'doubleTouch', 'firstTimeShot'], ['mazingRun', 'incisiveRun']),
        p(12, 'Stefan Levin', 'Levin', 'AMF', [('CMF', 2), ('SS', 1)], 'Hole Player', 103, 183, 'R', CM,
          dict(oaw=95, bct=96, dri=95, tpo=94, lpa=95, lof=92, fin=95, spk=95, cur=95, kpw=99, spd=92, acc=93, phy=92, sta=94),
          ['levinShot', 'captaincy', 'longRangeDrive', 'knuckleShot', 'oneTouchPass', 'throughPassing', 'fightingSpirit'],
          ['mazingRun', 'incisiveRun'], wfa=4, wfu=4),
        p(10, 'Fredericks', 'Fredericks', 'RMF', [('RWF', 2), ('CMF', 2)], 'Creative Playmaker', 98, 179, 'R', CM,
          dict(lpa=95, lof=94, bct=93, dri=92, cur=91, sta=93),
          ['fieldPrince', 'pinpointCrossing', 'throughPassing', 'oneTouchPass', 'weightedPass']),
        p(7, 'Anders Lim', 'Lim', 'LMF', [('AMF', 1)], 'Cross Specialist', 89, 176, 'L', SUB_WG, dict(), ['pinpointCrossing']),
        p(17, 'Kim Kall', 'Kall', 'CMF', [('DMF', 2)], 'Orchestrator', 90, 181, 'L', SUB_CM, dict(kpw=89), ['weightedPass']),
        p(18, 'Sebastian L.', 'Seb L.', 'RMF', [('CMF', 1)], 'Cross Specialist', 88, 178, 'R', SUB_WG, dict(), ['pinpointCrossing']),
        # FW
        p(9, 'Andersson', 'Andersson', 'CF', [], 'Target Man', 95, 190, 'R', FW,
          dict(hea=92, jmp=91, phy=92, fin=90, kpw=89), ['heading', 'aerialSuperiority']),
        p(19, 'Henrik Lar', 'H. Lar', 'CF', [('SS', 1)], 'Goal Poacher', 91, 177, 'R', SUB_FW, dict(fin=90), ['firstTimeShot', 'acrobaticFinishing']),
        p(20, 'Martin Dah', 'Dah', 'CF', [], 'Goal Poacher', 89, 181, 'R', SUB_FW, dict(spd=90), ['firstTimeShot']),
        p(22, 'Johan Elm', 'Elm', 'CF', [], 'Target Man', 88, 188, 'R', SUB_FW, dict(phy=89), ['heading']),
        p(23, 'Markus All', 'All', 'SS', [('AMF', 1)], 'Deep-Lying Forward', 88, 178, 'R', SUB_FW, dict(), ['oneTouchPass']),
    ]
    xi = ['Galeri', 'Nilsson', 'Brolin', 'Tomas', 'Eriksson',
          'Svensson', 'Holm', 'Larsson', 'Stefan Levin', 'Fredericks', 'Andersson']
    return _make_club(ti, 'ct_swe', 'CT Sweden', 'SWE', '#ffd600', '#005293',
                      {'fm': '4231', 'style': 'quick_counter', 'adv': ['gegenpress'], 'line': 6, 'compact': 7, 'width': 7, 'press': 8},
                      players, xi)


def _ct_uru():
    ti = 9
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -5) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -9) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Gonzales', 'Gonzales', 'GK', [], 'Defensive Goalkeeper', 92, 186, 'R', GK,
          dict(gaw=88, gca=87, gcl=85, gre=89, gra=88), ['gkHighPunt']),
        p(12, 'Fernando Mus', 'Mus', 'GK', [], 'Offensive Goalkeeper', 87, 190, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(21, 'Martin Camp', 'Camp', 'GK', [], 'Defensive Goalkeeper', 83, 185, 'R', SUB_GK, dict(), []),
        # DF
        p(3, 'Dario', 'Dario', 'LB', [], 'Defensive Full-back', 89, 177, 'L', FB, dict(bwi=84), ['manMarking']),
        p(4, 'Amerigo', 'Amerigo', 'CB', [], 'Destroyer', 94, 186, 'R', CB,
          dict(bwi=91, agg=93, phy=91, daw=88), ['razorTackle', 'slidingTackle', 'blocker', 'fightingSpirit']),
        p(5, 'Hugo', 'Hugo', 'CB', [], 'Destroyer', 91, 187, 'R', CB, dict(phy=90, hea=88), ['blocker', 'heading']),
        p(2, 'Montero', 'Montero', 'RB', [], 'Defensive Full-back', 90, 178, 'R', FB, dict(agg=89, bwi=86), ['manMarking']),
        p(13, 'Diego God', 'God', 'CB', [], 'Destroyer', 89, 186, 'R', SUB_CB, dict(hea=87), ['blocker']),
        p(14, 'Maxi Pere', 'Pere', 'RB', [], 'Offensive Wingback', 87, 173, 'R', SUB_FB, dict(), ['trackBack']),
        p(15, 'Martin Cace', 'Cace', 'LB', [('CB', 1)], 'Defensive Full-back', 87, 180, 'R', SUB_FB, dict(), ['manMarking']),
        # MF
        p(7, 'Cain', 'Cain', 'LMF', [('LWF', 2)], 'Prolific Winger', 90, 175, 'L', WG, dict(spd=90, acc=90), ['pinpointCrossing']),
        p(10, 'Da Silva', 'Da Silva', 'CMF', [('AMF', 2)], 'Orchestrator', 92, 176, 'R', CM, dict(lpa=90, dri=88, bct=89), ['oneTouchPass', 'throughPassing']),
        p(6, 'Ruben', 'Ruben', 'CMF', [('DMF', 2)], 'Box To Box', 91, 178, 'R', DM, dict(sta=92, agg=90), ['interception', 'trackBack']),
        p(8, 'Daniel', 'Daniel', 'RMF', [('RWF', 2)], 'Cross Specialist', 90, 176, 'R', WG, dict(lof=86), ['pinpointCrossing']),
        p(16, 'Walter Garg', 'Garg', 'DMF', [], 'Destroyer', 86, 168, 'R', scale_tpl(DM, -5), dict(), ['fightingSpirit']),
        p(17, 'Alvaro Reco', 'Reco', 'AMF', [('LMF', 1)], 'Creative Playmaker', 88, 179, 'L', SUB_CM, dict(cur=89), ['outsideCurler']),
        p(18, 'Cristian Rod', 'C. Rod', 'LMF', [('LWF', 2)], 'Prolific Winger', 86, 178, 'L', SUB_WG, dict(), ['doubleTouch']),
        p(19, 'Nicolas Lod', 'Lod', 'CMF', [('AMF', 1)], 'Box To Box', 86, 173, 'L', SUB_CM, dict(), ['oneTouchPass']),
        # FW
        p(9, 'Ryoma Hino', 'Hino', 'CF', [('SS', 1)], 'Goal Poacher', 102, 182, 'L', scale_tpl(T_FW, 0),
          dict(oaw=94, fin=95, kpw=99, spk=91, cur=93, spd=94, acc=94, phy=96, jmp=92, hea=90, bal=92, sta=93, agg=92),
          ['tornadoShot', 'longRangeDrive', 'firstTimeShot', 'acrobaticFinishing', 'heading', 'fightingSpirit'],
          ['incisiveRun'], wfa=3, wfu=4),
        p(11, 'Ramon Victorino', 'Victorino', 'CF', [('RWF', 2), ('LWF', 2), ('SS', 1)], 'Goal Poacher', 99, 174, 'R', scale_tpl(T_FW, -1),
          dict(spd=99, acc=99, dri=93, bal=94, fin=91, oaw=93, sta=92),
          ['chokkakuFeint', 'hayabusaShot', 'captaincy', 'firstTimeShot', 'doubleTouch'],
          ['mazingRun', 'incisiveRun']),
        p(20, 'Enzo Fran', 'Fran', 'SS', [('AMF', 2)], 'Creative Playmaker', 89, 181, 'R', SUB_FW, dict(bct=90), ['throughPassing']),
        p(22, 'Diego Forl', 'Forl', 'CF', [], 'Goal Poacher', 89, 180, 'R', SUB_FW, dict(kpw=90), ['longRangeShooting']),
        p(23, 'Sebastian Ab', 'Ab', 'CF', [], 'Target Man', 85, 193, 'R', SUB_FW, dict(hea=88), ['heading']),
    ]
    xi = ['Gonzales', 'Dario', 'Amerigo', 'Hugo', 'Montero',
          'Cain', 'Da Silva', 'Ruben', 'Daniel', 'Ryoma Hino', 'Ramon Victorino']
    return _make_club(ti, 'ct_uru', 'CT Uruguay', 'URU', '#5bb5e5', '#16202e',
                      {'fm': '442', 'style': 'quick_counter', 'adv': ['counter_target'], 'line': 5, 'compact': 7, 'width': 6, 'press': 7},
                      players, xi)


def _ct_chn():
    ti = 10
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -5) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -9) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Lu', 'Lu', 'GK', [], 'Defensive Goalkeeper', 91, 186, 'R', GK,
          dict(gaw=87, gca=86, gcl=84, gre=88, gra=86), ['gkHighPunt']),
        p(12, 'Jiang Jin', 'Jiang', 'GK', [], 'Defensive Goalkeeper', 85, 198, 'R', SUB_GK, dict(), []),
        p(21, 'Liu Yun', 'Liu', 'GK', [], 'Defensive Goalkeeper', 82, 185, 'R', SUB_GK, dict(), []),
        # DF
        p(3, 'Sun', 'Sun', 'LB', [], 'Defensive Full-back', 89, 178, 'L', FB, dict(spd=86), ['manMarking']),
        p(4, 'Li', 'Li', 'CB', [], 'Destroyer', 91, 186, 'R', CB, dict(phy=89, hea=88), ['blocker', 'heading']),
        p(5, 'Zhang', 'Zhang', 'CB', [], 'Build Up', 90, 187, 'R', CB, dict(daw=87), ['interception', 'blocker']),
        p(2, 'Gao', 'Gao', 'RB', [], 'Defensive Full-back', 89, 177, 'R', FB, dict(sta=90), ['trackBack']),
        p(13, 'Fan Zhi', 'Fan', 'CB', [], 'Destroyer', 87, 183, 'R', SUB_CB, dict(agg=89), ['slidingTackle']),
        p(14, 'Xu Yang', 'Xu', 'LB', [], 'Defensive Full-back', 85, 176, 'L', SUB_FB, dict(), ['manMarking']),
        p(15, 'Wei Feng', 'Wei', 'CB', [], 'Destroyer', 85, 184, 'R', SUB_CB, dict(), ['blocker']),
        # MF
        p(7, 'Chen', 'Chen', 'LMF', [('LWF', 2)], 'Prolific Winger', 89, 175, 'L', WG, dict(spd=90, acc=90), ['pinpointCrossing']),
        p(16, 'Xiao Junguang', 'Xiao', 'CMF', [('DMF', 2), ('AMF', 2)], 'Box To Box', 102, 183, 'R', scale_tpl(T_CM, 0),
          dict(oaw=93, kpw=99, fin=94, lpa=92, lof=90, phy=94, daw=90, bwi=91, sta=96, agg=92, spd=90, acc=90),
          ['dragonCannon', 'captaincy', 'longRangeDrive', 'blocker', 'interception', 'fightingSpirit'],
          ['longBallExpert'], wfa=4, wfu=4),
        p(10, 'Wu Junren', 'Wu', 'CMF', [('AMF', 2)], 'Creative Playmaker', 95, 174, 'R', scale_tpl(T_CM, -2),
          dict(lpa=93, lof=91, bct=92, dri=91, oaw=91, sta=93),
          ['fieldPrince', 'oneTouchPass', 'throughPassing', 'weightedPass']),
        p(8, 'Zhao', 'Zhao', 'RMF', [('RWF', 2)], 'Cross Specialist', 89, 176, 'R', WG, dict(lof=87), ['pinpointCrossing']),
        p(6, 'Zheng Zhi', 'Zheng', 'DMF', [('CMF', 2)], 'Anchor Man', 87, 180, 'R', scale_tpl(DM, -4), dict(), ['interception']),
        p(17, 'Shao Jia', 'Shao', 'AMF', [('LMF', 1)], 'Classic No. 10', 87, 188, 'L', SUB_CM, dict(spk=86), ['weightedPass']),
        p(18, 'Li Tie', 'Li Tie', 'DMF', [], 'Box To Box', 86, 182, 'R', scale_tpl(DM, -5), dict(), ['trackBack']),
        p(19, 'Ma Ming', 'Ma', 'RMF', [('CMF', 1)], 'Box To Box', 85, 177, 'R', SUB_CM, dict(), ['oneTouchPass']),
        # FW
        p(9, 'Fei Xiang', 'Fei', 'CF', [], 'Target Man', 96, 208, 'R', scale_tpl(T_FW, -2),
          dict(hea=96, jmp=95, phy=96, fin=88, oaw=90), ['heading', 'aerialSuperiority', 'firstTimeShot']),
        p(11, 'Wang Zhongming', 'Wang', 'CF', [('SS', 2), ('RWF', 1)], 'Goal Poacher', 95, 174, 'R', scale_tpl(T_FW, -2),
          dict(spd=95, acc=96, fin=89, dri=90, bal=91), ['hayabusaShot', 'firstTimeShot', 'doubleTouch'], ['incisiveRun']),
        p(20, 'Hao Hai', 'Hao', 'CF', [], 'Goal Poacher', 87, 180, 'R', SUB_FW, dict(spd=88), ['firstTimeShot']),
        p(22, 'Yang Chen', 'Yang', 'CF', [('LWF', 1)], 'Target Man', 86, 185, 'R', SUB_FW, dict(), ['heading']),
        p(23, 'Su Mao', 'Su', 'CF', [], 'Fox In The Box', 85, 186, 'R', SUB_FW, dict(hea=86), ['heading']),
    ]
    xi = ['Lu', 'Sun', 'Li', 'Zhang', 'Gao',
          'Chen', 'Xiao Junguang', 'Wu Junren', 'Zhao', 'Fei Xiang', 'Wang Zhongming']
    return _make_club(ti, 'ct_chn', 'CT China', 'CHN', '#d50000', '#ffd600',
                      {'fm': '442', 'style': 'long_ball_counter', 'adv': ['deep_line'], 'line': 4, 'compact': 8, 'width': 5, 'press': 6},
                      players, xi)


def _ct_mex():
    ti = 11
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -5) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -9) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Ricardo Espadas', 'Espadas', 'GK', [], 'Offensive Goalkeeper', 100, 178, 'R', scale_tpl(T_GK, 0),
          dict(gaw=93, gca=93, gcl=90, gre=97, gra=95, jmp=97, spd=86, acc=88, dri=76, lpa=84, fin=66),
          ['condorKeeper', 'captaincy', 'gkLongThrow', 'gkLowPunt']),
        p(12, 'Oswaldo San', 'Oswaldo', 'GK', [], 'Defensive Goalkeeper', 86, 184, 'R', SUB_GK, dict(), ['gkHighPunt']),
        p(21, 'Jorge Camp', 'Camp', 'GK', [], 'Offensive Goalkeeper', 83, 170, 'R', SUB_GK, dict(), []),
        # DF
        p(3, 'Medina', 'Medina', 'LB', [], 'Offensive Wingback', 89, 175, 'L', FB, dict(spd=88), ['trackBack']),
        p(4, 'Garcia', 'Garcia', 'CB', [], 'Destroyer', 94, 184, 'R', CB,
          dict(phy=92, bwi=91, daw=89, agg=93), ['powerBlock', 'blocker', 'slidingTackle', 'fightingSpirit']),
        p(5, 'Salgado', 'Salgado', 'CB', [], 'Destroyer', 91, 185, 'R', CB, dict(hea=87, phy=89), ['blocker', 'heading']),
        p(2, 'Carvajal', 'Carvajal', 'RB', [], 'Offensive Wingback', 90, 176, 'R', FB, dict(spd=89, lof=84), ['pinpointCrossing']),
        p(13, 'Rafael Marq', 'Marq', 'CB', [('DMF', 1)], 'Build Up', 88, 182, 'R', SUB_CB, dict(lpa=82), ['interception']),
        p(14, 'Claudio Sua', 'C. Sua', 'CB', [], 'Destroyer', 87, 177, 'R', SUB_CB, dict(), ['manMarking']),
        p(15, 'Carlos Salc', 'Salc', 'LB', [], 'Defensive Full-back', 85, 176, 'L', SUB_FB, dict(), ['trackBack']),
        # MF
        p(8, 'Lopez', 'Lopez', 'DMF', [('CMF', 2)], 'Box To Box', 93, 175, 'R', DM,
          dict(sta=95, bwi=90, daw=88, agg=91), ['workhorseIntercept', 'interception', 'fightingSpirit', 'trackBack']),
        p(10, 'Zaragoza', 'Zaragoza', 'CMF', [('AMF', 2)], 'Hole Player', 95, 173, 'R', scale_tpl(T_CM, -2),
          dict(dri=93, bct=93, acc=93, bal=94, lpa=90), ['angelicGlide', 'doubleTouch', 'marseilleTurn', 'oneTouchPass'], ['mazingRun']),
        p(6, 'Pardo', 'Pardo', 'CMF', [('DMF', 2)], 'Orchestrator', 91, 174, 'R', CM, dict(lpa=89, lof=88), ['weightedPass', 'throughPassing']),
        p(16, 'Andres Guard', 'Guard', 'LMF', [('CMF', 2)], 'Box To Box', 87, 169, 'L', SUB_CM, dict(), ['trackBack']),
        p(17, 'Cuauhtemoc', 'Blanco', 'AMF', [('SS', 1)], 'Classic No. 10', 87, 177, 'R', SUB_CM, dict(bct=88), ['sombrero']),
        p(18, 'Ramon Mor', 'R. Mor', 'LMF', [], 'Cross Specialist', 86, 169, 'L', SUB_WG, dict(), ['pinpointCrossing']),
        p(19, 'Gerardo Tor', 'Tor', 'DMF', [], 'Destroyer', 85, 176, 'R', scale_tpl(DM, -5), dict(), ['interception']),
        # FW
        p(11, 'Alves', 'Alves', 'LWF', [('CF', 1)], 'Prolific Winger', 94, 173, 'L', scale_tpl(T_WG, -2),
          dict(spd=94, acc=95, dri=91, fin=88), ['hayabusaShot', 'doubleTouch', 'firstTimeShot'], ['incisiveRun']),
        p(9, 'Alberto Suarez', 'Suarez', 'CF', [('SS', 1)], 'Goal Poacher', 95, 180, 'R', scale_tpl(T_FW, -2),
          dict(fin=91, kpw=92, phy=88, hea=86, jmp=88), ['cannonShot', 'acrobaticFinishing', 'firstTimeShot', 'heading']),
        p(7, 'Borgetti', 'Borgetti', 'RWF', [('CF', 2)], 'Cross Specialist', 92, 182, 'R', WG,
          dict(hea=89, jmp=90, lof=86), ['heading', 'pinpointCrossing', 'acrobaticFinishing']),
        p(20, 'Luis Hern', 'L. Hern', 'CF', [], 'Goal Poacher', 87, 176, 'R', SUB_FW, dict(spd=88), ['firstTimeShot']),
        p(22, 'Omar Bravo', 'Bravo M.', 'LWF', [('CF', 1)], 'Prolific Winger', 85, 174, 'R', SUB_WG, dict(), ['doubleTouch']),
        p(23, 'Francisco F.', 'Fonseca', 'CF', [], 'Target Man', 84, 182, 'R', SUB_FW, dict(), ['heading']),
    ]
    xi = ['Ricardo Espadas', 'Medina', 'Garcia', 'Salgado', 'Carvajal',
          'Lopez', 'Zaragoza', 'Pardo', 'Alves', 'Alberto Suarez', 'Borgetti']
    return _make_club(ti, 'ct_mex', 'CT Mexico', 'MEX', '#00794c', '#ffffff',
                      {'fm': '433', 'style': 'out_wide', 'adv': ['centering_targets'], 'line': 6, 'compact': 6, 'width': 8, 'press': 7},
                      players, xi)


def _ct_tha():
    ti = 12
    FW, WG, CM, DM, CB, FB, GK = (scale_tpl(t, -5) for t in (T_FW, T_WG, T_CM, T_DM, T_CB, T_FB, T_GK))
    SUB_FW, SUB_WG, SUB_CM, SUB_CB, SUB_FB, SUB_GK = (scale_tpl(t, -9) for t in (T_FW, T_WG, T_CM, T_CB, T_FB, T_GK))
    p = lambda num, *a, **kw: _p_team(ti, num, *a, **kw)
    players = [
        # GK
        p(1, 'Wacharapon', 'Wacharapon', 'GK', [], 'Defensive Goalkeeper', 91, 183, 'R', GK,
          dict(gaw=87, gca=86, gcl=84, gre=89, gra=87), ['gkHighPunt']),
        p(12, 'Kosin Hath', 'Kosin', 'GK', [], 'Offensive Goalkeeper', 85, 182, 'R', SUB_GK, dict(), ['gkLowPunt']),
        p(21, 'Kittisak', 'Kittisak', 'GK', [], 'Defensive Goalkeeper', 81, 181, 'R', SUB_GK, dict(), []),
        # DF
        p(3, 'Tawan', 'Tawan', 'LB', [], 'Offensive Wingback', 89, 174, 'L', FB, dict(spd=88, acc=88), ['trackBack']),
        p(4, 'Bunnark Singprasert', 'Bunnark', 'CB', [('DMF', 1)], 'Destroyer', 99, 192, 'R', scale_tpl(T_CB, 0),
          dict(phy=98, bwi=95, daw=92, agg=98, hea=92, jmp=93, kpw=93, sta=94),
          ['muayThaiDefense', 'captaincy', 'blocker', 'aerialSuperiority', 'slidingTackle', 'fightingSpirit']),
        p(5, 'Charemusri', 'Charemusri', 'CB', [], 'Destroyer', 90, 184, 'R', CB, dict(phy=88), ['blocker', 'manMarking']),
        p(2, 'Napa', 'Napa', 'RB', [], 'Defensive Full-back', 89, 175, 'R', FB, dict(sta=91), ['manMarking']),
        p(13, 'Niweat Siri', 'Niweat', 'CB', [], 'Build Up', 86, 180, 'R', SUB_CB, dict(), ['interception']),
        p(14, 'Dusit Chale', 'Dusit', 'LB', [], 'Defensive Full-back', 85, 173, 'L', SUB_FB, dict(), ['trackBack']),
        p(15, 'Choketawee', 'Choketawee', 'CB', [], 'Destroyer', 84, 183, 'R', SUB_CB, dict(), ['blocker']),
        # MF
        p(6, 'Somsak', 'Somsak', 'DMF', [('CMF', 2)], 'Anchor Man', 91, 177, 'R', DM, dict(bwi=87, sta=91), ['interception', 'trackBack']),
        p(10, 'Faran Konsawatt', 'Faran', 'CMF', [('AMF', 2), ('CF', 1)], 'Hole Player', 96, 176, 'R', scale_tpl(T_CM, -2),
          dict(jmp=97, hea=88, lpa=92, lof=90, bct=91, dri=90, bal=93, sta=92),
          ['sepakTakraw', 'fieldPrince', 'acrobaticFinishing', 'oneTouchPass', 'throughPassing'], ['incisiveRun']),
        p(8, 'Sumrit', 'Sumrit', 'CMF', [('DMF', 1)], 'Box To Box', 90, 175, 'R', CM, dict(sta=92), ['oneTouchPass', 'trackBack']),
        p(16, 'Datsakorn', 'Datsakorn', 'AMF', [('CMF', 2)], 'Creative Playmaker', 87, 172, 'R', SUB_CM, dict(spk=86), ['throughPassing']),
        p(17, 'Totchtawan', 'Totchtawan', 'CMF', [], 'Orchestrator', 86, 174, 'R', SUB_CM, dict(), ['weightedPass']),
        p(18, 'Therdsak', 'Therdsak', 'LMF', [('AMF', 1)], 'Roaming Flank', 85, 171, 'L', SUB_WG, dict(), ['doubleTouch']),
        p(19, 'Surat Suk', 'Surat', 'DMF', [], 'Destroyer', 84, 176, 'R', scale_tpl(DM, -5), dict(), ['interception']),
        # FW
        p(11, 'Sarkun Konsawatt', 'Sarkun', 'LWF', [('RWF', 2), ('CF', 1)], 'Prolific Winger', 94, 174, 'L', scale_tpl(T_WG, -2),
          dict(jmp=98, acc=93, spd=92, hea=88, bal=94, fin=86),
          ['sepakTakraw', 'acrobaticFinishing', 'heading', 'firstTimeShot'], ['incisiveRun']),
        p(9, 'Chana Konsawatt', 'Chana', 'CF', [('SS', 2), ('RWF', 1)], 'Goal Poacher', 95, 175, 'R', scale_tpl(T_FW, -2),
          dict(jmp=98, acc=92, spd=91, hea=90, bal=94, fin=89, oaw=90),
          ['sepakTakraw', 'acrobaticFinishing', 'heading', 'firstTimeShot'], ['incisiveRun']),
        p(7, 'Sakda', 'Sakda', 'RWF', [('RMF', 2)], 'Cross Specialist', 91, 172, 'R', WG,
          dict(lof=88, spd=90, acc=91), ['pinpointCrossing'], ['earlyCross']),
        p(20, 'Kiatisuk', 'Kiatisuk', 'CF', [], 'Goal Poacher', 87, 172, 'R', SUB_FW, dict(spd=89), ['acrobaticFinishing']),
        p(22, 'Pipat Ton', 'Pipat', 'CF', [], 'Fox In The Box', 84, 176, 'R', SUB_FW, dict(), ['firstTimeShot']),
        p(23, 'Sarayuth', 'Sarayuth', 'RWF', [], 'Prolific Winger', 83, 173, 'R', SUB_WG, dict(), ['doubleTouch']),
    ]
    xi = ['Wacharapon', 'Tawan', 'Bunnark Singprasert', 'Charemusri', 'Napa',
          'Somsak', 'Faran Konsawatt', 'Sumrit', 'Sarkun Konsawatt', 'Chana Konsawatt', 'Sakda']
    return _make_club(ti, 'ct_tha', 'CT Thailand', 'THA', '#1a237e', '#e53935',
                      {'fm': '433', 'style': 'quick_counter', 'adv': ['centering_targets'], 'line': 6, 'compact': 6, 'width': 8, 'press': 7},
                      players, xi)


def rivals():
    return [
        _ct_ger(), _ct_bra(), _ct_esp(),
        _ct_fra(), _ct_arg(), _ct_ita(), _ct_ned(), _ct_swe(),
        _ct_uru(), _ct_chn(), _ct_mex(), _ct_tha(),
    ]
