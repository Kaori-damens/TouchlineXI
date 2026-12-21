class_name SetPieces
extends RefCounted

## ═══════════════════════════════════════════════════════════════════════════
## BÓNG CHẾT & BÀI DÀN XẾP (eFootball / FC Online) — HLV AI tự quyết định
##   • Đá phạt trực tiếp: Trivela FK, 2 người (Dummy Run / Lay-off), Hàng rào nhảy,
##     Drafter nằm sau rào & Sút sệt chui gầm rào (Under-Wall).
##   • Phạt góc: Near-Post Flick, Far-Post Knockdown, Train 5m50, Edge Volley, Short 2v1.
## ═══════════════════════════════════════════════════════════════════════════

const FK_LABELS := {
	"layoff": "FK · LAY-OFF",
	"dummy": "FK · DUMMY RUN",
	"under_wall": "FK · UNDER WALL",
	"direct": ""
}

const CORNER_LABELS := {
	"near_flick": "CORNER · NEAR POST",
	"far_knockdown": "CORNER · FAR POST",
	"train_5m50": "CORNER · TRAIN 5M50",
	"edge_volley": "CORNER · EDGE VOLLEY",
	"short_2v1": "CORNER · SHORT 2V1"
}

static func set_restart(m: Match, kind: String, t: int, pos: Vector2, dur := -1.0, indirect := false, offside := false) -> void:
	m.ball.reset_aero()
	m.ball.flair_tag = ""
	for player: MPlayer in m.on:
		player.flair.clear()
	m.phase = Match.DEAD
	m.adv = {}
	m.sp_layoff_shooter = null
	m.sp_layoff_until = -99.0
	m.sp_corner_play = ""
	if dur < 0.0:
		dur = float({"throw": Cfg.DEAD_THROW, "corner": Cfg.DEAD_CORNER, "goalkick": Cfg.DEAD_GOALKICK,
			"freekick": Cfg.DEAD_FREEKICK, "kickoff": Cfg.DEAD_KICKOFF, "penalty": Cfg.DEAD_FREEKICK}.get(kind, 2.0))
	var waste := false
	if ["throw", "goalkick", "freekick", "corner"].has(kind) and t >= 0 and m.wasting(t):
		waste = true
		(m.teams[t] as MTeam).waste_sec += dur
		dur *= 2.0
		if m.fx_once("waste%d" % t):
			m._ev("info", t, I18n.tf("⏱ %s bắt đầu câu giờ", "⏱ %s begins wasting time", [(m.teams[t] as MTeam).short]))
		if m.rng.randf() < 0.35:
			m._fx("text", I18n.fx("time_wasting"), pos, t)
	m.restart = {"kind": kind, "team": t, "pos": pos, "timer": dur, "dur0": dur, "taker": null, "indirect": indirect,
		"teleport": false, "waste": waste, "offside": offside}
	m.ball.owner = null
	m.ball.spin = 0.0
	m.ball.curl_tag = ""
	m.ball.fk_tag = ""
	m.ball.hist.clear()
	m.ball_pass_open = false
	if kind != "kickoff":
		m.ball.pos = pos
		m.ball.vel = Vector2.ZERO
		m.ball.z = 0.0
		m.ball.vz = 0.0
	m.ball.kind = ""
	m.ball.trap_broken = {}
	m.ball.var_offside = {}
	m.var_phase_offside = {}
	m.ball.offside = []
	for p: MPlayer in m.on:
		p.mode = MPlayer.SET
		p.gk_hands = false
		p.run_t = 0.0
	if kind == "corner":
		(m.teams[t] as MTeam).stats["corners"] += 1
	var sub_n := 0
	for T: MTeam in m.teams:
		sub_n += m._apply_subs(T, true)
	if sub_n > 0:
		m.restart["has_sub"] = true
		var min_sub_dur := 2.8
		if float(m.restart["timer"]) < min_sub_dur:
			m.restart["timer"] = min_sub_dur
			m.restart["dur0"] = min_sub_dur
	m._rebuild_on()
	Brain.set_piece(m)

