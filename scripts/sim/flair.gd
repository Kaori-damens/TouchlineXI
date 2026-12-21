class_name Flair
extends RefCounted

## Skill thường: trạng thái chỉ ở mô phỏng; view không quyết định kết quả.
const LABELS := {"sombrero": "SOMBRERO", "nutmeg": "NUTMEG", "doubleTouch": "DOUBLE TOUCH", "flipFlap": "FLIP FLAP",
	"marseilleTurn": "MARSEILLE TURN", "cutBehindTurn": "CUT & TURN", "crossOverTurn": "CROSSOVER", "scissorsFeint": "SCISSORS FEINT",
	"scotchMove": "FAKE SHOT", "heel": "BACKHEEL", "chest": "CHEST TRAP", "outside": "OUTSIDE TOUCH",
	"volley": "VOLLEY", "bicycle": "BICYCLE KICK", "loft_curve": "CURVED LOFT", "trivela_pass": "TRIVELA PASS",
	"no_look": "NO-LOOK PASS", "goal_line_clear": "GOAL-LINE CLEARANCE", "slide_keep": "CLEAN SLIDE", "chip": "CHIP SHOT"}
const DRIBBLES := ["doubleTouch", "flipFlap", "marseilleTurn", "cutBehindTurn", "crossOverTurn", "scissorsFeint", "scotchMove", "heel"]

static func enabled(m: Match) -> bool:
	return Cfg.FLAIR and m.flair_enabled

static func can_signature(m: Match, p: MPlayer) -> bool:
	return enabled(m) and m.time >= m.flair_sig_cd_until and m.time >= p.flair_cd_until

static func beats_defender(m: Match, team: int, a: Vector2, b: Vector2) -> bool:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 9.0:
		return false
	for q: MPlayer in m.teams[1 - team].on_pitch():
		if q.is_gk:
			continue
		var u := (q.pos - a).dot(ab) / len_sq
		if u > 0.15 and u < 0.85:
			var proj := a + ab * u
			if q.pos.distance_to(proj) <= 4.5:
				return true
	return false

static func progress(m: Match, p: MPlayer) -> float:
	return clampf((m.time - float(p.flair.get("start", m.time))) / maxf(0.01, float(p.flair.get("duration", 1.0))), 0.0, 1.0)

static func begin(m: Match, p: MPlayer, kind: String, duration: float, dir: Vector2, controlled := false) -> void:
	p.flair = {"kind": kind, "start": m.time, "duration": duration, "dir": dir.normalized(), "controlled": controlled,
		"exit": p.pos + dir.normalized() * 4.0, "side": 1.0 if posmod(p.num + m.tick, 2) == 0 else -1.0}

static func announce(m: Match, p: MPlayer, kind: String, detail := "", metric := "", signature := false) -> void:
	var label := String(LABELS.get(kind, kind))
	if signature:
		m.flair_sig_cd_until = m.time + Cfg.FLAIR_SIG_CD
		p.flair_cd_until = m.time + Cfg.FLAIR_PLAYER_CD
	m.fx.append({"kind": "flair", "text": label, "p": p, "pos": p.pos, "team": p.team, "life": 2.3 if signature else 1.4, "age": 0.0, "sid": kind, "sig": signature, "metric": metric, "detail": detail})
	m._ev("skill", p.team, "%s — %s%s" % [p.short, label, ": " + detail if detail != "" else ""], p)
	m.events[-1]["skill_id"] = kind
	m.events[-1]["sig"] = signature
	m.dbgc("flair_" + kind)
	if signature:
		m.dbgc("flair_sig_" + kind)

static func defensive_signature(m: Match, p: MPlayer, kind: String, detail := "", metric := "", force := false) -> bool:
	if not enabled(m) or (not force and not can_signature(m, p)):
		return false
	announce(m, p, kind, detail, metric, true)
	return true

## Chọn chiêu theo trait và góc áp sát. Chỉ kích hoạt ở pha đột phá giá trị cao với tần suất hiếm.
static func after_takeon(m: Match, p: MPlayer, defender: MPlayer, ctx: String, traits: Array) -> void:
	if not can_signature(m, p) or not p.flair.is_empty() or not p.pid_state.is_empty() or p.is_gk or m.ball.owner != p:
		return
	if traits.is_empty() or p.pos.distance_to(defender.pos) > 3.0:
		return
	var kind := String(traits[m.rng.randi() % traits.size()])
	if kind == "hellTrick":
		kind = "heel"
	if ctx != "turn" and p.has_trait("sombrero") and p.vel.length() < 5.5 and p.face.dot((defender.pos - p.pos).normalized()) > 0.25:
		kind = "sombrero"
	elif ctx != "turn" and p.e("dri") >= 82.0 and p.face.dot((defender.pos - p.pos).normalized()) > 0.5 and m.rng.randf() < 0.25:
		kind = "nutmeg"
	var xf := m.tf(p.team, p.pos).x
	var near_opps := 0
	for o: MPlayer in m.teams[1 - p.team].on_pitch():
		if o.pos.distance_to(p.pos) <= 5.0:
			near_opps += 1
	var high_leverage := xf >= 62.0 or (m.time - p.beat_t < 1.8) or near_opps >= 2 or ((kind == "sombrero" or kind == "nutmeg") and xf >= 50.0)
	if not high_leverage:
		return
	start_takeon(m, p, defender, kind, true)

