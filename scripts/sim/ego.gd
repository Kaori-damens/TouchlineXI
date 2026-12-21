class_name Ego
extends RefCounted

## ═══════════════════════════════════════════════════════════════════════════
## EGO — Hệ thống vũ khí & nhận thức riêng của Blue Lock (7 đội NEL + U-20).
## Cô lập hoàn toàn: mọi điểm vào đều return sớm nếu not m.has_bluelock / not Cfg.BL_EGO / not Cfg.SPECIALS.
## Hai lớp cooldown:
##   • Gameplay cooldown: p.ego_cd[key] (ngăn cộng dồn / spam hiệu ứng vật lý).
##   • Presentation cooldown: p.ego_cd["fx_" + key] (ngăn spam banner / FX).
## ═══════════════════════════════════════════════════════════════════════════

static func active(m: Match) -> bool:
	return m != null and m.has_bluelock and Cfg.SPECIALS and Cfg.BL_EGO

static func can_use(m: Match, p: MPlayer, key: String, min_sta := 18.0) -> bool:
	if not active(m) or p == null or not p.ego_active or p.stamina < min_sta:
		return false
	return m.time >= float(p.ego_cd.get(key, -99.0))

static func spend(m: Match, p: MPlayer, key: String, cd: float, sta: float) -> void:
	p.ego_cd[key] = m.time + cd
	p.stamina = maxf(0.0, p.stamina - sta)

static func _fx_ready(m: Match, p: MPlayer, key: String, cd: float) -> bool:
	var fk := "fx_" + key
	if m.time < float(p.ego_cd.get(fk, -99.0)):
		return false
	p.ego_cd[fk] = m.time + cd
	return true

static func _weapon_fx(m: Match, p: MPlayer, tid: String, title: String, cd := 6.0) -> void:
	if not Cfg.BL_FX:
		return
	if _fx_ready(m, p, tid, cd):
		var col := Specials.color_of(tid)
		m.fx.append({"kind": "ego_weapon", "p": p, "pos": p.pos, "team": p.team, "sid": tid, "col": col, "text": title, "life": 1.35, "age": 0.0})
	if not p.st.has("tfx"):
		p.st["tfx"] = {}
	var d: Dictionary = p.st["tfx"]
	d[tid] = int(d.get(tid, 0)) + 1
	m.dbgc("bl_" + tid)

static func _major_special(m: Match, p: MPlayer, tid: String, title: String, mate: MPlayer = null, cd := 8.0, look := "") -> void:
	observe_weapon(m, p, tid)
	m.special(p, tid, title, mate, cd, look if look != "" else tid)
	m.dbgc("bl_" + tid)

static func observe_weapon(m: Match, actor: MPlayer, tid: String) -> void:
	if not active(m) or actor == null or not BlueLock.COPYABLE_TRAITS.has(tid):
		return
	for T: MTeam in m.teams:
		if T.anime_series != "blue_lock":
			continue
		for p: MPlayer in T.on_pitch():
			if p == actor or p.tv("sp_bl_copy") <= 0.0 or p.copy_uses > 0:
				continue
			if p.pos.distance_to(actor.pos) > 36.0:
				continue
			if can_use(m, p, "copy", 28.0):
				p.copy_trait = tid
				p.copy_uses = 1
				spend(m, p, "copy", 40.0, 5.0)
				_weapon_fx(m, p, "blChameleonCopy", "COPY: " + Traits.name_of(tid), 8.0)

static func consume_copy(m: Match, p: MPlayer, tid: String) -> float:
	if p.copy_trait == tid and p.copy_uses > 0:
		p.copy_uses = 0
		p.copy_trait = ""
		return 0.75 * (1.15 if p.is_flow(m.time) else 1.0)
	return 0.0

## ─── Ego Meter, Flow State & Ego Clash ──────────────────────────────────────

static func add_ego(m: Match, p: MPlayer, delta: float, reason := "", force := false) -> void:
	if not active(m) or p == null or not p.ego_active:
		return
	if delta > 0.0:
		if p.is_flow(m.time) or m.time < p.flow_cd_until:
			return
		if not force and m.time - p.ego_last_gain_t < 0.75:
			return
		p.ego_last_gain_t = m.time
	p.ego_value = clampf(p.ego_value + delta, 0.0, 100.0)
	if delta > 0.0 and p.ego_value >= 100.0:
		try_flow(m, p)

static func try_flow(m: Match, p: MPlayer) -> bool:
	if not active(m) or not Cfg.BL_FLOW or not p.ego_active:
		return false
	if p.is_flow(m.time) or m.time < p.flow_cd_until or p.stamina < 35.0 or p.flow_count >= 2:
		return false
	var T: MTeam = m.teams[p.team]
	var active_cnt := 0
	for q: MPlayer in T.on_pitch():
		if q.is_flow(m.time):
			active_cnt += 1
	if active_cnt >= 2:
		return false
	var fp := BlueLock.flow_profile(p)
	p.flow_until = m.time + Cfg.BL_FLOW_DUR
	p.flow_count += 1
	p.flow_awakened = false
	p.flow_title = String(fp["title"])
	p.ego_value = 0.0
	p.stamina = maxf(0.0, p.stamina - 6.0)
	p.refresh()
	m.dbgc("bl_flow")
	m.fx.append({
		"kind": "ego_flow", "p": p, "pos": p.pos, "team": p.team,
		"col": fp["col"], "motif": fp["motif"],
		"text": p.flow_title.to_upper(), "sub": p.short,
		"life": 2.4, "age": 0.0,
	})
	m._ev("special", p.team, "◆ FLOW [%s] — %s" % [p.flow_title, p.short], p)
	return true

static func check_clash(m: Match, winner: MPlayer, loser: MPlayer, _ctx := "") -> void:
	if not active(m) or winner == null or loser == null:
		return
	var cl := BlueLock.clash_pair(winner, loser)
	if cl.is_empty():
		return
	var ckey := "clash_" + BlueLock.char_key(loser)
	if not _fx_ready(m, winner, ckey, 12.0):
		return
	var col := Color("#36E6FF")
	if winner.ego_active:
		col = BlueLock.motif_of(winner)["col"]
		add_ego(m, winner, 12.0, "clash", true)
	m.dbgc("bl_clash")
	m.fx.append({
		"kind": "ego_clash", "a": winner, "b": loser,
		"pos": (winner.pos + loser.pos) * 0.5, "team": winner.team,
		"col": col, "text": String(cl["title"]),
		"sub": "%s > %s" % [winner.short, loser.short],
		"life": 2.0, "age": 0.0,
	})
	m._ev("special", winner.team, "⚡ %s: %s > %s" % [String(cl["title"]), winner.short, loser.short], winner)

