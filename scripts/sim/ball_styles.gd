class_name BallStyles
extends RefCounted

## Đường bóng đặc trưng, dùng cùng vật lý cho trận, dự đoán và replay.
const NAMES := {"banana_pass": "CURVED PASS", "banana_loft": "SUPER CURVED", "knuckle": "KNUCKLE SHOT",
	"rising": "RISING SHOT", "dipping": "DIPPING SHOT", "finesse": "FINESSE SHOT", "trivela": "TRIVELA SHOT", "chip": "CHIP SHOT"}

static func enabled(m: Match) -> bool:
	return Flair.enabled(m) and m.ball_model_version >= 2

static func choose(m: Match, p: MPlayer, kind: String, distance: float, pressure_: float) -> String:
	if not enabled(m) or not ["shot", "freekick"].has(kind) or pressure_ > 0.8 or p.stamina < 25.0:
		return ""
	if kind == "shot" and Cfg.FORCE_CURL != 0:
		return "" # Giữ phép đo ép/cấm cứa lòng của tools/simulation/sim.gd.
	var choices: Array = []
	if kind == "freekick":
		if p.tv("knuckle") > 0.0 and distance >= 23.0 and distance <= 38.0:
			choices.append("knuckle")
		if p.tv("rising") > 0.0 and distance >= 20.0 and distance <= 34.0:
			choices.append("rising")
		if p.tv("dip") > 0.0 and distance >= 18.0 and distance <= 29.0:
			choices.append("dipping")
		if Cfg.SETPIECE_PRO and distance >= 18.0 and distance <= 27.5 and (p.tv("curl") > 0.0 or p.e("cur") >= 86.0):
			choices.append("trivela")
	else:
		if p.tv("knuckle") > 0.0 and distance >= 19.0 and distance <= 38.0:
			choices.append("knuckle")
		if p.tv("rising") > 0.0 and distance >= 15.0 and distance <= 31.0:
			choices.append("rising")
		if p.tv("dip") > 0.0 and distance >= 19.0 and distance <= 37.0:
			choices.append("dipping")
	if choices.is_empty() or m.rng.randf() > (0.55 if kind == "freekick" else 0.38):
		return ""
	return String(choices[m.rng.randi() % choices.size()])

static func shot_plan(style: String, speed: float, error: float, height: float) -> Dictionary:
	var plan := {"speed": speed, "error": error, "height": height, "dip": 0.0, "lift": 0.0, "knuckle": 0.0}
	match style:
		"knuckle":
			plan.merge({"speed": speed * 1.06, "error": error * 1.08, "height": 1.05, "knuckle": 1.15, "dip": 0.35}, true)
		"rising":
			plan.merge({"speed": speed * 1.10, "error": error * 1.04, "height": 1.95, "lift": 13.5}, true)
		"dipping":
			plan.merge({"speed": speed * 0.98, "error": error * 1.04, "height": 0.65, "dip": 1.95}, true)
	return plan

static func shot_phase(m: Match, p: MPlayer) -> float:
	return float(posmod(m.tick * 7 + p.num * 13 + m.seed, 97)) * 0.113

static func announce(m: Match, p: MPlayer, style: String, metric := "", signature := false) -> void:
	var title := String(NAMES.get(style, style))
	m.ball.flight_style = style
	m.ball.flight_origin = m.ball.pos
	m.ball.flight_axis = m.ball.vel.normalized()
	m.ball.flair_tag = style
	m.ball.flair_until = m.time + 3.0
	m.ball.flair_sig = signature
	m.ball.flair_metric = metric
	if signature:
		m.flair_sig_cd_until = m.time + Cfg.FLAIR_SIG_CD
		p.flair_cd_until = m.time + Cfg.FLAIR_PLAYER_CD
	m.fx.append({"kind": "flair", "text": title, "p": p, "pos": p.pos, "team": p.team, "life": 2.3 if signature else 1.4, "age": 0.0, "sid": style, "sig": signature, "metric": metric, "detail": ""})
	m._ev("skill", p.team, "%s — %s" % [p.short, title], p)
	m.events[-1]["skill_id"] = style
	m.events[-1]["sig"] = signature
	m.dbgc("ballstyle_" + style)
	if signature:
		m.dbgc("ballstyle_sig_" + style)

