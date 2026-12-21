class_name Match
extends RefCounted

## ═══════════════════════════════════════════════════════════════════════════
## TRẬN ĐẤU — logic thuần data. View chỉ đọc. Gọi `step()` mỗi tick Cfg.DT.
## Hệ toạ độ đội (team frame): f = mét tính từ khung thành MÌNH, y = ngang (âm = cánh trái).
## Đổi qua lại bằng tf()/wf().
## ═══════════════════════════════════════════════════════════════════════════

enum { PLAY, DEAD, HALFTIME, FULLTIME }

const PASS_KINDS := ["pass", "through", "lofted", "cross", "throw", "gk"]

var teams: Array = []
var ball := MBall.new()
var on: Array = []
var rng := RandomNumberGenerator.new()
var phase := DEAD
var half := 1
var time := 0.0
var clock := 0.0
var added := [2, 3]
var tick := 0
var poss_team := -1
var restart := {}
var adv := {}
var var_count := 0               # số lần VAR đã kiểm tra trong trận (≤ Cfg.VAR_MAX_PER_MATCH)
var var_phase_offside := {}      # snapshot việt vị sát nút đang giữ cho pha tấn công hiện tại
var var_review := {}             # trạng thái VAR đang kiểm tra trong pha DEAD
# Thoát pressing (chỉ đọc trạng thái, không dùng rng → không đổi diễn biến trận): [thời điểm, đội, "drb"/"pass", cầu thủ]
var esc_log: Array = []
var pass_press := false          # đường chuyền đang bay được chuyền ra khi bị pressing rát
var pass_from_x := 0.0
# Xem lại trận: seed + mã trận; thao tác người chơi đi qua user_cmd (vừa làm vừa ghi [tick, trước trận?, loại, tham số, đội])
var ball_model_version := 2
# v1/v2 giữ nguyên nhịp mô phỏng của mã xem lại cũ.
var gameplay_version := 4
var gameplay_v2: bool:
	get: return gameplay_version >= 2
	set(enabled): gameplay_version = 2 if enabled else 1
var flair_enabled := true
var flair_sig_cd_until := -99.0
var seed := -1
var code := ""
var rec_on := false
var rec_pre := false
var rec_setup := {}              # chiến thuật + đội hình truyền vào setup (để dựng lại y hệt)
var cmd_log: Array = []
var replay := false
var replay_log: Array = []
var replay_i := 0                          # lợi thế đang chờ: {team, pos, t} — mất bóng trong ADV_WINDOW s thì quay lại thổi phạt
var commentary_counts := {}
var commentary_window := {}
var events: Array = []
var fx: Array = []
var sub_exits: Array = []        # Cầu thủ vừa bị thay đang chạy ra đường biên: [{p, pos, prev, target, vel, face, spd, fade}]
var last_minute := -1
var assist_cand := [null, null]
var ball_pass_open := false
var pause_request := ""          # "halftime" / "fulltime" — UI đọc rồi tự dừng
var shot_gk: MPlayer = null
var calib := {}
var dbg := {}
func dbgc(k: String, n := 1) -> void:
	dbg[k] = int(dbg.get(k, 0)) + n
var shotlog: Array = []
var slowmo_until := -99.0              # tuyệt chiêu vừa tung: màn xem phát chậm tới mốc này (Cfg.SP_SLOWMO)
var sp_last := {}                      # "id|chiêu" → lần hiện băng chữ gần nhất
var sky := {}                          # Skylab đang bay: {f, l, kt}
var sky_kt := -99.0                    # kick_time của quả bóng bổng đã xét Skylab
var sky_now := false                   # đang đánh đầu Skylab (Specials.shot đọc)
var has_bluelock := false              # cô lập 0% chi phí CPU/RNG khi trận không có Blue Lock
var sp_t := -99.0                      # lúc vừa thực hiện phạt góc / đá phạt (tình huống cố định — Cfg.SETPIECE_REAL / TACTICAL_FOUL)
var sp_layoff_shooter: MPlayer = null
var sp_layoff_until := -99.0
var sp_corner_play := ""
var disposed := false
# Phân tích sau trận (hệ toạ độ đội — luôn tấn công sang phải)
const HEAT_W := 21
const HEAT_H := 14
var heat: Array = [PackedFloat32Array(), PackedFloat32Array()]
var avgpos := {}                 # MPlayer → [tổng có bóng, n, tổng không bóng, n]          # [đội, cự ly, xG, thời gian giữ bóng, áp lực, loại]                  # loại chuyền → [số lần, tổng P ước tính, số thành công]

# ─── Khởi tạo ─────────────────────────────────────────────────────────────────

func setup(home: Dictionary, away: Dictionary, home_tac: Dictionary, away_tac: Dictionary,
		home_lineup: Array = [], away_lineup: Array = [], seed_: int = -1) -> void:
	if seed_ < 0:
		seed_ = randi() % 1000000000
	events.clear()
	fx.clear()
	sub_exits.clear()
	var_count = 0
	var_phase_offside = {}
	var_review = {}
	ball.var_offside = {}
	sp_layoff_shooter = null
	sp_layoff_until = -99.0
	sp_corner_play = ""
	disposed = false
	commentary_counts.clear()
	commentary_window.clear()
	ball_model_version = Cfg.BALL_MODEL_VERSION
	flair_enabled = Cfg.FLAIR
	flair_sig_cd_until = -99.0
	rng.seed = seed_
	seed = seed_
	teams = []
	for t in 2:
		var T := MTeam.new()
		T.setup(home if t == 0 else away, t, home_tac if t == 0 else away_tac)
		T.dir = 1 if t == 0 else -1
		var lineup: Array = home_lineup if t == 0 else away_lineup
		_build_squad(T, lineup)
		Linkup.refresh(T)
		teams.append(T)
	has_bluelock = false
	for T: MTeam in teams:
		if T.anime_series == "blue_lock":
			has_bluelock = true
			for p: MPlayer in T.squad:
				p.ego_active = true
		else:
			for p: MPlayer in T.squad:
				if p.ego_active:
					has_bluelock = true
	_kit_clash()
	_rebuild_on()
	_kickoff_setup(0, true)
	added = [rng.randi_range(1, 3), rng.randi_range(2, 5)]
	for t in 2:
		var h := PackedFloat32Array()
		h.resize(HEAT_W * HEAT_H)
		heat[t] = h
	for T: MTeam in teams:
		var coach := String(T.tac.get("coach", "auto"))
		if coach != "auto":
			_ev("coach", T.idx, I18n.tf("HLV %s — %s: %s", "Coach %s — %s: %s", [T.short, Coaches.title(coach), Coaches.desc(coach)]))

## Cắt vòng tham chiếu RefCounted sau khi kết thúc trận / replay để tránh rò rỉ ObjectDB.
func dispose() -> void:
	disposed = true
	for T: MTeam in teams:
		T.pressers.clear()
		T.man_marks.clear()
		T.linkups.clear()
		T.pending.clear()
		T.counter_man = null
		T.trig_on = null
		T.chem_a = null
		T.chem_b = null
		T.star_master = null
		T.star_replaced = null
		for p: MPlayer in T.squad:
			p.mark_on = null
			p.mark_prev = null
			p.cover_for = null
			p.ace_target = null
			p.ego_cd.clear()
			p.clear_jostle()
			p.flair.clear()
			p.pid_state.clear()
		T.xi.clear()
		T.bench.clear()
		T.squad.clear()
	teams.clear()
	on.clear()
	if ball != null:
		ball.owner = null
		ball.kicker = null
		ball.intended = null
		ball.last_touch = null
		ball.offside.clear()
		ball.trap_broken.clear()
		ball.var_offside.clear()
	events.clear()
	fx.clear()
	sub_exits.clear()
	restart.clear()
	var_review.clear()
	var_phase_offside.clear()
	adv.clear()
	esc_log.clear()
	claim = [null, null]
	assist_cand = [null, null]
	shot_gk = null
	sp_layoff_shooter = null
	avgpos.clear()
	MBall.clear_scratch()

## Trùng màu áo (vd Barca – Liverpool đều đỏ): đội khách mặc áo phụ — chọn màu khác xa áo đội nhà và áo 2 thủ môn.
func _kit_clash() -> void:
	var H: MTeam = teams[0]
	var A: MTeam = teams[1]
	if _col_dist(H.c1, A.c1) >= 0.42:
		return
	var best := A.c2
	var bs := -1.0
	for c: Color in [A.c2, Color("#f4f4f4"), Color("#1e1e24"), Color("#20b2a0"), Color("#7b4fd6")]:
		var s := minf(_col_dist(c, H.c1), _col_dist(c, H.c2) + 0.25)
		s = minf(s, minf(_col_dist(c, Color("#f2c94c")), _col_dist(c, Color("#56ccf2"))) + 0.2)
		if s > bs:
			bs = s
			best = c
	var old := A.c1
	if best == A.c2:
		A.c2 = old
	A.c1 = best
	if _col_dist(A.c2, A.c1) < 0.3:
		A.c2 = Color("#111111") if best.get_luminance() > 0.5 else Color("#f4f4f4")

static func _col_dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()

func _build_squad(T: MTeam, lineup: Array) -> void:
	var cards: Array = T.club["players"]
	# Đội hình xuất phát cố định của CLB / đội tuyển (trường "xi" = id theo thứ tự slot) khi vẫn đá sơ đồ mặc định
	if lineup.is_empty() and T.club.has("xi") and String(T.tac["fm"]) == String((T.club["tac"] as Dictionary)["fm"]):
		var ix: Array = []
		for id_ in T.club["xi"]:
			for i in cards.size():
				if String(cards[i]["id"]) == String(id_):
					ix.append(i)
		if ix.size() == Tac.slots(String(T.tac["fm"])).size():
			lineup = ix
	if lineup.is_empty():
		lineup = Tac.auto_lineup(cards, String(T.tac["fm"]))
	T.squad = []
	for i in cards.size():
		var p := MPlayer.new()
		p.setup(cards[i], T.idx)
		p.num = i + 1
		T.squad.append(p)
	T.xi = []
	T.xi.resize(lineup.size())
	for si in lineup.size():
		var p: MPlayer = T.squad[int(lineup[si])]
		_assign_slot(T, p, si)
		p.on = true
		p.used = true
		p.sub_min = 0
	T.bench = []
	for p: MPlayer in T.squad:
		if not p.on:
			T.bench.append(p)
	_number_shirts(T)
	_apply_captain(T)

func _number_shirts(T: MTeam) -> void:
	# Số áo: GK 1, rồi theo slot; dự bị 12+
	var n := 2
	for si in T.xi.size():
		var p: MPlayer = T.xi[si]
		if p == null:
			continue
		if si == 0:
			p.num = 1
		else:
			p.num = n
			n += 1
	var b := 12
	for p: MPlayer in T.bench:
		p.num = b
		b += 1
	# Số áo cố định trong dữ liệu (đội anime)
	for p: MPlayer in T.squad:
		if p.d.has("num"):
			p.num = int(p.d["num"])

func _assign_slot(T: MTeam, p: MPlayer, si: int) -> void:
	T.xi[si] = p
	p.slot = si
	p.role = String(T.slot_def(si)["r"])
	p.fitm = Tac.fit(p.d, p.role)
	p.refresh()

func _apply_captain(T: MTeam) -> void:
	var cap := 0.0
	for p: MPlayer in T.on_pitch():
		cap = maxf(cap, p.tv("captain"))
	for p: MPlayer in T.squad:
		p.captain_bonus = cap
		p.refresh()

func _rebuild_on() -> void:
	on = []
	for T: MTeam in teams:
		for p: MPlayer in T.on_pitch():
			on.append(p)

# ─── Hệ toạ độ ────────────────────────────────────────────────────────────────

func tf(t: int, p: Vector2) -> Vector2:
	var dr: int = teams[t].dir
	return Vector2(p.x if dr == 1 else Cfg.L - p.x, (p.y - Cfg.CY) * dr)

func wf(t: int, f: float, yl: float) -> Vector2:
	var dr: int = teams[t].dir
	return Vector2(f if dr == 1 else Cfg.L - f, Cfg.CY + yl * dr)

func goal_pos(t: int) -> Vector2:
	## Khung thành đội t TẤN CÔNG
	return wf(t, Cfg.L, 0.0)

func own_goal(t: int) -> Vector2:
	return wf(t, 0.0, 0.0)

func minute() -> int:
	return int(clock / 60.0)

func minute_str() -> String:
	var m := int(clock / 60.0)
	if half == 1 and m >= 45:
		return "45+%d'" % (m - 44)
	if half == 2 and m >= 90:
		return "90+%d'" % (m - 89)
	return "%d'" % (m + 1)

func in_box(t: int, p: Vector2) -> bool:
	## p nằm trong vòng cấm MÀ đội t phòng ngự
	var q := tf(t, p)
	return q.x <= Cfg.BOX_D and absf(q.y) <= Cfg.BOX_HALF

func in_att_box(t: int, p: Vector2) -> bool:
	var q := tf(t, p)
	return q.x >= Cfg.L - Cfg.BOX_D and absf(q.y) <= Cfg.BOX_HALF

## Khoảng cách có dấu tới mép vòng cấm 16m50 đội t phòng ngự (dương = bên trong, âm = bên ngoài).
func box_edge_signed_dist(def_team: int, p: Vector2) -> float:
	return VarSystem.box_edge_signed_dist(self, def_team, p)

# ─── Vòng lặp ─────────────────────────────────────────────────────────────────

func step() -> void:
	if phase == HALFTIME or phase == FULLTIME:
		return
	if replay:
		_replay_due()
	var dt := Cfg.DT
	tick += 1
	time += dt
	for p: MPlayer in on:
		p.prev = p.pos
	ball.prev_pos = ball.pos
	ball.prev_z = ball.z
	if phase == PLAY:
		_step_play(dt)
	else:
		_step_dead(dt)
	_step_sub_exits(dt)
	_step_fx(dt)
	_clock_step(dt)

func _step_sub_exits(dt: float) -> void:
	for i in range(sub_exits.size() - 1, -1, -1):
		var ex: Dictionary = sub_exits[i]
		var pos: Vector2 = ex["pos"]
		ex["prev"] = pos
		var tgt: Vector2 = ex["target"]
		var to := tgt - pos
		var d := to.length()
		if d > 0.25:
			var dirv := to / d
			var spd := float(ex["spd"])
			var step_d := minf(spd * dt, d)
			ex["vel"] = dirv * (step_d / maxf(dt, 0.001))
			ex["pos"] = pos + dirv * step_d
			ex["face"] = dirv
		else:
			ex["vel"] = Vector2.ZERO
			ex["fade"] = float(ex["fade"]) + dt
			if float(ex["fade"]) >= 0.65:
				sub_exits.remove_at(i)

func _step_play(dt: float) -> void:
	_poss_stats(dt)
	if tick % Cfg.BRAIN_EVERY == 0:
		for T: MTeam in teams:
			Brain.update_team(self, T)
	if tick % 3 == 0:
		_update_chase()
	for p: MPlayer in on:
		_player_ai(p, dt)
	Duels.step_physical(self, dt)
	if phase != PLAY:
		return
	for p: MPlayer in on:
		_move(p, dt)
	_separate()
	Ego.step(self, dt)
	Specials.skylab_check(self)
	if phase != PLAY:
		return
	_ball_step(dt)
	if phase != PLAY:
		return
	_duels(dt)
	if phase != PLAY:
		return
	if not adv.is_empty():
		_check_advantage()
		if phase != PLAY:
			return
	_stamina(dt)
	if tick % 30 == 0:
		for p: MPlayer in on:
			p.refresh()
	if tick % 15 == 0:
		_sample_analysis()

func _sample_analysis() -> void:
	var o := ball.owner
	if o != null:
		var q := tf(o.team, o.pos)
		var cx := clampi(int(q.x / Cfg.L * HEAT_W), 0, HEAT_W - 1)
		var cy := clampi(int((q.y + Cfg.CY) / Cfg.W * HEAT_H), 0, HEAT_H - 1)
		var h: PackedFloat32Array = heat[o.team]
		h[cy * HEAT_W + cx] += 1.0
		heat[o.team] = h
	if poss_team < 0:
		return
	for p: MPlayer in on:
		var a: Array = avgpos.get(p, [Vector2.ZERO, 0, Vector2.ZERO, 0])
		var q2 := tf(p.team, p.pos)
		if poss_team == p.team:
			a[0] = (a[0] as Vector2) + q2
			a[1] = int(a[1]) + 1
		else:
			a[2] = (a[2] as Vector2) + q2
			a[3] = int(a[3]) + 1
		avgpos[p] = a

func _poss_stats(dt: float) -> void:
	if poss_team >= 0:
		teams[poss_team].stats["poss"] += dt

# ─── Chọn người đuổi bóng ─────────────────────────────────────────────────────

var combo_last: Array = []            # [đội, thời điểm, kiểu] phối hợp vừa hoàn thành (đo cú sút sau phối hợp)
var claim: Array = [null, null]       # người đã hô nhận phần bóng lỏng mỗi đội
var claim_mis := [false, false]       # pha này 2 người hiểu nhầm nhau (cùng lao vào)

func _update_chase() -> void:
	if ball.owner != null:
		for p: MPlayer in on:
			if p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE:
				p.mode = MPlayer.SHAPE
		claim = [null, null]
		return
	ball.rebuild_path()
	var best: Array = [null, null]
	var bt := [INF, INF]
	var bpt := [Vector2.ZERO, Vector2.ZERO]
	var second: Array = [null, null]
	var st2 := [INF, INF]
	var icpt := {}
	for p: MPlayer in on:
		if p.stun > 0.4:
			continue
		var r := _intercept(p)
		icpt[p] = r
		var t: int = p.team
		if r.x < bt[t]:
			second[t] = best[t]
			st2[t] = bt[t]
			best[t] = p
			bt[t] = r.x
			bpt[t] = Vector2(r.y, r.z)
		elif r.x < st2[t]:
			second[t] = p
			st2[t] = r.x
	var passing := ball.kicker != null and ball_pass_open and PASS_KINDS.has(ball.kind)
	var chosen := {}
	for t in 2:
		var c: MPlayer = best[t]
		if c == null:
			continue
		var ct: float = bt[t]
		var pt: Vector2 = bpt[t]
		if passing and ball.kicker.team == t and ball.intended != null and icpt.has(ball.intended):
			var ir: Vector3 = icpt[ball.intended]
			if Cfg.RECV_FIX:
				var irs := _intercept(ball.intended, 99.0, Cfg.RECV_SLACK)
				if irs.x < 90.0:
					ir = irs
			if ir.x < ct + 0.6:
				c = ball.intended
				ct = ir.x
				pt = Vector2(ir.y, ir.z)
				# Bóng bổng không ai tranh: chờ bóng rơi xuống ngang gối để khống chế bằng chân
				if ball.z > 0.9:
					var low := _intercept(c, 0.9)
					if low.x < float(bt[1 - t]) - 0.3 and low.x < 3.9:
						ct = low.x
						pt = Vector2(low.y, low.z)
		if passing and ball.kicker.team != t:
			# Đội phòng ngự chỉ lao vào cắt nếu kịp tranh chấp
			var other_t: float = bt[1 - t]
			if ball.intended != null and icpt.has(ball.intended):
				other_t = (icpt[ball.intended] as Vector3).x
			if ct > other_t + 0.35:
				continue
		var opp_t: float = bt[1 - t]
		var s2: MPlayer = second[t]
		var t2: float = st2[t]
		var T: MTeam = teams[t]
		var gk := T.gk()
		if Cfg.CALLS and not passing:
			# Hô bóng: người đã nhận phần giữ quyền tới khi người khác tới nhanh hơn rõ rệt (> 0.3 s) — không đổi người liên tục
			var prev: MPlayer = claim[t]
			if prev != null and prev != c and prev.on and icpt.has(prev) and (icpt[prev] as Vector3).x < ct + 0.3:
				var r0: Vector3 = icpt[prev]
				s2 = c
				t2 = ct
				c = prev
				ct = r0.x
				pt = Vector2(r0.y, r0.z)
			# Thủ môn đang hô "Keeper's!" ra đón bóng bổng → cầu thủ ngoài lùi bọc lót, không chen vào
			if gk != null and c != gk and time - gk.claim_t < 0.2:
				chosen[c] = [_cover_goal(t), time + ct, false]
				continue
			if claim[t] != c:
				claim[t] = c
				claim_mis[t] = _miscall(c, s2 if s2 != null and t2 < ct + 0.45 else null)
				# Chỉ hô khi thật sự có đồng đội cũng định lao vào (tránh bong bóng dày đặc)
				if s2 != null and t2 < ct + 0.45 and ct > 0.35:
					call_fx(c, I18n.fx("call_keeper" if c.is_gk else "call_mine"))
				if claim_mis[t]:
					call_fx(s2, I18n.fx("call_mine"))
		var hurry := opp_t < ct + 0.5
		# Chọc khe / người đang chạy chỗ: bứt tốc hết sức. Bóng bổng vào chân thì đứng dưới điểm rơi (không lao).
		if Cfg.RECV_FIX and passing and c == ball.intended and (ball.kind == "through" or c.run_t > 0.0 or c.mode == MPlayer.RUN):
			hurry = true
		chosen[c] = [pt, time + ct, hurry]
		# Bóng lỏng: người thứ 2 gần ngang — trước đây cùng lao vào 1 điểm; giờ bọc lót / mở góc nhận (trừ khi hiểu nhầm)
		if not passing and s2 != null and t2 < ct + 0.45 and not s2.is_gk:
			if Cfg.CALLS and not claim_mis[t]:
				var sp := _cover_goal(t) if c.is_gk else _second_spot(t, c, s2, pt, opp_t < ct + 0.5)
				chosen[s2] = [sp, time + t2, false]
			else:
				var r2: Vector3 = icpt[s2]
				chosen[s2] = [Vector2(r2.y, r2.z), time + r2.x, true]
	# Bóng bổng / chọc khe vượt tuyến: hậu vệ cũng đọc được đường bay → quay người lùi về điểm rơi (phía khung thành mình),
	# không đứng chờ bóng bay qua đầu. Vẫn chậm hơn người nhận 1 nhịp phản ứng (wait theo đọc trận / hướng mặt, đặt lúc bóng đi).
	if Cfg.READ_FLIGHT and passing and (ball.kind == "lofted" or ball.kind == "through" or ball.kind == "gk"):
		var dteam := 1 - ball.kicker.team
		var land := _landing_point()
		var own := own_goal(dteam)
		var rec: Array = []
		for p: MPlayer in teams[dteam].on_pitch():
			if p.is_gk or chosen.has(p) or p.stun > 0.4:
				continue
			var dl := p.pos.distance_to(land)
			if dl < 28.0:
				rec.append([dl, p])
		rec.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var back := (own - land).normalized()
		for i in mini(2, rec.size()):
			var p: MPlayer = rec[i][1]
			# Người gần nhất về ngay điểm rơi (chếch về phía khung thành mình), người thứ 2 bọc lót sâu hơn
			var rp := land + back * (2.0 if i == 0 else 7.0)
			# Đang quay mặt về phía bóng mà điểm rơi ở sau lưng → mất thêm 1 nhịp xoay người (nhanh nhẹn thì ít hơn)
			if p.mode != MPlayer.CHASE and p.face.dot((rp - p.pos).normalized()) < -0.3:
				p.wait += clampf(0.3 - (p.e("acc") + p.e("bal") - 140.0) * 0.004, 0.1, 0.3)
			chosen[p] = [rp, time + p.wait + p.time_to(p.pos.distance_to(rp)), true]
	for p: MPlayer in on:
		if chosen.has(p):
			var ch: Array = chosen[p]
			p.mode = MPlayer.RECEIVE if (passing and p == ball.intended) else MPlayer.CHASE
			p.recv_point = ch[0]
			p.recv_eta = float(ch[1])
			p.recv_hurry = bool(ch[2])
		elif p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE:
			p.mode = MPlayer.SHAPE