static func start_takeon(m: Match, p: MPlayer, defender: MPlayer, kind: String, signature := true) -> bool:
	if not enabled(m) or m.ball.owner != p or p.ground_t > 0.0 or p.sent_off:
		return false
	var dir := (defender.pos - p.pos).normalized()
	if dir.length_squared() < 0.1:
		dir = p.face
	if kind == "marseilleTurn" or kind == "cutBehindTurn":
		dir = (m.goal_pos(p.team) - p.pos).normalized()
	var end := p.pos + dir * (5.0 if kind == "sombrero" else 4.5)
	if end.x < 2.0 or end.x > Cfg.L - 2.0 or end.y < 2.0 or end.y > Cfg.W - 2.0:
		return false
	var duration := 1.5 if kind == "sombrero" else (1.0 if kind == "nutmeg" else 0.75)
	begin(m, p, kind, duration, dir, DRIBBLES.has(kind))
	p.flair["exit"] = end
	p.flair_cd_until = m.time + (Cfg.FLAIR_PLAYER_CD if signature else 5.5)
	p.decide_cd = maxf(p.decide_cd, duration)
	if kind == "sombrero" or kind == "nutmeg":
		# Nhả bóng thật: cùng bộ cắt bóng/khống chế và ranh giới sân như bóng thường.
		m._resolve_pass(null)
		var origin := m.ball.pos
		m.ball.pos = origin
		m.ball.prev_pos = origin
		m.ball.z = 0.12
		m.ball.prev_z = m.ball.z
		var flight := 1.42 if kind == "sombrero" else 0.9
		var launch := MBall.solve_launch(origin.distance_to(end), flight, 0.12, 0.0) if kind == "sombrero" else Vector2(7.5, 0.0)
		m.ball.vel = (end - origin).normalized() * launch.x
		m.ball.vz = launch.y
		m.ball.spin = 0.0
		m.ball.target = end
		m._release(p, "dribble", p)
		m.ball.flair_tag = kind
		m.ball.flair_until = m.time + duration + 0.4
		m.ball.flair_sig = signature
		p.kick_cd = 0.55 if kind == "sombrero" else 0.4
		defender.kick_cd = maxf(defender.kick_cd, 0.55 if kind == "sombrero" else 0.3)
		if kind == "nutmeg":
			defender.stun = maxf(defender.stun, 0.9)
			defender.flair = {"kind": "beaten", "start": m.time, "duration": 0.95, "dir": dir, "nutmeg": true, "ball_start": origin, "ball_end": end}
			announce(m, p, kind, I18n.tf("đẩy bóng qua hai chân rồi vòng qua %s", "nutmegged %s and burst past", [defender.short]), I18n.tf("qua 2 chân %s", "nutmeg %s", [defender.short]), signature)
		else:
			defender.flair = {"kind": "beaten", "start": m.time, "duration": 0.9, "dir": dir, "sombrero": true}
			announce(m, p, kind, I18n.tf("hất bóng qua đầu %s rồi băng lên đón", "flicked over %s cleanly", [defender.short]), I18n.tf("vượt đầu %s", "over %s", [defender.short]), signature)
	else:
		var side := float(p.flair.get("side", 1.0))
		var wrong_dir := (dir.orthogonal() * (-side) * 0.85 + dir * 0.5).normalized()
		if signature and defender.ground_t <= 0.0 and (p.e("dri") - defender.e("daw") >= -4.0 or p.e("dri") >= 84.0):
			defender.ground_t = 0.85
			defender.ground_kind = "ankle"
			defender.ground_dir = wrong_dir
			defender.vel = wrong_dir * 4.8
			defender.stun = maxf(defender.stun, 0.95)
			defender.flair = {"kind": "beaten", "start": m.time, "duration": 0.9, "dir": wrong_dir, "ankle": true}
			announce(m, p, kind, I18n.tf("làm %s mất trụ", "dropped %s's balance", [defender.short]), I18n.tf("bỏ lại %s", "left %s", [defender.short]), true)
		else:
			defender.vel = wrong_dir * 3.2
			defender.flair = {"kind": "beaten", "start": m.time, "duration": 0.75, "dir": wrong_dir, "ankle": false}
			announce(m, p, kind, "", "", signature)
	return true

