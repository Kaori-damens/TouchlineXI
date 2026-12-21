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
# Thoát pressing (chỉ đọc trạng thái, không dùng rng → không đổi diễn biến trận): [thời điểm, đội, "drb"/"pass", cầu thủ]
var esc_log: Array = []
var pass_press := false          # đường chuyền đang bay được chuyền ra khi bị pressing rát
var pass_from_x := 0.0
# Xem lại trận: seed + mã trận; thao tác người chơi đi qua user_cmd (vừa làm vừa ghi [tick, trước trận?, loại, tham số, đội])
var ball_model_version := 2
var flair_enabled := true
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
var sp_t := -99.0                      # lúc vừa thực hiện phạt góc / đá phạt (tình huống cố định — Cfg.SETPIECE_REAL / TACTICAL_FOUL)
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
	commentary_counts.clear()
	commentary_window.clear()
	ball_model_version = Cfg.BALL_MODEL_VERSION
	flair_enabled = Cfg.FLAIR
	rng.seed = seed_
	seed = seed_
	teams = []
	for t in 2:
		var T := MTeam.new()
		T.setup(home if t == 0 else away, t, home_tac if t == 0 else away_tac)
		T.dir = 1 if t == 0 else -1
		var lineup: Array = home_lineup if t == 0 else away_lineup
		_build_squad(T, lineup)
		teams.append(T)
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
			_ev("coach", T.idx, "HLV %s — %s: %s" % [T.short, Coaches.title(coach), String(Coaches.DEFS[coach]["desc"])])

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
	_step_fx(dt)
	_clock_step(dt)

func _step_play(dt: float) -> void:
	_poss_stats(dt)
	if tick % Cfg.BRAIN_EVERY == 0:
		for T: MTeam in teams:
			Brain.update_team(self, T)
	if tick % 3 == 0:
		_update_chase()
	for p: MPlayer in on:
		_player_ai(p, dt)
	for p: MPlayer in on:
		_move(p, dt)
	_separate()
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
					call_fx(c, "Keeper's!" if c.is_gk else "Mine!")
				if claim_mis[t]:
					call_fx(s2, "Mine!")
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
	if Cfg.GK_OUT_PRESS and time < p.hunt_until:
		cap *= Cfg.GK_HUNT_BURST
	var acc := p.accel
	if p == ball.owner:
		cap = p.dribble_speed() * lerpf(0.45, 1.0, p.urg)
		if p.gk_hands:
			cap = 2.0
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
			if d2 < 1.0 and d2 > 0.0001:
				var dd := sqrt(d2)
				# 2 đồng đội cùng lao vào người cầm bóng đâm vào nhau → cả 2 ngã, mất vị trí (đọc tình huống kém dễ va)
				if Cfg.DEF_COLLIDE and a.team == b.team and ball.owner != null and ball.owner.team != a.team and not a.is_gk and not b.is_gk \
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
						_fx("text", "Collision!", mid, a.team)
						dbgc("def_collide")
				var push := (1.0 - dd) * 0.5
				var nrm := dvec / dd
				var wa := 0.5
				var wb := 0.5
				# Người dắt bóng va vào cầu thủ đối phương: bị chặn lại (không ủi xuyên qua)
				if a == ball.owner and b.team != a.team:
					var ka := clampf(0.8 - (a.e("phy") - b.e("phy")) * 0.01, 0.4, 0.95)
					wa = ka
					wb = 1.0 - ka
					var vn := a.vel.dot(nrm)
					if vn > 0.0:
						a.vel -= nrm * vn * 0.8
				elif b == ball.owner and a.team != b.team:
					var kb := clampf(0.8 - (b.e("phy") - a.e("phy")) * 0.01, 0.4, 0.95)
					wb = kb
					wa = 1.0 - kb
					var vn2 := b.vel.dot(-nrm)
					if vn2 > 0.0:
						b.vel += nrm * vn2 * 0.8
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
		elif not Flair.owned_ball(self, o):
			_dribble_touch(o, dt)
	else:
		ball.integrate(dt)
		if ball.vel.length() > 6.0 or ball.curl_tag != "":
			ball.hist.append(Vector3(ball.pos.x, ball.pos.y, ball.z))
			if ball.hist.size() > (65 if Flair.enabled(self) and ["loft_curve", "trivela_pass", "banana_pass", "banana_loft", "knuckle", "rising", "dipping"].has(ball.flair_tag) else 24):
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
			# Đường chuyền Golden Combi luồn qua chân hậu vệ
			if ball.special == "golden":
				reach *= Cfg.SP_GOLDEN_REACH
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
			# Hàng rào đá phạt bật nhảy chặn tới 2.45 m
			if q.team != kteam and not q.is_gk and (bz < 2.1 or (ball.freekick and bz < 2.45)):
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
					_ev("block", q.team, "%s lao người chặn cú sút!" % q.short, q)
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
	# Golden Combi: đường chuyền của người cùng cặp — chạm 1 dính chân
	if ball.special == "golden" and Specials.golden_pair(ball.kicker, p):
		pc = maxf(pc, 0.97)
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
	ball.special = ""
	ball.dip = 0.0
	ball.last_touch = p
	ball.intended = null
	ball.path_dirty = true
	p.kick_cd = 0.35
	if ball.kicker != null and ball.kicker.team != p.team:
		assist_cand[ball.kicker.team] = null

func _take_possession(p: MPlayer) -> void:
	var prev_team := poss_team
	if ball.kicker != null and p.team == ball.kicker.team and ball.offside.has(p):
		_offside(p)
		return
	Flair.receive(self, p)
	var from_mate := ball_pass_open and ball.kicker != null and ball.kicker.team == p.team and ball.kicker != p
	p.pair_n = ball.kicker.pair_n + 1 if from_mate and ball.kicker.got_from == p.id and time - ball.kicker.got_t < 6.0 else 0
	p.got_from = ball.kicker.id if from_mate else ""
	p.got_t = time
	Specials.on_receive(self, p, from_mate)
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
			p.face = (p.face * 0.3 + fwdv * 0.7).normalized()
			p.decide_cd *= 0.75
			p.recv_kind = "open"
			p.carry_tag = "Mở người"
			dbgc("recv_open")
	# Phối hợp hoàn thành: người chạy nhận được bóng đúng kịch bản
	if Cfg.COMBOS and from_mate and p.combo_kind != "" and time - p.combo_t < (7.0 if p.combo_kind == "rot" else 4.0) and (p.combo_by == "" or p.combo_by == ball.kicker.id) 			and (p.combo_kind == "rot" or p.combo_kind == "wall" or tf(p.team, p.pos).x >= p.run_spot.x - 6.0):
		_fx("text", String({"wall": "1-2!", "third": "Third man!", "overlap": "Overlap!", "underlap": "Underlap!", "gap": "Decoy run!", "rot": "Rotation!"}.get(p.combo_kind, "")), p.pos, p.team)
		dbgc("combo_%s_ok" % p.combo_kind)
		combo_last = [p.team, time, p.combo_kind]
		if time - float(commentary_counts.get("combo_time", -99.0)) >= 6.0:
			commentary_counts["combo_time"] = time
			var combo_name := String({"wall": "ban bật một-hai", "third": "phối hợp người thứ ba", "overlap": "chồng biên", "underlap": "băng vào trong", "gap": "khai thác khoảng trống từ chạy nghi binh", "rot": "xoay vị trí"}.get(p.combo_kind, "phối hợp"))
			_ev("combo", p.team, Commentary.pick(self, "combo", ["%s nhận bóng sau pha %s của đồng đội.", "%s cùng đồng đội hoàn thành pha %s.", "Đường phối hợp %s đưa bóng đến %s."], [combo_name, p.short] if int(commentary_counts.get("combo", posmod(seed, 3))) % 3 == 2 else [p.short, combo_name]), p)
		# Xoay vị trí: 1 lần hoàn thành là đủ cho cả tam giác
		if p.combo_kind == "rot":
			for q: MPlayer in teams[p.team].on_pitch():
				if q.combo_kind == "rot":
					q.combo_kind = ""
		p.combo_kind = ""
	p.carry_to = p.pos + p.face * 2.0
	p.carry_tag = ""
	if prev_team != p.team:
		if prev_team >= 0:
			_on_lost(prev_team)
		_on_regain(p.team, p)
	poss_team = p.team
	ball.flair_tag = ""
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
		_fx("text", "Played out of the press!", k.pos, k.team)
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
		# Hậu vệ trong vòng cấm nhà đứng đúng chỗ, nhìn thẳng hướng bóng → thắng không chiến từ tạt nhiều hơn (thực tế ~60–70%)
		if Cfg.SETPIECE_REAL and in_box(q.team, q.pos) and ball.kicker != null and ball.kicker.team != q.team:
			sc += 0.0 if time - sp_t < 3.0 else 7.0   # phạt góc / đá phạt: người tấn công có bài chạy chỗ tập sẵn (87% quả bị hậu vệ chạm trước khi còn +4)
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
	if ball.kicker != null and best.team == ball.kicker.team and ball.offside.has(best):
		_offside(best)
		return
	_resolve_pass(best)
	ball.last_touch = best
	if ft.x > Cfg.L - Cfg.BOX_D - 1.0 and absf(ft.y) < Cfg.BOX_HALF + 1.0:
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