static func step_dead(m: Match, dt: float) -> void:
	if not m.var_review.is_empty():
		m._step_var_review(dt)
		return
	var r := m.restart
	r["timer"] = float(r["timer"]) - dt
	var kind := String(r["kind"])
	if kind == "kickoff" and float(r["timer"]) <= 0.0 and not bool(r["teleport"]):
		r["teleport"] = true
		m._kickoff_setup(int(r["team"]), false)
		r["timer"] = Cfg.DEAD_KICKOFF
		return
	var gkick := kind == "goalkick"
	if Cfg.SETPIECE_PRO and r.has("set_t"):
		if kind == "freekick" and String(r.get("fk_play", "")) == "dummy":
			var tk2: MPlayer = r.get("taker2", null)
			if tk2 != null and tk2.on:
				var fdir := (m.goal_pos(tk2.team) - m.ball.pos).normalized()
				tk2.target = m.ball.pos + fdir * 4.2
				tk2.urg = 1.0
				if not r.has("dummy_fx"):
					r["dummy_fx"] = true
					m._fx("text", I18n.fx("dummy_run"), tk2.pos, tk2.team)
		elif kind == "corner" and String(r.get("corner_play", "")) == "train_5m50":
			var tmen: Array = r.get("train_men", [])
			for ti in tmen.size():
				var tm: MPlayer = tmen[ti]
				if tm != null and tm.on:
					tm.target = m.wf(tm.team, 99.2 - float(ti % 2) * 1.4, (float(ti) - 1.5) * 1.8)
					tm.urg = 1.0
			if not r.has("train_fx"):
				r["train_fx"] = true
				m._fx("text", I18n.fx("dash_train"), m.ball.pos, int(r["team"]))
	for p: MPlayer in m.on:
		p.urg = 0.75
		if gkick and p.pos.distance_to(p.target) > 8.0:
			p.urg = 0.95
		if Cfg.OFFSIDE_BACK and bool(r.get("offside", false)) and p.team != int(r["team"]) and p.pos.distance_to(p.target) > 8.0:
			p.urg = 0.88
		if p == r.get("taker") and p.pos.distance_to(m.ball.pos) > 3.0:
			p.urg = 1.0
		if Cfg.SETPIECE_PRO and r.has("set_t") and (p == r.get("taker2") or (r.has("train_men") and (r["train_men"] as Array).has(p))):
			p.urg = 1.0
		if m.time < p.sub_enter_until:
			p.urg = 1.0
		if m.time < p.sub_enter_until and p.vel.length() > 0.5:
			p.face = p.face.lerp(p.vel.normalized(), 0.25).normalized()
		else:
			var tb := m.ball.pos - p.pos
			if tb.length() > 0.1:
				p.face = p.face.lerp(tb.normalized(), 0.2).normalized()
	for p: MPlayer in m.on:
		m._move(p, dt)
	m._separate()
	if Cfg.SETPIECE_PRO:
		var dr: MPlayer = r.get("drafter", null)
		if dr != null and dr.on and dr.pos.distance_to(dr.target) < 1.2:
			dr.ground_t = maxf(dr.ground_t, 0.45)
			dr.ground_kind = "drafter"
			dr.ground_dir = dr.face.orthogonal()
	var tk: MPlayer = r["taker"]
	if tk == null or not tk.on:
		Brain.set_piece(m)
		tk = r["taker"]
	if tk == null:
		return
	tk.target = m.ball.pos - (m.goal_pos(tk.team) - m.ball.pos).normalized() * 0.6
	var ready := tk.pos.distance_to(m.ball.pos) < 1.4
	if kind == "throw" and ready and float(r["timer"]) > 0.0 and Cfg.DEAD_THROW - float(r["timer"]) > 0.45 and not bool(r.get("waste", false)) \
			and not bool(r.get("long_throw", false)) and not bool(r.get("has_sub", false)) and Carrier.quick_throw_target(m, tk) != null:
		r["quick"] = true
		execute_restart(m)
		return
	if gkick and Cfg.BUILDUP and ready and float(r["timer"]) <= 0.0 and float(r["timer"]) > -Cfg.GK_SET_MAX and not goalkick_set(m, int(r["team"])):
		return
	if Cfg.SET_SLOW and kind == "freekick" and ready and not bool(r.get("has_sub", false)):
		if not r.has("quick_want"):
			var st := String((m.teams[tk.team] as MTeam).tac["style"])
			r["quick_want"] = m.tf(tk.team, m.ball.pos).x <= 70.0 and m.rng.randf() < (0.5 if st == "quick_counter" else (0.35 if st == "possession" else 0.25)) and not bool(r.get("waste", false))
		var since := float(r.get("dur0", Cfg.DEAD_FREEKICK)) - float(r["timer"])
		if bool(r["quick_want"]) and since > 0.5 and since < 2.2 and quick_fk_ok(m, tk):
			r["quick"] = true
			m._fx("text", I18n.fx("quick_fk"), tk.pos, tk.team)
			m.dbgc("da_phat_nhanh")
			execute_restart(m)
			return
	if Cfg.SET_SLOW and float(r["timer"]) <= 0.0 and ready:
		var routine := bool(r.get("routine", false))
		var whistle := ["corner", "freekick", "penalty", "kickoff"].has(kind) and not routine
		if not r.has("set_t"):
			if not routine and float(r["timer"]) > -Cfg.SET_MAX_EXTRA and not set_ready(m, tk):
				return
			r["set_t"] = m.time
			if whistle:
				m._fx("whistle", "", m.ball.pos, -1)
				m.dbgc("coi")
		if m.time - float(r["set_t"]) < (Cfg.SET_WHISTLE if whistle else 0.25):
			return
	if float(r["timer"]) <= 0.0 and (ready or float(r["timer"]) < -2.5):
		if not ready:
			tk.pos = m.ball.pos - (m.goal_pos(tk.team) - m.ball.pos).normalized() * 0.6
		execute_restart(m)

