extends SceneTree

## Đo quỹ đạo thật: độ cong ngang, độ cao, knuckle lắc, dự đoán và replay.
var failures := 0

func expect(ok: bool, label_: String) -> void:
	if ok:
		print("PASS: ", label_)
	else:
		failures += 1
		push_error(label_)

func fixture() -> Match:
	var m := Match.new()
	m.setup(DB.club("mc"), DB.club("ned"), DB.club("mc")["tac"], DB.club("ned")["tac"], [], [], 7)
	m.phase = Match.PLAY
	m.time = 10
	var p: MPlayer = m.teams[0].xi[8]
	p.pos = Vector2(38, 40)
	p.face = Vector2.RIGHT
	for k in ["lpa", "lof", "cur", "fin"]:
		p.base[k] = 95
	p.refresh()
	m.ball.owner = p
	m.ball.pos = p.pos + Vector2(0.5, 0)
	m.on = [p]
	m.events.clear()
	m.fx.clear()
	return m

func trace(style: String, phase_: float = 0.0) -> Dictionary:
	var b := MBall.new()
	b.pos = Vector2.ZERO
	b.z = 0.15
	var plan := BallStyles.shot_plan(style, 32.0, 0.0, 1.1)
	b.vel = Vector2(plan["speed"], 0)
	b.dip = float(plan["dip"])
	b.knuckle = float(plan["knuckle"])
	b.rising_lift = float(plan["lift"])
	b.flight_phase = phase_
	b.vz = MBall.solve_vz_motion(b.vel.x, 27.0, b.z, float(plan["height"]), b.dip, b.knuckle, b.rising_lift, phase_)
	var points: Array = []
	var peak := 0.0
	var y_range := 0.0
	var turns := 0
	var previous_acc := 0.0
	while b.pos.x < 27.0 and points.size() < 180:
		var old_vy := b.vel.y
		b.integrate(Cfg.DT)
		var acc := b.vel.y - old_vy
		if acc * previous_acc < 0:
			turns += 1
		previous_acc = acc
		points.append(Vector3(b.pos.x, b.pos.y, b.z))
		peak = maxf(peak, b.z)
		y_range = maxf(y_range, absf(b.pos.y))
	return {"peak": peak, "lateral": y_range, "turns": turns, "vz": b.vz, "points": points, "end_z": b.z}