func _gk_touch(gk: MPlayer, dist: float) -> bool:
	if ball.kicker != null and ball.kicker.team == gk.team and ball.kind != "shot" and ball.kind != "loose":
		# Đồng đội chuyền về: bắt bằng chân như cầu thủ thường (không dùng tay)
		_control(gk)
		return true
	var spd := ball.vel.length()
	if ball.kind == "shot" or ball.kind == "header":
		var reach := gk_reach(gk)
		var r := clampf(dist / reach, 0.0, 1.0)
		var ps := 0.985 - r * r * 0.8 - maxf(0.0, spd - 16.0) * 0.02 * r + (gk.e("gre") - 75.0) * 0.005
		ps += gk.ps_val("line_gk") * 0.03
		# Sút cận thành: thủ môn không kịp phản xạ
		var tfl := ball.shot_dist / maxf(spd, 1.0)
		ps -= maxf(0.0, 0.64 - tfl) * 1.15 * (0.4 + 0.6 * r)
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
				_ev("save", gk.team, "%s bắt dính cú dứt điểm của %s!" % [gk.short, shooter_n], gk)
				_fx("text", "BẮT DÍNH", gk.pos, gk.team)
				_gk_catch(gk)
				gk.gk_anim = "catch"
				gk.gk_anim_t = time
			else:
				teams[gk.team].stats["gk_parry"] += 1
				_ev("save", gk.team, "%s bay người đẩy cú sút của %s ra ngoài!" % [gk.short, shooter_n] if spd > 22.0 else "%s đẩy bóng cứu thua!" % gk.short, gk)
				var gc := own_goal(gk.team)
				var side := signf(ball.pos.y - gc.y)
				if side == 0.0:
					side = 1.0 if rng.randf() < 0.5 else -1.0
				# Cú sút càng mạnh, bóng bật ra càng xa (thường ra biên ngang → phạt góc)
				var out := Vector2((ball.pos - gc).normalized().x * 0.6, side).normalized()
				# Cứu càng khó (vươn người xa) càng hay đẩy bóng qua vạch cuối → phạt góc
				if Cfg.SETPIECE_REAL and rng.randf() < 0.45 + 0.35 * r:
					var behind := (gc - wf(gk.team, 20.0, 0.0)).normalized()
					out = (behind * 0.75 + Vector2(0.0, side) * 0.65).normalized()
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
				_fx("text", "ĐẨY RA!", gk.pos, gk.team)
			return true
		gk.kick_cd = 0.5
		Specials.on_beaten(self, gk)
		return false
	# Bóng bổng / chọc khe / bóng lỏng trong vòng cấm
	var crowd := 0
	for q: MPlayer in teams[1 - gk.team].on_pitch():
		if q.pos.distance_to(gk.pos) < 3.0:
			crowd += 1
	var high := ball.z > 1.5
	var was := ball.kind
	if not high:
		var pcl := 0.94 + (gk.e("gca") - 75.0) * 0.003 - crowd * 0.1
		if rng.randf() < pcl:
			_resolve_pass(gk)
			teams[gk.team].stats["gk_claim"] += 1
			if was == "through" or was == "pass" or was == "lofted":
				_ev("gk", gk.team, "%s lao ra ôm gọn đường chuyền." % gk.short, gk)
			_gk_catch(gk)
			gk.gk_anim = "claim"
			gk.gk_anim_t = time
		else:
			teams[gk.team].stats["gk_fumble"] += 1
			_ev("gk", gk.team, "%s ôm bóng không dính, bóng bật ra!" % gk.short, gk)
			_deflect(gk, 0.35)
			gk.kick_cd = 0.6
		return true
	# Bóng bổng: đông người chen → đấm; thoáng → bắt dính
	var pch := 0.88 + (gk.e("gca") - 75.0) * 0.004 - crowd * 0.2 - (0.1 if spd > 15.0 else 0.0)
	if rng.randf() < pch:
		_resolve_pass(gk)
		teams[gk.team].stats["gk_claim"] += 1
		_ev("gk", gk.team, "%s bay lên bắt gọn quả bóng bổng." % gk.short, gk)
		_fx("text", "BẮT BÓNG BỔNG", gk.pos, gk.team)
		_gk_catch(gk)
		gk.gk_anim = "claim"
		gk.gk_anim_t = time
	else:
		teams[gk.team].stats["gk_punch"] += 1
		_ev("gk", gk.team, "%s đấm bóng giải nguy!" % gk.short, gk)
		_fx("text", "ĐẤM BÓNG!", gk.pos, gk.team)
		_resolve_pass(null)
		var away := (ball.pos - own_goal(gk.team)).normalized()
		ball.vel = away.rotated(rng.randf_range(-0.7, 0.7)) * rng.randf_range(12.0, 17.0)
		ball.vz = rng.randf_range(3.0, 6.0)
		ball.spin = 0.0
		ball.reset_aero()
		ball.kind = "loose"
		ball.last_touch = gk
		ball.path_dirty = true
		gk.kick_cd = 0.6
		gk.gk_anim = "punch"
		gk.gk_anim_t = time
	return true

## Tầm với thủ môn: lao người cần thời gian mới vươn hết tầm.
func gk_reach(p: MPlayer) -> float:
	var k := 0.45
	if p.dive_t > 0.0:
		k = clampf((time - p.dive_start) / 0.3, 0.3, 1.0)
	return Cfg.GK_REACH_BASE + p.e("gra") * Cfg.GK_DIVE_K * k

func _gk_catch(gk: MPlayer) -> void:
	_take_possession(gk)
	gk.gk_hands = true
	gk.decide_cd = 1.2 + rng.randf() * 0.8
	Brain.roll_buildup(self, teams[gk.team])
	_ev_shot_end()

func _shot_on_target(saved: bool) -> void:
	if ball.kicker == null or ball.shot_xg < 0.0:
		return
	var k := ball.kicker
	k.st["sh_on"] += 1
	teams[k.team].stats["sh_on"] += 1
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
			_ev("miss", 1 - defend, "%s dứt điểm chệch khung thành." % (ball.kicker.short if ball.kicker else "?"), ball.kicker)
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
	_shot_on_target(false)
	if sh != null and (ball.kind == "shot" or ball.kind == "header"):
		_ev("post", sh.team, "DỘI KHUNG GỖ! Cú dứt điểm của %s" % sh.short, sh)
		_fx("text", "DỘI CỘT!", ball.pos, sh.team)
	ball.reset_aero()
	ball.vel = Vector2(-ball.vel.x * 0.55, ball.vel.y * 0.7 + rng.randf_range(-3, 3))
	ball.vz = -absf(ball.vz) * 0.4 if ball.z > 2.0 else ball.vz * 0.5
	ball.pos.x = clampf(ball.pos.x, 0.05, Cfg.L - 0.05)
	ball.spin *= -0.3
	ball.kind = "loose"
	ball.path_dirty = true