## Người thứ 2 khi đồng đội đã hô bóng: bị tranh chấp → bọc lót chếch phía sau (về phía khung thành mình) chờ bóng bật ra;
## đội mình chắc thắng → mở góc nhận bóng chéo lên ~9 m, phía gần mình hơn.
func _second_spot(t: int, c: MPlayer, s2: MPlayer, pt: Vector2, contested: bool) -> Vector2:
	var sp: Vector2
	if contested:
		var back := (own_goal(t) - pt).normalized()
		var side := signf((s2.pos - pt).dot(back.orthogonal()))
		sp = pt + back * 5.5 + back.orthogonal() * 2.5 * (side if side != 0.0 else 1.0)
	else:
		var fwd := (goal_pos(t) - pt).normalized()
		var a := fwd.rotated(1.1)
		var b := fwd.rotated(-1.1)
		var sa := pt + a * 9.0
		var sb := pt + b * 9.0
		sp = sa if sa.distance_to(s2.pos) < sb.distance_to(s2.pos) else sb
	sp.x = clampf(sp.x, 1.0, Cfg.L - 1.0)
	sp.y = clampf(sp.y, 1.0, Cfg.W - 1.0)
	return sp

## Thủ môn đã hô bóng: hậu vệ lùi về đứng trên vạch, giữa bóng và tâm khung thành.
func _cover_goal(t: int) -> Vector2:
	var g := own_goal(t)
	var dv := ball.pos - g
	return g + (dv.normalized() if dv.length() > 0.1 else Vector2.ZERO) * 1.5

## Hiểu nhầm khi hô bóng (cả 2 cùng lao vào): hiếm; cầu thủ đọc trận kém dễ bị, có đội trưởng (Captaincy) thì bớt.
func _miscall(a: MPlayer, b: MPlayer) -> bool:
	if b == null or a.is_gk:
		return false
	var aw := (a.e("daw") + a.e("oaw") + b.e("daw") + b.e("oaw")) * 0.25
	var pm := clampf(0.1 - (aw - 70.0) * 0.004 - a.captain_bonus * 0.03, 0.02, 0.14)
	if rng.randf() < pm:
		dbgc("hieu_nham")
		return true
	return false

## Bong bóng lời hô trên đầu cầu thủ (chỉ hiện khi bật lớp phân tích). Mỗi người tối đa 1 lần / 1.5 s.
func call_fx(p: MPlayer, text: String) -> void:
	if p == null:
		return
	for f: Dictionary in fx:
		if String(f["kind"]) == "call" and f.get("p") == p and float(f["age"]) < 1.5:
			return
	fx.append({"kind": "call", "text": text, "p": p, "pos": p.pos, "team": p.team, "life": 1.1, "age": 0.0})
	dbgc("ho_bong")

## Điểm rơi dự đoán của bóng đang bay: điểm thấp (≤ 1 m) đầu tiên sau đỉnh quỹ đạo; bóng sệt → điểm người chuyền nhắm.
func _landing_point() -> Vector2:
	var n := ball.path.size()
	var peaked := false
	for k in range(1, n):
		var b: Vector3 = ball.path[k]
		if b.z > 1.5:
			peaked = true
		elif peaked and b.z < 1.0:
			return Vector2(b.x, b.y)
	if ball.target != Vector2.ZERO:
		return ball.target
	var last: Vector3 = ball.path[n - 1]
	return Vector2(last.x, last.y)

func _intercept(p: MPlayer, zcap := 99.0, slack := 0.0) -> Vector3:
	var ppos := p.pos + p.vel * 0.15
	if Cfg.RECV_FIX and Cfg.RECV_EST:
		ppos = p.pos
	var zr := minf(Cfg.HEAD_Z_MAX, zcap)
	if p.is_gk and in_box(p.team, ball.pos):
		zr = 2.7
	var n := ball.path.size()
	for k in range(1, n):
		var b: Vector3 = ball.path[k]
		if b.z > zr:
			continue
		var t := k * 0.1
		var bp := Vector2(b.x, b.y)
		var dd := bp.distance_to(ppos) - Cfg.CONTROL_R
		var tn := p.time_to(dd)
		if Cfg.RECV_FIX and Cfg.RECV_EST:
			tn = p.time_to_v(dd, (bp - ppos).normalized() if dd > 0.0 else Vector2.ZERO) + slack
		elif Cfg.RECV_FIX:
			tn += slack
		if maxf(p.wait, 0.0) + tn <= t:
			return Vector3(t, b.x, b.y)
	var last: Vector3 = ball.path[n - 1]
	var dl := Vector2(last.x, last.y).distance_to(ppos)
	return Vector3(maxf(4.0, p.time_to(dl)), last.x, last.y)

# ─── AI từng cầu thủ ──────────────────────────────────────────────────────────

func _player_ai(p: MPlayer, dt: float) -> void:
	p.kick_cd -= dt
	p.tackle_cd -= dt
	p.run_cd -= dt
	p.run_t -= dt
	p.late_t -= dt
	p.short_t -= dt
	p.dive_t -= dt
	if p.air_t > 0.0:
		# Skylab: đang bay — vươn theo bóng
		p.target = ball.pos
		p.urg = 1.0
		return
	if Flair.player_step(self, p):
		return
	if PlayerID.player_step(self, p, dt):
		return
	if p == ball.owner:
		p.have_t += dt
		Carrier.update(self, p, dt)
		return
	if p.is_gk:
		Brain.gk_ai(self, p, dt)
		return
	if p.wait > 0.0:
		p.wait -= dt
		p.target = p.pos + p.vel * 0.3
		return
	if p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE:
		p.target = p.recv_point
		p.urg = 1.0
	elif p.mode == MPlayer.PRESS:
		Brain.press_target(self, p)
	else:
		p.target = p.shape_target
		p.urg = p.shape_urg
	# Mặt hướng về bóng
	var tb := ball.pos - p.pos
	if tb.length() > 0.1:
		p.face = p.face.lerp(tb.normalized(), 0.15).normalized()

func _move(p: MPlayer, dt: float) -> void:
	p.collide_cd -= dt
	if p.air_t > 0.0:
		p.air_t -= dt
	if p.ground_t > 0.0:
		# Nằm sân: trượt theo đà (xoạc) rồi dừng; chưa đứng dậy thì không chạy, không chạm bóng (stun giữ ≥ 0.6)
		p.ground_t -= dt
		p.stun = maxf(p.stun, 0.6)
		p.vel = p.vel.move_toward(Vector2.ZERO, 9.0 * dt)
		p.pos += p.vel * dt
		p.pos.x = clampf(p.pos.x, -1.5, Cfg.L + 1.5)
		p.pos.y = clampf(p.pos.y, -1.5, Cfg.W + 1.5)
		return
	var cap := p.vmax * lerpf(0.36, 1.0, p.urg)
	if phase == DEAD and time < p.sub_enter_until:
		cap *= 1.35 if p.is_gk else 1.18
	if Cfg.GK_OUT_PRESS and time < p.hunt_until:
		cap *= Cfg.GK_HUNT_BURST
	var acc := p.accel
	if p == ball.owner:
		cap = p.dribble_speed() * lerpf(0.45, 1.0, p.urg)
		if p.gk_hands:
			cap = 2.0
		else:
			var pm := PlayerID.move_mod(self, p, cap, acc)
			cap = pm.x
			acc = pm.y
			if has_bluelock:
				var em := Ego.move_mod(self, p, cap, acc)
				cap = em.x
				acc = em.y
			if Cfg.PHYSICAL_DUEL and p.jostle_unbal > 0.01:
				cap *= (1.0 - p.jostle_unbal * 0.24)
				acc *= (1.0 - p.jostle_unbal * 0.18)
	elif Cfg.PHYSICAL_DUEL and p.jostle_role == "barge" and p.jostle_with != null and p.jostle_with.arm_strength > 0.25:
		cap *= (1.0 - p.jostle_with.arm_strength * 0.14)
	if has_bluelock and p != ball.owner:
		var em2 := Ego.move_mod(self, p, cap, acc)
		cap = em2.x
		acc = em2.y
	if p.dive_t > 0.0:
		cap *= 1.55
		acc *= 3.0
	if p.stun > 0.0:
		p.stun -= dt
		cap *= 0.35
	var to := p.target - p.pos
	var dist := to.length()
	var desired := Vector2.ZERO
	if p.mode == MPlayer.PRESS and p != ball.owner:
		# Đuổi trong hệ quy chiếu của người cầm bóng: khớp vận tốc rồi khép dần khoảng cách
		desired = p.track_vel + (to / maxf(dist, 0.01)) * minf(cap, dist * 3.0)
		if desired.length() > cap:
			desired = desired.normalized() * cap
	elif p.mode == MPlayer.RECEIVE and p != ball.owner and not p.is_gk and dist > 0.05:
		# Hẹn giờ gặp bóng: điểm rơi xa → bứt tốc hết sức; gần → chạy vừa đủ để tới đúng lúc, không đứng chờ
		var eta := p.recv_eta - time
		var spd := cap
		if not p.recv_hurry:
			if Cfg.RECV_FIX:
				# Chủ động đón: tới sớm ~0.2 s, không đi bộ chờ bóng
				spd = clampf(dist / maxf(eta - 0.2, 0.05) * 1.3, cap * 0.5 if dist > 1.2 else 0.0, cap)
				# Bóng sắp tới: chạy NGƯỢC chiều bóng thì chậm lại đặt chân đỡ (lao vào bóng nhanh khó khống chế);
				# đón trong đà chạy (cùng chiều / chéo) thì giữ tốc
				if eta < 0.35 and (not Cfg.PASS_LEAD or p.vel.dot(ball.vel) < 0.0):
					spd = minf(spd, cap * 0.3)
			else:
				spd = clampf(dist / maxf(eta - 0.08, 0.05) * 1.12, 0.0, cap)
		if dist < 0.6:
			spd = minf(spd, dist * 3.0)
		desired = to / dist * spd
	elif dist > 0.05:
		if p.dive_t > 0.0 and dist > 0.25:
			desired = to / dist * cap
		elif p.mode == MPlayer.CHASE:
			desired = to / dist * minf(cap, dist * 3.5 + 0.6)
		elif Cfg.DEF_PREDICT and p.mark_on != null and p.mode == MPlayer.SHAPE:
			# Kèm người: vận tốc đối thủ + phần khép khoảng cách
			desired = p.track_vel + to / dist * minf(cap, dist * 2.4 + 0.2)
			if desired.length() > cap:
				desired = desired.normalized() * cap
		else:
			desired = to / dist * minf(cap, dist * 2.4 + 0.2)
	var dv := desired - p.vel
	var maxdv := acc * dt
	if desired.dot(p.vel) < 0.0:
		maxdv *= 1.6
	if dv.length() > maxdv:
		dv = dv.normalized() * maxdv
	p.vel += dv
	p.pos += p.vel * dt
	p.pos.x = clampf(p.pos.x, -1.5, Cfg.L + 1.5)
	p.pos.y = clampf(p.pos.y, -1.5, Cfg.W + 1.5)
	if p == ball.owner and p.vel.length() > 0.4:
		p.face = p.face.lerp(p.vel.normalized(), 0.35).normalized()

func _separate() -> void:
	var n := on.size()
	for i in n:
		var a: MPlayer = on[i]
		for j in range(i + 1, n):
			var b: MPlayer = on[j]
			var dvec := b.pos - a.pos
			var d2 := dvec.length_squared()
			var sep_r := 1.0
			if Cfg.PHYSICAL_DUEL and a.team != b.team and a.jostle_with == b:
				if a == ball.owner and a.arm_strength > 0.2:
					sep_r = lerpf(1.0, Cfg.FEND_MIN_DIST, a.arm_strength)
				elif b == ball.owner and b.arm_strength > 0.2:
					sep_r = lerpf(1.0, Cfg.FEND_MIN_DIST, b.arm_strength)
			if d2 < sep_r * sep_r and d2 > 0.0001:
				var dd := sqrt(d2)
				# 2 đồng đội cùng lao vào người cầm bóng đâm vào nhau → cả 2 ngã, mất vị trí (đọc tình huống kém dễ va)
				if dd < 1.0 and Cfg.DEF_COLLIDE and a.team == b.team and ball.owner != null and ball.owner.team != a.team and not a.is_gk and not b.is_gk \
						and a.collide_cd <= 0.0 and b.collide_cd <= 0.0 and a.ground_t <= 0.0 and b.ground_t <= 0.0 \
						and (a.vel - b.vel).dot(dvec / dd) > 3.0 and a.pos.distance_to(ball.owner.pos) < 7.0 and b.pos.distance_to(ball.owner.pos) < 7.0:
					a.collide_cd = 3.0
					b.collide_cd = 3.0
					if rng.randf() < 0.45 * clampf(1.2 - (a.e("daw") + b.e("daw")) / 200.0, 0.2, 0.8):
						var mid := (a.pos + b.pos) * 0.5
						for q: MPlayer in [a, b]:
							q.ground_t = rng.randf_range(0.8, 1.3)
							q.ground_kind = "collide"
							q.ground_dir = (q.pos - mid).normalized() if q.pos.distance_to(mid) > 0.05 else Vector2.RIGHT
							q.vel *= 0.2
						_fx("text", I18n.fx("collision"), mid, a.team)
						dbgc("def_collide")
				var push := (sep_r - dd) * 0.5
				var nrm := dvec / dd
				var wa := 0.5
				var wb := 0.5
				# Người dắt bóng va vào cầu thủ đối phương: bị chặn lại (không ủi xuyên qua), dùng tay cản đẩy bớt đối thủ ra
				if a == ball.owner and b.team != a.team:
					var fend_bias := a.arm_strength * 0.18 if Cfg.PHYSICAL_DUEL and a.jostle_with == b and a.arm_strength > 0.2 else 0.0
					var ka := clampf(0.8 - (a.e("phy") - b.e("phy")) * 0.01 - fend_bias, 0.35, 0.95)
					wa = ka
					wb = 1.0 - ka
					var vn := a.vel.dot(nrm)
					if vn > 0.0:
						a.vel -= nrm * vn * (0.8 if dd < 1.0 else 0.35)
				elif b == ball.owner and a.team != b.team:
					var fend_bias2 := b.arm_strength * 0.18 if Cfg.PHYSICAL_DUEL and b.jostle_with == a and b.arm_strength > 0.2 else 0.0
					var kb := clampf(0.8 - (b.e("phy") - a.e("phy")) * 0.01 - fend_bias2, 0.35, 0.95)
					wb = kb
					wa = 1.0 - kb
					var vn2 := b.vel.dot(-nrm)
					if vn2 > 0.0:
						b.vel += nrm * vn2 * (0.8 if dd < 1.0 else 0.35)
				a.pos -= nrm * push * wa * 2.0
				b.pos += nrm * push * wb * 2.0

# ─── Bóng ─────────────────────────────────────────────────────────────────────

func _ball_step(dt: float) -> void:
	var o := ball.owner
	if o != null:
		ball.reset_aero()
		ball.z = 0.0
		ball.vz = 0.0
		ball.last_touch = o
		if o.gk_hands:
			ball.pos = o.pos + o.face * 0.35
			ball.vel = o.vel
			ball.z = 1.0
		elif not Flair.owned_ball(self, o) and not PlayerID.owned_ball(self, o, dt):
			_dribble_touch(o, dt)
	else:
		ball.integrate(dt)
		if ball.vel.length() > 6.0 or ball.curl_tag != "":
			ball.hist.append(Vector3(ball.pos.x, ball.pos.y, ball.z))
			if ball.hist.size() > (65 if ["twin", "fmp", "eiffel", "drive", "miracle", "skywing", "slider", "tornado", "spiral", "levin", "dragon", "fire"].has(ball.special) or (Flair.enabled(self) and ["loft_curve", "trivela_pass", "banana_pass", "banana_loft", "knuckle", "rising", "dipping"].has(ball.flair_tag)) else 24):
				ball.hist.remove_at(0)
		elif ball.hist.size() > 0:
			ball.hist.remove_at(0)
		_touch_checks()
		if phase != PLAY:
			return
	if ball.owner != null and ball.hist.size() > 0 and not bool(ball.owner.flair.get("controlled", false)):
		ball.hist.remove_at(0)
	_check_out()

## Rê bóng bằng từng nhịp chạm: khoảng trống → đẩy bóng lên trước (xa hơn khi chạy nhanh, gần hơn khi
## Rê bóng cao), bóng lăn chậm dần rồi được chạm lại. Bị áp sát / đi chậm / quan sát → bóng sát chân.
func _dribble_touch(o: MPlayer, dt: float) -> void:
	if gameplay_version >= 4:
		_rolling_touch(o, dt)
		return
	var sp := o.vel.length()
	var close := sp < 2.2 or o.carry_tag == "Quan sát" or nearest_opp_dist(o.team, o.pos) < 3.0
	var decel := 3.2
	ball.touch_v -= decel * dt
	ball.touch_off += ball.touch_v * dt
	if close:
		ball.touch_off = lerpf(ball.touch_off, 0.5, 0.3)
		ball.touch_v = 0.0
	elif ball.touch_off <= 0.55 and ball.touch_v <= 0.0:
		var lmax := clampf(0.7 + sp * 0.2 - (o.e("dri") - 70.0) * 0.012, 0.7, 2.4)
		var ahead := o.pos + o.face * lmax
		if ahead.x < 0.8 or ahead.x > Cfg.L - 0.8 or ahead.y < 0.8 or ahead.y > Cfg.W - 0.8:
			lmax = 0.6
		ball.touch_v = sqrt(2.0 * decel * maxf(0.0, lmax - 0.55))
		ball.touch_off = 0.55
	ball.touch_off = clampf(ball.touch_off, 0.4, 2.6)
	ball.pos = o.pos + o.face * ball.touch_off
	if Cfg.DEF_CLEAR:
		# Bóng trong chân người dẫn không tự lăn ra ngoài (quay người sát vạch) — ra ngoài chỉ khi bị tắc / sút / chuyền
		ball.pos = Vector2(clampf(ball.pos.x, 0.3, Cfg.L - 0.3), clampf(ball.pos.y, 0.3, Cfg.W - 0.3))
	ball.vel = o.vel + o.face * maxf(ball.touch_v, 0.0)