## Được gọi trước AI mỗi tick để không bị lệnh chuyền mới cắt ngang động tác.
static func player_step(m: Match, p: MPlayer) -> bool:
	if p.flair.is_empty():
		return false
	var kind := String(p.flair["kind"])
	if m.time >= float(p.flair["start"]) + float(p.flair["duration"]) or m.phase != Match.PLAY or p.ground_t > 0.0 or p.sent_off:
		if kind == "bicycle" and m.phase == Match.PLAY and p.ground_t <= 0.0:
			p.ground_t = 0.35
			p.ground_kind = "recover"
			p.ground_dir = p.flair["dir"]
		p.flair.clear()
		return false
	if kind == "heel" and not bool(p.flair.get("controlled", false)):
		return false
	p.decide_cd = maxf(0.0, p.decide_cd - Cfg.DT)
	if bool(p.flair.get("controlled", false)) and m.ball.owner != p:
		p.flair.clear()
		return false
	var u := progress(m, p)
	var dir: Vector2 = p.flair["dir"]
	var side := float(p.flair.get("side", 1.0))
	if DRIBBLES.has(kind):
		p.target = p.pos + dir * 3.0 + dir.orthogonal() * side * sin(u * PI) * 1.3
		p.urg = 0.82
		p.mode = MPlayer.CARRY
		return true
	if kind == "sombrero" or kind == "nutmeg":
		if m.ball.owner != null:
			p.flair.clear()
			return false
		if m.ball.kicker != p or m.ball.flair_tag != kind:
			p.flair.clear()
			return false
		var exit: Vector2 = p.flair["exit"]
		p.target = exit + dir.orthogonal() * side * (sin(u * PI) * 1.2)
		p.mode = MPlayer.RUN
		p.urg = 1.0
		return true
	if kind == "chest" or kind == "outside" or kind == "no_look":
		p.target = p.pos + dir * (0.5 if kind == "chest" else 2.0)
		p.urg = 0.5 if kind == "chest" else 0.8
		return kind != "no_look"
	if kind == "bicycle":
		p.target = p.pos
		p.urg = 0.0
		return true
	return false

## Vị trí bóng thực trong các nhịp giữ bóng. Không sửa chủ bóng ở view.
static func owned_ball(m: Match, p: MPlayer) -> bool:
	if not enabled(m) or p.flair.is_empty() or not bool(p.flair.get("controlled", false)):
		return false
	var u := progress(m, p)
	var dir: Vector2 = p.flair["dir"]
	var side := float(p.flair.get("side", 1.0))
	var kind := String(p.flair["kind"])
	var offset := dir * 0.65
	var z := 0.0
	if kind == "marseilleTurn":
		offset = dir.rotated(TAU * u * side) * 0.95
	elif kind == "chest":
		z = lerpf(1.35, 0.0, smoothstep(0.1, 1.0, u)) + sin(u * PI) * 0.1
		offset = dir * lerpf(0.2, 0.8, u)
	elif kind == "outside":
		offset = dir * lerpf(0.25, 1.2, u) + dir.orthogonal() * side * sin(u * PI) * 0.8
		z = 0.35 * (1.0 - u)
	elif DRIBBLES.has(kind):
		var lateral := sin(TAU * u) * sin(PI * u)
		if kind == "cutBehindTurn" or kind == "crossOverTurn":
			lateral = sin(PI * u)
		if kind == "flipFlap":
			lateral = sin(TAU * u + 0.4) * sin(PI * u)
		offset = dir * (0.5 + 0.45 * u) + dir.orthogonal() * side * lateral * 1.25
		if kind == "heel":
			offset = -dir * sin(u * PI) * 0.8 + dir.orthogonal() * side * 0.65
	m.ball.pos = p.pos + offset
	if Cfg.DEF_CLEAR:
		m.ball.pos = Vector2(clampf(m.ball.pos.x, 0.3, Cfg.L - 0.3), clampf(m.ball.pos.y, 0.3, Cfg.W - 0.3))
	m.ball.vel = p.vel
	m.ball.z = z
	m.ball.vz = 0.0
	m.ball.hist.append(Vector3(m.ball.pos.x, m.ball.pos.y, z))
	if m.ball.hist.size() > 14:
		m.ball.hist.remove_at(0)
	return true