## ─── Per-step lifecycle (Metavision, Ace Eater, Flow expiry, Star Change) ───

static func step(m: Match, _dt: float) -> void:
	if not active(m):
		return
	for T: MTeam in m.teams:
		if T.anime_series != "blue_lock":
			continue
		_step_star_change(m, T)
		for p: MPlayer in T.on_pitch():
			# Kết thúc Flow: tiêu thêm thể lực nhẹ + vào thời gian hồi chống snowball
			if p.flow_until > 0.0 and m.time >= p.flow_until:
				p.flow_until = -99.0
				p.flow_cd_until = m.time + Cfg.BL_FLOW_CD
				p.flow_awakened = false
				p.flow_title = ""
				p.stamina = maxf(0.0, p.stamina - 4.0)
				p.refresh()
			# Metavision (công & thủ)
			if Cfg.BL_METAVISION and (p.tv("sp_bl_meta") > 0.0 or p.tv("sp_bl_defmeta") > 0.0) and p.stamina >= 25.0 and m.time >= p.meta_next_eval:
				p.meta_next_eval = m.time + 0.42
				_eval_metavision(m, p)
			# Ace Eater (Lorenzo)
			if p.tv("sp_bl_ace") > 0.0 and m.time >= p.ace_next_eval:
				p.ace_next_eval = m.time + (30.0 if p.ace_target != null and p.ace_target.on else 2.0)
				_eval_ace_target(m, p)
			# Panther Sprint / Godspeed khi có khoảng trống phía trước
			if (p.tv("sp_bl_panther") > 0.0 or p.tv("sp_bl_godspeed") > 0.0) and p.ground_t <= 0.0:
				_try_speed_burst(m, p)

static func _eval_metavision(m: Match, p: MPlayer) -> void:
	var T: MTeam = m.teams[p.team]
	var O: MTeam = m.teams[1 - p.team]
	var is_def := p.tv("sp_bl_defmeta") > 0.0 and m.poss_team != p.team
	var best_pt := Vector2.ZERO
	var best_sc := -1.0
	var off_line := m.offside_line_f(p.team)
	var ptf := m.tf(p.team, p.pos)
	for i in 5:
		var cand_tf: Vector2
		if is_def:
			var bx := m.tf(p.team, m.ball.pos).x
			var by := m.tf(p.team, m.ball.pos).y
			cand_tf = Vector2(clampf(bx - 6.0 - float(i) * 3.0, 10.0, 68.0), clampf(by + (float(i) - 2.0) * 6.5, -28.0, 28.0))
		else:
			var dx := 9.0 + float(i % 3) * 7.5
			var dy := (float(i) - 2.0) * 7.0
			cand_tf = Vector2(clampf(minf(off_line - 1.2, ptf.x + dx), 32.0, Cfg.L - 6.0), clampf(ptf.y + dy, -28.0, 28.0))
		var cw := m.wf(p.team, cand_tf.x, cand_tf.y)
		var d_self := p.pos.distance_to(cw)
		if d_self < 3.0 or d_self > 35.0:
			continue
		var near_opp := m.nearest_opp_dist(p.team, cw)
		var th := m.threat(p.team, cw)
		var score := th * 0.40 + clampf(near_opp / 10.0, 0.0, 1.0) * 0.35 + (0.25 if cand_tf.x > ptf.x + 3.0 else 0.05)
		if is_def:
			score = clampf(1.0 - cw.distance_to(m.own_goal(p.team)) / 65.0, 0.0, 1.0) * 0.55 + clampf(1.0 - cw.distance_to(m.ball.pos) / 30.0, 0.0, 1.0) * 0.45
		if score > best_sc:
			best_sc = score
			best_pt = cw
	if best_pt != Vector2.ZERO and best_sc > (0.42 if p.is_flow(m.time) else 0.52):
		p.meta_target = best_pt
		p.meta_fx_until = m.time + 1.15
		if m.poss_team == p.team and _fx_ready(m, p, "meta", 9.0):
			m.dbgc("bl_metavision")
			if Cfg.BL_FX:
				m.fx.append({
					"kind": "ego_meta", "p": p, "target": best_pt, "pos": p.pos,
					"team": p.team, "col": Color("#36E6FF"), "text": "METAVISION",
					"life": 1.15, "age": 0.0,
				})
		elif is_def and _fx_ready(m, p, "defmeta", 10.0):
			m.dbgc("bl_defmeta")
			if Cfg.BL_FX:
				m.fx.append({
					"kind": "ego_meta", "p": p, "target": best_pt, "pos": p.pos,
					"team": p.team, "col": Color("#00D9C0"), "text": "DEF METAVISION",
					"life": 1.05, "age": 0.0,
				})
	# Nếu đội có Metavision + đang bị dẫn bóng trong 1/3 cuối -> nhẹ nhàng cộng Ego đọc trận
	if best_sc > 0.62 and m.poss_team == p.team and p.meta_target != Vector2.ZERO:
		add_ego(m, p, 2.0, "meta")

static func _eval_ace_target(m: Match, p: MPlayer) -> void:
	var best: MPlayer = null
	var bs := -1.0
	for o: MPlayer in m.teams[1 - p.team].on_pitch():
		if o.is_gk:
			continue
		var live_threat := float(o.st.get("sh", 0)) * 8.0 + float(o.st.get("g", 0)) * 22.0 + float(o.st.get("kp", 0)) * 6.0
		var sc := float(o.ovr()) * 0.30 + o.e("fin") * 0.25 + o.e("oaw") * 0.20 + clampf(live_threat, 0.0, 100.0) * 0.25
		if sc > bs:
			bs = sc
			best = o
	p.ace_target = best