# Bóng lăn trong hệ tọa độ sân. Chỉ đổi vận tốc khi chân đã bắt kịp bóng.
func _rolling_touch(o: MPlayer, dt: float) -> void:
	var speed := o.vel.length()
	var dir := o.vel / speed if speed > 0.35 else o.face.normalized()
	var gap := ball.pos - o.prev
	var lead := gap.dot(dir)
	var lateral := gap - dir * lead
	var along := ball.vel.dot(dir)
	var close := speed < 2.2 or o.carry_tag == "Quan sát" or nearest_opp_dist(o.team, o.pos) < 3.0
	if PlayerID.enabled(self) and PlayerID.has_tag(o, "la_pausa"):
		close = close or nearest_opp_dist(o.team, o.pos) < 3.6
	var contact := 0.39 if close else 0.51
	var first := time - o.got_t <= dt * 1.01
	# Bước một đã được _touch_checks xác nhận, kể cả pha với chân đón đường chuyền.
	var reach := 1.16
	var braking := along > speed + 0.15 and (lead > 0.56 if close else lead > 0.87)
	var crossing := lateral.length_squared() > 0.12 or absf(ball.vel.cross(dir)) > 1.5
	if first and gap.length_squared() > reach * reach:
		# Chuyển bóng từ điểm đón sang nhịp chạy, giới hạn lực đệm bước một.
		var soften := clampf((contact - lead) * 4.5, -speed, 5.0)
		ball.vel = dir * (speed + soften) - lateral.limit_length(1.5) * 4.5
	elif gap.length_squared() <= reach * reach:
		if speed < 0.35:
			ball.vel = Vector2.ZERO
		elif lead <= contact and (along <= speed or first or lead < 0.05):
			# Chạm ngắn khi bị áp sát. Có khoảng trống thì nhịp dài hơn theo tốc độ.
			var push := clampf(0.75 + speed * 0.095 - (o.e("dri") - 75.0) * 0.008, 0.85, 1.5)
			if close:
				push = minf(0.62, speed * 0.35)
			elif first:
				push = maxf(push, ball.touch_v)
			var recover := clampf((contact - lead) * 4.0, 0.0, 4.5)
			ball.vel = dir * (speed + push + recover) - lateral * 3.5
		elif braking or crossing or first:
			# Hãm hoặc đổi hướng ở tầm chân. Không kéo bóng về khi ngừng chạy.
			ball.vel = dir * minf(speed, maxf(along, speed * 0.65)) - lateral * 2.6
	ball.integrate(dt)
	if Cfg.DEF_CLEAR:
		var inside := ball.pos.clamp(Vector2(0.3, 0.3), Vector2(Cfg.L - 0.3, Cfg.W - 0.3))
		if inside.x != ball.pos.x:
			ball.vel.x = 0.0
		if inside.y != ball.pos.y:
			ball.vel.y = 0.0
		ball.pos = inside
	ball.touch_off = ball.pos.distance_to(o.pos)
	ball.touch_v = (ball.vel - o.vel).dot(dir)
	var gathering := time - o.got_t < 0.2 and ball.touch_off < gap.length()
	if ball.touch_off > 1.40 and not gathering:
		# Hãm gấp hoặc ngoặt khi bóng đã ngoài tầm: hai bên cùng có thể đuổi bóng.
		ball.owner = null
		ball.kicker = o
		ball.last_touch = o
		ball.kind = "loose"
		ball.path_dirty = true
		ball.intended = null
		dbgc("dribble_overrun")

func _seg_dist(p: Vector2) -> float:
	var a := ball.prev_pos
	var b := ball.pos
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(b)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _touch_checks() -> void:
	var cands: Array = []
	var bz := ball.z
	var kteam := ball.kicker.team if ball.kicker != null else -1
	var sky_f: MPlayer = sky.get("f") if not sky.is_empty() else null
	for p: MPlayer in on:
		if p.kick_cd > 0.0 or p.stun > 0.5:
			continue
		if p == ball.kicker and ball.flair_tag == "sombrero" and bz > 0.7:
			continue # Người hất bóng đón khi bóng hạ xuống, không tự đánh đầu giữa chiêu.
		# Skylab đang bay: đồng đội nhường bóng cho người bay
		if sky_f != null and p.team == sky_f.team and p != sky_f:
			continue
		var reach := Cfg.CONTROL_R
		var zmax := Cfg.HEAD_Z_MAX
		var hands := p.is_gk and in_box(p.team, p.pos) and in_box(p.team, ball.pos)
		if hands:
			reach = gk_reach(p)
			zmax = 2.75
		elif kteam >= 0 and p.team != kteam and PASS_KINDS.has(ball.kind):
			reach += p.tv("intercept")
			if Cfg.SPECIALS:
				reach += Specials.intercept_reach(p)
			# Đường chuyền Golden Combi / Eiffel / FMP luồn qua chân hậu vệ
			if ["golden", "eiffel", "fmp"].has(ball.special):
				reach *= Cfg.SP_GOLDEN_REACH
			elif ball.special == "prince":
				reach *= 0.65
			# Phá bóng tạt: hậu vệ trong vòng cấm nhà bật cao + vươn người đánh đầu phá trước (người thứ nhất cột gần)
			if Cfg.SETPIECE_REAL and ball.kind == "cross" and in_box(p.team, p.pos) and time - sp_t > 3.0:
				reach += 0.6
				zmax = 3.1
		elif Cfg.RECV_FIX and p == ball.intended and p.mode == MPlayer.RECEIVE and bz < 0.7:
			reach += Cfg.RECV_REACH
		# Khung thành trống (TM đã rời khung): hậu vệ xoạc người với thêm tới đường bóng sút
		var sblk := false
		if Cfg.SLIDE_BLOCK and not p.is_gk and kteam >= 0 and p.team != kteam and (ball.kind == "shot" or ball.kind == "header") \
				and bz < 1.3 and goal_open(p.team):
			reach += 1.1 + 0.5 * minf(_slide_skill(p), 1.2)
			sblk = true
		if Cfg.SPECIALS and not p.is_gk and kteam >= 0 and p.team != kteam and (ball.kind == "shot" or ball.kind == "header"):
			reach += Specials.block_reach(p)
		if bz > zmax:
			continue
		var dd := _seg_dist(p.pos)
		if dd <= reach:
			# Thủ môn cứu cú sút ở điểm bóng gần nhất (bóng còn đang lại gần thì chờ)
			if hands and gameplay_v2 and bz < Cfg.HEAD_Z_MIN and ball.kind not in ["shot","header"] \
					and dd > Cfg.CONTROL_R and p.pos.distance_to(own_goal(p.team)) >= 5.0 and nearest_opp_dist(p.team, p.pos) <= SWEEP_PRESS:
				# Đường bóng đang vào tầm chân: chờ điểm chạm, không đẩy bóng bật lại ngay trước tiền đạo.
				if nearest_opp_dist(p.team, ball.pos) > 1.8 and (ball.pos + ball.vel * Cfg.DT).distance_to(p.pos) < dd - 0.05:
					continue
			if hands and (ball.kind == "shot" or ball.kind == "header"):
				var nxt := (ball.pos + ball.vel * Cfg.DT).distance_to(p.pos)
				if nxt < ball.pos.distance_to(p.pos) - 0.02 and nxt > 0.3:
					continue
			cands.append([dd, p, hands, sblk and dd > Cfg.CONTROL_R])
	if cands.is_empty():
		return
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var first: MPlayer = cands[0][1]
	# Thủ môn dùng tay
	for c in cands:
		if bool(c[2]):
			if _gk_touch(c[1], float(c[0])):
				return
	if ball.kind == "shot" or ball.kind == "header":
		# Cầu thủ phòng ngự chặn cú sút
		for c in cands:
			var q: MPlayer = c[1]
			# Phạt sệt chui gầm rào: hàng rào đang nhảy lên thì bóng lướt qua dưới chân; Drafter nằm sau rào chặn cao
			if Cfg.SETPIECE_PRO and q.team != kteam and not q.is_gk and ball.freekick and ball.fk_tag == "under_wall" and bz < 0.45:
				if q.air_t > 0.12:
					dbgc("sp_under_wall_pass")
					continue
				if q.ground_kind == "drafter" and q.ground_t > 0.0:
					if rng.randf() < 0.78:
						q.st["blk"] += 1
						_fx("text", I18n.fx("drafter_block"), q.pos, q.team)
						_ev("block", q.team, I18n.tf("%s nằm sau hàng rào chặn đứng cú sút chui gầm!", "%s lies behind the wall and blocks the low free kick!", [q.short]), q)
						dbgc("sp_drafter_block")
						_deflect(q, 0.45)
						return
					continue
			# Hàng rào đá phạt bật nhảy chặn tới 2.45–2.55 m
			var fk_cap := 2.55 if (Cfg.SETPIECE_PRO and q.air_t > 0.05) else 2.45
			if q.team != kteam and not q.is_gk and (bz < 2.1 or (ball.freekick and bz < fk_cap)):
				if c.size() > 3 and bool(c[3]):
					if _slide_block(q):
						return
					continue
				var pb := Specials.block_p(self, q, 0.42 + q.tv("block") + (q.e("daw") - 70.0) * 0.004)
				var was_sp := ball.special
				if rng.randf() < pb:
					dbgc("sk_%s_bị chặn" % ball.kind)
					dbgc("xoay_chan_" + (ball.curl_tag if ball.curl_tag != "" else "thuong"))
					q.st["blk"] += 1
					_trait_fx(q, "blocker", q.tv("block") > 0.0)
					_ev("block", q.team, I18n.tf("%s lao người chặn cú sút!", "%s throws in a brave block!", [q.short]), q)
					_deflect(q, 0.45)
					Specials.on_block(self, q, was_sp)
					return
				q.kick_cd = 0.3
				Specials.on_block_fail(self, q)
		return
	if bz >= Cfg.HEAD_Z_MIN:
		_aerial(cands)
		return
	# Tranh chấp bóng thấp
	var w := first
	for c in cands:
		var q: MPlayer = c[1]
		if q.team != first.team and not bool(c[2]):
			var sa := first.e("bct") * 0.4 + first.e("phy") * 0.3 + first.e("bal") * 0.3 + rng.randf() * 22.0
			var sb := q.e("bct") * 0.4 + q.e("phy") * 0.3 + q.e("bal") * 0.3 + rng.randf() * 22.0 - float(c[0]) * 8.0
			if sb > sa:
				w = q
			break
	if Flair.try_finish(self, w):
		return
	_control(w)

## Khống chế bước 1. Quyết định bởi: Khống chế bóng (bct) — mạnh; Giữ bóng chặt (tpo) — khi bị áp sát;
## trait Step On Skill Control. Khó khi: bóng tới nhanh SO VỚI người nhận (chạy theo hướng bóng thì dễ), bóng cao, bị áp sát.
func _control(p: MPlayer) -> void:
	if p.is_gk and try_sweep_clear(p):
		return
	var spd := (ball.vel - p.vel).length()
	var press := pressure(p)
	var skill := clampf((p.e("bct") - 50.0) / 50.0, 0.0, 1.2)
	var tight := clampf((p.e("tpo") - 50.0) / 50.0, 0.0, 1.2)
	var pc := 0.995
	pc -= maxf(0.0, spd - 13.0) * 0.025 * (1.25 - skill)
	if ball.z > 0.8:
		pc -= 0.18 * (1.15 - skill)
	pc -= press * 0.08 * (1.2 - tight)
	if ball.kicker != null and ball.kicker.team != p.team and PASS_KINDS.has(ball.kind):
		pc -= 0.06
	if ball.kind == "" or ball.kind == "loose":
		pc += 0.03
	if ball.kind == "throw":
		pc += 0.06
	pc += p.tv("first_touch")
	pc -= (0.1 if Cfg.TIRED_TECH else 0.05) * p.tired()
	pc = clampf(pc, 0.3, 0.995)
	# Golden Combi / Eiffel / FMP: đường chuyền của người cùng cặp — chạm 1 dính chân
	if ["golden", "eiffel", "fmp"].has(ball.special) and Specials.golden_pair(ball.kicker, p):
		pc = maxf(pc, 0.97)
	pc = Ego.control_mod(self, p, pc, spd)
	if p.tv("first_touch") > 0.0 and (spd > 14.0 or ball.z > 0.8 or press > 0.4) and rng.randf() < 0.5:
		_trait_fx(p, "stepOnSkillControl", true)
	var ok := rng.randf() < pc
	var sb := "v<9" if spd < 9.0 else ("v9-13" if spd < 13.0 else ("v13-17" if spd < 17.0 else "v17+"))
	var zb := "cao" if ball.z > 0.8 else "thap"
	var bb := "bct<80" if p.e("bct") < 80.0 else ("bct80-87" if p.e("bct") < 87.0 else "bct87+")
	var stb := "sta≥70" if p.stamina >= 70.0 else ("sta50–70" if p.stamina >= 50.0 else ("sta35–50" if p.stamina >= 35.0 else "sta<35"))
	for key in ["all", sb, zb, bb, "kind_" + ball.kind, stb]:
		dbgc("ctl_n_" + key)
		if not ok:
			dbgc("ctl_fail_" + key)
	if ok:
		_take_possession(p)
	else:
		_deflect(p, 0.42)

func _deflect(p: MPlayer, keep: float) -> void:
	ball.reset_aero()
	var spd := ball.vel.length()
	var dirv := ball.vel.normalized() if spd > 0.1 else Vector2.RIGHT.rotated(rng.randf() * TAU)
	dirv = dirv.rotated(rng.randf_range(-1.3, 1.3))
	ball.vel = dirv * maxf(2.5, spd * keep)
	ball.vz = rng.randf_range(0.0, 2.5)
	ball.spin = rng.randf_range(-0.4, 0.4)
	ball.curl_tag = ""
	ball.kind = "loose"
	ball.flair_tag = ""
	ball.flair_sig = false
	ball.flair_metric = ""
	ball.special = ""
	ball.dip = 0.0
	ball.last_touch = p
	ball.intended = null
	ball.trap_broken = {}
	ball.var_offside = {}
	ball.path_dirty = true
	p.kick_cd = 0.35
	if ball.kicker != null and ball.kicker.team != p.team:
		assist_cand[ball.kicker.team] = null

