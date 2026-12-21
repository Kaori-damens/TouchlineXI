class_name PlayerID
extends RefCounted

## Silent Player ID: 5 Archetype DNA siêu sao chạy bằng vật lý thật & ưu tiên quyết định.
## Im lặng hoàn toàn trên sân: không banner, không popup chữ, không chớp màn hình, không slow-mo.

static func enabled(m: Match) -> bool:
	return Cfg.PLAYER_ID and m.flair_enabled

static func has_tag(p: MPlayer, tag: String) -> bool:
	return p != null and p.pid_tags.has(tag)

static func clear(p: MPlayer) -> void:
	if p != null and not p.pid_state.is_empty():
		p.pid_state.clear()

static func _has_any(n: String, needles: Array) -> bool:
	for s in needles:
		if n.contains(String(s)):
			return true
	return false

static func _add_tag(tags: Array, tag: String) -> void:
	if not tags.has(tag):
		tags.append(tag)

static func assign_tags(p: MPlayer) -> Array:
	if p == null or p.is_gk:
		return []
	var tags: Array = []
	var n := p.name.to_lower()
	# Tầng 1: Bảng biểu tượng huyền thoại (phân biệt Ronaldo R9 vs Cristiano Ronaldo)
	if _has_any(n, ["bale", "henry", "mbappe", "mbappé", "vinicius", "vinícius", "roberto carlos", "davies"]):
		_add_tag(tags, "touchline_turbo")
	if (n.contains("ronaldo") and not n.contains("cristiano")) or _has_any(n, ["kaka", "kaká", "mbappe", "mbappé", "henry", "cristiano ronaldo"]):
		_add_tag(tags, "phenomeno_burst")
	if _has_any(n, ["ronaldinho", "neymar", "garrincha", "maradona", "vinicius", "vinícius", "denilson"]):
		_add_tag(tags, "joga_bonito")
	if _has_any(n, ["robben", "messi", "salah", "saka", "yamal", "mahrez", "ribery", "ribéry", "cristiano ronaldo"]):
		_add_tag(tags, "cut_inside")
	if _has_any(n, ["messi", "cruyff", "zidane", "iniesta", "maradona", "modric", "modrić", "pedri", "bergkamp"]):
		_add_tag(tags, "la_pausa")

	# Tầng 2: Fallback tự nhiên theo chỉ số gốc + trait/playstyle
	var spd := float(p.base.get("spd", 0.0))
	var acc := float(p.base.get("acc", 0.0))
	var dri := float(p.base.get("dri", 0.0))
	var tpo := float(p.base.get("tpo", 0.0))
	var bal := float(p.base.get("bal", 0.0))
	var bct := float(p.base.get("bct", 0.0))
	var cur := float(p.base.get("cur", 0.0))
	var fin := float(p.base.get("fin", 0.0))

	if spd >= 90.0 and acc >= 88.0 and dri >= 82.0 and (p.has_trait("speedingBullet") or p.has_trait("mazingRun") or ["Prolific Winger", "Roaming Flank", "Offensive Wingback"].has(p.ps)):
		_add_tag(tags, "touchline_turbo")
	if spd >= 89.0 and acc >= 90.0 and dri >= 88.0 and (p.has_trait("stepOnSkillControl") or p.has_trait("scissorsFeint") or p.has_trait("doubleTouch")):
		_add_tag(tags, "phenomeno_burst")
	if dri >= 90.0 and tpo >= 88.0 and bal >= 86.0 and (p.has_trait("trickster") or p.has_trait("flipFlap") or p.has_trait("sombrero") or p.has_trait("marseilleTurn")):
		_add_tag(tags, "joga_bonito")
	if cur >= 86.0 and fin >= 82.0 and dri >= 85.0 and (p.has_trait("outsideCurler") or p.has_trait("longRangeShooting") or p.has_trait("cutBehindTurn")):
		_add_tag(tags, "cut_inside")
	if tpo >= 90.0 and bct >= 90.0 and dri >= 88.0 and bal >= 86.0:
		_add_tag(tags, "la_pausa")

	return tags