func _initialize() -> void:
	DB.ensure()
	var m := fixture()
	var p: MPlayer = m.on[0]
	var target := Vector2(80, 40)
	m.kick_ground(p, target, 26.0, "through", null, 0.0, -1.0)
	var origin := m.ball.pos
	var max_bend := 0.0
	var nearest := INF
	for _i in 160:
		m.ball.integrate(Cfg.DT)
		max_bend = maxf(max_bend, absf(m.ball.pos.y - origin.y))
		nearest = minf(nearest, m.ball.pos.distance_to(target))
		if m.ball.pos.x > target.x + 2.0 or m.ball.speed() < 0.1:
			break
	expect(max_bend > 4.5, "Banana sệt có độ cong ngang rõ: %.2f m" % max_bend)
	expect(nearest < 2.8, "Banana sệt đi gần điểm nhận: %.2f m" % nearest)
	expect(m.ball.z == 0.0, "Banana sệt không giả lập bằng bóng bổng")
	m = fixture()
	p = m.on[0]
	m.kick_lofted(p, target, 2.4, "lofted", null)
	max_bend = 0.0
	var max_z := 0.0
	nearest = INF
	for _i in 100:
		m.ball.integrate(Cfg.DT)
		max_bend = maxf(max_bend, absf(m.ball.pos.y - 40.0))
		max_z = maxf(max_z, m.ball.z)
		nearest = minf(nearest, m.ball.pos.distance_to(target))
		if m.ball.pos.x > target.x + 2.0:
			break
	expect(max_bend > 4.5 and max_z > 2.0, "Banana bổng có cong ngang và độ cao riêng: %.2f m / %.2f m" % [max_bend, max_z])
	expect(nearest < 3.0, "Banana bổng tới gần đích: %.2f m" % nearest)
	var normal := trace("")
	var rising := trace("rising")
	var dipping := trace("dipping")
	var knuckle := trace("knuckle")
	print("TRACE normal/rising/dipping: ", [normal["peak"], rising["peak"], dipping["peak"]], " · vz: ", [normal["vz"], rising["vz"], dipping["vz"]])
	expect(float(rising["vz"]) > 0.2, "Rising vẫn đang vút lên tại mặt phẳng khung thành")
	expect(float(dipping["peak"]) > float(normal["peak"]) + 0.4 and float(dipping["vz"]) < float(normal["vz"]) - 1.0, "Dipping vồng cao rồi cắm xuống mạnh hơn cú sút thường")
	expect(int(knuckle["turns"]) >= 2 and float(knuckle["lateral"]) > 0.08 and float(knuckle["lateral"]) < 2.0, "Knuckle đổi hướng thực tế: %d lần, biên ngang %.2f m" % [knuckle["turns"], knuckle["lateral"]])
	expect(knuckle["points"] != trace("knuckle", 1.8)["points"], "Pha knuckle khác tạo đường lắc khác")
	# Path predictor phải khớp vật lý, không chỉ vẽ vệt lệch khỏi bóng.
	var b := MBall.new()
	b.z = 0.2
	b.vel = Vector2(31, 0)
	b.vz = 5.0
	b.knuckle = 1.0
	b.rising_lift = 2.0
	b.flight_age = 0.17
	b.flight_phase = 1.4
	b.rebuild_path()
	var expected: Vector3 = b.path[5]
	for _i in 15:
		b.integrate(Cfg.DT)
	expect(Vector3(b.pos.x, b.pos.y, b.z).distance_to(expected) < 0.001, "Dự đoán quỹ đạo sao chép cả lực khí động và pha lắc")
	for style in ["knuckle", "rising", "dipping"]:
		m = fixture()
		p = m.on[0]
		p.hooks["knuckle"] = 0.0
		p.hooks["rising"] = 0.0
		p.hooks["dip"] = 0.0
		expect(BallStyles.choose(m, p, "shot", 25, 0) == "", "Không chọn kiểu sút khi thiếu trait")
		p.hooks[{"knuckle": "knuckle", "rising": "rising", "dipping": "dip"}[style]] = 1.0
		var chosen := 0
		for _attempt in 25:
			var selected := BallStyles.choose(m, p, "shot", 25, 0)
			if _attempt == 0:
				expect(selected == "" or selected == style, "Chọn đúng trait " + style)
			chosen += 1 if selected == style else 0
		expect(chosen > 0 and chosen < 25, "AI có thể chọn " + style + ", có tần suất giới hạn")
		p.pos = Vector2(78, 34)
		m.ball.pos = p.pos + Vector2(0.5, 0)
		m.kick_shot(p, "shot", -1, style)
		expect(m.ball.flight_style == style and m.ball.kind == "shot" and int(m.teams[0].stats["sh"]) == 1, style + " dùng cơ chế sút và thống kê thật")
		m.ball.reset_aero()
		expect(m.ball.knuckle == 0.0 and m.ball.rising_lift == 0.0 and m.ball.flight_style == "", "Xoá lực khí động sau khi bóng bị chạm")
	m = fixture()
	p = m.on[0]
	var gk: MPlayer = m.teams[1].gk()
	gk.base["gca"] = 5
	gk.base["gaw"] = 99
	gk.base["gre"] = 99
	gk.refresh()
	var parried := false
	for seed_ in 30:
		m.rng.seed = seed_
		m.ball.owner = null
		m.ball.pos = gk.pos
		m.ball.z = 1.0
		m.ball.vel = Vector2(30, 0)
		m.ball.kind = "shot"
		m.ball.kicker = p
		m.ball.knuckle = 1.0
		m.ball.rising_lift = 2.0
		m.ball.flight_style = "knuckle"
		m._gk_touch(gk, 0.0)
		if gk.gk_anim == "parry":
			parried = m.ball.knuckle == 0.0 and m.ball.rising_lift == 0.0
			break
	expect(parried, "Thủ môn đẩy bóng thì xoá lực knuckle/rising")
	m.ball.kind = "shot"
	m.ball.kicker = p
	m.ball.flight_style = "dipping"
	m.ball.dip = 1.6
	m._woodwork()
	expect(m.ball.dip == 0.0 and m.ball.flight_style == "", "Bóng dội khung gỗ không giữ lực cắm của cú sút cũ")
	expect(int(Replays.parse("TXI-mc-ned-7-120-s-f1").get("ball_model", 0)) == 1, "Mã f1 cũ giữ mô hình bóng cũ")
	expect(int(Replays.parse(Replays.code_of("mc", "ned", 7, 120, true)).get("ball_model", 0)) == 2, "Mã mới giữ phiên bản b2")
	# 1. Phạt góc 4 góc × 2 chân thuận: không sút thẳng ra ngoài, không nhân đôi thống kê, không gắn nhầm BANANA LOFT
	var corner_cases := [
		[0, Vector2(Cfg.L - 0.9, 0.9)],
		[0, Vector2(Cfg.L - 0.9, Cfg.W - 0.9)],
		[1, Vector2(0.9, 0.9)],
		[1, Vector2(0.9, Cfg.W - 0.9)],
	]
	var corners_ok := true
	var counts_ok := true
	var labels_ok := true
	for cc in corner_cases:
		var t_idx: int = cc[0]
		var cpos: Vector2 = cc[1]
		for foot in ["R", "L"]:
			m = fixture()
			m.teams[t_idx].tac = m.teams[t_idx].tac.duplicate()
			m.teams[t_idx].tac["style"] = "quick_counter"
			var taker: MPlayer = m.teams[t_idx].xi[8]
			taker.d = taker.d.duplicate()
			taker.d["foot"] = foot
			for sk in ["lpa", "lof", "cur", "fin"]:
				taker.base[sk] = 95
			taker.refresh()
			taker.pos = cpos - (m.goal_pos(t_idx) - cpos).normalized() * 0.5
			taker.face = (m.goal_pos(t_idx) - taker.pos).normalized()
			var mate: MPlayer = m.teams[t_idx].xi[9]
			mate.pos = m.wf(t_idx, 96.0, 0.0)
			m.on = [taker, mate]
			m.ball.owner = taker
			m.ball.pos = cpos
			m.ball.prev_pos = cpos
			Carrier._corner(m, taker)
			if int(m.teams[t_idx].stats["cross"]) != 1 or int(taker.st["pas"]) != 1:
				counts_ok = false
			if absf(m.ball.spin) <= 0.02 and m.ball.flight_style != "":
				labels_ok = false
			var reach_c := cpos.distance_to(m.ball.target) * 0.92
			for _st in int(1.2 / Cfg.DT):
				m.ball.integrate(Cfg.DT)
				if m.ball.pos.x <= 0.0 or m.ball.pos.x >= Cfg.L or m.ball.pos.y <= 0.0 or m.ball.pos.y >= Cfg.W:
					corners_ok = false
					break
				if m.ball.pos.distance_to(cpos) >= reach_c:
					break
	expect(corners_ok, "Phạt góc 4 góc × 2 chân giữ bóng trong sân")
	expect(counts_ok, "Phạt góc chỉ ghi nhận 1 đường tạt / 1 chuyền")
	expect(labels_ok, "Không gắn nhầm nhãn BANANA LOFT khi xoáy bị giảm/tắt")
	# 2. Chuyền sệt sát biên (banana_pass) & _try_curl không chọn đường cong ra ngoài sân
	var ground_cases := [
		[Vector2(104.1, 0.9), Vector2(84.0, 4.0)],
		[Vector2(40.0, 1.0), Vector2(72.0, 3.0)],
	]
	var ground_ok := true
	for gc in ground_cases:
		var g_org: Vector2 = gc[0]
		var g_tgt: Vector2 = gc[1]
		for sp_dir in [-1.0, 1.0]:
			m = fixture()
			p = m.on[0]
			p.pos = g_org
			p.face = (g_tgt - g_org).normalized()
			m.ball.pos = g_org
			m.ball.prev_pos = g_org
			m.kick_ground(p, g_tgt, 18.0, "pass", null, 0.0, sp_dir)
			var reach_g := g_org.distance_to(g_tgt) * 0.92
			for _st in int(2.0 / Cfg.DT):
				m.ball.integrate(Cfg.DT)
				if m.ball.pos.x <= 0.0 or m.ball.pos.x >= Cfg.L or m.ball.pos.y <= 0.0 or m.ball.pos.y >= Cfg.W:
					ground_ok = false
					break
				if m.ball.pos.distance_to(g_org) >= reach_g or m.ball.speed() < 0.1:
					break
	expect(ground_ok, "Chuyền sệt banana_pass sát biên giữ bóng trong sân")
	m = fixture()
	p = m.on[0]
	p.pos = Vector2(40.0, 1.0)
	var blocker: MPlayer = m.teams[1].xi[1]
	blocker.pos = Vector2(56.0, 2.0)
	var curl_res := Carrier._try_curl(m, p, Vector2(72.0, 3.0), 18.0, p.pos.distance_to(Vector2(72.0, 3.0)), 0.7)
	expect(float(curl_res[1]) <= 0.0, "Carrier._try_curl không chọn cung cong vọt ra ngoài biên (spin=%.3f)" % float(curl_res[1]))
	# 3. Ném biên xa (long_throw) không bị gắn xoáy chân / banana_loft
	m = fixture()
	p = m.on[0]
	p.pos = Vector2(88.0, 0.0)
	var box_mate: MPlayer = m.teams[0].xi[9]
	box_mate.pos = m.wf(0, 96.0, 0.0)
	m.on = [p, box_mate]
	m.ball.owner = p
	m.ball.pos = p.pos
	m.restart = {"kind": "throw", "team": 0, "pos": p.pos, "long_throw": true}
	Carrier._throw(m, p)
	expect(m.ball.spin == 0.0 and m.ball.flight_style == "", "Ném biên xa không bị gắn xoáy hay nhãn BANANA LOFT")
	# 4. Flair.owned_ball sát biên dọc giữ bóng trong sân
	m = fixture()
	p = m.on[0]
	p.pos = Vector2(50.0, 0.4)
	Flair.begin(m, p, "doubleTouch", 0.75, Vector2(0.0, -1.0), true)
	m.time += 0.2
	Flair.owned_ball(m, p)
	expect(m.ball.pos.y >= 0.3 and m.ball.pos.y <= Cfg.W - 0.3, "Flair.owned_ball sát biên không đẩy bóng ra ngoài")
	print("BALL STYLES CHECK: ", failures, " lỗi")
	quit(0 if failures == 0 else 1)