func _take_possession(p: MPlayer) -> void:
	var prev_team := poss_team
	if ball.kicker != null and p.team == ball.kicker.team and ball.offside.has(p):
		_offside(p)
		return
	var prev_ball_kind := ball.kind
	var prev_calib_kind := ball.calib_kind
	var prev_ball_z := ball.z
	var prev_trap_broken: Dictionary = ball.trap_broken
	var prev_var_offside: Dictionary = ball.var_offside
	Flair.receive(self, p)
	var from_mate := ball_pass_open and ball.kicker != null and ball.kicker.team == p.team and ball.kicker != p
	p.pair_n = ball.kicker.pair_n + 1 if from_mate and ball.kicker.got_from == p.id and time - ball.kicker.got_t < 6.0 else 0
	p.got_from = ball.kicker.id if from_mate else ""
	p.got_t = time
	Specials.on_receive(self, p, from_mate)
	Ego.on_take_possession(self, p, from_mate)
	_resolve_pass(p)
	ball.reset_aero()
	ball.owner = p
	ball.vel = Vector2.ZERO
	ball.vz = 0.0
	ball.z = 0.0
	ball.spin = 0.0
	ball.curl_tag = ""
	ball.touch_off = 0.5
	ball.touch_v = 0.0
	ball.kind = ""
	ball.calib_kind = ""
	ball.trap_broken = {}
	ball.var_offside = {}
	ball.offside = []
	ball.intended = null
	ball.last_touch = p
	ball.freekick = false
	ball.special = ""
	ball.dip = 0.0
	p.mode = MPlayer.CARRY
	p.hold_t = 0.0
	p.have_t = 0.0
	p.gk_hands = false
	if Cfg.SETPIECE_PRO and p == sp_layoff_shooter and time <= sp_layoff_until:
		sp_layoff_shooter = null
		p.face = (goal_pos(p.team) - p.pos).normalized()
		kick_shot(p, "shot", -1.0, "rising" if p.e("kpw") >= 88.0 else "")
		ball.fk_tag = "layoff"
		return
	var S: Dictionary = teams[p.team].style()
	p.decide_cd = float(S["tempo"]) * 0.6 * (0.5 if p.tv("one_touch") > 0.0 else 1.0)
	var quick := Cfg.QUICK_COMBO and from_mate and Carrier.one_touch_side(self, p)
	if not teams[p.team].counter_active(time) and nearest_opp_dist(p.team, p.pos) > 6.0 and not quick:
		p.decide_cd = maxf(p.decide_cd, 0.25 + Carrier.composure(p) * 0.3)
	if quick:
		# Nhịp 1 chạm: xử lý gần như ngay khi bóng tới (người có trait 1 chạm / chuyền tốt còn nhanh hơn)
		p.decide_cd = minf(p.decide_cd, 0.14 - p.tv("one_touch") * 0.06 + (90.0 - p.e("lpa")) * 0.002)
	# Làm tường cho 1-2: trả lại ngay 1 chạm
	if Cfg.COMBOS and p.wall_for != "" and time - p.wall_t < 2.0:
		p.decide_cd = 0.08
	# Đón bóng nửa xoay người: bóng tới từ phía sau mà không ai áp sau lưng → mở người nhìn lên; có người áp sát sau lưng → quay lưng
	p.turned = true
	p.recv_kind = ""
	if Cfg.HALF_TURN and from_mate and not p.is_gk and tf(p.team, ball.kicker.pos).x < tf(p.team, p.pos).x - 2.0:
		var fwdv := (goal_pos(p.team) - p.pos).normalized()
		var behind := false
		for o: MPlayer in teams[1 - p.team].on_pitch():
			var rel := o.pos - p.pos
			if rel.length() < 4.0 and rel.dot(fwdv) > 0.0:
				behind = true
				break
		if behind:
			p.turned = false
			p.recv_kind = "back"
			p.carry_tag = "Quay lưng"
			dbgc("recv_back")
			if Cfg.PRESS_TRIG:
				press_trigger(1 - p.team, p, "back_to_goal")
		else:
			var touch_dir := fwdv
			if Cfg.FIRST_TOUCH_DIR and not p.is_gk and p.flair.is_empty():
				var near_o: MPlayer = null
				var best_d := 6.5
				for o: MPlayer in teams[1 - p.team].on_pitch():
					if o.is_gk:
						continue
					var od := o.pos.distance_to(p.pos)
					if od < best_d:
						best_d = od
						near_o = o
				if near_o != null:
					var away := (p.pos - near_o.pos).normalized()
					touch_dir = (fwdv * 0.65 + away * 0.35).normalized()
				if p.pos.y < 3.5:
					touch_dir = (touch_dir + Vector2(0.0, 0.35)).normalized()
				elif p.pos.y > Cfg.W - 3.5:
					touch_dir = (touch_dir + Vector2(0.0, -0.35)).normalized()
				p.face = (p.face * 0.25 + touch_dir * 0.75).normalized()
				var push_spd := clampf(2.0 + (p.e("bct") - 70.0) * 0.055 + p.tv("first_touch") * 3.5, 1.8, 4.2)
				p.vel = p.vel * 0.45 + touch_dir * push_spd
				ball.touch_off = clampf(0.75 + (p.e("bct") - 70.0) * 0.01, 0.65, 1.1)
				ball.touch_v = clampf(1.1 + (p.e("dri") - 70.0) * 0.025, 0.8, 2.0)
				dbgc("dir_first_touch")
			else:
				p.face = (p.face * 0.3 + fwdv * 0.7).normalized()
			p.decide_cd *= 0.75
			p.recv_kind = "open"
			p.carry_tag = "Mở người"
			dbgc("recv_open")
	# Phối hợp hoàn thành: người chạy nhận được bóng đúng kịch bản
	if Cfg.COMBOS and from_mate and p.combo_kind != "" and time - p.combo_t < (7.0 if p.combo_kind == "rot" else 4.0) and (p.combo_by == "" or p.combo_by == ball.kicker.id) 			and (p.combo_kind == "rot" or p.combo_kind == "wall" or tf(p.team, p.pos).x >= p.run_spot.x - 6.0):
		_fx("text", I18n.fx(String({"wall": "combo_wall", "third": "combo_third", "overlap": "combo_overlap", "underlap": "combo_underlap", "gap": "combo_decoy", "rot": "combo_rotation"}.get(p.combo_kind, ""))), p.pos, p.team)
		dbgc("combo_%s_ok" % p.combo_kind)
		combo_last = [p.team, time, p.combo_kind]
		if time - float(commentary_counts.get("combo_time", -99.0)) >= 6.0:
			commentary_counts["combo_time"] = time
			var combo_name := I18n.t(
				String({"wall": "ban bật một-hai", "third": "phối hợp người thứ ba", "overlap": "chồng biên", "underlap": "băng vào trong", "gap": "khai thác khoảng trống từ chạy nghi binh", "rot": "xoay vị trí"}.get(p.combo_kind, "phối hợp")),
				String({"wall": "one-two", "third": "third-man run", "overlap": "overlap", "underlap": "underlap", "gap": "decoy gap run", "rot": "positional rotation"}.get(p.combo_kind, "combination play"))
			)
			_ev("combo", p.team, Commentary.pick(self, "combo", ["%s receives after a slick %s.", "%s combines cleanly in a %s.", "A sharp %s unlocks space for %s."] if I18n.is_en() else ["%s nhận bóng sau pha %s của đồng đội.", "%s cùng đồng đội hoàn thành pha %s.", "Đường phối hợp %s đưa bóng đến %s."], [combo_name, p.short] if int(commentary_counts.get("combo", posmod(seed, 3))) % 3 == 2 else [p.short, combo_name]), p)
		# Xoay vị trí: 1 lần hoàn thành là đủ cho cả tam giác
		if p.combo_kind == "rot":
			for q: MPlayer in teams[p.team].on_pitch():
				if q.combo_kind == "rot":
					q.combo_kind = ""
		p.combo_kind = ""
	p.carry_to = p.pos + p.face * 2.0
	if p.recv_kind == "":
		p.carry_tag = ""
	if prev_team != p.team:
		if prev_team >= 0:
			_on_lost(prev_team)
		_on_regain(p.team, p)
	poss_team = p.team
	if Cfg.VAR_CHECK and from_mate and not prev_var_offside.is_empty() and prev_var_offside.get("att") == p:
		var_phase_offside = prev_var_offside.duplicate()
		var_phase_offside["recv_t"] = time
		var_phase_offside["recv_pos"] = p.pos
	if Cfg.OFFSIDE_TRAP_ACTIVE and from_mate and not prev_trap_broken.is_empty() \
			and not (Cfg.VAR_CHECK and not var_phase_offside.is_empty() and bool(var_phase_offside.get("is_offside", false))):
		var tb_att: MPlayer = prev_trap_broken.get("att")
		var tb_line_f := float(prev_trap_broken.get("line_fx", 999.0))
		if p == tb_att and tf(p.team, p.pos).x >= tb_line_f + 0.5 and (clean_through(p) or nearest_opp_dist(p.team, p.pos) >= 2.2) \
				and time - float(commentary_counts.get("trap_broken_t", -99.0)) >= 4.0:
			commentary_counts["trap_broken_t"] = time
			var has_lag := bool(prev_trap_broken.get("has_lag", false))
			var def_p: MPlayer = prev_trap_broken.get("lagger") if prev_trap_broken.get("lagger") != null else prev_trap_broken.get("ref_def")
			var line_wx := float(prev_trap_broken.get("line_wx", p.pos.x))
			var lag_wx := float(prev_trap_broken.get("lag_wx", line_wx))
			var att_wx := float(prev_trap_broken.get("att_wx", p.pos.x))
			dbgc("trap_broken")
			dbgc("trap_broken_lag" if has_lag else "trap_broken_oaw")
			fx.append({
				"kind": "trap_var",
				"text": I18n.fx("trap_broken" if has_lag else "onside"),
				"pos": p.pos,
				"team": p.team,
				"def_team": 1 - p.team,
				"line_wx": line_wx,
				"lag_wx": lag_wx,
				"att_wx": att_wx,
				"def_p": def_p,
				"att_p": p,
				"has_lag": has_lag,
				"life": 1.65,
				"age": 0.0
			})
			var msg := ""
			if has_lag and def_p != null:
				msg = I18n.tf("Bẫy việt vị hỏng! %s (%s) đứng thấp hơn đồng đội, %s thoát xuống đối mặt!", "Offside trap broken! %s (%s) dropped behind the line, %s is through on goal!", [def_p.short, teams[1 - p.team].short, p.short])
			else:
				msg = I18n.tf("Phá bẫy việt vị hoàn hảo! %s bứt tốc đúng nhịp hàng thủ %s, thoát xuống đối mặt!", "Timed to perfection! %s beats the %s offside trap and is clean through!", [p.short, teams[1 - p.team].short])
			_ev("trap_broken", p.team, msg, p)
	ball.flair_tag = ""
	ball.flair_sig = false
	ball.flair_metric = ""
	if Cfg.SETPIECE_PRO and from_mate and not p.is_gk and prev_calib_kind == "edge_volley":
		var gdist_ev := p.pos.distance_to(goal_pos(p.team))
		var press_ev := pressure(p)
		if gdist_ev < 26.0 and press_ev < 0.55 and rng.randf() < 0.65:
			p.face = (goal_pos(p.team) - p.pos).normalized()
			p.have_t = 0.0
			p.carry_tag = ""
			kick_shot(p, "volley", -1.0, "rising" if p.e("kpw") >= 85.0 else "")
			_fx("text", "EDGE VOLLEY!", p.pos, p.team)
			_ev("setpiece", p.team, I18n.tf("%s tung cú vô-lê tuyến 2 sau quả phạt góc!", "%s fires a first-time edge volley from the corner!", [p.short]), p)
			dbgc("sp_edge_volley")
			return
	if Cfg.TRUE_ONETOUCH and from_mate and not p.is_gk and p.flair.is_empty() and prev_ball_z < 0.45 and ["pass", "through", "cross"].has(prev_ball_kind):
		var gp := goal_pos(p.team)
		var gdist := p.pos.distance_to(gp)
		var p_press := pressure(p)
		var is_cutback := prev_calib_kind == "cutback"
		if gdist < 18.5:
			var xg_ft := shot_xg(p, p.pos, p_press)
			var facing := (gp - p.pos).normalized().dot(p.face)
			var ft_elig := (is_cutback and xg_ft >= 0.075 and facing > -0.35) or (xg_ft >= 0.13 and facing > -0.15 and (p.turned or p.tv("ft_shot") > 0.0) and (p.tv("ft_shot") > 0.0 or p.e("fin") >= 80.0))
			if ft_elig:
				var ft_pr := (0.70 if is_cutback else 0.32) + (0.26 if p.tv("ft_shot") > 0.0 else 0.0) + clampf((p.e("fin") - 78.0) * 0.012, -0.08, 0.15) - p_press * 0.20
				if rng.randf() < clampf(ft_pr, 0.0, 0.90):
					p.face = (gp - p.pos).normalized()
					p.have_t = 0.0
					p.carry_tag = ""
					_trait_fx(p, "firstTimeShot", p.tv("ft_shot") > 0.0)
					dbgc("ft_ground_shot")
					if is_cutback:
						dbgc("cutback_shot")
					kick_shot(p, "shot", xg_ft)
					return
		var free_break := breakaway_open(p)
		var open_box := gdist <= 16.5 and p_press < 0.25 and shot_xg(p, p.pos, p_press) >= 0.08
		# Dành nhịp ra chân cho người nhận thay vì ép trả tường khi bị áp sát.
		if gameplay_v2 and gdist <= 18.5 and Carrier.finish_window(self, p, gdist, shot_xg(p, p.pos, p_press)):
			open_box = true
			dbgc("finish_receive")
		if free_break:
			p.turned = true
			p.decide_cd = minf(p.decide_cd, 0.05)
		elif open_box:
			p.decide_cd = minf(p.decide_cd, 0.08)
		if not free_break and not open_box and ["pass", "through"].has(prev_ball_kind):
			var want_wall := Cfg.COMBOS and p.wall_for != "" and time - p.wall_t < 2.2
			var want_third := Cfg.COMBOS and p.third_for != "" and time - p.third_t < 2.6
			var want_quick := quick and (p.tv("one_touch") > 0.0 or (p.e("lpa") >= 82.0 and ((teams[p.team] as MTeam).has_adv("tiki_taka") or rng.randf() < 0.45)))
			if want_wall or want_third or want_quick:
				if Carrier.decide(self, p, false, false, false, true):
					return
	if not p.flair.is_empty() and bool(p.flair.get("controlled", false)):
		p.decide_cd = maxf(p.decide_cd, float(p.flair["duration"]))
		Flair.owned_ball(self, p)

func _resolve_pass(receiver: MPlayer) -> void:
	if not ball_pass_open or ball.kicker == null:
		return
	ball_pass_open = false
	var k := ball.kicker
	var T: MTeam = teams[k.team]
	var kind := ball.pass_kind
	var ok := receiver != null and receiver.team == k.team and receiver != k
	if ball.est_p >= 0.0:
		var ck := ball.calib_kind if ball.calib_kind != "" else kind
		var c: Array = calib.get(ck, [0, 0.0, 0])
		c[0] = int(c[0]) + 1
		c[1] = float(c[1]) + ball.est_p
		c[2] = int(c[2]) + (1 if ok else 0)
		calib[ck] = c
		ball.est_p = -1.0
	if ok and pass_press and nearest_opp_dist(receiver.team, receiver.pos) > 4.5 			and (tf(k.team, receiver.pos).x - pass_from_x > 6.0 or k.pos.distance_to(receiver.pos) > 18.0):
		_fx("text", I18n.fx("played_out_press"), k.pos, k.team)
		_press_escape(k, "pass")
	pass_press = false
	if ok:
		k.st["pas_ok"] += 1
		T.stats["pas_ok"] += 1
		if kind == "lofted" or (kind == "gk" and ball.calib_kind.begins_with("gk_")):
			T.stats["long_ok"] += 1
		elif kind == "through":
			T.stats["through_ok"] += 1
			if k.tv("through") > 0.0 and tf(k.team, receiver.pos).x > 70.0:
				_trait_fx(k, "throughPassing", true)
		elif kind == "cross":
			T.stats["cross_ok"] += 1
		elif kind == "throw":
			T.stats["throws_ok"] += 1
		assist_cand[k.team] = [k, receiver, time]
	elif receiver != null and receiver.team != k.team:
		receiver.st["int"] += 1
		teams[receiver.team].stats["int"] += 1
		if receiver.tv("intercept") > 0.0:
			_trait_fx(receiver, "interception", true)
		Ego.on_intercept(self, receiver)
		assist_cand[k.team] = null

func _aerial(cands: Array) -> void:
	var best: MPlayer = null
	var bs := -INF
	for c in cands:
		var q: MPlayer = c[1]
		if bool(c[2]):
			continue
		var h := float(q.d.get("h", 180))
		var sc := q.e("hea") * 0.3 + q.e("jmp") * 0.35 + q.e("phy") * 0.2 + (h - 180.0) * 0.7 + q.tv("aerial") + rng.randf() * 16.0 - float(c[0]) * 6.0
		if has_bluelock:
			sc += Ego.aerial_bonus(self, q)
		# Hậu vệ trong vòng cấm nhà đứng đúng chỗ, nhìn thẳng hướng bóng → thắng không chiến từ tạt nhiều hơn (thực tế ~60–70%)
		if Cfg.SETPIECE_REAL and in_box(q.team, q.pos) and ball.kicker != null and ball.kicker.team != q.team:
			sc += 0.0 if time - sp_t < 3.0 else 7.0   # phạt góc / đá phạt: người tấn công có bài chạy chỗ tập sẵn (87% quả bị hậu vệ chạm trước khi còn +4)
		if Cfg.SETPIECE_PRO and time - sp_t < 3.0 and sp_corner_play == "train_5m50" and ball.kicker != null and q.team == ball.kicker.team:
			sc += 2.5
		if sc > bs:
			bs = sc
			best = q
	if best == null:
		return
	# Tình huống cố định: tranh chấp trong vòng cấm hay phạm lỗi — người tấn công đẩy người / hậu vệ ôm người (phạt đền)
	if Cfg.TACTICAL_FOUL and time - sp_t < 3.0 and ball.kicker != null:
		var atk_t := ball.kicker.team
		var rival: MPlayer = null
		for c2 in cands:
			var q2: MPlayer = c2[1]
			if q2 != best and q2.team != best.team and not q2.is_gk and q2.pos.distance_to(best.pos) < 1.6:
				rival = q2
				break
		if rival != null and in_box(1 - atk_t, best.pos):
			var att: MPlayer = best if best.team == atk_t else rival
			var dfn: MPlayer = rival if best.team == atk_t else best
			var r2 := rng.randf()
			if r2 < 0.07:
				dbgc("sp_foul_att")
				_resolve_pass(null)
				_foul(att, dfn)
				return
			elif r2 < 0.09:
				dbgc("sp_foul_def")
				_resolve_pass(null)
				_foul(dfn, att)
				return
	if Flair.try_finish(self, best):
		return
	if Flair.can_chest(self, best):
		_control(best)
		return
	best.st["aer"] += 1
	var T: MTeam = teams[best.team]
	var ft := tf(best.team, best.pos)
	var came_from := ball.kicker
	var is_far_kd := Cfg.SETPIECE_PRO and ball.calib_kind == "far_knockdown"
	if ball.kicker != null and best.team == ball.kicker.team and ball.offside.has(best):
		_offside(best)
		return
	if Cfg.VAR_CHECK and came_from != null and best.team == came_from.team and not ball.var_offside.is_empty() and ball.var_offside.get("att") == best:
		var_phase_offside = ball.var_offside.duplicate()
		var_phase_offside["recv_t"] = time
		var_phase_offside["recv_pos"] = best.pos
	_resolve_pass(best)
	ball.last_touch = best
	if ft.x > Cfg.L - Cfg.BOX_D - 1.0 and absf(ft.y) < Cfg.BOX_HALF + 1.0:
		if is_far_kd and absf(ft.y) > 3.8:
			var kd_mate: MPlayer = null
			var kd_b := 1e9
			for q: MPlayer in T.on_pitch():
				if q == best or q.is_gk:
					continue
				var ft_q := tf(best.team, q.pos)
				if ft_q.x > 93.5 and absf(ft_q.y) < 4.5:
					var dq := q.pos.distance_to(best.pos)
					if dq < kd_b:
						kd_b = dq
						kd_mate = q
			if kd_mate != null and rng.randf() < 0.68:
				kick_ground(best, kd_mate.pos + kd_mate.vel * 0.25, 11.5, "pass", kd_mate)
				ball.z = 1.4
				ball.vz = 0.8
				ball.calib_kind = "cutback"
				ball.path_dirty = true
				_fx("text", I18n.fx("far_knockdown"), best.pos, best.team)
				_ev("setpiece", best.team, I18n.tf("%s đánh đầu trả ngược từ cột xa cho %s!", "%s nods a far-post knockdown back for %s!", [best.short, kd_mate.short]), best)
				dbgc("sp_far_knockdown")
				return
		kick_shot(best, "header")
	elif ft.x < 40.0:
		# Phá bóng bằng đầu
		var away := wf(best.team, minf(ft.x + rng.randf_range(16, 26), 70.0), clampf(ft.y * 1.4 + rng.randf_range(-10, 10), -30, 30))
		var ok := rng.randf() < 0.85 + best.tv("clear_air")
		if not ok:
			away = best.pos + Vector2.RIGHT.rotated(rng.randf() * TAU) * 8.0
		# Trong vòng cấm nhà: chạm sượt ra sau vạch cuối → phạt góc
		if Cfg.SETPIECE_REAL and ft.x < Cfg.BOX_D and rng.randf() < 0.35:
			# Sượt đầu: bóng thấp bay ngắn chéo ra phía cột cờ góc
			var sy := signf(ft.y) if absf(ft.y) > 1.0 else (1.0 if rng.randf() < 0.5 else -1.0)
			kick_lofted(best, wf(best.team, -3.0, sy * clampf(absf(ft.y) + 9.0, 20.0, 33.0)), 0.55, "clear", null)
			dbgc("corner_src_header")
		else:
			kick_lofted(best, away, 0.9, "clear", null)
		if best.tv("clear_air") > 0.0:
			_trait_fx(best, "acrobaticClear", true)
	else:
		# Đánh đầu chuyền / chuyền tiếp cho đồng đội phía trước
		var tgt: MPlayer = null
		var bd := 1e9
		for q: MPlayer in T.on_pitch():
			if q == best or q.is_gk:
				continue
			var dq := q.pos.distance_to(best.pos)
			var fq := tf(q.team, q.pos).x
			# Không đánh đầu trả lại người vừa đưa bóng tới (trước đây 2 người đứng sát đánh đầu qua lại vô hạn)
			if q == came_from:
				continue
			if dq < 22.0 and dq > 4.0 and fq > ft.x - 4.0 and dq < bd:
				bd = dq
				tgt = q
		if tgt != null:
			kick_ground(best, tgt.pos + tgt.vel * 0.5, 11.0, "pass", tgt)
			# Đánh đầu hơi chúc xuống: người nhận gần thường đỡ bằng ngực/chân, ít thành pha không chiến mới
			ball.vz = 1.6
			ball.z = 1.6
			ball.path_dirty = true
		else:
			_deflect(best, 0.5)

# ─── Thủ môn ──────────────────────────────────────────────────────────────────

# Thủ môn chơi chân phải quyết định trước bước khống chế và trước nhịp chờ AI.
const SWEEP_PRESS := 5.0

func try_sweep_clear(gk: MPlayer) -> bool:
	if not gameplay_v2 or not gk.is_gk or gk.gk_hands or ball.z >= Cfg.HEAD_Z_MIN:
		return false
	if nearest_opp_dist(gk.team, gk.pos) > SWEEP_PRESS:
		return false
	if ball.owner != gk:
		_take_possession(gk)
		if ball.owner != gk:
			return true # Ví dụ đã có còi việt vị.
	# Chọn hành lang thoáng nhất trong những mét đầu, ưu tiên phá chéo ra biên.
	var f := tf(gk.team, gk.pos)
	var target := Vector2.ZERO
	var best := -INF
	for y: float in [-35.0, 35.0, -17.0, 17.0]:
		var aim := wf(gk.team, f.x + 38.0, y)
		var end := ball.pos + ball.pos.direction_to(aim) * 6.0
		var space := 6.0
		for q: MPlayer in teams[1 - gk.team].on_pitch():
			space = minf(space, _point_line_dist(q.pos, ball.pos, end))
		var score := space + absf(y) * 0.015 - absf(y - f.y) * 0.005
		if score > best:
			best = score
			target = aim
	gk.face = ball.pos.direction_to(target)
	gk.target = gk.pos
	gk.carry_tag = ""
	dbgc("sweep_clear")
	_ev("gk", gk.team, I18n.tf("%s phá bóng ngay khi bị áp sát!", "%s clears first time under pressure!", [gk.short]), gk)
	kick_lofted(gk, target, 2.25, "clear", null, 3.0, 0.06, 0.0, 0.0, false)
	return true