func _goal(t: int) -> void:
	var T: MTeam = teams[t]
	T.score += 1
	if ball.kind == "shot" or ball.kind == "header":
		dbgc("sk_%s_vào" % ball.kind)
	if ball.kind == "header" and ball.kicker != null:
		dbgc("hd_g_" + ("sk" if ball.kicker.tv("header") > 0.0 else "no"))
	var sc := ball.last_touch
	# Cú sút bị thủ môn/hậu vệ chạm rồi vẫn vào lưới → bàn của người sút
	if sc != null and sc.team != t and ball.kicker != null and ball.kicker.team == t and time - ball.kick_time < 2.5:
		sc = ball.kicker
	var own := sc != null and sc.team != t
	var txt := ""
	if sc == null:
		txt = "⚽ VÀO! %s ghi bàn" % T.name
	elif own:
		txt = "⚽ PHẢN LƯỚI NHÀ! %s đưa bóng vào lưới nhà" % sc.short
	else:
		sc.st["g"] += 1
		_shot_on_target(false)
		txt = "⚽ VÀO! %s (%s)" % [sc.short, T.short]
		var ac = assist_cand[t]
		if ac != null and ac is Array and (ac[1] as MPlayer) == sc and time - float(ac[2]) < 14.0 and (ac[0] as MPlayer) != sc:
			var ap: MPlayer = ac[0]
			ap.st["a"] += 1
			txt += " — kiến tạo: %s" % ap.short
		if ball.shot_dist > 22.0 and sc.tv("long_shot") > 0.0:
			_trait_fx(sc, "longRangeShooting", true)
		elif ball.kind == "header" and sc.tv("header") > 0.0:
			_trait_fx(sc, "heading", true)
	dbgc("xoay_goal_" + ("dapphat" if ball.freekick else (ball.curl_tag if ball.curl_tag != "" else "thuong")) + ("" if ball.kind == "shot" or ball.kind == "header" else "_" + ball.kind))
	if ball.special != "":
		dbgc("spg_" + ball.special)
	_ev("goal", t, txt, sc)
	events[events.size() - 1]["dbg"] = "kind=%s dist=%.1f xg=%.2f kicker=%s lt=%s" % [ball.kind, ball.shot_dist, ball.shot_xg, ball.kicker.short if ball.kicker else "-", sc.short if sc else "-"]
	_fx("banner", "VÀOOO!  %s %d - %d %s" % [teams[0].short, teams[0].score, teams[1].score, teams[1].short], ball.pos, t)
	ball.vel *= 0.2
	ball.vz = 0.0
	ball.owner = null
	assist_cand = [null, null]
	_set_restart("kickoff", 1 - t, Vector2(Cfg.L * 0.5, Cfg.CY), Cfg.DEAD_GOAL)

func _offside(p: MPlayer) -> void:
	teams[p.team].stats["offsides"] += 1
	_ev("offside", p.team, "Việt vị! %s đã đứng sai vị trí." % p.short, p)
	_fx("text", "VIỆT VỊ", p.pos, p.team)
	_resolve_pass(null)
	ball_pass_open = false
	dbgc("offside_fk")
	_set_restart("freekick", 1 - p.team, p.pos, Cfg.DEAD_FREEKICK, true, true)

# ─── Tranh chấp ───────────────────────────────────────────────────────────────

func _duels(dt: float) -> void:
	var c := ball.owner
	if c == null or c.gk_hands:
		return
	var T: MTeam = teams[1 - c.team]
	var press_k := float(T.tac["press"]) / 10.0
	for o: MPlayer in T.on_pitch():
		if o.tackle_cd > 0.0 or o.stun > 0.0 or o.sent_off:
			continue
		var r := Cfg.TACKLE_R + o.tv("slide")
		var dd := o.pos.distance_to(c.pos)
		# Xoạc bóng: người cầm bóng đã vượt qua / lao vào vùng nguy hiểm, cách 1.4 – SLIDE_R m
		if Cfg.SLIDE_REAL and not o.is_gk and dd > Cfg.TACKLE_R * 0.8 and dd < Cfg.SLIDE_R + o.tv("slide") * 1.5 + (Cfg.SP_RAZOR_R if Cfg.SPECIALS and o.tv("sp_razor") > 0.0 else 0.0) and _slide_ok(o, c):
			if rng.randf() < Cfg.SLIDE_RATE * _slide_skill(o) * (1.6 if Cfg.SPECIALS and o.tv("sp_razor") > 0.0 else 1.0) * dt:
				_slide(o, c)
				if ball.owner != c:
					return
				continue
		if dd > r:
			continue
		if o.is_gk:
			if in_box(o.team, o.pos) and dd < 1.4:
				_gk_smother(o, c)
				return
			continue
		# Phạm lỗi chiến thuật: kéo người dừng phản công / người vừa vượt qua mình
		if Cfg.TACTICAL_FOUL and o.yellow == 0 and dd < 1.8 and _cynical_ok(o, c):
			if rng.randf() < (0.7 + (o.e("agg") - 70.0) * 0.01) * dt:
				_foul(o, c, true)
				return
		var engaged := o.mode == MPlayer.PRESS
		var rate := Cfg.TACKLE_RATE * (0.45 + press_k * 0.5 + (0.6 if engaged else 0.0) + o.ps_val("press") * 0.3) * (0.7 + o.e("agg") * 0.004)
		# Hậu vệ chắn ngay trước mặt người dắt bóng → tranh chấp nhiều hơn
		if c.face.dot((o.pos - c.pos).normalized()) > 0.4 and dd < 1.4:
			rate *= 1.6
		if in_box(o.team, c.pos):
			rate *= 1.3
		if dd > Cfg.TACKLE_R:
			rate *= 0.5
		if rng.randf() < rate * dt:
			_tackle(o, c, dd > Cfg.TACKLE_R)
			if ball.owner != c:
				return

## Độ giỏi xoạc 0.15 … 1.6: Ball Winning + kỹ năng Sliding Tackle.
func _slide_skill(o: MPlayer) -> float:
	return clampf((o.e("bwi") - 65.0) / 25.0, 0.15, 1.0) + o.tv("slide")

## Có nên xoạc: người cầm bóng chạy (> 3.5 m/s) đã ngang / vượt qua o, hoặc đang ở vùng nguy hiểm (< 35 m từ khung thành o).
## Tiền đạo chỉ xoạc khi có kỹ năng; trong vòng cấm chỉ người xoạc giỏi mới dám.
func _slide_ok(o: MPlayer, c: MPlayer) -> bool:
	if c.vel.length() < 3.5 or c.gk_hands or o.ground_t > 0.0:
		return false
	if String(Tac.ROLE_GROUP.get(o.role, "MF")) == "FW" and o.tv("slide") <= 0.0:
		return false
	var cf := tf(o.team, c.pos).x
	if in_box(o.team, c.pos) and _slide_skill(o) < 0.8:
		return false
	return tf(o.team, o.pos).x > cf - 0.5 or cf < 35.0

