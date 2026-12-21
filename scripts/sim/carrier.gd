class_name Carrier
extends RefCounted

## ═══════════════════════════════════════════════════════════════════════════
## NGƯỜI CẦM BÓNG — mỗi lần quyết định chấm điểm mọi phương án:
##   U = P(thành công) × Giá trị(vị trí mới) − P(mất bóng) × Thiệt hại × Hệ số rủi ro (lối chơi)
## Giá trị = Match.threat() (thang ~xG). Lối chơi đội nhân giá trị từng loại (short/lofted/
## through/cross/carry) + đổi hệ số rủi ro + nhịp suy nghĩ → cùng 1 cầu thủ chơi khác hẳn
## khi đổi chiến thuật. Trait cộng thêm vào độ chính xác / điểm ưu tiên.
## ═══════════════════════════════════════════════════════════════════════════

const COMPOSED_PS := {"Orchestrator": 0.35, "Creative Playmaker": 0.3, "Classic No. 10": 0.3,
	"Deep-Lying Forward": 0.15, "Hole Player": 0.1, "Box To Box": 0.05}

## Độ điềm tĩnh khi cầm bóng (0..1.2): chuyền + quan sát + giữ bóng + playstyle kiến thiết. Kroos/Modrić ≈ 1.
static func composure(p: MPlayer) -> float:
	var c := (p.e("lpa") * 0.35 + p.e("lof") * 0.15 + p.e("oaw") * 0.2 + p.e("tpo") * 0.15 + p.e("bct") * 0.15 - 72.0) / 18.0
	c += float(COMPOSED_PS.get(p.ps, 0.0))
	return clampf(c, 0.0, 1.2)

static func update(m: Match, p: MPlayer, dt: float) -> void:
	p.mode = MPlayer.CARRY
	p.decide_cd -= dt
	p.hold_t += dt
	if p.gk_hands:
		p.target = p.pos
		p.urg = 0.2
		p.carry_tag = "Ôm bóng"
		if p.decide_cd <= 0.0:
			decide(m, p, false, false, true)
		return
	if p.is_gk and m.try_sweep_clear(p):
		return
	# Đang giữ nhịp mà bị áp sát → xử lý ngay
	if p.decide_cd > 0.0 and p.carry_tag != "" and m.pressure(p) > 0.3:
		p.decide_cd = 0.0
	if p.decide_cd > 0.0:
		p.target = p.carry_to
		return
	decide(m, p)

static func _sig(x: float) -> float:
	return 1.0 / (1.0 + exp(-x))

static func _exec(p: MPlayer, d: float, press: float, stat: String, k: float) -> float:
	var sv := p.e(stat)
	# Đuối sức → phán đoán kém: ước lượng khả năng của mình lệch về lúc còn sung (tự tin quá mức) → vẫn thử đường khó, hỏng nhiều hơn
	if Cfg.TIRED_TECH and p.base.has(stat):
		sv = lerpf(sv, float(p.base[stat]), 0.6 * p.tired())
	return clampf(1.0 - d * (1.08 - sv / 100.0) * k * (1.0 + press * 0.9), 0.3, 0.99)

## Thiệt hại khi mất bóng = nguy hiểm đối thủ có được + mất luôn giá trị pha bóng hiện tại.
static var _here := 0.0
static func _cost(m: Match, p: MPlayer, pos: Vector2, exposure: float) -> float:
	return m.threat(1 - p.team, pos) * exposure + 0.004 + _here * 0.8

## Xác suất đường chuyền sệt không bị cắt.
static func _lane_ground(m: Match, p: MPlayer, tgt: Vector2, v0: float, d: float) -> float:
	var P := 1.0
	var dirv := (tgt - p.pos) / maxf(d, 0.01)
	var nolook := p.tv("nolook")
	for o: MPlayer in m.teams[1 - p.team].on_pitch():
		var rel: Vector2 = o.pos - p.pos
		var along := rel.dot(dirv)
		if along < -1.0 or along > d + 1.0:
			continue
		var perp := absf(rel.cross(dirv))
		if perp > 12.0:
			continue
		var s := clampf(along, 0.6, maxf(0.6, d - 1.2))
		var tball := MBall.ground_time(s, v0)
		if tball < 0.0:
			tball = 9.0
		var reach := Cfg.CONTROL_R + o.tv("intercept")
		var to := o.react * 0.6 + nolook + o.time_to(maxf(0.0, perp - reach))
		var pi := 1.0 / (1.0 + exp((to - tball) * 5.0 + 0.5))
		P *= 1.0 - pi * 0.7
	return P

## Đường chuyền sệt VẨY CONG (đường cong bậc 2 qua điểm điều khiển `ctrl`) — vòng qua người chắn.
static func _lane_curve(m: Match, p: MPlayer, tgt: Vector2, v0: float, d: float, ctrl: Vector2) -> float:
	var P := 1.0
	var nolook := p.tv("nolook")
	for o: MPlayer in m.teams[1 - p.team].on_pitch():
		if o.pos.distance_to((p.pos + tgt) * 0.5) > d * 0.5 + 12.0:
			continue
		var reach := Cfg.CONTROL_R + o.tv("intercept")
		var best_m := 99.0
		for i in range(1, 10):
			var t := float(i) / 10.0
			var bp := p.pos * (1.0 - t) * (1.0 - t) + ctrl * 2.0 * (1.0 - t) * t + tgt * t * t
			var tball := MBall.ground_time(d * t * 1.04, v0)
			if tball < 0.0:
				tball = 9.0
			var to := o.react * 0.6 + nolook + o.time_to(maxf(0.0, o.pos.distance_to(bp) - reach))
			best_m = minf(best_m, to - tball)
		var pi := 1.0 / (1.0 + exp(best_m * 5.0 + 0.5))
		P *= 1.0 - pi * 0.7
	return P

## Thử vẩy cong 2 phía; trả [P_lane tốt nhất, độ xoáy, có phải trivela]. Cần Độ xoáy >= 68.
static func _try_curl(m: Match, p: MPlayer, tgt: Vector2, v0: float, d: float, p_straight: float) -> Array:
	var banana := BallStyles.enabled(m) and BallStyles.banana_eligible(p, d)
	if p.e("cur") < 68.0 or d < 12.0 or p_straight > (0.985 if banana else 0.92):
		return [p_straight, 0.0, false]
	var natural := -1.0 if String(p.d.get("foot", "R")) == "R" else 1.0
	var dirn := (tgt - p.pos) / d
	var tb := MBall.ground_time(d, v0)
	var v_avg := d / maxf(tb, 0.2) if tb > 0.0 else v0 * 0.7
	var min_x := minf(0.5, p.pos.x)
	var max_x := maxf(Cfg.L - 0.5, p.pos.x)
	var min_y := minf(0.5, p.pos.y)
	var max_y := maxf(Cfg.W - 0.5, p.pos.y)
	var res := [p_straight, 0.0, false]
	for sd in [-1.0, 1.0]:
		var bulge := clampf(d * 0.18, 3.0, 8.0) if banana else clampf(d * 0.1, 1.5, 4.5)
		var ctrl := (p.pos + tgt) * 0.5 + dirn.rotated(PI * 0.5) * float(sd) * bulge * 2.0
		var in_bounds := true
		for i in range(1, 10):
			var t := float(i) / 10.0
			var bp := p.pos * (1.0 - t) * (1.0 - t) + ctrl * 2.0 * (1.0 - t) * t + tgt * t * t
			if bp.x <= 0.0 or bp.x >= Cfg.L or bp.y <= 0.0 or bp.y >= Cfg.W or bp.x < min_x or bp.x > max_x or bp.y < min_y or bp.y > max_y:
				in_bounds = false
				break
		if not in_bounds:
			continue
		var pl := _lane_curve(m, p, tgt, v0, d, ctrl)
		var ssign := -float(sd)
		var tri := ssign != natural
		if tri and not (p.tv("curl") > 0.0 or p.e("cur") >= 85.0):
			continue
		pl *= 0.9 + p.e("cur") * 0.001
		if tri:
			pl *= 0.93
		if pl > float(res[0]) + (0.02 if banana else 0.05) or (banana and pl >= 0.9 and float(res[1]) == 0.0 and pl >= p_straight - 0.015):
			res = [pl, ssign * MBall.spin_for_bulge(bulge, d, v_avg) / Cfg.SPIN_GROUND, tri]
	return res

## Bóng bổng: chỉ bị chặn sát chân người chuyền.
static func _lane_air(m: Match, p: MPlayer) -> float:
	var P := 1.0
	for o: MPlayer in m.teams[1 - p.team].on_pitch():
		var dd: float = o.pos.distance_to(p.pos)
		if dd < 2.0:
			P *= 0.75 + dd * 0.1
	return P

## Tranh chấp tại điểm nhận (chuyền vào chân).
static func _recv_contest(m: Match, q: MPlayer, tgt: Vector2, tb: float) -> float:
	var mo := 99.0
	for o: MPlayer in m.teams[1 - q.team].on_pitch():
		mo = minf(mo, o.react * 0.5 + _tt(o, tgt, 1.0))
	var tq := _tt(q, tgt, 0.5)
	var t_arr := maxf(tb, tq)
	return _sig((mo - t_arr) * 4.0 + 1.2)

## Tranh chấp bóng chọc khe / bóng bổng vào khoảng trống. Hậu vệ phải xoay người.
static func _space_contest(m: Match, q: MPlayer, tgt: Vector2, t_ball: float, t_recv: float, aerial: bool) -> float:
	var mo := 99.0
	var best_o: MPlayer = null
	var own_dir := (m.own_goal(1 - q.team) - tgt).normalized()
	for o: MPlayer in m.teams[1 - q.team].on_pitch():
		var turn := 0.22 if o.face.dot(own_dir) < -0.2 else 0.0
		var t := o.react * 0.6 + turn + _tt(o, tgt, 1.8 if o.is_gk else 1.1)
		if t < mo:
			mo = t
			best_o = o
	var t_eff := maxf(t_ball, t_recv)
	var x := (mo - t_eff) * 3.5 - 0.65
	if aerial:
		x += 0.75
	if aerial and best_o != null and mo < t_eff + 0.6:
		x += (Brain._aerial_score(q) - Brain._aerial_score(best_o)) * 0.02
	return _sig(x)