func _gk_touch(gk: MPlayer, dist: float) -> bool:
	if ball.kicker != null and ball.kicker.team == gk.team and ball.kind != "shot" and ball.kind != "loose":
		# Đồng đội chuyền về: bắt bằng chân như cầu thủ thường (không dùng tay)
		_control(gk)
		return true
	var spd := ball.vel.length()
	if ball.kind == "shot" or ball.kind == "header":
		var reach := gk_reach(gk)
		var r := clampf(dist / reach, 0.0, 1.0)
		var ps := 0.985 - r * r * 0.68 - maxf(0.0, spd - 16.0) * 0.02 * r + (gk.e("gre") - 75.0) * 0.005
		ps += gk.ps_val("line_gk") * 0.03
		# Sút cận thành: thủ môn không kịp phản xạ
		var tfl := ball.shot_dist / maxf(spd, 1.0)
		ps -= maxf(0.0, 0.56 - tfl) * 0.95 * (0.4 + 0.6 * r)
		if ball.z > 2.0:
			ps -= 0.08
		# Đánh đầu khó đọc (chúc xuống nảy đất, đổi hướng muộn, TM vừa lao ra đón tạt đứng sai chỗ) — trước TM cứu ~93% cú đầu trúng đích
		if Cfg.SETPIECE_REAL and ball.kind == "header":
			ps -= 0.4
		# Cú cứa lòng / trivela đổi hướng muộn: thủ môn đang vươn người rất khó cản
		if ball.curl_tag == "curl" or ball.curl_tag == "trivela":
			ps -= 0.12 * (0.4 + r)
		var sh := ball.kicker
		if sh != null:
			if (ball.flight_style == "rising" if BallStyles.enabled(self) else sh.tv("rising") > 0.0) and ball.z > 1.6:
				ps -= 0.06
			if (ball.flight_style == "knuckle" if BallStyles.enabled(self) else sh.tv("knuckle") > 0.0 and ball.freekick):
				ps -= 0.07
		# Đã di chuyển kịp và bóng còn trong tầm: phản xạ tốt giúp chặn
		# bằng thân người. Vẫn khó cứu khi bóng sát đầu ngón tay hoặc sút quá gần.
		if gameplay_version >= 3 and ball.kind == "shot" and not ball.freekick:
			var set_time := smoothstep(0.14, 0.42, tfl)
			var reflex := clampf((gk.e("gre") - 65.0) / 30.0, 0.0, 1.0)
			ps += (1.0 - clampf(ps, 0.0, 1.0)) * (0.43 + 0.22 * reflex) * set_time * (1.0 - 0.35 * r)
		var spm := Specials.gk_mod(self, gk)
		ps += spm.x
		dbgc("xoay_tmcham_" + (ball.curl_tag if ball.curl_tag != "" else "thuong"))
		if rng.randf() < ps:
			dbgc("sk_%s_TM cứu" % ball.kind)
			dbgc("xoay_cuu_" + (ball.curl_tag if ball.curl_tag != "" else "thuong"))
			_shot_on_target(true)
			gk.st["saves"] += 1
			teams[gk.team].stats["saves"] += 1
			# Bắt dính hay đẩy ra: bóng càng mạnh, càng phải vươn người, càng phải đẩy (Bắt bóng TM quyết định)
			var pc := 0.32 + gk.e("gca") * 0.006 - maxf(0.0, spd - 12.0) * 0.016 - r * 0.28 + spm.y
			Specials.on_save(self, gk, r)
			if ball.kind == "header":
				pc += 0.15
			var shooter_n: String = ball.kicker.short if ball.kicker != null else "?"
			if rng.randf() < pc:
				teams[gk.team].stats["gk_catch"] += 1
				_ev("save", gk.team, I18n.tf("%s bắt dính cú dứt điểm của %s!", "%s catches %s's shot cleanly!", [gk.short, shooter_n]), gk)
				_fx("text", I18n.fx("gk_catch"), gk.pos, gk.team)
				_gk_catch(gk)
				gk.gk_anim = "catch"
				gk.gk_anim_t = time
			else:
				teams[gk.team].stats["gk_parry"] += 1
				_ev("save", gk.team, I18n.tf("%s bay người đẩy cú sút của %s ra ngoài!", "%s flies to parry %s's shot wide!", [gk.short, shooter_n]) if spd > 22.0 else I18n.tf("%s đẩy bóng cứu thua!", "%s parries the shot to safety!", [gk.short]), gk)
				var gc := own_goal(gk.team)
				ball.pos.x = clampf(ball.pos.x, 0.35, Cfg.L - 0.35)
				var side := signf(ball.pos.y - gc.y)
				if side == 0.0:
					side = 1.0 if rng.randf() < 0.5 else -1.0
				# Cú sút càng mạnh, bóng bật ra càng xa (thường ra biên ngang → phạt góc)
				var out := Vector2((ball.pos - gc).normalized().x * 0.6, side).normalized()
				# Cứu càng khó (vươn người xa) càng hay đẩy bóng qua vạch cuối → phạt góc (tránh đẩy lọt qua khung thành)
				if Cfg.SETPIECE_REAL and rng.randf() < 0.45 + 0.35 * r:
					var behind := (gc - wf(gk.team, 20.0, 0.0)).normalized()
					out = (behind * 0.60 + Vector2(0.0, side) * 0.80).normalized()
					if absf(out.x) > 0.05 and signf(out.x) == signf(gc.x - ball.pos.x):
						var t_line := absf(gc.x - ball.pos.x) / absf(out.x)
						var y_line := ball.pos.y + out.y * t_line
						if absf(y_line - Cfg.CY) < Cfg.GOAL_HALF + 0.7:
							var fwd_out := (wf(gk.team, 20.0, 0.0) - gc).normalized()
							out = (fwd_out * 0.35 + Vector2(0.0, side) * 0.93).normalized()
						else:
							dbgc("corner_src_parry")
					else:
						dbgc("corner_src_parry")
				ball.vel = out * clampf(spd * rng.randf_range(0.25, 0.45), 5.0, 13.0)
				ball.vz = rng.randf_range(1.0, 4.5)
				ball.spin = 0.0
				ball.reset_aero()
				ball.kind = "loose"
				ball.last_touch = gk
				ball.path_dirty = true
				gk.kick_cd = 0.5
				gk.gk_anim = "parry"
				gk.gk_anim_t = time
				_fx("text", I18n.fx("gk_parry"), gk.pos, gk.team)
			return true
		gk.kick_cd = 0.5
		if ball.special == "" and ["chip", "knuckle", "dipping"].has(ball.flight_style):
			gk.flair = {"kind": "gk_fooled", "style": ball.flight_style, "start": time, "duration": 0.95, "dir": gk.dive_dir if gk.dive_dir.length() > 0.1 else (ball.pos - gk.pos).normalized()}
		Specials.on_beaten(self, gk)
		return false
	# Bóng bổng / chọc khe / bóng lỏng trong vòng cấm
	var crowd := 0
	for q: MPlayer in teams[1 - gk.team].on_pitch():
		if q.pos.distance_to(gk.pos) < 3.0:
			crowd += 1
	var high := ball.z > 1.5
	var was := ball.kind
	var contested := gameplay_v2 and gk.pos.distance_to(own_goal(gk.team)) >= 5.0 and nearest_opp_dist(gk.team, gk.pos) <= SWEEP_PRESS
	# Bóng thấp ở tầm chân thì phá. Nếu phải với tay, đẩy bóng ra xa thay vì mạo hiểm bắt dính.
	if not high and (not contested or dist <= Cfg.CONTROL_R):
		if contested and try_sweep_clear(gk):
			return true
		var pcl := 0.94 + (gk.e("gca") - 75.0) * 0.003 - crowd * 0.1
		if rng.randf() < pcl:
			_resolve_pass(gk)
			teams[gk.team].stats["gk_claim"] += 1
			if was == "through" or was == "pass" or was == "lofted":
				_ev("gk", gk.team, I18n.tf("%s lao ra ôm gọn đường chuyền.", "%s rushes out to gather the pass.", [gk.short]), gk)
			_gk_catch(gk)
			gk.gk_anim = "claim"
			gk.gk_anim_t = time
		else:
			teams[gk.team].stats["gk_fumble"] += 1
			_ev("gk", gk.team, I18n.tf("%s ôm bóng không dính, bóng bật ra!", "%s fumbles the catch and spills it!", [gk.short]), gk)
			_deflect(gk, 0.35)
			gk.kick_cd = 0.6
		return true
	# Bóng bổng: đông người chen → đấm; thoáng → bắt dính
	var pch := 0.88 + (gk.e("gca") - 75.0) * 0.004 - crowd * 0.2 - (0.1 if spd > 15.0 else 0.0)
	if not contested and rng.randf() < pch:
		_resolve_pass(gk)
		teams[gk.team].stats["gk_claim"] += 1
		_ev("gk", gk.team, I18n.tf("%s bay lên bắt gọn quả bóng bổng.", "%s rises high to claim the high ball.", [gk.short]), gk)
		_fx("text", I18n.fx("gk_claim"), gk.pos, gk.team)
		_gk_catch(gk)
		gk.gk_anim = "claim"
		gk.gk_anim_t = time
	else:
		if high:
			teams[gk.team].stats["gk_punch"] += 1
			_ev("gk", gk.team, I18n.tf("%s đấm bóng giải nguy!", "%s punches the danger clear!", [gk.short]), gk)
			_fx("text", I18n.fx("gk_punch"), gk.pos, gk.team)
		else:
			teams[gk.team].stats["gk_parry"] += 1
			_ev("gk", gk.team, I18n.tf("%s rướn người đẩy bóng giải nguy!", "%s reaches out to palm the ball clear!", [gk.short]), gk)
			_fx("text", I18n.fx("gk_parry"), gk.pos, gk.team)
		_resolve_pass(null)
		var away := (ball.pos - own_goal(gk.team)).normalized()
		if contested:
			var side := 1.0 if gk.pos.y >= Cfg.CY else -1.0
			away = Vector2(teams[gk.team].dir * 0.6, side).normalized()
			dbgc("sweep_punch" if high else "sweep_parry")
		ball.vel = away.rotated(rng.randf_range(-0.3, 0.3) if contested else rng.randf_range(-0.7, 0.7)) * rng.randf_range(12.0, 17.0)
		ball.vz = rng.randf_range(3.0, 6.0)
		ball.spin = 0.0
		ball.reset_aero()
		ball.kind = "loose"
		ball.last_touch = gk
		ball.path_dirty = true
		gk.kick_cd = 0.6
		gk.gk_anim = "punch" if high else "parry"
		gk.gk_anim_t = time
	return true

## Tầm với thủ môn: lao người cần thời gian mới vươn hết tầm.
func gk_reach(p: MPlayer) -> float:
	var k := 0.45
	if p.dive_t > 0.0:
		if gameplay_version >= 3 and ball.kind == "shot" and not ball.freekick:
			# Xuất phát từ tầm tay đứng sẵn, không co tay lại lúc bắt đầu bay.
			k = lerpf(k, 1.0, clampf((time - p.dive_start) / 0.23, 0.0, 1.0))
		else:
			k = clampf((time - p.dive_start) / 0.3, 0.3, 1.0)
	return Cfg.GK_REACH_BASE + p.e("gra") * Cfg.GK_DIVE_K * k + Specials.gk_reach_bonus(p)

func _gk_catch(gk: MPlayer) -> void:
	_take_possession(gk)
	ball.pos = Vector2(clampf(ball.pos.x, 0.4, Cfg.L - 0.4), clampf(ball.pos.y, 0.4, Cfg.W - 0.4))
	gk.gk_hands = true
	gk.decide_cd = 1.2 + rng.randf() * 0.8
	Brain.roll_buildup(self, teams[gk.team])
	Specials.on_gk_catch(self, gk)
	_ev_shot_end()

func _shot_on_target(saved: bool) -> void:
	if ball.kicker == null or ball.shot_xg < 0.0:
		return
	var k := ball.kicker
	k.st["sh_on"] += 1
	teams[k.team].stats["sh_on"] += 1
	if saved:
		Ego.on_shot_on_target(self, k)
	ball.shot_xg = -1.0

func _ev_shot_end() -> void:
	ball.shot_xg = -1.0

# ─── Biên / khung thành ───────────────────────────────────────────────────────

func _check_out() -> void:
	var b := ball.pos
	var lt := ball.last_touch
	var lteam := lt.team if lt != null else 0
	if b.x < 0.0 or b.x > Cfg.L:
		var defend := 0 if (b.x < 0.0) == (teams[0].dir == 1) else 1
		var gy := absf(b.y - Cfg.CY)
		# Cột dọc / xà ngang
		if gy > Cfg.GOAL_HALF - 0.12 and gy < Cfg.GOAL_HALF + 0.2 and ball.z < Cfg.GOAL_H:
			_woodwork()
			return
		if gy < Cfg.GOAL_HALF and ball.z > Cfg.GOAL_H - 0.1 and ball.z < Cfg.GOAL_H + 0.18:
			_woodwork()
			return
		if gy < Cfg.GOAL_HALF and ball.z < Cfg.GOAL_H:
			_goal(1 - defend)
			return
		if ball.kind == "shot" or ball.kind == "header":
			dbgc("sk_%s_chệch" % ball.kind)
			dbgc("xoay_chech_" + (ball.curl_tag if ball.curl_tag != "" else "thuong"))
			_ev("miss", 1 - defend, I18n.tf("%s dứt điểm chệch khung thành.", "%s shoots wide of the target.", [ball.kicker.short if ball.kicker else "?"]), ball.kicker)
		_resolve_pass(null)
		if lteam == defend:
			# Đặt bóng trong cung phạt góc (0.9 m vào trong sân) — đặt đúng trên vạch thì cú đá xoáy (bay chếch ra rồi cuộn vào)
			# vừa nhích ra đã bị xử bóng ra ngoài → phát bóng lên ngay (~25% quả phạt góc của Barca bị như vậy)
			_set_restart("corner", 1 - defend, Vector2(clampf(b.x, 0.9, Cfg.L - 0.9), 0.9 if b.y < Cfg.CY else Cfg.W - 0.9))
		else:
			var yl := (b.y - Cfg.CY) * float(teams[defend].dir)
			_set_restart("goalkick", defend, wf(defend, 5.5, 5.0 if yl > 0.0 else -5.0))
		return
	if b.y < 0.0 or b.y > Cfg.W:
		_resolve_pass(null)
		var tt := 1 - lteam
		_set_restart("throw", tt, Vector2(clampf(b.x, 1.0, Cfg.L - 1.0), 0.0 if b.y < 0.0 else Cfg.W))

func _woodwork() -> void:
	var sh := ball.kicker
	var is_sig := ball.flair_sig or ball.flair_tag != "" or ball.curl_tag != "" or ball.special != ""
	_shot_on_target(false)
	if sh != null and (ball.kind == "shot" or ball.kind == "header"):
		_ev("post", sh.team, I18n.tf("DỘI KHUNG GỖ! Cú dứt điểm của %s", "OFF THE WOODWORK! Effort from %s", [sh.short]), sh)
		_fx("text", I18n.fx("woodwork"), ball.pos, sh.team)
	fx.append({"kind": "post_hit", "pos": ball.pos, "sig": is_sig, "team": sh.team if sh != null else -1, "life": 0.75, "age": 0.0})
	ball.reset_aero()
	ball.vel = Vector2(-ball.vel.x * 0.55, ball.vel.y * 0.7 + rng.randf_range(-3, 3))
	ball.vz = -absf(ball.vz) * 0.4 if ball.z > 2.0 else ball.vz * 0.5
	ball.pos.x = clampf(ball.pos.x, 0.05, Cfg.L - 0.05)
	ball.spin *= -0.3
	ball.kind = "loose"
	ball.path_dirty = true

func _goal(t: int) -> void:
	var sc := ball.last_touch
	# Cú sút bị thủ môn/hậu vệ chạm rồi vẫn vào lưới → bàn của người sút
	if sc != null and sc.team != t and ball.kicker != null and ball.kicker.team == t and time - ball.kick_time < 2.5:
		sc = ball.kicker
	var own := sc != null and sc.team != t
	var ap: MPlayer = null
	if sc != null and not own:
		var ac = assist_cand[t]
		if ac != null and ac is Array and (ac[1] as MPlayer) == sc and time - float(ac[2]) < 14.0 and (ac[0] as MPlayer) != sc:
			ap = ac[0]
	var is_sig := ball.flair_sig or ball.flair_tag != "" or ball.curl_tag != "" or ball.special != ""
	var ctx := {
		"sc": sc,
		"own": own,
		"ap": ap,
		"ball_kind": ball.kind,
		"curl_tag": ball.curl_tag,
		"freekick": ball.freekick,
		"special": ball.special,
		"shot_dist": ball.shot_dist,
		"shot_xg": ball.shot_xg,
		"kicker": ball.kicker,
		"ball_pos": ball.pos,
		"ball_vel": ball.vel,
		"is_sig": is_sig
	}
	if Cfg.VAR_CHECK and var_count < Cfg.VAR_MAX_PER_MATCH and not var_phase_offside.is_empty() \
			and int(var_phase_offside.get("team", -1)) == t and time - float(var_phase_offside.get("recv_t", -99.0)) <= 9.0:
		var vo := var_phase_offside
		var_phase_offside = {}
		var is_off := bool(vo.get("is_offside", false))
		var should_var := is_off or (rng.randf() < (0.55 if absf(float(vo.get("diff", 0.0))) <= 0.35 else 0.30))
		if should_var:
			fx.append({"kind": "net_ripple", "side": 0 if ball.pos.x < Cfg.L * 0.5 else 1, "y": clampf(ball.pos.y, Cfg.CY - Cfg.GOAL_HALF, Cfg.CY + Cfg.GOAL_HALF), "vel": ball.vel, "sig": is_sig, "team": t, "life": 1.2, "age": 0.0})
			ball.vel *= 0.2
			ball.vz = 0.0
			ball.owner = null
			assist_cand = [null, null]
			_set_restart("kickoff", 1 - t, Vector2(Cfg.L * 0.5, Cfg.CY), Cfg.DEAD_GOAL)
			_start_var_review("offside", {"vo": vo, "ctx": ctx, "team": t})
			return
	_commit_goal(t, ctx, false)

func _commit_goal(t: int, ctx: Dictionary, from_var: bool) -> void:
	var T: MTeam = teams[t]
	T.score += 1
	var bkind := String(ctx.get("ball_kind", ""))
	var kicker_p: MPlayer = ctx.get("kicker")
	if bkind == "shot" or bkind == "header":
		dbgc("sk_%s_vào" % bkind)
	if bkind == "header" and kicker_p != null:
		dbgc("hd_g_" + ("sk" if kicker_p.tv("header") > 0.0 else "no"))
	var sc: MPlayer = ctx.get("sc")
	var own := bool(ctx.get("own", false))
	var txt := ""
	if sc == null:
		txt = I18n.tf("⚽ VÀO! %s ghi bàn", "⚽ GOAL! %s score", [T.name])
	elif own:
		txt = I18n.tf("⚽ PHẢN LƯỚI NHÀ! %s đưa bóng vào lưới nhà", "⚽ OWN GOAL! %s puts it into his own net", [sc.short])
	else:
		sc.st["g"] += 1
		_shot_on_target(false)
		txt = I18n.tf("⚽ VÀO! %s (%s)", "⚽ GOAL! %s (%s)", [sc.short, T.short])
		var ap: MPlayer = ctx.get("ap")
		if ap != null:
			ap.st["a"] += 1
			txt += I18n.tf(" — kiến tạo: %s", " — assist: %s", [ap.short])
		Ego.on_goal(self, sc, ap)
		var sdist := float(ctx.get("shot_dist", 0.0))
		if sdist > 22.0 and sc.tv("long_shot") > 0.0:
			_trait_fx(sc, "longRangeShooting", true)
		elif bkind == "header" and sc.tv("header") > 0.0:
			_trait_fx(sc, "heading", true)
	var ctag := String(ctx.get("curl_tag", ""))
	var fk_b := bool(ctx.get("freekick", false))
	var sp_s := String(ctx.get("special", ""))
	dbgc("xoay_goal_" + ("dapphat" if fk_b else (ctag if ctag != "" else "thuong")) + ("" if bkind == "shot" or bkind == "header" else "_" + bkind))
	if sp_s != "":
		dbgc("spg_" + sp_s)
	var bpos: Vector2 = ctx.get("ball_pos", ball.pos)
	var bvel: Vector2 = ctx.get("ball_vel", ball.vel)
	var sxg := float(ctx.get("shot_xg", 0.0))
	var sdist2 := float(ctx.get("shot_dist", 0.0))
	_ev("goal", t, txt, sc)
	events[events.size() - 1]["dbg"] = "kind=%s dist=%.1f xg=%.2f kicker=%s lt=%s" % [bkind, sdist2, sxg, kicker_p.short if kicker_p else "-", sc.short if sc else "-"]
	_fx("banner", I18n.fx("goal_banner", [teams[0].short, teams[0].score, teams[1].score, teams[1].short]), bpos, t)
	if not from_var:
		var is_sig := bool(ctx.get("is_sig", false))
		fx.append({"kind": "net_ripple", "side": 0 if bpos.x < Cfg.L * 0.5 else 1, "y": clampf(bpos.y, Cfg.CY - Cfg.GOAL_HALF, Cfg.CY + Cfg.GOAL_HALF), "vel": bvel, "sig": is_sig, "team": t, "life": 1.2, "age": 0.0})
		ball.vel *= 0.2
		ball.vz = 0.0
		ball.owner = null
		assist_cand = [null, null]
		_set_restart("kickoff", 1 - t, Vector2(Cfg.L * 0.5, Cfg.CY), Cfg.DEAD_GOAL)

func _check_trap_broken_pass(k: MPlayer, target_p: MPlayer, kind: String) -> Dictionary:
	if not Cfg.OFFSIDE_TRAP_ACTIVE or target_p == null or target_p.is_gk:
		return {}
	if not ["through", "lob", "pass", "cross"].has(kind):
		return {}
	var D: MTeam = teams[1 - k.team]
	if not D.has_adv("offside_trap") and time > D.trap_until + 0.35:
		return {}
	var att_f := tf(k.team, target_p.pos).x
	var dst_f := tf(k.team, ball.target).x
	if att_f < 52.0 or dst_f <= att_f + 2.0:
		return {}
	var backs: Array = []
	for q: MPlayer in D.on_pitch():
		if q.is_gk:
			continue
		backs.append([tf(k.team, q.pos).x, q])
	if backs.size() < 2:
		return {}
	backs.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var deep_arr: Array = backs[0]
	var second_arr: Array = backs[1]
	var deep_f := float(deep_arr[0])
	var deep_p: MPlayer = deep_arr[1]
	var second_f := float(second_arr[0])
	var lagger: MPlayer = null
	if D.trap_lagger != null and D.trap_lagger.on and time <= D.trap_lag_until + 0.35:
		lagger = D.trap_lagger
	elif deep_f - second_f >= 1.3 and (time <= D.trap_until + 0.45 or deep_p.shape_tag == "Bước trễ!" or deep_p.e("daw") < 78.0 or deep_p.tired() > 0.35):
		lagger = deep_p
	if lagger != null:
		var lag_f := tf(k.team, lagger.pos).x
		var trap_line_f := second_f if lagger == deep_p else deep_f
		if att_f >= trap_line_f - 0.5 and att_f <= lag_f + 0.15 and dst_f > lag_f + 1.0:
			var lw := wf(k.team, trap_line_f, Cfg.CY).x
			var lagw := wf(k.team, lag_f, Cfg.CY).x
			return {"has_lag": true, "lagger": lagger, "ref_def": lagger, "att": target_p, "line_fx": trap_line_f, "line_wx": lw, "lag_wx": lagw, "att_wx": target_p.pos.x}
	var line_f := offside_line_f(k.team)
	if att_f >= line_f - 2.2 and att_f <= line_f + 0.15 and dst_f > line_f + 3.5 and (target_p.e("oaw") >= 80.0 or target_p.mode == MPlayer.RUN or target_p.run_t > 0.0):
		var ref_def: MPlayer = deep_p
		var lwx := wf(k.team, line_f, Cfg.CY).x
		return {"has_lag": false, "lagger": null, "ref_def": ref_def, "att": target_p, "line_fx": line_f, "line_wx": lwx, "lag_wx": lwx, "att_wx": target_p.pos.x}
	return {}