## Xoạc bóng: trúng → bóng bật ra theo hướng xoạc (nằm 0.8 s); lỗi (xoạc sau lưng / người xoạc kém dễ lỗi, dễ thẻ); hụt → nằm sân lâu.
func _slide(o: MPlayer, c: MPlayer) -> void:
	o.tackle_cd = 1.5
	o.st["tkl"] += 1
	c.st["drb"] += 1
	var sk := _slide_skill(o)
	var dirv := (c.pos + c.vel * 0.2 - o.pos).normalized()
	o.ground_dir = dirv
	o.ground_kind = "slide"
	o.vel = dirv * maxf(o.vel.length(), 6.0)
	var att := c.e("dri") * 0.35 + c.e("bal") * 0.25 + c.e("tpo") * 0.2 + c.e("acc") * 0.2
	var df := o.e("bwi") * 0.55 + o.e("daw") * 0.2 + o.e("acc") * 0.1 + o.e("agg") * 0.15
	var behind := c.vel.normalized().dot((o.pos - c.pos).normalized()) < -0.3
	var pw := clampf(0.32 + (df - att) * 0.012 + sk * 0.14 - (0.1 if behind else 0.0), 0.1, 0.85)
	# Người xoạc giỏi canh bóng chuẩn → ít lỗi hẳn (cả khi xoạc từ sau lưng); người xoạc kém / xoạc sau lưng dễ phạm lỗi
	var clean := 1.0 - 0.6 * minf(sk, 1.2)
	var pf := clampf(0.14 * clean + (0.09 * clean if behind else 0.0) + (o.e("agg") - 60.0) * 0.001 + c.tv("gamesman"), 0.015, 0.45)
	if in_box(o.team, c.pos):
		pf *= 0.7
	var razor := Cfg.SPECIALS and o.tv("sp_razor") > 0.0
	if razor:
		pw = minf(0.92, pw + 0.18)
		pf *= 0.5
	dbgc("slide")
	var tier := "giỏi" if sk >= 0.9 else "thường"
	dbgc("slidet_n_" + tier)
	var r := rng.randf()
	if r < pf:
		o.ground_t = 1.1
		dbgc("slide_foul")
		dbgc("slidet_foul_" + tier)
		_foul(o, c, false, behind)
		return
	if r < pf + pw:
		o.ground_t = 0.8
		o.st["tkl_ok"] += 1
		teams[o.team].stats["tkl"] += 1
		dbgc("slide_ok")
		dbgc("slidet_ok_" + tier)
		if razor:
			special(o, "razorTackle", "RAZOR TACKLE!", null, 25.0)
		else:
			_fx("text", "Sliding tackle!", o.pos, o.team)
		ball.owner = null
		ball.last_touch = o
		ball.kicker = o
		ball.kind = "loose"
		ball.vel = dirv.rotated(rng.randf_range(-0.7, 0.7)) * rng.randf_range(5.0, 10.0)
		# Người xoạc giỏi: xoạc gọn, bóng tới chân đồng đội → phản công (Maldini / Nesta)
		if Cfg.SLIDE_KEEP and sk >= 0.9 and rng.randf() < 0.45:
			var mate := _slide_mate(o, c.pos)
			if mate != null:
				var dv := mate.pos + mate.vel * 0.4 - c.pos
				ball.vel = dv.normalized() * clampf(dv.length() * 0.9 + 4.0, 7.0, 15.0)
				dbgc("slide_keep")
		ball.pos = c.pos
		ball.path_dirty = true
		c.kick_cd = 0.5
		o.kick_cd = 0.6
		_appeal(c)
		return
	# Xoạc hụt: nằm sân lâu, mất vị trí
	o.ground_t = 1.7 - sk * 0.4
	c.st["drb_ok"] += 1
	teams[c.team].stats["drb_ok"] += 1
	c.beat_t = time
	c.vel += c.face * 1.0
	dbgc("slide_miss")
	_fx("text", "Missed slide!", o.pos, o.team)

## TM đội t đã rời khung thành (> 7 m) — khung thành trống.
func goal_open(t: int) -> bool:
	var g: MPlayer = teams[t].gk()
	return g == null or g.pos.distance_to(own_goal(t)) > 7.0

## Xoạc người cản cú sút vào khung thành trống: trúng → bóng bật sang 2 bên, nằm 1 s; hụt → nằm 1.4 s.
func _slide_block(q: MPlayer) -> bool:
	var sk := _slide_skill(q)
	q.ground_kind = "slide"
	q.ground_dir = (ball.pos - q.pos).normalized()
	q.vel = q.ground_dir * 6.0
	dbgc("slide_block_try")
	if rng.randf() < clampf(0.38 + sk * 0.3 + q.tv("block"), 0.2, 0.85):
		q.ground_t = 1.0
		dbgc("slide_block")
		q.st["blk"] += 1
		var gl := tf(q.team, ball.pos).x < 5.0
		_fx("text", "Goal-line clearance!" if gl else "Last-ditch slide!", q.pos, q.team)
		_ev("block", q.team, ("%s xoạc người phá bóng trên vạch vôi!" if gl else "%s xoạc người chặn cú sút vào khung thành trống!") % q.short, q)
		var spd := ball.vel.length()
		var v0 := ball.vel.normalized() if spd > 0.1 else Vector2.RIGHT
		_deflect(q, 0.5)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		ball.vel = v0.rotated(side * rng.randf_range(0.9, 1.7)) * maxf(3.0, spd * 0.5)
		return true
	q.ground_t = 1.4
	q.kick_cd = 0.4
	dbgc("slide_block_miss")
	return false

## Đồng đội nhận bóng sau cú xoạc chuẩn: gần nhất trong 18 m quanh điểm xoạc, đối thủ gần nhất cách ≥ 3 m.
func _slide_mate(o: MPlayer, at: Vector2) -> MPlayer:
	var best: MPlayer = null
	var bd := 18.0
	for q: MPlayer in teams[o.team].on_pitch():
		if q == o or q.is_gk or q.ground_t > 0.0:
			continue
		var d := q.pos.distance_to(at)
		if d >= bd:
			continue
		var free := 99.0
		for r: MPlayer in teams[1 - o.team].on_pitch():
			free = minf(free, r.pos.distance_to(q.pos))
		if free >= 3.0:
			bd = d
			best = q
	return best

## Ăn vạ: cầu thủ tuyến trên vừa bị cướp bóng nằm sân đòi phạt (không lùi về phòng ngự); Gamesmanship hay ăn vạ hơn, đôi khi thẻ vàng.
func _appeal(c: MPlayer) -> void:
	if not Cfg.APPEAL or c.ground_t > 0.0 or c.sent_off:
		return
	if not (Brain.FWD_ROLES.has(c.role) or ["AMF", "LMF", "RMF"].has(c.role)):
		return
	if rng.randf() >= 0.12 + c.tv("gamesman") * 2.0:
		return
	c.ground_t = rng.randf_range(1.6, 2.8)
	c.ground_kind = "appeal"
	c.ground_dir = c.face
	c.vel *= 0.3
	dbgc("appeal")
	_fx("text", "Appeals for a foul!", c.pos, c.team)
	_ev("info", c.team, "%s nằm sân ăn vạ đòi phạt — không lùi về phòng ngự" % c.short, c)
	if rng.randf() < 0.06:
		c.yellow += 1
		teams[c.team].stats["yc"] += 1
		_ev("foul", c.team, "%s bị thẻ vàng vì ăn vạ 🟨" % c.short, c)
		if c.yellow >= 2:
			_send_off(c)

func _tackle(o: MPlayer, c: MPlayer, slide: bool) -> void:
	o.tackle_cd = 1.0
	o.st["tkl"] += 1
	c.st["drb"] += 1
	var att := c.e("dri") * 0.35 + c.e("bal") * 0.25 + c.e("tpo") * 0.25 + c.e("phy") * 0.15
	var df := o.e("bwi") * 0.45 + o.e("daw") * 0.25 + o.e("phy") * 0.15 + o.e("agg") * 0.15
	var to_o := (o.pos - c.pos).normalized()
	var fdot := c.face.dot(to_o)
	var behind := fdot < -0.3
	# Ngữ cảnh pha rê: xoay người thoát (bị áp từ sau/cạnh) · lao vào hậu vệ · đối mặt sát chậm
	var ctx := "turn" if fdot < 0.3 else ("run" if c.vel.length() > 4.5 else "close")
	var dtr := _dribble_traits(c, ctx)
	var bonus := 0.0
	for tid in dtr:
		bonus += float((Traits.DEFS[tid]["hooks"] as Dictionary).get("takeon", 0.0))
	bonus = minf(0.1, bonus)
	if ctx == "turn":
		bonus += c.tv("shield")
	var pw := Cfg.TACKLE_BASE + (df - att) * 0.012 - bonus
	if behind:
		pw -= 0.08
	if slide:
		pw += 0.05
	# Vừa qua 1 người: mất thăng bằng → người thứ 2 dễ đoạt (trừ cầu thủ rê bóng đỉnh cao)
	var chain := time - c.beat_t < 1.4
	if chain:
		var elite := clampf(((c.e("dri") + c.e("bal") + c.e("acc")) / 3.0 - 84.0) / 8.0, 0.0, 1.0)
		pw += 0.22 * (1.0 - elite)
	pw = clampf(pw, 0.08, 0.88)
	var pf := Cfg.FOUL_BASE + (o.e("agg") - 60.0) * 0.0012 - (o.e("daw") - 70.0) * 0.001 + c.tv("gamesman")
	if behind:
		pf += 0.1
	if slide:
		pf += 0.05
	if teams[o.team].has_adv("tight_marking"):
		pf += 0.03
	pf = clampf(pf, 0.02, 0.4)
	# Trong vòng cấm hậu vệ vào bóng rất thận trọng
	if in_box(o.team, c.pos):
		pf *= 0.15
	var r := rng.randf()
	if r < pf:
		_foul(o, c)
		return
	if r < pf + pw:
		o.st["tkl_ok"] += 1
		teams[o.team].stats["tkl"] += 1
		if teams[o.team].gegen_active(time) or o.mode == MPlayer.PRESS:
			teams[o.team].stats["press_win"] += 1
		_appeal(c)
		if rng.randf() < 0.55 and not slide:
			ball.owner = null
			_take_possession(o)
		else:
			ball.owner = null
			ball.last_touch = o
			ball.kicker = o
			ball.kind = "loose"
			var dirv := (c.pos - o.pos).normalized().rotated(rng.randf_range(-1.0, 1.0))
			ball.vel = dirv * rng.randf_range(3.0, 7.0)
			ball.pos = c.pos
			ball.path_dirty = true
			c.kick_cd = 0.4
			o.kick_cd = 0.15
	else:
		# Qua người thành công
		c.st["drb_ok"] += 1
		teams[c.team].stats["drb_ok"] += 1
		o.stun = 0.8
		c.vel += c.face * 1.2
		var pressed := _pressed_by(c, o)
		if chain:
			_fx("text", "Beat 2 players!", c.pos, c.team)
		elif pressed:
			_fx("text", "Press beaten!", c.pos, c.team)
		if pressed:
			_press_escape(c, "drb")
		c.beat_t = time
		Flair.after_takeon(self, c, o, ctx, dtr)
		# Huy hiệu: chỉ trait đúng ngữ cảnh pha rê, tối đa 1 lần / 5 s mỗi cầu thủ, 1 lần / 2 s toàn sân
		if not dtr.is_empty() and time - c.fx_t > 5.0 and time - _drb_fx_t > 2.0:
			c.fx_t = time
			_drb_fx_t = time
			_trait_fx(c, String(dtr[rng.randi() % dtr.size()]), true)

