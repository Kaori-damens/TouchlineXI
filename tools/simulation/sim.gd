extends MainLoop

## ═══════════════════════════════════════════════════════════════════════════
## SIM HEADLESS — chạy trận không hình để kiểm engine + cân bằng chiến thuật
## ═══════════════════════════════════════════════════════════════════════════
##   G="/c/Godot/Godot_v4.7-stable_win64_console.exe"
##   $G --headless --path . --script tools/simulation/sim.gd -- mode=match home=barca away=inter seed=3 [v]
##   $G --headless --path . --script tools/simulation/sim.gd -- mode=batch n=8 home=real away=real hs=quick_counter as=possession
##   $G --headless --path . --script tools/simulation/sim.gd -- mode=styles n=6 club=real     (mỗi lối chơi vs Cân bằng, cùng 1 đội)
##   $G --headless --path . --script tools/simulation/sim.gd -- mode=trace home=barca away=inter sec=60   (in vị trí mỗi 2 s)
## Tham số chiến thuật: hs=/as= lối chơi · hf=/af= sơ đồ · hadv=a,b / aadv=… · hl= hc= hw= hp= (line/compact/width/press)
## ⚠️ extends MainLoop (extends Node thì --script treo). Đổi class_name → --import trước.

var args := {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			var kv := a.split("=", true, 1)
			args[kv[0]] = kv[1]
		else:
			args[a] = "1"
	DB.ensure()
	if args.has("ballmodel"):
		Cfg.BALL_MODEL_VERSION = int(args["ballmodel"])
	if args.has("flair"):
		Cfg.FLAIR = args["flair"] != "0"
	var mode := String(args.get("mode", "match"))
	if args.has("forcecurl"):
		Cfg.FORCE_CURL = int(args["forcecurl"])
	if args.has("buildup"):
		Cfg.BUILDUP = args["buildup"] != "0"
	if args.has("spread"):
		Cfg.SPREAD = args["spread"] != "0"
	if args.has("calls"):
		Cfg.CALLS = args["calls"] != "0"
	if args.has("fatigue"):
		Cfg.FATIGUE = args["fatigue"] != "0"
	if args.has("combos"):
		Cfg.COMBOS = args["combos"] != "0"
	if args.has("setslow"):
		Cfg.SET_SLOW = args["setslow"] != "0"
		if not Cfg.SET_SLOW:
			# Nhịp cũ để so A/B
			Cfg.DEAD_THROW = 1.6
			Cfg.DEAD_CORNER = 2.6
			Cfg.DEAD_GOALKICK = 2.2
			Cfg.DEAD_FREEKICK = 2.6
	if args.has("rslack"):
		Cfg.RECV_SLACK = float(args["rslack"])
	if args.has("rest"):
		Cfg.RECV_EST = args["rest"] != "0"
	if args.has("recvfix"):
		Cfg.RECV_FIX = args["recvfix"] != "0"
	if args.has("widefree"):
		Cfg.WIDE_FREE = args["widefree"] != "0"
	if args.has("tacfoul"):
		Cfg.TACTICAL_FOUL = args["tacfoul"] != "0"
	if args.has("setp"):
		Cfg.SETPIECE_REAL = args["setp"] != "0"
	if args.has("slide"):
		Cfg.SLIDE_REAL = args["slide"] != "0"
	if args.has("collide"):
		Cfg.DEF_COLLIDE = args["collide"] != "0"
	if args.has("appeal"):
		Cfg.APPEAL = args["appeal"] != "0"
	if args.has("sblock"):
		Cfg.SLIDE_BLOCK = args["sblock"] != "0"
	if args.has("coverline"):
		Cfg.COVER_LINE = args["coverline"] != "0"
	if args.has("slidekeep"):
		Cfg.SLIDE_KEEP = args["slidekeep"] != "0"
	if args.has("offback"):
		Cfg.OFFSIDE_BACK = args["offback"] != "0"
	if args.has("offbackx"):
		Cfg.OFFSIDE_BACK_X = float(args["offbackx"])
	if args.has("offreal"):
		Cfg.OFFSIDE_REAL = args["offreal"] != "0"
	if args.has("backsup"):
		Cfg.BACK_SUPPORT = args["backsup"] != "0"
	if args.has("trig"):
		Cfg.PRESS_TRIG = args["trig"] != "0"
	if args.has("shadow"):
		Cfg.COVER_SHADOW = args["shadow"] != "0"
	if args.has("halfturn"):
		Cfg.HALF_TURN = args["halfturn"] != "0"
	if args.has("waste"):
		Cfg.TIME_WASTE = args["waste"] != "0"
	if args.has("homeadv"):
		Cfg.HOME_ADV = float(args["homeadv"])
	if args.has("blocks"):
		Cfg.BLOCKS = args["blocks"] != "0"
	if args.has("defclear"):
		Cfg.DEF_CLEAR = args["defclear"] != "0"
	if args.has("gkout"):
		Cfg.GK_OUT_PRESS = args["gkout"] != "0"
	if args.has("aifix"):
		Cfg.AI_FIXES = args["aifix"] != "0"
	if args.has("aicar"):
		Cfg.AI_CARRIER = args["aicar"] != "0"
	if args.has("subcap"):
		Cfg.AI_SUBCAP = args["subcap"] != "0"
	if args.has("adapt"):
		Cfg.AI_ADAPT = args["adapt"] != "0"
	if args.has("fb"):
		Cfg.FB_ACTIVE = args["fb"] != "0"
	if args.has("lead"):
		Cfg.PASS_LEAD = args["lead"] != "0"
	if args.has("presscost"):
		Cfg.PRESS_COST = args["presscost"] != "0"
	if args.has("pressgap"):
		Cfg.PRESS_GAP = args["pressgap"] != "0"
	if args.has("tiredtech"):
		Cfg.TIRED_TECH = args["tiredtech"] != "0"
	if args.has("adv"):
		Cfg.ADVANTAGE = args["adv"] != "0"
	if args.has("fkflow"):
		Cfg.FK_FLOW = args["fkflow"] != "0"
	if args.has("predict"):
		Cfg.DEF_PREDICT = args["predict"] != "0"
	if args.has("defcover"):
		Cfg.DEF_COVER = args["defcover"] != "0"
	if args.has("quick"):
		Cfg.QUICK_COMBO = args["quick"] != "0"
	if args.has("runspread"):
		Cfg.RUN_SPREAD = args["runspread"] != "0"
	if args.has("clean"):
		Cfg.CLEAN_1V1 = args["clean"] != "0"
	if args.has("flight"):
		Cfg.READ_FLIGHT = args["flight"] != "0"
	if args.has("cmask"):
		Cfg.COMBO_MASK = int(args["cmask"])
	if args.has("half"):
		Cfg.HALF_SECONDS = float(args["half"])
	match mode:
		"match":
			_one(int(args.get("seed", "1")), true)
		"batch":
			_batch()
		"styles":
			_styles()
		"trace":
			_trace()
		"shots":
			_shots()
		"shotdbg":
			_shotdbg()
		"zone":
			_zone()

func _process(_d: float) -> bool:
	return true

func _tac(prefix: String, club: Dictionary) -> Dictionary:
	var t: Dictionary = (club["tac"] as Dictionary).duplicate(true)
	if args.has(prefix + "s"):
		t["style"] = args[prefix + "s"]
	if args.has(prefix + "f"):
		t["fm"] = args[prefix + "f"]
	if args.has(prefix + "adv"):
		t["adv"] = Array(String(args[prefix + "adv"]).split(",", false))
	for k in [["l", "line"], ["c", "compact"], ["w", "width"], ["p", "press"]]:
		if args.has(prefix + String(k[0])):
			t[k[1]] = int(args[prefix + String(k[0])])
	return t

func _make(seed_: int) -> Match:
	var hc := DB.club(String(args.get("home", "barca")))
	var ac := DB.club(String(args.get("away", "inter")))
	var m := Match.new()
	m.setup(hc, ac, Coaches.tactic(_tac("h", hc), String(args.get("hcoach", "auto"))), Coaches.tactic(_tac("a", ac), String(args.get("acoach", "auto"))), [], [], seed_)
	return m

func _run(m: Match) -> void:
	var guard := 0
	while m.phase != Match.FULLTIME and guard < 200000:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
		m.step()
		guard += 1

func _one(seed_: int, verbose: bool) -> Match:
	var t0 := Time.get_ticks_msec()
	var m := _make(seed_)
	_run(m)
	var ms := Time.get_ticks_msec() - t0
	if verbose:
		for e in m.events:
			var k := String(e["kind"])
			if args.has("v") or k in ["goal", "info", "sub", "penalty", "tactic", "post", "trait"]:
				print("  ", e["min"], " (t=%.1f) " % float(e["t"]), e["text"], ("   [" + String(e["dbg"]) + "]") if e.has("dbg") else "")
		print("── %s %d - %d %s   (%.1f s máy)" % [m.teams[0].name, m.teams[0].score, m.teams[1].score, m.teams[1].name, ms / 1000.0])
		_print_stats(m)
	return m

func _print_stats(m: Match) -> void:
	var tot: float = float(m.teams[0].stats["poss"]) + float(m.teams[1].stats["poss"])
	for T: MTeam in m.teams:
		var s: Dictionary = T.stats
		print("  %-16s %s | KS %2d%% | sút %2d (%d trúng) xG %.2f | chuyền %3d/%3d (%2d%%) dài %2d/%2d khe %2d/%2d tạt %2d/%2d | tắc %2d cắt %2d | PC %2d | lỗi %d vv %d | hàng thủ TB %.1f m | thể lực TB %.0f" % [
			T.short, "%s/%s" % [String(T.tac["style"]).substr(0, 8), String(T.tac["fm"])],
			int(100.0 * float(s["poss"]) / maxf(1.0, tot)), s["sh"], s["sh_on"], s["xg"], s["pas_ok"], s["pas"],
			int(100.0 * float(s["pas_ok"]) / maxf(1.0, float(s["pas"]))), s["long_ok"], s["long"], s["through_ok"], s["through"],
			s["cross_ok"], s["cross"], s["tkl"], s["int"], s["counters"], s["fouls"], s["offsides"],
			float(s["line_sum"]) / maxf(1.0, float(s["line_n"])), T.avg_stamina()])

func _batch() -> void:
	var n := int(args.get("n", "6"))
	var agg := [{}, {}]
	var cal := {}
	var shots: Array = []
	var goals := [0, 0]
	var w := [0, 0, 0]
	var t0 := Time.get_ticks_msec()
	for i in n:
		var m := _one(100 + i, false)
		goals[0] += m.teams[0].score
		goals[1] += m.teams[1].score
		if m.teams[0].score > m.teams[1].score:
			w[0] += 1
		elif m.teams[0].score < m.teams[1].score:
			w[2] += 1
		else:
			w[1] += 1
		var tot: float = float(m.teams[0].stats["poss"]) + float(m.teams[1].stats["poss"])
		for t in 2:
			var s: Dictionary = m.teams[t].stats
			var a: Dictionary = agg[t]
			for k in s:
				a[k] = float(a.get(k, 0.0)) + float(s[k])
			a["poss%"] = float(a.get("poss%", 0.0)) + 100.0 * float(s["poss"]) / maxf(1.0, tot)
			a["sta"] = float(a.get("sta", 0.0)) + m.teams[t].avg_stamina()
		print("  trận %d: %d-%d  (chuyền %d / %d)" % [i + 1, m.teams[0].score, m.teams[1].score, int(m.teams[0].stats["pas"]), int(m.teams[1].stats["pas"])])
		shots.append_array(m.shotlog)
		for k in m.dbg:
			if String(k).begins_with("xoay_"):
				cal["#" + String(k)] = [int(cal.get("#" + String(k), [0])[0]) + int(m.dbg[k]), 0.0, 0]
		for k in m.calib:
			var c: Array = cal.get(k, [0, 0.0, 0])
			var mc: Array = m.calib[k]
			cal[k] = [int(c[0]) + int(mc[0]), float(c[1]) + float(mc[1]), int(c[2]) + int(mc[2])]
	print("%d trận (%.0f s): thắng/hoà/thua %d/%d/%d · bàn TB %.2f - %.2f" % [n, (Time.get_ticks_msec() - t0) / 1000.0, w[0], w[1], w[2], goals[0] / float(n), goals[1] / float(n)])
	for t in 2:
		_print_avg(t, agg[t], n)
	var bins := {}
	for s in shots:
		var d: float = s[1]
		var key := "<8" if d < 8 else ("8-12" if d < 12 else ("12-18" if d < 18 else ("18-25" if d < 25 else "25+")))
		var b: Array = bins.get(key, [0, 0.0, 0.0, 0.0, 0])
		b[0] = int(b[0]) + 1
		b[1] = float(b[1]) + float(s[2])
		b[2] = float(b[2]) + float(s[3])
		b[3] = float(b[3]) + float(s[4])
		b[4] = int(b[4]) + (1 if float(s[3]) > 1.2 else 0)
		bins[key] = b
	for key in ["<8", "8-12", "12-18", "18-25", "25+"]:
		if bins.has(key):
			var b: Array = bins[key]
			print("  sút %-6s: %5.1f/trận  xG TB %.2f  giữ bóng TB %.1fs (rê >1.2s: %d%%)  áp lực TB %.2f" % [key, float(b[0]) / n, float(b[1]) / float(b[0]), float(b[2]) / float(b[0]), int(100.0 * float(b[4]) / float(b[0])), float(b[3]) / float(b[0])])
	for k in cal:
		if String(k).begins_with("#"):
			print("  %-26s %.1f / trận" % [String(k).substr(1), float(cal[k][0]) / n])
			continue
		var c: Array = cal[k]
		print("  hiệu chỉnh %-8s n=%4d  P ước tính %.2f  thực tế %.2f" % [k, c[0], float(c[1]) / maxf(1.0, float(c[0])), float(c[2]) / maxf(1.0, float(c[0]))])

func _print_avg(t: int, a: Dictionary, n: int) -> void:
	var f := func(k: String) -> float: return float(a.get(k, 0.0)) / float(n)
	print("  [%s] KS %.0f%% | sút %.1f (trúng %.1f) xG %.2f | chuyền %.0f (%.0f%%) | dài %.1f (%.0f%%) | khe %.1f (%.0f%%) | tạt %.1f | tắc %.1f cắt %.1f | pressing đoạt %.1f | phản công %.1f | vv %.1f | hàng thủ %.1f m | thể lực %.0f" % [
		"Nhà" if t == 0 else "Khách", f.call("poss%"), f.call("sh"), f.call("sh_on"), f.call("xg"), f.call("pas"),
		100.0 * f.call("pas_ok") / maxf(1.0, f.call("pas")), f.call("long"), 100.0 * f.call("long_ok") / maxf(1.0, f.call("long")),
		f.call("through"), 100.0 * f.call("through_ok") / maxf(1.0, f.call("through")), f.call("cross"),
		f.call("tkl"), f.call("int"), f.call("press_win"), f.call("counters"), f.call("offsides"),
		f.call("line_sum") / maxf(1.0, f.call("line_n")), f.call("sta")])

func _styles() -> void:
	var club := String(args.get("club", "real"))
	args["home"] = club
	args["away"] = club
	var n := int(args.get("n", "4"))
	for st in Tac.STYLE_ORDER:
		args["hs"] = st
		args["as"] = String(args.get("base", "possession"))
		print("═══ %s vs %s ═══" % [st, args["as"]])
		_batch()

func _trace() -> void:
	var m := _make(int(args.get("seed", "1")))
	var sec := float(args.get("sec", "60"))
	var steps := int(sec / Cfg.DT)
	for i in steps:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
		m.step()
		if args.has("dbg") and m.phase == Match.PLAY and m.ball.owner == null and m.ball.vel.length() < 0.3 and i % 30 == 0:
			var arr: Array = m.on.duplicate()
			arr.sort_custom(func(a: MPlayer, b: MPlayer) -> bool: return a.pos.distance_to(m.ball.pos) < b.pos.distance_to(m.ball.pos))
			for k in 4:
				var q: MPlayer = arr[k]
				print("    ~ %s t%d mode=%d pos(%.1f,%.1f) tgt(%.1f,%.1f) urg %.2f kcd %.2f stun %.2f recv(%.1f,%.1f)" % [q.short, q.team, q.mode, q.pos.x, q.pos.y, q.target.x, q.target.y, q.urg, q.kick_cd, q.stun, q.recv_point.x, q.recv_point.y])
			print("    ball kind=%s pass_open=%s intended=%s path=%d dirty=%s" % [m.ball.kind, m.ball_pass_open, m.ball.intended.short if m.ball.intended else "-", m.ball.path.size(), m.ball.path_dirty])
		if i % 60 == 0:
			var o := m.ball.owner
			print("t=%5.1f %s phase=%d bóng (%.0f,%.0f,z%.1f) %s | %s" % [m.time, m.minute_str(), m.phase, m.ball.pos.x, m.ball.pos.y, m.ball.z,
				("chân " + o.short + "(" + str(o.team) + ")") if o else ("tự do " + m.ball.kind),
				"line %.0f/%.0f" % [m.teams[0].line_f, m.teams[1].line_f]])
	for e in m.events:
		print("  ", e["min"], " ", e["text"])
	_print_stats(m)


## mode=shots n=200 : sút thử từ nhiều cự ly (không hậu vệ), đo tỉ lệ vào / trúng đích / cứu thua vs xG ước tính.
func _shots() -> void:
	var n := int(args.get("n", "120"))
	var m := _make(7)
	m.phase = Match.PLAY
	var sh: MPlayer = null
	for p: MPlayer in m.teams[0].on_pitch():
		if p.role == "CF":
			sh = p
	if sh == null:
		sh = m.teams[0].on_pitch()[10]
	var gk: MPlayer = m.teams[1].gk()
	for dist in [8.0, 12.0, 16.0, 20.0, 25.0, 30.0]:
		var res := {"goal": 0, "save": 0, "off": 0, "xg": 0.0}
		for i in n:
			for p: MPlayer in m.on:
				if p != sh and p != gk:
					p.pos = Vector2(10.0, 2.0 + p.num)
					p.vel = Vector2.ZERO
			var ang := m.rng.randf_range(-0.6, 0.6)
			var gp := m.goal_pos(0)
			sh.pos = gp + Vector2(-cos(ang), sin(ang)) * dist
			sh.face = (gp - sh.pos).normalized()
			sh.vel = Vector2.ZERO
			sh.have_t = 1.0
			gk.pos = m.own_goal(1) + (sh.pos - m.own_goal(1)).normalized() * 1.5
			gk.vel = Vector2.ZERO
			gk.dive_t = 0.0
			gk.target = gk.pos
			gk.kick_cd = 0.0
			m.phase = Match.PLAY
			m.ball.owner = sh
			m.ball.pos = sh.pos
			var s0: int = m.teams[0].score
			var sv0: int = int(gk.st["saves"])
			var xg := m.shot_xg(sh, sh.pos, 0.0)
			res["xg"] = float(res["xg"]) + xg
			m.kick_shot(sh, "shot", xg)
			var k := 0
			var mind := 99.0
			var zl := -1.0
			var gkat := Vector2.ZERO
			var dvt := 0.0
			while k < 150 and m.phase == Match.PLAY and m.ball.owner == null and m.ball.vel.length() > 0.5:
				m.step()
				k += 1
				var sd := m._seg_dist(gk.pos)
				if sd < mind:
					mind = sd
					gkat = gk.pos
					dvt = gk.dive_t
					zl = m.ball.z
				if args.has("dbg") and i < 3 and dist == float(args.get("dd", "25")):
					print("     t%.2f ball(%.1f,%.1f,z%.2f) gk(%.1f,%.1f) tgt(%.1f,%.1f) dive %.2f kcd %.2f seg %.2f" % [k * Cfg.DT, m.ball.pos.x, m.ball.pos.y, m.ball.z, gk.pos.x, gk.pos.y, gk.target.x, gk.target.y, gk.dive_t, gk.kick_cd, m._seg_dist(gk.pos)])
			if m.teams[0].score > s0:
				res["goal"] += 1
				if args.has("gdbg") and dist == float(args.get("dd", "25")) and int(res["goal"]) <= 12:
					print("      GOAL: min dist to gk %.2f (z %.2f) gk at (%.1f,%.1f) dive_t %.2f reach %.2f shooter(%.1f,%.1f)" % [mind, zl, gkat.x, gkat.y, dvt, m.gk_reach(gk), sh.pos.x, sh.pos.y])
			elif int(gk.st["saves"]) > sv0:
				res["save"] += 1
			else:
				res["off"] += 1
			m.teams[0].score = s0
			m.restart = {}
		print("  %4.0f m: vào %4.1f%%  cứu %4.1f%%  chệch %4.1f%%   xG ước tính %.3f" % [dist, 100.0 * res["goal"] / n, 100.0 * res["save"] / n, 100.0 * res["off"] / n, float(res["xg"]) / n])


## mode=shotdbg : mỗi cú sút in 4 hậu vệ gần nhất (chế độ, nhãn, choáng, khoảng cách tới đích)
func _shotdbg() -> void:
	var m := _make(int(args.get("seed", "101")))
	var seen := 0
	var lim := int(args.get("lim", "12"))
	while m.phase != Match.FULLTIME and seen < lim:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
		m.step()
		if m.shotlog.size() > seen:
			seen = m.shotlog.size()
			var s: Array = m.shotlog[seen - 1]
			var sh: MPlayer = m.ball.kicker
			print("SÚT t=%.1f %s(%d) cự ly %.1f xG %.2f giữ %.1fs áp lực %.2f" % [m.time, sh.short, sh.team, s[1], s[2], s[3], s[4]])
			var arr: Array = m.teams[1 - sh.team].on_pitch().duplicate()
			arr.sort_custom(func(a: MPlayer, b: MPlayer) -> bool: return a.pos.distance_to(sh.pos) < b.pos.distance_to(sh.pos))
			for k in 4:
				var q: MPlayer = arr[k]
				print("    %s %s mode=%d tag=%s d=%.1f stun=%.2f wait=%.2f tackle_cd=%.2f tgt->sh %.1f urg %.2f" % [q.short, q.role, q.mode, q.shape_tag, q.pos.distance_to(sh.pos), q.stun, q.wait, q.tackle_cd, q.target.distance_to(sh.pos), q.urg])


## mode=zone : in thời điểm cầu thủ biên đội nhà cầm bóng ở vùng tạt (để chụp ảnh soi)
func _zone() -> void:
	var m := _make(int(args.get("seed", "1")))
	var found := 0
	var last := -10.0
	while m.phase != Match.FULLTIME and found < 6:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
		m.step()
		var o := m.ball.owner
		if o != null and o.team == 0 and m.time - last > 8.0:
			var q := m.tf(0, o.pos)
			if q.x > 70.0 and absf(q.y) > 14.0:
				last = m.time
				found += 1
				var inbox := 0
				for p: MPlayer in m.teams[0].on_pitch():
					if m.in_att_box(0, p.pos):
						inbox += 1
				print("t=%.1f %s ở (%.0f,%.0f) — trong vòng cấm: %d, vạch việt vị %.1f, hàng thủ đối phương %.1f" % [m.time, o.short, q.x, q.y, inbox, m.offside_line_f(0), m.teams[1].line_f])