## Thời gian cầu thủ tới cách `tgt` `r` mét — tính đà đang chạy khi bật RECV_FIX (cả người nhận lẫn hậu vệ, cho công bằng).
static func _tt(p: MPlayer, tgt: Vector2, r: float) -> float:
	var d := maxf(0.0, p.pos.distance_to(tgt) - r)
	if Cfg.RECV_FIX and Cfg.RECV_EST and d > 0.0:
		return p.time_to_v(d, (tgt - p.pos).normalized())
	return p.time_to(d)

static func _recv_quality(m: Match, q: MPlayer, tgt: Vector2) -> float:
	var nd := m.nearest_opp_dist(q.team, tgt)
	return 0.72 + 0.28 * clampf(nd / 6.0, 0.0, 1.0)

## Chuyền sệt vào đà chạy: lực theo tốc độ lúc tới chân (bị ép → mạnh như cũ), điểm nhắm = vị trí người nhận sau đúng thời gian
## bóng bay (lặp 3 lần vì lực / thời gian phụ thuộc cự ly), đón trước tối đa PASS_LEAD_MAX m, trong sân.
static func _lead_pass(m: Match, p: MPlayer, q: MPlayer, press: float) -> Array:
	var tgt := q.pos + q.vel * 0.45
	var v0 := 8.0
	for it in 3:
		var d := p.pos.distance_to(tgt)
		v0 = _pass_v0(d, press)
		if q.vel.length() < 2.5:
			break
		var tb := MBall.ground_time(d, v0)
		if tb < 0.0:
			break
		var lead := q.vel * tb * 0.9
		if lead.length() > Cfg.PASS_LEAD_MAX:
			lead = lead.normalized() * Cfg.PASS_LEAD_MAX
		tgt = q.pos + lead
		tgt.x = clampf(tgt.x, 1.0, Cfg.L - 1.0)
		tgt.y = clampf(tgt.y, 1.0, Cfg.W - 1.0)
	return [tgt, _pass_v0(p.pos.distance_to(tgt), press)]

## Lực chuyền sệt: bóng tới chân ~7–10 m/s (ngắn nhẹ, dài chắc hơn) theo mô hình lăn (hãm a + k·v²); đang bị ép → mạnh như cũ.
static func _pass_v0(d: float, press: float) -> float:
	var old := clampf(7.5 + d * 0.42, 8.0, 24.0)
	if press >= 0.5:
		return old
	var va := clampf(6.5 + d * 0.08, 7.0, 10.0)
	var a := Cfg.ROLL_DECEL
	var k := Cfg.AIR_DRAG
	var v02 := ((a + k * va * va) * exp(2.0 * k * d) - a) / k
	return clampf(sqrt(maxf(v02, 1.0)), 8.0, old)

## Giá trị người nhận bóng ở biên 1/3 cuối đang trống: ~ giá trị 1 quả tạt sắp tới (Cfg.WIDE_FREE). 0 nếu không phải biên / bị kèm.
static func _wide_value(m: Match, q: MPlayer, tgt: Vector2, S: Dictionary, box_n: int) -> float:
	if not Cfg.WIDE_FREE:
		return 0.0
	var f := m.tf(q.team, tgt)
	if f.x < 62.0 or f.x > 100.0 or absf(f.y) < 16.0:
		return 0.0
	var free := clampf((m.nearest_opp_dist(q.team, tgt) - 4.0) / 8.0, 0.0, 1.0)
	if free <= 0.0:
		return 0.0
	var cross_q := clampf(0.8 + (q.e("lof") - 70.0) * 0.01 + q.tv("cross") + q.tv("early_cross"), 0.6, 1.4)
	return m.threat(q.team, m.wf(q.team, Cfg.L - 9.0, 0.0)) * 0.2 * free * sqrt(float(S["cross"])) * (0.7 + 0.15 * minf(float(box_n), 3.0)) * cross_q

static func _through_dir(m: Match, p: MPlayer, q: MPlayer) -> Vector2:
	var g := (m.goal_pos(p.team) - q.pos).normalized()
	# Người đang chạy phối hợp: chọc vào hướng chạy của họ (vượt qua điểm hẹn)
	if Cfg.COMBOS and q.run_t > 0.0 and q.run_kind != "":
		var beyond := m.wf(p.team, q.run_spot.x + 6.0, q.run_spot.y)
		var rd := beyond - q.pos
		if rd.length() > 1.0:
			return (rd.normalized() * 0.7 + g * 0.3).normalized()
	var straight := (m.goal_pos(p.team) - m.own_goal(p.team)).normalized()
	var v := g.lerp(straight, 0.55)
	if q.run_t > 0.0:
		v += Vector2(0, q.run_side * 0.25 * float(m.teams[p.team].dir))
	# Chọc vào đà chạy: người đang chạy chỗ → theo hướng tới ĐIỂM ĐÍCH họ đang chạy tới (không theo vận tốc tức thời —
	# đang chạy chéo / sắp đổi hướng thì bóng vào chân hậu vệ); người khác đang lao lên → pha nhẹ hướng chạy
	if Cfg.PASS_LEAD:
		var intent := q.shape_target - q.pos
		if (q.mode == MPlayer.RUN or q.late_t > 0.0) and intent.length() > 3.0 and intent.normalized().dot(g) > 0.0:
			v = v.normalized() * 0.45 + intent.normalized() * 0.55
		elif q.vel.length() > 4.0 and q.vel.normalized().dot(g) > 0.4:
			v = v.normalized() * 0.7 + q.vel.normalized() * 0.3
	return v.normalized()

# ─── Quyết định ───────────────────────────────────────────────────────────────

static var _bt_pen := false
static var _bt_pos := Vector2.ZERO
static var _bt_fwd := Vector2.RIGHT

# Chỉ ưu tiên dứt điểm khi có góc nhìn khung thành, không sút xuyên hậu vệ.
static func finish_window(m: Match, p: MPlayer, dist: float, xg: float) -> bool:
	if not m.gameplay_v2 or p.is_gk or dist > 18.5 or xg < 0.08:
		return false
	var goal := m.goal_pos(p.team)
	var forward := absf(goal.x - p.pos.x)
	if forward < dist * 0.64:
		return false
	var keeper: MPlayer = m.teams[1 - p.team].gk()
	var empty := keeper == null or (m.goal_open(1 - p.team) and m._point_line_dist(keeper.pos, p.pos, goal) > 3.0)
	# Một-hai đã hoàn tất: tránh chuyền qua lại lần nữa ngay sát vòng cấm.
	var returned := p.pair_n >= 1 and m.time - p.got_t < 2.0
	var received := p.got_from != "" and m.time - p.got_t < 1.0
	var range_m := 18.5 if returned else (16.5 if received else 14.0)
	if not empty and (dist > range_m or xg < (0.10 if returned else 0.12)):
		return false
	for q: MPlayer in m.teams[1 - p.team].on_pitch():
		if not q.is_gk and (q.pos - p.pos).dot(goal - p.pos) > 0.0 and m._point_line_dist(q.pos, p.pos, goal) < 0.95:
			return false
	return true

static func _better_assist(m: Match, opt: Dictionary, xg: float) -> bool:
	if opt.get("k") not in ["pass", "cutback", "through"] or float(opt["P"]) < 0.72:
		return false
	var q: MPlayer = opt["q"]
	var target: Vector2 = opt["tgt"]
	if m.nearest_opp_dist(q.team, target) < 2.0:
		return false
	return m.shot_xg(q, target, m.pressure(q)) * float(opt["P"]) > xg + 0.08