## Người cầm bóng đang bị pressing rát: người tranh bóng / ≥ 1 đối thủ gần đang ở chế độ áp sát (hoặc gegenpress), và
## ≥ 2 đối thủ trong 4.5 m hoặc độ ép ≥ 0.6.
func _pressed_by(c: MPlayer, o: MPlayer = null) -> bool:
	var D: MTeam = teams[1 - c.team]
	var near := 0
	var hunting := D.gegen_active(time) or (o != null and o.mode == MPlayer.PRESS)
	for q: MPlayer in D.on_pitch():
		var dd := q.pos.distance_to(c.pos)
		if dd < 4.5:
			near += 1
			if q.mode == MPlayer.PRESS:
				hunting = true
	return hunting and (near >= 2 or pressure(c) >= 0.6)

func _press_escape(p: MPlayer, kind: String) -> void:
	esc_log.append([time, p.team, kind, p])
	if Cfg.PRESS_GAP:
		# Người áp sát quanh đó bị bỏ lại: mất nhịp xoay người (nhanh nhẹn xoay nhanh hơn), không áp sát lại ngay
		var D: MTeam = teams[1 - p.team]
		var beaten := 0
		for q: MPlayer in D.on_pitch():
			if q.mode == MPlayer.PRESS and q.pos.distance_to(p.pos) < 7.0:
				q.wait = maxf(q.wait, clampf(0.75 - (q.e("acc") + q.e("bal") - 150.0) * 0.006, 0.35, 0.8))
				q.press_ban = time + 1.5
				beaten += 1
		# Đội vừa thoát: phản công nhanh khi bỏ lại cả cụm ép (≥ 2 người) hoặc phía trước còn ≤ 5 người cản
		# (đội ép đã dâng nhiều người lên, sau lưng trống)
		var T: MTeam = teams[p.team]
		var ahead := 0
		var pf := tf(p.team, p.pos).x
		for q: MPlayer in D.on_pitch():
			if not q.is_gk and tf(p.team, q.pos).x > pf:
				ahead += 1
		if not T.counter_active(time) and pf < 75.0 and (beaten >= 2 or ahead <= 5):
			T.counter_until = time + 4.0
			T.counter_kind = "quick"
			T.stats["counters"] += 1
			dbgc("press_gap_counter")
	p.st["press_esc"] = int(p.st.get("press_esc", 0)) + 1
	teams[p.team].stats["press_esc"] = int(teams[p.team].stats.get("press_esc", 0)) + 1
	dbgc("press_esc_" + kind)

func _gk_smother(gk: MPlayer, c: MPlayer) -> void:
	gk.tackle_cd = 1.2
	var pw := 0.35 + (gk.e("gre") - c.e("dri")) * 0.01
	if rng.randf() < pw:
		ball.owner = null
		_take_possession(gk)
		gk.gk_hands = true
		gk.decide_cd = 1.4
		Brain.roll_buildup(self, teams[gk.team])
		_ev("save", gk.team, "%s lao ra ôm gọn bóng trong chân %s!" % [gk.short, c.short], gk)

## Phạm lỗi chiến thuật được không: ngoài vòng cấm nhà, khu giữa sân (30–75 m từ khung thành người phạm lỗi), đối thủ đang phản công
## hoặc người cầm bóng đã vượt qua o (gần khung thành o hơn), phía sau còn ≤ 4 đồng đội (cầu thủ ngoài sân gần khung thành hơn bóng).
func _cynical_ok(o: MPlayer, c: MPlayer) -> bool:
	var cf := tf(o.team, c.pos).x
	if cf < 30.0 or cf > 75.0 or in_box(o.team, c.pos):
		return false
	var beaten := tf(o.team, o.pos).x > cf + 0.5
	if not (teams[c.team].counter_active(time) or beaten):
		return false
	var behind := 0
	for q: MPlayer in teams[o.team].on_pitch():
		if q != o and not q.is_gk and tf(o.team, q.pos).x < cf:
			behind += 1
	return behind <= 4

func _foul(o: MPlayer, c: MPlayer, cynical := false, reckless := false) -> void:
	o.st["fouls"] += 1
	teams[o.team].stats["fouls"] += 1
	var pen := in_box(o.team, c.pos)
	var counter_stop: bool = teams[c.team].counter_active(time) or tf(c.team, c.pos).x > 70.0
	var py := 0.1 + (0.18 if counter_stop else 0.0) + (o.e("agg") - 60.0) * 0.002
	if reckless:
		py += 0.2   # xoạc từ sau lưng
	if cynical:
		py = 0.85
		dbgc("tac_foul")
		_fx("text", "Tactical foul!", c.pos, o.team)
	var card := ""
	if rng.randf() < py:
		o.yellow += 1
		teams[o.team].stats["yc"] += 1
		card = " 🟨"
		if o.yellow >= 2:
			card = " 🟥 (2 thẻ vàng)"
	if c.tv("gamesman") > 0.0:
		_trait_fx(c, "gamesmanship", true)
	if Cfg.ADVANTAGE and not pen and not cynical and o.yellow < 2 and _advantage_ok(o, c):
		_ev("foul", o.team, "%s phạm lỗi với %s%s — trọng tài cho hưởng lợi thế" % [o.short, c.short, card], o)
		adv = {"team": c.team, "pos": c.pos, "t": time}
		_fx("text", "Advantage!", c.pos, c.team)
		dbgc("loi_the")
		# Người bị phạm lỗi loạng choạng nhưng vẫn giữ bóng; người phạm lỗi mất nhịp
		c.vel *= 0.55
		o.stun = maxf(o.stun, 0.6)
		return
	_ev("foul", o.team, ("%s kéo người dừng pha phản công của %s%s" if cynical else "%s phạm lỗi với %s%s") % [o.short, c.short, card], o)
	ball.owner = null
	if o.yellow >= 2:
		_send_off(o)
	if pen:
		_ev("penalty", c.team, "PHẠT ĐỀN cho %s!" % teams[c.team].name, c)
		_fx("banner", "PHẠT ĐỀN!", c.pos, c.team)
		_set_restart("penalty", c.team, wf(c.team, Cfg.L - Cfg.PEN_D, 0.0), Cfg.DEAD_FREEKICK + 1.0)
	else:
		_foul_restart(c.team, c.pos)