static func execute_restart(m: Match) -> void:
	var r := m.restart
	var tk: MPlayer = r["taker"]
	var kind := String(r["kind"])
	if Cfg.SETPIECE_PRO:
		var dr: MPlayer = r.get("drafter", null)
		if dr != null and dr.on and dr.pos.distance_to(dr.target) < 1.5:
			dr.ground_t = 0.85
			dr.ground_kind = "drafter"
			dr.ground_dir = dr.face.orthogonal()
	m.phase = Match.PLAY
	if kind == "corner" or kind == "freekick":
		m.sp_t = m.time
	for p: MPlayer in m.on:
		p.mode = MPlayer.SHAPE
		p.stun = 0.0
	m.ball.owner = tk
	m.ball.last_touch = tk
	m.poss_team = tk.team
	tk.mode = MPlayer.CARRY
	tk.face = (m.goal_pos(tk.team) - tk.pos).normalized() if kind != "throw" else (Vector2(m.ball.pos.x, Cfg.CY) - tk.pos).normalized()
	for T: MTeam in m.teams:
		Brain.update_team(m, T)
	Carrier.restart_action(m, tk, kind, bool(r["indirect"]))
	m.restart = {}

static func set_ready(m: Match, tk: MPlayer) -> bool:
	var off := 0
	for p: MPlayer in m.on:
		if m.time < p.sub_enter_until and (p.pos.y > Cfg.W - 2.5 or p.pos.distance_to(p.target) > 8.0):
			return false
		if p == tk or p.is_gk:
			continue
		if p.pos.distance_to(p.target) > 3.0:
			off += 1
			if off > 2:
				return false
	return true

static func quick_fk_ok(m: Match, tk: MPlayer) -> bool:
	if m.nearest_opp_dist(tk.team, m.ball.pos) < 5.0:
		return false
	for q: MPlayer in (m.teams[tk.team] as MTeam).on_pitch():
		if q == tk or q.is_gk:
			continue
		var d := q.pos.distance_to(tk.pos)
		if d > 6.0 and d < 22.0 and m.nearest_opp_dist(q.team, q.pos) > 5.0:
			return true
	return false

static func goalkick_set(m: Match, t: int) -> bool:
	for o: MPlayer in (m.teams[1 - t] as MTeam).on_pitch():
		if m.in_box(t, o.pos):
			return false
	var off := 0
	for p: MPlayer in (m.teams[t] as MTeam).on_pitch():
		if not p.is_gk and p.pos.distance_to(p.target) > 4.0:
			off += 1
	return off <= 2