static func decide(m: Match, p: MPlayer, allow_carry := true, allow_shot := true, gk_mode := false, one_touch_only := false) -> bool:
	if one_touch_only:
		allow_carry = false
	_rng = m.rng
	_bt_pos = p.pos
	_bt_fwd = (m.goal_pos(p.team) - p.pos).normalized()
	# Nhận bóng quay lưng mà hậu vệ vẫn dính sau lưng (≤ 3.5 m phía khung thành đối phương, tối đa 2.5 s): khó chơi lên phía trước
	_bt_pen = false
	if Cfg.HALF_TURN and not p.turned and not gk_mode and p.have_t < 2.5:
		for o: MPlayer in m.teams[1 - p.team].on_pitch():
			var rel := o.pos - p.pos
			if rel.length() < 3.5 and rel.dot(_bt_fwd) > 0.0:
				_bt_pen = true
				break
	var T: MTeam = m.teams[p.team]
	var S: Dictionary = T.style()
	var counter := T.counter_active(m.time)
	var ckind := T.counter_kind
	var press := m.pressure(p)
	var me := m.tf(p.team, p.pos)
	var risk := float(S["risk"]) * (0.72 if counter else 1.0)
	var ahead := 0
	for q: MPlayer in T.on_pitch():
		if not q.is_gk and m.tf(p.team, q.pos).x > me.x:
			ahead += 1
	var exposure := 1.3 if ahead >= 7 else 1.0
	_here = m.threat(p.team, p.pos)
	var cost_here := _cost(m, p, p.pos, exposure)
	var retain := float(S["retain"])
	# Tâm thế HLV máy: dồn ép / tất tay → chuyền mạo hiểm hơn, ít giữ bóng; giữ tỉ số / tử thủ → an toàn, giữ bóng nhiều hơn
	if Cfg.AI_ADAPT and Cfg.AI_CARRIER and T.mentality != 0:
		risk *= 1.0 - 0.06 * float(T.mentality)
		retain *= maxf(0.2, 1.0 - 0.15 * float(T.mentality))
	# 1/3 cuối sân: chấp nhận rủi ro để tạo cơ hội (kể cả đội kiểm soát bóng)
	if me.x > 70.0:
		var k3 := clampf((me.x - 70.0) / 15.0, 0.0, 1.0)
		risk *= lerpf(1.0, 0.6, k3)
		retain *= lerpf(1.0, 0.35, k3)
	var best := {"u": -INF, "k": "hold"}
	# Thủ môn triển khai: tách phương án ngắn / dài để bám kế hoạch của đội (Brain.roll_buildup)
	var gk_short := {"u": -INF}
	var gk_long := {"u": -INF}
	# Giữ nhịp: có khoảng trống + cầu thủ điềm tĩnh → không vội trả ngang, dẫn bóng chậm chờ đồng đội chạy chỗ
	var nd := m.nearest_opp_dist(p.team, p.pos)
	var room := clampf((nd - 5.0) / 6.0, 0.0, 1.0)
	# Cách mép sân gần nhất (biên dọc / vạch cuối sân nhà)
	var edge := minf(Cfg.W * 0.5 - absf(me.y), me.x)
	# Câu giờ: đang dẫn cuối trận, bóng ở 1/3 cuối → dắt về góc cờ, ôm bóng ở đó (không áp dụng nếu đang băng xuống trống gôn)
	var breakaway := not gk_mode and m.breakaway_open(p)
	var waste := not gk_mode and not breakaway and me.x > 72.0 and m.wasting(p.team)
	var corner := m.wf(p.team, Cfg.L - 1.5, (signf(me.y) if absf(me.y) > 1.0 else 1.0) * 31.0)
	var in_corner := waste and me.x > 90.0 and absf(me.y) > 20.0
	var comp := composure(p)
	var calm := 0.0
	if not counter and not gk_mode and me.x > 18.0 and me.x < 82.0:
		calm = room * comp * (1.25 if String(T.tac["style"]) == "possession" else 1.0)
	# Ban bật: vừa nhận bóng (< 0.6 s) ở vùng chơi 1 chạm → chuyền ngắn được cộng nhịp, không "giữ nhịp" chờ
	var rhythm := 1.0
	if Cfg.QUICK_COMBO and not gk_mode and not counter and p.have_t < 0.6 and one_touch_side(m, p):
		rhythm = 1.1 + (0.06 if T.has_adv("tiki_taka") else 0.0) + p.tv("one_touch") * 0.1
		calm = 0.0
	if breakaway:
		calm = 0.0
		if p.pos.distance_to(m.goal_pos(p.team)) > 14.0:
			rhythm = 1.0
	var developing := 0
	for q2: MPlayer in T.on_pitch():
		if q2.mode == MPlayer.RUN or q2.late_t > 0.0:
			developing += 1
	var opp_line := m.offside_line_f(p.team)
	# Người chuyền nhìn vạch việt vị có sai số (tầm nhìn + chuyền dài kém thì sai nhiều) → có khi chuyền cho người đang việt vị
	var offs_mis := 0.0
	if Cfg.OFFSIDE_REAL:
		offs_mis = Cfg.OFFSIDE_MISJ * clampf(1.1 - ((p.e("oaw") + p.e("lpa")) * 0.5 - 60.0) / 40.0, 0.3, 1.1)
	var ogk: MPlayer = m.teams[1 - p.team].gk()
	var space_behind := (m.tf(p.team, ogk.pos).x if ogk != null else Cfg.L) - opp_line
	var box_n := 0
	for q: MPlayer in T.on_pitch():
		if m.in_att_box(p.team, q.pos):
			box_n += 1
	# Chuỗi Golden Combi đang chạy: phương án chuyền tốt nhất cho người cùng cặp (ép chọn ở cuối)
	var gc_q: MPlayer = null if gk_mode else Specials.gc_partner(m, p)
	var gc_min := 0.05
	if gc_q == null and not gk_mode and not counter:
		gc_q = Specials.gc_open(m, p, press)
		gc_min = 0.35
	var gc_best := {}
	# Vừa nhận từ ai (trả ngược ngay khi không bị ép trông như 2 người chuyền qua lại vô nghĩa).
	# Vùng triển khai: không bị ép thì hạn chế trả lại; 1/3 cuối thì trả lại ngay chính là phối hợp 1-2.
	# Đã qua lại 1 lần (A→B→A) thì lần thứ 3 bị phạt nặng ở mọi vùng — 2 người đá qua lại quanh 1 người áp sát trông rất hề
	var back_id := p.got_from if Cfg.SPREAD and m.time - p.got_t < 3.0 else ""
	var back_k := 1.0
	if back_id != "":
		if p.pair_n >= 1:
			back_k = 0.45
		elif me.x < 55.0:
			back_k = lerpf(0.55, 0.92, clampf(press * 1.5, 0.0, 1.0))
	# Chờ người băng vào khe / người thứ 3 tới gần điểm hẹn rồi mới chọc (người cầm bóng có thời gian)
	var wait_run: MPlayer = null
	if Cfg.COMBOS and press < 0.35 and not counter and not gk_mode:
		for q2: MPlayer in T.on_pitch():
			if q2.run_t > 0.0 and (q2.run_kind == "gap" or q2.run_kind == "third") and m.time >= q2.run_go_t \
					and q2.pos.distance_to(m.wf(p.team, q2.run_spot.x, q2.run_spot.y)) > 7.0:
				wait_run = q2
	# Phía có bóng bị dồn ép (≥2 đối thủ trong 14 m) → chuyển cánh sang bên trống được thưởng
	var crowd := 0
	if Cfg.SPREAD:
		for o: MPlayer in m.teams[1 - p.team].on_pitch():
			if o.pos.distance_to(p.pos) < 14.0:
				crowd += 1

	# ── Sút ── (chấm điểm trước, so sánh ở CUỐI khi đã biết phương án thay thế tốt nhất)
	var shot_opt := {}
	var shot_u := -INF
	var drive_in := false
	var xg_now := 0.0
	var gdist := p.pos.distance_to(m.goal_pos(p.team))
	if allow_shot and not gk_mode:
		var xg := m.shot_xg(p, p.pos, press)
		xg_now = xg
		if xg >= Cfg.XG_SHOOT_MIN:
			var mult := float(S["shot"])
			if gdist <= 16.0:
				# Bản năng dứt điểm trong vòng cấm: có cơ hội là sút, không rê thêm
				mult *= 1.3
				if p.group() == "FW":
					mult *= 1.1
				mult *= 1.0 + p.ps_val("box") * 0.1 + p.ps_val("run") * 0.05
			elif gdist <= 24.0:
				mult *= 1.15
			else:
				mult *= 0.8
			mult *= Specials.shot_mult(p, gdist)
			if gdist > 20.0:
				mult *= 1.0 + p.tv("long_shot") * 1.6 + (0.15 if p.tv("power_shot") > 0.0 else 0.0) + (p.e("kpw") - 80.0) * 0.01
			shot_u = xg * mult - (1.0 - xg) * 0.004
			shot_opt = {"k": "shot", "xg": xg}
			# Đối mặt thủ môn từ xa mà TM chưa lao tới: dẫn bóng vào gần rồi mới sút (siêu sao không vội sút từ 18 m)
			if Cfg.CLEAN_1V1 and allow_carry and gdist > 11.0 and gdist < 30.0 and press < 0.2 and m.clean_through(p) \
					and (ogk == null or ogk.pos.distance_to(p.pos) > 7.0):
				shot_u *= 0.55
				drive_in = true

	var finish := allow_shot and not shot_opt.is_empty() and finish_window(m, p, gdist, xg_now)
	# ── Chuyền ──
	for q: MPlayer in T.on_pitch():
		if q == p:
			continue
		var qf := m.tf(p.team, q.pos)
		var d0 := p.pos.distance_to(q.pos)
		if d0 < 4.0 or d0 > 65.0:
			continue
		if q.is_gk and (me.x > 38.0 or gk_mode):
			continue
		if qf.x > opp_line + 0.1 + offs_mis and qf.x > Cfg.L * 0.5:
			continue
		var fwd_gain := qf.x - me.x
		# 1) Chuyền sệt vào chân
		if d0 <= 40.0:
			var tgt := q.pos + q.vel * 0.45
			var d := p.pos.distance_to(tgt)
			var v0 := clampf(7.5 + d * 0.42, 8.0, 24.0)
			if Cfg.PASS_LEAD and not gk_mode:
				var lv := _lead_pass(m, p, q, press)
				tgt = lv[0]
				d = p.pos.distance_to(tgt)
				v0 = float(lv[1])
			var tb := MBall.ground_time(d, v0)
			if tb > 0.0:
				var lane := _lane_ground(m, p, tgt, v0, d)
				var cv: Array = [lane, 0.0, false] if gk_mode else _try_curl(m, p, tgt, v0, d, lane)
				var P := float(cv[0]) * _recv_contest(m, q, tgt, tb) * _exec(p, d, press, "gcl" if gk_mode else "lpa", 0.010)
				var V := m.threat(p.team, tgt) * _recv_quality(m, q, tgt) * float(S["short"])
				V = maxf(V, _wide_value(m, q, tgt, S, box_n) * float(S["short"]))
				if counter and fwd_gain > 5.0:
					V *= 1.15
				if absf(m.tf(p.team, tgt).y) > 18.0:
					V *= float(S["wide"])
				var gain := (V + retain) * Specials.pass_mult(p, q) * _combo_mult(m, p, q, P, false)
				if rhythm > 1.0 and d < 24.0:
					gain *= rhythm
				# Đang chờ người chạy tới điểm hẹn: không chuyền vào chân người đó giữa đường
				if q == wait_run:
					gain *= 0.6
				# Trả lại cho người vừa chuyền đang băng lên = 1-2, không phải chuyền qua lại
				if back_id != "" and q.id == back_id and not (q.run_kind == "wall" and q.run_t > 0.0):
					gain *= back_k
				if crowd >= 2 and absf(m.tf(p.team, tgt).y - me.y) > 22.0 and m.nearest_opp_dist(p.team, tgt) > 9.0:
					gain *= 1.25
				var lkp1 := Linkup.pass_bonus(T, p, q, "pass", false, absf(m.tf(p.team, tgt).y - me.y))
				gain *= float(lkp1["mult"])
				var u := P * gain - (1.0 - P) * _cost(m, p, tgt, exposure) * risk
				if calm > 0.0 and fwd_gain < 3.0:
					u -= calm * 0.004
				var opt := {"k": "pass", "q": q, "tgt": tgt, "v0": v0, "P": P, "spin": cv[1], "tri": cv[2], "link": lkp1["link"], "err_k": float(lkp1["err_k"])}
				_take(best, u, opt)
				if q == gc_q and (gc_best.is_empty() or u > float(gc_best["u"])):
					gc_best = opt.duplicate()
					gc_best["u"] = u
				if gk_mode:
					_take(gk_short, u, opt)
		# 2) Chọc khe sệt
		if not q.is_gk and not gk_mode and (fwd_gain > -2.0) and (q.group() != "DF" or q.ps_val("overlap") > 0.0 or q.mode == MPlayer.RUN):
			var dirv := _through_dir(m, p, q)
			for L in [6.0, 11.0, 16.0]:
				var tgt := q.pos + dirv * float(L)
				var tgf := m.tf(p.team, tgt)
				if tgf.x > 101.0 or absf(tgf.y) > 32.0:
					continue
				var d := p.pos.distance_to(tgt)
				if d > 46.0 or d < 6.0:
					continue
				var t_recv := 0.1 + (q.time_to_v(float(L), dirv.normalized()) if Cfg.RECV_FIX else q.time_to(float(L)))
				var t_ball := maxf(t_recv - 0.1, d / 24.0 + 0.1)
				var v0 := MBall.ground_v0_for(d, t_ball)
				if v0 > 25.0:
					v0 = 25.0
				var tb := MBall.ground_time(d, v0)
				if tb < 0.0:
					continue
				var pe := minf(0.99, _exec(p, d, press, "lpa", 0.012) + p.tv("through") * 0.5)
				var lane2 := _lane_ground(m, p, tgt, v0, d)
				var cv2 := _try_curl(m, p, tgt, v0, d, lane2)
				var P := float(cv2[0]) * _space_contest(m, q, tgt, tb, t_recv, false) * pe
				var V := m.threat(p.team, tgt) * 1.1 * float(S["through"]) * (1.0 + p.tv("through")) * PlayerID.post_dance_pass_mult(m, p)
				if counter:
					V *= 1.3 if ckind == "quick" else 1.12
				var lkp2 := Linkup.pass_bonus(T, p, q, "through", true, absf(tgf.y - me.y))
				V *= float(lkp2["mult"])
				var u := P * (V + retain) * Specials.pass_mult(p, q) * _combo_mult(m, p, q, P, true) - (1.0 - P) * _cost(m, p, tgt, exposure) * risk
				var opt2 := {"k": "through", "q": q, "tgt": tgt, "v0": v0, "P": P, "spin": cv2[1], "tri": cv2[2], "link": lkp2["link"], "err_k": float(lkp2["err_k"])}
				_take(best, u, opt2)
				if q == gc_q and (gc_best.is_empty() or u > float(gc_best["u"])):
					gc_best = opt2.duplicate()
					gc_best["u"] = u
		# 3) Chuyền bổng: vào chân, hoặc PHẤT VÀO KHOẢNG TRỐNG cho người bứt tốc (canh thời gian bay khớp đường chạy)
		var over_top_lk := String(Linkup.pair_for(T, p, q).get("family", "")) == "over_top"
		if d0 > (13.0 if over_top_lk else 16.0) and not q.is_gk:
			var spots: Array = [[q.pos + q.vel * 0.9, false]]
			# Phất vào khoảng trống chỉ khi: đang chạy chỗ, phản công bóng dài, hoặc đứng trên vai hậu vệ cuối mà sau lưng còn rộng
			var direct := float(S["behind"]) >= 0.8
			var on_shoulder := direct and (q.group() == "FW" or ["LMF", "RMF", "LWB", "RWB"].has(q.role)) and qf.x > opp_line - 4.0 and space_behind >= 15.0
			var runner := (fwd_gain > 6.0 and (q.mode == MPlayer.RUN or on_shoulder or (counter and ckind == "long"))) or (over_top_lk and fwd_gain > 4.0)
			if runner:
				var rdir := _through_dir(m, p, q)
				for L in [12.0, 18.0]:
					spots.append([q.pos + rdir * float(L), true])
			for spot in spots:
				var tg: Vector2 = spot[0]
				var space: bool = spot[1]
				var tgf := m.tf(p.team, tg)
				if tgf.x > 100.0 or absf(tgf.y) > 32.5 or tgf.x < 2.0:
					continue
				var d := p.pos.distance_to(tg)
				if d > 62.0:
					continue
				var dl := maxf(0.0, q.pos.distance_to(tg) - 0.5)
				var t_recv := 0.15 + q.time_to(dl)
				var flight := 0.9 + d * 0.045
				if space:
					# Bóng rơi đúng lúc người chạy tới (không bắt đứng chờ), trong giới hạn lực phất
					flight = clampf(t_recv - 0.1, 0.75 + d * 0.028, flight + 0.6)
				if p.tv("low_loft") > 0.0:
					flight = maxf(0.7 + d * 0.025, flight * 0.85)
				var stat := "gcl" if gk_mode else "lof"
				var pe := minf(0.98, _exec(p, d, press, stat, 0.0125) + p.tv("lofted") + (p.tv("gk_dist") if gk_mode else 0.0))
				var P := _lane_air(m, p) * _space_contest(m, q, tg, flight, t_recv, true) * pe
				var V := m.threat(p.team, tg) * (1.0 + 0.18 * p.tv("long_ball_exp"))
				if not space:
					V = maxf(V, _wide_value(m, q, tg, S, box_n))
				if space:
					# Phất vào khoảng trống: mỗi lối chơi một thiên hướng (Kiểm soát ít, Phản công bóng dài nhiều)
					V *= float(S["behind"])
				else:
					V *= pow(float(S["lofted"]), 1.5) * _recv_quality(m, q, tg) * 0.9
				if String(T.tac["style"]) == "long_ball" and q.ps_val("target") > 0.0 and not space:
					V *= 1.25
				if counter and ckind == "long" and tgf.x > me.x + 15.0:
					V *= 1.45
				var gainl := (V + retain) * Specials.pass_mult(p, q) * _combo_mult(m, p, q, P, space)
				if not space and crowd >= 2 and absf(tgf.y - me.y) > 22.0 and m.nearest_opp_dist(p.team, tg) > 9.0:
					gainl *= 1.25
				var lkp3 := Linkup.pass_bonus(T, p, q, "lofted", space, absf(tgf.y - me.y))
				gainl *= float(lkp3["mult"])
				var u := P * gainl - (1.0 - P) * _cost(m, p, tg, exposure) * risk
				var optl := {"k": "lofted", "q": q, "tgt": tg, "flight": flight, "P": P, "space": space, "link": lkp3["link"], "err_k": float(lkp3["err_k"])}
				_take(best, u, optl)
				# Phất bổng ngắn cho trung vệ ở góc vòng cấm trông rất gượng → phương án NGẮN của TM chỉ tính chuyền sệt / lăn tay
				if gk_mode and tgf.x > 35.0:
					_take(gk_long, u, optl)
		# 4) Tạt
		var early := me.x > 57.0 and absf(me.y) > 15.0 and (p.tv("early_cross") > 0.0 or String(T.tac["style"]) == "out_wide")
		var in_zone := not gk_mode and ((me.x > 68.0 and absf(me.y) > 11.0) or early)
		if in_zone and qf.x > 81.0 and absf(qf.y) < 17.0:
			var tgt := q.pos + q.vel * 0.8
			var d := p.pos.distance_to(tgt)
			var flight := 0.75 + d * 0.022
			var t_recv := q.time_to(maxf(0.0, q.pos.distance_to(tgt) - 0.6))
			var pe := minf(0.97, _exec(p, d, press, "lof", 0.011) + p.tv("cross"))
			var P := _lane_air(m, p) * _space_contest(m, q, tgt, flight, t_recv, true) * pe
			var V := m.threat(p.team, tgt) * 0.62 * float(S["cross"]) * (1.0 + p.tv("cross")) * (0.75 + Brain._aerial_score(q) / 300.0)
			if Cfg.SETPIECE_REAL:
				V *= Cfg.CROSS_K
			if T.has_adv("centering_targets"):
				V *= 1.15
			V *= 1.0 + 0.15 * maxf(0.0, float(box_n) - 1.0)
			var lkp4 := Linkup.pass_bonus(T, p, q, "cross", false, absf(m.tf(p.team, tgt).y - me.y))
			V *= float(lkp4["mult"])
			var u := P * (V + retain) - (1.0 - P) * _cost(m, p, tgt, exposure) * risk
			_take(best, u, {"k": "cross", "q": q, "tgt": tgt, "flight": flight, "P": P, "link": lkp4["link"], "err_k": float(lkp4["err_k"])})
		# 5) Căng ngang sệt tuyến 2 (Cutback): sâu sát biên ngang → chuyền sệt nhanh ngược ra chấm phạt đền / mép vòng cấm
		if Cfg.CUTBACK and not gk_mode and me.x > 85.5 and absf(me.y) > 10.5:
			if qf.x >= 83.5 and qf.x <= 99.5 and absf(qf.y) <= 12.0 and qf.x <= me.x + 2.5:
				var dc_raw := p.pos.distance_to(q.pos)
				if dc_raw >= 4.5 and dc_raw <= 26.0:
					var tgt := q.pos + q.vel * 0.26
					tgt.x = clampf(tgt.x, 2.0, Cfg.L - 2.0)
					tgt.y = clampf(tgt.y, 2.0, Cfg.W - 2.0)
					var d := p.pos.distance_to(tgt)
					var v0 := clampf(12.5 + d * 0.42, 13.5, 19.5)
					var tb := MBall.ground_time(d, v0)
					if tb > 0.0:
						var P := _lane_ground(m, p, tgt, v0, d) * _recv_contest(m, q, tgt, tb) * minf(0.98, _exec(p, d, press, "lpa", 0.012) + p.tv("one_touch") * 0.04 + p.tv("cross") * 0.12)
						if P >= 0.42:
							var open_q := m.nearest_opp_dist(p.team, tgt)
							var V := m.threat(p.team, tgt) * 1.28 * (1.18 if open_q > 2.2 else 0.90)
							if qf.x >= 87.0 and qf.x <= 96.5 and absf(qf.y) <= 7.5:
								V *= 1.15
							if ["possession", "quick_counter"].has(String(T.tac["style"])) or T.has_adv("tiki_taka"):
								V *= 1.12
							var lkp5 := Linkup.pass_bonus(T, p, q, "cutback", false, absf(m.tf(p.team, tgt).y - me.y))
							V *= float(lkp5["mult"])
							var u := P * (V + retain) - (1.0 - P) * _cost(m, p, tgt, exposure) * risk
							_take(best, u, {"k": "cutback", "q": q, "tgt": tgt, "v0": v0, "P": P, "link": lkp5["link"], "err_k": float(lkp5["err_k"])})

	# ── Dắt bóng ──
	if allow_carry and not gk_mode:
		if not finish and not one_touch_only and not breakaway and not waste and not (gdist < 15.0 and xg_now >= 0.14) and PlayerID.try_start(m, p):
			return true
		var gdir := (m.goal_pos(p.team) - p.pos).normalized()
		var dsp := p.dribble_speed()
		for ang in [0.0, 0.5, -0.5, 1.1, -1.1, 1.8, -1.8]:
			var dirv := gdir.rotated(float(ang))
			var L := 5.0
			var pt := p.pos + dirv * L
			if pt.x < 1.5 or pt.x > Cfg.L - 1.5 or pt.y < 1.5 or pt.y > Cfg.W - 1.5:
				continue
			var tc := L / dsp
			var pk := 1.0
			var skill := clampf(1.0 - (p.e("dri") - 70.0) * 0.01 - p.tv("takeon") * 2.0, 0.45, 1.3)
			for o: MPlayer in m.teams[1 - p.team].on_pitch():
				var od: float = o.pos.distance_to(pt)
				if od > 12.0:
					continue
				var to: float = o.time_to(maxf(0.0, od - 1.2))
				var pl := 1.0 / (1.0 + exp((to - tc) * 4.0)) * 0.55 * skill
				pk *= 1.0 - pl
			var V := m.threat(p.team, pt) * float(S["carry"]) * (1.0 + 0.18 * p.tv("mazing_run") + 0.1 * p.tv("trickster") + p.ps_val("carry") * 0.1) * PlayerID.carry_bias(m, p, dirv, me)
			V *= 1.0 - 0.3 * p.tired()
			# Đã có cơ hội sút gần khung thành: rê thêm thường để hậu vệ kịp lùi về
			if gdist < 18.0 and xg_now >= 0.08:
				V *= 0.8
			# Lối tấn công biên: có người trong vòng cấm thì ưu tiên tạt hơn rê
			if box_n >= 1 and absf(me.y) > 12.0 and me.x > 60.0 and float(S["cross"]) > 1.5:
				V *= 0.72
			if counter and ckind == "quick" and absf(float(ang)) < 0.6:
				V *= 1.2
			if breakaway and absf(float(ang)) < 0.6 and not (gdist < 16.0 and xg_now >= 0.14):
				V = maxf(V * 1.32, m.threat(p.team, pt) * 1.25)
			if waste and not in_corner and dirv.dot((corner - p.pos).normalized()) > 0.7:
				V += 0.012
			var u := pk * (V + retain * 0.4) - (1.0 - pk) * _cost(m, p, pt, exposure) * risk
			_take(best, u, {"k": "carry", "tgt": pt, "dir": dirv, "P": pk, "fwd": absf(float(ang)) < 0.6})
		# ── Dẫn bóng giữ nhịp (Kroos/Modrić): đi chậm vào khoảng trống, chờ đường chạy ──
		if calm > 0.15:
			var bestd := Vector2.ZERO
			var bv := -1.0
			for ang2 in [0.0, 0.45, -0.45, 0.9, -0.9]:
				var dv2 := gdir.rotated(float(ang2))
				var pt2 := p.pos + dv2 * 4.0
				if pt2.x < 3.0 or pt2.x > Cfg.L - 3.0 or pt2.y < 3.0 or pt2.y > Cfg.W - 3.0:
					continue
				var open := m.nearest_opp_dist(p.team, pt2)
				var sc := m.threat(p.team, pt2) + open * 0.0006
				if open > 4.0 and sc > bv:
					bv = sc
					bestd = dv2
			if bv > 0.0:
				var ut := m.threat(p.team, p.pos + bestd * 4.0) * 0.95 + retain * 0.6 + calm * 0.005 + (0.003 * calm if developing > 0 else 0.0)
				_take(best, ut, {"k": "tempo", "dir": bestd, "P": 0.97, "fwd": true})
		# ── Giữ bóng / che chắn ──
		var pkh := clampf(1.0 - press * (0.55 - p.tv("shield") - (p.e("tpo") + p.e("phy") - 140.0) * 0.004), 0.2, 0.98)
		var uh := pkh * (m.threat(p.team, p.pos) * 0.92 + retain * 0.3) - (1.0 - pkh) * cost_here * risk
		uh -= p.hold_t * 0.004 * (1.0 - calm * 0.6)
		if Cfg.DEF_CLEAR and edge < 6.0:
			uh -= 0.012 * (1.0 - edge / 6.0)   # che bóng sát biên / vạch cuối dễ mất bóng ra ngoài
		if p.hold_t > 1.6 + calm * 1.2:
			uh -= 0.02
		if wait_run != null:
			uh += 0.006
		if in_corner:
			uh += 0.03 + p.hold_t * 0.004   # ôm bóng ở góc cờ (bù lại phạt giữ bóng lâu)
		_take(best, uh, {"k": "hold", "P": pkh, "wait": wait_run != null, "corner": in_corner})

	# ── Phá bóng (1/3 sân nhà, bị ép / bị kẹt giữ bóng lâu / bị dồn sát biên) ──
	var clear_ok := me.x < 28.0 and press > 0.55
	if Cfg.DEF_CLEAR and me.x < 32.0:
		clear_ok = press > 0.3 or (p.hold_t > 1.2 and nd < 8.0) or (edge < 5.0 and nd < 6.0)
	if not gk_mode and not one_touch_only and clear_ok:
		var uc := -cost_here * 0.35 - 0.003
		if Cfg.DEF_CLEAR:
			# Chấm theo điểm rơi (~45 m lên phía trước): ~45% đội mình giữ được, còn lại đối thủ có bóng ở giữa sân (ít nguy hiểm);
			# công thức cũ coi phá bóng thiệt bằng 35% mất bóng ngay tại chỗ → không bao giờ phá. Kẹt bóng > 1 s càng muốn phá.
			var land := m.wf(p.team, minf(me.x + 45.0, 85.0), clampf(me.y * 1.3, -31.0, 31.0))
			uc = 0.45 * m.threat(p.team, land) - 0.55 * _cost(m, p, land, 1.0)
			uc += minf(0.012, maxf(0.0, p.hold_t - 1.0) * 0.006)
			m.dbgc("clear_ok")
			m.dbg["clear_u_sum"] = float(m.dbg.get("clear_u_sum", 0.0)) + uc
			m.dbg["clear_best_sum"] = float(m.dbg.get("clear_best_sum", 0.0)) + float(best.get("u", 0.0))
			m.dbgc("clear_vs_" + String(best.get("k", "?")))
		_take(best, uc, {"k": "clear"})

	# Tuyệt chiêu sút xa (Drive Shot / Eagle Shot / Blue Lock Ego): có khoảng trống ở cự ly chiêu → tung chiêu
	if allow_shot and not gk_mode:
		Ego.predator_prep(m, p, gdist, press)
	if allow_shot and not gk_mode and Specials.wants_shot(m, p, gdist, press):
		if shot_opt.is_empty():
			shot_opt = {"k": "shot", "xg": maxf(xg_now, 0.02)}
		shot_u = maxf(shot_u, float(best.get("u", 0.0)) + 0.005)
	# Sút: nếu không còn phương án nào ra hồn (mọi đồng đội bị kèm, chỉ còn giữ/rê ngang/chuyền rủi ro) → tự tin dứt điểm
	if not shot_opt.is_empty():
		var alt_k := String(best.get("k", "hold"))
		var alt_p := float(best.get("P", 1.0))
		var nothing_on := alt_k == "hold" or alt_k == "clear" or alt_p < 0.62 or (alt_k == "carry" and not bool(best.get("fwd", false)))
		if nothing_on and gdist <= 32.0 and not drive_in:
			shot_u = maxf(shot_u * 1.7, shot_u + 0.012)
			shot_opt["desperate"] = true
		if finish and not _better_assist(m, best, xg_now):
			if shot_u < float(best["u"]):
				m.dbgc("finish_over_" + String(best.get("k", "")))
			shot_u = maxf(shot_u, float(best["u"]) + 0.005)
		_take(best, shot_u, shot_opt)
	# Chuỗi Golden Combi: trả 1 chạm cho người cùng cặp (trừ khi có cơ hội sút rõ trong vòng cấm / đường chuyền bị bịt)
	var gc_shot := String(best.get("k", "")) == "shot" and (finish or (gdist < 14.0 and xg_now > 0.18))
	if gc_q != null and not gc_best.is_empty() and float(gc_best["P"]) >= gc_min:
		if not gc_shot:
			best = gc_best
			m.dbgc("sp_gc_force")
	elif gc_q != null and gc_min < 0.3 and not gc_shot and p.pos.distance_to(gc_q.pos) < 7.0 and allow_carry:
		# Người cùng cặp đang chạy ngang qua sát bên: dẫn bóng chéo về phía khung thành, tách xa ra rồi trả (giữ chuỗi)
		var gdir2 := (m.goal_pos(p.team) - p.pos).normalized()
		var away_s := -signf(gdir2.cross(gc_q.pos - p.pos))
		best = {"k": "gc_wait", "dir": gdir2.rotated(away_s * 0.6), "P": 1.0, "u": 0.0}
	elif allow_carry and not gk_mode and not gc_shot and Specials.twin_waiting(m, p, gdist, press):
		best = {"k": "twin_wait", "dir": (m.goal_pos(p.team) - p.pos).normalized(), "P": 1.0, "u": 0.0}

	if gk_mode and Cfg.BUILDUP:
		best = _gk_plan_pick(T, p, best, gk_short, gk_long)
	if one_touch_only:
		var ok_k := String(best.get("k", ""))
		var ok_p := float(best.get("P", 0.0))
		var valid := (["pass", "through", "cutback"].has(ok_k) and ok_p >= 0.52) or (ok_k == "shot" and float(best.get("xg", 0.0)) >= 0.12)
		if not valid:
			return false
		if ok_k != "shot":
			m._trait_fx(p, "oneTouchPass", p.tv("one_touch") > 0.0)
		m.dbgc("true_onetouch_" + ok_k)
	if not p.turned and not gk_mode:
		var fw_ := best.has("tgt") and ((best["tgt"] as Vector2) - p.pos).dot(_bt_fwd) > 3.0
		m.dbgc("btdec_%s_%s_%s" % ["pen" if _bt_pen else "nopen", String(best.get("k", "?")), "fwd" if fw_ else "back"])
	if p.have_t > 0.45:
		p.last_pass_from_mate = false
	_execute(m, p, best, press, counter)
	return true