## Đá phạt: quả nguy hiểm (gần khung thành) dàn xếp + còi; phạt thường xa khung thành đặt bóng đá luôn.
func _foul_restart(t: int, pos: Vector2) -> void:
	if Cfg.FK_FLOW and tf(t, pos).x < Cfg.FK_FLOW_X:
		_set_restart("freekick", t, pos, Cfg.DEAD_FK_FLOW)
		restart["routine"] = true
	else:
		_set_restart("freekick", t, pos, Cfg.DEAD_FREEKICK)

## Có cho hưởng lợi thế không: người bị phạm lỗi đứng vững giữ bóng (thăng bằng + tì đè + che bóng) VÀ pha bóng đáng giá hơn
## quả đá phạt — đang phản công, hoặc ở phần sân đối phương mà không bị vây (≤ 1 đối thủ khác trong 5 m). Gần vòng cấm
## (quả phạt nguy hiểm) chỉ cho lợi thế khi không còn ai áp sát.
func _advantage_ok(o: MPlayer, c: MPlayer) -> bool:
	var keep := clampf(0.3 + (c.e("bal") - 70.0) * 0.012 + (c.e("phy") - 70.0) * 0.006 + c.tv("shield") * 2.0, 0.15, 0.75)
	if rng.randf() > keep:
		return false
	var f := tf(c.team, c.pos).x
	var near := 0
	for q: MPlayer in teams[o.team].on_pitch():
		if q != o and q.pos.distance_to(c.pos) < 5.0:
			near += 1
	if teams[c.team].counter_active(time):
		return near <= 1
	if f < 45.0:
		return false
	if f > 75.0:
		return near == 0
	return near <= 1

## Theo dõi lợi thế: đội được hưởng mất bóng trong ADV_WINDOW s → quay lại thổi phạt chỗ cũ; quá hạn → lợi thế đã thành.
func _check_advantage() -> void:
	var t := int(adv["team"])
	var el := time - float(adv["t"])
	if ball.owner != null and ball.owner.team != t:
		var pos: Vector2 = adv["pos"]
		adv = {}
		if el < Cfg.ADV_WINDOW:
			_fx("text", "Back for the free kick", pos, t)
			dbgc("loi_the_quay_lai")
			_foul_restart(t, pos)
		return
	if el >= Cfg.ADV_WINDOW:
		dbgc("loi_the_thanh")
		adv = {}

func _send_off(p: MPlayer) -> void:
	var T: MTeam = teams[p.team]
	p.sent_off = true
	p.on = false
	T.stats["rc"] += 1
	if p.slot >= 0 and p.slot < T.xi.size():
		T.xi[p.slot] = null
	p.slot = -1
	p.pos = Vector2(Cfg.L * 0.5, -4.0)
	_rebuild_on()
	_fx("banner", "THẺ ĐỎ! %s" % p.short, p.pos, p.team)
	if ball.owner == p:
		ball.owner = null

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
	if clock >= end_sec and (phase == DEAD or (ball.owner != null and not in_att_box(ball.owner.team, ball.pos)) or (ball.owner == null and ball.kind != "shot")):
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
					_ev("tired", T.idx, "🥵 Trợ lý: %s đã đuối sức (thể lực %d) — chạy chậm, dễ mất bóng. Nên thay người." % [p.short, int(p.stamina)], p)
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
					_ev("trait", p.team, "%s bùng nổ trong vai siêu dự bị!" % p.short, p)
			if not nw.is_empty():
				p.refresh()
		if not spirit.is_empty():
			_ev("trait", T.idx, "%s bị dẫn — Fighting Spirit bừng lên: %s" % [T.short, ", ".join(spirit)])
			spirit.clear()
		if T.auto_subs or T.auto_tactics:
			Manager.think(self, T, m)
	if half == 1 and m == 45 and added[0] > 0 and fx_once("added1"):
		_ev("info", -1, "Bù giờ hiệp 1: %d phút" % added[0])
	if half == 2 and m == 90 and fx_once("added2"):
		# Trọng tài bù thêm thời gian bị câu giờ (làm tròn phút, tối đa 3 phút)
		var wsec := 0.0
		for T: MTeam in teams:
			wsec += T.waste_sec * 2700.0 / Cfg.HALF_SECONDS
		var wmin := roundi(wsec / 60.0)
		added[1] += mini(3, wmin)
		_ev("info", -1, "Bù giờ hiệp 2: %d phút" % added[1] + ("" if wmin == 0 else " (có %d phút vì câu giờ)" % mini(3, wmin)))

var _once := {}
func fx_once(k: String) -> bool:
	if _once.has(k):
		return false
	_once[k] = true
	return true

func _half_time() -> void:
	phase = HALFTIME
	pause_request = "halftime"
	_ev("info", -1, "Hết hiệp 1: %s %d - %d %s" % [teams[0].short, teams[0].score, teams[1].score, teams[1].short])
	for T: MTeam in teams:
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
	_ev("info", -1, "Bắt đầu hiệp 2")

func _full_time() -> void:
	phase = FULLTIME
	pause_request = "fulltime"
	_ev("info", -1, "Hết giờ: %s %d - %d %s" % [teams[0].short, teams[0].score, teams[1].score, teams[1].short])
	for T: MTeam in teams:
		for p: MPlayer in T.squad:
			if p.used:
				Ratings.finalize(self, p)

# ─── Pha trận: đoạt / mất bóng ────────────────────────────────────────────────

func _on_regain(t: int, p: MPlayer) -> void:
	var T: MTeam = teams[t]
	T.regain_t = time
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
			_ev("counter", t, Commentary.pick(self, "counter", ["%s đoạt bóng và chuyển sang phản công!", "%s có khoảng trống sau khi giành bóng — cơ hội phản công.", "%s lập tức đẩy nhịp tấn công sau khi lấy lại bóng."], [T.short]), p)
		if time - T.last_banner_t > 6.0:
			T.last_banner_t = time
			if start == "quick":
				_fx("banner", "⚡ PHẢN CÔNG NHANH — %s" % T.short, p.pos, t)
			else:
				_fx("banner", "🚀 PHẢN CÔNG BÓNG DÀI — %s" % T.short, p.pos, t)
	else:
		T.counter_until = -99.0

func _on_lost(t: int) -> void:
	var T: MTeam = teams[t]
	T.lost_t = time
	T.counter_until = -99.0
	if T.has_adv("gegenpress") or (String(T.tac["style"]) == "possession" and float(T.tac["press"]) >= 7.0):
		T.gegen_until = time + 4.0
		if T.has_adv("gegenpress") and time - T.last_banner_t > 8.0 and tf(t, ball.pos).x > 45.0:
			T.last_banner_t = time
			_fx("banner", "🔥 GEGENPRESS — %s" % T.short, ball.pos, t)

# ─── Đá bóng (vật lý cú chạm) ─────────────────────────────────────────────────

func _release(p: MPlayer, kind: String, intended: MPlayer) -> void:
	ball.reset_aero()
	ball.owner = null
	ball.kicker = p
	ball.last_touch = p
	ball.kind = kind
	ball.intended = intended
	ball.kick_time = time
	ball.flair_tag = ""
	ball.hist.clear()
	ball.path_dirty = true
	ball.freekick = false
	p.kick_cd = 0.35
	p.gk_hands = false
	p.hold_t = 0.0
	ball.est_p = -1.0
	ball.calib_kind = ""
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
		ball.offside = offside_players(p) if kind != "throw" and kind != "gk_kick" else []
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
					_fx("text", "Blocked!", q.pos, q.team)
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
					_fx("text", "Charged down!", q.pos, q.team)
					_ev("block", q.team, "%s chặn cú phá bóng của thủ môn %s!" % [q.short, p.short], q)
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
	if BallStyles.enabled(self):
		var motion := BallStyles.ground(self, p, _kick_origin(p).distance_to(tgt), v0, sp, kind)
		v0 = motion.x
		sp = motion.y
	err_deg *= 1.0 + Cfg.TIRED_ERR * p.tired() * (2.0 if Cfg.TIRED_TECH else 1.0)
	var org := _kick_origin(p)
	var dirv := (tgt - org)
	if dirv.length() < 0.1:
		dirv = p.face
	dirv = dirv.normalized()
	if sp != 0.0:
		dirv = BallStyles.bend_dir(org, tgt, v0, 0.0, 0.0, sp, 6.0) if BallStyles.enabled(self) else MBall.bend_dir(org, tgt, v0, 0.0, 0.0, sp, 6.0)
	dirv = dirv.rotated(deg_to_rad(rng.randfn(0.0, err_deg)) if err_deg > 0.0 else 0.0)
	ball.pos = org
	ball.z = 0.0
	ball.vel = dirv * v0
	ball.vz = 0.0
	ball.spin = sp * (1.0 + rng.randfn(0.0, 0.1)) if sp != 0.0 else 0.0
	ball.curl_tag = ""
	ball.target = tgt
	_release(p, kind, intended)
	Flair.pass_touch(self, p, tgt, kind, origin_face)
	BallStyles.ground_label(self, p, kind)