static func _try_speed_burst(m: Match, p: MPlayer) -> void:
	if m.time < p.ego_sprint_until:
		return
	var is_god := p.tv("sp_bl_godspeed") > 0.0
	var key := "godspeed" if is_god else "panther"
	if not can_use(m, p, key, 30.0):
		return
	var has_ball := m.ball.owner == p
	var rushing_space := p.mode == MPlayer.RUN or p.mode == MPlayer.CHASE or has_ball
	if not rushing_space:
		return
	var fwd := (m.goal_pos(p.team) - p.pos).normalized()
	if m.tf(p.team, p.pos).x < 40.0 and not has_ball:
		return
	var opp_ahead := false
	for o: MPlayer in m.teams[1 - p.team].on_pitch():
		var rel := o.pos - p.pos
		if rel.length() < 8.0 and rel.dot(fwd) > 0.5:
			opp_ahead = true
			break
	if opp_ahead and not has_ball:
		return
	var dur := 2.0 if is_god else (3.1 if p.is_flow(m.time) else 2.5)
	p.ego_sprint_until = m.time + dur
	p.ego_sprint_mult = 1.14 if is_god else 1.10
	p.ego_sprint_acc = 1.22 if is_god else 1.15
	spend(m, p, key, 22.0 if is_god else 20.0, 6.0 if is_god else 5.0)
	_weapon_fx(m, p, "blGodspeed" if is_god else "blPantherSprint", "GODSPEED!" if is_god else "PANTHER SPRINT!", 7.0)

## ─── Star Change System (Master Strikers của 5 đội NEL) ─────────────────────

static func _step_star_change(m: Match, T: MTeam) -> void:
	if not Cfg.BL_STAR_CHANGE or T.star_master == null and T.star_change_used:
		return
	# Kết thúc Star Change: trả cầu thủ gốc về đúng vị trí hiện tại (kể cả khi HLV máy vừa đổi sơ đồ)
	if T.star_master != null and m.time >= T.star_until:
		var master: MPlayer = T.star_master
		var orig: MPlayer = T.star_replaced
		var live_si := T.xi.find(master)
		if master.on and orig != null and live_si >= 0:
			if m.ball.owner == master or m.ball.intended == master:
				if m.time < T.star_until + 6.0:
					return
				if m.ball.owner == master:
					m.ball.owner = null
					m.ball.last_touch = master
					m.ball.kind = "loose"
					m.ball.vel = Vector2.ZERO
			var mpos := master.pos
			master.on = false
			master.subbed_off = true
			master.slot = -1
			orig.on = true
			orig.subbed_off = false
			orig.pos = mpos
			orig.prev = mpos
			orig.vel = Vector2.ZERO
			orig.stamina = maxf(orig.stamina, 55.0)
			orig.sub_enter_until = m.time + 2.5
			m._assign_slot(T, orig, live_si)
			m._rebuild_on()
			Linkup.refresh(T)
			m._ev("sub", T.idx, "👑 STAR CHANGE kết thúc: %s trở lại thay %s" % [orig.short, master.short], orig)
		T.star_master = null
		T.star_replaced = null
		T.star_slot = -1
		return
	# Kích hoạt Star Change 1 lần mỗi trận (phút 55–76) cho đội có Master dự bị
	if T.star_change_used or m.minute() < 55 or m.minute() > 78:
		return
	if m.phase != Match.PLAY:
		return
	var master_cand: MPlayer = null
	for b: MPlayer in T.bench:
		if b.is_master and not b.used:
			master_cand = b
			break
	if master_cand == null:
		return
	# Xác suất hợp lý để đảm bảo xuất hiện đều ở 2 hiệp (cao hơn nếu đội đang hoà hoặc bị dẫn)
	var diff: int = T.score - m.teams[1 - T.idx].score
	var trigger_min := 57 if diff < 0 else (62 if diff == 0 else 68)
	if m.minute() < trigger_min:
		return
	# Chọn cầu thủ ngoài sân hợp vai trò nhất để tạm nhường chỗ
	var out_p: MPlayer = null
	var best_score := -1.0
	for p: MPlayer in T.on_pitch():
		if p.is_gk or p.sent_off or p.is_master or p == m.ball.owner or p == m.ball.intended:
			continue
		var fit := Tac.fit(master_cand.d, p.role)
		var sc := fit * 10.0 + (100.0 - p.stamina) * 0.08 + (2.0 if Tac.ROLE_GROUP.get(p.role, "") == "FW" else 0.0)
		if sc > best_score:
			best_score = sc
			out_p = p
	if out_p == null:
		return
	var si := out_p.slot
	var opos := out_p.pos
	out_p.on = false
	out_p.slot = -1
	master_cand.on = true
	master_cand.used = true
	master_cand.sub_min = m.minute()
	master_cand.stamina = 100.0
	master_cand.ego_active = true
	master_cand.pos = opos
	master_cand.prev = opos
	master_cand.vel = Vector2.ZERO
	master_cand.sub_enter_until = m.time + 3.5
	m._assign_slot(T, master_cand, si)
	T.bench.erase(master_cand)
	m._rebuild_on()
	Linkup.refresh(T)
	var dur := clampf(Cfg.HALF_SECONDS * 2.0 * Cfg.BL_STAR_DUR_K, 20.0, 65.0)
	T.star_change_used = true
	T.star_master = master_cand
	T.star_replaced = out_p
	T.star_slot = si
	T.star_until = m.time + dur
	add_ego(m, master_cand, 45.0, "star_change", true)
	m.dbgc("bl_star_change")
	m.fx.append({
		"kind": "ego_star", "p": master_cand, "out_p": out_p, "pos": master_cand.pos,
		"team": T.idx, "col": Color("#FFD633"), "text": "STAR CHANGE",
		"sub": "%s (%ds)" % [master_cand.short, int(round(dur))],
		"life": 2.8, "age": 0.0,
	})
	m._ev("special", T.idx, "👑 STAR CHANGE! %s vào sân (%ds) thay %s" % [master_cand.short, int(round(dur)), out_p.short], master_cand)

## ─── Nhóm I: Sút / Dứt điểm & Awakening ─────────────────────────────────────

static func weak_foot_scale(p: MPlayer) -> float:
	if p == null or not p.ego_active or p.tv("sp_bl_ambi") <= 0.0:
		return 1.0
	return 0.10 if p.ovr() >= 105 else 0.45