static func try_start(m: Match, p: MPlayer) -> bool:
	if not enabled(m) or p.pid_tags.is_empty() or not p.pid_state.is_empty() or not p.flair.is_empty():
		return false
	if m.time < p.pid_cd or p.stamina < 30.0 or p.gk_hands or m.ball.owner != p:
		return false
	var me := m.tf(p.team, p.pos)
	var gdir := (m.goal_pos(p.team) - p.pos).normalized()
	var att_x := float((m.teams[p.team] as MTeam).dir)
	var opps := (m.teams[1 - p.team] as MTeam).on_pitch()

	# A. touchline_turbo: đẩy bóng dài vòng ra mép ngoài biên rồi bứt tốc thu lại
	if (m.gameplay_version < 4 or p.vel.x * att_x > 1.0) and has_tag(p, "touchline_turbo") and p.stamina >= 35.0 and me.x >= 28.0 and me.x <= 86.0 and (p.pos.y <= 11.5 or p.pos.y >= Cfg.W - 11.5):
		var edge_side := -1.0 if p.pos.y <= 11.5 else 1.0
		var def_o: MPlayer = null
		var best_d := 99.0
		for o: MPlayer in opps:
			if o.is_gk or o.ground_t > 0.0:
				continue
			var dd := o.pos.distance_to(p.pos)
			if dd >= 1.2 and dd <= 6.5:
				var dx_att := att_x * (o.pos.x - p.pos.x)
				var inside_ok := (o.pos.y > p.pos.y - 1.5) if edge_side < 0.0 else (o.pos.y < p.pos.y + 1.5)
				if dx_att >= -1.2 and inside_ok and dd < best_d:
					best_d = dd
					def_o = o
		if def_o != null:
			var lane_y := 1.2 if edge_side < 0.0 else Cfg.W - 1.2
			var lane_blocked := false
			for o2: MPlayer in opps:
				if o2 == def_o or o2.is_gk or o2.ground_t > 0.0:
					continue
				var dx2 := att_x * (o2.pos.x - p.pos.x)
				if dx2 >= 6.5 and dx2 <= 16.5 and absf(o2.pos.y - lane_y) <= 3.0:
					lane_blocked = true
					break
			if not lane_blocked and m.rng.randf() < 0.48:
				var dur := m.rng.randf_range(1.25, 1.55)
				p.pid_state = {
					"kind": "touchline_turbo",
					"start": m.time,
					"dur": dur,
					"edge_side": edge_side,
					"att_x": att_x,
					"start_y": p.pos.y,
					"out_y": -1.15 if edge_side < 0.0 else Cfg.W + 1.15,
					"in_y": 2.6 if edge_side < 0.0 else Cfg.W - 2.6,
					"ball_y": 0.80 if edge_side < 0.0 else Cfg.W - 0.80,
					"def_id": def_o.id,
				}
				if def_o.e("daw") < 88.0:
					def_o.wait = maxf(def_o.wait, clampf(0.24 - (def_o.e("daw") - 72.0) * 0.006, 0.06, 0.24))
				p.pid_cd = m.time + 13.0
				p.turned = true
				p.decide_cd = dur
				m.dbgc("pid_touchline_turbo")
				return true

	# B. phenomeno_burst: nhứ chậm 1 nhịp → nổ ga cắt xẻ qua khe
	if has_tag(p, "phenomeno_burst") and p.stamina >= 32.0 and me.x >= 46.0 and me.x <= 93.0 and absf(me.y) <= 23.0:
		var def_b: MPlayer = null
		var bd_b := 99.0
		for o: MPlayer in opps:
			if o.is_gk or o.ground_t > 0.0:
				continue
			var dd := o.pos.distance_to(p.pos)
			if dd >= 1.4 and dd <= 5.2 and gdir.dot((o.pos - p.pos).normalized()) > 0.35 and dd < bd_b:
				bd_b = dd
				def_b = o
		if def_b != null:
			var left_n := 0
			var right_n := 0
			for o2: MPlayer in opps:
				if o2.pos.distance_to(p.pos) <= 8.0:
					var side_v := gdir.cross(o2.pos - p.pos)
					if side_v > 0.0:
						left_n += 1
					else:
						right_n += 1
			var cut_side := -1.0 if left_n > right_n else (1.0 if right_n > left_n else (1.0 if gdir.cross(def_b.pos - p.pos) <= 0.0 else -1.0))
			if m.rng.randf() < 0.40:
				var dur_b := m.rng.randf_range(0.95, 1.15)
				p.pid_state = {
					"kind": "phenomeno_burst",
					"start": m.time,
					"dur": dur_b,
					"base_dir": gdir,
					"cut_side": cut_side,
					"def_id": def_b.id,
					"snapped": false,
				}
				p.pid_cd = m.time + 11.0
				p.turned = true
				p.decide_cd = dur_b
				m.dbgc("pid_phenomeno_burst")
				return true

	# C. joga_bonito: nhảy múa lắc hông đảo trụ cự ly hẹp
	if has_tag(p, "joga_bonito") and me.x >= 44.0 and me.x <= 94.0:
		var nd := m.nearest_opp_dist(p.team, p.pos)
		if nd >= 1.2 and nd <= 4.6 and m.rng.randf() < 0.42:
			var dur_j := m.rng.randf_range(1.15, 1.45)
			var jside := 1.0 if m.rng.randf() < 0.5 else -1.0
			p.pid_state = {
				"kind": "joga_bonito",
				"start": m.time,
				"dur": dur_j,
				"base_dir": gdir,
				"side": jside,
				"last_flip": 0,
			}
			p.pid_cd = m.time + 10.0
			p.turned = true
			p.decide_cd = dur_j
			m.dbgc("pid_joga_bonito")
			return true

	return false