static func _pick_weighted(m: Match, weights: Dictionary) -> String:
	var tot := 0.0
	for k in weights:
		tot += maxf(0.0, float(weights[k]))
	if tot <= 0.0:
		return ""
	var r := m.rng.randf() * tot
	var acc := 0.0
	var last_k := ""
	for k in weights:
		var w := maxf(0.0, float(weights[k]))
		if w <= 0.0:
			continue
		last_k = String(k)
		acc += w
		if r <= acc:
			return last_k
	return last_k

## Chọn bài đá phạt trực tiếp theo phong cách HLV, lối chơi và chỉ số cầu thủ.
static func choose_fk_play(m: Match, A: MTeam, taker: MPlayer, taker2: MPlayer, dist: float, wall_n: int, has_drafter: bool) -> String:
	var coach := String(A.tac.get("coach", "auto"))
	var style := String(A.tac["style"])
	var w := {"direct": 0.48, "under_wall": 0.0, "layoff": 0.0, "dummy": 0.0}
	if coach == "control":
		w["direct"] += 0.08
	elif coach == "pragmatic":
		w["direct"] += 0.14
	if dist >= 17.0 and dist <= 23.5 and taker != null and taker.e("spk") >= 83.0:
		w["under_wall"] = 0.09 if has_drafter else 0.24
		if coach == "control" or coach == "bold":
			w["under_wall"] += 0.06
	if dist >= 18.5 and dist <= 28.5 and taker2 != null and (taker2.e("kpw") >= 82.0 or wall_n >= 4):
		w["layoff"] = 0.22
		if coach == "bold" or style == "quick_counter" or A.mentality >= 2:
			w["layoff"] += 0.08
	if dist >= 18.0 and dist <= 29.0 and taker2 != null:
		w["dummy"] = 0.20
		if style == "possession" or coach == "control" or coach == "bold":
			w["dummy"] += 0.07
	var pick := _pick_weighted(m, w)
	return pick if pick != "" else "direct"

## Setup đá phạt (trực tiếp / tạt): hàng rào, người đá phụ, drafter nằm sau rào và bài HLV chọn.
static func setup_freekick(m: Match, A: MTeam, D: MTeam, bpos: Vector2, indirect: bool) -> MPlayer:
	var bf := m.tf(A.idx, bpos)
	var dist := bpos.distance_to(m.goal_pos(A.idx))
	var direct := not indirect and dist < 30.0 and absf(bf.y) < 18.0 and bf.x > 75.0
	m.restart["direct"] = direct
	var taker: MPlayer = null
	var bv := -1.0
	for p: MPlayer in A.on_pitch():
		if p.is_gk:
			continue
		var v := p.e("spk") * 0.7 + p.e("cur") * 0.3 if direct else p.e("lpa") - p.pos.distance_to(bpos) * 0.8
		if v > bv:
			bv = v
			taker = p
	if direct:
		var gp := m.own_goal(D.idx)
		var dirv := (gp - bpos).normalized()
		var wall: Array = []
		var n := 4 if dist < 22.0 else 3
		var defs: Array = []
		for p: MPlayer in D.on_pitch():
			if not p.is_gk:
				defs.append([p.pos.distance_to(bpos), p])
		defs.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		for i in mini(n, defs.size()):
			var p: MPlayer = defs[i][1]
			p.target = bpos + dirv * 9.15 + dirv.orthogonal() * (float(i) - float(n - 1) * 0.5) * 0.75
			wall.append(p)
		m.restart["wall"] = true
		m.restart["wall_ids"] = wall
		if Cfg.SETPIECE_PRO and taker != null:
			var tfoot := String(taker.d.get("foot", "R"))
			var taker2: MPlayer = null
			var bv2 := -1.0
			for p: MPlayer in A.on_pitch():
				if p.is_gk or p == taker:
					continue
				var v2 := p.e("spk") * 0.45 + p.e("kpw") * 0.45 + (14.0 if String(p.d.get("foot", "R")) != tfoot else 0.0)
				if v2 > bv2:
					bv2 = v2
					taker2 = p
			if taker2 != null:
				var side2 := -1.0 if tfoot == "R" else 1.0
				var t2p := bpos - dirv * 1.15 + dirv.orthogonal() * side2 * 1.35
				taker2.target = Vector2(clampf(t2p.x, 1.5, Cfg.L - 1.5), clampf(t2p.y, 1.5, Cfg.W - 1.5))
				m.restart["taker2"] = taker2
			var has_dr := false
			if dist < 24.0 and (taker.e("spk") >= 84.0 or ["pragmatic", "control"].has(String(D.tac.get("coach", "auto")))) and m.rng.randf() < 0.45:
				for item in defs:
					var cand: MPlayer = item[1]
					if not wall.has(cand):
						var dp := bpos + dirv * 10.0
						cand.target = Vector2(clampf(dp.x, 1.5, Cfg.L - 1.5), clampf(dp.y, 1.5, Cfg.W - 1.5))
						cand.ground_kind = "drafter"
						cand.ground_dir = dirv.orthogonal()
						m.restart["drafter"] = cand
						has_dr = true
						m.dbgc("sp_drafter")
						break
			var play := choose_fk_play(m, A, taker, taker2, dist, wall.size(), has_dr)
			m.restart["fk_play"] = play
			m.restart["sp_label"] = String(FK_LABELS.get(play, ""))
			m.dbgc("sp_fk_plan_" + play)
	elif bf.x > 66.0:
		var heads: Array = []
		for p: MPlayer in A.on_pitch():
			if not p.is_gk and p != taker:
				heads.append([Brain._aerial_score(p), p])
		heads.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
		var spots := [Vector2(96.0, 2.0), Vector2(95.0, -3.0), Vector2(92.0, 5.0), Vector2(93.0, -6.0), Vector2(90.0, 0.0)]
		for i in mini(spots.size(), heads.size()):
			var p: MPlayer = heads[i][1]
			var s: Vector2 = spots[i]
			p.target = m.wf(A.idx, minf(s.x, maxf(bf.x, m.offside_line_f(A.idx)) - 0.5), s.y)
	return taker