static func shot_mult(p: MPlayer, gdist: float) -> float:
	if p == null or not p.ego_active or not Cfg.BL_EGO:
		return 1.0
	var k := 1.0
	if p.has_ego_hook("sp_bl_direct") and p.last_pass_from_mate and p.have_t <= 0.45 and gdist >= 6.0 and gdist <= 19.5:
		k *= 1.55
	if p.tv("sp_bl_kaiser") > 0.0 and gdist >= 11.0 and gdist <= 27.5:
		k *= 1.45
	if p.tv("sp_bl_destroyer") > 0.0 and gdist >= 13.0 and gdist <= 29.0:
		k *= 1.32
	if p.tv("sp_bl_king") > 0.0 and gdist >= 9.0 and gdist <= 26.0:
		k *= 1.38
	if p.tv("sp_bl_hero") > 0.0 and gdist >= 16.0 and gdist <= 31.0:
		k *= 1.30
	if p.tv("sp_bl_rational") > 0.0 and gdist >= 7.0 and gdist <= 23.0:
		k *= 1.32
	if p.tv("sp_bl_knuckle") > 0.0 and gdist >= 18.0 and gdist <= 32.0:
		k *= 1.28
	if p.has_ego_hook("sp_bl_gyro") and gdist >= 15.0 and gdist <= 29.0:
		k *= 1.25
	return k

static func wants_shot(m: Match, p: MPlayer, gdist: float, press: float) -> bool:
	if not active(m) or not p.ego_active:
		return false
	if p.tv("sp_bl_direct") > 0.0 and p.last_pass_from_mate and p.have_t <= 0.35 and gdist >= 6.0 and gdist <= 18.5 and press < 0.72:
		return true
	if p.tv("sp_bl_kaiser") > 0.0 and gdist >= 13.0 and gdist <= 25.0 and press < 0.50 and can_use(m, p, "kaiser", 24.0):
		return m.rng.randf() < (0.36 if p.is_flow(m.time) else 0.22)
	if p.tv("sp_bl_hero") > 0.0 and gdist >= 17.0 and gdist <= 29.0 and press < 0.45 and can_use(m, p, "hero", 26.0):
		return m.rng.randf() < 0.16
	if p.tv("sp_bl_knuckle") > 0.0 and gdist >= 18.0 and gdist <= 31.0 and press < 0.48 and can_use(m, p, "knuckle", 28.0):
		return m.rng.randf() < 0.22
	return false