static func receive(m: Match, p: MPlayer) -> void:
	if not enabled(m) or p.is_gk or m.ball.kicker == null or m.ball.kicker.team != p.team or m.ball.kicker == p or p.e("bct") < 80.0:
		return
	if not Match.PASS_KINDS.has(m.ball.kind) or (m.ball.z < 0.35 and m.ball.vel.length() < 15.0):
		return
	var dir := p.vel.normalized() if p.vel.length() > 1.0 else (m.goal_pos(p.team) - p.pos).normalized()
	var kind := "chest" if m.ball.z >= 1.0 else "outside"
	begin(m, p, kind, 0.62 if kind == "chest" else 0.42, dir, true)

static func can_chest(m: Match, p: MPlayer) -> bool:
	return enabled(m) and m.ball.kicker != null and m.ball.kicker != p and m.ball.kicker.team == p.team and m.ball.vz < 0.0 and m.ball.z <= 2.0 and p.e("bct") >= 82.0 and m.nearest_opp_dist(p.team, p.pos) > 3.0 and p.pos.distance_to(m.goal_pos(p.team)) > 23.0

static func aerial_kind(m: Match, p: MPlayer) -> String:
	if not enabled(m) or p.is_gk or p.ground_t > 0.0 or m.ball.kicker == null or m.ball.kicker == p or m.ball.kicker.team != p.team or not Match.PASS_KINDS.has(m.ball.kind):
		return ""
	var distance := p.pos.distance_to(m.goal_pos(p.team))
	if distance > 22.0 or distance < 3.5 or m.ball.z < 0.45 or m.ball.z > 2.1 or m.ball.vz > 1.0:
		return ""
	var bl_air := m.has_bluelock and (p.tv("sp_bl_dragon") > 0.0 or (p.is_flow(m.time) and (p.tv("sp_bl_bigbang") > 0.0 or p.tv("sp_bl_five") > 0.0)))
	if (p.tv("acro") > 0.0 or bl_air) and p.face.dot((m.goal_pos(p.team) - p.pos).normalized()) < -0.15 and m.nearest_opp_dist(p.team, p.pos) > 1.8:
		return "bicycle"
	if m.ball.z < 1.45 and (p.tv("ft_shot") > 0.0 or p.tv("acro") > 0.0 or bl_air) and p.e("fin") >= 78.0:
		return "volley"
	return ""

static func try_finish(m: Match, p: MPlayer) -> bool:
	var kind := aerial_kind(m, p)
	if kind == "" or m.rng.randf() > 0.35 + p.tv("acro"):
		return false
	if m.ball.offside.has(p):
		m._offside(p)
		return true
	if Cfg.VAR_CHECK and m.ball.kicker != null and p.team == m.ball.kicker.team and not m.ball.var_offside.is_empty() and m.ball.var_offside.get("att") == p:
		m.var_phase_offside = m.ball.var_offside.duplicate()
		m.var_phase_offside["recv_t"] = m.time
		m.var_phase_offside["recv_pos"] = p.pos
	m._resolve_pass(p)
	m.ball.last_touch = p
	m.kick_shot(p, kind)
	return true

static func shot(m: Match, p: MPlayer, kind: String) -> void:
	if not enabled(m) or not ["volley", "bicycle"].has(kind):
		return
	begin(m, p, kind, 0.8 if kind == "bicycle" else 0.48, (m.goal_pos(p.team) - p.pos).normalized())
	# Tiếp xúc bóng ở tư thế đã bật lên; phần còn lại là vung chân và tiếp đất.
	p.flair["start"] = m.time - float(p.flair["duration"]) * (0.4 if kind == "bicycle" else 0.25)
	var sig := (kind == "bicycle") or can_signature(m, p)
	var metric := "%.0fm · %.0f km/h" % [m.ball.shot_dist, m.ball.vel.length() * 3.6]
	if sig:
		m.ball.flair_sig = true
		m.ball.flair_metric = metric
		m.ball.flair_tag = kind
	announce(m, p, kind, "", metric, sig)