static func _wall_jump(m: Match, r: Dictionary, dur := 0.52) -> void:
	var wall: Array = r.get("wall_ids", [])
	if wall.is_empty():
		return
	var jumped := false
	for w: MPlayer in wall:
		if w != null and w.on and w.ground_t <= 0.0:
			w.air_t = dur
			w.air_max = dur
			w.air_h = 0.65
			jumped = true
	if jumped:
		m.dbgc("sp_wall_jump")

## Thực hiện bài đá phạt trực tiếp khi Cfg.SETPIECE_PRO bật. Trả true nếu đã tự xử lý cú đá (layoff / under_wall); false = tiếp tục đá thẳng qua rào.
static func execute_direct_fk(m: Match, p: MPlayer) -> bool:
	var r := m.restart
	if not Cfg.SETPIECE_PRO or not r.has("fk_play"):
		return false
	var play := String(r.get("fk_play", "direct"))
	var gp := m.goal_pos(p.team)
	var dirv := (gp - p.pos).normalized()
	var gk: MPlayer = (m.teams[1 - p.team] as MTeam).gk()
	var taker2: MPlayer = r.get("taker2", null)
	if play == "layoff" and taker2 != null and taker2.on:
		var side2 := signf(dirv.cross(taker2.pos - p.pos))
		if side2 == 0.0:
			side2 = 1.0
		var lt := p.pos + dirv.orthogonal() * side2 * 2.4
		lt.x = clampf(lt.x, 2.0, Cfg.L - 2.0)
		lt.y = clampf(lt.y, 2.0, Cfg.W - 2.0)
		m.kick_ground(p, lt, 8.5, "pass", taker2, 0.5)
		m.sp_layoff_shooter = taker2
		m.sp_layoff_until = m.time + 1.6
		m.dbgc("sp_fk_layoff")
		m._fx("text", "FK · LAY-OFF!", p.pos, p.team)
		m._ev("setpiece", p.team, I18n.tf("%s gẩy bóng 1 nhịp cho %s tung cú dứt điểm đá phạt!", "%s lays the free kick off for %s to strike!", [p.short, taker2.short]), p)
		return true
	if play == "under_wall":
		_wall_jump(m, r, 0.52)
		var gk_y := gk.pos.y if gk != null else Cfg.CY
		var side := 1.0 if gk_y < Cfg.CY else -1.0
		if absf(gk_y - Cfg.CY) < 0.4:
			side = -1.0 if p.pos.y < Cfg.CY else 1.0
		var aim := Vector2(gp.x, Cfg.CY + side * (Cfg.GOAL_HALF - 0.65))
		var err := (2.2 + (100.0 - p.e("spk")) * 0.05) * (1.0 - p.tv("curl") * 0.35)
		var bdir := (aim - p.pos).normalized().rotated(deg_to_rad(m.rng.randfn(0.0, err)))
		var spd := clampf(18.5 + p.e("spk") * 0.045, 19.0, 23.0)
		m.ball.pos = p.pos + bdir * 0.4
		m.ball.z = 0.12
		m.ball.vel = bdir * spd
		m.ball.vz = 0.30
		m.ball.spin = 0.0
		m.ball.curl_tag = ""
		m.ball.target = aim
		m.ball.shot_xg = 0.08
		m.ball.shot_dist = p.pos.distance_to(gp)
		var T: MTeam = m.teams[p.team]
		T.stats["sh"] += 1
		T.stats["xg"] += 0.08
		p.st["sh"] += 1
		m._release(p, "shot", null)
		m.ball.freekick = true
		m.ball.fk_tag = "under_wall"
		m.dbgc("sp_fk_under_wall")
		m._fx("text", "UNDER THE WALL!", p.pos, p.team)
		m._ev("setpiece", p.team, I18n.tf("%s sút phạt sệt chui gầm hàng rào!", "%s fires a low free kick under the wall!", [p.short]), p)
		if gk != null:
			m.shot_gk = gk
		return true
	if play == "dummy":
		_wall_jump(m, r, 0.35)
		if gk != null:
			gk.wait = maxf(gk.wait, 0.22)
		m.dbgc("sp_fk_dummy")
		if taker2 != null:
			m._ev("setpiece", p.team, I18n.tf("%s chạy giả đánh lạc hướng, %s tung cú sút phạt!", "%s makes a dummy run and %s whips the free kick!", [taker2.short, p.short]), p)
		return false
	_wall_jump(m, r, 0.52)
	return false