static func shot(m: Match, p: MPlayer, kind: String, dist: float, sx: Dictionary) -> bool:
	if not active(m) or not p.ego_active or String(sx.get("id", "")) != "":
		return false
	var is_air := kind == "volley" or kind == "bicycle"
	var in_flow := p.is_flow(m.time)
	var foot_sign := -1.0 if String(p.d.get("foot", "R")) == "R" else 1.0
	var ft := m.tf(p.team, p.pos)
	# ── 1) Awakenings (tối đa 1 lần / Flow) ──
	if Cfg.BL_AWAKENING and in_flow and not p.flow_awakened:
		if p.tv("sp_bl_twogun") > 0.0 and dist >= 4.0 and dist <= 18.0 and (p.last_pass_from_mate or is_air):
			p.flow_awakened = true
			sx["id"] = "bl_twogun"
			sx["spd"] = float(sx["spd"]) + 5.5
			sx["err"] = float(sx["err"]) * 0.48
			sx["aim_z"] = 1.25
			m.ball.dip = 0.7
			_major_special(m, p, "blTwoGunVolley", "TWO-GUN VOLLEY!", null, 4.0, "blTwoGunVolley")
			return true
		if p.tv("sp_bl_magnus") > 0.0 and dist >= 12.0 and dist <= 31.0 and not is_air:
			p.flow_awakened = true
			sx["id"] = "bl_magnus"
			sx["spd"] = float(sx["spd"]) + 8.5
			sx["err"] = float(sx["err"]) * 0.60
			sx["aim_z"] = 1.45
			sx["sp"] = foot_sign * MBall.spin_for_bulge(clampf(dist * 0.14, 1.8, 3.6), dist, float(sx["spd"]))
			_major_special(m, p, "blKaiserMagnus", "KAISER IMPACT MAGNUS!", null, 4.0, "blKaiserMagnus")
			return true
		if p.tv("sp_bl_bigbang") > 0.0 and dist >= 5.0 and dist <= 22.0 and is_air:
			p.flow_awakened = true
			sx["id"] = "bl_bigbang"
			sx["spd"] = float(sx["spd"]) + 8.0
			sx["err"] = float(sx["err"]) * 0.50
			sx["aim_z"] = 1.15
			sx["dip"] = 1.4
			_major_special(m, p, "blBigBangDrive", "BIG BANG DRIVE!", null, 4.0, "blBigBangDrive")
			return true
	# ── 2) Five-Stage Volley (Nagi Flow) ──
	if p.tv("sp_bl_five") > 0.0 and in_flow and is_air and dist >= 4.0 and dist <= 18.0 and can_use(m, p, "five", 28.0):
		sx["id"] = "bl_five"
		sx["spd"] = float(sx["spd"]) + 5.0
		sx["err"] = float(sx["err"]) * 0.58
		sx["aim_z"] = 1.1
		spend(m, p, "five", 70.0, 8.0)
		_major_special(m, p, "blFiveVolley", "FIVE-STAGE VOLLEY!", null, 8.0, "blFiveVolley")
		return true
	# ── 3) Dragon Drive (Shidou) ──
	if p.tv("sp_bl_dragon") > 0.0 and is_air and dist >= 4.0 and dist <= 18.0 and can_use(m, p, "dragon", 24.0):
		sx["id"] = "bl_dragon"
		sx["spd"] = float(sx["spd"]) + 6.0
		sx["err"] = float(sx["err"]) * 0.55
		sx["aim_z"] = 0.95
		sx["dip"] = 1.0
		spend(m, p, "dragon", 20.0, 4.0)
		_major_special(m, p, "blDragonDrive", "DRAGON DRIVE!", null, 10.0, "blDragonDrive")
		return true
	# ── 4) Kaiser Impact ──
	if p.tv("sp_bl_kaiser") > 0.0 and not is_air and dist >= 11.0 and dist <= 27.5 and can_use(m, p, "kaiser", 24.0):
		sx["id"] = "bl_kaiser"
		sx["spd"] = float(sx["spd"]) + 7.5
		sx["err"] = float(sx["err"]) * 0.72
		sx["aim_z"] = 0.55
		spend(m, p, "kaiser", 24.0, 4.0)
		_major_special(m, p, "blKaiserImpact", "KAISER IMPACT!", null, 10.0, "blKaiserImpact")
		return true
	# ── 5) Direct Shot (nghiêm ngặt: nhận chuyền đồng đội & sút ngay) ──
	var direct_copy := consume_copy(m, p, "blDirectShot")
	if (p.tv("sp_bl_direct") > 0.0 or direct_copy > 0.0) and not is_air and p.last_pass_from_mate and p.have_t <= 0.45 and dist >= 6.0 and dist <= 19.5 and (direct_copy > 0.0 or can_use(m, p, "direct", 20.0)):
		var eff := direct_copy if direct_copy > 0.0 else 1.0
		sx["id"] = "bl_direct"
		sx["spd"] = float(sx["spd"]) + 2.5 * eff
		sx["err"] = float(sx["err"]) * lerpf(1.0, 0.62, eff)
		sx["aim_z"] = 0.45
		if direct_copy <= 0.0:
			spend(m, p, "direct", 14.0, 2.0)
		_major_special(m, p, "blDirectShot", "DIRECT SHOT!", null, 10.0, "blDirectShot")
		return true
	# ── 6) Rational Finish (Noa) ──
	if p.tv("sp_bl_rational") > 0.0 and not is_air and dist >= 7.0 and dist <= 23.5 and can_use(m, p, "rational", 20.0):
		sx["id"] = "bl_rational"
		sx["spd"] = float(sx["spd"]) + 3.0
		sx["err"] = float(sx["err"]) * 0.68
		sx["aim_z"] = 0.50
		spend(m, p, "rational", 18.0, 2.0)
		_major_special(m, p, "blRationalFinish", "RATIONAL FINISH!", null, 10.0, "blRationalFinish")
		return true
	# ── 7) Destroyer Shot (Rin) ──
	if p.tv("sp_bl_destroyer") > 0.0 and not is_air and dist >= 13.0 and dist <= 29.0 and can_use(m, p, "destroyer", 22.0):
		var bonus := 0.85 if (in_flow or m.time - p.beat_t < 3.0) else 1.0
		sx["id"] = "bl_destroyer"
		sx["spd"] = float(sx["spd"]) + 4.5
		sx["err"] = float(sx["err"]) * 0.72 * bonus
		sx["aim_z"] = 1.2
		sx["sp"] = foot_sign * MBall.spin_for_bulge(clampf(dist * 0.11, 1.4, 2.8), dist, float(sx["spd"]))
		spend(m, p, "destroyer", 22.0, 4.0)
		_major_special(m, p, "blDestroyerShot", "DESTROYER SHOT!", null, 10.0, "blDestroyerShot")
		return true
	# ── 8) King's Shot (Barou) ──
	if p.tv("sp_bl_king") > 0.0 and not is_air and dist >= 9.0 and dist <= 26.5 and can_use(m, p, "king", 22.0):
		var pred := m.time < p.predator_until
		sx["id"] = "bl_king"
		sx["spd"] = float(sx["spd"]) + (7.2 if pred else 6.0)
		sx["err"] = float(sx["err"]) * (0.64 if pred else 0.76)
		sx["aim_z"] = 0.72
		p.predator_until = -99.0
		spend(m, p, "king", 22.0, 4.0)
		_major_special(m, p, "blKingsShot", "KING'S SHOT!", null, 10.0, "blKingsShot")
		return true
	# ── 9) Perfect Knuckle (Chris Prince) ──
	if p.tv("sp_bl_knuckle") > 0.0 and not is_air and dist >= 18.0 and dist <= 32.5 and can_use(m, p, "knuckle", 26.0):
		sx["id"] = "bl_knuckle"
		sx["spd"] = float(sx["spd"]) + 6.0
		sx["err"] = float(sx["err"]) * 0.86
		sx["aim_z"] = 1.55
		sx["knuckle"] = 1.45
		spend(m, p, "knuckle", 28.0, 5.0)
		_major_special(m, p, "blPerfectKnuckle", "PERFECT KNUCKLE!", null, 10.0, "blPerfectKnuckle")
		return true
	# ── 10) 44° Sniper (Chigiri) ──
	if p.tv("sp_bl_sniper") > 0.0 and not is_air and dist >= 15.0 and dist <= 24.0 and ft.y < -3.0 and can_use(m, p, "sniper", 22.0):
		sx["id"] = "bl_sniper"
		sx["spd"] = float(sx["spd"]) + 3.5
		sx["err"] = float(sx["err"]) * 0.58
		sx["aim_z"] = 1.1
		sx["sp"] = -MBall.spin_for_bulge(1.8, dist, float(sx["spd"]))
		spend(m, p, "sniper", 24.0, 3.0)
		_major_special(m, p, "blPantherSniper", "44° SNIPER!", null, 10.0, "blPantherSniper")
		return true
	# ── 11) Hero Cannon (Kunigami) ──
	var hero_copy := consume_copy(m, p, "blHeroCannon")
	if (p.tv("sp_bl_hero") > 0.0 or hero_copy > 0.0) and not is_air and dist >= 16.0 and dist <= 31.5 and (hero_copy > 0.0 or can_use(m, p, "hero", 26.0)):
		var eff := hero_copy if hero_copy > 0.0 else 1.0
		sx["id"] = "bl_hero"
		sx["spd"] = float(sx["spd"]) + 7.0 * eff
		sx["err"] = float(sx["err"]) * (1.02 if hero_copy <= 0.0 else 1.08)
		sx["aim_z"] = 0.85
		if hero_copy <= 0.0:
			spend(m, p, "hero", 24.0, 5.0)
		_major_special(m, p, "blHeroCannon", "HERO CANNON!", null, 10.0, "blHeroCannon")
		return true
	# ── 12) Gyro Shot (Yukimiya) ──
	var gyro_copy := consume_copy(m, p, "blGyroShot")
	if (p.tv("sp_bl_gyro") > 0.0 or gyro_copy > 0.0) and not is_air and dist >= 15.0 and dist <= 29.0 and (gyro_copy > 0.0 or can_use(m, p, "gyro", 24.0)):
		var eff := gyro_copy if gyro_copy > 0.0 else 1.0
		sx["id"] = "bl_gyro"
		sx["spd"] = float(sx["spd"]) + 3.0 * eff
		sx["err"] = float(sx["err"]) * lerpf(1.0, 0.78, eff)
		sx["aim_z"] = 2.05
		sx["dip"] = 1.15 * eff
		sx["sp"] = foot_sign * MBall.spin_for_bulge(1.5, dist, float(sx["spd"]))
		if gyro_copy <= 0.0:
			spend(m, p, "gyro", 25.0, 4.0)
		_major_special(m, p, "blGyroShot", "GYRO SHOT!", null, 10.0, "blGyroShot")
		return true
	return false