## Thủ môn bám kế hoạch triển khai: NGẮN = chỉ phất khi mọi đường chuyền ngắn đều tắc; DÀI = phất lên trừ khi quá vô vọng.
## Ôm bóng bằng tay mà chưa có đường chuyền ngắn an toàn → chờ trung vệ tách ra / đối thủ lùi (tối đa ~4.5 s).
static func _gk_plan_pick(T: MTeam, p: MPlayer, best: Dictionary, gs: Dictionary, gl: Dictionary) -> Dictionary:
	var ps := float(gs.get("P", 0.0)) if gs.has("k") else 0.0
	var pl := float(gl.get("P", 0.0)) if gl.has("k") else 0.0
	if T.bu_plan == "long":
		return gl if pl >= 0.15 else best
	if ps >= 0.6:
		return gs
	if p.gk_hands and p.hold_t < 4.5:
		return {"k": "hold", "P": 1.0, "u": 0.0}
	return best

## Ưu tiên chuyền cho người đang chạy phối hợp đúng kịch bản (1-2 trả lại người vừa chuyền, người thứ 3, chồng biên).
## Chỉ ưu tiên khi đường chuyền đủ an toàn (P ≥ 0.5) — tránh liều chuyền vào người chạy rồi mất bóng.
## Người thứ 3 / băng vào khe: chỉ tính đường chọc / phất vào khoảng trống trước mặt (to_space), không phải chuyền vào chân.
## Đội chơi nhịp 1 chạm ở vùng này: Tiki-taka (giữa sân + phần sân đối phương) hoặc Kiểm soát bóng ở phần sân đối phương.
static func one_touch_side(m: Match, p: MPlayer) -> bool:
	var T: MTeam = m.teams[p.team]
	var x := m.tf(p.team, p.pos).x
	if T.has_adv("tiki_taka"):
		return x > 35.0
	return String(T.tac["style"]) == "possession" and x > 52.0