## Chọn bài phạt góc theo HLV, lối chơi và nhân sự trên sân.
static func choose_corner_play(m: Match, A: MTeam, taker: MPlayer, _bpos: Vector2) -> String:
	var coach := String(A.tac.get("coach", "auto"))
	var style := String(A.tac["style"])
	var has_edge := false
	var top_aer := 0.0
	for p: MPlayer in A.on_pitch():
		if p.is_gk or p == taker:
			continue
		top_aer = maxf(top_aer, Brain._aerial_score(p))
		if p.e("kpw") >= 83.0 or p.tv("rising") > 0.0 or p.tv("long_shot") > 0.0:
			has_edge = true
	var w := {
		"near_flick": 0.25,
		"far_knockdown": 0.25,
		"train_5m50": 0.20,
		"edge_volley": 0.16 if has_edge else 0.0,
		"short_2v1": 0.14
	}
	if coach == "control" or style == "possession" or A.has_adv("tiki_taka"):
		w["short_2v1"] += 0.16
		w["edge_volley"] += 0.10 if has_edge else 0.0
	if coach == "bold" or style == "quick_counter" or A.mentality >= 2:
		w["train_5m50"] += 0.16
		w["near_flick"] += 0.08
	if coach == "pragmatic" or style == "out_wide" or style == "long_ball" or style == "long_ball_counter":
		w["far_knockdown"] += 0.14
		w["near_flick"] += 0.08
	if top_aer >= 225.0:
		w["far_knockdown"] += 0.10
	if m.wasting(A.idx):
		w["short_2v1"] += 0.35
	var pick := _pick_weighted(m, w)
	return pick if pick != "" else "far_knockdown"