## ─── Nhóm II: Khống chế / Rê dắt / Tốc độ ──────────────────────────────────

static func control_mod(m: Match, p: MPlayer, pc: float, spd: float) -> float:
	if not active(m) or not p.ego_active:
		return pc
	var trap_copy := consume_copy(m, p, "blZeroTrap")
	if (p.tv("sp_bl_trap") > 0.0 or trap_copy > 0.0) and (spd > 13.0 or m.ball.z > 0.75) and (trap_copy > 0.0 or can_use(m, p, "trap", 20.0)):
		var eff := trap_copy if trap_copy > 0.0 else 1.0
		var gap := 0.995 - pc
		pc += gap * 0.70 * eff
		if trap_copy <= 0.0:
			spend(m, p, "trap", 10.0, 2.0)
		add_ego(m, p, 8.0, "trap")
		_weapon_fx(m, p, "blZeroTrap", "ZERO TRAP!", 6.0)
	return clampf(pc, 0.3, 0.995)

static func move_mod(m: Match, p: MPlayer, cap: float, acc: float) -> Vector2:
	if not active(m) or not p.ego_active:
		return Vector2(cap, acc)
	if m.time < p.ego_sprint_until:
		cap *= p.ego_sprint_mult
		acc *= p.ego_sprint_acc
	return Vector2(cap, acc)

static func dribble_mod(m: Match, o: MPlayer, c: MPlayer, res: Dictionary) -> void:
	if not active(m):
		return
	var pw := float(res["pw"])
	# Tấn công
	var mon_copy := consume_copy(m, c, "blMonsterDribble")
	if (c.tv("sp_bl_monster") > 0.0 or mon_copy > 0.0) and c.ego_active:
		var eff := mon_copy if mon_copy > 0.0 else 1.0
		pw -= 0.10 * eff
		if c.is_flow(m.time):
			pw -= 0.04
		if mon_copy <= 0.0 and can_use(m, c, "monster", 22.0):
			spend(m, c, "monster", 12.0, 3.0)
			_weapon_fx(m, c, "blMonsterDribble", "MONSTER DRIBBLE!", 6.0)
	if c.tv("sp_bl_ginga") > 0.0 and c.ego_active:
		pw -= 0.13
		if can_use(m, c, "ginga", 24.0):
			spend(m, c, "ginga", 14.0, 4.0)
			_weapon_fx(m, c, "blGingaFreedom", "GINGA FREEDOM!", 7.0)
	if c.tv("sp_bl_rinflow") > 0.0 and c.is_flow(m.time):
		pw -= 0.09
	if m.time < c.zombie_until:
		pw -= 0.10
	# Phòng ngự
	if o.tv("sp_bl_ace") > 0.0 and o.ace_target == c:
		pw += 0.10
	if o.tv("sp_bl_hunter") > 0.0 and (not c.turned or c.stamina < 60.0 or c.have_t > 1.2):
		pw += 0.08
		if can_use(m, o, "hunter", 18.0):
			spend(m, o, "hunter", 12.0, 1.5)
			_weapon_fx(m, o, "blWeaknessHunter", "WEAKNESS HUNTER!", 7.0)
	res["pw"] = pw

static func on_dribble_win(m: Match, c: MPlayer, o: MPlayer) -> void:
	if not active(m):
		return
	if c.ego_active:
		add_ego(m, c, 8.0, "dribble")
		if c.tv("sp_bl_ginga") > 0.0:
			c.vel = c.vel * 1.12
	check_clash(m, c, o, "dribble")

static func on_tackle_win(m: Match, o: MPlayer, c: MPlayer) -> void:
	if not active(m):
		return
	if o.ego_active:
		add_ego(m, o, 10.0, "tackle")
		if o.tv("sp_bl_zombie") > 0.0 and can_use(m, o, "zombie", 24.0):
			o.zombie_until = m.time + 3.0
			spend(m, o, "zombie", 18.0, 3.0)
			_weapon_fx(m, o, "blZombieDribble", "ZOMBIE DRIBBLE!", 8.0)
	if c.ego_active:
		add_ego(m, c, -6.0, "dispossessed", true)
	check_clash(m, o, c, "tackle")

## ─── Nhóm III: Kiến tạo / Chemical Reaction / Tactical Blueprint ───────────

static func pass_err(p: MPlayer, q: MPlayer, _kind := "") -> float:
	if p == null or q == null or not p.ego_active or not Cfg.BL_EGO:
		return 1.0
	var k := 1.0
	var cp := BlueLock.chem_pair(p, q)
	if Cfg.BL_CHEMISTRY and not cp.is_empty():
		k *= 0.80
	if p.has_ego_hook("sp_bl_reflex"):
		k *= 0.70
	if p.tv("sp_bl_magic") > 0.0 and q.character_id == "kaiser":
		k *= 0.68
	if p.tv("sp_bl_sae") > 0.0:
		k *= 0.58
	return k

static func pass_mult(p: MPlayer, q: MPlayer) -> float:
	if p == null or q == null or not p.ego_active or not Cfg.BL_EGO:
		return 1.0
	var k := 1.0
	if Cfg.BL_CHEMISTRY and not BlueLock.chem_pair(p, q).is_empty():
		k *= 1.15
	if p.tv("sp_bl_contra") > 0.0:
		k *= 1.12
	if p.tv("sp_bl_magic") > 0.0 and q.character_id == "kaiser":
		k *= 1.18
	if p.tv("sp_bl_sae") > 0.0:
		k *= 1.16
	return k