static func _combo_mult(m: Match, p: MPlayer, q: MPlayer, P: float, to_space: bool) -> float:
	if Cfg.QUICK_COMBO:
		return _combo_mult2(m, p, q, P, to_space)
	if not Cfg.COMBOS or q.run_t <= 0.0 or q.run_kind == "" or P < 0.5:
		return 1.0
	if (q.run_kind == "third" or q.run_kind == "gap") and not to_space:
		return 1.0
	if q.run_kind == "wall" and p.wall_for == q.id and m.time - p.wall_t < 2.5:
		return 1.25 + p.tv("one_touch") * 0.2
	if q.run_kind == "third" and p.third_for == q.id and m.time - p.third_t < 3.0:
		return 1.2
	if q.run_kind == "overlap" or q.run_kind == "underlap":
		return 1.15
	if q.run_kind == "gap":
		return 1.25
	return 1.0

## Thưởng phối hợp (bản ban bật): ngưỡng P 0.35, 1-2 ×1.45, người thứ 3 ×1.4 (người được chỉ định) / ×1.2 (người khác tìm ra),
## kể cả chuyền vào chân người thứ 3; chồng biên ×1.3; băng vào khe ×1.4.
static func _combo_mult2(m: Match, p: MPlayer, q: MPlayer, P: float, to_space: bool) -> float:
	if not Cfg.COMBOS or q.run_t <= 0.0 or q.run_kind == "" or P < 0.35:
		return 1.0
	match q.run_kind:
		"wall":
			if Specials.golden_pair(p, q):
				return 1.9
			if p.wall_for == q.id and m.time - p.wall_t < 2.5:
				return 1.45 + p.tv("one_touch") * 0.2
			return 1.1
		"third":
			var k := 1.4 if (p.third_for == q.id and m.time - p.third_t < 3.0) else 1.2
			return k if to_space else 1.0 + (k - 1.0) * 0.6
		"gap":
			return 1.4 if to_space else 1.15
		"overlap", "underlap":
			return 1.3
	return 1.0