func _offside(p: MPlayer) -> void:
	teams[p.team].stats["offsides"] += 1
	_ev("offside", p.team, I18n.tf("Việt vị! %s đã đứng sai vị trí.", "Offside! %s was caught offside.", [p.short]), p)
	_fx("text", I18n.fx("offside"), p.pos, p.team)
	_resolve_pass(null)
	ball_pass_open = false
	dbgc("offside_fk")
	_set_restart("freekick", 1 - p.team, p.pos, Cfg.DEAD_FREEKICK, true, true)

# ─── Tranh chấp ───────────────────────────────────────────────────────────────

## Mức độ kiềm chế của cầu thủ đã nhận 1 thẻ vàng (0.0 = chưa thẻ / tắt; 0.35..1.0 = càng thông minh ít máu lửa càng giữ chân).
func yellow_caution(p: MPlayer) -> float:
	return Duels.yellow_caution(p)

func _duels(dt: float) -> void:
	Duels.duels(self, dt)

func _slide_skill(o: MPlayer) -> float:
	return Duels.slide_skill(o)

func _slide_ok(o: MPlayer, c: MPlayer) -> bool:
	return Duels.slide_ok(self, o, c)

func _slide(o: MPlayer, c: MPlayer) -> void:
	Duels.slide(self, o, c)

func goal_open(t: int) -> bool:
	return Duels.goal_open(self, t)

func _slide_block(q: MPlayer) -> bool:
	return Duels.slide_block(self, q)

func _slide_mate(o: MPlayer, at: Vector2) -> MPlayer:
	return Duels.slide_mate(self, o, at)

func _appeal(c: MPlayer) -> void:
	Duels.appeal(self, c)

func _tackle(o: MPlayer, c: MPlayer, slide: bool) -> void:
	Duels.tackle(self, o, c, slide)

func _pressed_by(c: MPlayer, o: MPlayer = null) -> bool:
	return Duels.pressed_by(self, c, o)

func _press_escape(p: MPlayer, kind: String) -> void:
	Duels.press_escape(self, p, kind)

func _gk_smother(gk: MPlayer, c: MPlayer) -> void:
	Duels.gk_smother(self, gk, c)

func _cynical_ok(o: MPlayer, c: MPlayer) -> bool:
	return Duels.cynical_ok(self, o, c)

func _foul(o: MPlayer, c: MPlayer, cynical := false, reckless := false) -> void:
	Duels.foul(self, o, c, cynical, reckless)

func _foul_restart(t: int, pos: Vector2) -> void:
	Duels.foul_restart(self, t, pos)

func _advantage_ok(o: MPlayer, c: MPlayer) -> bool:
	return Duels.advantage_ok(self, o, c)

func _check_advantage() -> void:
	Duels.check_advantage(self)

func _send_off(p: MPlayer) -> void:
	Duels.send_off(self, p)

func _start_var_review(kind: String, payload: Dictionary) -> void:
	VarSystem.start_review(self, kind, payload)

func _step_var_review(dt: float) -> void:
	VarSystem.step_review(self, dt)

func _resolve_var_verdict() -> void:
	VarSystem.resolve_verdict(self)

# ─── Thể lực / đồng hồ ────────────────────────────────────────────────────────

func _stamina(dt: float) -> void:
	var gm := dt * 45.0 / Cfg.HALF_SECONDS
	for p: MPlayer in on:
		var eff := p.vel.length() / maxf(1.0, p.vmax)
		var k := 1.35 - p.e("sta") * 0.0065
		if p.is_gk:
			k *= 0.35
		var drain := Cfg.STA_BASE + Cfg.STA_SPRINT * eff * eff
		if Cfg.PRESS_COST and p.mode == MPlayer.PRESS:
			drain += Cfg.STA_PRESS + (Cfg.STA_GEGEN if teams[p.team].gegen_active(time) else 0.0)
		p.stamina = maxf(0.0, p.stamina - drain * k * gm)

func _clock_step(dt: float) -> void:
	if phase == PLAY or phase == DEAD:
		clock += dt * 2700.0 / Cfg.HALF_SECONDS
	var m := minute()
	if m != last_minute:
		last_minute = m
		_on_minute(m)
	var end_sec: float = (45.0 + float(added[0])) * 60.0 if half == 1 else (90.0 + float(added[1])) * 60.0
	var dead_can_end := phase == DEAD and String(restart.get("kind", "")) != "penalty"
	var play_can_end := phase == PLAY and ((ball.owner != null and not in_att_box(ball.owner.team, ball.pos)) or (ball.owner == null and not ["shot", "header", "volley", "bicycle"].has(ball.kind)))
	if clock >= end_sec and var_review.is_empty() and (dead_can_end or play_can_end):
		if half == 1:
			_half_time()
		else:
			_full_time()

func _on_minute(m: int) -> void:
	Commentary.pulse(self, m)
	var spirit: Array = []
	# Trợ lý nhắc thay người cho đội người chơi tự chỉ đạo (không bật trợ lý tự thay)
	for T: MTeam in teams:
		if T.human and not T.auto_subs:
			for p: MPlayer in T.on_pitch():
				if not p.is_gk and p.stamina < 35.0 and not p.st.has("tired_warned"):
					p.st["tired_warned"] = true
					_ev("tired", T.idx, I18n.tf("🥵 Trợ lý: %s đã đuối sức (thể lực %d) — chạy chậm, dễ mất bóng. Nên thay người.", "🥵 Assistant: %s is exhausted (stamina %d) — slower and error-prone. Consider a sub.", [p.short, int(p.stamina)]), p)
	for T: MTeam in teams:
		var trailing: bool = T.score < teams[1 - T.idx].score
		for p: MPlayer in T.on_pitch():
			p.st["min"] += 1.0
			var nw := p.refresh_traits(trailing, float(m))
			for tid in nw:
				# Trait điều kiện bật hàng loạt (vd cả đội bị dẫn): chỉ hiện 1 huy hiệu / đội, còn lại ghi vào bình luận
				if tid == "fightingSpirit":
					if spirit.is_empty():
						_trait_fx(p, tid, true)
					spirit.append(p.short)
				else:
					_trait_fx(p, tid, true)
				if tid == "superSub":
					_ev("trait", p.team, I18n.tf("%s bùng nổ trong vai siêu dự bị!", "%s explodes off the bench as a super-sub!", [p.short]), p)
			if not nw.is_empty():
				p.refresh()
		if not spirit.is_empty():
			_ev("trait", T.idx, I18n.tf("%s bị dẫn — Fighting Spirit bừng lên: %s", "%s trailing — Fighting Spirit kicks in: %s", [T.short, ", ".join(spirit)]))
			spirit.clear()
		if T.auto_subs or T.auto_tactics:
			Manager.think(self, T, m)
	if half == 1 and m == 45 and added[0] > 0 and fx_once("added1"):
		_ev("info", -1, I18n.tf("Bù giờ hiệp 1: %d phút", "1st half added time: %d min", [added[0]]))
	if half == 2 and m == 90 and fx_once("added2"):
		# Trọng tài bù thêm thời gian bị câu giờ (làm tròn phút, tối đa 3 phút)
		var wsec := 0.0
		for T: MTeam in teams:
			wsec += T.waste_sec * 2700.0 / Cfg.HALF_SECONDS
		var wmin := roundi(wsec / 60.0)
		added[1] += mini(3, wmin)
		var wextra := "" if wmin == 0 else I18n.tf(" (có %d phút vì câu giờ)", " (incl. %d min for time-wasting)", [mini(3, wmin)])
		_ev("info", -1, I18n.tf("Bù giờ hiệp 2: %d phút", "2nd half added time: %d min", [added[1]]) + wextra)

var _once := {}
func fx_once(k: String) -> bool:
	if _once.has(k):
		return false
	_once[k] = true
	return true

func _half_time() -> void:
	phase = HALFTIME
	pause_request = "halftime"
	sub_exits.clear()
	var_phase_offside = {}
	var_review = {}
	ball.var_offside = {}
	_ev("info", -1, I18n.tf("Hết hiệp 1: %s %d - %d %s", "Half-time: %s %d - %d %s", [teams[0].short, teams[0].score, teams[1].score, teams[1].short]))
	for T: MTeam in teams:
		T.trap_until = -99.0
		T.trap_lagger = null
		for p: MPlayer in T.squad:
			if p.on:
				p.stamina = minf(100.0, p.stamina + Cfg.STA_HALFTIME)
				p.refresh()

## UI gọi để đá hiệp 2.
func start_second_half() -> void:
	if replay:
		_replay_due()
	half = 2
	clock = 45.0 * 60.0
	last_minute = 45
	for T: MTeam in teams:
		T.dir = -T.dir
		if T.auto_tactics:
			Manager.halftime(self, T)
		_apply_subs(T)
	_rebuild_on()
	_kickoff_setup(1, true)
	_ev("info", -1, I18n.t("Bắt đầu hiệp 2", "Second half kicks off"))

func _full_time() -> void:
	phase = FULLTIME
	pause_request = "fulltime"
	sub_exits.clear()
	var_phase_offside = {}
	var_review = {}
	ball.var_offside = {}
	_ev("info", -1, I18n.tf("Hết giờ: %s %d - %d %s", "Full-time: %s %d - %d %s", [teams[0].short, teams[0].score, teams[1].score, teams[1].short]))
	for T: MTeam in teams:
		T.trap_until = -99.0
		T.trap_lagger = null
		for p: MPlayer in T.squad:
			if p.used:
				Ratings.finalize(self, p)

# ─── Pha trận: đoạt / mất bóng ────────────────────────────────────────────────

func _on_regain(t: int, p: MPlayer) -> void:
	var T: MTeam = teams[t]
	T.regain_t = time
	Ego.on_regain(self, T)
	var S: Dictionary = T.style()
	var f := tf(t, p.pos).x
	var kind := String(S["counter"])
	# Đếm đối thủ còn ở giữa bóng và khung thành đối thủ
	var behind := 0
	for q: MPlayer in teams[1 - t].on_pitch():
		if not q.is_gk and tf(t, q.pos).x > f:
			behind += 1
	var start := ""
	if kind == "quick" and f > 18.0 and f < 92.0 and behind <= 8:
		start = "quick"
	elif kind == "long" and f < 62.0 and behind <= 8:
		start = "long"
	elif behind <= 4 and f > 30.0 and f < 80.0:
		start = "quick"
	if start != "" and not p.gk_hands:
		T.counter_until = time + (7.5 if start == "quick" else 6.5)
		T.counter_kind = start
		T.stats["counters"] += 1
		var counter_key := "counter_%d" % t
		if time - float(commentary_counts.get(counter_key, -99.0)) >= 12.0:
			commentary_counts[counter_key] = time
			_ev("counter", t, Commentary.pick(self, "counter", ["%s wins the ball and sparks a counter!", "%s breaks into open space — counter-attack on.", "%s immediately accelerates on the break."] if I18n.is_en() else ["%s đoạt bóng và chuyển sang phản công!", "%s có khoảng trống sau khi giành bóng — cơ hội phản công.", "%s lập tức đẩy nhịp tấn công sau khi lấy lại bóng."], [T.short]), p)
		if time - T.last_banner_t > 6.0:
			T.last_banner_t = time
			if start == "quick":
				_fx("banner", I18n.fx("counter_quick", [T.short]), p.pos, t)
			else:
				_fx("banner", I18n.fx("counter_long", [T.short]), p.pos, t)
	else:
		T.counter_until = -99.0

func _on_lost(t: int) -> void:
	var T: MTeam = teams[t]
	T.lost_t = time
	T.counter_until = -99.0
	if int(var_phase_offside.get("team", -1)) == t:
		var_phase_offside = {}
	if T.has_adv("gegenpress") or (String(T.tac["style"]) == "possession" and float(T.tac["press"]) >= 7.0):
		T.gegen_until = time + 4.0
		if T.has_adv("gegenpress") and time - T.last_banner_t > 8.0 and tf(t, ball.pos).x > 45.0:
			T.last_banner_t = time
			_fx("banner", "🔥 GEGENPRESS — %s" % T.short, ball.pos, t)

# ─── Đá bóng (vật lý cú chạm) ─────────────────────────────────────────────────

func _release(p: MPlayer, kind: String, intended: MPlayer) -> void:
	PlayerID.clear(p)
	ball.reset_aero()
	ball.owner = null
	ball.kicker = p
	ball.last_touch = p
	ball.kind = kind
	ball.intended = intended
	ball.kick_time = time
	ball.flair_tag = ""
	ball.flair_sig = false
	ball.flair_metric = ""
	ball.hist.clear()
	ball.path_dirty = true
	ball.freekick = false
	p.kick_cd = 0.35
	p.gk_hands = false
	p.hold_t = 0.0
	ball.est_p = -1.0
	ball.calib_kind = ""
	ball.trap_broken = {}
	ball.var_offside = {}
	ball.special = ""
	ball.dip = 0.0
	ball.pass_kind = kind
	pass_press = ["pass", "through", "lofted"].has(kind) and _pressed_by(p)
	pass_from_x = tf(p.team, p.pos).x
	# Phản ứng: đối thủ phải xoay người, đồng đội chờ một nhịp
	var bdir := ball.vel.normalized()
	for q: MPlayer in on:
		if q == p:
			continue
		if q.team != p.team:
			q.wait = q.react * 0.6 + (0.22 if q.face.dot(bdir) < -0.2 else 0.0)
			if PASS_KINDS.has(kind):
				q.wait += p.tv("nolook")
		elif q == intended:
			q.wait = 0.05
		else:
			q.wait = 0.12
	if kind == "throw":
		teams[p.team].stats["throws"] += 1
		# Đối thủ đứng gần chỗ ném phải phản ứng chậm hơn (bóng ném qua đầu)
		for q: MPlayer in on:
			if q.team != p.team and q.pos.distance_to(ball.pos) < 3.5:
				q.wait += 0.25
	if intended != null and (kind == "pass" or kind == "lofted" or (kind == "through" and Specials.golden_pair(p, intended))):
		Brain.on_pass(self, p, intended, kind)
	if intended != null and intended.run_t > 0.0 and intended.run_kind != "" and time >= intended.run_go_t:
		dbgc("combo_%s_pass" % intended.run_kind)
	if PASS_KINDS.has(kind):
		ball_pass_open = true
		var rk := String(restart.get("kind", ""))
		var no_offside := kind == "throw" or rk == "throw" or rk == "goalkick" or rk == "corner"
		ball.offside = [] if no_offside else offside_players(p)
		if Cfg.OFFSIDE_TRAP_ACTIVE and not no_offside and intended != null and not ball.offside.has(intended):
			ball.trap_broken = _check_trap_broken_pass(p, intended, kind)
		if Cfg.VAR_CHECK and var_count < Cfg.VAR_MAX_PER_MATCH and not no_offside and intended != null and not intended.is_gk and ["through", "lofted", "pass", "cross"].has(kind):
			var vline_f := offside_line_f(p.team)
			var vatt_f := tf(p.team, intended.pos).x
			var vdiff := vatt_f - vline_f
			if vatt_f > 54.0 and tf(p.team, ball.target).x > vline_f - 1.0 and absf(vdiff) <= Cfg.VAR_OFFSIDE_MARGIN:
				var is_off := vdiff > 0.15
				var def_p := _second_last_defender(p.team)
				if is_off and ball.offside.has(intended):
					ball.offside.erase(intended)
				ball.var_offside = {
					"att": intended,
					"def_p": def_p,
					"line_wx": wf(p.team, vline_f, Cfg.CY).x,
					"att_wx": intended.pos.x,
					"def_pos": def_p.pos if def_p != null else wf(p.team, vline_f, Cfg.CY),
					"att_pos": intended.pos,
					"pass_pos": p.pos,
					"offside_pos": intended.pos,
					"is_offside": is_off,
					"diff": vdiff,
					"team": p.team,
					"t": time
				}
		p.st["pas"] += 1
		var T: MTeam = teams[p.team]
		T.stats["pas"] += 1
		if kind == "lofted" or (kind == "gk" and ball.z > 0.05):
			T.stats["long"] += 1
		elif kind == "through":
			T.stats["through"] += 1
		elif kind == "cross":
			T.stats["cross"] += 1
		if intended != null:
			intended.mode = MPlayer.RECEIVE
			intended.recv_point = ball.target
			intended.recv_eta = time + 0.5
			intended.recv_hurry = true
	else:
		ball_pass_open = false
		ball.offside = []
	# Hậu vệ đứng trước người tạt (≤ 2.2 m, đúng hướng tạt) chặn được đường tạt → bóng bật ra (hay ra ngoài → phạt góc / ném biên)
	if Cfg.SETPIECE_REAL and kind == "cross":
		for q: MPlayer in teams[1 - p.team].on_pitch():
			var relc := q.pos - ball.pos
			var dqc := relc.length()
			if dqc < 3.0 and relc.dot(bdir) > 0.2 * dqc and not q.is_gk:
				if rng.randf() < 0.5 - dqc * 0.1 + q.tv("block"):
					_deflect(q, 0.55)
					q.st["blk"] += 1
					_fx("text", I18n.fx("blocked"), q.pos, q.team)
					dbgc("cross_block")
				break
	# Tín hiệu pressing: chuyền về phía sau cho đồng đội ở phần sân nhà
	if Cfg.PRESS_TRIG and intended != null and intended.team == p.team and (kind == "pass" or kind == "lofted") and not intended.is_gk:
		var qf_ := tf(p.team, intended.pos).x
		if qf_ < tf(p.team, p.pos).x - 6.0 and qf_ < 50.0:
			press_trigger(1 - p.team, intended, "back")
	# Thủ môn ra ngoài vòng cấm phá / chuyền khi bị đứng chắn sát trước mặt → có thể bị chặn, bóng bật ra
	if Cfg.GK_OUT_PRESS and p.is_gk and not in_box(p.team, p.pos) and kind != "shot":
		for q: MPlayer in teams[1 - p.team].on_pitch():
			var rel := q.pos - ball.pos
			var dq := rel.length()
			if dq < 1.8 and rel.dot(bdir) > 0.3 * dq:
				if rng.randf() < clampf(0.6 - dq * 0.25, 0.1, 0.5):
					_deflect(q, 0.45)
					_fx("text", I18n.fx("charged_down"), q.pos, q.team)
					_ev("block", q.team, I18n.tf("%s chặn cú phá bóng của thủ môn %s!", "%s charges down goalkeeper %s's clearance!", [q.short, p.short]), q)
					dbgc("gk_chargedown")
				break

## Đội t "nhảy" pressing vào cầu thủ tgt (tín hiệu: chuyền về / quay lưng / sát biên). Pressing < 4 không nhảy; khối thấp chỉ nhảy
## khi tgt trong tầm vạch bắt đầu pressing + 25 m.
func press_trigger(t: int, tgt: MPlayer, kind: String) -> void:
	var D: MTeam = teams[t]
	if int(D.tac["press"]) < 4 or tf(t, tgt.pos).x > Brain._engage(D) + 25.0:
		return
	if time < D.trig_until and D.trig_on == tgt:
		return
	D.trig_until = time + 2.5
	D.trig_kind = kind
	D.trig_on = tgt
	dbgc("trig_" + kind)

## Đội t đang câu giờ: dẫn bàn + (HLV máy ở tâm thế giữ tỉ số / tử thủ, hoặc từ phút 80).
func wasting(t: int) -> bool:
	if not Cfg.TIME_WASTE:
		return false
	var T: MTeam = teams[t]
	if T.score <= teams[1 - t].score:
		return false
	return (T.auto_tactics and T.mentality <= -2) or (half == 2 and minute() >= 80)