static func player_step(m: Match, p: MPlayer, dt: float) -> bool:
	if p.pid_state.is_empty():
		return false
	if not enabled(m) or m.ball.owner != p or m.phase != Match.PLAY or p.ground_t > 0.0 or p.stun > 0.5 or p.gk_hands:
		clear(p)
		return false
	var kind := String(p.pid_state.get("kind", ""))
	var dur := maxf(0.05, float(p.pid_state.get("dur", 1.0)))
	var u := (m.time - float(p.pid_state.get("start", m.time))) / dur
	if u >= 1.0:
		if kind == "joga_bonito":
			p.pid_dance_until = m.time + 1.8
		clear(p)
		p.decide_cd = 0.0
		return false

	if kind == "touchline_turbo":
		if m.tf(p.team, p.pos).x > 98.0:
			clear(p)
			p.decide_cd = 0.0
			return false
		var def_id := String(p.pid_state.get("def_id", ""))
		p.target = _turbo_target(p.pid_state, p.pos, u)
		p.urg = 1.0
		p.stamina = maxf(0.0, p.stamina - 1.8 * dt)
		# Hậu vệ bọc lót phía trước cắt được bóng đẩy dài thật
		if u > 0.25:
			for q: MPlayer in (m.teams[1 - p.team] as MTeam).on_pitch():
				if q.id != def_id and not q.is_gk and q.ground_t <= 0.0 and q.stun <= 0.4 and q.pos.distance_to(m.ball.pos) < 1.25:
					clear(p)
					m.ball.owner = null
					m._take_possession(q)
					m.dbgc("pid_turbo_cut")
					return false

	elif kind == "phenomeno_burst":
		var base_dir: Vector2 = p.pid_state["base_dir"]
		var cut_side := float(p.pid_state["cut_side"])
		var fake_dir := base_dir.rotated(-cut_side * 0.55)
		if u < 0.24:
			p.target = Vector2(clampf(p.pos.x + fake_dir.x * 2.5, 2.0, Cfg.L - 2.0), clampf(p.pos.y + fake_dir.y * 2.5, 2.0, Cfg.W - 2.0))
			p.urg = 0.45
		else:
			if not bool(p.pid_state.get("snapped", false)):
				p.pid_state["snapped"] = true
				for q: MPlayer in (m.teams[1 - p.team] as MTeam).on_pitch():
					if not q.is_gk and q.ground_t <= 0.0 and q.pos.distance_to(p.pos) < 3.6 and base_dir.dot((q.pos - p.pos).normalized()) > 0.15:
						q.wait = maxf(q.wait, clampf(0.26 - (q.e("daw") - 74.0) * 0.005, 0.08, 0.26))
						q.vel += fake_dir * 1.4
			var burst_dir := base_dir.rotated(cut_side * 0.42)
			p.target = Vector2(clampf(p.pos.x + burst_dir.x * 7.0, 2.0, Cfg.L - 2.0), clampf(p.pos.y + burst_dir.y * 7.0, 2.0, Cfg.W - 2.0))
			p.urg = 1.0
			p.stamina = maxf(0.0, p.stamina - 1.5 * dt)

	elif kind == "joga_bonito":
		var base_dir_j: Vector2 = p.pid_state["base_dir"]
		var side_j := float(p.pid_state["side"])
		var phase := u * TAU * 1.75
		var sway := sin(phase) * side_j
		var dance_dir := base_dir_j.rotated(sway * 0.78)
		p.target = Vector2(clampf(p.pos.x + dance_dir.x * 4.5, 2.0, Cfg.L - 2.0), clampf(p.pos.y + dance_dir.y * 4.5, 2.0, Cfg.W - 2.0))
		p.urg = 0.82
		p.stamina = maxf(0.0, p.stamina - 1.2 * dt)
		var flip_sign := 1 if cos(phase) >= 0.0 else -1
		var prev_flip := int(p.pid_state.get("last_flip", 0))
		if prev_flip != 0 and flip_sign != prev_flip:
			var lat_n := dance_dir.rotated(PI * 0.5) * float(flip_sign)
			for q: MPlayer in (m.teams[1 - p.team] as MTeam).on_pitch():
				if not q.is_gk and q.ground_t <= 0.0 and q.pos.distance_to(p.pos) <= 3.0:
					var drift := clampf(1.3 - (q.e("daw") - 68.0) * 0.025, 0.35, 1.3)
					q.vel += lat_n * drift
		p.pid_state["last_flip"] = flip_sign

	p.have_t += dt
	p.mode = MPlayer.CARRY
	return true

