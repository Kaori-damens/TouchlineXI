extends MainLoop

## ═══════════════════════════════════════════════════════════════════════════
## ĐO HÀNH VI CỤ THỂ (headless) — so trước/sau khi chỉnh
## ═══════════════════════════════════════════════════════════════════════════
##   G="/c/Godot/Godot_v4.7-stable_win64_console.exe"
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=roll       (bóng lăn / bay: quãng, thời gian dừng)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=longball   (người nhận bóng dài: tốc độ, đứng chờ, tỉ lệ nhận)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=gk         (thủ môn: bắt dính / đẩy / đấm / ra đón / phát bóng)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=throw      (ném biên: người ném, thời gian, cự ly, giữ bóng)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=buildup    (triển khai từ TM: phát bóng lên / ném tay — ngắn/dài, giữ bóng, vòng cấm)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=pick pairs=arsenal:bayern seeds=1-40 half=180   (tìm trận hay để quay video: đổi người dẫn, gỡ hoà, bàn đánh đầu sau tạt cánh…)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=dead       (nhịp bóng chết: thời gian chuẩn bị từng loại, % đá nhanh, tỉ lệ bóng lăn; setslow=0 để so)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=onevone    (dứt điểm 1-1: không bị ép, không ai chắn — vào / TM cứu / chệch theo cự ly + chỉ số dứt điểm)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=spread     (chạy chỗ: cặp đồng đội chồng lấn ở 1/3 cuối, số làn, vòng cấm khi tạt — club= chỉ đo 1 đội)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=tempo club=barca (nhịp chuyền: giữ bóng trước khi chuyền, % 1 chạm, chuỗi ban bật ≥ 3 đường chuyền nhanh)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=defend     (phòng ngự: khe ngang hàng thủ, khoảng trống sau lưng người áp sát, theo người chạy, kèm khi tạt, chọc khe tới chân — club= đo 1 đội phòng ngự)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=recv       (đón bóng: tới chân / hỏng bước 1 / LƯỚT QUA / bị cắt theo kiểu chuyền + tốc độ người nhận lúc bóng tới)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=combo      (phối hợp: 1-2, người thứ 3, chồng biên / bó vào trong — số lần, hoàn thành, sút + xG sau đó)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=stamina    (thể lực theo phút, tốc mất ở phút 90, hành vi + lỗi theo mức thể lực, phút thay người, bàn theo 15')
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=dup        (2 đồng đội cùng lao vào 1 bóng, hô bóng / hiểu nhầm, chất lượng tranh bóng lỏng)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=adapt      (HLV máy: số lần đổi chiến thuật / sơ đồ / thay người chiến thuật mỗi đội, tâm thế theo thời gian, lật ngược thế trận; show=3 in diễn biến 3 trận đầu; adapt=0 để so)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=gkout      (thủ môn ra khỏi vòng cấm: số lần, người ép + tốc độ, khoảng cách đối thủ lúc TM chạm bóng, giữ / mất bóng, bị chặn phá, sút / bàn sau đó; gkout=0 để so)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=defball    (hậu vệ cầm bóng ở 1/3 sân nhà: giữ bao lâu, chuyền / phá / bị tắc / ôm bóng ra biên)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=block      (dáng khối đội theo pha + vùng bóng: vạch hàng thủ, dài / ngang, tiền đạo, độ trễ + đứng yên)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=realism    (chỉ số tổng / trận so với bóng đá thật: bàn, xG, chuyển hoá, chuyền, chọc khe, tạt, lỗi, thẻ, góc, việt vị, bóng lăn, bàn theo kiểu)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=real5      (tín hiệu pressing · nhận bóng mở người / quay lưng → hành động · che đường chuyền · câu giờ · sân nhà; trig=0 shadow=0 halfturn=0 waste=0 homeadv=0 để so)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=backsup    (hàng thủ khi CB / hậu vệ biên cầm bóng ở sân nhà: tốc độ, % đứng yên, cách bóng, % đường chuyền thoáng; backsup=0 để so)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=through    (chọc khe sệt / phất vào khoảng trống: sau lưng vs trước hàng thủ, kết quả %, việt vị / trận)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=widefree   (cánh trống ở biên 1/3 cuối: % thời gian có, chuyền tới / chuyển cánh, tới chân, tạt, sút sau đó; widefree=0 để so)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=story home=bra away=ned seed=174094536 half=180   (kể lại 1 trận: bàn / thẻ / chiến thuật / thay người, thống kê, chữ trên sân, đổi người dẫn — soi trước khi quay)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=tikipick pairs=barca:liverpool seeds=1-20 half=180 top=10 [press=1] [regain=1] club=barca   (tìm pha tiki-taka đẹp kết thúc bằng bàn thắng để quay video)
##   $G --headless --path . --script tools/simulation/probe.gd -- mode=cluster    (co cụm khi cầm bóng ở sân nhà, chuyền qua lại A→B→A, chuyển cánh, lên giữa sân)
## Thêm n=… để đổi số trận (mặc định 6); seed0= đổi bộ seed (mặc định 40); buildup=0 tắt triển khai từ TM để so A/B; club=barca chỉ đo 1 đội (mode=cluster); home=barca away=inter thay cặp đấu (đổi sân xen kẽ).

var done := false
var args := {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			var kv := a.split("=", true, 1)
			args[kv[0]] = kv[1]
	DB.ensure()
	if args.has("ballmodel"):
		Cfg.BALL_MODEL_VERSION = int(args["ballmodel"])
	if args.has("flair"):
		Cfg.FLAIR = args["flair"] != "0"
	if args.has("half"):
		Cfg.HALF_SECONDS = float(args["half"])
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
	if args.has("gccd"):
		Cfg.SP_GC_CD = float(args["gccd"])
	if args.has("gcreach"):
		Cfg.SP_GOLDEN_REACH = float(args["gcreach"])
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
	match String(args.get("mode", "roll")):
		"roll":
			_roll()
		"longball":
			_longball()
		"gk":
			_gk()
		"throw":
			_throw()
		"buildup":
			_buildup()
		"cluster":
			_cluster()
		"dup":
			_dup()
		"stamina":
			_stamina_probe()
		"combo":
			_combo()
		"onevone":
			_onevone()
		"dead":
			_dead()
		"spread":
			_spread()
		"tempo":
			_tempo()
		"defend":
			_defend_probe()
		"recv":
			_recv()
		"dbgmark":
			_dbgmark()
		"replay":
			_replay_test()
		"presspick":
			_presspick()
		"escdetail":
			_escdetail()
		"lineup":
			_lineup()
		"rhythm":
			_rhythm()
		"fullback":
			_fullback()
		"adapt":
			_adapt_probe()
		"gkout":
			_gkout()
		"gkdbg":
			_gkdbg()
		"defball":
			_defball()
		"block":
			_block()
		"realism":
			_realism()
		"real5":
			_real5()
		"backsup":
			_backsup()
		"through":
			_through()
		"cornerdbg":
			_cornerdbg()
		"widefree":
			_widefree()
		"story":
			_story()
		"tikipick":
			_tikipick()
		"cornerflow":
			_cornerflow()
		"offsideback":
			_offsideback()
		"hlpick":
			_hlpick()
		"tsubasa":
			_tsubasa()
		"bluelock":
			_bluelock()
		"sppick":
			_sppick()
		"pick":
			_pick()
	done = true

func _process(_d: float) -> bool:
	return done

const PAIRS := [["barca", "inter"], ["arsenal", "real"], ["liverpool", "atletico"], ["inter", "barca"], ["atletico", "real"], ["real", "mc"]]

func _match(i: int) -> Match:
	var pr: Array = PAIRS[i % PAIRS.size()]
	if args.has("home"):
		pr = [String(args["home"]), String(args.get("away", "inter"))] if i % 2 == 0 else [String(args.get("away", "inter")), String(args["home"])]
	var hc := DB.club(pr[0])
	var ac := DB.club(pr[1])
	var m := Match.new()
	m.setup(hc, ac, _club_tac(hc, "h"), _club_tac(ac, "a"), [], [], int(args.get("seed0", "40")) + i)
	return m

func _step(m: Match) -> void:
	if m.phase == Match.HALFTIME:
		m.start_second_half()
	m.step()

# ─── Bóng lăn / bay ───────────────────────────────────────────────────────────

func _roll() -> void:
	for v0 in [6.0, 10.0, 15.0, 20.0, 25.0]:
		var b := MBall.new()
		b.pos = Vector2.ZERO
		b.vel = Vector2(v0, 0)
		var t := 0.0
		var marks := ""
		var next := 1.0
		while b.vel.length() > 0.05 and t < 20.0:
			b.integrate(Cfg.DT)
			t += Cfg.DT
			if t >= next:
				marks += "  %.0fs:%.1f" % [next, b.vel.length()]
				next += 1.0
		print("Lăn từ %4.1f m/s → dừng sau %.1f s, đi %5.1f m |%s" % [v0, t, b.pos.x, marks])
	for pr in [[20.0, 10.0], [25.0, 8.0]]:
		var b2 := MBall.new()
		b2.pos = Vector2.ZERO
		b2.vel = Vector2(float(pr[0]), 0)
		b2.vz = float(pr[1])
		b2.z = 0.1
		var t2 := 0.0
		var log := ""
		var prev_vz := b2.vz
		var n := 0
		while t2 < 8.0 and b2.vel.length() > 0.05:
			b2.integrate(Cfg.DT)
			t2 += Cfg.DT
			if prev_vz < 0.0 and b2.vz >= 0.0:
				n += 1
				if n <= 3:
					log += "  chạm đất %d ở %.0f m (%.1f m/s)" % [n, b2.pos.x, b2.vel.length()]
			prev_vz = b2.vz
		print("Bổng %.0f m/s ngang + %.0f m/s dọc:%s → dừng ở %.0f m sau %.1f s" % [pr[0], pr[1], log, b2.pos.x, t2])
	# Kiểm bộ giải: bóng bổng phải rơi đúng điểm
	for dd in [20.0, 35.0, 50.0]:
		var d: float = dd
		var T := 0.9 + d * 0.045
		var lv := MBall.solve_launch(d, T, 0.1, 0.0)
		var r := MBall._fly(lv.x, lv.y, 0.1, T)
		print("Giải bóng bổng %.0f m / %.1f s: vận tốc %.1f ngang %.1f dọc → thực tế rơi ở %.1f m (z %.2f)" % [d, T, lv.x, lv.y, r.x, r.y])

# ─── Bóng dài tới tiền đạo / cánh ─────────────────────────────────────────────

func _longball() -> void:
	var rows: Array = []
	var drows: Array = []
	var nm := int(args.get("n", "6"))
	for i in nm:
		var m := _match(i)
		var tr: Dictionary = {}
		while m.phase != Match.FULLTIME:
			var before_t := m.ball.kick_time
			_step(m)
			if m.ball.kick_time != before_t and (m.ball.kind == "lofted" or m.ball.kind == "gk") and m.ball.intended != null and m.ball.z > 0.0:
				var q: MPlayer = m.ball.intended
				if q.group() == "FW" or ["LMF", "RMF", "LWB", "RWB"].has(q.role):
					# Hậu vệ đối phương gần điểm rơi nhất (để so phản ứng 2 bên)
					var dq: MPlayer = null
					var dd := 1e9
					for o: MPlayer in m.teams[1 - q.team].on_pitch():
						if not o.is_gk and o.pos.distance_to(m.ball.target) < dd:
							dd = o.pos.distance_to(m.ball.target)
							dq = o
					tr = {"q": q, "t0": m.time, "d0": q.pos.distance_to(m.ball.target), "sp": [], "vmax": q.vmax, "dq": dq, "dsp": [], "dd0": dd}
			if not tr.is_empty():
				var q2: MPlayer = tr["q"]
				(tr["sp"] as Array).append(q2.vel.length())
				var dq2: MPlayer = tr["dq"]
				if dq2 != null:
					(tr["dsp"] as Array).append(dq2.vel.length() / dq2.vmax)
				if not m.ball_pass_open or m.ball.owner != null or m.time - float(tr["t0"]) > 5.0:
					var sp: Array = tr["sp"]
					var mx := 0.0
					var sum := 0.0
					var still := 0
					for v in sp:
						mx = maxf(mx, float(v))
						sum += float(v)
						if float(v) < 1.2:
							still += 1
					var ok: bool = m.ball.owner != null and m.ball.owner.team == q2.team
					rows.append([float(tr["d0"]), mx / float(tr["vmax"]), sum / maxf(1.0, sp.size()) / float(tr["vmax"]), still * Cfg.DT, ok, sp.size() * Cfg.DT])
					var dsp: Array = tr["dsp"]
					if not dsp.is_empty():
						var dsum := 0.0
						var dstill := 0
						for v in dsp:
							dsum += float(v)
							if float(v) < 0.15:
								dstill += 1
						var dq3: MPlayer = tr["dq"]
						var dend: float = dq3.pos.distance_to(m.ball.owner.pos) if m.ball.owner != null else dq3.pos.distance_to(m.ball.pos)
						drows.append([dsum / dsp.size(), dstill * Cfg.DT, dend, ok, float(tr["dd0"])])
					tr = {}
	var n := rows.size()
	print("Bóng dài tới tiền đạo/cánh: %d (%.1f / trận)" % [n, float(n) / nm])
	if not drows.is_empty():
		var ds := [0.0, 0.0, 0.0, 0.0, 0.0]
		for r in drows:
			ds[0] += float(r[0]); ds[1] += float(r[1]); ds[2] += float(r[2]); ds[4] += float(r[4])
		var dn := float(drows.size())
		print("  Hậu vệ gần điểm rơi nhất (lúc phất cách %.1f m): tốc độ TB %.0f%% vmax · đứng yên %.1f s · lúc bóng tới cách người nhận %.1f m" % [ds[4] / dn, 100.0 * ds[0] / dn, ds[1] / dn, ds[2] / dn])
	var bins := [["<4m", 0.0, 4.0], ["4-9m", 4.0, 9.0], ["9-15m", 9.0, 15.0], ["15-22m", 15.0, 22.0], [">22m", 22.0, 999.0]]
	for b in bins:
		var arr: Array = []
		for r in rows:
			if float(r[0]) >= float(b[1]) and float(r[0]) < float(b[2]):
				arr.append(r)
		if arr.is_empty():
			print("  điểm rơi cách người nhận %-6s: 0" % b[0])
			continue
		var a := [0.0, 0.0, 0.0, 0.0, 0.0]
		for r in arr:
			a[0] += float(r[5]); a[1] += float(r[1]); a[2] += float(r[2]); a[3] += float(r[3]); a[4] += 1.0 if bool(r[4]) else 0.0
		var c := float(arr.size())
		print("  điểm rơi cách người nhận %-6s: %3d pha (%2d%%) · bóng bay %.1fs · tốc độ đỉnh %3.0f%% · TB %3.0f%% · đứng yên %.1fs · nhận được %2d%%" % [b[0], arr.size(), int(100.0 * c / n), a[0] / c, 100.0 * a[1] / c, 100.0 * a[2] / c, a[3] / c, int(100.0 * a[4] / c)])

# ─── Thủ môn ──────────────────────────────────────────────────────────────────

func _gk() -> void:
	var nm := int(args.get("n", "6"))
	var agg := {}
	for i in nm:
		var m := _match(i)
		while m.phase != Match.FULLTIME:
			_step(m)
		for T: MTeam in m.teams:
			for k in ["gk_catch", "gk_parry", "gk_punch", "gk_claim", "gk_fumble", "gk_throw", "gk_kick", "saves", "sh_on", "sh"]:
				agg[k] = float(agg.get(k, 0.0)) + float(T.stats.get(k, 0))
			agg["goals"] = float(agg.get("goals", 0.0)) + T.score
	print("%d trận (2 thủ môn / trận), số lần mỗi trận:" % nm)
	var names := {"sh": "Cú sút", "sh_on": "Sút trúng đích", "saves": "Cứu thua", "goals": "Bàn thắng",
		"gk_catch": "Bắt dính cú sút", "gk_parry": "Đẩy cú sút ra", "gk_claim": "Ra đón / ôm bóng (tạt, bổng, chọc khe)",
		"gk_punch": "Đấm bóng bổng", "gk_fumble": "Ôm hụt (bóng bật ra)", "gk_throw": "Ném / lăn bóng phát động", "gk_kick": "Phát bóng dài"}
	for k in ["sh", "sh_on", "saves", "goals", "gk_catch", "gk_parry", "gk_claim", "gk_punch", "gk_fumble", "gk_throw", "gk_kick"]:
		print("  %-40s %5.1f" % [names[k], float(agg.get(k, 0.0)) / nm])

# ─── Ném biên ─────────────────────────────────────────────────────────────────

func _throw() -> void:
	var nm := int(args.get("n", "6"))
	var rows: Array = []
	var roles := {}
	var kinds := {}
	for i in nm:
		var m := _match(i)
		var cur: Dictionary = {}
		var pend: Dictionary = {}
		while m.phase != Match.FULLTIME:
			var was_dead := m.phase == Match.DEAD
			_step(m)
			if not was_dead and m.phase == Match.DEAD and String(m.restart.get("kind", "")) == "throw":
				var tk: MPlayer = m.restart["taker"]
				cur = {"t0": m.time, "team": int(m.restart["team"]), "run": tk.pos.distance_to(m.ball.pos) if tk else -1.0, "role": tk.role if tk else "?"}
			if was_dead and m.phase == Match.PLAY and not cur.is_empty():
				var q: MPlayer = m.ball.intended
				pend = cur.duplicate()
				pend["dead"] = m.time - float(cur["t0"])
				pend["dist"] = m.ball.pos.distance_to(m.ball.target)
				pend["has_q"] = q != null
				pend["marked"] = m.nearest_opp_dist(q.team, q.pos) if q != null else 99.0
				pend["fwd"] = m.tf(int(cur["team"]), m.ball.target).x - m.tf(int(cur["team"]), m.ball.pos).x
				pend["kind"] = m.ball.calib_kind if m.ball.calib_kind != "" else m.ball.kind
				pend["t1"] = m.time
				pend["first"] = -1
				cur = {}
			if not pend.is_empty():
				var o := m.ball.owner
				if int(pend["first"]) == -1 and o != null:
					pend["first"] = 1 if o.team == int(pend["team"]) else 0
				if m.time - float(pend["t1"]) > 6.0 or m.phase == Match.DEAD:
					pend["keep6"] = m.poss_team == int(pend["team"]) and m.phase == Match.PLAY
					if int(pend["first"]) == -1:
						pend["first"] = 2 if m.phase == Match.DEAD else 3
					rows.append(pend)
					roles[String(pend["role"])] = int(roles.get(String(pend["role"]), 0)) + 1
					pend = {}
	var n := float(maxi(1, rows.size()))
	var s := {"dead": 0.0, "run": 0.0, "dist": 0.0, "noq": 0, "marked": 0, "first": 0, "keep6": 0, "fwd": 0.0, "quick": 0}
	for r in rows:
		s["dead"] += float(r["dead"])
		s["run"] += float(r["run"])
		s["dist"] += float(r["dist"])
		s["fwd"] += float(r["fwd"])
		if not bool(r["has_q"]):
			s["noq"] += 1
		if float(r["marked"]) < 2.5:
			s["marked"] += 1
		if int(r["first"]) == 1:
			s["first"] += 1
		if bool(r["keep6"]):
			s["keep6"] += 1
		kinds[String(r["kind"])] = int(kinds.get(String(r["kind"]), 0)) + 1
	print("%d trận, %d quả ném biên (%.1f / trận)" % [nm, rows.size(), rows.size() / float(nm)])
	print("  Người ném chạy tới bóng TB %.1f m · thời gian bóng chết TB %.1f s" % [s["run"] / n, s["dead"] / n])
	print("  Cự ly ném TB %.1f m · tiến lên TB %.1f m · không nhắm ai %d%%" % [s["dist"] / n, s["fwd"] / n, int(100.0 * s["noq"] / n)])
	print("  Người nhận bị kèm sát (<2.5 m) lúc ném: %d%%" % int(100.0 * s["marked"] / n))
	print("  Đội ném chạm bóng đầu tiên: %d%% · còn giữ bóng sau 6 s: %d%%" % [int(100.0 * s["first"] / n), int(100.0 * s["keep6"] / n)])
	var oc := [0, 0, 0, 0]
	for r in rows:
		oc[clampi(int(r["first"]), 0, 3)] += 1
	print("  Kết quả chạm đầu: đồng đội %d · đối phương %d · bóng ra ngoài %d · không ai chạm %d" % [oc[1], oc[0], oc[2], oc[3]])
	print("  Kiểu ném: ", kinds)
	print("  Vai trò người ném: ", roles)

# ─── Triển khai từ thủ môn ────────────────────────────────────────────────────

## PBL = phát bóng lên, Tay = TM bắt bóng rồi ném / phát bằng tay. Đo: ngắn/dài, P ước tính, người nhận bị áp,
## giữ bóng sau 6 s, thời gian chờ phát bóng, ai còn trong vòng cấm lúc đá, khoảng cách 2 trung vệ.
func _buildup() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var pend: Array = []
		var dead_start := -1.0
		var was_gk_dead := false
		while m.phase != Match.FULLTIME:
			var gkdead := m.phase == Match.DEAD and String(m.restart.get("kind", "")) == "goalkick"
			if gkdead and not was_gk_dead:
				dead_start = m.time
			var pre := m.ball.owner
			var pre_hands := pre != null and pre.is_gk and pre.gk_hands
			_step(m)
			was_gk_dead = gkdead
			var src := ""
			if gkdead and m.phase == Match.PLAY and m.ball.owner == null:
				src = "PBL"
				add.call("PBL chờ (s)", m.time - dead_start)
			elif pre_hands and m.ball.owner == null and m.ball.kicker == pre and is_equal_approx(m.ball.kick_time, m.time):
				src = "Tay"
			if src != "":
				var k := m.ball.kicker
				var t := k.team
				var q := m.ball.intended
				var kind := "dài" if m.ball.z > 0.05 or m.ball.vz > 0.5 else "ngắn"
				add.call(src)
				add.call(src + " " + kind)
				add.call(src + " P " + kind, maxf(0.0, m.ball.est_p))
				if m.ball.est_p >= 0.0 and m.ball.est_p < 0.25:
					add.call(src + " P<25%")
				if q != null and m.nearest_opp_dist(t, q.pos) < 4.0:
					add.call(src + " áp")
				if src == "PBL":
					var cbs: Array = []
					for p: MPlayer in m.teams[t].on_pitch():
						if p.role == "CB":
							cbs.append(p)
					for o: MPlayer in m.teams[1 - t].on_pitch():
						if m.in_box(t, o.pos):
							add.call("PBL đối thủ trong vòng cấm")
					if cbs.size() >= 2:
						add.call("PBL CB cách", (cbs[0] as MPlayer).pos.distance_to((cbs[1] as MPlayer).pos))
				pend.append([m.time, t, src, kind])
			var keep: Array = []
			for e in pend:
				if m.time - float(e[0]) < 6.0:
					keep.append(e)
					continue
				var o := m.ball.owner
				var lt := m.ball.last_touch
				var tn := o.team if o != null else (lt.team if lt != null else -1)
				add.call(String(e[2]) + " #6s " + String(e[3]))
				if tn == int(e[1]) and m.phase == Match.PLAY:
					add.call(String(e[2]) + " giữ " + String(e[3]))
				elif o != null and m.tf(int(e[1]), o.pos).x < 35.0:
					add.call(String(e[2]) + " mất 1/3 nhà")
			pend = keep
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	print("%d trận" % n)
	for src in ["PBL", "Tay"]:
		var tot: float = g.call(src)
		if tot <= 0.0:
			continue
		print("  %s: %.1f/trận · ngắn %d%% · chọn đường P<25%% %d%% · người nhận bị áp (<4 m) %d%% · mất bóng ở 1/3 sân nhà %d%%" % [src, tot / n,
			int(100.0 * g.call(src + " ngắn") / tot), int(100.0 * g.call(src + " P<25%") / tot), int(100.0 * g.call(src + " áp") / tot), int(100.0 * g.call(src + " mất 1/3 nhà") / tot)])
		for kd in ["ngắn", "dài"]:
			var nk: float = g.call(src + " " + kd)
			var n6: float = g.call(src + " #6s " + kd)
			if nk > 0.0 and n6 > 0.0:
				print("     %s: P ước tính TB %.2f · còn bóng sau 6 s %d%%" % [kd, g.call(src + " P " + kd) / nk, int(100.0 * g.call(src + " giữ " + kd) / n6)])
	var pb: float = g.call("PBL")
	if pb > 0.0:
		print("  PBL: chờ TB %.1f s · đối thủ trong vòng cấm lúc đá TB %.2f · 2 trung vệ cách nhau TB %.1f m" % [g.call("PBL chờ (s)") / pb, g.call("PBL đối thủ trong vòng cấm") / pb, g.call("PBL CB cách") / pb])

# ─── Co cụm khi triển khai ở sân nhà ──────────────────────────────────────────

## club=barca → chỉ tính đội đó (cả 2 trận nhà/khách trong PAIRS)
func _club_ok(T: MTeam) -> bool:
	return not args.has("club") or String(T.club.get("key", "")) == String(args["club"])

## Người cầm bóng ở phần sân nhà (f < 50): bao nhiêu giây có ≥3 đồng đội trong 10 m (co cụm), khoảng cách TB tới
## 3 đồng đội gần nhất, số pha chuyền qua lại A→B→A trong 4 s, độ dài đường chuyền, tỉ lệ đưa bóng qua giữa sân.
func _cluster() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	var nm := 0                   # số trận có đội được đo (club=…)
	for i in n:
		var m := _match(i)
		if _club_ok(m.teams[0]) or _club_ok(m.teams[1]):
			nm += 1
		var last_pass := {}       # team → [kicker, intended, time]
		var chain := {}           # team → số đường chuyền qua lại liên tiếp giữa cùng 2 người
		var poss := {}            # pha cầm bóng bắt đầu ở 1/3 sân nhà: team → thời điểm
		var tick := 0
		while m.phase != Match.FULLTIME:
			_step(m)
			tick += 1
			var o := m.ball.owner
			# Đường chuyền mới
			if o == null and m.ball.kicker != null and is_equal_approx(m.ball.kick_time, m.time) and m.ball.intended != null and _club_ok(m.teams[m.ball.kicker.team]) \
					and (m.ball.kind == "pass" or m.ball.kind == "lofted" or m.ball.kind == "through"):
				var k := m.ball.kicker
				var kf := m.tf(k.team, k.pos).x
				if _club_ok(m.teams[k.team]):
					var lpc: Array = last_pass.get(k.team, [])
					if not lpc.is_empty() and lpc[1] == k and lpc[0] == m.ball.intended and m.time - float(lpc[2]) < 4.0:
						chain[k.team] = int(chain.get(k.team, 1)) + 1
						if int(chain[k.team]) == 3:
							add.call("qua lại 3 lần liền")
					else:
						chain[k.team] = 1
					var zone := "1/3 nhà" if kf < 35.0 else ("giữa" if kf < 70.0 else "1/3 cuối")
					add.call("Z chuyền " + zone)
					var lp0: Array = last_pass.get(k.team, [])
					if not lp0.is_empty() and lp0[1] == k and lp0[0] == m.ball.intended and m.time - float(lp0[2]) < 4.0:
						add.call("Z qua lại " + zone)
				if kf < 50.0 and _club_ok(m.teams[k.team]):
					add.call("chuyền sân nhà")
					add.call("độ dài chuyền sân nhà", k.pos.distance_to(m.ball.target))
					var lp: Array = last_pass.get(k.team, [])
					if not lp.is_empty() and lp[1] == k and lp[0] == m.ball.intended and m.time - float(lp[2]) < 4.0:
						add.call("chuyền qua lại A→B→A")
						var pk := "    qua lại %s↔%s %s" % [k.role, m.ball.intended.role, "bị ép" if m.pressure(k) > 0.4 else "thoải mái"]
						add.call(pk)
					if absf(m.tf(k.team, m.ball.target).y - m.tf(k.team, k.pos).y) > 25.0:
						add.call("chuyển cánh")
				last_pass[k.team] = [k, m.ball.intended, m.time]
			if o == null or o.is_gk or m.phase != Match.PLAY:
				continue
			var T: MTeam = m.teams[o.team]
			var of := m.tf(o.team, o.pos)
			if not _club_ok(T):
				for tt in poss.keys():
					if int(tt) != o.team:
						add.call("triển khai mất bóng")
						poss.erase(tt)
				continue
			# Pha triển khai: bắt đầu ở 1/3 sân nhà → lên được giữa sân hay mất bóng
			if of.x < 33.0 and not poss.has(o.team):
				poss[o.team] = m.time
			for tt in poss.keys():
				if int(tt) != o.team:
					add.call("triển khai mất bóng")
					poss.erase(tt)
				elif of.x > 52.0:
					add.call("triển khai lên giữa sân")
					add.call("thời gian lên giữa sân", m.time - float(poss[tt]))
					poss.erase(tt)
			if of.x >= 50.0 or tick % 3 != 0:
				continue
			add.call("mẫu sân nhà")
			var ds: Array = []
			for q: MPlayer in T.on_pitch():
				if q != o and not q.is_gk:
					ds.append(q.pos.distance_to(o.pos))
			ds.sort()
			var near10 := 0
			for d in ds:
				if float(d) < 10.0:
					near10 += 1
			if near10 >= 3:
				add.call("mẫu co cụm")
			add.call("kc 3 người gần", (float(ds[0]) + float(ds[1]) + float(ds[2])) / 3.0)
			# Bề ngang hàng thủ khi đang triển khai
			var ys: Array = []
			for q: MPlayer in T.on_pitch():
				if q.group() == "DF":
					ys.append(m.tf(o.team, q.pos).y)
			if ys.size() >= 3:
				add.call("bề ngang hàng thủ", float(ys.max()) - float(ys.min()))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var ms: float = g.call("mẫu sân nhà")
	var ps: float = g.call("chuyền sân nhà")
	n = maxi(1, nm)
	print("%d trận — người cầm bóng ở phần sân nhà:" % n)
	print("  Co cụm (≥3 đồng đội trong 10 m): %d%% thời gian · KC TB tới 3 người gần nhất %.1f m · bề ngang hàng thủ %.1f m" % [
		int(100.0 * g.call("mẫu co cụm") / maxf(1.0, ms)), g.call("kc 3 người gần") / maxf(1.0, ms), g.call("bề ngang hàng thủ") / maxf(1.0, ms)])
	print("  Chuyền ở sân nhà %.0f/trận · dài TB %.1f m · qua lại A→B→A %.1f/trận (%d%%) · chuyển cánh %.1f/trận" % [ps / n, g.call("độ dài chuyền sân nhà") / maxf(1.0, ps),
		g.call("chuyền qua lại A→B→A") / n, int(100.0 * g.call("chuyền qua lại A→B→A") / maxf(1.0, ps)), g.call("chuyển cánh") / n])
	print("  Chuỗi qua lại ≥3 đường liền (A→B→A→B) mọi vùng: %.1f/trận" % (g.call("qua lại 3 lần liền") / n))
	for z in ["1/3 nhà", "giữa", "1/3 cuối"]:
		print("  Vùng %s: chuyền %.0f/trận · qua lại A→B→A %.1f/trận" % [z, g.call("Z chuyền " + z) / n, g.call("Z qua lại " + z) / n])
	var pks: Array = []
	for kk in c.keys():
		if String(kk).begins_with("    qua lại"):
			pks.append([c[kk], kk])
	pks.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for i2 in mini(6, pks.size()):
		print("%s: %.1f/trận" % [pks[i2][1], float(pks[i2][0]) / n])
	var up: float = g.call("triển khai lên giữa sân")
	var lost: float = g.call("triển khai mất bóng")
	print("  Pha triển khai từ 1/3 sân nhà: lên giữa sân %d%% (TB %.1f s) · mất bóng trước đó %d%% · %.1f pha/trận" % [int(100.0 * up / maxf(1.0, up + lost)),
		g.call("thời gian lên giữa sân") / maxf(1.0, up), int(100.0 * lost / maxf(1.0, up + lost)), (up + lost) / n])

# ─── Tranh bóng trùng (hô bóng) ───────────────────────────────────────────────

## Pha 2 đồng đội cùng lao vào 1 bóng: cả 2 đang CHASE/RECEIVE/PRESS (hoặc TM ra đón), trong 8 m quanh bóng, đang chạy,
## đích cách nhau < 3 m. Kèm chất lượng tranh bóng lỏng: thời gian tới khi có người cầm, tỉ lệ đội có người gần hơn giành được.
func _dup() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var prev_dup := {}
		var loose_t := -1.0
		var loose_near := -1
		while m.phase != Match.FULLTIME:
			_step(m)
			if m.phase != Match.PLAY:
				loose_t = -1.0
				continue
			add.call("tick")
			for T: MTeam in m.teams:
				var act: Array = []
				for p: MPlayer in T.on_pitch():
					var going := p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE or p.mode == MPlayer.PRESS or (p.is_gk and p.shape_tag == "Ra đón bóng" and p.urg >= 1.0)
					# Bỏ qua người đang trong thời gian phản ứng (còn trôi theo quán tính, chưa chọn hướng)
					if going and p.wait <= 0.0 and p.pos.distance_to(m.ball.pos) < 8.0 and p.vel.length() > 2.0:
						act.append(p)
				for a in act.size():
					for b in range(a + 1, act.size()):
						var pa: MPlayer = act[a]
						var pb: MPlayer = act[b]
						if pa.target.distance_to(pb.target) < 3.0:
							add.call("dup tick")
							var pk := str(pa.get_instance_id()) + "_" + str(pb.get_instance_id())
							if not prev_dup.has(pk) or m.time - float(prev_dup[pk]) > 1.0:
								add.call("dup")
								var ma := _mode_name(pa)
								var mb := _mode_name(pb)
								add.call("  " + (ma + "+" + mb if ma <= mb else mb + "+" + ma))
							prev_dup[pk] = m.time
			# Bóng lỏng (không phải đường chuyền đang đi): ai giành được, mất bao lâu
			var o := m.ball.owner
			if o == null and not m.ball_pass_open and loose_t < 0.0:
				loose_t = m.time
				var dn := [INF, INF]
				for p: MPlayer in m.on:
					dn[p.team] = minf(dn[p.team], p.pos.distance_to(m.ball.pos))
				loose_near = 0 if dn[0] < dn[1] else 1
			elif o != null and loose_t >= 0.0:
				add.call("bóng lỏng")
				add.call("bóng lỏng thời gian", m.time - loose_t)
				if o.team == loose_near:
					add.call("bóng lỏng đội gần hơn giành")
				loose_t = -1.0
		add.call("hô", float(m.dbg.get("ho_bong", 0)))
		add.call("hiểu nhầm", float(m.dbg.get("hieu_nham", 0)))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	print("%d trận — tranh bóng trùng: %.1f pha/trận (%.2f%% thời gian bóng sống) · hô bóng %.0f/trận · hiểu nhầm %.1f/trận" % [n, g.call("dup") / n,
		100.0 * g.call("dup tick") / maxf(1.0, g.call("tick")), g.call("hô") / n, g.call("hiểu nhầm") / n])
	var ks: Array = []
	for k in c.keys():
		if String(k).begins_with("  "):
			ks.append([c[k], k])
	ks.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for e in ks:
		print("   %-22s %.1f/trận" % [String(e[1]).strip_edges(), float(e[0]) / n])
	var nl: float = g.call("bóng lỏng")
	print("  Bóng lỏng: %.0f/trận · tới khi có người cầm TB %.2f s · đội có người gần hơn giành được %d%%" % [nl / n, g.call("bóng lỏng thời gian") / maxf(1.0, nl), int(100.0 * g.call("bóng lỏng đội gần hơn giành") / maxf(1.0, nl))])

func _mode_name(p: MPlayer) -> String:
	if p.is_gk:
		return "TM"
	return ["SHAPE", "PRESS", "CHASE", "RECEIVE", "RUN", "CARRY", "SET", "MARK"][p.mode]

# ─── Thể lực ──────────────────────────────────────────────────────────────────

## Thể lực theo phút / nhóm vị trí, tốc tối đa mất đi ở phút 90, và hành vi theo mức thể lực (≥70 / 50–70 / 35–50 / <35):
## nước rút, tham gia pressing, khởi động chạy chỗ, chuyền thành công, đỡ bước 1 hỏng. Kèm phút thay người + bàn theo 15 phút.
func _sta_band(p: MPlayer) -> String:
	return "≥70" if p.stamina >= 70.0 else ("50–70" if p.stamina >= 50.0 else ("35–50" if p.stamina >= 35.0 else "<35"))

func _stamina_probe() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var starters := {}
		var fresh := {}
		for T: MTeam in m.teams:
			if not _club_ok(T):
				continue
			for p: MPlayer in T.on_pitch():
				starters[p] = true
		for p: MPlayer in m.on:
			fresh[p] = p.vmax
		var last_min := -1
		var was_run := {}
		var pend: Array = []         # [kicker team, band]
		var score := [0, 0]
		while m.phase != Match.FULLTIME:
			_step(m)
			for t in 2:
				if m.teams[t].score > score[t]:
					score[t] = m.teams[t].score
					add.call("bàn phút %d-%d" % [mini(5, m.minute() / 15) * 15, mini(5, m.minute() / 15) * 15 + 15])
			if m.phase != Match.PLAY:
				continue
			# Chuyền: chấm thành công khi người cầm tiếp theo cùng đội
			var o := m.ball.owner
			if o != null and not pend.is_empty():
				add.call("chuyền " + String(pend[1]))
				if o.team == int(pend[0]):
					add.call("chuyền ok " + String(pend[1]))
				pend = []
			if o == null and m.ball.kicker != null and is_equal_approx(m.ball.kick_time, m.time) and m.ball.intended != null \
					and (m.ball.kind == "pass" or m.ball.kind == "lofted" or m.ball.kind == "through"):
				pend = [m.ball.kicker.team, _sta_band(m.ball.kicker)]
			for p: MPlayer in m.on:
				if p.is_gk or not _club_ok(m.teams[p.team]):
					continue
				if not fresh.has(p):
					fresh[p] = p.vmax
				var bd := _sta_band(p)
				add.call("t " + bd)
				if p.vel.length() > p.vmax * 0.85:
					add.call("nước rút " + bd)
				if p.mode == MPlayer.PRESS:
					add.call("pressing " + bd)
				var run := p.mode == MPlayer.RUN
				if run and not bool(was_run.get(p, false)):
					add.call("chạy chỗ " + bd)
				was_run[p] = run
			var mn := m.minute()
			if mn != last_min and mn in [30, 45, 60, 75, 89]:
				last_min = mn
				for p in starters:
					var pp: MPlayer = p
					if not pp.on:
						continue
					var g := "GK" if pp.is_gk else pp.group()
					add.call("sta %s|%d" % [g, mn], pp.stamina)
					add.call("#sta %s|%d" % [g, mn])
					if mn == 89:
						# Tốc thật lúc chạy hết sức so với đầu trận
						add.call("vmax %s" % g, 1.0 - pp.vmax / float(fresh[pp]))
						add.call("#vmax %s" % g)
		for t in 2:
			for p: MPlayer in m.teams[t].squad:
				if p.sub_min > 0:
					add.call("thay người phút", float(p.sub_min))
					add.call("#thay")
		for k in m.dbg:
			if String(k).begins_with("ctl_") and String(k).contains("sta"):
				add.call(String(k), float(m.dbg[k]))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	print("%d trận — thể lực TB cầu thủ đá chính còn trên sân:" % n)
	for gr in ["DF", "MF", "FW", "GK"]:
		var line := "   %-3s" % gr
		for mn in [30, 45, 60, 75, 89]:
			line += "   %d': %4.0f" % [mn + 1, g.call("sta %s|%d" % [gr, mn]) / maxf(1.0, g.call("#sta %s|%d" % [gr, mn]))]
		line += "   | tốc tối đa phút 90 giảm %.1f%%" % (100.0 * g.call("vmax %s" % gr) / maxf(1.0, g.call("#vmax %s" % gr)))
		print(line)
	print("  Theo mức thể lực:        nước rút   pressing   chạy chỗ/phút   chuyền ok   đỡ hỏng   (thời gian)")
	var per_min := 2700.0 / Cfg.HALF_SECONDS / 60.0 * Cfg.DT    # phút đồng hồ / tick
	for bd in ["≥70", "50–70", "35–50", "<35"]:
		var tt: float = g.call("t " + bd)
		if tt <= 0.0:
			continue
		print("   %-6s                  %5.1f%%     %5.1f%%       %.2f          %3d%%       %4.1f%%    %.0f%%" % [bd, 100.0 * g.call("nước rút " + bd) / tt, 100.0 * g.call("pressing " + bd) / tt,
			g.call("chạy chỗ " + bd) / (tt * per_min), int(100.0 * g.call("chuyền ok " + bd) / maxf(1.0, g.call("chuyền " + bd))),
			100.0 * g.call("ctl_fail_sta" + bd) / maxf(1.0, g.call("ctl_n_sta" + bd)), 100.0 * tt / maxf(1.0, g.call("t ≥70") + g.call("t 50–70") + g.call("t 35–50") + g.call("t <35"))])
	print("  Thay người: %.1f/trận, phút TB %.0f" % [g.call("#thay") / n, g.call("thay người phút") / maxf(1.0, g.call("#thay"))])
	var tot := 0.0
	for k in c.keys():
		if String(k).begins_with("bàn phút"):
			tot += float(c[k])
	var line2 := "  Bàn theo 15 phút (%.1f/trận):" % (tot / n)
	for s in [0, 15, 30, 45, 60, 75]:
		line2 += "  %d–%d' %d%%" % [s, s + 15, int(100.0 * g.call("bàn phút %d-%d" % [s, s + 15]) / maxf(1.0, tot))]
	print(line2)

# ─── Phối hợp tấn công ────────────────────────────────────────────────────────

## Mỗi kiểu phối hợp (1-2, người thứ 3, chồng biên, bó vào trong): số lần khởi động, hoàn thành (người chạy nhận được bóng),
## cú sút trong 6 s sau đó + xG. Kèm bàn / xG / sút toàn trận để so A/B (combos=0).
func _combo() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		while m.phase != Match.FULLTIME:
			_step(m)
		for k in m.dbg:
			if String(k).begins_with("combo_"):
				add.call(String(k), float(m.dbg[k]))
		for T: MTeam in m.teams:
			add.call("bàn", float(T.score))
			add.call("xg", float(T.stats["xg"]))
			add.call("sút", float(T.stats["sh"]))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	print("%d trận — bàn %.2f · xG %.2f · sút %.1f (2 đội / trận)" % [n, g.call("bàn") / n, g.call("xg") / n, g.call("sút") / n])
	print("  Nghi binh: hậu vệ cắn câu %.1f/trận (trên %.1f lần nghi binh)" % [g.call("combo_bite") / n, g.call("combo_decoy_start") / n])
	var names := {"wall": "1-2", "third": "Người thứ 3", "overlap": "Chồng biên", "underlap": "Bó vào trong", "gap": "Nghi binh→khe", "rot": "Xoay vị trí"}
	for k in ["wall", "third", "overlap", "underlap", "gap", "rot"]:
		var st: float = g.call("combo_%s_start" % k)
		var ok: float = g.call("combo_%s_ok" % k)
		var sh: float = g.call("combo_shot_%s" % k)
		print("  %-13s khởi động %5.1f/trận · được chuyền tới %4.1f · hoàn thành %4.1f/trận (%2d%%) · sút sau đó %.1f/trận · xG %.2f/trận" % [String(names[k]), st / n,
			g.call("combo_%s_pass" % k) / n, ok / n, int(100.0 * ok / maxf(1.0, st)), sh / n, g.call("combo_xg_%s" % k) / 1000.0 / n])

# ─── Đối mặt thủ môn (1-1) ────────────────────────────────────────────────────

## Cú sút không bị áp sát (ép < 0.2) và không có hậu vệ nào chắn giữa người sút – khung thành: kết quả theo cự ly + chỉ số
## dứt điểm (vào / TM cứu / chệch khung / khác), xG mô hình, TM lao ra bao xa. Đo cả 3 bộ seed nếu muốn (seed0=).
func _onevone() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var tr: Dictionary = {}
		while m.phase != Match.FULLTIME:
			var before := m.ball.kick_time
			var sc := [m.teams[0].score, m.teams[1].score]
			_step(m)
			if m.ball.kick_time != before and m.ball.kind == "shot" and m.ball.kicker != null and tr.is_empty():
				var p := m.ball.kicker
				var gp := m.goal_pos(p.team)
				var free := m.pressure(p) < 0.2
				for o: MPlayer in m.teams[1 - p.team].on_pitch():
					if not o.is_gk and o.pos.distance_to(gp) < p.pos.distance_to(gp) and m._point_line_dist(o.pos, p.pos, gp) < 2.0:
						free = false
				if free:
					var ogk: MPlayer = m.teams[1 - p.team].gk()
					var dist := p.pos.distance_to(gp)
					var db := "<10m" if dist < 10.0 else ("10-14m" if dist < 14.0 else ("14-18m" if dist < 18.0 else "18m+"))
					var fb := "fin90+" if p.e("fin") >= 90.0 else ("fin80-90" if p.e("fin") >= 80.0 else "fin<80")
					tr = {"t": p.team, "t0": m.time, "keys": [db, fb, "all"], "gk": ogk}
					for k in tr["keys"]:
						add.call(k + " n")
						add.call(k + " xg", m.ball.shot_xg)
					if ogk != null:
						add.call("gk lao ra (m)", m.tf(ogk.team, ogk.pos).x)
					add.call("#gk")
			if not tr.is_empty():
				var t: int = tr["t"]
				var res := ""
				if m.teams[t].score > int(sc[t]):
					res = "vào"
				elif m.ball.last_touch == tr["gk"] and m.ball.last_touch != null:
					res = "TM cứu"
				elif m.phase == Match.DEAD:
					res = "chệch"
				elif m.time - float(tr["t0"]) > 2.5:
					res = "khác"
				if res != "":
					for k in tr["keys"]:
						add.call(k + " " + res)
					tr = {}
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	print("%d trận — cú sút 1-1 (không bị ép, không ai chắn): %.1f/trận · TM đứng cách vạch TB %.1f m" % [n, g.call("all n") / n, g.call("gk lao ra (m)") / maxf(1.0, g.call("#gk"))])
	for k in ["<10m", "10-14m", "14-18m", "18m+", "fin90+", "fin80-90", "fin<80", "all"]:
		var nn: float = g.call(k + " n")
		if nn <= 0.0:
			continue
		print("  %-9s %4d cú · vào %2d%% · TM cứu %2d%% · chệch khung %2d%% · khác %2d%% · xG TB %.2f" % [k, int(nn), int(100.0 * g.call(k + " vào") / nn),
			int(100.0 * g.call(k + " TM cứu") / nn), int(100.0 * g.call(k + " chệch") / nn), int(100.0 * g.call(k + " khác") / nn), g.call(k + " xg") / nn])

# ─── Nhịp bóng chết ───────────────────────────────────────────────────────────

## Mỗi loại bóng chết: số lần / trận, thời gian chuẩn bị TB (giây mô phỏng → giây đồng hồ trận), % đá nhanh; tỉ lệ thời gian bóng lăn.
func _dead() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var t0 := -1.0
		var kind := ""
		var quick := false
		while m.phase != Match.FULLTIME:
			var was_dead := m.phase == Match.DEAD
			if was_dead and t0 < 0.0:
				t0 = m.time
				kind = String(m.restart.get("kind", ""))
			_step(m)
			if m.phase == Match.PLAY:
				add.call("tick bóng lăn")
			add.call("tick")
			if was_dead and m.phase == Match.PLAY and t0 >= 0.0:
				add.call(kind + " n")
				add.call(kind + " t", m.time - t0)
				t0 = -1.0
				quick = false
		add.call("throw nhanh", float(m.teams[0].stats["throws_quick"]) + float(m.teams[1].stats["throws_quick"]))
		add.call("freekick nhanh", float(m.dbg.get("da_phat_nhanh", 0)))
		add.call("còi", float(m.dbg.get("coi", 0)))
		for T: MTeam in m.teams:
			add.call("phạm lỗi", float(T.stats["fouls"]))
		for k in ["loi_the", "loi_the_quay_lai", "loi_the_thanh"]:
			add.call("dbg " + k, float(m.dbg.get(k, 0)))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var gs := 2700.0 / Cfg.HALF_SECONDS
	print("%d trận — bóng lăn %d%% thời gian · tiếng còi %.1f/trận" % [n, int(100.0 * g.call("tick bóng lăn") / maxf(1.0, g.call("tick"))), g.call("còi") / n])
	print("  Phạm lỗi %.1f/trận · cho lợi thế %.1f (thành %.1f · quay lại thổi %.1f)" % [g.call("phạm lỗi") / n, g.call("dbg loi_the") / n, g.call("dbg loi_the_thanh") / n, g.call("dbg loi_the_quay_lai") / n])
	for k in ["throw", "goalkick", "corner", "freekick", "penalty", "kickoff"]:
		var nn: float = g.call(k + " n")
		if nn <= 0.0:
			continue
		print("  %-9s %5.1f/trận · chuẩn bị TB %.1f s mô phỏng (≈ %.0f s đồng hồ trận) · đá nhanh %d%%" % [k, nn / n, g.call(k + " t") / nn, g.call(k + " t") / nn * gs, int(100.0 * g.call(k + " nhanh") / nn)])

# ─── Tìm trận hay để quay video ──────────────────────────────────────────────

## Chạy nhiều trận (pairs=a:b,c:d · seeds=1-40 · half=180) và in 1 dòng/trận: tỉ số, số lần đổi người dẫn / gỡ hoà, bàn muộn,
## bàn đánh đầu sau quả tạt của hậu vệ biên / cánh, số quả tạt + dòng thời gian bàn thắng. Cấu hình giống chế độ 2 HLV máy.
func _pick() -> void:
	var pairs: Array = []
	for pr in String(args.get("pairs", "arsenal:bayern")).split(","):
		pairs.append(pr.split(":"))
	var sr := String(args.get("seeds", "1-20")).split("-")
	var wide := ["LB", "RB", "LWB", "RWB", "LWF", "RWF", "LMF", "RMF"]
	for pr in pairs:
		var hc := DB.club(String(pr[0]))
		var ac := DB.club(String(pr[1]))
		for sd in range(int(sr[0]), int(sr[1]) + 1):
			var m := Match.new()
			m.setup(hc, ac, _club_tac(hc, "h"), _club_tac(ac, "a"), [], [], sd)
			var sc := [0, 0]
			var prev_leader := 0
			var lead_changes := 0
			var equalizers := 0
			var late := 0
			var hdr := 0
			var hdr_all := 0
			var last_cross: Array = []
			var tl: Array = []
			while m.phase != Match.FULLTIME:
				if m.phase == Match.HALFTIME:
					m.start_second_half()
				var bk := m.ball.kick_time
				m.step()
				if m.ball.kick_time != bk and m.ball.kind == "cross" and m.ball.kicker != null:
					last_cross = [m.ball.kicker, m.time]
				for t in 2:
					if m.teams[t].score <= int(sc[t]):
						continue
					sc[t] = m.teams[t].score
					var mn := m.minute()
					# Loại bàn đọc từ sự kiện bàn thắng (bóng bị đặt lại để giao bóng ngay trong cùng bước)
					var gkind := ""
					for ei in range(m.events.size() - 1, -1, -1):
						var ev: Dictionary = m.events[ei]
						if String(ev["kind"]) == "goal":
							var dbs := String(ev.get("dbg", ""))
							if dbs.begins_with("kind="):
								gkind = dbs.substr(5, dbs.find(" ") - 5)
							break
					var tag := ""
					var from_wing: bool = not last_cross.is_empty() and (last_cross[0] as MPlayer).team == t \
						and m.time - float(last_cross[1]) < 5.0 and wide.has((last_cross[0] as MPlayer).role)
					if gkind == "header":
						hdr_all += 1
						if from_wing:
							hdr += 1
							tag = "Đ←" + (last_cross[0] as MPlayer).role
						else:
							tag = "đầu"
					tl.append("%d'%s%s" % [mn + 1, m.teams[t].short, ("(" + tag + ")") if tag != "" else ""])
					var nl := signi(int(sc[0]) - int(sc[1]))
					if nl == 0:
						equalizers += 1
					elif prev_leader != 0 and nl != prev_leader:
						lead_changes += 1
					if nl != 0:
						prev_leader = nl
					if mn >= 75:
						late += 1
			var crosses := int(m.teams[0].stats["cross"]) + int(m.teams[1].stats["cross"])
			print("PICK %s %s %d | %d-%d | đổi dẫn %d · gỡ hoà %d · bàn muộn %d · đầu←tạt cánh %d · đầu %d · tạt %d | %s" % [pr[0], pr[1], sd, sc[0], sc[1],
				lead_changes, equalizers, late, hdr, hdr_all, crosses, " ".join(tl)])

# ─── Chạy chỗ khi tấn công: chồng lấn / làn / vòng cấm khi tạt ────────────────

## Mỗi 0.5 s khi 1 đội cầm bóng ở phần sân đối phương: cặp đồng đội (không tính TM, người cầm bóng) ở 1/3 cuối
## đứng < 5 m / điểm đến < 4 m (cùng lao về 1 điểm), số làn dọc được dùng (5 làn), nhãn chạy chỗ.
## Lúc có quả tạt: khoảng cách gần nhất giữa các người trong vòng cấm + phân bố cột gần / giữa / cột xa / ngoài vòng cấm.
func _spread() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	var tags := {}
	var pairs := {}
	for i in n:
		var m := _match(i)
		var tick := 0
		while m.phase != Match.FULLTIME:
			var bk := m.ball.kick_time
			_step(m)
			tick += 1
			if m.phase != Match.PLAY:
				continue
			# Quả tạt vừa đá: soi vòng cấm
			if m.ball.kick_time != bk and m.ball.kind == "cross" and m.ball.kicker != null:
				var T: MTeam = m.teams[m.ball.kicker.team]
				if _club_ok(T):
					var box: Array = []
					for p: MPlayer in T.on_pitch():
						var tg := m.tf(T.idx, p.shape_target if p.mode != MPlayer.CHASE else p.pos)
						if tg.x > 82.0 and absf(tg.y) < 22.0 and p != m.ball.kicker:
							box.append(tg)
					add.call("tạt")
					add.call("tạt người", float(box.size()))
					var side := signf(m.tf(T.idx, m.ball.kicker.pos).y)
					for a: Vector2 in box:
						var md := 99.0
						for b: Vector2 in box:
							if a != b:
								md = minf(md, a.distance_to(b))
						add.call("tạt cặp<3", 1.0 if md < 3.0 else 0.0)
						add.call("tạt cặp<5", 1.0 if md < 5.0 else 0.0)
						var zone := "ngoài vòng cấm" if a.x < 88.5 else ("cột gần" if a.y * side > 3.0 else ("cột xa" if a.y * side < -3.0 else "giữa"))
						add.call("vùng " + zone)
			if tick % 15 != 0:
				continue
			var own := m.ball.owner
			var ti := own.team if own != null else (m.ball.kicker.team if m.ball_pass_open and m.ball.kicker != null else -1)
			if ti < 0:
				continue
			var A: MTeam = m.teams[ti]
			if not _club_ok(A):
				continue
			if m.tf(ti, m.ball.pos).x < 55.0:
				continue
			var pts: Array = []
			var tgs: Array = []
			var who: Array = []
			var lanes := {}
			for p: MPlayer in A.on_pitch():
				if p.is_gk or p == own:
					continue
				var pf := m.tf(ti, p.pos)
				if pf.x < 66.0:
					continue
				pts.append(pf)
				tgs.append(m.tf(ti, p.shape_target))
				who.append(_mode_name(p) + ":" + p.shape_tag)
				lanes[clampi(int(floor((pf.y + 32.0) / 13.0)), 0, 4)] = true
				if p.mode == MPlayer.RUN or p.late_t > 0.0:
					tags[p.shape_tag] = int(tags.get(p.shape_tag, 0)) + 1
			for side in [-1.0, 1.0]:
				var fbp: Array = []
				var wp: Array = []
				for q: MPlayer in A.on_pitch():
					var qf := m.tf(ti, q.pos)
					if qf.y * side < 20.0 or qf.x < 45.0:
						continue
					if ["LB", "RB", "LWB", "RWB"].has(q.role):
						fbp.append(qf)
					elif ["LWF", "RWF", "LMF", "RMF"].has(q.role):
						wp.append(qf)
				for a2: Vector2 in fbp:
					for b2: Vector2 in wp:
						if a2.distance_to(b2) < 8.0:
							add.call("cặp biên")
			add.call("mẫu")
			add.call("người 1/3 cuối", float(pts.size()))
			add.call("làn", float(lanes.size()))
			for a in pts.size():
				for b in range(a + 1, pts.size()):
					if (pts[a] as Vector2).distance_to(pts[b]) < 5.0:
						add.call("cặp đứng<5")
						var ta := String(who[a])
						var tb := String(who[b])
						var key := (ta + " | " + tb) if ta < tb else (tb + " | " + ta)
						pairs[key] = int(pairs.get(key, 0)) + 1
					if (tgs[a] as Vector2).distance_to(tgs[b]) < 4.0:
						add.call("cặp đích<4")
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var ms := maxf(1.0, g.call("mẫu"))
	print("%d trận — %d mẫu (mỗi 0.5 s, đội cầm bóng ở phần sân đối phương)" % [n, int(ms)])
	print("  1/3 cuối: %.1f người · %.2f / 5 làn dọc · cặp đứng < 5 m %.2f / mẫu · cặp cùng điểm đến < 4 m %.2f / mẫu" % [
		g.call("người 1/3 cuối") / ms, g.call("làn") / ms, g.call("cặp đứng<5") / ms, g.call("cặp đích<4") / ms])
	print("  Hậu vệ biên + người chạy cánh cùng phía chồng nhau (< 8 m, cả 2 sát biên): %.3f / mẫu" % (g.call("cặp biên") / ms))
	var nt := maxf(1.0, g.call("tạt người"))
	print("  Tạt: %.1f / trận · %.1f người trong / quanh vòng cấm · có đồng đội < 3 m: %d%% · < 5 m: %d%%" % [g.call("tạt") / n,
		g.call("tạt người") / maxf(1.0, g.call("tạt")), int(100.0 * g.call("tạt cặp<3") / nt), int(100.0 * g.call("tạt cặp<5") / nt)])
	var zs := []
	for z in ["cột gần", "giữa", "cột xa", "ngoài vòng cấm"]:
		zs.append("%s %d%%" % [z, int(100.0 * g.call("vùng " + z) / nt)])
	print("  Vùng đứng khi tạt: " + " · ".join(zs))
	var tk := tags.keys()
	tk.sort_custom(func(a, b) -> bool: return int(tags[a]) > int(tags[b]))
	var tot := 0
	for k in tk:
		tot += int(tags[k])
	var parts := []
	for k in tk.slice(0, 10):
		parts.append("%s %d%%" % [k, int(100.0 * tags[k] / maxf(1.0, tot))])
	print("  Nhãn chạy chỗ (1/3 cuối): " + " · ".join(parts))
	if args.has("pairs"):
		var pk := pairs.keys()
		pk.sort_custom(func(a, b) -> bool: return int(pairs[a]) > int(pairs[b]))
		for k in pk.slice(0, 12):
			print("    cặp sát: %-60s %d" % [k, int(pairs[k])])

# ─── Nhịp chuyền / ban bật ────────────────────────────────────────────────────

## Mỗi đường chuyền (sệt / chọc khe / bổng) của đội được đo: giữ bóng bao lâu trước khi chuyền (have_t), % 1 chạm (< 0.5 s),
## % ≤ 1 s; chuỗi ban bật = ≥ 3 đường chuyền liên tiếp thành công, mỗi người giữ ≤ 1.2 s (đếm theo trận / đội).
## Lọc 1 đội bằng club=barca. Bộ đếm combo_* như mode=combo.
func _tempo() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	var teams_n := 0
	for i in n:
		var m := _match(i)
		var chain := [0, 0]
		var last_kick := -1.0
		var pending: MPlayer = null
		var pending_quick := false
		for T: MTeam in m.teams:
			if _club_ok(T):
				teams_n += 1
		while m.phase != Match.FULLTIME:
			var bk := m.ball.kick_time
			var kicker_before := m.ball.owner
			var hold := kicker_before.have_t if kicker_before != null else 0.0
			_step(m)
			# Người nhận bóng từ đường chuyền đang chờ
			if pending != null and m.ball.owner != null:
				var ti := pending.team
				if m.ball.owner.team == ti and m.ball.owner != pending:
					if pending_quick:
						chain[ti] += 1
					else:
						if chain[ti] >= 3 and _club_ok(m.teams[ti]):
							add.call("chuỗi")
							add.call("chuỗi dài", float(chain[ti]))
						chain[ti] = 0
				else:
					if chain[ti] >= 3 and _club_ok(m.teams[ti]):
						add.call("chuỗi")
						add.call("chuỗi dài", float(chain[ti]))
					chain[ti] = 0
				pending = null
			if m.ball.kick_time != bk and m.ball.kicker != null and kicker_before == m.ball.kicker:
				var k := String(m.ball.kind)
				if ["pass", "through", "lofted"].has(k) and _club_ok(m.teams[m.ball.kicker.team]):
					add.call("chuyền")
					add.call("giữ", hold)
					add.call("1 chạm", 1.0 if hold < 0.5 else 0.0)
					add.call("≤1s", 1.0 if hold <= 1.0 else 0.0)
					add.call("≥2.5s", 1.0 if hold >= 2.5 else 0.0)
					if m.tf(m.ball.kicker.team, m.ball.kicker.pos).x > 50.0:
						add.call("chuyền ½ trên")
						add.call("1 chạm ½ trên", 1.0 if hold < 0.5 else 0.0)
				pending = m.ball.kicker
				pending_quick = hold <= 1.2 and k == "pass"
		for k in m.dbg:
			if String(k).begins_with("combo_"):
				add.call(String(k), float(m.dbg[k]))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var pn := maxf(1.0, g.call("chuyền"))
	var tn := maxf(1.0, float(teams_n))
	print("%d trận (%d lượt đội) — chuyền %.0f / đội / trận · giữ bóng TB %.2f s · 1 chạm (< 0.5 s) %d%% · ≤ 1 s %d%% · ≥ 2.5 s %d%% · 1 chạm ở phần sân đối phương %d%%" % [
		n, teams_n, pn / tn, g.call("giữ") / pn, int(100.0 * g.call("1 chạm") / pn), int(100.0 * g.call("≤1s") / pn), int(100.0 * g.call("≥2.5s") / pn),
		int(100.0 * g.call("1 chạm ½ trên") / maxf(1.0, g.call("chuyền ½ trên")))])
	print("  Chuỗi ban bật (≥ 3 đường chuyền nhanh liên tiếp): %.1f / đội / trận · dài TB %.1f" % [g.call("chuỗi") / tn, g.call("chuỗi dài") / maxf(1.0, g.call("chuỗi"))])
	for kk in ["wall", "third", "overlap"]:
		print("  combo %-8s khởi động %.1f · được chuyền tới %.1f · hoàn thành %.1f (cả 2 đội / trận)" % [kk, g.call("combo_%s_start" % kk) / n, g.call("combo_%s_pass" % kk) / n, g.call("combo_%s_ok" % kk) / n])

# ─── Phòng ngự: khe hở hàng thủ / bọc lót / theo người chạy ───────────────────

## Mỗi 0.5 s khi đội phòng ngự có bóng đối phương ở phần sân mình: khe ngang lớn nhất giữa 2 hậu vệ liền kề (> 14 m = hở),
## người áp sát là hậu vệ / tiền vệ thì khoảng trống sau lưng anh ta (đồng đội gần nhất tới điểm 6 m phía khung thành).
## Quả tạt vào vòng cấm: % người tấn công trong vòng cấm KHÔNG có hậu vệ trong 3 m. Chọc khe / phất vào khoảng trống: % tới chân.
## Người chạy sau lưng / băng muộn vào 25 m cuối: % có người theo trong 4 m.
func _defend_probe() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var tick := 0
		var pend_through: MPlayer = null
		var prev_owner: MPlayer = null
		var last_mark := {}
		var last_tgt := {}
		while m.phase != Match.FULLTIME:
			var bk := m.ball.kick_time
			_step(m)
			tick += 1
			if m.phase != Match.PLAY:
				pend_through = null
				continue
			# Nhận bóng trong 30 m cuối của đội phòng ngự: người phòng ngự gần nhất
			if m.ball.owner != null and m.ball.owner != prev_owner and prev_owner == null and _club_ok(m.teams[1 - m.ball.owner.team]):
				var rc := m.ball.owner
				var Dr: MTeam = m.teams[1 - rc.team]
				if rc.pos.distance_to(m.own_goal(Dr.idx)) < 30.0 and m.ball.kicker != null and m.ball.kicker.team == rc.team and m.ball.kicker != rc:
					var nd5 := 99.0
					for q: MPlayer in Dr.on_pitch():
						if not q.is_gk:
							nd5 = minf(nd5, q.pos.distance_to(rc.pos))
					add.call("nhận 30m")
					add.call("nhận 30m trống", 1.0 if nd5 > 3.0 else 0.0)
			prev_owner = m.ball.owner
			# Kết quả chọc khe
			if pend_through != null and m.ball.owner != null:
				add.call("khe tới chân", 1.0 if m.ball.owner.team == pend_through.team else 0.0)
				pend_through = null
			if m.ball.kick_time != bk and m.ball.kicker != null:
				var A: MTeam = m.teams[m.ball.kicker.team]
				var D: MTeam = m.teams[1 - A.idx]
				if not _club_ok(D):
					continue
				if m.ball.kind == "through" or (m.ball.kind == "lofted" and m.ball.intended != null and m.ball.intended.mode == MPlayer.RUN):
					add.call("khe")
					pend_through = m.ball.kicker
				if m.ball.kind == "cross":
					for a: MPlayer in A.on_pitch():
						var af := m.tf(D.idx, a.pos)
						if af.x > 17.0 or absf(af.y) > 20.0 or a == m.ball.kicker:
							continue
						var nd := 99.0
						for dpl: MPlayer in D.on_pitch():
							if not dpl.is_gk:
								nd = minf(nd, dpl.pos.distance_to(a.pos))
						add.call("tạt người")
						add.call("tạt trống", 1.0 if nd > 3.0 else 0.0)
			if tick % 15 != 0:
				continue
			var own := m.ball.owner
			if own == null:
				continue
			var Dd: MTeam = m.teams[1 - own.team]
			if not _club_ok(Dd):
				continue
			var bf := m.tf(Dd.idx, m.ball.pos)
			if bf.x > 55.0:
				continue
			add.call("mẫu")
			# Khe ngang hàng thủ
			var ys: Array = []
			for dp: MPlayer in Dd.on_pitch():
				if ["CB", "LB", "RB", "LWB", "RWB"].has(dp.role) and m.tf(Dd.idx, dp.pos).x < Dd.line_f + 8.0:
					ys.append(m.tf(Dd.idx, dp.pos).y)
			ys.sort()
			var mg := 0.0
			for k in range(1, ys.size()):
				mg = maxf(mg, float(ys[k]) - float(ys[k - 1]))
			add.call("khe ngang", mg)
			add.call("hở>14", 1.0 if mg > 14.0 else 0.0)
			# Khoảng trống sau lưng người áp sát
			for pr: MPlayer in Dd.pressers:
				if pr.group() == "FW":
					continue
				var gs := (m.own_goal(Dd.idx) - pr.pos).normalized()
				var spot := pr.pos + gs * 6.0
				var nd2 := 99.0
				for q: MPlayer in Dd.on_pitch():
					if q != pr and not q.is_gk:
						nd2 = minf(nd2, q.pos.distance_to(spot))
				add.call("áp sát")
				add.call("sau lưng", nd2)
				if pr.group() == "MF":
					add.call("áp sát MF")
					add.call("sau lưng MF", nd2)
					add.call("sau lưng MF<4", 1.0 if nd2 < 4.0 else 0.0)
				break
			# Độ ổn định: người phòng ngự đổi người kèm giữa 2 mẫu (0.5 s)
			for q: MPlayer in Dd.on_pitch():
				var prevm: MPlayer = last_mark.get(q, null)
				if q.mark_on != null and prevm != null:
					add.call("đổi kèm n")
					add.call("đổi kèm", 1.0 if prevm != q.mark_on else 0.0)
				last_mark[q] = q.mark_on
				# Điểm đích nhảy bao xa giữa 2 mẫu khi vẫn kèm cùng người
				if q.mark_on != null and prevm == q.mark_on and last_tgt.has(q):
					add.call("đích nhảy n")
					add.call("đích nhảy", minf((last_tgt[q] as Vector2).distance_to(q.shape_target), 20.0))
				last_tgt[q] = q.shape_target
			# Kèm người: đối thủ không bóng trong 30 m cuối — có người trong 3 m? có người đứng phía khung thành (trong 5 m)?
			var dgoal := m.own_goal(Dd.idx)
			for a: MPlayer in m.teams[own.team].on_pitch():
				if a == own or a.is_gk or a.pos.distance_to(dgoal) > 30.0:
					continue
				var nd4 := 99.0
				var gside := false
				for q: MPlayer in Dd.on_pitch():
					if q.is_gk:
						continue
					var dq := q.pos.distance_to(a.pos)
					nd4 = minf(nd4, dq)
					if dq < 5.0 and q.pos.distance_to(dgoal) < a.pos.distance_to(dgoal) - 0.5:
						gside = true
				add.call("kèm n")
				add.call("kèm d", minf(nd4, 15.0))
				add.call("kèm <3", 1.0 if nd4 < 3.0 else 0.0)
				add.call("kèm goalside", 1.0 if gside else 0.0)
				var mk: MPlayer = null
				for q: MPlayer in Dd.on_pitch():
					if q.mark_on == a:
						mk = q
				add.call("kèm gán", 1.0 if mk != null else 0.0)
				if mk != null:
					add.call("kèm gán d", minf(mk.pos.distance_to(a.pos), 15.0))
					add.call("kèm gán đích", minf(mk.shape_target.distance_to(a.pos), 15.0))
					add.call("kèm tới đích", minf(mk.pos.distance_to(mk.target), 15.0))
					if mk.mode == MPlayer.SHAPE:
						var dt2 := mk.pos.distance_to(mk.target)
						add.call("shape n")
						add.call("shape d", minf(dt2, 15.0))
						add.call("shape >4", 1.0 if dt2 > 4.0 else 0.0)
						add.call("shape người", minf(mk.pos.distance_to(a.pos), 15.0))
						add.call("shape tag " + mk.shape_tag)
					add.call("kèm mode " + _mode_name(mk))
					add.call("kèm wait", 1.0 if mk.wait > 0.0 else 0.0)
					var bl := ["CB", "LB", "RB", "LWB", "RWB"].has(mk.role)
					add.call("kèm gán hv" if bl else "kèm gán khác")
					add.call(("kèm gán hv đích" if bl else "kèm gán khác đích"), minf(mk.shape_target.distance_to(a.pos), 15.0))
			# Người chạy về phía khung thành mình
			for a: MPlayer in m.teams[own.team].on_pitch():
				if a == own or not (a.mode == MPlayer.RUN or a.late_t > 0.0):
					continue
				if m.tf(Dd.idx, a.pos).x > 25.0:
					continue
				var nd3 := 99.0
				for q: MPlayer in Dd.on_pitch():
					if not q.is_gk:
						nd3 = minf(nd3, q.pos.distance_to(a.pos))
				add.call("người chạy")
				add.call("người chạy có theo", 1.0 if nd3 < 4.0 else 0.0)
		for k in m.dbg:
			if String(k).begins_with("def_"):
				add.call(String(k), float(m.dbg[k]))
		for T: MTeam in m.teams:
			if _club_ok(m.teams[1 - T.idx]):
				add.call("bàn thủng", float(T.score))
				add.call("xg thủng", float(T.stats["xg"]))
				add.call("lượt")
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var ms := maxf(1.0, g.call("mẫu"))
	var ln := maxf(1.0, g.call("lượt"))
	print("%d trận — thủng %.2f bàn · xG thủng %.2f / đội / trận" % [n, g.call("bàn thủng") / ln, g.call("xg thủng") / ln])
	print("  Hàng thủ: khe ngang lớn nhất TB %.1f m · hở > 14 m %d%% mẫu" % [g.call("khe ngang") / ms, int(100.0 * g.call("hở>14") / ms)])
	print("  Người áp sát (hậu vệ / tiền vệ): khoảng trống sau lưng — đồng đội gần nhất cách điểm 6 m phía sau TB %.1f m (%.0f mẫu)" % [g.call("sau lưng") / maxf(1.0, g.call("áp sát")), g.call("áp sát")])
	print("  Tiền vệ áp sát: đồng đội cách điểm 6 m phía sau TB %.1f m · < 4 m %d%% (%.0f mẫu)" % [g.call("sau lưng MF") / maxf(1.0, g.call("áp sát MF")), int(100.0 * g.call("sau lưng MF<4") / maxf(1.0, g.call("áp sát MF"))), g.call("áp sát MF")])
	var kn := maxf(1.0, g.call("kèm n"))
	print("  Kèm người (đối thủ không bóng trong 30 m cuối): người phòng ngự gần nhất TB %.1f m · có người < 3 m %d%% · có người đứng phía khung thành (< 5 m) %d%% · nhận bóng trong 30 m cuối mà trống (> 3 m) %d%% (%.0f lần / trận)" % [
		g.call("kèm d") / kn, int(100.0 * g.call("kèm <3") / kn), int(100.0 * g.call("kèm goalside") / kn), int(100.0 * g.call("nhận 30m trống") / maxf(1.0, g.call("nhận 30m"))), g.call("nhận 30m") / n])
	print("    được giao người kèm %d%% · người kèm cách TB %.1f m · ĐIỂM ĐÍCH kèm cách đối thủ %.1f m (hậu vệ %.1f m · tiền vệ/khác %.1f m)" % [int(100.0 * g.call("kèm gán") / kn), g.call("kèm gán d") / maxf(1.0, g.call("kèm gán")),
		g.call("kèm gán đích") / maxf(1.0, g.call("kèm gán")), g.call("kèm gán hv đích") / maxf(1.0, g.call("kèm gán hv")), g.call("kèm gán khác đích") / maxf(1.0, g.call("kèm gán khác"))])
	var gg := maxf(1.0, g.call("kèm gán"))
	print("    người kèm → điểm đang chạy tới (target) TB %.1f m · đang chờ phản ứng %d%% · chế độ: SHAPE %d%% PRESS %d%% CHASE %d%% RUN %d%%" % [g.call("kèm tới đích") / gg, int(100.0 * g.call("kèm wait") / gg),
		int(100.0 * g.call("kèm mode SHAPE") / gg), int(100.0 * g.call("kèm mode PRESS") / gg), int(100.0 * g.call("kèm mode CHASE") / gg), int(100.0 * g.call("kèm mode RUN") / gg)])
	print("    đổi người kèm giữa 2 mẫu 0.5 s: %d%% · kèm cùng người mà điểm đích dịch TB %.1f m / 0.5 s" % [int(100.0 * g.call("đổi kèm") / maxf(1.0, g.call("đổi kèm n"))), g.call("đích nhảy") / maxf(1.0, g.call("đích nhảy n"))])
	var sn := maxf(1.0, g.call("shape n"))
	var stags := []
	for kk in c.keys():
		if String(kk).begins_with("shape tag "):
			stags.append([String(kk).substr(10), float(c[kk])])
	stags.sort_custom(func(a, b) -> bool: return float(a[1]) > float(b[1]))
	var stx := []
	for e in stags.slice(0, 6):
		stx.append("%s %d%%" % [e[0] if e[0] != "" else "(trống)", int(100.0 * e[1] / sn)])
	print("    riêng SHAPE: tới điểm đích TB %.1f m · > 4 m %d%% · cách đối thủ TB %.1f m · nhãn: %s" % [g.call("shape d") / sn, int(100.0 * g.call("shape >4") / sn), g.call("shape người") / sn, " · ".join(stx)])
	print("  Người chạy sau lưng / băng muộn trong 25 m cuối: có người theo (< 4 m) %d%%" % int(100.0 * g.call("người chạy có theo") / maxf(1.0, g.call("người chạy"))))
	print("  Kích hoạt (lần cập nhật não đội / trận, cả 2 đội): theo người chạy %.0f · bọc lót hàng thủ %.0f · chắn sau người áp sát %.0f" % [g.call("def_track") / n, g.call("def_cover") / n, g.call("def_screen") / n])
	print("  Tạt: người tấn công trong vòng cấm không ai kèm (> 3 m) %d%% · chọc khe / phất khoảng trống tới chân %d%% (%.1f / trận)" % [
		int(100.0 * g.call("tạt trống") / maxf(1.0, g.call("tạt người"))), int(100.0 * g.call("khe tới chân") / maxf(1.0, g.call("khe"))), g.call("khe") / n])

# ─── Đón bóng ─────────────────────────────────────────────────────────────────

## Mỗi đường chuyền (sệt / chọc khe / bổng / tạt) có người nhận chỉ định: kết quả — tới chân · hỏng bước 1 (chạm nhưng bật ra)
## · LƯỚT QUA (bóng đi sát < 2.5 m mà không chạm được, người nhận đang đón) · bị cắt · đồng đội khác nhận · bóng lỏng / ra ngoài.
## Kèm: tốc độ người nhận (% vmax) lúc bóng tới gần nhất, % "đứng chờ" (< 1.2 m/s) với chọc khe / phất khoảng trống,
## người nhận tới điểm đón sớm / muộn (giây) so với bóng.
func _recv() -> void:
	var n := int(args.get("n", "6"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var cur := {}
		while m.phase != Match.FULLTIME:
			var bk := m.ball.kick_time
			_step(m)
			if m.phase != Match.PLAY:
				if not cur.is_empty():
					_recv_close(cur, "lỏng / ra ngoài", add)
					cur = {}
				continue
			# Đường chuyền mới
			if m.ball.kick_time != bk:
				if not cur.is_empty():
					_recv_close(cur, "lỏng / ra ngoài", add)
					cur = {}
				var q: MPlayer = m.ball.intended
				var k := String(m.ball.kind)
				if q != null and m.ball.kicker != null and q.team == m.ball.kicker.team and ["pass", "through", "lofted", "cross"].has(k) and _club_ok(m.teams[q.team]):
					cur = {"q": q, "kind": k, "md": 99.0, "spd": 0.0, "stand": false, "kicker": m.ball.kicker, "t0": m.time}
				continue
			if cur.is_empty():
				continue
			var q2: MPlayer = cur["q"]
			# Bóng thấp đi gần người nhận
			if m.ball.owner == null and m.ball.z < Cfg.HEAD_Z_MAX:
				var d := m.ball.pos.distance_to(q2.pos)
				if d < float(cur["md"]):
					cur["md"] = d
					cur["spd"] = q2.vel.length() / maxf(0.1, q2.vmax)
					cur["stand"] = q2.vel.length() < 1.2
					cur["mode"] = q2.mode
			if m.ball.owner != null:
				var o := m.ball.owner
				if o == q2:
					_recv_close(cur, "tới chân", add)
				elif o.team != q2.team:
					_recv_close(cur, "bị cắt" if float(cur["md"]) > 2.5 else "lướt qua → đối thủ", add)
				else:
					_recv_close(cur, "người khác nhận" if float(cur["md"]) > 2.5 else "lướt qua → đồng đội", add)
				cur = {}
			elif String(m.ball.kind) == "loose":
				var lt: MPlayer = m.ball.last_touch
				if lt == q2:
					_recv_close(cur, "hỏng bước 1", add)
				elif lt != null and lt.team != q2.team:
					_recv_close(cur, "bị cắt", add)
				else:
					_recv_close(cur, "lỏng / ra ngoài", add)
				cur = {}
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var outs := ["tới chân", "hỏng bước 1", "lướt qua → đối thủ", "lướt qua → đồng đội", "lướt qua → lỏng", "bị cắt", "người khác nhận", "lỏng / ra ngoài"]
	print("%d trận — đón bóng theo kiểu chuyền (%% số đường chuyền có người nhận chỉ định)" % n)
	for k in ["pass", "through", "lofted", "cross"]:
		var tot := maxf(1.0, g.call(k + " n"))
		var parts := []
		for o in outs:
			var v: float = g.call(k + " " + o)
			if v > 0.0:
				parts.append("%s %d%%" % [o, int(round(100.0 * v / tot))])
		print("  %-8s %5.0f/trận · %s" % [k, tot / n, " · ".join(parts)])
		print("           người nhận lúc bóng tới gần nhất: tốc độ TB %d%% vmax · đứng chờ (< 1.2 m/s) %d%% · bóng cách TB %.1f m" % [
			int(100.0 * g.call(k + " spd") / tot), int(100.0 * g.call(k + " stand") / tot), g.call(k + " md") / tot])

func _recv_close(cur: Dictionary, res: String, add: Callable) -> void:
	var k := String(cur["kind"])
	var md := float(cur["md"])
	# Không ai cầm được, bóng đã đi sát người nhận → lướt qua
	if res == "lỏng / ra ngoài" and md < 2.5:
		res = "lướt qua → lỏng"
	add.call(k + " n")
	add.call(k + " " + res)
	add.call(k + " spd", float(cur["spd"]))
	add.call(k + " stand", 1.0 if bool(cur["stand"]) else 0.0)
	add.call(k + " md", minf(md, 20.0))

## Gỡ lỗi kèm người: in vài người phòng ngự "Theo người" cách điểm đích > 6 m
func _dbgmark() -> void:
	var m := _match(0)
	var shown := 0
	var tick := 0
	while m.phase != Match.FULLTIME and shown < 12:
		_step(m)
		tick += 1
		if m.phase != Match.PLAY or tick % 30 != 0 or m.ball.owner == null:
			continue
		var D: MTeam = m.teams[1 - m.ball.owner.team]
		for q: MPlayer in D.on_pitch():
			if q.mode == MPlayer.SHAPE and q.shape_tag == "Theo người" and q.pos.distance_to(q.target) > 6.0:
				print("t=%.1f %s(%s) pos=%s target=%s d=%.1f vel=%.1f urg=%.2f vmax=%.1f mark=%s markpos=%s markvel=%.1f track=%.1f" % [m.time, q.short, q.role,
					str(q.pos.round()), str(q.target.round()), q.pos.distance_to(q.target), q.vel.length(), q.urg, q.vmax,
					q.mark_on.short if q.mark_on != null else "-", str(q.mark_on.pos.round()) if q.mark_on != null else "-", q.mark_on.vel.length() if q.mark_on != null else 0.0, q.track_vel.length()])
				shown += 1
				break

# ─── Kiểm chứng xem lại trận ─────────────────────────────────────────────────

## Trận gốc có thao tác người chơi (trước trận: sơ đồ + pressing; hiệp 1: lối chơi + thay người; nghỉ giữa hiệp: đổi vị trí
## + trợ lý) → nhật ký qua JSON (như lưu file) → phát lại → so tỉ số / sự kiện / bóng / thống kê. Kèm 2 trận 2 HLV máy cùng seed.
func _replay_test() -> void:
	var hc := DB.club(String(args.get("home", "barca")))
	var ac := DB.club(String(args.get("away", "atletico")))
	var sd := int(args.get("seed", "777"))
	var res: Array = []
	for run in 2:
		var m := Match.new()
		var htac := (_club_tac(hc, "h") as Dictionary).duplicate(true)
		if run == 0:
			m.setup(hc, ac, htac.duplicate(true), (_club_tac(ac, "a") as Dictionary).duplicate(true), [], [], sd)
			m.teams[0].human = true
			m.teams[0].auto_subs = false
			m.teams[0].auto_tactics = false
			m.rec_on = true
			m.rec_pre = true
			m.user_cmd(0, "fm", ["4231", false])
			m.user_cmd(0, "tac", ["press", 8, ""])
			m.reset_kickoff()
			m.rec_pre = false
		else:
			var log: Array = JSON.parse_string(JSON.stringify(res[0]["log"]))
			var ht: Dictionary = JSON.parse_string(JSON.stringify(htac))
			m.setup(hc, ac, ht, (_club_tac(ac, "a") as Dictionary).duplicate(true), [], [], sd)
			m.teams[0].human = true
			m.teams[0].auto_subs = false
			m.teams[0].auto_tactics = false
			m.replay = true
			m.replay_log = log
			m.replay_pre()
			m.reset_kickoff()
		var did_sub := false
		while m.phase != Match.FULLTIME:
			if m.phase == Match.HALFTIME:
				if run == 0:
					var on: Array = m.teams[0].on_pitch()
					m.user_cmd(0, "swap", [(on[3] as MPlayer).id, (on[5] as MPlayer).id])
					m.user_cmd(0, "auto", [true])
				m.start_second_half()
			if run == 0 and m.tick == 900:
				m.user_cmd(0, "tac", ["style", "quick_counter", "Lối chơi: test"])
			if run == 0 and m.tick == 1500 and not did_sub:
				did_sub = true
				var T: MTeam = m.teams[0]
				var outp: MPlayer = T.on_pitch()[6]
				m.user_cmd(0, "sub", [outp.id, (T.bench[0] as MPlayer).id])
			m.step()
		var H: MTeam = m.teams[0]
		var A: MTeam = m.teams[1]
		res.append({"log": m.cmd_log, "score": [H.score, A.score], "ev": m.events.size(), "ball": m.ball.pos.round(), "sh": [H.stats["sh"], A.stats["sh"]], "pass": [H.stats.get("pass", 0), A.stats.get("pass", 0)], "subs": H.subs_used})
	print("Trận gốc (bạn chỉ đạo, %d thao tác): %s" % [(res[0]["log"] as Array).size(), str(res[0].duplicate().erase("log") if false else [res[0]["score"], res[0]["ev"], res[0]["ball"], res[0]["sh"], res[0]["subs"]])])
	print("Xem lại                          : %s" % str([res[1]["score"], res[1]["ev"], res[1]["ball"], res[1]["sh"], res[1]["subs"]]))
	var same := str([res[0]["score"], res[0]["ev"], res[0]["ball"], res[0]["sh"], res[0]["pass"], res[0]["subs"]]) == str([res[1]["score"], res[1]["ev"], res[1]["ball"], res[1]["sh"], res[1]["pass"], res[1]["subs"]])
	print("  → %s" % ("Y HỆT ✔" if same else "KHÁC ✘"))
	# 2 HLV máy: 2 lần cùng seed
	var r2: Array = []
	for run in 2:
		var m2 := Match.new()
		m2.setup(hc, ac, (_club_tac(hc, "h") as Dictionary).duplicate(true), (_club_tac(ac, "a") as Dictionary).duplicate(true), [], [], sd)
		for T: MTeam in m2.teams:
			T.human = false
			T.auto_subs = true
			T.auto_tactics = true
		# Lần 2 đi đúng đường nút "Xem lại" trận 2 HLV máy (Main.start_replay: setup rồi đá luôn)
		if run == 1:
			m2.replay = true
		while m2.phase != Match.FULLTIME:
			if m2.phase == Match.HALFTIME:
				m2.start_second_half()
			m2.step()
		r2.append(str([m2.teams[0].score, m2.teams[1].score, m2.events.size(), m2.ball.pos.round()]))
	print("2 HLV máy cùng seed: %s vs %s → %s" % [r2[0], r2[1], "Y HỆT ✔" if r2[0] == r2[1] else "KHÁC ✘"])

# ─── Tìm trận có 1 đội pressing rát ở hiệp 1 (để quay video) ─────────────────

## pairs=bra:liverpool seeds=1-40 half=180 presser=1 (đội pressing: 0 nhà / 1 khách). In mỗi seed: chỉ số pressing hiệp 1
## của đội pressing (đoạt bóng nhờ pressing, tắc, cắt, hàng thủ TB), chuyền chính xác hiệp 1 của đối thủ, tỉ số + dòng bàn thắng.
func _presspick() -> void:
	var pr := String(args.get("pairs", "bra:liverpool")).split(":")
	var hc := DB.club(pr[0])
	var ac := DB.club(pr[1])
	var pt := int(args.get("presser", "1"))
	var et := 1 - pt
	var sr := String(args.get("seeds", "1-20")).split("-")
	var rows: Array = []
	for sd in range(int(sr[0]), int(sr[1]) + 1):
		var m := Match.new()
		m.setup(hc, ac, _club_tac(hc, "h"), _club_tac(ac, "a"), [], [], sd)
		var h1 := {}
		var tl: Array = []
		var sc := [0, 0]
		var shots_t: Array = []
		var beat2 := 0
		var last_sh := 0
		while m.phase != Match.FULLTIME:
			if m.phase == Match.HALFTIME:
				var P: MTeam = m.teams[pt]
				var O: MTeam = m.teams[et]
				h1 = {"pw": P.stats["press_win"], "tkl": P.stats["tkl"], "int": P.stats["int"],
					"oacc": 100.0 * float(O.stats["pas_ok"]) / maxf(1.0, float(O.stats["pas"])), "esc": int(O.stats.get("press_esc", 0)),
					"score": "%d-%d" % [m.teams[0].score, m.teams[1].score]}
				m.start_second_half()
			var nfx := m.fx.size()
			m.step()
			for i in range(mini(nfx, m.fx.size()), m.fx.size()):
				var f: Dictionary = m.fx[i]
				if String(f.get("text", "")) == "Beat 2 players!" and int(f.get("team", -1)) == et:
					beat2 += 1
			if int(m.teams[et].stats["sh"]) > last_sh:
				last_sh = int(m.teams[et].stats["sh"])
				shots_t.append(m.time)
			for t in 2:
				if m.teams[t].score > int(sc[t]):
					sc[t] = m.teams[t].score
					tl.append("%d'%s" % [m.minute() + 1, m.teams[t].short])
		var esc_shot := 0
		var esc_all := 0
		var esc_star := 0
		var who := {}
		for e: Array in m.esc_log:
			if int(e[1]) != et:
				continue
			esc_all += 1
			var ep: MPlayer = e[3]
			if float(ep.base.get("dri", 0.0)) >= 95.0:
				esc_star += 1
				who[ep.short] = int(who.get(ep.short, 0)) + 1
			for st: float in shots_t:
				if st > float(e[0]) and st - float(e[0]) < 8.0:
					esc_shot += 1
					break
		var E: MTeam = m.teams[et]
		var spect := float(esc_all) + 2.0 * esc_star + 3.0 * esc_shot + 2.0 * beat2 + 0.5 * float(h1["pw"])
		# "Dội bom": đội thoát pressing sút nhiều / trúng đích / xG cao
		if args.has("bomb"):
			spect += 1.5 * float(E.stats["sh"]) + 2.0 * float(E.stats["sh_on"]) + 6.0 * float(E.stats["xg"])
		var wk := who.keys()
		wk.sort_custom(func(a, b) -> bool: return int(who[a]) > int(who[b]))
		var wtxt := []
		for k in wk.slice(0, 4):
			wtxt.append("%s %d" % [k, who[k]])
		rows.append([spect, sd])
		print("PRESS %d | H1 %s · %s đoạt pressing %d · tắc %d · cắt %d · %s chuyền %.0f%% | %s thoát pressing %d (H1 %d · ngôi sao %d: %s) · → sút ≤ 8 s %d · qua 2 người %d · %s sút %d (trúng %d) xG %.2f | FT %d-%d %s | điểm mãn nhãn %.1f" % [sd, h1["score"],
			m.teams[pt].short, int(h1["pw"]), int(h1["tkl"]), int(h1["int"]), m.teams[et].short, float(h1["oacc"]), m.teams[et].short, esc_all, int(h1["esc"]), esc_star, ", ".join(wtxt), esc_shot, beat2, E.short, int(E.stats["sh"]), int(E.stats["sh_on"]), float(E.stats["xg"]),
			sc[0], sc[1], " ".join(tl), spect])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	print("TOP: %s" % str(rows.slice(0, 6)))

## Chi tiết 1 trận: ai thoát pressing (rê / chuyền), thời gian đội pressing có ≥ 2 người áp sát, các mốc thoát pressing hiệp 1.
func _escdetail() -> void:
	var pr := String(args.get("pairs", "bra:liverpool")).split(":")
	var hc := DB.club(pr[0])
	var ac := DB.club(pr[1])
	var pt := int(args.get("presser", "1"))
	var m := Match.new()
	m.setup(hc, ac, _club_tac(hc, "h"), _club_tac(ac, "a"), [], [], int(args.get("seed", "16")))
	var press2 := [0.0, 0.0]
	var gg := [0.0, 0.0]
	while m.phase != Match.FULLTIME:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
		m.step()
		if m.phase == Match.PLAY:
			var P: MTeam = m.teams[pt]
			var hi := m.half - 1
			if P.pressers.size() >= 2:
				press2[hi] += Cfg.DT
			if P.gegen_active(m.time):
				gg[hi] += Cfg.DT
	var per := {}
	for e: Array in m.esc_log:
		if int(e[1]) == pt:
			continue
		var k := "%s (%s)" % [(e[3] as MPlayer).short, (e[3] as MPlayer).role]
		var a: Array = per.get(k, [0, 0])
		a[0 if String(e[2]) == "drb" else 1] += 1
		per[k] = a
	var ks := per.keys()
	ks.sort_custom(func(a, b) -> bool: return int(per[a][0]) + int(per[a][1]) > int(per[b][0]) + int(per[b][1]))
	print("%s ép ≥ 2 người: hiệp 1 %.0f s · hiệp 2 %.0f s mô phỏng · gegenpress hiệp 1 %.0f s (trên %.0f s mỗi hiệp)" % [m.teams[pt].short, press2[0], press2[1], gg[0], Cfg.HALF_SECONDS])
	for k in ks:
		print("  %-24s rê thoát %d · chuyền thoát %d" % [k, per[k][0], per[k][1]])
	var mins := []
	for e: Array in m.esc_log:
		if int(e[1]) != pt:
			mins.append("%d'%s" % [int(float(e[0]) / Cfg.HALF_SECONDS * 45.0) + 1, (e[3] as MPlayer).short.substr(0, 6)])
	print("  mốc: " + " ".join(mins))

## In đội hình xuất phát máy tự chọn: club=bra fm=41212
func _lineup() -> void:
	var c := DB.club(String(args.get("club", "bra")))
	var tac := (c["tac"] as Dictionary).duplicate(true)
	if args.has("fm"):
		tac["fm"] = String(args["fm"])
	var m := Match.new()
	m.setup(c, DB.club("liverpool"), tac, DB.club("liverpool")["tac"], [], [], 1)
	var T: MTeam = m.teams[0]
	var parts := []
	for p in T.xi:
		if p != null:
			parts.append("%s %s(%d)" % [(p as MPlayer).role, (p as MPlayer).short, (p as MPlayer).ovr()])
	print("%s %s: %s" % [c["key"], tac["fm"], " · ".join(parts)])
	var bench := []
	for p in T.bench:
		bench.append("%s(%d)" % [(p as MPlayer).short, (p as MPlayer).ovr()])
	print("  dự bị: " + ", ".join(bench))

# ─── Nhịp đón bóng (chuyền có đúng nhịp người chạy không) ────────────────────

## club=bra minmax=20: đường chuyền sệt / chọc khe của đội trong N phút đầu (thể lực còn tốt). Người nhận ĐANG CHẠY lúc bóng đi
## (> 3.5 m/s): lúc chạm bóng — đúng nhịp (giữ ≥ 60% tốc độ, đổi hướng < 45°) / chậm lại / khựng lại (< 40% tốc) / phải quay
## về (đổi hướng > 90°). Kèm: tốc độ bóng so với người nhận lúc chạm (> 14 m/s = quá mạnh), hỏng bước 1, lướt qua, bị cắt.
func _rhythm() -> void:
	var n := int(args.get("n", "8"))
	var mm := int(args.get("minmax", "20"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var cur := {}
		while m.phase != Match.FULLTIME:
			var bk := m.ball.kick_time
			_step(m)
			if m.phase != Match.PLAY or m.minute() >= mm:
				cur = {}
				if m.minute() >= mm and m.half == 1:
					continue
				continue
			if m.ball.kick_time != bk:
				cur = {}
				var q: MPlayer = m.ball.intended
				var k := String(m.ball.kind)
				if q != null and m.ball.kicker != null and q.team == m.ball.kicker.team and (k == "pass" or k == "through") and _club_ok(m.teams[q.team]):
					cur = {"q": q, "k": k, "v0": q.vel, "d": m.ball.kicker.pos.distance_to(q.pos), "near": 99.0}
				continue
			if cur.is_empty():
				continue
			var q2: MPlayer = cur["q"]
			if m.ball.owner == null:
				cur["near"] = minf(float(cur["near"]), m.ball.pos.distance_to(q2.pos))
				cur["bv"] = m.ball.vel
				continue
			# Có người cầm bóng → chốt kết quả
			var k2 := String(cur["k"])
			var res := ""
			if m.ball.owner == q2:
				res = "tới chân"
			elif m.ball.owner.team != q2.team:
				res = "lướt qua → mất" if float(cur["near"]) < 2.5 else "bị cắt"
			else:
				res = "người khác nhận"
			add.call(k2 + " n")
			add.call(k2 + " " + res)
			var v0: Vector2 = cur["v0"]
			if v0.length() > 3.5:
				add.call(k2 + " chạy n")
				if res == "tới chân":
					var v1 := q2.vel
					var keep := v1.length() / v0.length()
					var ang := rad_to_deg(absf(v0.angle_to(v1))) if v1.length() > 0.5 else 180.0
					var cat := "đúng nhịp" if (keep >= 0.6 and ang < 45.0) else ("phải quay về" if ang > 90.0 else ("khựng lại" if keep < 0.4 else "chậm lại"))
					add.call(k2 + " chạy " + cat)
					var bv: Vector2 = cur.get("bv", Vector2.ZERO)
					var rel := (bv - v0).length()
					add.call(k2 + " rel", rel)
					add.call(k2 + " rel>14", 1.0 if rel > 14.0 else 0.0)
				else:
					add.call(k2 + " chạy hỏng")
			cur = {}
		for kk in m.dbg:
			if String(kk).begins_with("ctl_fail_kind_") or String(kk).begins_with("ctl_n_kind_"):
				add.call("dbg " + String(kk), float(m.dbg[kk]))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	print("%d trận — %d phút đầu, đường chuyền của %s" % [n, mm, String(args.get("club", "cả 2 đội"))])
	for k in ["pass", "through"]:
		var tot := maxf(1.0, g.call(k + " n"))
		var parts := []
		for r in ["tới chân", "lướt qua → mất", "bị cắt", "người khác nhận"]:
			parts.append("%s %d%%" % [r, int(round(100.0 * g.call(k + " " + r) / tot))])
		print("  %-8s %.0f / trận · %s" % [k, tot / n, " · ".join(parts)])
		var rn := maxf(1.0, g.call(k + " chạy n"))
		var ok := maxf(1.0, g.call(k + " chạy n") - g.call(k + " chạy hỏng"))
		var p2 := []
		for cat in ["đúng nhịp", "chậm lại", "khựng lại", "phải quay về"]:
			p2.append("%s %d%%" % [cat, int(round(100.0 * g.call(k + " chạy " + cat) / ok))])
		print("     người nhận đang chạy (%d%% đường chuyền): hỏng %d%% · khi tới chân: %s · bóng so với người TB %.1f m/s, > 14 m/s %d%%" % [
			int(100.0 * rn / tot), int(100.0 * g.call(k + " chạy hỏng") / rn), " · ".join(p2), g.call(k + " rel") / ok, int(100.0 * g.call(k + " rel>14") / ok)])
	for kk in ["pass", "through"]:
		var nn: float = g.call("dbg ctl_n_kind_" + kk)
		if nn > 0.0:
			print("  hỏng bước 1 (%s): %.1f%%" % [kk, 100.0 * g.call("dbg ctl_fail_kind_" + kk) / nn])

# ─── Hậu vệ cánh: tấn công / chuyển trạng thái / phòng ngự ───────────────────

## club= lọc 1 đội. Mỗi 0.5 s:
##  • Đội có bóng ở phần sân đối phương: hậu vệ cánh đứng sát biên (|y| > 24) / half-space (10–24) / trung lộ (< 10), cao hơn bóng?
##  • Bóng ở cánh của hậu vệ đó trong phần sân nhà (|y| > 12 cùng phía, x < 50): đang áp sát? cách đối thủ gần nhất?
## Mất bóng khi hậu vệ cánh đang dâng (x > 55): 4 s sau — tốc độ TB (% vmax), đã về phía sau bóng (x < bóng) chưa, cách vị trí nền.
## Kèm: nhận bóng ở 1/3 cuối (trong / ngoài half-space), chồng biên / bó vào trong (bộ đếm combo), tắc + cắt / trận.
func _fullback() -> void:
	var n := int(args.get("n", "8"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	var fbr := ["LB", "RB", "LWB", "RWB"]
	var dbgk := {}
	for i in n:
		var m := _match(i)
		var tick := 0
		var track: Array = []        # [p, t0, tổng tốc, số mẫu, team]
		var last_poss := -1
		var last_owner: MPlayer = null
		while m.phase != Match.FULLTIME:
			_step(m)
			tick += 1
			if m.phase != Match.PLAY:
				continue
			# Nhận bóng của hậu vệ cánh
			var o := m.ball.owner
			if o != null and o != last_owner and fbr.has(o.role) and _club_ok(m.teams[o.team]):
				var of := m.tf(o.team, o.pos)
				if of.x > 66.0:
					add.call("nhận 1/3 cuối")
					add.call("nhận 1/3 cuối trong" if absf(of.y) < 22.0 else "nhận 1/3 cuối biên")
			last_owner = o
			# Mất bóng: bắt đầu theo dõi hậu vệ cánh đang dâng của đội vừa mất
			if m.poss_team >= 0 and m.poss_team != last_poss and last_poss >= 0:
				var L: MTeam = m.teams[last_poss]
				if _club_ok(L):
					for p: MPlayer in L.on_pitch():
						if fbr.has(p.role) and m.tf(L.idx, p.pos).x > 55.0:
							track.append([p, m.time, 0.0, 0, L.idx])
			last_poss = m.poss_team
			for tr: Array in track:
				var p: MPlayer = tr[0]
				tr[2] = float(tr[2]) + p.vel.length() / maxf(1.0, p.vmax)
				tr[3] = int(tr[3]) + 1
				if int(tr[3]) == 30 and args.has("dbg"):
					var key := "%s · %s · urg %.1f" % [_mode_name(p), p.shape_tag, snappedf(p.urg, 0.1)]
					dbgk[key] = int(dbgk.get(key, 0)) + 1
			for k in range(track.size() - 1, -1, -1):
				var tr: Array = track[k]
				if m.time - float(tr[1]) >= 4.0:
					var p: MPlayer = tr[0]
					var ti := int(tr[4])
					add.call("chuyển n")
					add.call("chuyển tốc", float(tr[2]) / maxf(1.0, float(tr[3])))
					add.call("chuyển sau bóng", 1.0 if m.tf(ti, p.pos).x < m.tf(ti, m.ball.pos).x else 0.0)
					add.call("chuyển vẫn ở trên", 1.0 if m.tf(ti, p.pos).x > 55.0 else 0.0)
					track.remove_at(k)
			if tick % 15 != 0:
				continue
			for T: MTeam in m.teams:
				if not _club_ok(T):
					continue
				var bt := m.tf(T.idx, m.ball.pos)
				for p: MPlayer in T.on_pitch():
					if not fbr.has(p.role):
						continue
					var pf := m.tf(T.idx, p.pos)
					var side := signf(float(T.slot_def(p.slot).get("l", 0.0)))
					if m.poss_team == T.idx and bt.x > 50.0:
						add.call("tc n")
						var ay := absf(pf.y)
						add.call("tc biên" if ay > 24.0 else ("tc half" if ay > 10.0 else "tc giữa"))
						add.call("tc cao hơn bóng", 1.0 if pf.x > bt.x else 0.0)
						add.call("tc x", pf.x)
					elif m.poss_team != T.idx and bt.x < 50.0 and bt.y * side > 12.0:
						add.call("pn n")
						if args.has("dbg"):
							var k2 := "PN %s · %s · kèm %s" % [_mode_name(p), p.shape_tag, ("không" if p.mark_on == null else ("%.0f m" % snappedf(p.mark_on.pos.distance_to(p.pos), 2.0)))]
							dbgk[k2] = int(dbgk.get(k2, 0)) + 1
						add.call("pn áp sát", 1.0 if p.mode == MPlayer.PRESS else 0.0)
						var nd := 99.0
						for q: MPlayer in m.teams[1 - T.idx].on_pitch():
							nd = minf(nd, q.pos.distance_to(p.pos))
						add.call("pn gần đối thủ", nd)
						add.call("pn <3", 1.0 if nd < 3.0 else 0.0)
		for T: MTeam in m.teams:
			if not _club_ok(T):
				continue
			add.call("đội")
			for p: MPlayer in T.squad:
				if fbr.has(p.role) and p.used:
					add.call("tắc", float(p.st.get("tkl_ok", 0)))
					add.call("cắt", float(p.st.get("int", 0)))
		for k in ["overlap", "underlap"]:
			add.call("combo " + k + " start", float(m.dbg.get("combo_%s_start" % k, 0)))
			add.call("combo " + k + " ok", float(m.dbg.get("combo_%s_ok" % k, 0)))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var tn := maxf(1.0, g.call("tc n"))
	var pn := maxf(1.0, g.call("pn n"))
	var cn := maxf(1.0, g.call("chuyển n"))
	var dn := maxf(1.0, g.call("đội"))
	print("%d trận — hậu vệ cánh (%s)" % [n, String(args.get("club", "cả 2 đội"))])
	print("  Tấn công (đội có bóng ở phần sân đối phương): sát biên %d%% · half-space %d%% · trung lộ %d%% · cao hơn bóng %d%% · x TB %.0f m" % [
		int(100.0 * g.call("tc biên") / tn), int(100.0 * g.call("tc half") / tn), int(100.0 * g.call("tc giữa") / tn), int(100.0 * g.call("tc cao hơn bóng") / tn), g.call("tc x") / tn])
	print("    nhận bóng 1/3 cuối %.1f / đội / trận (trong half-space / trung lộ %d%%) · chồng biên %.1f→%.1f · bó vào trong %.1f→%.1f (khởi động→hoàn thành, cả 2 đội)" % [
		g.call("nhận 1/3 cuối") / dn, int(100.0 * g.call("nhận 1/3 cuối trong") / maxf(1.0, g.call("nhận 1/3 cuối"))),
		g.call("combo overlap start") / n, g.call("combo overlap ok") / n, g.call("combo underlap start") / n, g.call("combo underlap ok") / n])
	print("  Mất bóng khi đang dâng (x > 55): %.1f / đội / trận · 4 s sau: tốc TB %d%% vmax · đã về sau bóng %d%% · vẫn ở trên 55 m %d%%" % [
		cn / dn, int(100.0 * g.call("chuyển tốc") / cn), int(100.0 * g.call("chuyển sau bóng") / cn), int(100.0 * g.call("chuyển vẫn ở trên") / cn)])
	if args.has("dbg"):
		var ks := dbgk.keys()
		ks.sort_custom(func(a, b) -> bool: return int(dbgk[a]) > int(dbgk[b]))
		for k in ks.slice(0, 18):
			print("    %-52s %d" % [k, dbgk[k]])
	print("  Phòng ngự (bóng ở cánh mình, phần sân nhà): đang áp sát %d%% · cách đối thủ gần nhất TB %.1f m · < 3 m %d%% · tắc %.1f · cắt %.1f / đội / trận" % [
		int(100.0 * g.call("pn áp sát") / pn), g.call("pn gần đối thủ") / pn, int(100.0 * g.call("pn <3") / pn), g.call("tắc") / dn, g.call("cắt") / dn])


# ─── HLV máy thích nghi ──────────────────────────────────────────────────────

## Mỗi đội mỗi trận: số lần đổi chiến thuật (sự kiện "tactic"), đổi sơ đồ, thay người chiến thuật; phân bố theo khung phút;
## tâm thế theo thời gian (Cfg.AI_ADAPT); phản ứng nào bật; đội từng bị dẫn mà không thua / từng dẫn mà không thắng;
## bàn / xG, bàn sau 70'. show=N in toàn bộ bình luận chiến thuật của N trận đầu.
func _adapt_probe() -> void:
	var n := int(args.get("n", "8"))
	var show := int(args.get("show", "0"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var trailed := [false, false]
		var led := [false, false]
		var last_fm := [String(m.teams[0].tac["fm"]), String(m.teams[1].tac["fm"])]
		var goals_late := 0
		var sc0 := 0
		while m.phase != Match.FULLTIME:
			# Trạng thái tỉ số TRƯỚC bước này → xG / sút / bàn / thời gian của đội theo trạng thái (bị dẫn / hoà / dẫn)
			var stt := []
			var xg0 := []
			var sh0 := []
			var g0 := []
			for T: MTeam in m.teams:
				var d: int = T.score - m.teams[1 - T.idx].score
				stt.append("dẫn" if d > 0 else ("bị dẫn" if d < 0 else "hoà"))
				xg0.append(float(T.stats["xg"]))
				sh0.append(int(T.stats["sh"]))
				g0.append(T.score)
			_step(m)
			if m.phase == Match.PLAY or m.phase == Match.DEAD:
				for T: MTeam in m.teams:
					var st_: String = stt[T.idx]
					add.call("t " + st_, Cfg.DT)
					add.call("xg " + st_, float(T.stats["xg"]) - float(xg0[T.idx]))
					add.call("sh " + st_, float(int(T.stats["sh"]) - int(sh0[T.idx])))
					add.call("g " + st_, float(T.score - int(g0[T.idx])))
					if m.poss_team == T.idx:
						add.call("poss " + st_, Cfg.DT)
			for T: MTeam in m.teams:
				var O: MTeam = m.teams[1 - T.idx]
				if T.score < O.score:
					trailed[T.idx] = true
				if T.score > O.score:
					led[T.idx] = true
				if String(T.tac["fm"]) != last_fm[T.idx]:
					add.call("đổi sơ đồ")
					last_fm[T.idx] = String(T.tac["fm"])
			var sc: int = m.teams[0].score + m.teams[1].score
			if sc != sc0:
				sc0 = sc
				if m.half == 2 and m.minute() >= 70:
					goals_late += 1
			if m.tick % 30 == 0 and m.phase == Match.PLAY:
				for T: MTeam in m.teams:
					add.call("men %d" % T.mentality)
					add.call("men n")
		add.call("bàn", float(m.teams[0].score + m.teams[1].score))
		add.call("bàn 70+", float(goals_late))
		add.call("xg", float(m.teams[0].stats["xg"]) + float(m.teams[1].stats["xg"]))
		for t in 2:
			var T: MTeam = m.teams[t]
			var O: MTeam = m.teams[1 - t]
			if trailed[t]:
				add.call("từng bị dẫn")
				if T.score >= O.score:
					add.call("bị dẫn → không thua")
			if led[t]:
				add.call("từng dẫn")
				if T.score <= O.score:
					add.call("dẫn → không thắng")
			add.call("thay người", float(T.subs_used))
		if i < show:
			print("── Trận %d: %s %d-%d %s" % [i, m.teams[0].short, m.teams[0].score, m.teams[1].score, m.teams[1].short])
		for e: Dictionary in m.events:
			var k := String(e["kind"])
			if i < show and (k == "tactic" or k == "goal" or k == "sub" or k == "red"):
				print("   %s  %s" % [String(e["min"]), String(e["text"])])
			if k != "tactic":
				continue
			add.call("tactic")
			var mi := String(e["min"]).split("+")[0].to_int()
			add.call("tactic phút %s" % ("< 30" if mi < 30 else ("30-45" if mi <= 45 and String(e["text"]).find("Giờ nghỉ") < 0 else ("nghỉ" if String(e["text"]).find("Giờ nghỉ") >= 0 else ("46-69" if mi < 70 else "70+")))))
			var tx := String(e["text"])
			if tx.find(" tung ") >= 0:
				add.call("thay người chiến thuật")
			for id_ in Manager.FIX_VI:
				if tx.find(String(Manager.FIX_VI[id_]) + " (") >= 0:
					add.call("fix " + String(id_))
			for mk in Manager.MENT_VI:
				if tx.find(String(Manager.MENT_VI[mk]) + " (") >= 0:
					add.call("ment %d" % int(mk))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var tn := float(n) * 2.0
	print("%d trận — HLV máy %s" % [n, "THÍCH NGHI" if Cfg.AI_ADAPT else "KIỂU CŨ"])
	print("  Đổi chiến thuật %.1f / đội / trận (< 30': %.1f · 30-45': %.1f · nghỉ: %.1f · 46-69': %.1f · 70+: %.1f) · đổi sơ đồ %.2f · thay người chiến thuật %.2f · tổng thay người %.1f" % [
		g.call("tactic") / tn, g.call("tactic phút < 30") / tn, g.call("tactic phút 30-45") / tn, g.call("tactic phút nghỉ") / tn,
		g.call("tactic phút 46-69") / tn, g.call("tactic phút 70+") / tn, g.call("đổi sơ đồ") / tn, g.call("thay người chiến thuật") / tn, g.call("thay người") / tn])
	var mn := maxf(1.0, g.call("men n"))
	var mp := []
	for k in range(-3, 4):
		mp.append("%+d %d%%" % [k, int(round(100.0 * g.call("men %d" % k) / mn))])
	print("  Tâm thế theo thời gian: %s" % " · ".join(mp))
	var ms := []
	for k in range(-3, 4):
		if g.call("ment %d" % k) > 0.0:
			ms.append("%s %.2f" % [String(Manager.MENT_VI[k]), g.call("ment %d" % k) / tn])
	print("  Lần chuyển tâm thế / đội / trận: %s" % " · ".join(ms))
	var fs := []
	for id_ in Manager.FIX_ORDER:
		fs.append("%s %.2f" % [String(Manager.FIX_VI[id_]), g.call("fix " + String(id_)) / tn])
	print("  Phản ứng bật / đội / trận: %s" % " · ".join(fs))
	var sp := []
	for st_ in ["bị dẫn", "hoà", "dẫn"]:
		var tt := maxf(1.0, g.call("t " + st_))
		var per := 60.0 * 90.0 / (Cfg.HALF_SECONDS * 2.0)   # giây mô phỏng / phút đồng hồ → quy về "/ 10 phút đồng hồ"
		var k10 := Cfg.HALF_SECONDS * 2.0 / 9.0 / tt
		sp.append("%s: xG %.2f · sút %.1f · bàn %.2f · cầm bóng %d%% (/ 10 phút)" % [st_, g.call("xg " + st_) * k10, g.call("sh " + st_) * k10, g.call("g " + st_) * k10, int(100.0 * g.call("poss " + st_) / tt)])
	print("  Theo trạng thái tỉ số (mỗi đội): " + " | ".join(sp))
	print("  Từng bị dẫn → không thua %d%% (%d lần) · từng dẫn → không thắng %d%% (%d lần) · bàn %.2f / trận (sau 70': %.2f) · xG %.2f" % [
		int(100.0 * g.call("bị dẫn → không thua") / maxf(1.0, g.call("từng bị dẫn"))), int(g.call("từng bị dẫn")),
		int(100.0 * g.call("dẫn → không thắng") / maxf(1.0, g.call("từng dẫn"))), int(g.call("từng dẫn")),
		g.call("bàn") / n, g.call("bàn 70+") / n, g.call("xg") / n])


# ─── Thủ môn ra khỏi vòng cấm ────────────────────────────────────────────────

## Lượt TM ra ngoài vòng cấm (đuổi / đón / cầm bóng ngoài vòng cấm). Mỗi cú chạm bóng (phá / chuyền / dẫn) của TM ngoài vòng cấm:
## đối thủ gần nhất cách bao xa, ≥ 2 đối thủ trong 6 m; 6 s sau đội TM còn giữ bóng không; đối thủ sút / ghi bàn trong 8 s.
## Người ép thủ môn (nhãn "Ép thủ môn"): số mẫu + tốc độ TB (% vmax).
func _gkout() -> void:
	var n := int(args.get("n", "8"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var out_prev := [false, false]
		var follow: Array = []     # [đội TM, t0, đã chốt giữ/mất, sh0 đối thủ, bàn0 đối thủ]
		var kt := -1.0
		var owner_prev: MPlayer = null
		while m.phase != Match.FULLTIME:
			_step(m)
			if m.phase != Match.PLAY:
				owner_prev = null
				continue
			for T: MTeam in m.teams:
				var g := T.gk()
				if g == null:
					continue
				var out := (m.ball.owner == g and not m.in_box(T.idx, g.pos)) or Brain.gk_going_out(m, g)
				if out and not out_prev[T.idx]:
					add.call("lượt ra")
				out_prev[T.idx] = out
			# TM chạm bóng ngoài vòng cấm: nhận bóng (thành người cầm) hoặc sút / phá / chuyền
			var touch: MPlayer = null
			if m.ball.owner != null and m.ball.owner != owner_prev and m.ball.owner.is_gk and not m.in_box(m.ball.owner.team, m.ball.owner.pos):
				touch = m.ball.owner
			if m.ball.kick_time != kt:
				kt = m.ball.kick_time
				var kk := m.ball.kicker
				if kk != null and kk.is_gk and not m.in_box(kk.team, kk.pos) and touch == null:
					touch = kk
			owner_prev = m.ball.owner
			if touch != null:
				var O: MTeam = m.teams[1 - touch.team]
				var nd := 99.0
				var close := 0
				for q: MPlayer in O.on_pitch():
					var dq := q.pos.distance_to(touch.pos)
					nd = minf(nd, dq)
					if dq < 6.0:
						close += 1
				add.call("chạm")
				add.call("chạm kc", nd)
				add.call("chạm <3", 1.0 if nd < 3.0 else 0.0)
				add.call("chạm 2 người", 1.0 if close >= 2 else 0.0)
				follow.append([touch.team, m.time, false, int(O.stats["sh"]), O.score])
			for k in range(follow.size() - 1, -1, -1):
				var f: Array = follow[k]
				var age := m.time - float(f[1])
				var O2: MTeam = m.teams[1 - int(f[0])]
				if age >= 6.0 and not bool(f[2]):
					f[2] = true
					add.call("giữ", 1.0 if m.poss_team == int(f[0]) else 0.0)
				if age >= 8.0:
					add.call("sút sau", 1.0 if int(O2.stats["sh"]) > int(f[3]) else 0.0)
					add.call("bàn sau", 1.0 if O2.score > int(f[4]) else 0.0)
					follow.remove_at(k)
			if m.tick % 5 == 0:
				for p: MPlayer in m.on:
					if p.shape_tag == "Ép thủ môn" and (p.mode == MPlayer.SHAPE or p.mode == MPlayer.PRESS):
						add.call("ép n")
						add.call("ép tốc", p.vel.length() / maxf(1.0, p.vmax))
		if args.has("list"):
			print("  trận %d seed %d %s-%s: ép thủ môn %d · chặn phá %d" % [i, int(args.get("seed0", "40")) + i, m.teams[0].short, m.teams[1].short, int(m.dbg.get("gk_hunt", 0)), int(m.dbg.get("gk_chargedown", 0))])
		add.call("chặn phá", float(m.dbg.get("gk_chargedown", 0)))
		add.call("bàn", float(m.teams[0].score + m.teams[1].score))
	var g2 := func(k: String) -> float: return float(c.get(k, 0.0))
	var tn := maxf(1.0, g2.call("chạm"))
	print("%d trận — thủ môn ra khỏi vòng cấm (%s)" % [n, "ép thủ môn BẬT" if Cfg.GK_OUT_PRESS else "TẮT"])
	print("  Lượt ra %.1f / trận · chạm bóng ngoài vòng cấm %.1f / trận: đối thủ gần nhất %.1f m, < 3 m %d%%, ≥ 2 người trong 6 m %d%% · 6 s sau còn giữ bóng %d%% · đối thủ sút trong 8 s %d%% · ghi bàn %d%%" % [
		g2.call("lượt ra") / n, g2.call("chạm") / n, g2.call("chạm kc") / tn, int(100.0 * g2.call("chạm <3") / tn), int(100.0 * g2.call("chạm 2 người") / tn),
		int(100.0 * g2.call("giữ") / tn), int(100.0 * g2.call("sút sau") / tn), int(100.0 * g2.call("bàn sau") / tn)])
	print("  Người ép thủ môn: %.0f mẫu / trận, tốc TB %d%% vmax · bị chặn phá %.2f / trận · bàn %.2f / trận" % [
		g2.call("ép n") / n, int(100.0 * g2.call("ép tốc") / maxf(1.0, g2.call("ép n"))), g2.call("chặn phá") / n, g2.call("bàn") / n])

## Soi điều kiện TM ra khỏi vòng cấm: in trạng thái TM mỗi lần gk_going_out bật (cạnh lên).
func _gkdbg() -> void:
	var m := _match(0)
	var prev := [false, false]
	while m.phase != Match.FULLTIME:
		_step(m)
		for T: MTeam in m.teams:
			var g := T.gk()
			var on_ := m.phase == Match.PLAY and Brain.gk_going_out(m, g)
			if on_ and not prev[T.idx]:
				var rf := m.tf(T.idx, g.recv_point)
				print("%s %s mode=%d recv f=%.1f y=%.1f pos f=%.1f sweep=%.2f tag=%s target=(%.1f,%.1f) recv=(%.1f,%.1f) ball=%s" % [m.minute_str(), g.short, g.mode, rf.x, rf.y, m.tf(T.idx, g.pos).x, g.ps_val("sweeper"), g.shape_tag, g.target.x, g.target.y, g.recv_point.x, g.recv_point.y, m.ball.kind])
			prev[T.idx] = on_
			if args.has("t0") and m.time >= float(args["t0"]) and m.time <= float(args["t0"]) + 1.5 and m.tick % 3 == 0:
				var rf2 := m.tf(T.idx, g.recv_point)
				print("  t=%.2f %s mode=%d going=%s recv f=%.1f y=%.1f pos=(%.1f,%.1f) target=(%.1f,%.1f) urg=%.2f vel=%.1f wait=%.2f tag=%s" % [m.time, g.short, g.mode, str(on_), rf2.x, rf2.y, g.pos.x, g.pos.y, g.target.x, g.target.y, g.urg, g.vel.length(), g.wait, g.shape_tag])


# ─── Hậu vệ cầm bóng ở 1/3 sân nhà ───────────────────────────────────────────

## Mỗi lần hậu vệ (CB / hậu vệ biên) nhận bóng ở 1/3 sân nhà (< 35 m): giữ bao lâu, kết thúc thế nào — chuyền / phất / phá /
## bị tắc / bóng ra ngoài (đối thủ được ném biên / phạt góc) — áp lực lúc kết thúc, cách đường biên dọc bao xa.
func _defball() -> void:
	var n := int(args.get("n", "8"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	var dfr := ["CB", "LB", "RB", "LWB", "RWB"]
	for i in n:
		var m := _match(i)
		var cur := {}
		var loose := {}
		while m.phase != Match.FULLTIME:
			var kt := m.ball.kick_time
			_step(m)
			# Bóng lỏng sau khi hậu vệ mất bóng: theo 3 s xem có ra ngoài không
			if not loose.is_empty():
				var lp: MPlayer = loose["p"]
				if m.phase == Match.DEAD:
					var rt := int(m.restart.get("team", -1))
					add.call("end " + ("bóng bật ra ngoài (đối thủ hưởng)" if rt != lp.team else "bóng bật ra ngoài (mình hưởng)"))
					loose = {}
				elif m.ball.owner != null:
					add.call("end " + ("bóng bật → đối thủ" if m.ball.owner.team != lp.team else "bóng bật → mình"))
					loose = {}
				elif m.time - float(loose["t"]) > 3.0:
					add.call("end bóng bật → mình")
					loose = {}
			if not cur.is_empty():
				var p: MPlayer = cur["p"]
				if m.ball.owner == p and m.phase == Match.PLAY:
					cur["pr"] = m.pressure(p)
					cur["nd"] = m.nearest_opp_dist(p.team, p.pos)
				var done := ""
				if m.phase == Match.DEAD:
					var rt2 := int(m.restart.get("team", -1))
					done = "ra ngoài khi đang cầm (đối thủ hưởng)" if rt2 != p.team else "ra ngoài khi đang cầm (mình hưởng)"
					if args.has("show") and rt2 != p.team:
						print("   OUT %s %s %s restart=%s tag='%s' urg=%.2f press=%.2f nd=%.1f vị trí f=%.1f y=%.1f carry_to f=%.1f y=%.1f hold=%.1f" % [m.minute_str(), p.short, p.role, String(m.restart.get("kind", "")), p.carry_tag, p.urg, float(cur.get("pr", 0.0)), float(cur.get("nd", 0.0)), m.tf(p.team, p.pos).x, m.tf(p.team, p.pos).y, m.tf(p.team, p.carry_to).x, m.tf(p.team, p.carry_to).y, m.time - float(cur["t0"])])
				elif m.ball.kick_time != kt and m.ball.kicker == p:
					done = "đá " + String(m.ball.kind)
				elif m.ball.owner != p:
					if m.ball.owner != null and m.ball.owner.team != p.team:
						done = "bị tắc"
					elif m.ball.owner == null:
						done = "LOOSE"
					else:
						done = "đá pass"
				if done != "":
					var hold := m.time - float(cur["t0"])
					var edge := 34.0 - absf(m.tf(p.team, p.pos).y)
					add.call("n")
					add.call("hold", hold)
					add.call("press", m.pressure(p))
					add.call("edge", edge)
					add.call("edge<4", 1.0 if edge < 4.0 else 0.0)
					add.call("hold>3", 1.0 if hold > 3.0 else 0.0)
					if done == "LOOSE":
						loose = {"p": p, "t": m.time}
						add.call("bị tắc bật ra")
					else:
						add.call("end " + done)
						add.call("hold " + done, hold)
						add.call("cnt " + done)
					cur = {}
			var o := m.ball.owner
			if cur.is_empty() and o != null and m.phase == Match.PLAY and dfr.has(o.role) and _club_ok(m.teams[o.team]):
				var of := m.tf(o.team, o.pos)
				if of.x < 35.0:
					cur = {"p": o, "t0": m.time}
		for kk in m.dbg:
			if String(kk).begins_with("clear_"):
				add.call("dbg " + String(kk), float(m.dbg[kk]))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var tn := maxf(1.0, g.call("n"))
	var co := maxf(1.0, g.call("dbg clear_ok"))
	var vs := []
	for k in c.keys():
		if String(k).begins_with("dbg clear_vs_"):
			vs.append("%s %d%%" % [String(k).substr(13), int(100.0 * float(c[k]) / co)])
	print("  Phá bóng được xét %.1f lần / trận · U phá TB %.4f vs phương án tốt nhất khác TB %.4f · lúc đó tốt nhất là: %s" % [g.call("dbg clear_ok") / n, g.call("dbg clear_u_sum") / co, g.call("dbg clear_best_sum") / co, " · ".join(vs)])
	print("%d trận — hậu vệ cầm bóng ở 1/3 sân nhà: %.1f lần / trận · giữ TB %.2f s (> 3 s: %d%%) · áp lực lúc xử lý %.2f · cách biên dọc lúc xử lý %.1f m (< 4 m: %d%%)" % [
		n, tn / n, g.call("hold") / tn, int(100.0 * g.call("hold>3") / tn), g.call("press") / tn, g.call("edge") / tn, int(100.0 * g.call("edge<4") / tn)])
	var keys: Array = []
	for k in c.keys():
		if String(k).begins_with("end "):
			keys.append(String(k))
	keys.sort_custom(func(a: String, b: String) -> bool: return float(c[a]) > float(c[b]))
	for k in keys:
		var kk := String(k).substr(4)
		var hn: float = g.call("cnt " + kk)
		print("  %-42s %5.1f / trận  %4.1f%%%s" % [kk, g.call(k) / n, 100.0 * g.call(k) / tn, ("  giữ TB %.2f s" % (g.call("hold " + kk) / hn)) if hn > 0.0 else ""])

# ─── Dáng khối đội (low / mid / high block) ──────────────────────────────────

## Mỗi 0.5 s, theo pha (có bóng / không bóng) và vùng bóng (khung đội, m từ khung thành mình): vạch hàng thủ (cầu thủ ngoài sân
## sâu nhất), người cao nhất, chiều dài / ngang đội hình, tiền đạo cắm (CF/SS — hoặc tiền đạo cao nhất), hàng thủ trễ so với vạch
## đích của não đội (T.line_f / att_line_f) + % hậu vệ gần như đứng yên khi trễ > 6 m. Kèm độ dốc vạch hàng thủ theo vị trí bóng.
func _block() -> void:
	var n := int(args.get("n", "8"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	var zones := [[0.0, 25.0], [25.0, 45.0], [45.0, 65.0], [65.0, 85.0], [85.0, 106.0]]
	var reg := {}   # pha → [n, Σx, Σy, Σxx, Σxy]
	for i in n:
		var m := _match(i)
		var tick := 0
		while m.phase != Match.FULLTIME:
			_step(m)
			tick += 1
			if m.phase != Match.PLAY or tick % 15 != 0:
				continue
			for T: MTeam in m.teams:
				if not _club_ok(T):
					continue
				var bt := m.tf(T.idx, m.ball.pos)
				var ph := "CÓ bóng" if m.poss_team == T.idx else "KHÔNG bóng"
				var zi := 0
				for k in zones.size():
					if bt.x >= float(zones[k][0]) and bt.x < float(zones[k][1]):
						zi = k
				var deep := 999.0
				var top := -999.0
				var ymin := 999.0
				var ymax := -999.0
				var st := -999.0
				var stand := 0
				var dfn := 0
				for p: MPlayer in T.on_pitch():
					if p.is_gk:
						continue
					var pf := m.tf(T.idx, p.pos)
					deep = minf(deep, pf.x)
					top = maxf(top, pf.x)
					ymin = minf(ymin, pf.y)
					ymax = maxf(ymax, pf.y)
					if p.role == "CF" or p.role == "SS":
						st = maxf(st, pf.x)
					if Tac.ROLE_GROUP.get(p.role, "MF") == "DF":
						dfn += 1
						if p.vel.length() < 1.2:
							stand += 1
				if st < -900.0:
					for p: MPlayer in T.on_pitch():
						if Brain.FWD_ROLES.has(p.role):
							st = maxf(st, m.tf(T.idx, p.pos).x)
				var tgt_line := T.line_f if ph == "KHÔNG bóng" else T.att_line_f
				var key := "%s|%d" % [ph, zi]
				add.call(key + "|n")
				add.call(key + "|ball", bt.x)
				add.call(key + "|line", deep)
				add.call(key + "|top", top)
				add.call(key + "|len", top - deep)
				add.call(key + "|wid", ymax - ymin)
				add.call(key + "|st", st)
				add.call(key + "|lag", absf(deep - tgt_line))
				if absf(deep - tgt_line) > 6.0:
					add.call(key + "|lagn")
					add.call(key + "|stand", float(stand) / maxf(1.0, float(dfn)))
				var r: Array = reg.get(ph, [0.0, 0.0, 0.0, 0.0, 0.0])
				r[0] += 1.0
				r[1] += bt.x
				r[2] += deep
				r[3] += bt.x * bt.x
				r[4] += bt.x * deep
				reg[ph] = r
	print("%d trận — dáng khối đội (%s); m tính từ khung thành mình" % [n, String(args.get("club", "cả 2 đội"))])
	for ph in ["KHÔNG bóng", "CÓ bóng"]:
		var r: Array = reg.get(ph, [1.0, 0.0, 0.0, 1.0, 0.0])
		var nn := float(r[0])
		var slope := (nn * float(r[4]) - float(r[1]) * float(r[2])) / maxf(1.0, nn * float(r[3]) - float(r[1]) * float(r[1]))
		print("  %s — vạch hàng thủ đi theo bóng: độ dốc %.2f (1.0 = bóng tiến 10 m hàng thủ tiến 10 m)" % [ph, slope])
		print("    %-9s %6s %8s %9s %8s %8s %9s %9s %s" % ["bóng ở", "mẫu", "hàng thủ", "người cao", "dài", "ngang", "tiền đạo", "trễ vạch", "(trễ > 6 m: % mẫu · % hậu vệ đứng yên)"])
		for k in zones.size():
			var key := "%s|%d" % [ph, k]
			var cn := float(c.get(key + "|n", 0.0))
			if cn < 1.0:
				continue
			var g := func(s: String) -> float: return float(c.get(key + "|" + s, 0.0)) / cn
			var ln := float(c.get(key + "|lagn", 0.0))
			print("    %3d–%-3d m %6d %8.1f %9.1f %8.1f %8.1f %9.1f %9.1f   %d%% · %d%%" % [int(zones[k][0]), int(minf(105.0, float(zones[k][1]))), int(cn), g.call("line"), g.call("top"), g.call("len"), g.call("wid"), g.call("st"), g.call("lag"),
				int(100.0 * ln / cn), int(100.0 * float(c.get(key + "|stand", 0.0)) / maxf(1.0, ln))])

# ─── Độ "thật" tổng thể (so với số trung bình bóng đá thật) ─────────────────

## Mỗi trận (2 đội cộng lại): bàn, xG, sút, trúng đích, chuyển hoá, xG / cú sút, chuyền + % thành công, chọc khe / tạt + % thành công,
## phạm lỗi, thẻ, phạt góc, việt vị, % thời gian bóng lăn; bàn theo kiểu: đánh đầu, từ phạt góc / đá phạt (≤ 8 s sau tình huống
## cố định), phạt đền, sút xa (> 18 m), phản công.
func _realism() -> void:
	var n := int(args.get("n", "12"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var sc0 := 0
		var last_rs := ""
		var last_rs_t := -99.0
		var cur_rs := ""
		var play_t := 0.0
		var all_t := 0.0
		while m.phase != Match.FULLTIME:
			var ph0 := m.phase
			if ph0 == Match.DEAD:
				cur_rs = String(m.restart.get("kind", ""))
			_step(m)
			if ph0 == Match.DEAD and m.phase == Match.PLAY:
				last_rs = cur_rs
				last_rs_t = m.time
			if m.phase == Match.PLAY or m.phase == Match.DEAD:
				all_t += Cfg.DT
				if m.phase == Match.PLAY:
					play_t += Cfg.DT
			var sc: int = m.teams[0].score + m.teams[1].score
			if sc != sc0:
				sc0 = sc
				add.call("g")
				var sl: Array = m.shotlog[m.shotlog.size() - 1] if not m.shotlog.is_empty() else [0, 0.0, 0.0, 0.0, 0.0, "", 0]
				var kind := String(sl[5])
				var st := int(sl[0])
				if kind == "header":
					add.call("g đánh đầu")
				if kind == "penalty":
					add.call("g phạt đền")
				elif (last_rs == "corner" or last_rs == "freekick") and m.time - last_rs_t < 8.0:
					add.call("g cố định")
				if float(sl[1]) > 18.0 and kind != "penalty":
					add.call("g sút xa")
				if st >= 0 and st < 2 and m.teams[st].counter_until > m.time - 1.5:
					add.call("g phản công")
		for kk in m.dbg:
			if String(kk).begins_with("corner_src") or String(kk) == "cross_block" or String(kk).begins_with("sk_") or String(kk) == "tac_foul" or String(kk).begins_with("sp_foul") or String(kk).begins_with("hd_") \
					or String(kk).begins_with("slide") or String(kk) == "def_collide" or String(kk) == "appeal" or String(kk) == "cover_line":
				add.call("dbg " + String(kk), float(m.dbg[kk]))
		for sl2 in m.shotlog:
			if String(sl2[5]) == "header":
				add.call("hsh")
				add.call("hxg", float(sl2[2]))
		add.call("play", play_t)
		add.call("all", all_t)
		for T: MTeam in m.teams:
			for k in ["xg", "sh", "sh_on", "pas", "pas_ok", "through", "through_ok", "cross", "cross_ok", "fouls", "yc", "rc", "corners", "offsides"]:
				add.call(k, float(T.stats[k]))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var nn := float(n)
	var gl := maxf(1.0, g.call("g"))
	print("%d trận (2 đội cộng lại, / trận)" % n)
	print("  Bàn %.2f · xG %.2f · sút %.1f (trúng đích %d%%) · chuyển hoá %d%% · xG / cú sút %.3f" % [g.call("g") / nn, g.call("xg") / nn, g.call("sh") / nn,
		int(100.0 * g.call("sh_on") / maxf(1.0, g.call("sh"))), int(100.0 * g.call("g") / maxf(1.0, g.call("sh"))), g.call("xg") / maxf(1.0, g.call("sh"))])
	print("  Chuyền %.0f (%d%%) · chọc khe %.1f (%d%%) · tạt %.1f (%d%%)" % [g.call("pas") / nn, int(100.0 * g.call("pas_ok") / maxf(1.0, g.call("pas"))),
		g.call("through") / nn, int(100.0 * g.call("through_ok") / maxf(1.0, g.call("through"))), g.call("cross") / nn, int(100.0 * g.call("cross_ok") / maxf(1.0, g.call("cross")))])
	print("  Phạm lỗi %.1f · thẻ vàng %.2f · thẻ đỏ %.2f · phạt góc %.1f · việt vị %.1f · bóng lăn %d%% thời gian" % [g.call("fouls") / nn, g.call("yc") / nn, g.call("rc") / nn,
		g.call("corners") / nn, g.call("offsides") / nn, int(100.0 * g.call("play") / maxf(1.0, g.call("all")))])
	var srcs := []
	for k in c.keys():
		if String(k).begins_with("dbg "):
			srcs.append("%s %.1f" % [String(k).substr(4), float(c[k]) / nn])
	print("  Nguồn bóng ra sau vạch / chặn tạt (lần / trận): " + " · ".join(srcs))
	print("  Đánh đầu dứt điểm %.1f cú / trận · xG TB %.3f · thành bàn %d%% (bàn đánh đầu %.2f / trận)" % [g.call("hsh") / nn, g.call("hxg") / maxf(1.0, g.call("hsh")),
		int(100.0 * g.call("g đánh đầu") / maxf(1.0, g.call("hsh"))), g.call("g đánh đầu") / nn])
	for sk in ["sk", "no"]:
		var hn: float = g.call("dbg hd_n_" + sk)
		print("    Đánh đầu %s kỹ năng Heading: %.1f cú / trận · thành bàn %d%%" % ["CÓ" if sk == "sk" else "KHÔNG", hn / nn, int(100.0 * g.call("dbg hd_g_" + sk) / maxf(1.0, hn))])
	for tier in ["giỏi", "thường"]:
		var sn: float = g.call("dbg slidet_n_" + tier)
		if sn > 0.0:
			print("    Xoạc (%s): %.1f / trận · trúng %d%% · phạm lỗi %d%%" % [tier, sn / nn, int(100.0 * g.call("dbg slidet_ok_" + tier) / sn), int(100.0 * g.call("dbg slidet_foul_" + tier) / sn)])
	print("  Bàn theo kiểu: đánh đầu %d%% · từ phạt góc / đá phạt %d%% · phạt đền %d%% · sút xa > 18 m %d%% · phản công %d%%" % [int(100.0 * g.call("g đánh đầu") / gl),
		int(100.0 * g.call("g cố định") / gl), int(100.0 * g.call("g phạt đền") / gl), int(100.0 * g.call("g sút xa") / gl), int(100.0 * g.call("g phản công") / gl)])

# ─── Hành vi "thật" (mục 5): tín hiệu pressing · che đường chuyền · nửa xoay người · câu giờ · sân nhà ─────

func _real5() -> void:
	var n := int(args.get("n", "12"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var tu := [-99.0, -99.0]
		var trs: Array = []          # [đội phòng ngự, t0, kiểu, đã đoạt]
		var bt: Array = []           # [người nhận quay lưng / mở người, kiểu, t0]
		var owner_prev: MPlayer = null
		var kt := -1.0
		var tick := 0
		while m.phase != Match.FULLTIME:
			var kicker0 := m.ball.kicker
			var kt0 := m.ball.kick_time
			var own0 := m.ball.owner
			var poss0 := m.poss_team
			_step(m)
			tick += 1
			if m.phase != Match.PLAY:
				owner_prev = null
				continue
			# Tín hiệu pressing mới
			for T: MTeam in m.teams:
				if T.trig_until > float(tu[T.idx]) + 1.0:
					trs.append([T.idx, m.time, T.trig_kind, false])
					add.call("trig " + T.trig_kind)
				tu[T.idx] = T.trig_until
			for k in range(trs.size() - 1, -1, -1):
				var tr: Array = trs[k]
				if m.poss_team == int(tr[0]) and not bool(tr[3]):
					tr[3] = true
				if m.time - float(tr[1]) > 3.0:
					add.call("trig_won " + String(tr[2]), 1.0 if bool(tr[3]) else 0.0)
					trs.remove_at(k)
			# Nhận bóng: mở người / quay lưng → hành động kế tiếp
			var o := m.ball.owner
			if o != null and o != owner_prev and not o.is_gk and o.recv_kind != "":
				bt.append([o, "Quay lưng" if o.recv_kind == "back" else "Mở người", m.time])
			owner_prev = o
			for k in range(bt.size() - 1, -1, -1):
				var e: Array = bt[k]
				var p: MPlayer = e[0]
				var res := ""
				if m.ball.kick_time != kt0 and m.ball.kicker == p:
					var to: Vector2 = m.ball.target
					var dx := m.tf(p.team, to).x - m.tf(p.team, p.pos).x
					res = "nhả về / ngang" if dx < 3.0 else "lên phía trước"
				elif m.ball.owner != p:
					res = "mất bóng" if (m.ball.owner != null and m.ball.owner.team != p.team) else ""
					if m.ball.owner == null and m.ball.kicker != p:
						res = "mất bóng"
				if res == "" and m.ball.owner != p:
					bt.remove_at(k)
					continue
				if res != "":
					add.call("recv " + String(e[1]))
					add.call("recv " + String(e[1]) + " → " + res)
					add.call("recv " + String(e[1]) + " t", m.time - float(e[2]))
					bt.remove_at(k)
			# Che đường chuyền: mẫu + đường chuyền của đối thủ (người cầm ở phần sân nhà của họ) vào tiền vệ trụ / trung tâm
			if m.ball.kick_time != kt0 and m.ball.kicker != null and m.ball.kind == "pass" and m.ball.intended != null:
				var kk := m.ball.kicker
				var q := m.ball.intended
				if m.tf(kk.team, kk.pos).x < 45.0 and (q.role == "DMF" or q.role == "CMF"):
					add.call("piv n")
					c["_piv_" + str(m.ball.kick_time)] = q
			if tick % 15 == 0:
				for p: MPlayer in m.on:
					if p.shape_tag == "Che đường chuyền":
						add.call("shadow")
		# Đường chuyền vào tiền vệ trụ có tới chân không: đếm qua dbg của trận không có → xấp xỉ bằng tỉ lệ chuyền chung (bỏ qua)
		for T: MTeam in m.teams:
			add.call("waste_sec", T.waste_sec)
		add.call("waste_corner", float(m.dbg.get("waste_corner", 0)))
		for e: Dictionary in m.events:
			if String(e["text"]).find("vì câu giờ") >= 0:
				add.call("waste_add")
		var hs: int = m.teams[0].score
		var as_: int = m.teams[1].score
		add.call("home g", float(hs))
		add.call("away g", float(as_))
		add.call("home " + ("thắng" if hs > as_ else ("hoà" if hs == as_ else "thua")))
		add.call("g", float(hs + as_))
		add.call("xg", float(m.teams[0].stats["xg"]) + float(m.teams[1].stats["xg"]))
		add.call("pw", float(m.teams[0].stats["press_win"]) + float(m.teams[1].stats["press_win"]))
		for kk in m.dbg:
			if String(kk).begins_with("btdec_"):
				add.call(String(kk), float(m.dbg[kk]))
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var nn := float(n)
	print("%d trận" % n)
	var tk := []
	for kind in ["back", "back_to_goal", "line"]:
		var cnt: float = g.call("trig " + kind)
		tk.append("%s %.1f / trận (đoạt lại trong 3 s %d%%)" % [kind, cnt / nn, int(100.0 * g.call("trig_won " + kind) / maxf(1.0, cnt))])
	print("  Tín hiệu pressing: " + " · ".join(tk) + " · pressing đoạt bóng %.1f / trận" % (g.call("pw") / nn))
	for kind in ["Mở người", "Quay lưng"]:
		var cnt := maxf(1.0, g.call("recv " + kind))
		var parts := []
		for r in ["nhả về / ngang", "lên phía trước", "mất bóng"]:
			parts.append("%s %d%%" % [r, int(100.0 * g.call("recv " + kind + " → " + r) / cnt)])
		print("  Nhận bóng %s: %.1f / trận · xử lý sau %.2f s · %s" % [kind, g.call("recv " + kind) / nn, g.call("recv " + kind + " t") / cnt, " · ".join(parts)])
	if args.has("dbg"):
		for kk in c.keys():
			if String(kk).begins_with("btdec_"):
				print("    %s %.1f / trận" % [kk, float(c[kk]) / nn])
	print("  Che đường chuyền: %.0f mẫu / trận · đối thủ chuyền từ phần sân nhà vào tiền vệ trụ / trung tâm %.1f / trận" % [g.call("shadow") / nn, g.call("piv n") / nn])
	print("  Câu giờ: %.1f s mô phỏng / trận · bù thêm vì câu giờ %d / %d trận · ôm bóng góc cờ %.1f lần / trận" % [g.call("waste_sec") / nn, int(g.call("waste_add")), n, g.call("waste_corner") / nn])
	print("  Sân nhà: bàn %.2f – %.2f · thắng / hoà / thua %d / %d / %d · bàn %.2f · xG %.2f / trận" % [g.call("home g") / nn, g.call("away g") / nn, int(g.call("home thắng")), int(g.call("home hoà")), int(g.call("home thua")), g.call("g") / nn, g.call("xg") / nn])

# ─── Hàng thủ khi đồng đội phòng ngự cầm bóng ở sân nhà ─────────────────────

## Mỗi 0.25 s khi người cầm bóng là CB / hậu vệ biên / WB ở phần sân nhà (< 50 m): các hậu vệ còn lại + tiền vệ trụ — tốc độ TB,
## % gần như đứng yên (< 1 m/s), % có đường chuyền thoáng từ người cầm bóng (không đối thủ nào cách đường < 1.8 m), cách bóng TB.
## Kết thúc lượt cầm bóng: chuyền về trung vệ / sang ngang / lên, bị mất bóng.
func _backsup() -> void:
	var n := int(args.get("n", "8"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	var dfr := ["CB", "LB", "RB", "LWB", "RWB"]
	for i in n:
		var m := _match(i)
		var tick := 0
		while m.phase != Match.FULLTIME:
			_step(m)
			tick += 1
			if m.phase != Match.PLAY or tick % 8 != 0:
				continue
			var o := m.ball.owner
			if o == null or not dfr.has(o.role) or m.tf(o.team, o.pos).x > 50.0:
				continue
			var ck := "khi CB cầm" if o.role == "CB" else "khi hậu vệ biên cầm"
			var O: MTeam = m.teams[1 - o.team]
			for p: MPlayer in m.teams[o.team].on_pitch():
				if p == o or p.is_gk or not (dfr.has(p.role) or p.role == "DMF"):
					continue
				var g := "CB" if p.role == "CB" else ("DMF" if p.role == "DMF" else "hậu vệ biên")
				var key: String = ck + "|" + g
				add.call(key + "|n")
				add.call(key + "|v", p.vel.length())
				add.call(key + "|still", 1.0 if p.vel.length() < 1.0 else 0.0)
				add.call(key + "|d", p.pos.distance_to(o.pos))
				var open := true
				for q: MPlayer in O.on_pitch():
					var dl := o.pos.distance_to(p.pos)
					var along := (q.pos - o.pos).dot((p.pos - o.pos) / maxf(dl, 0.1))
					if along > 1.0 and along < dl - 0.5 and m._point_line_dist(q.pos, o.pos, p.pos) < 1.8:
						open = false
						break
				add.call(key + "|open", 1.0 if open else 0.0)
	print("%d trận — hàng thủ khi đồng đội phòng ngự cầm bóng ở phần sân nhà (mẫu mỗi 0.25 s)" % n)
	for ck in ["khi hậu vệ biên cầm", "khi CB cầm"]:
		for g in ["CB", "hậu vệ biên", "DMF"]:
			var key: String = ck + "|" + g
			var cn := float(c.get(key + "|n", 0.0))
			if cn < 1.0:
				continue
			print("  %-20s %-12s tốc TB %.1f m/s · đứng yên %d%% · cách bóng %.1f m · đường chuyền thoáng %d%%" % [ck, g, float(c.get(key + "|v", 0.0)) / cn,
				int(100.0 * float(c.get(key + "|still", 0.0)) / cn), float(c.get(key + "|d", 0.0)) / cn, int(100.0 * float(c.get(key + "|open", 0.0)) / cn)])

# ─── Chọc khe: sau lưng hàng thủ vs trước hàng thủ + việt vị ─────────────────

## Mỗi đường "through" (sệt) / phất bổng vào khoảng trống: điểm đến so với vạch việt vị lúc chuyền (sau lưng hàng thủ / trước hàng thủ),
## kết quả (tới chân / đồng đội khác / đối thủ / bị thổi việt vị / ra ngoài), sút trong 6 s. Kèm số việt vị / trận.
func _through() -> void:
	var n := int(args.get("n", "12"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var cur := {}
		while m.phase != Match.FULLTIME:
			var kt := m.ball.kick_time
			var off0: int = m.teams[0].stats["offsides"] + m.teams[1].stats["offsides"]
			_step(m)
			if m.ball.kick_time != kt and m.ball.kicker != null:
				if not cur.is_empty():
					cur = {}
				var k := String(m.ball.kind)
				var q := m.ball.intended
				if q != null and (k == "through" or (k == "lofted" and m.ball.calib_kind.ends_with("_space"))):
					var line := m.offside_line_f(q.team)
					var zone := "sau lưng hàng thủ" if m.tf(q.team, m.ball.target).x > line + 0.5 else "trước hàng thủ"
					cur = {"key": ("chọc sệt " if k == "through" else "phất khoảng trống ") + zone, "q": q, "t": m.time, "sh": int(m.teams[q.team].stats["sh"])}
					add.call(String(cur["key"]) + "|n")
				continue
			if cur.is_empty():
				continue
			var q2: MPlayer = cur["q"]
			var key := String(cur["key"])
			var off1: int = m.teams[0].stats["offsides"] + m.teams[1].stats["offsides"]
			var res := ""
			if off1 > off0:
				res = "việt vị"
			elif m.phase == Match.DEAD:
				res = "ra ngoài / bóng chết"
			elif m.ball.owner != null:
				res = "tới chân" if m.ball.owner == q2 else ("đồng đội khác" if m.ball.owner.team == q2.team else "đối thủ")
			if res != "":
				add.call(key + "|" + res)
				cur = {}
			elif m.time - float(cur["t"]) > 6.0:
				cur = {}
		for T: MTeam in m.teams:
			add.call("offsides", float(T.stats["offsides"]))
	print("%d trận — chọc khe / phất vào khoảng trống (2 đội) · việt vị %.1f / trận" % [n, float(c.get("offsides", 0.0)) / n])
	for key in ["chọc sệt sau lưng hàng thủ", "chọc sệt trước hàng thủ", "phất khoảng trống sau lưng hàng thủ", "phất khoảng trống trước hàng thủ"]:
		var cn := float(c.get(key + "|n", 0.0))
		if cn < 1.0:
			continue
		var parts := []
		for r in ["tới chân", "đồng đội khác", "đối thủ", "việt vị", "ra ngoài / bóng chết"]:
			parts.append("%s %d%%" % [r, int(round(100.0 * float(c.get(key + "|" + r, 0.0)) / cn))])
		print("  %-38s %5.1f / trận · %s" % [key, cn / n, " · ".join(parts)])

## Soi: sau mỗi pha "đưa bóng ra sau vạch" (dbg corner_src_*) 3 s → phạt góc / phát bóng lên / ném biên / còn trong sân (ai có bóng).
func _cornerdbg() -> void:
	var n := int(args.get("n", "8"))
	var c := {}
	for i in n:
		var m := _match(i)
		var prev := {}
		var watch: Array = []
		while m.phase != Match.FULLTIME:
			_step(m)
			for kk in m.dbg:
				var ks := String(kk)
				if ks.begins_with("corner_src_") and int(m.dbg[kk]) > int(prev.get(ks, 0)):
					watch.append([ks, m.time, m.ball.last_touch.team if m.ball.last_touch != null else -1])
				prev[ks] = int(m.dbg[kk])
			for k in range(watch.size() - 1, -1, -1):
				var w: Array = watch[k]
				var res := ""
				if m.phase == Match.DEAD:
					res = String(m.restart.get("kind", "?"))
				elif m.ball.owner != null:
					res = "trong sân → " + ("đội phòng ngự" if m.ball.owner.team == int(w[2]) else "đội tấn công")
				elif m.time - float(w[1]) > 3.0:
					res = "trong sân (bóng lỏng 3 s)"
				if res != "":
					var key := String(w[0]) + " → " + res
					c[key] = int(c.get(key, 0)) + 1
					watch.remove_at(k)
	var ks2: Array = c.keys()
	ks2.sort()
	for k in ks2:
		print("  %-70s %.2f / trận" % [String(k), float(c[k]) / n])

# ─── Cầu thủ chạy cánh trống ở biên 1/3 cuối ────────────────────────────────

## Mỗi 0.5 s khi đội có bóng ở 40 m cuối: có đồng đội đứng ở biên 1/3 cuối (≥ 62 m, |y| ≥ 16) trống > 10 m không (mẫu "có cánh trống").
## Đường chuyền (sệt / bổng) tới người ở biên 1/3 cuối đang trống > 8 m: số lần / trận, tới chân %, sau đó người đó tạt trong 5 s, đội sút trong 8 s.
func _widefree() -> void:
	var n := int(args.get("n", "12"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var tick := 0
		var fol: Array = []   # [q, t0, sh0, đã nhận, đã tạt]
		while m.phase != Match.FULLTIME:
			var kt := m.ball.kick_time
			_step(m)
			tick += 1
			if m.phase != Match.PLAY:
				continue
			if m.ball.kick_time != kt and m.ball.kicker != null:
				var k := String(m.ball.kind)
				var q := m.ball.intended
				if q != null and (k == "pass" or k == "lofted"):
					var f := m.tf(q.team, m.ball.target)
					if f.x >= 62.0 and absf(f.y) >= 16.0 and m.nearest_opp_dist(q.team, m.ball.target) > 8.0:
						add.call("pass")
						if k == "lofted" and absf(m.tf(q.team, m.ball.kicker.pos).y - f.y) > 25.0:
							add.call("switch")
						fol.append([q, m.time, int(m.teams[q.team].stats["sh"]), false, false])
				for e: Array in fol:
					if k == "cross" and m.ball.kicker == e[0]:
						e[4] = true
			for k2 in range(fol.size() - 1, -1, -1):
				var e2: Array = fol[k2]
				if m.ball.owner == e2[0]:
					e2[3] = true
				if m.time - float(e2[1]) > 8.0:
					var q3: MPlayer = e2[0]
					add.call("recv", 1.0 if bool(e2[3]) else 0.0)
					add.call("cross", 1.0 if bool(e2[4]) else 0.0)
					add.call("shot", 1.0 if int(m.teams[q3.team].stats["sh"]) > int(e2[2]) else 0.0)
					fol.remove_at(k2)
			if tick % 15 == 0 and m.poss_team >= 0 and m.ball.owner != null:
				var T: MTeam = m.teams[m.poss_team]
				if m.tf(T.idx, m.ball.pos).x > 65.0:
					add.call("samp")
					for p: MPlayer in T.on_pitch():
						var pf := m.tf(T.idx, p.pos)
						if p != m.ball.owner and pf.x >= 62.0 and absf(pf.y) >= 16.0 and m.nearest_opp_dist(T.idx, p.pos) > 10.0:
							add.call("free")
							break
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var pn := maxf(1.0, g.call("pass"))
	print("%d trận — cánh trống ở biên 1/3 cuối (%s)" % [n, "WIDE_FREE bật" if Cfg.WIDE_FREE else "tắt"])
	print("  Khi có bóng ở 40 m cuối: %d%% mẫu có đồng đội đứng biên trống > 10 m" % int(100.0 * g.call("free") / maxf(1.0, g.call("samp"))))
	print("  Chuyền tới người ở biên 1/3 cuối đang trống: %.1f / trận (chuyển cánh bổng %.1f) · tới chân %d%% · người đó tạt trong 5 s %d%% · đội sút trong 8 s %d%%" % [
		g.call("pass") / n, g.call("switch") / n, int(100.0 * g.call("recv") / pn), int(100.0 * g.call("cross") / pn), int(100.0 * g.call("shot") / pn)])

# ─── Kể lại 1 trận (soi trước khi quay video) ────────────────────────────────

## home= away= seed= half=: đá đúng đường 2 HLV máy rồi in diễn biến (bàn, thẻ, phạt đền, đổi chiến thuật, thay người, pha cứu thua),
## đếm khoảnh khắc đẹp (chữ trên sân: phối hợp, thoát pressing, ép thủ môn, phạm lỗi chiến thuật…), thống kê 2 đội, điểm "hay".
func _story() -> void:
	var hc := DB.club(String(args.get("home", "bra")))
	var ac := DB.club(String(args.get("away", "ned")))
	var m := Match.new()
	m.setup(hc, ac, _club_tac(hc, "h"), _club_tac(ac, "a"), [], [], int(args.get("seed", "1")))
	var fxc := {}
	var lead_ch := 0
	var last_lead := 0
	var goals_min: Array = []
	while m.phase != Match.FULLTIME:
		_step(m)
		for f: Dictionary in m.fx:
			if float(f["age"]) < 0.04 and String(f["kind"]) != "call" and String(f["kind"]) != "whistle":
				var tx := String(f["text"])
				if tx != "":
					fxc[tx] = int(fxc.get(tx, 0)) + 1
		var d: int = m.teams[0].score - m.teams[1].score
		var ld := signi(d)
		if ld != 0 and ld != last_lead:
			if last_lead != 0:
				lead_ch += 1
			last_lead = ld
		elif ld == 0 and last_lead != 0:
			last_lead = 0
	print("══ %s %d – %d %s  (seed %s, %s s / hiệp) ══" % [m.teams[0].name, m.teams[0].score, m.teams[1].score, m.teams[1].name, args.get("seed", "1"), args.get("half", "?")])
	for e: Dictionary in m.events:
		var k := String(e["kind"])
		var tx2 := String(e["text"])
		if k == "goal" or k == "tactic" or k == "sub" or k == "penalty" or k == "trait" and tx2.find("siêu dự bị") >= 0 \
				or (k == "foul" and (tx2.find("🟨") >= 0 or tx2.find("🟥") >= 0)) or (k == "save" and tx2.find("bay người") >= 0) or k == "info" and (tx2.find("Hết") >= 0 or tx2.find("Bù") >= 0 or tx2.find("câu giờ") >= 0):
			print("  %6s  %s" % [String(e["min"]), tx2])
	print("── Thống kê")
	for T: MTeam in m.teams:
		var tot := float(m.teams[0].stats["poss"]) + float(m.teams[1].stats["poss"])
		print("  %s: cầm bóng %d%% · sút %d (trúng %d) · xG %.2f · chọc khe %d · tạt %d · phạt góc %d · phản công %d · thoát pressing / pressing đoạt %d · lỗi %d · thẻ %d" % [T.short,
			int(100.0 * float(T.stats["poss"]) / maxf(1.0, tot)), int(T.stats["sh"]), int(T.stats["sh_on"]), float(T.stats["xg"]), int(T.stats["through"]), int(T.stats["cross"]),
			int(T.stats["corners"]), int(T.stats["counters"]), int(T.stats["press_win"]), int(T.stats["fouls"]), int(T.stats["yc"])])
	var keys: Array = fxc.keys()
	keys.sort_custom(func(a, b) -> bool: return int(fxc[a]) > int(fxc[b]))
	var parts := []
	for k2 in keys:
		parts.append("%s ×%d" % [String(k2), int(fxc[k2])])
	print("── Chữ trên sân: " + ", ".join(parts))
	print("── Đổi người dẫn %d lần" % lead_ch)

# ─── Tìm pha tiki-taka đẹp (để quay video) ───────────────────────────────────

## pairs=barca:liverpool,barca:inter seeds=1-20 half=180: đá đúng đường 2 HLV máy; mỗi bàn thắng mà trước đó có chuỗi ≥ 4 đường chuyền
## liên tiếp của đội ghi bàn (không mất bóng) và đường chuyền cuối ≤ 5 s trước bàn: chấm điểm theo số đường chuyền 1 chạm (giữ < 0.7 s),
## phối hợp (1-2 / người thứ 3 / chồng biên), chọc khe cuối, người ghi bàn bứt tốc (% vmax lúc dẫn bóng sau đường chuyền cuối), xuất phát
## từ giữa sân / sân nhà, nhanh. In TOP pha + chi tiết chuỗi.
func _tikipick() -> void:
	var pairs: Array = []
	for pr in String(args.get("pairs", "barca:liverpool")).split(","):
		pairs.append(pr.split(":"))
	var sr := String(args.get("seeds", "1-10")).split("-")
	var cands: Array = []
	for pr: PackedStringArray in pairs:
		var hc := DB.club(pr[0])
		var ac := DB.club(pr[1])
		for sd in range(int(sr[0]), int(sr[1]) + 1):
			var m := Match.new()
			m.setup(hc, ac, _club_tac(hc, "h"), _club_tac(ac, "a"), [], [], sd)
			var chain: Array = [[], []]       # mỗi đội: [{t, ai, giữ, kiểu, x}]
			var combos: Array = [[], []]
			var carry := [0.0, 0.0]
			var scores := [0, 0]
			var regain: Array = [{}, {}]     # lần đội đoạt bóng gần nhất: {t, x, press, who}
			var kt := -1.0
			while m.phase != Match.FULLTIME:
				var poss0 := m.poss_team
				var kt0 := m.ball.kick_time
				var pw0 := [int(m.teams[0].stats["press_win"]), int(m.teams[1].stats["press_win"])]
				var prs0 := [(m.teams[0].pressers as Array).duplicate(), (m.teams[1].pressers as Array).duplicate()]
				_step(m)
				# Mất bóng / bóng chết → chuỗi của đội kia đứt
				if m.phase == Match.DEAD and m.teams[0].score == scores[0] and m.teams[1].score == scores[1]:
					chain = [[], []]
					combos = [[], []]
				if m.poss_team >= 0 and m.poss_team != poss0 and poss0 >= 0:
					chain[poss0] = []
					combos[poss0] = []
				if m.poss_team >= 0 and m.poss_team != poss0 and m.ball.owner != null and m.ball.owner.team == m.poss_team:
					var rt := m.poss_team
					var ow := m.ball.owner
					var by_press: bool = int(m.teams[rt].stats["press_win"]) > int(pw0[rt]) or (prs0[rt] as Array).has(ow) or m.teams[rt].gegen_active(m.time)
					regain[rt] = {"t": m.time, "x": m.tf(rt, ow.pos).x, "press": by_press, "who": ow.short}
				if m.ball.kick_time != kt0 and m.ball.kicker != null:
					var k := m.ball.kicker
					var kd := String(m.ball.kind)
					if kd == "pass" or kd == "through" or kd == "lofted" or kd == "cross":
						var opp_n := 0
						for oq: MPlayer in m.teams[1 - k.team].on_pitch():
							if oq.pos.distance_to(k.pos) < 6.0:
								opp_n += 1
						(chain[k.team] as Array).append({"t": m.time, "ai": k.short, "hold": k.have_t, "kind": kd, "x": m.tf(k.team, k.pos).x,
							"pr": m.pressure(k), "on": opp_n, "pn": (m.teams[1 - k.team].pressers as Array).size()})
						carry[k.team] = 0.0
				for f: Dictionary in m.fx:
					if float(f["age"]) < 0.04 and String(f["kind"]) == "text" and ["1-2!", "Third man!", "Overlap!", "Underlap!", "Rotation!", "Press beaten!", "Played out of the press!"].has(String(f["text"])):
						var ft := int(f["team"])
						if ft >= 0:
							(combos[ft] as Array).append(String(f["text"]))
				var o := m.ball.owner
				if o != null:
					carry[o.team] = maxf(float(carry[o.team]), o.vel.length() / maxf(1.0, o.vmax))
				for t in 2:
					if m.teams[t].score != scores[t]:
						scores[t] = m.teams[t].score
						var ch: Array = chain[t]
						var club_ok := not args.has("club") or String(m.teams[t].club.get("key", "")) == String(args["club"])
						if club_ok and ch.size() >= 4 and m.time - float(ch[ch.size() - 1]["t"]) < 5.0:
							var quick := 0
							for i in range(1, ch.size()):
								if float(ch[i]["hold"]) < 0.7:
									quick += 1
							var cb: Array = combos[t]
							var ncb := 0
							for s in cb:
								if s == "1-2!" or s == "Third man!" or s == "Overlap!" or s == "Underlap!":
									ncb += 1
							var thr := String(ch[ch.size() - 1]["kind"]) == "through"
							# Bị ép: đường chuyền khi có người áp sát (áp lực ≥ 0.25 hoặc ≥ 2 đối thủ trong 6 m) + số pha thoát pressing
							var prn := 0
							var prq := 0
							var pn_sum := 0.0
							for e3: Dictionary in ch:
								pn_sum += float(e3["pn"])
								if float(e3["pr"]) >= 0.25 or int(e3["on"]) >= 2:
									prn += 1
									if float(e3["hold"]) < 0.7:
										prq += 1
							var esc := 0
							for s2 in cb:
								if s2 == "Press beaten!" or s2 == "Played out of the press!":
									esc += 1
							var dur := m.time - float(ch[0]["t"])
							var sc := float(quick) * 2.0 + float(ch.size()) + float(ncb) * 3.0 + (2.0 if thr else 0.0) \
								+ (2.0 if float(carry[t]) > 0.85 else 0.0) + (2.0 if float(ch[0]["x"]) < 50.0 else 0.0) + (1.0 if dur < 14.0 else 0.0)
							var rg: Dictionary = regain[t]
							if args.has("regain"):
								# Hồi mã thương: chuỗi bắt đầu ngay sau khi đoạt bóng bằng pressing ở phần sân nhà, ghi bàn ≤ 25 s sau đó
								if rg.is_empty() or not bool(rg["press"]) or float(rg["x"]) > 52.5 or float(rg["t"]) < float(ch[0]["t"]) - 3.0 or m.time - float(rg["t"]) > 25.0:
									sc = -1.0
								else:
									sc += clampf((52.5 - float(rg["x"])) / 6.0, 0.0, 6.0) + (3.0 if m.time - float(rg["t"]) < 15.0 else 0.0)
							if args.has("press"):
								sc += float(prq) * 2.5 + float(prn) * 1.0 + float(esc) * 4.0 + pn_sum / float(ch.size()) * 2.0
								if prn < 2:
									sc = -1.0
							var seq := []
							for e: Dictionary in ch:
								seq.append("%s(%.1fs%s)" % [String(e["ai"]), float(e["hold"]), " ép%d" % int(e["on"]) if (float(e["pr"]) >= 0.25 or int(e["on"]) >= 2) else ""])
							var scorer := ""
							for ev in range(m.events.size() - 1, -1, -1):
								if String(m.events[ev]["kind"]) == "goal":
									scorer = String(m.events[ev]["text"])
									break
							cands.append({"sc": sc, "pair": "%s:%s" % [pr[0], pr[1]], "seed": sd, "min": m.minute_str(), "n": ch.size(), "quick": quick,
								"cb": ", ".join(cb), "thr": thr, "carry": float(carry[t]), "dur": dur, "x0": float(ch[0]["x"]), "seq": " → ".join(seq),
								"goal": scorer, "t0": float(ch[0]["t"]), "tg": m.time, "half": m.half, "prn": prn, "prq": prq, "esc": esc, "pn": pn_sum / float(ch.size()), "rg": "" if rg.is_empty() else "đoạt bóng ở %.0f m (%s%s), %.1f s trước bàn" % [float(rg["x"]), String(rg["who"]), ", pressing" if bool(rg["press"]) else "", m.time - float(rg["t"])], "trg": float(rg.get("t", 0.0))})
						chain[t] = []
						combos[t] = []
	cands = cands.filter(func(c0: Dictionary) -> bool: return float(c0["sc"]) >= 0.0)
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["sc"]) > float(b["sc"]))
	print("%d pha bàn thắng sau chuỗi ≥ 4 đường chuyền" % cands.size())
	for i in mini(int(args.get("top", "10")), cands.size()):
		var c: Dictionary = cands[i]
		print("#%d điểm %.0f · %s seed %d · %s (hiệp %d, t %.1f → %.1f s mô phỏng) · %d chuyền (%d 1 chạm) · %s · chọc khe cuối %s · bứt tốc %d%% vmax · từ %.0f m · %.1f s" % [
			i + 1, float(c["sc"]), String(c["pair"]), int(c["seed"]), String(c["min"]), int(c["half"]), float(c["t0"]), float(c["tg"]), int(c["n"]), int(c["quick"]),
			String(c["cb"]) if String(c["cb"]) != "" else "không phối hợp", "có" if bool(c["thr"]) else "không", int(100.0 * float(c["carry"])), float(c["x0"]), float(c["dur"])])
		print("     bị ép %d đường chuyền (%d 1 chạm) · thoát pressing %d · người pressing TB %.1f" % [int(c.get("prn", 0)), int(c.get("prq", 0)), int(c.get("esc", 0)), float(c.get("pn", 0.0))])
		if String(c.get("rg", "")) != "":
			print("     %s (giây mô phỏng %.1f)" % [String(c["rg"]), float(c.get("trg", 0.0))])
		print("     %s" % String(c["seq"]))
		print("     %s" % String(c["goal"]))

## Từng quả phạt góc: đá kiểu gì (tạt / ngắn), chạm đầu tiên là ai (TM bắt / TM đấm / hậu vệ / người tấn công / ra ngoài), bao lâu.
## club= chỉ đội đá phạt góc. show=N in N quả đầu.
func _cornerflow() -> void:
	var n := int(args.get("n", "16"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	var shown := 0
	for i in n:
		var m := _match(i)
		var cur := {}
		while m.phase != Match.FULLTIME:
			var ph0 := m.phase
			var rk := String(m.restart.get("kind", "")) if ph0 == Match.DEAD else ""
			var rt := int(m.restart.get("team", -1)) if ph0 == Match.DEAD else -1
			var lt0 := m.ball.last_touch
			var ktb := m.ball.kick_time
			_step(m)
			if ph0 == Match.DEAD and m.phase == Match.PLAY and rk == "corner" and _club_ok(m.teams[rt]):
				cur = {"t": m.time, "team": rt, "kind": "", "kt": ktb, "taker": m.ball.owner}
				# Cú đá phạt góc thường thực hiện ngay trong bước chuyển sang PLAY
				if m.ball.kick_time != ktb:
					cur["kind"] = String(m.ball.kind)
					cur["kt2"] = m.ball.kick_time
					cur["kicker"] = m.ball.kicker
					cur["tgt"] = m.ball.target
				continue
			if cur.is_empty():
				continue
			if String(cur["kind"]) == "" and m.ball.kick_time != float(cur["kt"]):
				cur["kind"] = String(m.ball.kind)
				cur["kt2"] = m.ball.kick_time
				cur["kicker"] = m.ball.kicker
				cur["tgt"] = m.ball.target
			var res := ""
			if m.phase == Match.DEAD:
				res = "bóng chết (%s)" % String(m.restart.get("kind", "?"))
			elif m.ball.last_touch != lt0 and m.ball.last_touch != null and m.ball.last_touch != cur.get("kicker") and String(cur["kind"]) != "":
				var q := m.ball.last_touch
				if q.is_gk and q.team != int(cur["team"]):
					res = "TM bắt / đấm"
				elif q.team != int(cur["team"]):
					res = "hậu vệ chạm trước"
				else:
					res = "người tấn công chạm trước"
			elif m.time - float(cur["t"]) > 6.0:
				res = "không ai chạm 6 s"
			if res != "":
				var k := String(cur["kind"])
				add.call("n")
				add.call(k + " | " + res)
				add.call("dt " + res, m.time - float(cur["t"]))
				if shown < int(args.get("show", "0")):
					shown += 1
					var tg: Vector2 = cur.get("tgt", Vector2.ZERO)
					print("   %s %s phạt góc: đá %s → %s sau %.1f s · điểm đến cách khung thành %.1f m" % [m.minute_str(), m.teams[int(cur["team"])].short, k, res, m.time - float(cur["t"]), tg.distance_to(m.goal_pos(int(cur["team"])))])
				cur = {}
	var keys: Array = c.keys()
	keys.sort()
	print("%d trận — phạt góc (%s): %.1f quả / trận" % [n, String(args.get("club", "cả 2 đội")), float(c.get("n", 0.0)) / n])
	for k in keys:
		if String(k).contains(" | "):
			print("  %-45s %4.0f%%" % [String(k), 100.0 * float(c[k]) / maxf(1.0, float(c.get("n", 0.0)))])

## Sau mỗi lần việt vị: lúc đối phương đá phạt — đội vừa việt vị còn bao nhiêu người ở phần sân đối phương, x TB (khung đội),
## bao lâu thì đá; đối phương sút / ghi bàn trong 12 s sau quả đá phạt.
func _offsideback() -> void:
	var n := int(args.get("n", "16"))
	var c := {}
	var add := func(k: String, v := 1.0) -> void: c[k] = float(c.get(k, 0.0)) + v
	for i in n:
		var m := _match(i)
		var off0 := 0
		var watch := {}
		var fol: Array = []
		while m.phase != Match.FULLTIME:
			var ph0 := m.phase
			_step(m)
			var off1 := int(m.dbg.get("offside_fk", 0))
			if off1 > off0:
				off0 = off1
				watch = {"t": m.time, "fk": int(m.restart.get("team", -1))}
			if not watch.is_empty() and ph0 == Match.DEAD and m.phase == Match.PLAY:
				var ot := 1 - int(watch["fk"])
				var up := 0
				var sx := 0.0
				var nn := 0
				for p: MPlayer in m.teams[ot].on_pitch():
					if p.is_gk:
						continue
					var x := m.tf(ot, p.pos).x
					sx += x
					nn += 1
					if x > 52.5:
						up += 1
				add.call("n")
				add.call("up", float(up))
				add.call("x", sx / maxf(1.0, float(nn)))
				add.call("wait", m.time - float(watch["t"]))
				var F: MTeam = m.teams[int(watch["fk"])]
				fol.append([m.time, int(watch["fk"]), int(F.stats["sh"]), F.score])
				watch = {}
			for k in range(fol.size() - 1, -1, -1):
				var f: Array = fol[k]
				if m.time - float(f[0]) > 12.0:
					var F2: MTeam = m.teams[int(f[1])]
					add.call("sh", 1.0 if int(F2.stats["sh"]) > int(f[2]) else 0.0)
					add.call("g", 1.0 if F2.score > int(f[3]) else 0.0)
					fol.remove_at(k)
	var g := func(k: String) -> float: return float(c.get(k, 0.0))
	var nn2 := maxf(1.0, g.call("n"))
	print("%d trận — sau việt vị: %.1f lần / trận · lúc đối phương đá phạt (sau %.1f s): đội việt vị còn %.1f người ở phần sân đối phương, x TB %.0f m · đối phương sút trong 12 s %d%% · ghi bàn %d%%" % [
		n, g.call("n") / n, g.call("wait") / nn2, g.call("up") / nn2, g.call("x") / nn2, int(100.0 * g.call("sh") / nn2), int(100.0 * g.call("g") / nn2)])

# ─── Tìm pha highlight theo loại (để quay video) ────────────────────────────

## pairs=barca:real,... seeds=1-8 half=180: mỗi bàn thắng được xếp loại + chấm điểm:
##   fk     đá phạt trực tiếp thành bàn (cự ly ≥ 22 m)        · long  sút xa thành bàn (≥ 23 m, không phải đá phạt)
##   tri    phối hợp tam giác (chuỗi ≥ 4 đường chuyền có A→B→C→A hoặc "Third man!") rồi ghi bàn
##   head   tạt cánh (bóng tạt từ biên |y| ≥ 14, không phải ≤ 3 s sau phạt góc / đá phạt) → đánh đầu thành bàn
##   drbA   1 người rê qua ≥ 2 người rồi kiến tạo   · drbG  … rồi tự ghi bàn
## In top mỗi loại: cặp, seed, phút, giây mô phỏng bắt đầu → bàn (để cắt clip), chi tiết.
func _hlpick() -> void:
	var pairs: Array = []
	for pr in String(args.get("pairs", "barca:real")).split(","):
		pairs.append(pr.split(":"))
	var sr := String(args.get("seeds", "1-6")).split("-")
	var cands := {"fk": [], "long": [], "tri": [], "head": [], "drbA": [], "drbG": [], "sblk": [], "slctr": []}
	for pr: PackedStringArray in pairs:
		var hc := DB.club(pr[0])
		var ac := DB.club(pr[1])
		for sd in range(int(sr[0]), int(sr[1]) + 1):
			var m := Match.new()
			m.setup(hc, ac, _club_tac(hc, "h"), _club_tac(ac, "a"), [], [], sd)
			var scores := [0, 0]
			var chain: Array = [[], []]
			var fx_tri: Array = [[], []]
			var fk_dead := -99.0
			var sp_t := -99.0
			var last_cross := {}
			var run := {}        # lượt cầm bóng hiện tại: {p, t0, drb0, beat, pos0}
			var runs: Array = [] # lượt rê ≥ 2 người vừa kết thúc
			var slp: Array = [{}, {}]   # cú xoạc lấy bóng ở sân nhà gần nhất của mỗi đội (chưa mất bóng lại)
			while m.phase != Match.FULLTIME:
				var ph0 := m.phase
				var rk := String(m.restart.get("kind", "")) if ph0 == Match.DEAD else ""
				var kt0 := m.ball.kick_time
				var poss0 := m.poss_team
				var own0 := m.ball.owner
				var sb0 := int(m.dbg.get("slide_block", 0))
				var so0 := int(m.dbg.get("slide_ok", 0))
				var sk0 := int(m.dbg.get("slide_keep", 0))
				_step(m)
				# Xoạc cản cú sút vào khung trống
				if int(m.dbg.get("slide_block", 0)) > sb0 and m.ball.last_touch != null:
					var qb := m.ball.last_touch
					var glb := m.tf(qb.team, m.ball.pos).x < 5.0
					var csb := {"pair": "%s:%s" % [pr[0], pr[1]], "seed": sd, "min": m.minute_str(), "tg": m.time, "t0": m.time - 9.0,
						"sc": (10.0 if glb else 0.0) + qb.e("bwi") * 0.05, "goal": "",
						"info": "%s (%s) xoạc %s" % [qb.short, m.teams[qb.team].short, "phá bóng trên vạch vôi" if glb else "chặn cú sút vào khung trống"]}
					(cands["sblk"] as Array).append(csb)
				# Xoạc lấy bóng ở phần sân nhà
				if int(m.dbg.get("slide_ok", 0)) > so0 and m.ball.last_touch != null:
					var qs := m.ball.last_touch
					var xs := m.tf(qs.team, qs.pos).x
					if xs < 55.0:
						slp[qs.team] = {"t": m.time, "who": qs.short, "x": xs, "keep": int(m.dbg.get("slide_keep", 0)) > sk0, "role": qs.role}
				for tq in 2:
					var oq := m.ball.owner
					if not (slp[tq] as Dictionary).is_empty() and oq != null and oq.team != tq:
						slp[tq] = {}
				if ph0 != Match.DEAD and m.phase == Match.DEAD and String(m.restart.get("kind", "")) == "freekick":
					fk_dead = m.time
				if ph0 == Match.DEAD and m.phase == Match.PLAY and (rk == "corner" or rk == "freekick"):
					sp_t = m.time
				if m.phase == Match.DEAD and m.teams[0].score == scores[0] and m.teams[1].score == scores[1]:
					chain = [[], []]
					fx_tri = [[], []]
				if m.poss_team >= 0 and poss0 >= 0 and m.poss_team != poss0:
					chain[poss0] = []
					fx_tri[poss0] = []
				for f: Dictionary in m.fx:
					if float(f["age"]) < 0.04 and String(f["kind"]) == "text" and int(f["team"]) >= 0:
						var tx := String(f["text"])
						if tx == "1-2!" or tx == "Third man!":
							(fx_tri[int(f["team"])] as Array).append(tx)
						if (tx == "Press beaten!" or tx == "Beat 2 players!" or tx == "Played out of the press!") and not run.is_empty() and int(f["team"]) == (run["p"] as MPlayer).team:
							run["beat"] = int(run["beat"]) + 1
				if m.ball.kick_time != kt0 and m.ball.kicker != null:
					var k := m.ball.kicker
					var kd := String(m.ball.kind)
					if kd == "pass" or kd == "through" or kd == "lofted" or kd == "cross":
						(chain[k.team] as Array).append({"t": m.time, "ai": k.short, "hold": k.have_t})
					if kd == "cross":
						last_cross = {"t": m.time, "y": absf(m.tf(k.team, k.pos).y), "who": k.short, "team": k.team}
				# Lượt cầm bóng: đếm số lần qua người
				var o := m.ball.owner
				if o != own0:
					if not run.is_empty():
						var rp: MPlayer = run["p"]
						var nd := int(rp.st["drb_ok"]) - int(run["drb0"])
						if nd >= 2:
							runs = runs.filter(func(r0: Dictionary) -> bool: return m.time - float(r0["t1"]) < 12.0)
							runs.append({"p": rp, "t0": float(run["t0"]), "t1": m.time, "n": nd, "beat": int(run["beat"]),
								"dist": rp.pos.distance_to(run["pos0"] as Vector2)})
						run = {}
					if o != null:
						run = {"p": o, "t0": m.time, "drb0": int(o.st["drb_ok"]), "beat": 0, "pos0": o.pos}
				for t in 2:
					if m.teams[t].score == scores[t]:
						continue
					scores[t] = m.teams[t].score
					var gtxt := ""
					var gdbg := ""
					for ev in range(m.events.size() - 1, -1, -1):
						if String(m.events[ev]["kind"]) == "goal":
							gtxt = String(m.events[ev]["text"])
							gdbg = String(m.events[ev].get("dbg", ""))
							break
					var base := {"pair": "%s:%s" % [pr[0], pr[1]], "seed": sd, "min": m.minute_str(), "tg": m.time, "goal": gtxt}
					# Bóng đã reset về giao bóng trong cùng bước → đọc kiểu / cự ly từ dbg của sự kiện bàn thắng
					var gkind := gdbg.get_slice("kind=", 1).get_slice(" ", 0)
					var sdist := float(gdbg.get_slice("dist=", 1).get_slice(" ", 0))
					if args.has("dbg"):
						print("   goal %s %s | %s | lastcross %s sp_t %.1f t %.1f" % [m.minute_str(), gtxt, gdbg, str(last_cross), sp_t, m.time])
					if gtxt.find("PHẢN LƯỚI") < 0:
						# Đá phạt trực tiếp / sút xa
						if m.ball.freekick:
							if sdist >= 22.0:
								var c1 := base.duplicate()
								c1["sc"] = sdist
								c1["t0"] = fk_dead - 3.0
								c1["info"] = "đá phạt %.0f m" % sdist
								(cands["fk"] as Array).append(c1)
						elif gkind == "shot" and sdist >= 23.0:
							var c2 := base.duplicate()
							c2["sc"] = sdist + (5.0 if m.time - sp_t > 6.0 else 0.0)
							c2["t0"] = m.time - 8.0
							c2["info"] = "sút xa %.0f m · xG %.2f" % [sdist, float(m.ball.shot_xg)]
							(cands["long"] as Array).append(c2)
						# Tạt cánh đánh đầu
						if gkind == "header" and not last_cross.is_empty() and int(last_cross["team"]) == t and m.time - float(last_cross["t"]) < 3.0 \
								and float(last_cross["y"]) >= 14.0 and float(last_cross["t"]) - sp_t > 3.0:
							var c3 := base.duplicate()
							c3["sc"] = float(last_cross["y"]) - (m.time - float(last_cross["t"])) * 2.0
							c3["t0"] = float(last_cross["t"]) - 8.0
							c3["info"] = "%s tạt từ biên (|y| %.0f m)" % [String(last_cross["who"]), float(last_cross["y"])]
							(cands["head"] as Array).append(c3)
						# Tam giác
						var ch: Array = chain[t]
						if ch.size() >= 4 and m.time - float(ch[ch.size() - 1]["t"]) < 5.0:
							var tri := 0
							for i in range(3, ch.size()):
								var a0 := String(ch[i - 3]["ai"])
								var b0 := String(ch[i - 2]["ai"])
								var c0 := String(ch[i - 1]["ai"])
								if a0 == String(ch[i]["ai"]) and a0 != b0 and b0 != c0 and a0 != c0:
									tri += 1
							var ft: Array = fx_tri[t]
							if tri > 0 or ft.has("Third man!"):
								var quick := 0
								var seq := []
								for e: Dictionary in ch:
									seq.append(String(e["ai"]))
									if float(e["hold"]) < 0.7:
										quick += 1
								var c4 := base.duplicate()
								c4["sc"] = float(tri) * 4.0 + float(ft.size()) * 2.0 + float(quick) + float(ch.size()) * 0.5
								c4["t0"] = float(ch[0]["t"]) - 3.0
								c4["info"] = "%d tam giác · %s · %d chuyền (%d 1 chạm): %s" % [tri, ", ".join(ft), ch.size(), quick, " → ".join(seq)]
								(cands["tri"] as Array).append(c4)
						# Rê bóng qua nhiều người → kiến tạo / ghi bàn (lượt rê kết thúc ≤ 7 s trước bàn)
						for rr: Dictionary in runs:
							var rp2: MPlayer = rr["p"]
							if rp2.team != t or m.time - float(rr["t1"]) > 7.0:
								continue
							var cat := ""
							if gtxt.find("VÀO! %s (" % rp2.short) >= 0:
								cat = "drbG"
							elif gtxt.find("kiến tạo: %s" % rp2.short) >= 0:
								cat = "drbA"
							if cat != "":
								var c5 := base.duplicate()
								c5["sc"] = float(rr["n"]) * 3.0 + float(rr["beat"]) * 2.0 + float(rr["dist"]) * 0.1
								c5["t0"] = float(rr["t0"]) - 4.0
								c5["info"] = "%s qua %d người (%d lần thoát pressing), dẫn %.0f m" % [rp2.short, int(rr["n"]), int(rr["beat"]), float(rr["dist"])]
								(cands[cat] as Array).append(c5)
						# Xoạc lấy bóng ở sân nhà → phản công ghi bàn (không mất bóng lại, ≤ 18 s)
						var sp: Dictionary = slp[t]
						if not sp.is_empty() and m.time - float(sp["t"]) < 18.0:
							var c6 := base.duplicate()
							c6["sc"] = 20.0 - (m.time - float(sp["t"])) + (52.5 - float(sp["x"])) / 5.0 + (5.0 if bool(sp["keep"]) else 0.0) \
								+ (3.0 if ["CB", "LB", "RB", "LWB", "RWB"].has(String(sp["role"])) else 0.0)
							c6["t0"] = float(sp["t"]) - 5.0
							c6["info"] = "%s (%s) xoạc lấy bóng ở %.0f m%s → bàn sau %.1f s (giây xoạc %.1f)" % [String(sp["who"]), String(sp["role"]), float(sp["x"]),
								", bóng tới chân đồng đội" if bool(sp["keep"]) else "", m.time - float(sp["t"]), float(sp["t"])]
							(cands["slctr"] as Array).append(c6)
					slp[t] = {}
					runs = []
					chain[t] = []
					fx_tri[t] = []
	for cat in String(args.get("cats", "fk,long,tri,head,drbA,drbG,sblk,slctr")).split(","):
		var arr: Array = cands[cat]
		arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["sc"]) > float(b["sc"]))
		print("══ %s: %d pha" % [cat, arr.size()])
		for i in mini(int(args.get("top", "4")), arr.size()):
			var c: Dictionary = arr[i]
			print("  #%d %s seed %d · %s · t %.1f → %.1f · %s" % [i + 1, String(c["pair"]), int(c["seed"]), String(c["min"]), float(c["t0"]), float(c["tg"]), String(c["info"])])
			print("       %s" % String(c["goal"]))

## Đội Tsubasa Japan (anime, tuyệt chiêu) gặp từng đối thủ opp=ned,eng,bra (n trận mỗi đội, đổi sân nhà / khách): thắng / hoà / thua,
## bàn thắng – thua, số lần tung từng chiêu / trận (dbg `sp_*`), bàn từ tuyệt chiêu (`spg_<drive|tiger|eagle|twin|skylab>`).
func _tsubasa() -> void:
	var opps := String(args.get("opp", "ned,eng,bra")).split(",")
	var n := int(args.get("n", "6"))
	for ok in opps:
		var w := 0
		var dr := 0
		var l := 0
		var gf := 0
		var ga := 0
		var c := {}
		for i in n:
			var home := i % 2 == 0
			var hc := DB.club("tsubasa" if home else ok)
			var ac := DB.club(ok if home else "tsubasa")
			var m := Match.new()
			m.setup(hc, ac, _club_tac(hc, "h"), _club_tac(ac, "a"), [], [], int(args.get("seed0", "1")) + i)
			while m.phase != Match.FULLTIME:
				_step(m)
			var t := 0 if home else 1
			var a: int = m.teams[t].score
			var b: int = m.teams[1 - t].score
			gf += a
			ga += b
			if a > b:
				w += 1
			elif a == b:
				dr += 1
			else:
				l += 1
			for k in m.dbg:
				if String(k).begins_with("sp"):
					c[k] = float(c.get(k, 0.0)) + float(m.dbg[k])
		print("Tsubasa vs %s: %d thắng %d hoà %d thua · bàn %d-%d" % [ok, w, dr, l, gf, ga])
		var keys: Array = c.keys()
		keys.sort()
		var line := ""
		for k in keys:
			line += "%s %.2f · " % [String(k), float(c[k]) / n]
		print("   " + line)

## Đo cân bằng 7 đội Blue Lock + cross-anime vs Tsubasa: mode=bluelock n=4 half=150
func _bluelock() -> void:
	var n := int(args.get("n", "4"))
	var seed0 := int(args.get("seed0", "11"))
	var pairs := [
		["bl_bm", "bl_pxg"],
		["bl_bm", "ct_ger"],
		["bl_ubers", "tsubasa"],
		["bl_manshine", "bl_barcha"],
		["bl_eleven", "bl_u20"],
	]
	for pr in pairs:
		var hk := String(pr[0])
		var ak := String(pr[1])
		var w := 0
		var dr := 0
		var l := 0
		var gf := 0
		var ga := 0
		var stats := {}
		for i in n:
			var swap := i % 2 == 1
			var h := DB.club(ak if swap else hk)
			var a := DB.club(hk if swap else ak)
			var m := Match.new()
			m.setup(h, a, _club_tac(h, "h"), _club_tac(a, "a"), [], [], seed0 + i)
			while m.phase != Match.FULLTIME:
				_step(m)
			var t := 1 if swap else 0
			var sc_a: int = m.teams[t].score
			var sc_b: int = m.teams[1 - t].score
			gf += sc_a
			ga += sc_b
			if sc_a > sc_b:
				w += 1
			elif sc_a == sc_b:
				dr += 1
			else:
				l += 1
			for k in m.dbg:
				var ks := String(k)
				if ks.begins_with("bl_") or ks.begins_with("sp_bl"):
					stats[ks] = float(stats.get(ks, 0.0)) + float(m.dbg[k])
			m.dispose()
		print("BlueLock %s vs %s: %dW %dD %dL · bàn %d-%d (TB %.2f/trận)" % [hk, ak, w, dr, l, gf, ga, float(gf + ga) / float(n)])
		var keys: Array = stats.keys()
		keys.sort()
		var line := ""
		for k in keys:
			line += "%s %.2f · " % [String(k), float(stats[k]) / float(n)]
		print("   " + line)

## Liệt kê mọi lần tung tuyệt chiêu (sự kiện "special") của các trận Tsubasa Japan: opp=bra,ned,eng seeds=1-8 half=180 →
## cặp, seed, phút, giây mô phỏng, tên chiêu, người; kết quả trong 4 s sau (VÀO / TM cứu / chặn / chệch …) để chọn pha quay video.
func _sppick() -> void:
	var opps := String(args.get("opp", "bra,ned,eng")).split(",")
	var sr := String(args.get("seeds", "1-6")).split("-")
	var only := String(args.get("only", ""))
	for ok in opps:
		for sd in range(int(sr[0]), int(sr[1]) + 1):
			var home := sd % 2 == 1
			var hk := "tsubasa" if home else ok
			var ak := ok if home else "tsubasa"
			var hc := DB.club(hk)
			var ac := DB.club(ak)
			var m := Match.new()
			m.setup(hc, ac, _club_tac(hc, "h"), _club_tac(ac, "a"), [], [], sd)
			var ne := 0
			var pend: Array = []
			while m.phase != Match.FULLTIME:
				_step(m)
				while ne < m.events.size():
					var e: Dictionary = m.events[ne]
					ne += 1
					if String(e["kind"]) == "special":
						pend.append({"t": float(e["t"]), "min": String(e["min"]), "txt": String(e["text"]), "res": ""})
					elif not pend.is_empty() and ["goal", "save", "block", "miss"].has(String(e["kind"])):
						for pq: Dictionary in pend:
							if String(pq["res"]) == "" and float(e["t"]) - float(pq["t"]) < 4.0:
								pq["res"] = String(e["kind"]) + ": " + String(e["text"])
				for k in range(pend.size() - 1, -1, -1):
					var pq2: Dictionary = pend[k]
					if m.time - float(pq2["t"]) > 4.0 or m.phase == Match.FULLTIME:
						if only == "" or String(pq2["txt"]).to_lower().contains(only.to_lower()):
							print("%s:%s seed %d · %s · t %.1f · %s · %s" % [hk, ak, sd, String(pq2["min"]), float(pq2["t"]), String(pq2["txt"]), String(pq2["res"])])
						pend.remove_at(k)


## Hồ sơ HLV khớp record.gd và màn xem; mặc định auto giữ chiến thuật gốc.
func _club_tac(c: Dictionary, side: String) -> Dictionary:
	return Coaches.tactic(c["tac"], String(args.get(side + "coach", "auto")))