## Điểm xuất phát cú chạm: vị trí thật của quả bóng nếu bóng đang trong tầm chân.
func _kick_origin(p: MPlayer) -> Vector2:
	if ball.owner == p or ball.pos.distance_to(p.pos) < 2.6:
		return ball.pos
	return p.pos + p.face * 0.5

func kick_ground(p: MPlayer, tgt: Vector2, v0: float, kind: String, intended: MPlayer, err_deg := 0.0, sp := 0.0) -> void:
	var origin_face := p.face
	var org := _kick_origin(p)
	var base_v0 := v0
	var wants_banana := false
	var use_b2 := BallStyles.enabled(self)
	if use_b2:
		var motion := BallStyles.ground(self, p, org.distance_to(tgt), v0, sp, kind)
		wants_banana = motion.y != sp or motion.x != v0
		v0 = motion.x
		sp = motion.y
	err_deg *= 1.0 + Cfg.TIRED_ERR * p.tired() * (2.0 if Cfg.TIRED_TECH else 1.0)
	var dv := tgt - org
	var d := dv.length()
	var straight_dir := dv.normalized() if d >= 0.1 else p.face
	var dirv := straight_dir
	if sp != 0.0 and d >= 0.1 and kind != "clear":
		for scale: float in [1.0, 0.5, 0.25, 0.0]:
			if scale == 0.0:
				sp = 0.0
				v0 = base_v0
				dirv = straight_dir
				wants_banana = false
				break
			var sp_try := sp * scale
			var v_try := v0 if scale == 1.0 else base_v0
			var dir_try := BallStyles.bend_dir(org, tgt, v_try, 0.0, 0.0, sp_try, 6.0) if use_b2 else MBall.bend_dir(org, tgt, v_try, 0.0, 0.0, sp_try, 6.0)
			if MBall.path_in_bounds(org, 0.0, dir_try * v_try, 0.0, sp_try, maxf(0.5, d * 0.92), 6.0, 0.45):
				sp = sp_try
				v0 = v_try
				dirv = dir_try
				if scale < 1.0:
					wants_banana = false
				break
	var ang_err := deg_to_rad(rng.randfn(0.0, err_deg)) if err_deg > 0.0 else 0.0
	var sp_final := sp * (1.0 + rng.randfn(0.0, 0.1)) if sp != 0.0 else 0.0
	var dir_final := dirv.rotated(ang_err)
	if kind != "clear" and d >= 0.1 and tgt.x > 0.5 and tgt.x < Cfg.L - 0.5 and tgt.y > 0.5 and tgt.y < Cfg.W - 0.5:
		var reach_g := maxf(0.5, d * 0.92)
		if not MBall.path_in_bounds(org, 0.0, dir_final * v0, 0.0, sp_final, reach_g, 6.0, 0.05):
			if MBall.path_in_bounds(org, 0.0, dirv.rotated(-ang_err) * v0, 0.0, sp, reach_g, 6.0, 0.05):
				dir_final = dirv.rotated(-ang_err)
				sp_final = sp
			elif MBall.path_in_bounds(org, 0.0, dirv * v0, 0.0, sp, reach_g, 6.0, 0.05):
				dir_final = dirv
				sp_final = sp
			else:
				dir_final = straight_dir
				sp_final = 0.0
				sp = 0.0
				v0 = base_v0
				wants_banana = false
	ball.pos = org
	ball.z = 0.0
	ball.vel = dir_final * v0
	ball.vz = 0.0
	ball.spin = sp_final
	ball.curl_tag = ""
	ball.target = tgt
	_release(p, kind, intended)
	Flair.pass_touch(self, p, tgt, kind, origin_face)
	BallStyles.ground_label(self, p, kind, wants_banana)

## Bóng bổng: bay tới `tgt` sau `flight` giây, chạm đất (hoặc ở độ cao z_end).
func kick_lofted(p: MPlayer, tgt: Vector2, flight: float, kind: String, intended: MPlayer, err_deg := 0.0, dist_err := 0.0, z_end := 0.0, sp := 0.0, allow_curve := true) -> void:
	err_deg *= 1.0 + Cfg.TIRED_ERR * p.tired() * (2.0 if Cfg.TIRED_TECH else 1.0)
	dist_err *= 1.0 + Cfg.TIRED_ERR * p.tired() * (2.0 if Cfg.TIRED_TECH else 1.0)
	var org := _kick_origin(p)
	var dv := tgt - org
	var d := dv.length()
	var straight_dir := dv.normalized() if d > 0.1 else p.face
	var dirv := straight_dir
	var dd := d * (1.0 + (rng.randfn(0.0, dist_err) if dist_err > 0.0 else 0.0))
	var T := maxf(flight, 0.3)
	var use_b2 := BallStyles.enabled(self)
	var wants_banana := false
	var spin_scale := 1.0
	if allow_curve:
		if Flair.enabled(self):
			sp = Flair.air_spin(p, d, T, sp, kind)
		if use_b2 and ["lofted", "cross"].has(kind) and BallStyles.banana_eligible(p, d):
			sp = BallStyles.air(self, p, d, T, sp, kind)
			wants_banana = absf(sp) > 0.02
	else:
		sp = 0.0
	var lv := MBall.solve_launch(maxf(dd, 0.5), T, 0.1, z_end)
	if sp != 0.0 and d > 0.1 and kind != "clear":
		var aim_pt := org + straight_dir * dd
		var reach_l := maxf(0.5, dd * 0.92)
		for scale: float in [1.0, 0.5, 0.25, 0.0]:
			if scale == 0.0:
				sp = 0.0
				dirv = straight_dir
				wants_banana = false
				spin_scale = 0.0
				break
			var sp_try := sp * scale
			var dir_try := BallStyles.bend_dir(org, aim_pt, lv.x, lv.y, 0.1, sp_try, T + 0.3) if use_b2 else MBall.bend_dir(org, aim_pt, lv.x, lv.y, 0.1, sp_try, T + 0.3)
			if MBall.path_in_bounds(org, 0.1, dir_try * lv.x, lv.y, sp_try, reach_l, T + 0.15, 0.45):
				sp = sp_try
				dirv = dir_try
				spin_scale = scale
				if scale < 1.0:
					wants_banana = false
				break
	var ang_err := deg_to_rad(rng.randfn(0.0, err_deg)) if err_deg > 0.0 else 0.0
	var sp_final := sp * (1.0 + rng.randfn(0.0, 0.1)) if sp != 0.0 else 0.0
	var dir_final := dirv.rotated(ang_err)
	if kind != "clear" and d > 0.1 and tgt.x > 0.5 and tgt.x < Cfg.L - 0.5 and tgt.y > 0.5 and tgt.y < Cfg.W - 0.5:
		var reach_g := maxf(0.5, minf(d, dd) * 0.95)
		if not MBall.path_in_bounds(org, 0.1, dir_final * lv.x, lv.y, sp_final, reach_g, T, 0.05):
			if MBall.path_in_bounds(org, 0.1, dirv.rotated(-ang_err) * lv.x, lv.y, sp, reach_g, T, 0.05):
				dir_final = dirv.rotated(-ang_err)
				sp_final = sp
			elif MBall.path_in_bounds(org, 0.1, dirv * lv.x, lv.y, sp, reach_g, T, 0.05):
				dir_final = dirv
				sp_final = sp
			else:
				dir_final = straight_dir
				sp_final = 0.0
				sp = 0.0
				wants_banana = false
				spin_scale = 0.0
	ball.pos = org
	ball.z = 0.1
	ball.vel = dir_final * lv.x
	ball.vz = lv.y
	ball.spin = sp_final
	ball.curl_tag = ""
	ball.target = tgt
	_release(p, kind, intended)
	Flair.air_label(self, p, kind, sp_final if spin_scale >= 0.5 else 0.0, T, wants_banana)

func kick_shot(p: MPlayer, kind := "shot", xg := -1.0, forced_style := "") -> void:
	var t := p.team
	var gp := goal_pos(t)
	var org := _kick_origin(p)
	var dist := org.distance_to(gp)
	var opp_gk: MPlayer = teams[1 - t].gk()
	var press := pressure(p)
	var fin := p.e("fin")
	# Chọn góc: phía xa thủ môn
	var gk_y := opp_gk.pos.y if opp_gk != null else Cfg.CY
	var margin := 1.0 - fin / 100.0 * 0.62
	var side := 1.0 if gk_y < Cfg.CY else -1.0
	if absf(gk_y - Cfg.CY) < 0.4:
		side = 1.0 if rng.randf() < 0.5 else -1.0
	var aim := Vector2(gp.x, Cfg.CY + side * (Cfg.GOAL_HALF - margin))
	# Gần khung thành ít sút bổng hơn (bổng dễ vọt xà); Rising Shot vẫn thích bổng
	var was_chip := false
	var high := rng.randf() < ((0.2 if Cfg.CLEAN_1V1 and dist < 14.0 else 0.35) + (0.35 if p.tv("rising") > 0.0 else 0.0))
	var aim_z := 1.85 if high else 0.35
	var spd := 16.0 + p.e("kpw") * 0.165 + p.tv("power_shot")
	var err := Cfg.SHOT_ERR_BASE + (100.0 - fin) * Cfg.SHOT_ERR_FIN + dist * Cfg.SHOT_ERR_DIST + maxf(0.0, dist - 16.0) * 0.2 + press * Cfg.SHOT_ERR_PRESS
	if kind == "header":
		spd = 11.0 + p.e("hea") * 0.06
		if Cfg.SETPIECE_REAL:
			spd = 13.0 + p.e("hea") * 0.075   # đánh đầu ~19 m/s (cũ ~16 → TM luôn kịp, thành bàn chỉ bằng nửa xG)
		spd += p.tv("header") * 10.0          # kỹ năng Heading: đánh đầu mạnh hơn +2.5 m/s (ngoài chính xác hơn)
		dbgc("hd_n_" + ("sk" if p.tv("header") > 0.0 else "no"))
		err = (3.0 + (100.0 - p.e("hea")) * 0.1 + dist * 0.12) * (1.0 - p.tv("header")) * (1.0 - p.tv("acro") * 0.5)
		aim_z = 0.5 if rng.randf() < 0.6 else 1.7
	elif kind == "penalty":
		spd = 22.0 + p.e("kpw") * 0.08
		err = (2.6 + (100.0 - p.e("fin")) * 0.04) * (1.0 - p.tv("pen"))
		margin = 0.7
		aim = Vector2(gp.x, Cfg.CY + side * (Cfg.GOAL_HALF - margin))
	elif kind == "freekick":
		spd = 21.0 + p.e("kpw") * 0.06
		err = (2.4 + (100.0 - p.e("spk")) * 0.07 + dist * 0.05) * (1.0 - p.tv("curl") * 0.3)
		aim_z = 1.9
	else:
		if dist > 20.0:
			err *= 1.0 - p.tv("long_shot")
		if p.have_t < 0.35:
			err *= 1.15 - p.tv("ft_shot")
		if dist < 12.0:
			spd *= 0.94
		# Chân không thuận
		if rng.randf() < 0.3:
			var wf_pen := (1.32 - float(p.d.get("wfa", 1)) * 0.09) - 1.0
			err *= 1.0 + maxf(0.0, wf_pen) * Ego.weak_foot_scale(p)
		var ft := tf(t, p.pos)
		if absf(ft.y) > 10.0 and p.tv("curl") > 0.0:
			err *= 1.0 - p.tv("curl")
		# Bấm bóng khi thủ môn lao ra
		var chip_clean := opp_gk != null and p.tv("chip") > 0.0 and kind == "shot" and press < 0.40 and dist < 17.5 \
			and opp_gk.pos.distance_to(p.pos) < 7.6 and opp_gk.pos.distance_to(own_goal(1 - t)) > 3.8 \
			and clean_through(p)
		if chip_clean and (on.size() <= 4 or (time >= flair_sig_cd_until and rng.randf() < 0.65)):
			err *= 0.7
			aim_z = 1.6
			spd *= 0.7
			was_chip = true
			_trait_fx(p, "chipShotControl", true)
		# Đối mặt thủ môn, không ai làm phiền: có thời gian chọn góc — người dứt điểm giỏi bình tĩnh hơn hẳn
		if Cfg.CLEAN_1V1 and dist < 18.0 and press < 0.2 and clean_through(p):
			var calm_error := 0.77 if gameplay_version >= 3 and kind == "shot" else 0.6
			err *= lerpf(1.0, calm_error, clampf((fin - 70.0) / 25.0, 0.0, 1.0))
			dbgc("sut_1v1")
		# Khó đặt trụ khi đang chạy nhanh hoặc vặn người sút. Giữ nguyên
		# cách chọn sút, độ chính xác vẫn phụ thuộc kỹ thuật và hướng chạy.
		if gameplay_version >= 3 and kind == "shot" and not was_chip:
			var running := smoothstep(1.5, 6.5, p.vel.length())
			var turn := 1.0 - clampf(p.face.dot(org.direction_to(gp)), 0.0, 1.0)
			err *= 1.0 + 0.32 * running + 0.22 * turn
	# Đuối sức: dứt điểm kém chính xác hơn
	err *= 1.0 + Cfg.TIRED_ERR * 0.75 * p.tired() * (2.0 if Cfg.TIRED_TECH else 1.0)
	# Sút cứa lòng (finesse): nhắm ra ngoài cột xa rồi xoáy vào trong — phụ thuộc chỉ số Độ xoáy + trait
	var shot_style := forced_style if BallStyles.enabled(self) and ["knuckle", "rising", "dipping", "trivela"].has(forced_style) else ""
	if shot_style == "" and not was_chip:
		shot_style = BallStyles.choose(self, p, kind, dist, press)
	if was_chip and BallStyles.enabled(self):
		shot_style = "chip"
	var sp := 0.0
	var ctag := ""
	if kind == "freekick" and shot_style == "trivela":
		var natural_t := -1.0 if String(p.d.get("foot", "R")) == "R" else 1.0
		var ssign_t := -natural_t
		var bulge_t := clampf(dist * 0.09, 1.2, 2.4) * (0.7 + p.e("cur") / 300.0)
		sp = ssign_t * MBall.spin_for_bulge(bulge_t, dist, spd * 0.85)
		ctag = "trivela"
		aim_z = 1.95
		err *= 0.82
	if kind == "shot" and shot_style == "" and dist > 13.0 and dist < 26.0:
		var cur := p.e("cur")
		var pref := clampf((cur - 62.0) / 30.0, 0.0, 1.0) * 0.45 + p.tv("curl") * 1.0 + PlayerID.shot_curl_bonus(self, p, dist)
		if Cfg.FORCE_CURL != 0:
			pref = 1.0 if Cfg.FORCE_CURL > 0 else 0.0
		if rng.randf() < pref:
			var travel := (aim - org).normalized()
			var bend := Vector2(0.0, -side)
			var ssign := signf(travel.rotated(PI * 0.5).dot(bend))
			var natural := -1.0 if String(p.d.get("foot", "R")) == "R" else 1.0
			var tri := ssign != natural
			if not tri or p.tv("curl") > 0.0 or cur >= 85.0:
				spd *= 0.86
				var bulge := clampf(dist * 0.075, 0.8, 2.2) * (0.6 + cur / 250.0)
				sp = ssign * MBall.spin_for_bulge(bulge, dist, spd * 0.85)
				ctag = "trivela" if tri else "curl"
				# Mục tiêu demo: cú cứa lòng / trivela vào ~18–24% (đẹp mắt, hiếm mà đáng xem)
				# Cứa lòng vẫn chính xác hơn, nhưng xoáy không triệt tiêu sai số khi đang chạy.
				var curl_error := (0.74 if tri else 0.66) - cur / 300.0
				err *= lerpf(curl_error, 1.0, 0.48) if gameplay_version >= 3 else curl_error
	# Chọn góc theo độ chính xác của mình (cú sút thường, không cứa lòng): sai số ngang lớn → nhắm vào trong hơn,
	# trước đây ai cũng nhắm sát cột (cách 0.4–0.9 m) với sai số ±1 m → hơn 1/3 cú sút 1-1 đi chệch khung
	if Cfg.CLEAN_1V1 and kind == "shot" and ctag == "":
		var sig := dist * tan(deg_to_rad(err))
		margin = clampf(0.25 + sig * 0.55, margin, Cfg.GOAL_HALF - 1.0)
		aim = Vector2(gp.x, Cfg.CY + side * (Cfg.GOAL_HALF - margin))
		if dist < 14.0 and aim_z > 1.0 and p.tv("rising") <= 0.0:
			aim_z = 1.55
	if kind == "volley" or kind == "bicycle":
		err *= (1.5 if kind == "bicycle" else 1.2) * (1.0 - p.tv("acro"))
		spd *= 0.95 if kind == "bicycle" else 1.0
	# Tuyệt chiêu đổi cú sút
	var sx := {"spd": spd, "err": err, "aim_z": aim_z, "sp": sp, "dip": 0.0, "knuckle": 0.0, "lift": 0.0, "id": ""}
	Specials.shot(self, p, kind, dist, sx)
	var sp_kn := float(sx.get("knuckle", 0.0))
	var sp_lift := float(sx.get("lift", 0.0))
	var sp_phase := BallStyles.shot_phase(self, p) if (sp_kn > 0.0 or sp_lift > 0.0) else 0.0
	if String(sx["id"]) != "":
		spd = float(sx["spd"])
		err = float(sx["err"])
		aim_z = float(sx["aim_z"])
		sp = float(sx["sp"])
		ctag = ""
	if String(sx["id"]) != "":
		shot_style = ""
	if shot_style == "" and BallStyles.enabled(self) and ctag != "":
		shot_style = "trivela" if ctag == "trivela" else "finesse"
	var plan := BallStyles.shot_plan(shot_style, spd, err, aim_z)
	if ["knuckle", "rising", "dipping"].has(shot_style):
		spd = float(plan["speed"])
		err = float(plan["error"])
		aim_z = float(plan["height"])
		sx["dip"] = plan["dip"]
		sp = 0.0
		ctag = ""
	var height_error := rng.randfn(0.0, deg_to_rad(err) * dist * 0.9)
	if ["knuckle", "rising", "dipping"].has(shot_style):
		height_error *= 0.35 # Giữ nét đường bóng đặc trưng; sai số ngang vẫn theo kỹ thuật/áp lực.
	aim_z += height_error
	aim_z = clampf(aim_z, 0.1, 5.0)
	var z0 := ball.z if ["header", "volley", "bicycle"].has(kind) else 0.15
	var vz0 := MBall.solve_vz(spd, org.distance_to(aim), z0, aim_z) if float(sx["dip"]) <= 0.0 \
		else MBall.solve_vz_dip(spd, org.distance_to(aim), z0, aim_z, float(sx["dip"]))
	if ["knuckle", "rising"].has(shot_style):
		vz0 = MBall.solve_vz_motion(spd, org.distance_to(aim), z0, aim_z, float(sx["dip"]), float(plan["knuckle"]), float(plan["lift"]), BallStyles.shot_phase(self, p))
	elif sp_kn > 0.0 or sp_lift > 0.0:
		vz0 = MBall.solve_vz_motion(spd, org.distance_to(aim), z0, aim_z, float(sx["dip"]), sp_kn, sp_lift, sp_phase)
	var dirv := (aim - org).normalized()
	if sp != 0.0:
		dirv = BallStyles.bend_dir(org, aim, spd, vz0, z0, sp, 2.5) if BallStyles.enabled(self) else MBall.bend_dir(org, aim, spd, vz0, z0, sp, 2.5)
	dirv = dirv.rotated(deg_to_rad(rng.randfn(0.0, err)))
	ball.pos = org
	ball.z = z0
	ball.vel = dirv * spd
	ball.vz = vz0
	ball.spin = sp * (1.0 + rng.randfn(0.0, 0.12)) if sp != 0.0 else 0.0
	ball.curl_tag = ctag
	dbgc("xoay_sut_" + (ctag if ctag != "" else "thuong"))
	if ctag == "trivela":
		if not BallStyles.enabled(self):
			_fx("text", "TRIVELA!", p.pos, p.team)
		_trait_fx(p, "outsideCurler", p.tv("curl") > 0.0)
	elif ctag == "curl":
		if not BallStyles.enabled(self):
			_fx("text", "FINESSE SHOT", p.pos, p.team)
	ball.target = aim
	ball.shot_xg = xg if xg >= 0.0 else shot_xg(p, p.pos, press)
	# Cú sút trong 6 s sau một phối hợp hoàn thành (đo hiệu quả phối hợp)
	if not combo_last.is_empty() and (kind == "shot" or kind == "header") and int(combo_last[0]) == t and time - float(combo_last[1]) < 6.0:
		dbgc("combo_shot_%s" % String(combo_last[2]))
		dbgc("combo_xg_%s" % String(combo_last[2]), int(ball.shot_xg * 1000.0))
		combo_last = []
	ball.shot_dist = dist
	shotlog.append([t, dist, ball.shot_xg, p.have_t, press, kind, p.st["drb"]])
	var Tm: MTeam = teams[t]
	Tm.stats["sh"] += 1
	Tm.stats["xg"] += ball.shot_xg
	p.st["sh"] += 1
	# Đường chuyền quyết định
	var ac = assist_cand[t]
	if ac != null and ac is Array and (ac[1] as MPlayer) == p and time - float(ac[2]) < 5.0:
		(ac[0] as MPlayer).st["kp"] += 1
	_release(p, "shot" if ["penalty", "freekick", "volley", "bicycle"].has(kind) else kind, null)
	Flair.shot(self, p, kind)
	BallStyles.finish_shot(self, p, shot_style, plan)
	_ev("shot", t, Commentary.pick(self, "shot_" + kind, ["%s shoots from %.0f m!", "%s tries an effort from %.0f m out.", "Chance for %s — shoots from %.0f m!"] if I18n.is_en() else ["%s dứt điểm từ %.0f m!", "%s tung cú sút ở cự ly %.0f m.", "Cơ hội cho %s — dứt điểm từ %.0f m!"], [p.short, dist]), p)
	ball.special = String(sx["id"])
	ball.dip = float(sx["dip"])
	if sp_kn > 0.0 or sp_lift > 0.0:
		ball.knuckle = sp_kn
		ball.rising_lift = sp_lift
		ball.flight_phase = sp_phase
		ball.flight_age = 0.0
	if kind == "freekick":
		ball.freekick = true
		if Cfg.SETPIECE_PRO and String(restart.get("fk_play", "")) == "dummy":
			ball.fk_tag = "dummy"
	if opp_gk != null:
		opp_gk.mode = MPlayer.SHAPE
		shot_gk = opp_gk
		opp_gk.dive_t = 0.0