static func setup_corner(m: Match, A: MTeam, D: MTeam, bpos: Vector2) -> MPlayer:
	var side := signf(m.tf(A.idx, bpos).y)
	if side == 0.0:
		side = 1.0
	var taker: MPlayer = null
	var bv := -1.0
	for p: MPlayer in A.on_pitch():
		if p.is_gk:
			continue
		var v := p.e("lof") * 0.5 + p.e("cur") * 0.3 + p.e("spk") * 0.2 + p.tv("cross") * 100.0
		if v > bv:
			bv = v
			taker = p
	var play := choose_corner_play(m, A, taker, bpos) if Cfg.SETPIECE_PRO else ""
	if Cfg.SETPIECE_PRO:
		m.restart["corner_play"] = play
		m.restart["sp_label"] = String(CORNER_LABELS.get(play, ""))
		m.dbgc("sp_corner_" + play)
	var heads: Array = []
	for p: MPlayer in A.on_pitch():
		if p.is_gk or p == taker:
			continue
		heads.append([Brain._aerial_score(p), p])
	heads.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var pool: Array = []
	for item in heads:
		pool.append(item[1])
	var assigned := {}
	var box_men: Array = []
	if play == "short_2v1" and not pool.is_empty():
		var short_man: MPlayer = null
		var bsm := -1e9
		for q: MPlayer in pool:
			var sc := q.e("dri") * 0.5 + q.e("lpa") * 0.4 + q.e("lof") * 0.3 - q.pos.distance_to(bpos) * 0.6
			if sc > bsm:
				bsm = sc
				short_man = q
		if short_man != null:
			short_man.target = m.wf(A.idx, 97.0, side * 24.5)
			assigned[short_man] = true
			m.restart["short_man"] = short_man
	elif play == "edge_volley" and not pool.is_empty():
		var edge_man: MPlayer = null
		var bem := -1e9
		for q: MPlayer in pool:
			var sc := q.e("kpw") * 0.55 + q.e("fin") * 0.25 + q.tv("rising") * 80.0 + q.tv("long_shot") * 60.0
			if sc > bem:
				bem = sc
				edge_man = q
		if edge_man != null:
			edge_man.target = m.wf(A.idx, 83.5, -side * 2.0)
			assigned[edge_man] = true
			m.restart["edge_man"] = edge_man
	var spots: Array = [Vector2(99.5, side * 3.0), Vector2(94.0, 0.0), Vector2(98.5, -side * 4.0),
		Vector2(100.5, 0.0), Vector2(96.0, -side * 8.0), Vector2(87.0, side * 6.0), Vector2(87.0, -side * 7.0)]
	if play == "near_flick":
		spots = [Vector2(100.2, side * 4.2), Vector2(97.5, side * 3.6), Vector2(99.0, 0.0),
			Vector2(98.0, -side * 4.5), Vector2(94.0, -side * 1.5), Vector2(86.0, side * 5.0), Vector2(86.0, -side * 6.0)]
	elif play == "far_knockdown":
		spots = [Vector2(99.0, -side * 5.2), Vector2(99.5, 0.0), Vector2(95.5, -side * 1.5),
			Vector2(100.0, side * 3.2), Vector2(93.0, side * 5.0), Vector2(86.5, 0.0), Vector2(86.5, -side * 7.0)]
	elif play == "train_5m50":
		spots = [Vector2(93.8, side * 1.5), Vector2(92.4, side * 0.5), Vector2(91.0, -side * 0.5),
			Vector2(89.6, -side * 1.5), Vector2(99.5, -side * 4.2), Vector2(85.0, side * 5.5), Vector2(85.0, -side * 5.5)]
	var si := 0
	var train_men: Array = []
	for p: MPlayer in pool:
		if assigned.has(p):
			continue
		if si < spots.size():
			var s: Vector2 = spots[si]
			p.target = m.wf(A.idx, s.x, s.y)
			box_men.append(p)
			if play == "train_5m50" and si < 4:
				train_men.append(p)
			si += 1
		else:
			p.target = m.wf(A.idx, 55.0, (float(si) - 8.5) * 9.0)
			si += 1
	if not train_men.is_empty():
		m.restart["train_men"] = train_men
	var defs: Array = []
	for p: MPlayer in D.on_pitch():
		if not p.is_gk:
			defs.append([Brain._aerial_score(p), p])
	defs.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var stay := 2 if (D.has_adv("counter_target") or play == "train_5m50") else 1
	for i in defs.size():
		var p: MPlayer = defs[i][1]
		if i < box_men.size():
			var o: MPlayer = box_men[i]
			var of := m.tf(A.idx, o.target)
			p.target = m.wf(A.idx, minf(of.x + 1.0, 103.5), of.y * 0.9)
		elif i < defs.size() - stay:
			var zs := [Vector2(102.5, side * 3.0), Vector2(99.5, 0.0), Vector2(89.0, 0.0), Vector2(90.0, side * 8.0)]
			var z: Vector2 = zs[(i - box_men.size()) % zs.size()]
			p.target = m.wf(A.idx, z.x, z.y)
		else:
			p.target = m.wf(D.idx, 45.0, float(i % 2) * 10.0 - 5.0)
	return taker