static var _rng: RandomNumberGenerator

## Nhãn bóng xoáy: trivela (má ngoài) hiện chữ + huy hiệu trait; vẩy cong thường chỉ gắn tag để vẽ vệt.
static func _curl_label(m: Match, p: MPlayer, sp: float, tri: bool) -> void:
	if sp == 0.0:
		return
	m.ball.curl_tag = "trivela" if tri else "curl"
	m.dbgc("xoay_" + m.ball.pass_kind + ("_trivela" if tri else ""))
	if tri:
		m._fx("text", "TRIVELA!", p.pos, p.team)
		m._trait_fx(p, "outsideCurler", p.tv("curl") > 0.0)

static func _take(best: Dictionary, u: float, opt: Dictionary) -> void:
	# Vừa nhận bóng QUAY LƯNG (có người áp sau lưng, Cfg.HALF_TURN): phương án lên phía trước khó hơn (phải xoay người) → hay nhả bóng về
	if _bt_pen and opt.has("tgt"):
		var dv: Vector2 = (opt["tgt"] as Vector2) - _bt_pos
		if dv.length() > 4.0 and dv.normalized().dot(_bt_fwd) > 0.5:
			u -= 0.02 + 0.6 * maxf(u, 0.0)
	# Nhiễu nhỏ để không lặp 1 khuôn
	var noisy := u + (_rng.randf_range(-0.0015, 0.0015) if _rng != null else 0.0)
	if noisy > float(best["u"]):
		best.clear()
		best.merge(opt)
		best["u"] = noisy