# ─── Hỗ trợ đánh giá ──────────────────────────────────────────────────────────

func pressure(p: MPlayer) -> float:
	var nd := 99.0
	var cnt := 0
	for q: MPlayer in teams[1 - p.team].on_pitch():
		var dd := q.pos.distance_to(p.pos)
		if dd < nd:
			nd = dd
		if dd < 4.0:
			cnt += 1
	var unbal := p.jostle_unbal * 0.35 if Cfg.PHYSICAL_DUEL else 0.0
	return clampf((3.2 - nd) / 2.6, 0.0, 1.0) + 0.12 * maxf(0.0, cnt - 1) + unbal

func nearest_opp_dist(t: int, pos: Vector2) -> float:
	var nd := 99.0
	for q: MPlayer in teams[1 - t].on_pitch():
		nd = minf(nd, q.pos.distance_to(pos))
	return nd

## Giá trị "nguy hiểm" của việc có bóng tại pos với đội t (thang ~xG).
func threat(t: int, pos: Vector2) -> float:
	var q := tf(t, pos)
	var dx := Cfg.L - q.x
	var dy := absf(q.y)
	var dist := sqrt(dx * dx + dy * dy * 1.4)
	return 0.002 + 0.45 * exp(-dist / 13.0)

## xG ước lượng cho cú sút từ pos.
func shot_xg(p: MPlayer, pos: Vector2, press: float) -> float:
	var t := p.team
	var gp := goal_pos(t)
	var q := tf(t, pos)
	if q.x < 60.0:
		return 0.0
	var a := gp + Vector2(0, -Cfg.GOAL_HALF)
	var b := gp + Vector2(0, Cfg.GOAL_HALF)
	var ang := absf((a - pos).angle_to(b - pos))
	var dist := pos.distance_to(gp)
	var x := 1.0 / (1.0 + exp(-(-1.1 + 1.6 * ang - 0.09 * dist)))
	# Người chắn đường sút
	var blk := 0.0
	for o: MPlayer in teams[1 - t].on_pitch():
		if o.is_gk:
			continue
		var od := o.pos.distance_to(pos)
		if od > dist:
			continue
		var ld := _point_line_dist(o.pos, pos, gp)
		if ld < 1.2:
			blk += 0.32 * (1.0 - ld / 1.2)
	x *= maxf(0.25, 1.0 - blk)
	x *= 1.0 - press * 0.45
	x *= 0.75 + p.e("fin") * 0.0035
	return x

## Đối mặt thủ môn: không ai áp sát (< 3 m) và không hậu vệ nào chắn giữa người cầm bóng – khung thành.
func clean_through(p: MPlayer) -> bool:
	var gp := goal_pos(p.team)
	var dg := p.pos.distance_to(gp)
	for o: MPlayer in teams[1 - p.team].on_pitch():
		if o.is_gk:
			continue
		if o.pos.distance_to(p.pos) < 3.0:
			return false
		if o.pos.distance_to(gp) < dg and _point_line_dist(o.pos, p.pos, gp) < 2.0:
			return false
	return true

## Đang trống đường băng xuống khung thành (nửa sân đối phương, không bị ép, không có hậu vệ chắn hành lang tới gôn).
func breakaway_open(p: MPlayer) -> bool:
	if p == null or p.is_gk:
		return false
	var q := tf(p.team, p.pos)
	if q.x < 56.0:
		return false
	if pressure(p) >= 0.25 or not clean_through(p):
		return false
	var gp := goal_pos(p.team)
	var dg := p.pos.distance_to(gp)
	for o: MPlayer in teams[1 - p.team].on_pitch():
		if o.is_gk:
			continue
		if o.pos.distance_to(gp) < dg - 1.0 and _point_line_dist(o.pos, p.pos, gp) < 5.5:
			return false
	return true

func _point_line_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Vạch việt vị của đối thủ (theo hệ toạ độ đội t): hậu vệ áp chót, tối thiểu giữa sân & ngang bóng.
func offside_line_f(t: int) -> float:
	var fs: Array = []
	for q: MPlayer in teams[1 - t].on_pitch():
		fs.append(tf(t, q.pos).x)
	fs.sort()
	var second := Cfg.L * 0.5
	if fs.size() >= 2:
		second = float(fs[fs.size() - 2])
	return maxf(second, maxf(Cfg.L * 0.5, tf(t, ball.pos).x))

func _second_last_defender(atk_team: int) -> MPlayer:
	var arr: Array = []
	for q: MPlayer in teams[1 - atk_team].on_pitch():
		arr.append([tf(atk_team, q.pos).x, q])
	if arr.size() < 2:
		return null
	arr.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var pick: Array = arr[arr.size() - 2]
	return pick[1]

func offside_players(k: MPlayer) -> Array:
	var line := offside_line_f(k.team)
	var res: Array = []
	for q: MPlayer in teams[k.team].on_pitch():
		if q == k:
			continue
		if tf(k.team, q.pos).x > line + 0.15:
			res.append(q)
	return res

# ─── Bóng chết / đá phạt ──────────────────────────────────────────────────────

func _set_restart(kind: String, t: int, pos: Vector2, dur := -1.0, indirect := false, offside := false) -> void:
	SetPieces.set_restart(self, kind, t, pos, dur, indirect, offside)

func _step_dead(dt: float) -> void:
	for p: MPlayer in on:
		p.clear_jostle()
		p.jostle_unbal = 0.0
	SetPieces.step_dead(self, dt)

func _set_ready(tk: MPlayer) -> bool:
	return SetPieces.set_ready(self, tk)

func _quick_fk_ok(tk: MPlayer) -> bool:
	return SetPieces.quick_fk_ok(self, tk)

func _goalkick_set(t: int) -> bool:
	return SetPieces.goalkick_set(self, t)

func _execute_restart() -> void:
	SetPieces.execute_restart(self)

func _kickoff_setup(t: int, teleport: bool) -> void:
	phase = DEAD
	ball.owner = null
	ball.pos = Vector2(Cfg.L * 0.5, Cfg.CY)
	ball.vel = Vector2.ZERO
	ball.z = 0.0
	ball.vz = 0.0
	ball.kind = ""
	ball.kicker = null
	ball.last_touch = null
	poss_team = t
	if restart.is_empty() or String(restart.get("kind", "")) != "kickoff":
		restart = {"kind": "kickoff", "team": t, "pos": ball.pos, "timer": Cfg.DEAD_KICKOFF, "taker": null, "indirect": false, "teleport": true}
	for p: MPlayer in on:
		p.mode = MPlayer.SET
		p.vel = Vector2.ZERO
		p.stun = 0.0
	Brain.set_piece(self)
	for p: MPlayer in on:
		p.pos = p.target
		p.prev = p.pos
	if teleport:
		restart["teleport"] = true

# ─── Thay người / chiến thuật (UI + AI gọi) ──────────────────────────────────

func request_sub(t: int, out_p: MPlayer, in_p: MPlayer) -> bool:
	var T: MTeam = teams[t]
	if T.subs_used + T.pending.size() >= Cfg.SUBS_MAX:
		return false
	if in_p.used or out_p.sent_off or not out_p.on:
		return false
	for pr in T.pending:
		if pr[0] == out_p or pr[1] == in_p:
			return false
	T.pending.append([out_p, in_p])
	if phase == HALFTIME:
		_apply_subs(T)
		_rebuild_on()
	return true

func cancel_sub(t: int, idx: int) -> void:
	var T: MTeam = teams[t]
	if idx >= 0 and idx < T.pending.size():
		T.pending.remove_at(idx)

func _apply_subs(T: MTeam, from_touchline := false) -> int:
	if T.pending.is_empty():
		return 0
	var applied := 0
	var bench_x := 49.0 if T.idx == 0 else 56.0
	for pr in T.pending:
		var o: MPlayer = pr[0]
		var n: MPlayer = pr[1]
		if not o.on or n.used:
			continue
		var si := o.slot
		var old_pos := o.pos
		o.on = false
		o.subbed_off = true
		o.slot = -1
		n.on = true
		n.used = true
		n.sub_min = minute()
		n.stamina = 100.0
		if from_touchline:
			var entry_pt := Vector2(clampf(bench_x + 0.8 + float(applied) * 1.5, 42.0, 63.0), Cfg.W + 1.45)
			n.pos = entry_pt
			n.prev = entry_pt
			n.vel = Vector2.ZERO
			n.face = Vector2(0.0, -1.0)
			n.sub_enter_until = time + 4.5
			var exit_x := clampf(old_pos.x, bench_x - 14.0, bench_x + 14.0)
			if absf(old_pos.x - bench_x) < 18.0:
				exit_x = clampf(bench_x - 1.2 + float(applied) * 1.5, 41.0, 64.0)
			var exit_pt := Vector2(exit_x, Cfg.W + 1.95)
			var d_exit := old_pos.distance_to(exit_pt)
			var exit_dir := (exit_pt - old_pos).normalized() if d_exit > 0.1 else Vector2(0.0, 1.0)
			sub_exits.append({
				"p": o, "pos": old_pos, "prev": old_pos, "target": exit_pt,
				"vel": exit_dir * 4.0, "face": exit_dir,
				"spd": clampf(d_exit / 3.4, 5.2, 8.2), "fade": 0.0
			})
		else:
			n.pos = old_pos
			n.prev = n.pos
			n.sub_enter_until = -99.0
		n.mode = o.mode
		n.target = o.target
		_assign_slot(T, n, si)
		T.bench.erase(n)
		T.subs_used += 1
		applied += 1
		_ev("sub", T.idx, I18n.tf("🔁 %s: %s vào thay %s", "🔁 %s: %s replaces %s", [T.short, n.short, o.short]), n)
		var tr_new := n.refresh_traits(T.score < teams[1 - T.idx].score, float(minute()))
		if tr_new.has("superSub"):
			_trait_fx(n, "superSub", true)
			_ev("trait", T.idx, I18n.tf("%s là siêu dự bị — mọi chỉ số tăng!", "%s enters as a Super-Sub — attributes boosted!", [n.short]), n)
		n.refresh()
	T.pending = []
	_apply_captain(T)
	Linkup.refresh(T)
	if T.auto_tactics:
		Manager.after_subs(self, T)
	return applied

func swap_slots(t: int, a: MPlayer, b: MPlayer) -> void:
	var T: MTeam = teams[t]
	var sa := a.slot
	var sb := b.slot
	if sa < 0 or sb < 0:
		return
	_assign_slot(T, a, sb)
	_assign_slot(T, b, sa)
	Linkup.refresh(T)

## Trước trận: đổi thẳng người đá chính ↔ dự bị (không tính lượt thay).
func lineup_swap(t: int, out_p: MPlayer, in_p: MPlayer) -> void:
	var T: MTeam = teams[t]
	var si := out_p.slot
	if si < 0:
		return
	out_p.on = false
	out_p.used = false
	out_p.slot = -1
	T.bench.erase(in_p)
	T.bench.append(out_p)
	in_p.on = true
	in_p.used = true
	in_p.sub_min = 0
	_assign_slot(T, in_p, si)
	_apply_captain(T)
	Linkup.refresh(T)
	_rebuild_on()
	reset_kickoff()

func reset_kickoff() -> void:
	restart = {}
	_kickoff_setup(0, true)

func log_tactic(t: int, text: String) -> void:
	_ev("tactic", t, "📋 %s — %s" % [teams[t].short, text])

## force: xếp lại kể cả khi giữ nguyên sơ đồ (HLV máy sau thay người chiến thuật — người vào đá đúng vị trí sở trường).
func set_formation(t: int, fm: String, log := true, force := false) -> void:
	var T: MTeam = teams[t]
	if String(T.tac["fm"]) == fm and not force:
		return
	var cur: Array = T.on_pitch()
	T.tac["fm"] = fm
	var sl: Array = Tac.slots(fm)
	var cards: Array = []
	for p in cur:
		cards.append(p.d)
	var lu := Tac.auto_lineup(cards, fm)
	T.xi = []
	T.xi.resize(sl.size())
	var placed := {}
	for si in sl.size():
		var ci: int = int(lu[si])
		if ci >= 0 and ci < cur.size() and not placed.has(ci):
			_assign_slot(T, cur[ci], si)
			placed[ci] = true
	if cur.size() <= sl.size():
		for ci in cur.size():
			if not placed.has(ci):
				for si in sl.size():
					if T.xi[si] == null:
						_assign_slot(T, cur[ci], si)
						placed[ci] = true
						break
	var gk_on: MPlayer = null
	for p: MPlayer in cur:
		if p.is_gk:
			gk_on = p
			break
	if gk_on != null and sl.size() > 0 and T.xi[0] != gk_on:
		var old_gk_slot := gk_on.slot
		var prev0: MPlayer = T.xi[0]
		_assign_slot(T, gk_on, 0)
		if prev0 != null:
			if old_gk_slot > 0 and old_gk_slot < sl.size():
				_assign_slot(T, prev0, old_gk_slot)
			else:
				for si in range(1, sl.size()):
					if T.xi[si] == null:
						_assign_slot(T, prev0, si)
						break
	if log:
		_ev("tactic", t, I18n.tf("📋 %s đổi sơ đồ sang %s", "📋 %s switches formation to %s", [T.short, String(Tac.FORMATIONS[fm]["name"])]))
	_rebuild_on()
	Linkup.refresh(T)

## Thao tác của người chơi (bảng chiến thuật / thay người / trợ lý): thực hiện + ghi lại để xem lại trận y hệt.
## kind: sub [ra, vào] · cancel [i] · swap [a, b] · lineup [ra, vào] · fm [sơ đồ, đang đá?] · tac [khoá, giá trị, nhãn bình luận] · auto [bật?]
func user_cmd(t: int, kind: String, args: Array) -> bool:
	if rec_on:
		cmd_log.append([tick, rec_pre, kind, args.duplicate(true), t])
	return _exec_cmd(t, kind, args)

func _exec_cmd(t: int, kind: String, args: Array) -> bool:
	var T: MTeam = teams[t]
	match kind:
		"sub", "swap", "lineup":
			var a := _pid(T, String(args[0]))
			var b := _pid(T, String(args[1]))
			if a == null or b == null:
				return false
			if kind == "sub":
				return request_sub(t, a, b)
			if kind == "swap":
				swap_slots(t, a, b)
			else:
				lineup_swap(t, a, b)
		"cancel":
			cancel_sub(t, int(args[0]))
		"fm":
			set_formation(t, String(args[0]), bool(args[1]))
			if not bool(args[1]):
				reset_kickoff()
		"tac":
			var v: Variant = args[1]
			T.tac[String(args[0])] = (v as Array).duplicate() if v is Array else v
			if args.size() > 2 and String(args[2]) != "":
				log_tactic(t, String(args[2]))
		"auto":
			T.auto_subs = bool(args[0])
	return true

func _pid(T: MTeam, id: String) -> MPlayer:
	for p: MPlayer in T.squad:
		if p.id == id:
			return p
	return null

## Xem lại: chạy các thao tác trước trận (màn chiến thuật trước trận) — gọi trước reset_kickoff.
func replay_pre() -> void:
	while replay_i < replay_log.size() and bool((replay_log[replay_i] as Array)[1]):
		_replay_one(replay_log[replay_i])
		replay_i += 1

## Xem lại: chạy các thao tác đã tới tick (đầu mỗi step + đầu hiệp 2 — thao tác lúc nghỉ giữa hiệp).
func _replay_due() -> void:
	while replay_i < replay_log.size() and float((replay_log[replay_i] as Array)[0]) <= float(tick):
		_replay_one(replay_log[replay_i])
		replay_i += 1

func _replay_one(e: Array) -> void:
	_exec_cmd(int(e[4]), String(e[2]), e[3] as Array)

func set_tactic(t: int, key: String, val: Variant) -> void:
	var T: MTeam = teams[t]
	T.tac[key] = val

# ─── Sự kiện / hiệu ứng ───────────────────────────────────────────────────────

func _ev(kind: String, t: int, text: String, p: MPlayer = null) -> void:
	text = Commentary.describe(self, kind, text, p)
	var e := {"min": minute_str(), "kind": kind, "team": t, "text": text, "p": p, "t": time, "half": half}
	if Highlights.WEIGHTS.has(kind):
		e["frame"] = Highlights.frame(self)
	events.append(e)

func _fx(kind: String, text: String, pos: Vector2, t: int) -> void:
	var life := 2.6 if kind == "banner" else (4.5 if kind == "tactic" else 1.6)
	fx.append({"kind": kind, "text": text, "pos": pos, "team": t, "life": life, "age": 0.0})

## Tuyệt chiêu: băng chữ lớn + vòng sáng quanh người tung chiêu + quay chậm ở màn xem (slowmo_until) + đếm vào
## "Trait đã tạo khác biệt". cd > 0: cùng người + cùng chiêu trong cd giây chỉ hiện huy hiệu nhỏ. look = khoá hiển thị (màu / tên).
func special(p: MPlayer, tid: String, title: String, mate: MPlayer = null, cd := 0.0, look := "") -> void:
	var sid := look if look != "" else tid
	dbgc("sp_" + sid)
	var key := "%s|%s" % [p.id, sid]
	if cd > 0.0 and time - float(sp_last.get(key, -99.0)) < cd:
		_trait_fx(p, tid, true)
		return
	sp_last[key] = time
	if not p.st.has("tfx"):
		p.st["tfx"] = {}
	var d: Dictionary = p.st["tfx"]
	d[tid] = int(d.get(tid, 0)) + 1
	var who := p.short + (" & " + mate.short if mate != null else "")
	fx.append({"kind": "special", "text": title, "sub": who, "p": p, "mate": mate, "pos": p.pos, "team": p.team, "life": 2.3, "age": 0.0, "sid": sid})
	slowmo_until = time + Cfg.SP_SLOW_T
	_ev("special", p.team, "★ %s — %s" % [title, who], p)

func _trait_fx(p: MPlayer, tid: String, cond: bool) -> void:
	if not cond or tid == "":
		return
	fx.append({"kind": "trait", "text": Traits.name_of(tid), "p": p, "pos": p.pos, "team": p.team, "life": 1.8, "age": 0.0})
	if not p.st.has("tfx"):
		p.st["tfx"] = {}
	var d: Dictionary = p.st["tfx"]
	d[tid] = int(d.get(tid, 0)) + 1

var _drb_fx_t := -99.0
var _phys_fx_t := -99.0
const DRIBBLE_CTX := {
	"turn": ["cutBehindTurn", "marseilleTurn", "crossOverTurn"],
	"run": ["doubleTouch", "flipFlap", "scissorsFeint", "scotchMove"],
	"close": ["hellTrick", "sombrero", "flipFlap"],
}

## Trait rê bóng cầu thủ có VÀ hợp ngữ cảnh pha rê.
func _dribble_traits(c: MPlayer, ctx: String) -> Array:
	var r: Array = []
	for tid in DRIBBLE_CTX[ctx]:
		if c.has_trait(String(tid)):
			r.append(String(tid))
	return r

func _best_trait(p: MPlayer, ids: Array) -> String:
	for i in ids:
		if p.has_trait(String(i)):
			return String(i)
	return ""

func _step_fx(dt: float) -> void:
	var i := fx.size() - 1
	while i >= 0:
		var f: Dictionary = fx[i]
		f["age"] = float(f["age"]) + dt
		if float(f["age"]) > float(f["life"]):
			fx.remove_at(i)
		i -= 1