## Thực hiện quả phạt góc theo bài đã chọn; trả false để chạy đường tạt mặc định nếu không dùng corner_play.
static func execute_corner(m: Match, p: MPlayer) -> bool:
	var r := m.restart
	if not Cfg.SETPIECE_PRO or not r.has("corner_play"):
		return false
	var play := String(r.get("corner_play", ""))
	m.sp_corner_play = play
	var T: MTeam = m.teams[p.team]
	var side := signf(m.tf(p.team, p.pos).y)
	if side == 0.0:
		side = 1.0
	if play == "short_2v1":
		var sm: MPlayer = r.get("short_man", null)
		if sm != null and sm.on and sm.pos.distance_to(p.pos) < 18.0:
			var tgt_s := sm.pos + sm.vel * 0.25
			tgt_s.x = clampf(tgt_s.x, 2.0, Cfg.L - 2.0)
			tgt_s.y = clampf(tgt_s.y, 2.0, Cfg.W - 2.0)
			m.kick_ground(p, tgt_s, 11.5, "pass", sm, 1.0)
			m._fx("text", I18n.fx("short_corner"), p.pos, p.team)
			m._ev("setpiece", p.team, I18n.tf("%s phối hợp phạt góc ngắn với %s.", "%s plays a short corner with %s.", [p.short, sm.short]), p)
			return true
	var tgt: Vector2
	var best: MPlayer = null
	var fl_k := 1.0
	var peak := 1.75
	if play == "edge_volley":
		var em: MPlayer = r.get("edge_man", null)
		if em != null and em.on and em.pos.distance_to(p.pos) < 35.0:
			best = em
			tgt = em.pos + Vector2(m.rng.randf_range(-0.6, 0.6), m.rng.randf_range(-0.6, 0.6))
			peak = 1.55
	if best == null:
		var bv := -INF
		for q: MPlayer in T.on_pitch():
			if q == p or q.is_gk:
				continue
			if not m.in_att_box(p.team, q.pos):
				continue
			var qf := m.tf(p.team, q.pos)
			var v := Brain._aerial_score(q) + m.rng.randf() * 20.0
			if play == "near_flick" and qf.y * side > 1.5:
				v += 35.0
			elif play == "far_knockdown" and qf.y * side < -2.0:
				v += 40.0
			elif play == "train_5m50" and qf.x > 96.5 and absf(qf.y) < 5.0:
				v += 35.0
			if v > bv:
				bv = v
				best = q
		if best != null:
			tgt = best.pos + best.vel * 0.35 + Vector2(m.rng.randf_range(-0.8, 0.8), m.rng.randf_range(-0.8, 0.8))
		else:
			tgt = m.wf(p.team, 98.5, -side * 3.0 if play == "far_knockdown" else 0.0)
	if play == "near_flick":
		fl_k = 0.88
		peak = 1.45
	elif play == "far_knockdown":
		fl_k = 1.08
		peak = 1.95
	tgt.x = clampf(tgt.x, 1.5, Cfg.L - 1.5)
	tgt.y = clampf(tgt.y, 2.0, Cfg.W - 2.0)
	var d := tgt.distance_to(p.pos)
	var err := (1.4 + (100.0 - p.e("lof")) * 0.07) * maxf(0.3, 1.0 - p.tv("cross") * 2.0)
	var natk := -1.0 if String(p.d.get("foot", "R")) == "R" else 1.0
	var fl := (0.85 + d * 0.022) * fl_k
	var spk := natk * MBall.spin_for_bulge(clampf(d * 0.09, 1.8, 3.5), d, d / maxf(fl, 0.4))
	m.kick_lofted(p, tgt, fl, "cross", best, err, 0.05, peak, spk)
	m.ball.calib_kind = play
	if absf(m.ball.spin) > 0.02:
		m.ball.curl_tag = "curl"
	else:
		m.dbgc("corner_nocurl")
	return true