static func after_pass(m: Match, p: MPlayer, q: MPlayer, kind := "") -> void:
	if not active(m) or p == null or q == null or not p.ego_active:
		return
	var cp := BlueLock.chem_pair(p, q)
	if Cfg.BL_CHEMISTRY and not cp.is_empty() and p.pos.distance_to(q.pos) <= 28.0:
		var T: MTeam = m.teams[p.team]
		T.chem_a = p
		T.chem_b = q
		T.chem_name = String(cp["name"])
		T.chem_until = m.time + 4.5
		if m.ball.special == "":
			m.ball.special = "bl_planet" if String(cp["name"]) == "Planet Hotline" else "bl_chem"
		if _fx_ready(m, p, "chem_" + String(cp["name"]), 14.0):
			m.dbgc("bl_chem")
			if Cfg.BL_FX:
				m.fx.append({
					"kind": "ego_chem", "a": p, "b": q,
					"pos": (p.pos + q.pos) * 0.5, "team": p.team,
					"col": cp["col"], "text": String(cp["name"]),
					"life": 1.85, "age": 0.0,
				})
	elif p.tv("sp_bl_sae") > 0.0 and kind == "through":
		m.ball.special = "bl_sae"
		_weapon_fx(m, p, "blBeautifulDestruction", "BEAUTIFUL DESTRUCTION!", 8.0)
	elif p.tv("sp_bl_contra") > 0.0 and kind == "through":
		m.ball.special = "bl_contra"
		_weapon_fx(m, p, "blContrarianPass", "CONTRARIAN PASS!", 8.0)
	elif p.tv("sp_bl_magic") > 0.0 and q.character_id == "kaiser":
		m.ball.special = "bl_magic"
		_weapon_fx(m, p, "blMagicalPass", "MAGICAL PASS!", 8.0)
	else:
		var ref_copy := consume_copy(m, p, "blReflexPass")
		if (p.tv("sp_bl_reflex") > 0.0 or ref_copy > 0.0) and kind == "through":
			m.ball.special = "bl_reflex"
			_weapon_fx(m, p, "blReflexPass", "REFLEX PASS!", 8.0)

static func on_take_possession(m: Match, p: MPlayer, from_mate: bool) -> void:
	if not active(m):
		return
	p.last_pass_from_mate = from_mate
	if not p.ego_active:
		return
	if from_mate and m.ball.kicker != null:
		var cp := BlueLock.chem_pair(m.ball.kicker, p)
		if Cfg.BL_CHEMISTRY and not cp.is_empty():
			add_ego(m, p, 10.0, "chem", true)
			add_ego(m, m.ball.kicker, 8.0, "chem", true)
			p.decide_cd *= 0.78
		if p.tv("sp_bl_trap") > 0.0:
			p.decide_cd *= 0.72
	if Cfg.BL_METAVISION and p.tv("sp_bl_meta") > 0.0 and p.stamina >= 25.0:
		p.decide_cd *= 0.85

static func on_regain(m: Match, T: MTeam) -> void:
	if not active(m) or T.anime_series != "blue_lock":
		return
	for p: MPlayer in T.on_pitch():
		if p.tv("sp_bl_plan") > 0.0 and can_use(m, p, "blueprint", 30.0):
			T.blueprint_until = m.time + 6.0
			spend(m, p, "blueprint", 36.0, 4.0)
			_weapon_fx(m, p, "blTacticalBlueprint", "TACTICAL BLUEPRINT!", 10.0)
			break

static func on_intercept(m: Match, p: MPlayer) -> void:
	if not active(m) or p == null or not p.ego_active:
		return
	add_ego(m, p, 10.0, "intercept")

static func on_shot_on_target(m: Match, p: MPlayer) -> void:
	if not active(m) or p == null or not p.ego_active:
		return
	add_ego(m, p, 8.0, "shot_on")

static func on_goal(m: Match, scorer: MPlayer, assister: MPlayer) -> void:
	if not active(m):
		return
	if scorer != null and scorer.ego_active:
		add_ego(m, scorer, 22.0, "goal", true)
	if assister != null and assister.ego_active:
		add_ego(m, assister, 18.0, "assist", true)

static func predator_prep(m: Match, p: MPlayer, gdist: float, press: float) -> void:
	if not active(m) or not p.ego_active:
		return
	if p.tv("sp_bl_predator") > 0.0 and gdist >= 9.0 and gdist <= 26.0 and press < 0.45 and can_use(m, p, "predator", 20.0):
		p.predator_until = m.time + 2.2
		spend(m, p, "predator", 16.0, 1.0)
		_weapon_fx(m, p, "blPredatorEye", "PREDATOR EYE", 8.0)

## ─── Nhóm IV: Phòng ngự ────────────────────────────────────────────────────

static func intercept_reach(p: MPlayer) -> float:
	if p == null or not p.ego_active or not Cfg.BL_EGO:
		return 0.0
	return 0.30 if p.tv("sp_bl_defmeta") > 0.0 else 0.0

static func block_reach(p: MPlayer) -> float:
	if p == null or not p.ego_active or not Cfg.BL_EGO:
		return 0.0
	if p.has_ego_hook("sp_bl_serpent"):
		return 0.30
	return 0.0

static func block_mod(m: Match, q: MPlayer, pb: float) -> float:
	if not active(m) or not q.ego_active:
		return pb
	var serp_copy := consume_copy(m, q, "blSerpentBlock")
	if (q.tv("sp_bl_serpent") > 0.0 or serp_copy > 0.0) and (serp_copy > 0.0 or can_use(m, q, "serpent", 20.0)):
		var eff := serp_copy if serp_copy > 0.0 else 1.0
		pb += 0.12 * eff
		if serp_copy <= 0.0:
			spend(m, q, "serpent", 18.0, 3.0)
		_weapon_fx(m, q, "blSerpentBlock", "SERPENT BLOCK!", 8.0)
	return pb

static func on_block(m: Match, q: MPlayer) -> void:
	if not active(m) or q == null or not q.ego_active:
		return
	add_ego(m, q, 12.0, "block", true)
	if m.ball.kicker != null:
		check_clash(m, q, m.ball.kicker, "block")

