class_name Flair
extends RefCounted

## Skill thường: trạng thái chỉ ở mô phỏng; view không quyết định kết quả.
const LABELS := {"sombrero": "SOMBRERO", "nutmeg": "XÂU KIM", "doubleTouch": "DOUBLE TOUCH", "flipFlap": "FLIP FLAP",
	"marseilleTurn": "MARSEILLE TURN", "cutBehindTurn": "CUT & TURN", "crossOverTurn": "CROSSOVER", "scissorsFeint": "ĐẢO CHÂN",
	"scotchMove": "GIẢ SÚT", "heel": "ĐÁNH GÓT", "chest": "ĐỠ NGỰC", "outside": "ĐỠ MÁ NGOÀI",
	"volley": "VÔ-LÊ", "bicycle": "XE ĐẠP CHỔNG NGƯỢC", "loft_curve": "CHUYỀN CONG VƯỢT TUYẾN", "trivela_pass": "TRIVELA PASS"}
const DRIBBLES := ["doubleTouch", "flipFlap", "marseilleTurn", "cutBehindTurn", "crossOverTurn", "scissorsFeint", "scotchMove", "heel"]

static func enabled(m: Match) -> bool:
	return Cfg.FLAIR and m.flair_enabled

static func progress(m: Match, p: MPlayer) -> float:
	return clampf((m.time - float(p.flair.get("start", m.time))) / maxf(0.01, float(p.flair.get("duration", 1.0))), 0.0, 1.0)

static func begin(m: Match, p: MPlayer, kind: String, duration: float, dir: Vector2, controlled := false) -> void:
	p.flair = {"kind": kind, "start": m.time, "duration": duration, "dir": dir.normalized(), "controlled": controlled,
		"exit": p.pos + dir.normalized() * 4.0, "side": 1.0 if posmod(p.num + m.tick, 2) == 0 else -1.0}

static func announce(m: Match, p: MPlayer, kind: String, detail := "") -> void:
	var label := String(LABELS.get(kind, kind))
	m.fx.append({"kind": "flair", "text": label, "p": p, "pos": p.pos, "team": p.team, "life": 1.5, "age": 0.0, "sid": kind})
	m._ev("skill", p.team, "%s — %s%s" % [p.short, label, ": " + detail if detail != "" else ""], p)
	m.events[-1]["skill_id"] = kind
	m.dbgc("flair_" + kind)

## Chọn chiêu theo trait và góc áp sát. Chỉ kích hoạt sau lần vượt tranh chấp thành công.
static func after_takeon(m: Match, p: MPlayer, defender: MPlayer, ctx: String, traits: Array) -> void:
	if not enabled(m) or m.time < p.flair_cd_until or not p.flair.is_empty() or p.is_gk or m.ball.owner != p:
		return
	if traits.is_empty() or p.pos.distance_to(defender.pos) > 3.0:
		return
	var kind := String(traits[m.rng.randi() % traits.size()])
	if kind == "hellTrick":
		kind = "heel"
	if ctx != "turn" and p.has_trait("sombrero") and p.vel.length() < 5.5 and p.face.dot((defender.pos - p.pos).normalized()) > 0.25:
		kind = "sombrero"
	elif ctx != "turn" and p.e("dri") >= 82.0 and p.face.dot((defender.pos - p.pos).normalized()) > 0.5 and m.rng.randf() < 0.22:
		kind = "nutmeg"
	start_takeon(m, p, defender, kind)

static func start_takeon(m: Match, p: MPlayer, defender: MPlayer, kind: String) -> bool:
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
	p.flair_cd_until = m.time + 5.5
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
		p.kick_cd = 0.55 if kind == "sombrero" else 0.4
		defender.kick_cd = maxf(defender.kick_cd, 0.55 if kind == "sombrero" else 0.3)
		defender.flair = {"kind": "beaten", "start": m.time, "duration": 0.7, "dir": dir, "nutmeg": kind == "nutmeg"}
		announce(m, p, kind, "hất bóng qua đầu rồi băng lên đón" if kind == "sombrero" else "đẩy bóng qua hai chân rồi vòng qua người kèm")
	else:
		announce(m, p, kind)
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
	if kind == "chest" or kind == "outside":
		p.target = p.pos + dir * (0.5 if kind == "chest" else 2.0)
		p.urg = 0.5 if kind == "chest" else 0.8
		return true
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
	announce(m, p, kind, "hãm bóng rồi đưa xuống chân" if kind == "chest" else "đỡ bước một theo đà chạy")

