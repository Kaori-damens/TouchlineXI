extends SceneTree

## Kiểm tra cơ chế riêng: nhả bóng, bị cướp, hai nhịp chạm, quỹ đạo và replay cũ/mới.
var failures := 0

func expect(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ", message)
	else:
		failures += 1
		push_error(message)

func fixture() -> Match:
	var m := Match.new()
	m.setup(DB.club("bra"), DB.club("ned"), DB.club("bra")["tac"], DB.club("ned")["tac"], [], [], 41)
	m.phase = Match.PLAY
	m.time = 10.0
	m.fx.clear()
	m.events.clear()
	var p: MPlayer = m.teams[0].xi[8]
	var q: MPlayer = m.teams[1].xi[1]
	p.pos = Vector2(56, 34)
	p.prev = p.pos
	p.face = Vector2.RIGHT
	p.vel = Vector2.ZERO
	q.pos = Vector2(58, 34)
	q.prev = q.pos
	p.base["bct"] = 95
	p.base["cur"] = 95
	p.base["lof"] = 95
	p.refresh()
	m.on = [p, q]
	m.ball.owner = p
	m.ball.pos = p.pos + Vector2(0.5, 0)
	m.ball.prev_pos = m.ball.pos
	return m

func run_match(m: Match) -> void:
	while m.phase != Match.FULLTIME:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
		m.step()

func _initialize() -> void:
	DB.ensure()
	var m := fixture()
	var p: MPlayer = m.on[0]
	var q: MPlayer = m.on[1]
	expect(Flair.start_takeon(m, p, q, "sombrero"), "Bắt đầu Sombrero")
	expect(m.ball.owner == null and m.ball.vz > 0 and m.ball.kind == "dribble", "Sombrero dùng bóng tự do, không gắn bóng vào người")
	expect(int(m.teams[0].stats["pas"]) == 0 and int(m.teams[0].stats["sh"]) == 0, "Hất bóng không tính nhầm thành chuyền hoặc sút")
	q.stun = 0
	q.kick_cd = 0
	q.base["bct"] = 99
	q.refresh()
	m.ball.pos = q.pos
	m.ball.prev_pos = q.pos
	m.ball.z = 0
	m.ball.vel = Vector2.ZERO
	m._touch_checks()
	expect(m.ball.owner == q or m.ball.last_touch == q, "Đối phương có thể chạm/cướp bóng trong chiêu")
	Flair.player_step(m, p)
	expect(p.flair.is_empty(), "Huỷ động tác khi đối thủ giành bóng")
	for kind in ["doubleTouch", "flipFlap", "marseilleTurn"]:
		m = fixture()
		p = m.on[0]
		q = m.on[1]
		Flair.start_takeon(m, p, q, kind)
		var start := m.time
		m.time = start + 0.18
		Flair.owned_ball(m, p)
		var first := m.ball.pos - p.pos
		m.time = start + 0.55
		Flair.owned_ball(m, p)
		var second := m.ball.pos - p.pos
		expect(first.distance_to(second) > 0.7, kind + " có hai vị trí bóng thật khác nhau")
		m.ball.owner = q
		Flair.player_step(m, p)
		expect(p.flair.is_empty(), kind + " không tiếp tục sau khi mất bóng")
	m = fixture()
	p = m.on[0]
	q = m.on[1]
	var target := Vector2(95, 23)
	m.kick_lofted(p, target, 2.4, "lofted", null)
	var origin := m.ball.pos
	var line := (target - origin).normalized()
	var max_curve := 0.0
	for i in 72:
		m.ball.integrate(Cfg.DT)
		max_curve = maxf(max_curve, absf((m.ball.pos - origin).cross(line)))
	expect(max_curve > 1.5, "Đường chuyền cong thật: độ võng %.2f m" % max_curve)
	expect(m.ball.pos.distance_to(target) < 6.0, "Đường chuyền vẫn tới gần đích: sai lệch %.2f m" % m.ball.pos.distance_to(target))
	m = fixture()
	p = m.on[0]
	q = m.on[1]
	m.ball.owner = null
	m.ball.kicker = p
	m.ball.kind = "lofted"
	m.ball.z = 1.4
	m.ball.vel = Vector2(12, 0)
	q.base["bct"] = 95
	q.refresh()
	# Chạm của đối thủ là cắt bóng; không gắn nhãn đỡ ngực từ đồng đội.
	Flair.receive(m, q)
	expect(q.flair.is_empty(), "Không gắn skill đỡ bóng đồng đội vào pha cắt bóng")
	var mate: MPlayer = m.teams[0].xi[9]
	mate.base["bct"] = 95
	mate.refresh()
	Flair.receive(m, mate)
	expect(mate.flair.get("kind", "") == "chest", "Bóng cao tới đồng đội được chọn đỡ ngực")
	m.ball.owner = mate
	m.time += 0.3
	Flair.owned_ball(m, mate)
	expect(m.ball.z > 0.1 and m.ball.z < 1.4, "Đỡ ngực hãm bóng dần xuống chân")
	var old := Replays.parse("TXI-bra-ned-41-120-s")
	expect(not bool(old.get("flair", true)), "Mã replay cũ tắt cơ chế skill mới")
	m = fixture()
	p = m.on[0]
	p.traits.append("hellTrick")
	m.kick_ground(p, p.pos - Vector2(8, 0), 12.0, "pass", null)
	m.time += 1.0
	Flair.player_step(m, p)
	expect(p.flair.is_empty(), "Động tác đánh gót hết hạn sau khi chuyền")
	var code := Replays.code_of("bra", "ned", 41, 120, true, "bold", "control")
	expect(bool(Replays.parse(code).get("flair", false)), "Mã replay mới giữ phiên bản skill")
	Cfg.HALF_SECONDS = 120
	var first_match := Match.new()
	first_match.setup(DB.club("bra"), DB.club("ned"), DB.club("bra")["tac"], DB.club("ned")["tac"], [], [], 4)
	run_match(first_match)
	var second_match := Match.new()
	second_match.setup(DB.club("bra"), DB.club("ned"), DB.club("bra")["tac"], DB.club("ned")["tac"], [], [], 4)
	run_match(second_match)
	expect(first_match.rng.state == second_match.rng.state and first_match.teams[0].score == second_match.teams[0].score and first_match.teams[1].score == second_match.teams[1].score, "Skill mới vẫn tất định theo seed")
	var skills := 0
	for event: Dictionary in first_match.events:
		if event["kind"] == "skill":
			skills += 1
	var summary := {}
	for key in first_match.dbg:
		if String(key).begins_with("flair_"):
			summary[key] = first_match.dbg[key]
	print("Skill trong trận tự nhiên: ", skills, " · ", summary)
	expect(skills > 0, "AI tự tạo skill trong trận, không chỉ ở cảnh demo")
	expect(not Highlights.collect(first_match).is_empty(), "Bàn dựng thu được các tình huống mới")
	# Kiểm tra C1 (ankle-breaker), D (no-look pass, chip, goal-line clearance), C2 (net_ripple / post_hit), và tần suất trận 90 phút
	m = fixture()
	p = m.on[0]
	q = m.on[1]
	p.base["dri"] = 94
	p.refresh()
	q.base["daw"] = 70
	q.refresh()
	expect(Flair.start_takeon(m, p, q, "doubleTouch", true), "Signature Double Touch kích hoạt được")
	expect(q.ground_kind == "ankle" and q.ground_t > 0.5, "Signature dribble làm hậu vệ mất trụ (ankle)")
	m = fixture()
	p = m.on[0]
	q = m.on[1]
	for op: MPlayer in m.teams[1].xi:
		if op != q:
			op.pos = Vector2(10, 5)
			op.prev = op.pos
	p.pos = Vector2(58, 34)
	p.prev = p.pos
	m.ball.pos = p.pos + Vector2(0.5, 0)
	m.ball.prev_pos = m.ball.pos
	q.pos = Vector2(65, 35)
	q.prev = q.pos
	p.traits.append("noLookPass")
	p.hooks["nolook"] = 0.25
	var target_nl := Vector2(78, 34)
	m.kick_ground(p, target_nl, 18.0, "through", null)
	expect(p.flair.get("kind", "") == "no_look" and q.flair.get("nolook", false), "No-Look Pass lệch hướng và đánh lừa hậu vệ gần nhất")
	m = fixture()
	p = m.on[0]
	p.pos = Vector2(92, 34)
	p.prev = p.pos
	m.ball.pos = p.pos + Vector2(0.5, 0)
	m.ball.prev_pos = m.ball.pos
	p.traits.append("chipShotControl")
	p.hooks["chip"] = 1.0
	var opp_gk: MPlayer = m.teams[1].gk()
	opp_gk.pos = Vector2(97.5, 34)
	opp_gk.prev = opp_gk.pos
	m.on.append(opp_gk)
	m.kick_shot(p, "shot")
	expect(m.ball.flight_style == "chip" and opp_gk.flair.get("kind", "") == "gk_fooled", "Chip Shot đặt quỹ đạo chip và đánh dấu thủ môn bị lừa")
	m.ball.pos = Vector2(105.1, 34.0)
	m.ball.vel = Vector2(22.0, 0.0)
	m.ball.z = 1.0
	m._goal(0)
	var has_ripple := false
	for f: Dictionary in m.fx:
		if String(f["kind"]) == "net_ripple":
			has_ripple = true
			break
	expect(has_ripple, "Ghi bàn tạo hiệu ứng rung lưới net_ripple")
	m.ball.pos = Vector2(105.0, 34.0 + Cfg.GOAL_HALF)
	m.ball.z = 1.0
	m._woodwork()
	var has_post := false
	for f: Dictionary in m.fx:
		if String(f["kind"]) == "post_hit":
			has_post = true
			break
	expect(has_post, "Dội khung gỗ tạo hiệu ứng post_hit")
	Cfg.HALF_SECONDS = 300.0
	var full_match := Match.new()
	full_match.setup(DB.club("bra"), DB.club("ned"), DB.club("bra")["tac"], DB.club("ned")["tac"], [], [], 12)
	run_match(full_match)
	var sig_count := 0
	var skill_total := 0
	for ev: Dictionary in full_match.events:
		if String(ev["kind"]) == "skill":
			skill_total += 1
			if bool(ev.get("sig", false)):
				sig_count += 1
	print("Trận 90 phút bra-ned: tổng skill=", skill_total, " · signature=", sig_count)
	expect(sig_count >= 2 and sig_count <= 7, "Tần suất Signature skill thấp và hợp lý trong trận 90 phút (%d)" % sig_count)
	print("FLAIR CHECK: ", failures, " lỗi")
	quit(0 if failures == 0 else 1)