static func aerial_bonus(m: Match, p: MPlayer) -> float:
	if not active(m) or p == null or not p.ego_active:
		return 0.0
	if p.tv("sp_bl_aerial") > 0.0 and can_use(m, p, "aerial", 20.0):
		spend(m, p, "aerial", 12.0, 2.0)
		_weapon_fx(m, p, "blAerialDominance", "GLAM AERIAL!", 7.0)
		return 6.0
	return 0.0

## ─── Nhóm V: Thủ môn (Gagamaru) ─────────────────────────────────────────────

static func gk_mod(m: Match, gk: MPlayer) -> Vector2:
	if not active(m) or gk == null or not gk.ego_active:
		return Vector2.ZERO
	var d_save := 0.0
	var d_catch := 0.0
	# Last Instinct trong Flow (không cộng cùng Wild Reflex)
	if gk.tv("sp_bl_instinct") > 0.0 and gk.is_flow(m.time) and not gk.flow_awakened and m.ball.shot_dist <= 16.0:
		gk.flow_awakened = true
		d_save += 0.18
		d_catch -= 0.06
		_weapon_fx(m, gk, "blLastInstinct", "LAST INSTINCT!", 6.0)
	elif gk.tv("sp_bl_wild") > 0.0 and m.ball.shot_dist <= 12.5 and can_use(m, gk, "wild", 22.0):
		d_save += 0.14
		d_catch -= 0.08
		spend(m, gk, "wild", 15.0, 3.0)
		_weapon_fx(m, gk, "blWildReflex", "WILD REFLEX!", 7.0)
	elif gk.tv("sp_bl_scorpion") > 0.0 and m.ball.special != "" and can_use(m, gk, "scorpion", 25.0):
		d_save += 0.11
		d_catch -= 0.12
		spend(m, gk, "scorpion", 28.0, 5.0)
		_weapon_fx(m, gk, "blScorpionSave", "SCORPION SAVE!", 8.0)
	# Predator Eye của người sút làm GK đọc bóng chậm nhẹ
	if m.ball.kicker != null and m.time < m.ball.kicker.predator_until:
		d_save -= 0.06
	return Vector2(d_save, d_catch)

static func on_save(m: Match, gk: MPlayer) -> void:
	if not active(m) or gk == null:
		return
	if gk.ego_active:
		add_ego(m, gk, 16.0, "save", true)
	if m.ball.kicker != null:
		check_clash(m, gk, m.ball.kicker, "save")

## ─── Brain AI Helpers (Planet Hotline, Shadow Step, Ace Eater, Metavision) ─

static func support_override(m: Match, T: MTeam, carrier: MPlayer) -> void:
	if not active(m) or T.anime_series != "blue_lock" or carrier == null:
		return
	# Planet Hotline: Kurona bám quanh quỹ đạo 6–13 m của Isagi
	if BlueLock.char_key(carrier) == "isagi":
		for p: MPlayer in T.on_pitch():
			if p == carrier or p.is_gk or p.tv("sp_bl_planet") <= 0.0:
				continue
			var d := p.pos.distance_to(carrier.pos)
			if d <= 26.0:
				var fwd := (m.goal_pos(T.idx) - carrier.pos).normalized()
				var side := 1.0 if p.pos.y >= carrier.pos.y else -1.0
				var tgt := carrier.pos + fwd * 7.5 + fwd.orthogonal() * side * 4.5
				tgt.x = clampf(tgt.x, 4.0, Cfg.L - 4.0)
				tgt.y = clampf(tgt.y, 4.0, Cfg.W - 4.0)
				p.shape_target = tgt
				p.shape_urg = 0.88
				p.shape_tag = "Planet Hotline"
	# Tactical Blueprint: 6s hỗ trợ chuyển trạng thái
	if m.time < T.blueprint_until:
		var n := 0
		for p: MPlayer in T.on_pitch():
			if p == carrier or p.is_gk:
				continue
			if p.pos.distance_to(carrier.pos) < 30.0 and n < 3:
				p.shape_urg = maxf(p.shape_urg, 0.86)
				p.shape_tag = "Blueprint"
				n += 1

static func runs_override(m: Match, T: MTeam, carrier: MPlayer) -> void:
	if not active(m) or T.anime_series != "blue_lock" or carrier == null:
		return
	for p: MPlayer in T.on_pitch():
		if p == carrier or p.is_gk or p.mode == MPlayer.RUN:
			continue
		# Metavision: chạy thẳng vào điểm meta_target nếu đủ thể lực
		if Cfg.BL_METAVISION and p.tv("sp_bl_meta") > 0.0 and m.time < p.meta_fx_until and p.meta_target != Vector2.ZERO and m.tf(T.idx, p.meta_target).x > m.tf(T.idx, p.pos).x + 2.0:
			p.mode = MPlayer.RUN
			p.target = p.meta_target
			p.run_spot = p.meta_target
			p.run_t = 1.4
			p.urg = 0.92
			p.shape_tag = "Metavision"
		elif p.tv("sp_bl_shadow") > 0.0 and can_use(m, p, "shadow", 28.0) and m.tf(T.idx, p.pos).x > 46.0:
			var off := m.offside_line_f(T.idx)
			var blind_y := clampf(m.tf(T.idx, p.pos).y + (6.0 if p.pos.y < Cfg.CY else -6.0), -26.0, 26.0)
			var spot := m.wf(T.idx, clampf(off - 0.8, 52.0, Cfg.L - 6.0), blind_y)
			p.mode = MPlayer.RUN
			p.target = spot
			p.run_spot = spot
			p.run_t = 1.6
			p.urg = 0.94
			p.shape_tag = "Shadow Step"
			spend(m, p, "shadow", 14.0, 2.0)

static func apply_ace_mark(m: Match, T: MTeam) -> void:
	if not active(m) or T.anime_series != "blue_lock":
		return
	for p: MPlayer in T.on_pitch():
		if p.tv("sp_bl_ace") <= 0.0 or p.ace_target == null or not p.ace_target.on:
			continue
		if p.ace_target.team == T.idx:
			continue
		T.man_marks[p] = p.ace_target
		p.mark_on = p.ace_target
		p.mark_kind = "Kèm người"