static func _execute(m: Match, p: MPlayer, best: Dictionary, press: float, counter: bool) -> void:
	var T: MTeam = m.teams[p.team]
	p.carry_tag = ""
	var kk := String(best.get("k", "hold"))
	# Đường chuyền quyết định của cầu thủ điềm tĩnh sau khi quan sát
	if (kk == "through" or (kk == "lofted" and bool(best.get("space", false)))) and composure(p) >= 0.6 \
			and m.tf(p.team, best["tgt"]).x > 72.0 and m.time - p.keypass_t > 6.0:
		p.keypass_t = m.time
		m._fx("text", "KEY PASS", p.pos, p.team)
	# Thủ môn phát bóng bằng tay
	if p.gk_hands and (kk == "pass" or kk == "lofted"):
		var q0: MPlayer = best["q"]
		p.gk_anim = "throw" if kk == "pass" else "kick"
		p.gk_anim_t = m.time
		if kk == "pass":
			T.stats["gk_throw"] += 1
			m._ev("gk", p.team, I18n.tf("%s ném bóng cho %s phát động.", "%s throws the ball to %s to build play.", [p.short, q0.short]), p)
		else:
			T.stats["gk_kick"] += 1
			m._ev("gk", p.team, I18n.tf("%s phát bóng dài lên cho %s.", "%s launches a long kick upfield to %s.", [p.short, q0.short]), p)
	var S: Dictionary = T.style()
	var tempo := float(S["tempo"]) * (0.6 if counter else 1.0) * (0.65 if press > 0.5 else 1.0)
	if T.has_adv("tiki_taka"):
		tempo *= 0.75
	if Cfg.AI_ADAPT and Cfg.AI_CARRIER:
		tempo *= 1.0 - 0.05 * float(T.mentality)   # dồn ép chơi nhanh, giữ tỉ số chậm nhịp
	var k := String(best.get("k", "hold"))
	var gk_mode := p.gk_hands
	match k:
		"shot":
			m.kick_shot(p, "shot", float(best["xg"]))
		"pass":
			var stat := "gcl" if gk_mode else "lpa"
			var q: MPlayer = best["q"]
			var err := (0.8 + (100.0 - p.e(stat)) * 0.07) * (1.0 + press) * Specials.pass_err(p, q) * float(best.get("err_k", 1.0))
			m.ball.target = best["tgt"]
			var sp := float(best.get("spin", 0.0))
			if sp != 0.0:
				err *= 1.15 - p.e("cur") / 400.0
			m.kick_ground(p, best["tgt"], float(best["v0"]) * m.rng.randf_range(0.96, 1.04), "gk" if gk_mode else "pass", q, err, sp)
			m.ball.est_p = float(best["P"])
			_curl_label(m, p, m.ball.spin, bool(best.get("tri", false)))
			Specials.after_pass(m, p, q)
			Linkup.on_trigger(m, p, q, best.get("link", {}) as Dictionary)
		"cutback":
			var q: MPlayer = best["q"]
			var err := (0.9 + (100.0 - p.e("lpa")) * 0.065) * (1.0 + press * 0.85) * maxf(0.5, 1.0 - p.tv("cross") * 0.35) * float(best.get("err_k", 1.0))
			m.ball.target = best["tgt"]
			m.kick_ground(p, best["tgt"], float(best["v0"]) * m.rng.randf_range(0.97, 1.03), "pass", q, err, 0.0)
			m.ball.est_p = float(best["P"])
			m.ball.calib_kind = "cutback"
			m.dbgc("cutback_pass")
			Specials.after_pass(m, p, q)
			Linkup.on_trigger(m, p, q, best.get("link", {}) as Dictionary)
		"through":
			var q: MPlayer = best["q"]
			var err := (1.0 + (100.0 - p.e("lpa")) * 0.075) * (1.0 + press) * (1.0 - p.tv("through")) * Specials.pass_err(p, q, "through") * float(best.get("err_k", 1.0))
			m.ball.target = best["tgt"]
			var sp2 := float(best.get("spin", 0.0))
			if sp2 != 0.0:
				err *= 1.15 - p.e("cur") / 400.0
			m.kick_ground(p, best["tgt"], float(best["v0"]) * m.rng.randf_range(0.97, 1.03), "through", q, err, sp2)
			m.ball.est_p = float(best["P"])
			_curl_label(m, p, m.ball.spin, bool(best.get("tri", false)))
			Specials.after_pass(m, p, q, "through")
			Linkup.on_trigger(m, p, q, best.get("link", {}) as Dictionary)
			q.run_t = 0.0
		"lofted":
			var stat := "gcl" if gk_mode else "lof"
			var err := (1.2 + (100.0 - p.e(stat)) * 0.08) * (1.0 + press * 0.8) * (1.0 - p.tv("lofted") - (p.tv("gk_dist") if gk_mode else 0.0)) * float(best.get("err_k", 1.0))
			var de := 0.04 + (100.0 - p.e(stat)) * 0.002
			var q: MPlayer = best["q"]
			m.ball.target = best["tgt"]
			var dl: float = p.pos.distance_to(best["tgt"])
			var spl := 0.0
			var tril := false
			if dl > 26.0 and not gk_mode:
				# Bóng dài vắt chéo cong (kiểu trung vệ / KDB): chân thuận; Độ xoáy cao thì cong rõ hơn
				var nat := -1.0 if String(p.d.get("foot", "R")) == "R" else 1.0
				if p.tv("curl") > 0.0 and m.rng.randf() < 0.35:
					nat = -nat
					tril = true
				var bl := clampf(dl * 0.06, 1.5, 4.0) * clampf(p.e("cur") / 85.0, 0.5, 1.2)
				spl = nat * MBall.spin_for_bulge(bl, dl, dl / maxf(float(best["flight"]), 0.5))
			m.kick_lofted(p, best["tgt"], float(best["flight"]), "gk" if gk_mode else "lofted", q, maxf(0.3, err * Specials.pass_err(p, q, "lofted")), de, 0.0, spl)
			_curl_label(m, p, m.ball.spin, tril)
			Specials.after_pass(m, p, q, "lofted")
			Linkup.on_trigger(m, p, q, best.get("link", {}) as Dictionary)
			m.ball.est_p = float(best["P"])
			m.ball.calib_kind = ("gk" if gk_mode else "lofted") + ("_space" if bool(best.get("space", false)) else "_feet")
			q.run_t = 0.0
		"cross":
			var err := (1.5 + (100.0 - p.e("lof")) * 0.08) * (1.0 + press * 0.8) * maxf(0.3, 1.0 - p.tv("cross") * 2.0) * float(best.get("err_k", 1.0))
			var q: MPlayer = best["q"]
			m.ball.target = best["tgt"]
			var dc: float = p.pos.distance_to(best["tgt"])
			var natc := -1.0 if String(p.d.get("foot", "R")) == "R" else 1.0
			var bc := clampf(dc * 0.08, 1.5, 3.5) * clampf(0.5 + p.e("cur") / 150.0, 0.6, 1.2)
			var spc := natc * MBall.spin_for_bulge(bc, dc, dc / maxf(float(best["flight"]), 0.4))
			m.kick_lofted(p, best["tgt"], float(best["flight"]), "cross", q, err, 0.05, 1.7, spc)
			m.ball.est_p = float(best["P"])
			if absf(m.ball.spin) > 0.02:
				m.ball.curl_tag = "curl"
			Linkup.on_trigger(m, p, q, best.get("link", {}) as Dictionary)
		"tempo":
			var dirt: Vector2 = best["dir"]
			p.carry_to = p.pos + dirt * 5.0
			p.carry_to.x = clampf(p.carry_to.x, 2.0, Cfg.L - 2.0)
			p.carry_to.y = clampf(p.carry_to.y, 2.0, Cfg.W - 2.0)
			p.target = p.carry_to
			p.urg = 0.4
			p.carry_tag = "Giữ nhịp"
			p.decide_cd = 0.4 + composure(p) * 0.35
			p.hold_t = 0.0
		"gc_wait":
			var dirw: Vector2 = best["dir"]
			p.turned = true
			p.carry_to = p.pos + dirw * 5.0
			p.carry_to.x = clampf(p.carry_to.x, 2.0, Cfg.L - 2.0)
			p.carry_to.y = clampf(p.carry_to.y, 2.0, Cfg.W - 2.0)
			p.target = p.carry_to
			p.urg = 0.9
			p.carry_tag = "Golden Combi"
			p.decide_cd = 0.15
			p.hold_t = 0.0
		"twin_wait":
			var dirt: Vector2 = best["dir"]
			p.turned = true
			p.carry_to = p.pos + dirt * 1.6
			p.carry_to.x = clampf(p.carry_to.x, 2.0, Cfg.L - 2.0)
			p.carry_to.y = clampf(p.carry_to.y, 2.0, Cfg.W - 2.0)
			p.target = p.carry_to
			p.urg = 0.45
			p.carry_tag = "Twin Shot!"
			p.decide_cd = 0.14
			p.hold_t = 0.0
		"carry":
			var dirv: Vector2 = best["dir"]
			p.turned = true   # dẫn bóng = đã xoay người được
			p.carry_to = p.pos + dirv * 8.0
			var cm := 2.0 if Cfg.DEF_CLEAR else 1.0
			p.carry_to.x = clampf(p.carry_to.x, cm, Cfg.L - cm)
			p.carry_to.y = clampf(p.carry_to.y, cm, Cfg.W - cm)
			p.target = p.carry_to
			p.urg = 1.0 if counter or press < 0.2 else 0.8
			p.decide_cd = tempo * 0.8
			p.hold_t = 0.0
		"clear":
			var f := m.tf(p.team, p.pos)
			var tgt := m.wf(p.team, minf(f.x + m.rng.randf_range(38.0, 52.0), 85.0), clampf(f.y * 1.3 + m.rng.randf_range(-12.0, 12.0), -31.0, 31.0))
			# Phá bóng trong vòng cấm nhà khi bị ép: hay sượt chân ra sau vạch cuối → phạt góc
			if Cfg.SETPIECE_REAL and m.in_box(p.team, p.pos) and press > 0.3 and m.rng.randf() < 0.35:
				# Sượt chân: bóng sệt nhanh chéo ra phía cột cờ góc
				var sy := signf(f.y) if absf(f.y) > 1.0 else (1.0 if m.rng.randf() < 0.5 else -1.0)
				m.kick_ground(p, m.wf(p.team, -3.0, sy * clampf(absf(f.y) + 10.0, 22.0, 33.0)), 17.0, "clear", null, 4.0)
				m.dbgc("corner_src_clear")
			else:
				m.kick_lofted(p, tgt, 2.3, "clear", null, 7.0, 0.12)
		_:
			# Giữ bóng: che chắn, lùi khỏi người áp sát
			var away := Vector2.ZERO
			for o: MPlayer in m.teams[1 - p.team].on_pitch():
				var dd: float = o.pos.distance_to(p.pos)
				if dd < 5.0:
					away += (p.pos - o.pos).normalized() * (5.0 - dd)
			if Cfg.DEF_CLEAR:
				# Không lùi ra phía đường biên / vạch cuối: mép sân < 6 m đẩy ngược vào trong
				var inw := Vector2(maxf(0.0, 6.0 - p.pos.x) - maxf(0.0, p.pos.x - (Cfg.L - 6.0)), maxf(0.0, 6.0 - p.pos.y) - maxf(0.0, p.pos.y - (Cfg.W - 6.0)))
				away += inw * 1.5
			p.carry_to = p.pos + (away.normalized() * 1.5 if away.length() > 0.1 else Vector2.ZERO)
			if Cfg.DEF_CLEAR:
				p.carry_to = Vector2(clampf(p.carry_to.x, 3.0, Cfg.L - 3.0), clampf(p.carry_to.y, 3.0, Cfg.W - 3.0))
			p.target = p.carry_to
			p.urg = 0.35
			p.decide_cd = 0.22
			if gk_mode:
				p.decide_cd = 0.3
				p.carry_tag = "Ôm bóng"
			elif m.nearest_opp_dist(p.team, p.pos) > 5.0 and composure(p) > 0.4:
				p.carry_tag = "Quan sát"
				p.decide_cd = 0.35 + composure(p) * 0.25
			if bool(best.get("wait", false)):
				p.carry_tag = "Chờ người chạy"
				p.decide_cd = 0.25
			if bool(best.get("corner", false)):
				p.carry_tag = "Giữ bóng góc cờ"
				p.decide_cd = 0.3
				m.dbgc("waste_corner")

# ─── Đá phạt / phát bóng ──────────────────────────────────────────────────────

static func restart_action(m: Match, p: MPlayer, kind: String, indirect: bool) -> void:
	var T: MTeam = m.teams[p.team]
	match kind:
		"kickoff":
			var mate: MPlayer = null
			var bd := 1e9
			for q: MPlayer in T.on_pitch():
				if q == p or q.is_gk:
					continue
				var dd := q.pos.distance_to(p.pos)
				if dd < bd:
					bd = dd
					mate = q
			if mate != null:
				m.kick_ground(p, mate.pos, 9.0, "pass", mate, 1.0)
		"throw":
			_throw(m, p)
		"goalkick":
			p.gk_hands = false
			decide(m, p, false, false, true)
		"corner":
			_corner(m, p)
		"freekick":
			if bool(m.restart.get("direct", false)) and not indirect:
				_direct_fk(m, p)
			else:
				decide(m, p, false, false)
		"penalty":
			var gk: MPlayer = m.teams[1 - p.team].gk()
			m.kick_shot(p, "penalty", 0.76)
			if gk != null:
				var guess_right := m.rng.randf() < 0.38 + gk.tv("gk_pen") - p.tv("pen") * 0.5
				var aim: Vector2 = m.ball.target
				var gp := m.own_goal(gk.team)
				var side := aim.y - gp.y
				var gy := gp.y + (side if guess_right else -side)
				gk.target = Vector2(gp.x + (0.6 if gk.pos.x < Cfg.L * 0.5 else -0.6), gy)
				gk.dive_t = 0.7
				gk.dive_start = m.time
				gk.dive_for = m.ball.kick_time
				gk.urg = 1.0
		_:
			decide(m, p)

## Ném biên nhanh: đồng đội trống (không ai trong 5 m) cách 5–16 m. Lối Bóng dài không ném nhanh.
static func quick_throw_target(m: Match, p: MPlayer) -> MPlayer:
	var T: MTeam = m.teams[p.team]
	if String(T.tac["style"]) == "long_ball":
		return null
	var free_r := 5.0 if String(T.tac["style"]) == "quick_counter" else 6.0
	# Đối thủ còn đứng sát chỗ ném → không ném nhanh được
	if m.nearest_opp_dist(p.team, m.ball.pos) < 3.0:
		return null
	var best: MPlayer = null
	var bd := 1e9
	for q: MPlayer in T.on_pitch():
		if q == p or q.is_gk:
			continue
		var d := q.pos.distance_to(p.pos)
		if d < 5.0 or d > 14.0:
			continue
		if m.nearest_opp_dist(p.team, q.pos) < free_r:
			continue
		var f := m.tf(p.team, q.pos).x
		if f + 2.0 < m.tf(p.team, p.pos).x - 6.0:
			continue
		if d < bd:
			bd = d
			best = q
	return best