static func can_chest(m: Match, p: MPlayer) -> bool:
	return enabled(m) and m.ball.kicker != null and m.ball.kicker != p and m.ball.kicker.team == p.team and m.ball.vz < 0.0 and m.ball.z <= 2.0 and p.e("bct") >= 82.0 and m.nearest_opp_dist(p.team, p.pos) > 3.0 and p.pos.distance_to(m.goal_pos(p.team)) > 23.0

static func aerial_kind(m: Match, p: MPlayer) -> String:
	if not enabled(m) or p.is_gk or p.ground_t > 0.0 or m.ball.kicker == null or m.ball.kicker == p or m.ball.kicker.team != p.team or not Match.PASS_KINDS.has(m.ball.kind):
		return ""
	var distance := p.pos.distance_to(m.goal_pos(p.team))
	if distance > 22.0 or distance < 3.5 or m.ball.z < 0.45 or m.ball.z > 2.1 or m.ball.vz > 1.0:
		return ""
	if p.tv("acro") > 0.0 and p.face.dot((m.goal_pos(p.team) - p.pos).normalized()) < -0.15 and m.nearest_opp_dist(p.team, p.pos) > 1.8:
		return "bicycle"
	if m.ball.z < 1.45 and (p.tv("ft_shot") > 0.0 or p.tv("acro") > 0.0) and p.e("fin") >= 78.0:
		return "volley"
	return ""

static func try_finish(m: Match, p: MPlayer) -> bool:
	var kind := aerial_kind(m, p)
	if kind == "" or m.rng.randf() > 0.35 + p.tv("acro"):
		return false
	if m.ball.offside.has(p):
		m._offside(p)
		return true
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
	announce(m, p, kind)

static func pass_touch(m: Match, p: MPlayer, tgt: Vector2, kind: String, origin_face: Vector2) -> void:
	if not enabled(m) or p.is_gk or not ["pass", "through"].has(kind) or not p.has_trait("hellTrick"):
		return
	var d := p.pos.distance_to(tgt)
	if d > 3.0 and d < 18.0 and origin_face.dot((tgt - p.pos).normalized()) < -0.25:
		begin(m, p, "heel", 0.65, origin_face)
		announce(m, p, "heel", "nhả bóng cho đồng đội ở phía sau")

static func air_spin(p: MPlayer, distance: float, flight: float, spin: float, kind: String) -> float:
	if not Cfg.FLAIR or p.is_gk or not ["lofted", "cross"].has(kind) or distance < 22.0:
		return spin
	if spin != 0.0:
		return spin * (1.12 if p.has_trait("weightedPass") else 1.0)
	if p.e("lof") >= 82.0 and p.e("cur") >= 75.0:
		var bulge := clampf(distance * 0.09, 2.0, 5.0) * clampf(p.e("cur") / 95.0, 0.65, 1.0)
		return (-1.0 if String(p.d.get("foot", "R")) == "R" else 1.0) * MBall.spin_for_bulge(bulge, distance, distance / maxf(0.5, flight))
	return spin

static func air_label(m: Match, p: MPlayer, kind: String, spin: float, flight: float) -> void:
	if not enabled(m) or absf(spin) < 0.02 or not ["lofted", "cross"].has(kind) or p.pos.distance_to(m.ball.target) < 22.0:
		return
	var natural := -1.0 if String(p.d.get("foot", "R")) == "R" else 1.0
	var tag := "trivela_pass" if signf(spin) != natural else "loft_curve"
	m.ball.flair_tag = tag
	m.ball.flair_until = m.time + flight + 0.5
	if m.time >= p.flair_cd_until:
		begin(m, p, tag, 0.5, (m.ball.target - p.pos).normalized())
		announce(m, p, tag)
		p.flair_cd_until = m.time + 5.0