## Bóng bổng: bay tới `tgt` sau `flight` giây, chạm đất (hoặc ở độ cao z_end).
func kick_lofted(p: MPlayer, tgt: Vector2, flight: float, kind: String, intended: MPlayer, err_deg := 0.0, dist_err := 0.0, z_end := 0.0, sp := 0.0) -> void:
	err_deg *= 1.0 + Cfg.TIRED_ERR * p.tired() * (2.0 if Cfg.TIRED_TECH else 1.0)
	dist_err *= 1.0 + Cfg.TIRED_ERR * p.tired() * (2.0 if Cfg.TIRED_TECH else 1.0)
	var org := _kick_origin(p)
	var dv := tgt - org
	var d := dv.length()
	var dirv := dv.normalized() if d > 0.1 else p.face
	var dd := d * (1.0 + (rng.randfn(0.0, dist_err) if dist_err > 0.0 else 0.0))
	var T := maxf(flight, 0.3)
	if Flair.enabled(self):
		sp = Flair.air_spin(p, d, T, sp, kind)
	sp = BallStyles.air(self, p, d, T, sp, kind)
	var lv := MBall.solve_launch(maxf(dd, 0.5), T, 0.1, z_end)
	if sp != 0.0 and d > 0.1:
		dirv = BallStyles.bend_dir(org, org + dirv * dd, lv.x, lv.y, 0.1, sp, T + 0.3) if BallStyles.enabled(self) else MBall.bend_dir(org, org + dirv * dd, lv.x, lv.y, 0.1, sp, T + 0.3)
	if err_deg > 0.0:
		dirv = dirv.rotated(deg_to_rad(rng.randfn(0.0, err_deg)))
	ball.pos = org
	ball.z = 0.1
	ball.vel = dirv * lv.x
	ball.vz = lv.y
	ball.spin = sp * (1.0 + rng.randfn(0.0, 0.1)) if sp != 0.0 else 0.0
	ball.curl_tag = ""
	ball.target = tgt
	_release(p, kind, intended)
	Flair.air_label(self, p, kind, sp, T)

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
			err *= 1.32 - float(p.d.get("wfa", 1)) * 0.09
		var ft := tf(t, p.pos)
		if absf(ft.y) > 10.0 and p.tv("curl") > 0.0:
			err *= 1.0 - p.tv("curl")
		# Bấm bóng khi thủ môn lao ra
		if opp_gk != null and p.tv("chip") > 0.0 and opp_gk.pos.distance_to(p.pos) < 7.0 and dist < 16.0:
			err *= 0.7
			aim_z = 1.6
			spd *= 0.7
			was_chip = true
			_trait_fx(p, "chipShotControl", true)
		# Đối mặt thủ môn, không ai làm phiền: có thời gian chọn góc — người dứt điểm giỏi bình tĩnh hơn hẳn
		if Cfg.CLEAN_1V1 and dist < 18.0 and press < 0.2 and clean_through(p):
			err *= lerpf(1.0, 0.6, clampf((fin - 70.0) / 25.0, 0.0, 1.0))
			dbgc("sut_1v1")
	# Đuối sức: dứt điểm kém chính xác hơn
	err *= 1.0 + Cfg.TIRED_ERR * 0.75 * p.tired() * (2.0 if Cfg.TIRED_TECH else 1.0)
	# Sút cứa lòng (finesse): nhắm ra ngoài cột xa rồi xoáy vào trong — phụ thuộc chỉ số Độ xoáy + trait
	var shot_style := forced_style if BallStyles.enabled(self) and ["knuckle", "rising", "dipping"].has(forced_style) else ""
	if shot_style == "" and not was_chip:
		shot_style = BallStyles.choose(self, p, kind, dist, press)
	if was_chip and BallStyles.enabled(self):
		shot_style = "chip"
	var sp := 0.0
	var ctag := ""
	if kind == "shot" and shot_style == "" and dist > 13.0 and dist < 26.0:
		var cur := p.e("cur")
		var pref := clampf((cur - 62.0) / 30.0, 0.0, 1.0) * 0.45 + p.tv("curl") * 1.0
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
				err *= (0.74 if tri else 0.66) - cur / 300.0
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
	# Tuyệt chiêu (Drive / Tiger / Eagle / Twin Shot / Skylab) đổi cú sút
	var sx := {"spd": spd, "err": err, "aim_z": aim_z, "sp": sp, "dip": 0.0, "id": ""}
	Specials.shot(self, p, kind, dist, sx)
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
		vz0 = MBall.solve_vz_motion(spd, org.distance_to(aim), z0, aim_z, 0.0, float(plan["knuckle"]), float(plan["lift"]), BallStyles.shot_phase(self, p))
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
			_fx("text", "CỨA LÒNG", p.pos, p.team)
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
	_ev("shot", t, Commentary.pick(self, "shot_" + kind, ["%s dứt điểm từ %.0f m!", "%s tung cú sút ở cự ly %.0f m.", "Cơ hội cho %s — dứt điểm từ %.0f m!"], [p.short, dist]), p)
	ball.special = String(sx["id"])
	ball.dip = float(sx["dip"])
	if kind == "freekick":
		ball.freekick = true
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
	return clampf((3.2 - nd) / 2.6, 0.0, 1.0) + 0.12 * maxf(0.0, cnt - 1)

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
	ball.reset_aero()
	ball.flair_tag = ""
	for player: MPlayer in on:
		player.flair.clear()
	phase = DEAD
	adv = {}
	if dur < 0.0:
		dur = {"throw": Cfg.DEAD_THROW, "corner": Cfg.DEAD_CORNER, "goalkick": Cfg.DEAD_GOALKICK,
			"freekick": Cfg.DEAD_FREEKICK, "kickoff": Cfg.DEAD_KICKOFF, "penalty": Cfg.DEAD_FREEKICK}.get(kind, 2.0)
	var waste := false
	if ["throw", "goalkick", "freekick", "corner"].has(kind) and t >= 0 and wasting(t):
		waste = true
		teams[t].waste_sec += dur
		dur *= 2.0
		if fx_once("waste%d" % t):
			_ev("info", t, "⏱ %s bắt đầu câu giờ" % teams[t].short)
		if rng.randf() < 0.35:
			_fx("text", "Time wasting!", pos, t)
	restart = {"kind": kind, "team": t, "pos": pos, "timer": dur, "dur0": dur, "taker": null, "indirect": indirect, "teleport": false, "waste": waste,
		"offside": offside}
	ball.owner = null
	ball.spin = 0.0
	ball.curl_tag = ""
	ball.hist.clear()
	ball_pass_open = false
	if kind != "kickoff":
		ball.pos = pos
		ball.vel = Vector2.ZERO
		ball.z = 0.0
		ball.vz = 0.0
	ball.kind = ""
	ball.offside = []
	for p: MPlayer in on:
		p.mode = MPlayer.SET
		p.gk_hands = false
		p.run_t = 0.0
	if kind == "corner":
		teams[t].stats["corners"] += 1
	for T: MTeam in teams:
		_apply_subs(T)
	_rebuild_on()
	Brain.set_piece(self)