## Ném biên: chọn giữa ném vào chân (ngắn/bên trong), ném dọc biên cho người chạy, ném xa vào vòng cấm.
static func _throw(m: Match, p: MPlayer) -> void:
	_rng = m.rng
	_bt_pen = false
	_bt_pos = Vector2.ZERO
	_bt_fwd = Vector2.RIGHT
	var T: MTeam = m.teams[p.team]
	var S: Dictionary = T.style()
	var f := m.tf(p.team, p.pos)
	var quick := bool(m.restart.get("quick", false))
	var opts: Dictionary = m.restart.get("throw_opts", {})
	_here = m.threat(p.team, p.pos)
	# Ném biên: ưu tiên giữ bóng (ném hỏng là trao quyền kiểm soát ngay)
	var risk := float(S["risk"]) * 1.5
	var retain := float(S["retain"]) + 0.004
	# Ném xa vào vòng cấm (trait Long Throw, 1/3 cuối)
	if bool(m.restart.get("long_throw", false)):
		var tq: MPlayer = null
		var bv := -1.0
		for q: MPlayer in T.on_pitch():
			if q != p and not q.is_gk and m.in_att_box(p.team, q.pos):
				var v := Brain._aerial_score(q) + m.rng.randf() * 20.0
				if v > bv:
					bv = v
					tq = q
		var tgt := tq.pos if tq != null else m.wf(p.team, 96.0, 0.0)
		var d := p.pos.distance_to(tgt)
		m.kick_lofted(p, tgt, 0.9 + d * 0.03, "throw", tq, 3.0, 0.05, 1.7, 0.0, false)
		m.ball.calib_kind = "throw_long"
		T.stats["throws_long"] += 1
		m._trait_fx(p, "longThrow", true)
		m._ev("throw", p.team, I18n.tf("%s ném biên xa thẳng vào vòng cấm!", "%s launches a long throw straight into the box!", [p.short]), p)
		return
	var along := Vector2(m.goal_pos(p.team).x - p.pos.x, 0.0).normalized()
	var best := {"u": -INF}
	for q: MPlayer in T.on_pitch():
		if q == p or q.is_gk:
			continue
		var d := q.pos.distance_to(p.pos)
		if d < 3.0 or d > 22.0:
			continue
		# a) Ném vào chân
		var tgt := q.pos + q.vel * 0.4
		var fl := 0.45 + d * 0.04
		# Bóng ném bay thấp: người đứng chắn giữa đường có thể cắt
		var P := _recv_contest(m, q, tgt, fl) * clampf(1.0 - d * 0.008, 0.6, 0.98) * _lane_ground(m, p, tgt, d / fl * 1.3, d)
		var V := m.threat(p.team, tgt) * float(S["short"]) * _recv_quality(m, q, tgt)
		var u := P * (V + retain) - (1.0 - P) * _cost(m, p, tgt, 1.0) * risk
		if quick and q == quick_throw_target(m, p):
			u += 0.004
		if opts.get("short") == q:
			u += 0.005
		elif opts.get("inside") == q:
			u += 0.003
		_take(best, u, {"q": q, "tgt": tgt, "fl": fl, "kind": "short" if opts.get("short") == q else "feet", "P": P})
		# b) Ném dọc biên cho người chạy
		if (opts.get("line") == q or q.group() == "FW" or ["LMF", "RMF", "LWB", "RWB", "LB", "RB"].has(q.role)) and m.tf(p.team, q.pos).x > f.x - 2.0:
			var tgt2 := q.pos + along * 5.0
			tgt2.y = clampf(tgt2.y, 2.0, Cfg.W - 2.0)
			var tf2 := m.tf(p.team, tgt2)
			if tf2.x < 100.0:
				var d2 := p.pos.distance_to(tgt2)
				if d2 <= 30.0:
					var t_recv := 0.1 + q.time_to(maxf(0.0, q.pos.distance_to(tgt2) - 0.5))
					var fl2 := maxf(0.5 + d2 * 0.042, t_recv - 0.15)
					var P2 := _space_contest(m, q, tgt2, fl2, t_recv, false) * 0.85
					var V2 := m.threat(p.team, tgt2) * (float(S["behind"]) + 0.35)
					var u2 := P2 * (V2 + retain) - (1.0 - P2) * _cost(m, p, tgt2, 1.0) * risk
					_take(best, u2, {"q": q, "tgt": tgt2, "fl": fl2, "kind": "line", "P": P2})
	if not best.has("q"):
		m.kick_lofted(p, p.pos + Vector2(0, 8.0 if p.pos.y < Cfg.CY else -8.0), 0.8, "throw", null, 6.0, 0.1, 0.3)
		return
	var q2: MPlayer = best["q"]
	m.kick_lofted(p, best["tgt"], float(best["fl"]), "throw", q2, 2.5, 0.04, 0.3)
	m.ball.est_p = float(best["P"])
	var tk := String(best["kind"])
	m.ball.calib_kind = "throw_" + ("quick" if quick else tk)
	if quick:
		T.stats["throws_quick"] += 1
		m._fx("text", I18n.fx("quick_throw"), p.pos, p.team)
		m._ev("throw", p.team, I18n.tf("%s ném biên nhanh cho %s!", "%s takes a quick throw to %s!", [p.short, q2.short]), p)
	elif tk == "line":
		m._ev("throw", p.team, I18n.tf("%s ném dọc biên cho %s băng lên.", "%s throws down the line for %s to chase.", [p.short, q2.short]), p)

static func _corner(m: Match, p: MPlayer) -> void:
	if SetPieces.execute_corner(m, p):
		return
	var T: MTeam = m.teams[p.team]
	if String(T.tac["style"]) == "possession" and m.rng.randf() < 0.25:
		decide(m, p, false, false)
		return
	var best: MPlayer = null
	var bv := -INF
	for q: MPlayer in T.on_pitch():
		if q == p or q.is_gk:
			continue
		if not m.in_att_box(p.team, q.pos):
			continue
		var v := Brain._aerial_score(q) + m.rng.randf() * 25.0
		if v > bv:
			bv = v
			best = q
	var tgt: Vector2
	if best != null:
		tgt = best.pos + Vector2(m.rng.randf_range(-1.0, 1.0), m.rng.randf_range(-1.0, 1.0))
	else:
		tgt = m.wf(p.team, 95.0, 0.0)
	tgt.x = clampf(tgt.x, 1.5, Cfg.L - 1.5)
	tgt.y = clampf(tgt.y, 2.0, Cfg.W - 2.0)
	var d := tgt.distance_to(p.pos)
	var err := (1.4 + (100.0 - p.e("lof")) * 0.07) * maxf(0.3, 1.0 - p.tv("cross") * 2.0)
	# Phạt góc xoáy vào / xoáy ra theo chân thuận
	var natk := -1.0 if String(p.d.get("foot", "R")) == "R" else 1.0
	var fl := 0.85 + d * 0.022
	var spk := natk * MBall.spin_for_bulge(clampf(d * 0.09, 1.8, 3.5), d, d / fl)
	m.kick_lofted(p, tgt, fl, "cross", best, err, 0.05, 1.75, spk)
	if absf(m.ball.spin) > 0.02:
		m.ball.curl_tag = "curl"
	else:
		m.dbgc("corner_nocurl")

static func _direct_fk(m: Match, p: MPlayer) -> void:
	if SetPieces.execute_direct_fk(m, p):
		return
	var style := BallStyles.choose(m, p, "freekick", p.pos.distance_to(m.goal_pos(p.team)), m.pressure(p))
	if style != "":
		m.kick_shot(p, "freekick", -1.0, style)
		return
	var gp := m.goal_pos(p.team)
	var dist := p.pos.distance_to(gp)
	var gk: MPlayer = m.teams[1 - p.team].gk()
	var side := 1.0 if (gk == null or gk.pos.y < Cfg.CY) else -1.0
	var err := (3.2 + (100.0 - p.e("spk")) * 0.09 + dist * 0.07) * (1.0 - p.tv("curl") * 0.4)
	var aim := Vector2(gp.x, Cfg.CY + side * (Cfg.GOAL_HALF - 0.8))
	var dirv := (aim - p.pos).normalized().rotated(deg_to_rad(m.rng.randfn(0.0, err)))
	# Giải quỹ đạo: qua tường (9.15 m) ở độ cao h_w rồi tới khung ở z_goal
	var xw := 9.15
	var xg := dist
	var z0 := 0.15
	var hw := 2.35 + m.rng.randfn(0.0, 0.3) + (0.1 if p.tv("dip") > 0.0 else 0.0)
	var zg := 1.95 + m.rng.randfn(0.0, 0.45) - (0.25 if p.tv("dip") > 0.0 else 0.0)
	var num := z0 + (hw - z0) * xg / xw - zg
	var den := Cfg.GRAVITY * 0.5 * (xg * xg - xw * xg)
	var u := sqrt(maxf(0.0001, num / maxf(den, 0.01)))
	var v := clampf(1.0 / u * 1.08, 16.0, 31.0)
	# Có sức cản: canh cho bóng vượt tường ở độ cao hw rồi tự cắm xuống
	var vz := MBall.solve_vz(v, xw, z0, hw)
	# Vòng qua tường: xoáy cong về phía khung (Độ xoáy quyết định độ cong)
	var travel := (aim - p.pos).normalized()
	var bend := Vector2(0.0, -side)
	var ssign := signf(travel.rotated(PI * 0.5).dot(bend))
	var spf := ssign * MBall.spin_for_bulge(clampf(dist * 0.06, 0.8, 1.8) * clampf(p.e("cur") / 85.0, 0.6, 1.2), dist, v * 0.85)
	var bdir := MBall.bend_dir(p.pos, aim, v, vz, z0, spf, 2.5).rotated(deg_to_rad(m.rng.randfn(0.0, err)))
	m.ball.pos = p.pos + bdir * 0.4
	m.ball.z = z0
	m.ball.vel = bdir * v
	m.ball.vz = vz
	m.ball.spin = spf
	m.ball.curl_tag = "fk"
	m.ball.target = aim
	m.ball.shot_xg = 0.06
	m.ball.shot_dist = dist
	var T: MTeam = m.teams[p.team]
	T.stats["sh"] += 1
	T.stats["xg"] += 0.06
	p.st["sh"] += 1
	m._release(p, "shot", null)
	m.ball.freekick = true
	m.dbgc("xoay_sut_dapphat")
	if p.tv("knuckle") > 0.0:
		m._trait_fx(p, "knuckleShot", true)
	if gk != null:
		m.shot_gk = gk