static func pass_touch(m: Match, p: MPlayer, tgt: Vector2, kind: String, origin_face: Vector2) -> void:
	if not enabled(m) or p.is_gk or not ["pass", "through"].has(kind):
		return
	var d := p.pos.distance_to(tgt)
	if p.has_trait("hellTrick") and d > 3.0 and d < 18.0 and origin_face.dot((tgt - p.pos).normalized()) < -0.25:
		begin(m, p, "heel", 0.65, origin_face)
		if can_signature(m, p) and m.tf(p.team, tgt).x >= 60.0:
			announce(m, p, "heel", I18n.t("nhả bóng cho đồng đội ở phía sau", "backheel flick to teammate behind"), I18n.tf("%.0fm · đánh gót", "%.0fm · backheel", [d]), true)
		return
	if p.tv("nolook") > 0.0 and p.flair.is_empty() and d >= 6.0 and d <= 28.0 and m.tf(p.team, tgt).x >= 55.0 and can_signature(m, p) and beats_defender(m, p.team, p.pos, tgt):
		var pass_dir := (tgt - p.pos).normalized()
		var side := 1.0 if posmod(p.num + m.tick, 2) == 0 else -1.0
		var best_opp: MPlayer = null
		var best_d := 12.0
		for q: MPlayer in m.teams[1 - p.team].on_pitch():
			if q.is_gk:
				continue
			var qd := q.pos.distance_to(p.pos)
			if qd < best_d:
				best_d = qd
				best_opp = q
		if best_opp != null:
			var s := signf(pass_dir.cross((best_opp.pos - p.pos).normalized()))
			if s != 0.0:
				side = s
		var fake_dir := pass_dir.rotated(side * 1.22).normalized()
		p.face = fake_dir
		p.flair = {"kind": "no_look", "start": m.time, "duration": 0.75, "dir": pass_dir, "fake_dir": fake_dir, "pass_to": tgt, "controlled": false}
		if best_opp != null and best_d < 10.0:
			best_opp.wait = maxf(best_opp.wait, 0.35)
			best_opp.flair = {"kind": "beaten", "start": m.time, "duration": 0.7, "dir": fake_dir, "nolook": true}
		m.ball.flair_tag = "no_look"
		m.ball.flair_until = m.time + 1.8
		m.ball.flair_sig = true
		m._trait_fx(p, "noLookPass", true)
		announce(m, p, "no_look", I18n.t("nhìn lệch hướng, chọc khe xé hàng thủ", "disguised no-look pass through the line"), I18n.tf("%.0fm · lệch %.0f°", "%.0fm · %.0f° disguise", [d, rad_to_deg(absf(fake_dir.angle_to(pass_dir)))]), true)

static func air_spin(p: MPlayer, distance: float, flight: float, spin: float, kind: String) -> float:
	if not Cfg.FLAIR or p.is_gk or not ["lofted", "cross"].has(kind) or distance < 22.0:
		return spin
	if spin != 0.0:
		return spin * (1.12 if p.has_trait("weightedPass") else 1.0)
	if p.e("lof") >= 82.0 and p.e("cur") >= 75.0:
		var bulge := clampf(distance * 0.09, 2.0, 5.0) * clampf(p.e("cur") / 95.0, 0.65, 1.0)
		return (-1.0 if String(p.d.get("foot", "R")) == "R" else 1.0) * MBall.spin_for_bulge(bulge, distance, distance / maxf(0.5, flight))
	return spin

static func air_label(m: Match, p: MPlayer, kind: String, spin: float, flight: float, banana_ok := true) -> void:
	var dist := p.pos.distance_to(m.ball.target)
	if banana_ok and BallStyles.enabled(m) and ["lofted", "cross"].has(kind) and absf(spin) > 0.02 and BallStyles.banana_eligible(p, dist):
		m.ball.flair_tag = "banana_loft"
		m.ball.flight_style = "banana_loft"
		if can_signature(m, p) and (m.tf(p.team, m.ball.target).x >= 68.0 or beats_defender(m, p.team, m.ball.pos, m.ball.target)):
			var metric := I18n.tf("%.0fm · bóng bổng xoáy", "%.0fm · super curved loft", [dist])
			m.ball.flair_sig = true
			m.ball.flair_metric = metric
			BallStyles.announce(m, p, "banana_loft", metric, true)
		return
	if not enabled(m) or absf(spin) < 0.02 or not ["lofted", "cross"].has(kind) or dist < 22.0:
		return
	var natural := -1.0 if String(p.d.get("foot", "R")) == "R" else 1.0
	var tag := "trivela_pass" if signf(spin) != natural else "loft_curve"
	m.ball.flair_tag = tag
	m.ball.flair_until = m.time + flight + 0.5
	if can_signature(m, p) and (m.tf(p.team, m.ball.target).x >= 68.0 or beats_defender(m, p.team, m.ball.pos, m.ball.target)):
		m.ball.flair_sig = true
		begin(m, p, tag, 0.5, (m.ball.target - p.pos).normalized())
		announce(m, p, tag, "", I18n.tf("%.0fm · bóng bổng xoáy", "%.0fm · curved loft", [dist]), true)