static func finish_shot(m: Match, p: MPlayer, style: String, plan: Dictionary) -> void:
	if not enabled(m) or style == "":
		return
	var opp_gk: MPlayer = m.teams[1 - p.team].gk()
	m.ball.flight_gk_pos = opp_gk.pos if opp_gk != null else m.goal_pos(p.team)
	m.ball.knuckle = float(plan.get("knuckle", 0.0))
	m.ball.rising_lift = float(plan.get("lift", 0.0))
	m.ball.flight_phase = shot_phase(m, p)
	m.ball.flight_age = 0.0
	if p.flair.is_empty():
		Flair.begin(m, p, "power_shot", 0.4, m.ball.vel.normalized())
	var dist := m.ball.shot_dist
	var kmh := m.ball.vel.length() * 3.6
	var metric := "%.0fm · %.0f km/h" % [dist, kmh]
	var sig := false
	if style == "chip":
		sig = true
		metric = I18n.tf("%.0fm · lốp qua TM", "%.0fm · lobbed GK", [dist])
		if opp_gk != null:
			opp_gk.flair = {"kind": "gk_fooled", "style": "chip", "start": m.time, "duration": 1.0, "dir": (p.pos - opp_gk.pos).normalized()}
	elif style == "finesse":
		sig = dist >= 16.5 and Flair.can_signature(m, p)
	else:
		sig = Flair.can_signature(m, p) or m.ball.freekick
	if sig or style != "finesse":
		announce(m, p, style, metric, sig)
	else:
		m.ball.flight_style = style
		m.ball.flight_origin = m.ball.pos
		m.ball.flight_axis = m.ball.vel.normalized()
		m.ball.flair_tag = style
		m.ball.flair_until = m.time + 2.5
		m.ball.flair_sig = false
		m.ball.flair_metric = ""
	var trait_id := String({"knuckle": "knuckleShot", "rising": "risingShots", "dipping": "dippingShot"}.get(style, ""))
	if trait_id != "":
		m._trait_fx(p, trait_id, true)

static func banana_eligible(p: MPlayer, distance: float) -> bool:
	return not p.is_gk and distance >= 18.0 and distance <= 58.0 and p.e("cur") >= 80.0 and maxf(p.e("lpa"), p.e("lof")) >= 82.0

static func ground(m: Match, p: MPlayer, distance: float, speed: float, spin: float, kind: String) -> Vector2:
	if not enabled(m) or spin == 0.0 or not ["pass", "through"].has(kind) or not banana_eligible(p, distance):
		return Vector2(speed, spin)
	var v := speed * 1.05
	var time := MBall.ground_time(distance, v)
	var bulge := clampf(distance * 0.2, 3.0, 9.0) * clampf(p.e("cur") / 95.0, 0.75, 1.0)
	var avg := distance / maxf(0.3, time) if time > 0 else v * 0.7
	return Vector2(v, signf(spin) * MBall.spin_for_bulge(bulge, distance, avg) / Cfg.SPIN_GROUND * 1.35)

static func air(m: Match, p: MPlayer, distance: float, flight: float, spin: float, kind: String) -> float:
	if not enabled(m) or not ["lofted", "cross"].has(kind) or not banana_eligible(p, distance):
		return spin
	var side := signf(spin) if spin != 0.0 else (-1.0 if String(p.d.get("foot", "R")) == "R" else 1.0)
	var bulge := clampf(distance * 0.19, 3.5, 9.0) * clampf(p.e("cur") / 95.0, 0.75, 1.0)
	return side * MBall.spin_for_bulge(bulge, distance, distance / maxf(flight, 0.5)) * 1.15

static func ground_label(m: Match, p: MPlayer, kind: String, banana_ok := true) -> void:
	var dist := p.pos.distance_to(m.ball.target)
	if not banana_ok or not enabled(m) or not ["pass", "through"].has(kind) or absf(m.ball.spin) < 0.1 or not banana_eligible(p, dist):
		return
	m.ball.flair_tag = "banana_pass"
	m.ball.flight_style = "banana_pass"
	m.ball.curl_tag = "curl"
	if Flair.can_signature(m, p) and (m.tf(p.team, m.ball.target).x >= 68.0 or Flair.beats_defender(m, p.team, m.ball.pos, m.ball.target)):
		var metric := I18n.tf("%.0fm · chuyền cong", "%.0fm · curved pass", [dist])
		announce(m, p, "banana_pass", metric, true)

## Bù hướng ban đầu theo cung thật; solver riêng tránh mượn trạng thái dip/knuckle từ bóng trận.
static func bend_dir(org: Vector2, target: Vector2, speed: float, vz: float, z: float, spin: float, tmax: float) -> Vector2:
	var distance := org.distance_to(target)
	var dir := (target - org).normalized()
	for _iteration in 5:
		var b := MBall.new()
		b.pos = org
		b.z = z
		b.vel = dir * speed
		b.vz = vz
		b.spin = spin
		var previous := org
		for _step in int(tmax / Cfg.DT):
			previous = b.pos
			b.integrate(Cfg.DT)
			if b.pos.distance_to(org) >= distance:
				var a := previous.distance_to(org)
				b.pos = previous.lerp(b.pos, clampf((distance - a) / maxf(0.001, b.pos.distance_to(org) - a), 0, 1))
				break
		dir = dir.rotated((b.pos - org).angle_to(target - org))
	return dir