static func move_mod(m: Match, p: MPlayer, cap: float, acc: float) -> Vector2:
	if not enabled(m):
		return Vector2(cap, acc)
	if not p.pid_state.is_empty():
		var kind := String(p.pid_state.get("kind", ""))
		var dur := maxf(0.05, float(p.pid_state.get("dur", 1.0)))
		var u := (m.time - float(p.pid_state.get("start", m.time))) / dur
		if kind == "touchline_turbo":
			return Vector2(p.vmax * 1.07, acc * 1.35)
		if kind == "phenomeno_burst":
			if u < 0.24:
				return Vector2(p.dribble_speed() * 0.52, acc * 1.35)
			return Vector2(p.vmax * 1.05, acc * 1.55)
		if kind == "joga_bonito":
			return Vector2(p.dribble_speed() * 0.96, acc * 1.65)
	elif has_tag(p, "la_pausa") and m.nearest_opp_dist(p.team, p.pos) < 3.6:
		return Vector2(cap, acc * 1.38)
	return Vector2(cap, acc)

# Dự đoán điểm gặp một lần lúc đẩy bóng. Nếu va chạm làm chậm người
# chạy, bóng vẫn đi tiếp theo quỹ đạo ban đầu, không tự quay lại.
static func _turbo_target(state: Dictionary, pos: Vector2, u: float) -> Vector2:
	var base_y := lerpf(float(state.start_y), float(state.in_y), u)
	var arc_y := lerpf(base_y, float(state.out_y), sin(PI * clampf(u, 0.0, 1.0)))
	return Vector2(clampf(pos.x + float(state.att_x) * 6.5, 2.0, Cfg.L - 3.0), clampf(arc_y, -1.3, Cfg.W + 1.3))