func _step_dead(dt: float) -> void:
	var r := restart
	r["timer"] = float(r["timer"]) - dt
	var kind := String(r["kind"])
	if kind == "kickoff" and float(r["timer"]) <= 0.0 and not bool(r["teleport"]):
		r["teleport"] = true
		_kickoff_setup(int(r["team"]), false)
		r["timer"] = Cfg.DEAD_KICKOFF
		return
	var gkick := kind == "goalkick"
	for p: MPlayer in on:
		p.urg = 0.75
		# Phát bóng lên: ai còn xa vị trí thì chạy nhanh về (đối thủ rời vòng cấm, trung vệ tách rộng)
		if gkick and p.pos.distance_to(p.target) > 8.0:
			p.urg = 0.95
		# Vừa bị thổi việt vị: đội phạm lỗi còn xa vị trí → chạy nhanh về dàn lại đội hình
		if Cfg.OFFSIDE_BACK and bool(r.get("offside", false)) and p.team != int(r["team"]) and p.pos.distance_to(p.target) > 8.0:
			p.urg = 0.88
		# Người thực hiện chạy nhanh ra đặt bóng (không đi bộ ra cột cờ trong khi cả đội đã đứng chờ)
		if p == r.get("taker") and p.pos.distance_to(ball.pos) > 3.0:
			p.urg = 1.0
		var tb := ball.pos - p.pos
		if tb.length() > 0.1:
			p.face = p.face.lerp(tb.normalized(), 0.2).normalized()
	for p: MPlayer in on:
		_move(p, dt)
	_separate()
	var tk: MPlayer = r["taker"]
	if tk == null or not tk.on:
		Brain.set_piece(self)
		tk = r["taker"]
	if tk == null:
		return
	tk.target = ball.pos - (goal_pos(tk.team) - ball.pos).normalized() * 0.6
	var ready := tk.pos.distance_to(ball.pos) < 1.4
	# Ném biên nhanh: người ném đã tới, có đồng đội trống → ném luôn không chờ dàn xếp
	if kind == "throw" and ready and float(r["timer"]) > 0.0 and Cfg.DEAD_THROW - float(r["timer"]) > 0.45 and not bool(r.get("waste", false)) \
			and not bool(r.get("long_throw", false)) and Carrier.quick_throw_target(self, tk) != null:
		r["quick"] = true
		_execute_restart()
		return
	# Phát bóng lên: chờ đối thủ rời vòng cấm (luật) + đồng đội vào vị trí triển khai, tối đa thêm GK_SET_MAX giây
	if gkick and Cfg.BUILDUP and ready and float(r["timer"]) <= 0.0 and float(r["timer"]) > -Cfg.GK_SET_MAX and not _goalkick_set(int(r["team"])):
		return
	# Đá phạt nhanh: đội muốn đá nhanh (tung 1 lần theo lối chơi) → canh 0.6–2.2 s, đối thủ lùi ra + có đồng đội trống thì đá luôn
	if Cfg.SET_SLOW and kind == "freekick" and ready:
		if not r.has("quick_want"):
			var st := String(teams[tk.team].tac["style"])
			r["quick_want"] = tf(tk.team, ball.pos).x <= 70.0 and rng.randf() < (0.5 if st == "quick_counter" else (0.35 if st == "possession" else 0.25)) and not bool(r.get("waste", false))
		var since := float(r.get("dur0", Cfg.DEAD_FREEKICK)) - float(r["timer"])
		if bool(r["quick_want"]) and since > 0.5 and since < 2.2 and _quick_fk_ok(tk):
			r["quick"] = true
			_fx("text", "Quick free kick!", tk.pos, tk.team)
			dbgc("da_phat_nhanh")
			_execute_restart()
			return
	# Dàn xếp: chờ 2 đội vào vị trí → còi → đá (ném biên / phát bóng lên không cần còi, chỉ chờ dàn xong)
	if Cfg.SET_SLOW and float(r["timer"]) <= 0.0 and ready:
		var routine := bool(r.get("routine", false))
		var whistle := ["corner", "freekick", "penalty", "kickoff"].has(kind) and not routine
		if not r.has("set_t"):
			if not routine and float(r["timer"]) > -Cfg.SET_MAX_EXTRA and not _set_ready(tk):
				return
			r["set_t"] = time
			if whistle:
				_fx("whistle", "", ball.pos, -1)
				dbgc("coi")
		if time - float(r["set_t"]) < (Cfg.SET_WHISTLE if whistle else 0.25):
			return
	if float(r["timer"]) <= 0.0 and (ready or float(r["timer"]) < -2.5):
		if not ready:
			tk.pos = ball.pos - (goal_pos(tk.team) - ball.pos).normalized() * 0.6
		_execute_restart()

## 2 đội đã vào vị trí bóng chết (tối đa 2 người còn cách đích > 3 m, không tính TM và người đá).
func _set_ready(tk: MPlayer) -> bool:
	var off := 0
	for p: MPlayer in on:
		if p == tk or p.is_gk:
			continue
		if p.pos.distance_to(p.target) > 3.0:
			off += 1
			if off > 2:
				return false
	return true

## Đá phạt nhanh được không lúc này: đối thủ đã lùi khỏi bóng (≥ 5 m), có đồng đội trống 6–22 m.
func _quick_fk_ok(tk: MPlayer) -> bool:
	if nearest_opp_dist(tk.team, ball.pos) < 5.0:
		return false
	for q: MPlayer in teams[tk.team].on_pitch():
		if q == tk or q.is_gk:
			continue
		var d := q.pos.distance_to(tk.pos)
		if d > 6.0 and d < 22.0 and nearest_opp_dist(q.team, q.pos) > 5.0:
			return true
	return false

func _goalkick_set(t: int) -> bool:
	for o: MPlayer in teams[1 - t].on_pitch():
		if in_box(t, o.pos):
			return false
	var off := 0
	for p: MPlayer in teams[t].on_pitch():
		if not p.is_gk and p.pos.distance_to(p.target) > 4.0:
			off += 1
	return off <= 2

func _execute_restart() -> void:
	var r := restart
	var tk: MPlayer = r["taker"]
	var kind := String(r["kind"])
	phase = PLAY
	if kind == "corner" or kind == "freekick":
		sp_t = time
	for p: MPlayer in on:
		p.mode = MPlayer.SHAPE
		p.stun = 0.0
	ball.owner = tk
	ball.last_touch = tk
	poss_team = tk.team
	tk.mode = MPlayer.CARRY
	tk.face = (goal_pos(tk.team) - tk.pos).normalized() if kind != "throw" else (Vector2(ball.pos.x, Cfg.CY) - tk.pos).normalized()
	for T: MTeam in teams:
		Brain.update_team(self, T)
	Carrier.restart_action(self, tk, kind, bool(r["indirect"]))
	restart = {}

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

func _apply_subs(T: MTeam) -> void:
	if T.pending.is_empty():
		return
	for pr in T.pending:
		var o: MPlayer = pr[0]
		var n: MPlayer = pr[1]
		if not o.on or n.used:
			continue
		var si := o.slot
		o.on = false
		o.subbed_off = true
		o.slot = -1
		n.on = true
		n.used = true
		n.sub_min = minute()
		n.stamina = 100.0
		n.pos = o.pos
		n.prev = n.pos
		n.mode = o.mode
		n.target = o.target
		_assign_slot(T, n, si)
		T.bench.erase(n)
		T.subs_used += 1
		_ev("sub", T.idx, "🔁 %s: %s vào thay %s" % [T.short, n.short, o.short], n)
		var tr_new := n.refresh_traits(T.score < teams[1 - T.idx].score, float(minute()))
		if tr_new.has("superSub"):
			_trait_fx(n, "superSub", true)
			_ev("trait", T.idx, "%s là siêu dự bị — mọi chỉ số tăng!" % n.short, n)
		n.refresh()
	T.pending = []
	_apply_captain(T)
	if T.auto_tactics:
		Manager.after_subs(self, T)

func swap_slots(t: int, a: MPlayer, b: MPlayer) -> void:
	var T: MTeam = teams[t]
	var sa := a.slot
	var sb := b.slot
	if sa < 0 or sb < 0:
		return
	_assign_slot(T, a, sb)
	_assign_slot(T, b, sa)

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
	var old_xi_size := T.xi.size()
	T.xi = []
	T.xi.resize(sl.size())
	var placed := {}
	for si in sl.size():
		var ci: int = int(lu[si])
		if ci >= 0 and ci < cur.size() and not placed.has(ci):
			_assign_slot(T, cur[ci], si)
			placed[ci] = true
	# Đội thiếu người (thẻ đỏ): bỏ trống slot thấp ưu tiên nhất
	if cur.size() < old_xi_size:
		pass
	if log:
		_ev("tactic", t, "📋 %s đổi sơ đồ sang %s" % [T.short, String(Tac.FORMATIONS[fm]["name"])])
	_rebuild_on()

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