static func _turbo_roll(m: Match, p: MPlayer, u: float, dur: float, dt: float) -> void:
	var state := p.pid_state
	var b := m.ball
	if not state.has("launched"):
		state.launched = true
		var run := p.pos
		var velocity := p.vel
		var remaining := maxi(1, ceili((1.0 - u) * dur / dt))
		for step in range(1, remaining):
			var target := _turbo_target(state, run, u + step * dt / dur)
			var desired := run.direction_to(target) * p.vmax * 1.07
			velocity = velocity.move_toward(desired, p.accel * 1.35 * dt)
			run += velocity * dt
		var end := Vector2(run.x + float(state.att_x) * 0.56, clampf(run.y, 0.65, Cfg.W - 0.65))
		var dist := b.pos.distance_to(end)
		b.vel = b.pos.direction_to(end) * MBall.ground_v0_for(dist, remaining * dt)
	b.integrate(dt)
	b.pos = b.pos.clamp(Vector2(0.35, 0.35), Vector2(Cfg.L - 0.35, Cfg.W - 0.35))

# Vào động tác đảo chân từ đúng vị trí bóng đang lăn, tránh giật về
# điểm bắt đầu cố định của clip khi vừa đẩy bóng xong.
static func _cut_touch(m: Match, p: MPlayer, dt: float, target: Vector2) -> void:
	if m.gameplay_version < 4:
		m.ball.pos = target
		m.ball.vel = p.vel
		return
	var step := (target - m.ball.pos).limit_length((p.vel.length() + 5.0) * dt)
	if p.vel.length_squared() > 1.0:
		var forward := p.vel.normalized()
		step -= forward * minf(0.0, step.dot(forward))
	var before := m.ball.pos
	m.ball.pos = (before + step).clamp(Vector2(0.35, 0.35), Vector2(Cfg.L - 0.35, Cfg.W - 0.35))
	m.ball.vel = (m.ball.pos - before) / dt

static func owned_ball(m: Match, p: MPlayer, dt: float) -> bool:
	if not enabled(m):
		return false
	if not p.pid_state.is_empty():
		var kind := String(p.pid_state.get("kind", ""))
		var dur := maxf(0.05, float(p.pid_state.get("dur", 1.0)))
		var u := clampf((m.time - float(p.pid_state.get("start", m.time))) / dur, 0.0, 1.0)
		if kind == "touchline_turbo":
			if m.gameplay_version >= 4:
				_turbo_roll(m, p, u, dur, dt)
				return true
			var att_x := float(p.pid_state["att_x"])
			var ball_y := float(p.pid_state["ball_y"])
			var lead := 0.7 + 2.7 * sin(PI * clampf(u / 0.85, 0.0, 1.0))
			var bx := clampf(p.pos.x + att_x * lead, 0.5, Cfg.L - 0.5)
			var by := clampf(lerpf(p.pos.y, ball_y, clampf(sin(PI * u) * 1.4, 0.0, 1.0)), 0.55, Cfg.W - 0.55)
			m.ball.pos = Vector2(bx, by)
			m.ball.vel = p.vel
			return true
		if kind == "phenomeno_burst":
			var base_dir: Vector2 = p.pid_state["base_dir"]
			var cut_side := float(p.pid_state["cut_side"])
			var off_v: Vector2
			if u < 0.24:
				off_v = base_dir.rotated(-cut_side * 0.55) * 0.55
			else:
				var push := 0.75 + 0.55 * sin(PI * clampf((u - 0.24) / 0.76, 0.0, 1.0))
				off_v = base_dir.rotated(cut_side * 0.42) * push
			_cut_touch(m, p, dt, (p.pos + off_v).clamp(Vector2(0.35, 0.35), Vector2(Cfg.L - 0.35, Cfg.W - 0.35)))
			return true
		if kind == "joga_bonito":
			var base_dir_j: Vector2 = p.pid_state["base_dir"]
			var side_j := float(p.pid_state["side"])
			var lat := base_dir_j.rotated(PI * 0.5) * sin(u * TAU * 2.2) * side_j * 0.52
			var bp := p.pos + p.face * 0.52 + lat
			_cut_touch(m, p, dt, bp.clamp(Vector2(0.35, 0.35), Vector2(Cfg.L - 0.35, Cfg.W - 0.35)))
			return true
	elif has_tag(p, "la_pausa") and m.nearest_opp_dist(p.team, p.pos) < 3.6:
		if m.gameplay_version >= 4:
			return false
		m.ball.touch_off = lerpf(m.ball.touch_off, 0.42, 0.45)
		m.ball.touch_v = 0.0
		m.ball.pos = Vector2(clampf(p.pos.x + p.face.x * m.ball.touch_off, 0.35, Cfg.L - 0.35), clampf(p.pos.y + p.face.y * m.ball.touch_off, 0.35, Cfg.W - 0.35))
		m.ball.vel = p.vel
		return true
	return false

static func carry_bias(m: Match, p: MPlayer, dirv: Vector2, me: Vector2) -> float:
	if not enabled(m) or not has_tag(p, "cut_inside") or me.x < 56.0 or me.x > 94.0:
		return 1.0
	var foot := String(p.d.get("foot", "R"))
	var inv_wing := (foot == "L" and me.y > 9.0) or (foot == "R" and me.y < -9.0)
	if not inv_wing:
		return 1.0
	var in_dir := (m.wf(p.team, minf(me.x + 12.0, 90.0), 0.0) - p.pos).normalized()
	if dirv.dot(in_dir) > 0.65:
		m.dbgc("pid_cut_inside_carry")
		return 1.24
	return 1.0

static func post_dance_pass_mult(m: Match, p: MPlayer) -> float:
	if enabled(m) and m.time <= p.pid_dance_until:
		return 1.15
	return 1.0

static func shot_curl_bonus(m: Match, p: MPlayer, dist: float) -> float:
	if not enabled(m) or not has_tag(p, "cut_inside") or dist < 13.5 or dist > 25.0:
		return 0.0
	var foot := String(p.d.get("foot", "R"))
	var me := m.tf(p.team, p.pos)
	if (foot == "L" and me.y >= -2.0) or (foot == "R" and me.y <= 2.0):
		m.dbgc("pid_cut_inside_curl")
		return 0.32
	return 0.0

static func tackle_mod(m: Match, o: MPlayer, c: MPlayer, ctx: String) -> Dictionary:
	var res := {"pw_delta": 0.0, "chain_mult": 1.0, "beat_stun": 0.8}
	if not enabled(m):
		return res
	if not c.pid_state.is_empty():
		var kind := String(c.pid_state.get("kind", ""))
		var dur := maxf(0.05, float(c.pid_state.get("dur", 1.0)))
		var u := (m.time - float(c.pid_state.get("start", m.time))) / dur
		if kind == "phenomeno_burst" and u >= 0.24:
			res["pw_delta"] = -0.14
			res["beat_stun"] = 1.05
		elif kind == "joga_bonito":
			res["pw_delta"] = -0.12
			res["beat_stun"] = 1.05
		elif kind == "touchline_turbo":
			var def_id := String(c.pid_state.get("def_id", ""))
			res["pw_delta"] = -0.16 if o.id == def_id else -0.10
			res["beat_stun"] = 1.00
	if has_tag(c, "la_pausa") and (ctx == "close" or ctx == "turn"):
		res["pw_delta"] = float(res["pw_delta"]) - 0.08
		res["chain_mult"] = 0.60
		m.dbgc("pid_la_pausa_evade")
	return res
