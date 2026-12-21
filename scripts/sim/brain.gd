class_name Brain
extends RefCounted

## ═══════════════════════════════════════════════════════════════════════════
## NÃO ĐỘI — tính vị trí không bóng cho cả đội mỗi 0.2 s:
##  • Có bóng: dàn trận tấn công theo lối chơi + playstyle từng người + chạy chỗ + hỗ trợ.
##  • Không bóng: khối phòng ngự (hàng thủ / độ bó / bề ngang) + pressing + kèm người.
## Mọi tính toán trong hệ toạ độ đội (f = mét từ khung thành mình, y ngang, âm = trái).
## ═══════════════════════════════════════════════════════════════════════════

const FWD_ROLES := ["CF", "SS", "LWF", "RWF"]
const WIDE_ROLES := ["LWF", "RWF", "LMF", "RMF"]
# Xác suất triển khai NGẮN từ thủ môn theo lối chơi (còn lại: phất dài)
const RUN_TAGS := {"wall": "1-2", "third": "Người thứ 3", "overlap": "Chồng biên", "underlap": "Bó vào trong", "decoy": "Kéo người", "gap": "Băng vào khe"}
const BU_SHORT := {"possession": 0.93, "out_wide": 0.78, "quick_counter": 0.66, "long_ball_counter": 0.3, "long_ball": 0.1}

static func update_team(m: Match, T: MTeam) -> void:
	var bt := m.tf(T.idx, m.ball.pos)
	for p: MPlayer in T.on_pitch():
		p.mark_on = null
		p.mark_kind = ""
		p.cover_for = null
	if m.poss_team == T.idx:
		_attack(m, T, bt)
	else:
		_defend(m, T, bt)
		T.stats["line_sum"] += T.line_f
		T.stats["line_n"] += 1
	_hunt_keeper(m, T)
	_cover_line(m, T)
	if m.poss_team == T.idx:
		Specials.skylab_setup(m, T)
		Specials.golden_support(m, T)
		Ego.support_override(m, T, m.ball.owner if m.ball.owner != null and m.ball.owner.team == T.idx else null)
		Ego.runs_override(m, T, m.ball.owner if m.ball.owner != null and m.ball.owner.team == T.idx else null)
	else:
		Ego.apply_ace_mark(m, T)

## TM đội T rời khung thành (> 7 m) mà đội không giữ bóng, bóng trong 40 m: 1 người gần nhất (không pressing / đuổi bóng / nằm sân)
## bứt tốc lùi về che vạch vôi — điểm trên đường bóng → tâm khung, cách vạch 1.2 m (kẹp trong 2 cột dọc).
static func _cover_line(m: Match, T: MTeam) -> void:
	if not Cfg.COVER_LINE:
		return
	var ow := m.ball.owner
	if (ow != null and ow.team == T.idx) or not m.goal_open(T.idx):
		return
	var own := m.own_goal(T.idx)
	var bp := m.ball.pos
	if bp.distance_to(own) > 40.0:
		return
	var pt := own + (bp - own).normalized() * 1.2
	pt.y = clampf(pt.y, Cfg.CY - Cfg.GOAL_HALF + 0.6, Cfg.CY + Cfg.GOAL_HALF - 0.6)
	var best: MPlayer = null
	var bs := 99.0
	for p: MPlayer in T.on_pitch():
		if p.is_gk or p.ground_t > 0.0 or p.mode == MPlayer.PRESS or p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE:
			continue
		var d := p.pos.distance_to(pt)
		if d > 32.0:
			continue
		var sc := p.time_to(d) + (0.0 if ["CB", "LB", "RB", "LWB", "RWB", "DMF"].has(p.role) else 0.6)
		if sc < bs:
			bs = sc
			best = p
	if best == null:
		return
	best.shape_target = pt
	best.shape_urg = 1.0
	best.shape_tag = "Che vạch vôi"
	if best.cover_until < m.time - 2.0:
		m.dbgc("cover_line")
		m.call_fx(best, I18n.fx("call_cover_line"))
	best.cover_until = m.time + 0.3
	best.hunt_until = m.time + 0.3

## TM đang thật sự lao ra đón bóng ở điểm NGOÀI vòng cấm: được giao đuổi bóng VÀ điểm đón trong tầm `gk_reach_ok` (cùng điều kiện
## `gk_ai` — giao đuổi mà ngoài tầm thì TM đứng lại giữ khung thành).
static func gk_going_out(m: Match, g: MPlayer) -> bool:
	if not (g.mode == MPlayer.CHASE or g.mode == MPlayer.RECEIVE):
		return false
	# Ra hẳn ngoài vòng cấm (≥ 1 m) — điểm đón sát vạch thì TM vẫn gần như được dùng tay
	var rf := m.tf(g.team, g.recv_point)
	if rf.x <= Cfg.BOX_D + 1.0 and absf(rf.y) <= Cfg.BOX_HALF + 1.0:
		return false
	return gk_reach_ok(m, g, g.recv_point)

## Vùng TM được rời khung thành đuổi bóng: trong vòng cấm, hoặc PHÍA TRƯỚC vòng cấm tới 16.5 + 14·sweeper m (TM quét chặn bóng
## chọc khe). Ngang vạch vòng cấm không chạy ra 2 bên biên (trước đây TM quét chạy ra tận góc biên đuổi bóng bổng).
static func gk_reach_ok(m: Match, g: MPlayer, pt: Vector2) -> bool:
	var rf := m.tf(g.team, pt)
	var sweep := g.ps_val("sweeper")
	if rf.x <= Cfg.BOX_D:
		return absf(rf.y) <= Cfg.BOX_HALF + 1.5
	return rf.x <= Cfg.BOX_D + sweep * 14.0 and absf(rf.y) < 22.0 + sweep * 6.0

## Thủ môn đối phương lao ra NGOÀI vòng cấm đón bóng lỏng / chọc khe (không được dùng tay, không bắt bóng được): tiền đạo bứt tốc ép.
## Đội chưa có người đuổi bóng → người 1 lao thẳng vào điểm TM chạm bóng (chặn cú phá), người 2 chặn giữa TM và khung thành trống;
## đã có người đuổi bóng → thêm 1 người chặn phía khung thành chờ bóng bật ra. TM đang dẫn bóng bằng chân ngoài vòng cấm → _pressers.
static func _hunt_keeper(m: Match, T: MTeam) -> void:
	if not Cfg.GK_OUT_PRESS or m.ball.owner != null:
		return
	var O: MTeam = m.teams[1 - T.idx]
	var g := O.gk()
	if g == null or not gk_going_out(m, g):
		return
	var gp := g.recv_point
	var goal := m.goal_pos(T.idx)
	var claimed := false
	var cands: Array = []
	for p: MPlayer in T.on_pitch():
		if p.is_gk:
			continue
		if p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE:
			claimed = true
			continue
		var d := p.pos.distance_to(gp)
		if d > Cfg.GK_HUNT_R:
			continue
		var sc := p.time_to(d) - (0.5 if FWD_ROLES.has(p.role) or p.role == "AMF" else 0.0) + p.tired() * 0.6
		cands.append([sc, p])
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var n := 1 if claimed else 2
	for i in mini(n, cands.size()):
		var p: MPlayer = cands[i][1]
		var tgt := gp + (goal - gp).normalized() * minf(7.0, gp.distance_to(goal) * 0.5)
		if i == 0 and not claimed:
			tgt = gp + (p.pos - gp).normalized() * 0.8
		p.shape_target = tgt
		p.shape_urg = 1.0
		p.shape_tag = "Ép thủ môn"
		if p.hunt_until < m.time:
			m.dbgc("gk_hunt")
		p.hunt_until = m.time + 0.35
		if i == 0:
			m.call_fx(p, I18n.fx("call_keeper_out"))

static func _put(m: Match, T: MTeam, p: MPlayer, f: float, y: float, urg: float, tag: String) -> void:
	f = clampf(f, 1.0, Cfg.L - 1.0)
	y = clampf(y, -32.8, 32.8)
	p.shape_target = m.wf(T.idx, f, y)
	p.shape_urg = urg
	p.shape_tag = tag

static func _sl(T: MTeam, key: String, add := 0.0) -> float:
	return clampf(float(T.tac[key]) + add, 1.0, 10.0)

## Độ cao khối (m từ khung thành mình): vạch hàng thủ khi bóng ở giữa sân, theo thanh Hàng thủ + lối chơi + chỉ dẫn (Cfg.BLOCKS).
static func block_h(T: MTeam) -> float:
	var h := lerpf(Cfg.BLOCK_H_MIN, Cfg.BLOCK_H_MAX, (_sl(T, "line", float(T.style()["line_add"])) - 1.0) / 9.0)
	if T.has_adv("deep_line"):
		h -= 5.0
	if T.has_adv("offside_trap"):
		h += 4.0
	return h

static func block_name(T: MTeam) -> String:
	var h := block_h(T)
	return "Khối thấp" if h < 28.0 else ("Khối giữa" if h < 40.0 else "Khối cao")

# ─── TẤN CÔNG ─────────────────────────────────────────────────────────────────

static func _attack(m: Match, T: MTeam, bt: Vector2) -> void:
	var S: Dictionary = T.style()
	var now := m.time
	var counter := T.counter_active(now)
	var line_sl := _sl(T, "line", float(S["line_add"]))
	var width := clampf(float(T.tac["width"]) + float(S["width_add"]), 1.0, 12.0)
	var opp_line := m.offside_line_f(T.idx)
	T.opp_line_f = opp_line
	var back_gap := lerpf(38.0, 25.0, (line_sl - 1.0) / 9.0)
	var att_line := clampf(bt.x - back_gap, 15.0, 58.0)
	var fwd := minf(opp_line - 0.8, 101.0)
	if Cfg.BLOCKS:
		# Đội có bóng dâng theo hàng công: dài tối đa plen (46…36 m), trung vệ cao nhất amax (44…62 m), luôn cách bóng ≥ 10 m phía sau
		var lk := (line_sl - 1.0) / 9.0
		var amax := maxf(15.0, minf(lerpf(44.0, 62.0, lk), bt.x - 10.0))
		att_line = clampf(maxf(att_line, fwd - lerpf(46.0, 36.0, lk)), 15.0, amax)
	fwd = maxf(fwd, att_line + 22.0)
	var span := fwd - att_line
	var hw := lerpf(21.0, 33.0, (width - 1.0) / 9.0)
	var shift := bt.y * 0.25
	T.att_line_f = att_line
	T.fwd_f = fwd
	var carrier: MPlayer = null
	if m.ball.owner != null and m.ball.owner.team == T.idx:
		carrier = m.ball.owner
	# Bóng dạt cánh ở phần sân đối phương → tiền đạo băng sớm vào vòng cấm chờ tạt
	var cross_zone := bt.x > 58.0 and absf(bt.y) > 13.0
	var ball_side := signf(bt.y) if absf(bt.y) > 1.0 else 1.0
	var false9_done := false
	var box_cands: Array = []
	# Xoay vị trí cánh: cánh – tiền vệ – hậu vệ biên cùng phía đổi chỗ vài giây (làm rối kèm người khu vực)
	var rot := _rotation(m, T, carrier, bt)
	var trio: Array = _rot_trio(T, rot) if rot != 0.0 else []
	if rot != 0.0 and trio.is_empty():
		rot = 0.0
		T.rot_until = -99.0
	if not trio.is_empty() and m.time - T.rot_start < 0.01:
		for q: MPlayer in trio:
			if q == carrier:
				continue
			q.combo_kind = "rot"
			q.combo_t = m.time
			q.combo_by = ""
	# Triển khai từ thủ môn (phát bóng lên / TM ôm bóng / trung vệ vừa nhận ở góc vòng cấm)
	var bu := _buildup_mode(m, T, carrier, bt)
	var lk_cent := Linkup.find_family(T, "centring")
	var lk_diag := Linkup.find_family(T, "diag_long")
	var lk_shad := Linkup.find_family(T, "shadow")
	var bu_cb: Array = []
	var bu_dm: Array = []
	if bu != "":
		for q: MPlayer in T.on_pitch():
			if q.role == "CB":
				bu_cb.append(q)
			elif q.role == "DMF":
				bu_dm.append(q)
		var by_l := func(a: MPlayer, c: MPlayer) -> bool: return float(T.slot_def(a.slot).get("l", 0.0)) < float(T.slot_def(c.slot).get("l", 0.0))
		bu_cb.sort_custom(by_l)
		bu_dm.sort_custom(by_l)
	for p: MPlayer in T.on_pitch():
		if p.is_gk or p == carrier:
			continue
		var sd: Dictionary = T.slot_def(p.slot)
		var d := float(sd.get("d", 0.5))
		var l := float(sd.get("l", 0.0))
		var role := p.role
		var tag := ""
		var urg := 0.55
		match role:
			"LB", "RB":
				d = 0.3
			"LWB", "RWB":
				d = 0.62
			"CB":
				d = 0.0
			"DMF":
				d = maxf(d, 0.22)
		var f := att_line + d * span
		var y := l * hw + shift
		var sgn := signf(l) if absf(l) > 0.05 else 0.0
		# ── Hậu vệ biên ──
		if role == "LB" or role == "RB" or role == "LWB" or role == "RWB":
			if p.ps_val("stay") > 0.0:
				f = att_line + 3.0
				y = l * hw * 0.62
				tag = "Ở lại"
			elif p.ps_val("overlap") > 0.0 or T.has_adv("attacking_fullbacks"):
				f = att_line + 0.72 * span
				y = sgn * minf(hw + 1.0, 32.5)
				urg = 0.72
				tag = "Dâng biên"
			if p.ps_val("fbf") > 0.0 and bt.x > 70.0 and sgn != ball_side:
				f = minf(97.0, fwd)
				y = -ball_side * 5.0
				urg = 0.85
				tag = "Băng cột xa"
			elif Cfg.FB_ACTIVE and p.ps_val("stay") <= 0.0 and bt.x > 30.0 and bt.x < 78.0 and not cross_zone:
				if sgn == ball_side and absf(bt.y) > 12.0:
					# Cánh mình có bóng: vào half-space chếch sau bóng — điểm chuyền chéo / tam giác với cánh + tiền vệ
					f = clampf(bt.x - 6.0, att_line + 4.0, fwd - 2.0)
					y = sgn * 15.0
					urg = 0.72
					tag = "Hỗ trợ trong"
				elif sgn != ball_side and p.ps_val("overlap") <= 0.0 and not T.has_adv("attacking_fullbacks"):
					# Bóng ở cánh kia: bó vào giữa — thêm người trung lộ, chặn phản công, đường chuyền chuyển hướng ngắn
					f = att_line + 0.32 * span
					y = sgn * 9.0
					urg = 0.6
					tag = "Bó vào giữa"
		# ── Trung vệ ──
		elif role == "CB":
			if p.ps_val("buildup") > 0.0 and bt.x < 45.0:
				y = l * hw * 1.45
				tag = "Phát động"
			if p.ps_val("extra") > 0.0 and bt.x > 64.0 and now - T.regain_t > 6.0:
				f = bt.x - 9.0
				y = l * 10.0
				urg = 0.7
				tag = "Trung vệ dâng"
		# ── Tiền vệ phòng ngự ──
		elif role == "DMF":
			if T.has_adv("anchoring") or p.ps_val("anchor") > 0.0:
				f = minf(f, att_line + 9.0)
				y = shift * 0.6 + l * 6.0
				tag = "Neo"
			elif p.ps_val("deep_pm") > 0.0 and bt.x < 52.0:
				f = att_line + 1.5
				y = l * 4.0
				tag = "Lùi phát động"
		# ── Tiền vệ / tiền vệ công ──
		if p.ps_val("btb") > 0.0:
			f = lerpf(f, bt.x + 5.0, 0.45)
			tag = "Con thoi"
		if p.ps_val("hole") > 0.0:
			f = opp_line - 11.0
			y = l * hw * 0.4 + shift * 0.5
			tag = "Đứng khe"
		if p.ps_val("space") > 0.0:
			var best := _find_space(m, T, f, y)
			f = best.x
			y = best.y
			tag = "Tìm khoảng trống"
		# ── Chạy cánh ──
		if WIDE_ROLES.has(role):
			y = sgn * minf(hw, 32.5)
			if p.ps_val("wide") > 0.0 or String(T.tac["style"]) == "out_wide":
				y = sgn * 32.3
				tag = "Bám biên"
			if p.ps_val("inside") > 0.0:
				y = sgn * lerpf(hw, 12.0, p.ps_val("inside"))
				tag = "Vào trong"
				if p.psd.has("run") and p.ps_val("run") >= 0.7 and bt.x > 62.0:
					y = sgn * 9.0
					f = minf(fwd, 96.0)
					tag = "Cắt vào"
			if T.has_adv("false_nine"):
				y *= 0.72
		# ── Tiền đạo ──
		if role == "CF" or role == "SS":
			if (p.ps_val("drop") > 0.0) or (T.has_adv("false_nine") and not false9_done):
				f = opp_line - 14.0
				y = l * 6.0 + shift * 0.4
				tag = "Lùi nhận bóng"
				if T.has_adv("false_nine"):
					false9_done = true
					tag = "Số 9 ảo"
			elif p.ps_val("target") > 0.0:
				f = fwd - 1.5
				y = l * 4.0 + shift * 0.3
				tag = "Làm tường"
			elif p.ps_val("box") >= 1.0:
				f = fwd
				y = l * 5.0
				tag = "Rình vòng cấm"
			else:
				f = fwd
				tag = "Bám vạch việt vị"
		# ── Băng muộn vào vòng cấm ──
		var late_able := p.ps_val("late") > 0.0 or (p.tv("incisive_run") > 0.0 and p.group() == "MF") \
			or (T.has_adv("centering_targets") and role == "CMF")
		if late_able and bt.x > 64.0 and p.late_t <= 0.0 and p.run_cd <= 0.0 and m.rng.randf() < 0.18 * (1.0 - 0.65 * p.tired()):
			p.late_t = 3.2
			p.run_cd = 5.0
		if not lk_shad.is_empty() and carrier == lk_shad["cp"] and p == lk_shad["km"] and bt.x > 52.0 and p.late_t <= 0.0 and p.run_cd <= 0.0 and m.rng.randf() < 0.35:
			p.late_t = 3.0
			p.run_cd = 4.5
		if p.late_t > 0.0:
			f = minf(94.0, fwd)
			y = clampf(l * 9.0 - ball_side * 3.0, -10.0, 10.0)
			urg = 0.92
			tag = "Băng muộn"
		if not lk_diag.is_empty() and carrier == lk_diag["cp"] and p == lk_diag["km"] and not cross_zone and p.run_t <= 0.0 and sgn != 0.0:
			y = sgn * maxf(absf(y), 25.0)
			tag = "Mở cánh Link-up"
		# ── Kéo về nhận: đồng đội gần vừa chạy sau lưng → lùi về làm điểm chuyền (1 đi – 1 về) ──
		if Cfg.RUN_SPREAD and p.short_t > 0.0 and not cross_zone:
			f = minf(f, opp_line - 12.0)
			y = lerpf(y, bt.y, 0.3)
			urg = 0.8
			tag = "Kéo về nhận"
		# ── Tình huống tạt / căng ngang: chiếm vị trí trong vòng cấm ──
		var fbf_in := p.ps_val("fbf") > 0.0 and sgn != ball_side and (role == "LB" or role == "RB" or role == "LWB" or role == "RWB")
		var cutback_zone := Cfg.CUTBACK and bt.x > 82.0 and absf(bt.y) > 10.5
		var mid_box_in := cutback_zone and (role == "AMF" or p.ps_val("hole") > 0.0 or (role == "CMF" and m.tf(T.idx, p.pos).x > 70.0))
		var cent_km: bool = not lk_cent.is_empty() and carrier == (lk_cent["cp"] as MPlayer) and p == (lk_cent["km"] as MPlayer) and bt.x > 64.0 and absf(bt.y) > 12.0
		if (cross_zone or cutback_zone or cent_km) and (role == "CF" or role == "SS" or (WIDE_ROLES.has(role) and sgn != ball_side) or p.ps_val("box") > 0.0 or p.late_t > 0.0 or (Cfg.RUN_SPREAD and fbf_in) or mid_box_in or cent_km):
			var spot := _box_spot(p, role, sgn, ball_side, T)
			f = minf(spot.x, fwd)
			y = spot.y
			urg = 0.85
			tag = "Chờ căng ngang" if cutback_zone else "Chờ tạt"
			if Cfg.RUN_SPREAD:
				box_cands.append(p)
		if bu != "":
			var bs := _buildup_spot(p, role, bu, bu_cb, bu_dm, sgn, f, y, tag)
			f = float(bs[0])
			y = float(bs[1])
			tag = String(bs[2])
			# Trung vệ đang cầm bóng triển khai: các điểm nhận bóng nhích tới / lui "chào bóng" (không đứng trơ)
			if Cfg.BACK_SUPPORT and carrier != null and not carrier.gk_hands:
				var cfb := m.tf(T.idx, carrier.pos)
				var dvb := Vector2(cfb.x - f, cfb.y - y)
				if dvb.length() > 0.5:
					var ob := dvb.normalized() * 1.6 * sin(m.time * 1.7 + float(p.num) * 1.3)
					f += ob.x
					y += ob.y
		elif not trio.is_empty() and trio.has(p):
			# Cánh bó vào half-space · tiền vệ dạt biên dâng cao · hậu vệ biên bó vào trong phía sau
			match trio.find(p):
				0:
					f = minf(bt.x + 5.0, fwd - 1.0)
					y = rot * 11.0
				1:
					f = minf(bt.x + 9.0, fwd - 0.5)
					y = rot * 29.0
				2:
					f = bt.x - 3.0
					y = rot * 15.0
			tag = "Xoay vị trí"
			urg = 0.75
		# Không vượt vạch việt vị khi chưa chạy chỗ — bám vạch thì nhích tới / lui quanh vạch, đôi khi lố (nhạy bén tấn công thấp lố nhiều)
		if p.run_t <= 0.0:
			var cap := fwd + 0.3
			if Cfg.OFFSIDE_REAL and f >= fwd - 0.5:
				var lo := clampf(1.15 - (p.e("oaw") - 60.0) / 40.0, 0.35, 1.15)
				cap = fwd + 0.8 + Cfg.OFFSIDE_DRIFT * lo * sin(m.time * 0.7 + float(p.num) * 2.1) - 0.3
				f = maxf(f, cap - 0.6)
			f = minf(f, cap)
		# Khối dâng theo bóng: còn tụt sau vị trí > 5 m → chạy nhanh lên (trước đây đi bộ 0.55 → hàng thủ trễ ~10 m)
		if Cfg.BLOCKS and f > m.tf(T.idx, p.pos).x + 5.0 and p.group() != "FW":
			urg = maxf(urg, 0.8)
			if tag == "":
				tag = "Dâng lên"
		_put(m, T, p, f, y, urg, tag)
		if p.mode != MPlayer.CHASE and p.mode != MPlayer.RECEIVE:
			p.mode = MPlayer.SHAPE
	if Cfg.RUN_SPREAD and bu == "":
		_wing_lanes(m, T, carrier, fwd)
	if not box_cands.is_empty():
		_box_assign(m, T, box_cands, ball_side, fwd)
	if carrier != null:
		_runs(m, T, carrier, opp_line, counter, S)
		_overlap(m, T, carrier, opp_line)
		_decoy(m, T, carrier, opp_line)
		# Đang triển khai từ thủ môn: giữ cấu trúc tách rộng, không kéo trung vệ áp sát người cầm bóng
		if bu == "":
			_support(m, T, carrier, S)
			if Cfg.BACK_SUPPORT:
				_back_support(m, T, carrier)
				_open_lanes(m, T, carrier)
	elif Cfg.COMBOS and Cfg.COMBO_MASK & 16 and m.ball_pass_open and m.ball.kicker != null and m.ball.kicker.team == T.idx:
		# Chỉ khi đường chuyền đang bay (không áp lúc sút / bóng bật ra — khi đó cần ở lại tranh bóng 2)
		_keep_runs(m, T, opp_line)
	if bu == "":
		_declutter(m, T, carrier)
	for p: MPlayer in T.on_pitch():
		if p.mode == MPlayer.PRESS:
			p.mode = MPlayer.SHAPE

## Kế hoạch triển khai khi thủ môn có bóng: NGẮN = 2 trung vệ tách ra hai góc vòng cấm, số 6 lùi nhận ở vòng cung,
## hậu vệ biên dạt cao sát biên; DÀI = dâng đội hình, dồn người quanh điểm rơi tranh bóng hai, TM phất lên tiền đạo.
## Gọi khi có phát bóng lên và khi thủ môn bắt được bóng.
static func roll_buildup(m: Match, T: MTeam) -> void:
	var st := String(T.tac["style"])
	var pr := float(BU_SHORT.get(st, 0.6))
	var O: MTeam = m.teams[1 - T.idx]
	# Đối thủ pressing tầm cao: đội không chuyên kiểm soát dễ chọn phất dài
	if _engage(O) >= 86.0 and st != "possession":
		pr -= 0.12
	var gk := T.gk()
	if gk != null:
		pr += (gk.e("gcl") - 75.0) * 0.004 - gk.tv("gk_dist") * 0.6
	# Bị dẫn bàn cuối trận: phất thẳng lên cho nhanh
	if T.score < O.score and m.clock >= 80.0 * 60.0:
		pr -= 0.3
	# HLV máy: bị pressing ép mất bóng nhiều → thủ môn phất dài vượt tuyến pressing
	if Cfg.AI_ADAPT and (T.ai_flags.get("fix", {}) as Dictionary).has("go_long"):
		pr -= 0.35
	T.bu_plan = "short" if m.rng.randf() < pr else "long"

static func _engage(T: MTeam) -> float:
	return float(T.style()["engage"]) + (float(T.tac["press"]) - 5.0) * 4.0

static func _buildup_mode(m: Match, T: MTeam, carrier: MPlayer, bt: Vector2) -> String:
	if not Cfg.BUILDUP:
		return ""
	if m.phase == Match.DEAD:
		if String(m.restart.get("kind", "")) == "goalkick" and int(m.restart.get("team", -1)) == T.idx:
			return T.bu_plan
		return ""
	if carrier == null:
		return ""
	if carrier.is_gk and carrier.gk_hands:
		return T.bu_plan
	if T.bu_plan == "short" and bt.x < 18.0 and (carrier.is_gk or carrier.role == "CB"):
		return "short"
	return ""

## Vị trí triển khai (khung đội: f từ khung thành mình, y ngang). Trả [f, y, nhãn].
static func _buildup_spot(p: MPlayer, role: String, bu: String, cbs: Array, dms: Array, sgn: float, f: float, y: float, tag: String) -> Array:
	var n := cbs.size()
	var i := cbs.find(p)
	var mid_cb := n >= 3 and i > 0 and i < n - 1
	var side := -1.0 if i == 0 else 1.0
	if bu == "short":
		if role == "CB":
			if n == 1 or mid_cb:
				return [12.5, 0.0, "Phát động"]
			return [7.5 if n == 2 else 9.0, side * (16.5 if n == 2 else 19.0), "Tách rộng"]
		if role == "DMF":
			if dms.size() == 1:
				return [19.5, 0.0, "Lùi nhận bóng"]
			return [21.0, (-1.0 if dms.find(p) == 0 else 1.0) * 8.0, "Lùi nhận bóng"]
		if role == "LB" or role == "RB":
			return [25.0, sgn * 30.5, "Dạt biên"]
		if role == "LWB" or role == "RWB":
			return [33.0, sgn * 31.5, "Dạt biên"]
		return [maxf(f, 30.0), y, tag]
	# Phát dài
	if role == "CB":
		if mid_cb:
			return [18.0, 0.0, ""]
		return [22.0, side * (10.0 if n == 2 else 15.0), ""]
	if role == "LB" or role == "RB":
		return [33.0, sgn * 27.0, ""]
	if role == "LWB" or role == "RWB":
		return [42.0, sgn * 29.0, ""]
	if role == "DMF":
		return [36.0, y * 0.5, ""]
	if p.group() == "MF":
		return [maxf(f, 47.0), y * 0.8, "Tranh bóng hai"]
	return [maxf(f, 58.0), y * 0.7, "Chờ bóng dài"]

## Phát bóng lên: đối thủ đứng NGOÀI vòng cấm tới khi bóng lăn (luật). Đội pressing tầm cao chốt sẵn 3 người
## ở mép vòng cấm chặn 2 trung vệ tách rộng + che số 6 (chỉ khi đội phát bóng định triển khai ngắn).
static func _goalkick_press(m: Match, A: MTeam, D: MTeam) -> void:
	if not Cfg.BUILDUP:
		return
	if _engage(D) >= 86.0 and A.bu_plan == "short":
		var spots: Array = [Vector2(18.5, -13.0), Vector2(18.5, 13.0), Vector2(20.0, 0.0)]
		var cands: Array = []
		for p: MPlayer in D.on_pitch():
			if not p.is_gk:
				cands.append([m.tf(A.idx, p.target).x, p])
		cands.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) < float(c[0]))
		var used := {}
		for s: Vector2 in spots:
			var best: MPlayer = null
			var bd := 1e9
			for k in mini(4, cands.size()):
				var q: MPlayer = cands[k][1]
				if used.has(q):
					continue
				var dd := m.tf(A.idx, q.target).distance_to(s)
				if dd < bd:
					bd = dd
					best = q
			if best != null:
				used[best] = true
				best.target = m.wf(A.idx, s.x, s.y)
				best.shape_tag = "Pressing phát bóng"
	for p: MPlayer in D.on_pitch():
		var tf := m.tf(A.idx, p.target)
		if tf.x < Cfg.BOX_D + 0.8 and absf(tf.y) < Cfg.BOX_HALF + 0.8:
			p.target = m.wf(A.idx, Cfg.BOX_D + 1.0, tf.y)

static func _box_spot(p: MPlayer, role: String, sgn: float, ball_side: float, T: MTeam) -> Vector2:
	if role == "CF" or role == "SS":
		if p.ps_val("target") > 0.0 or p.ps_val("box") > 0.0:
			return Vector2(97.5, ball_side * 1.5)
		return Vector2(99.0, ball_side * 3.5)
	if WIDE_ROLES.has(role):
		return Vector2(98.0, -ball_side * 5.5)
	return Vector2(93.0, -ball_side * 1.5)

## Chia vùng vòng cấm khi tạt (mỗi vùng 1 người): cột gần · cột xa · giữa (chấm phạt đền) · mép vòng cấm (bóng cắt ngược /
## bóng 2) · sau cột xa. Tiền đạo / người không chiến tốt chọn trước; cánh phía xa + hậu vệ biên băng lên ưu tiên cột xa;
## tiền vệ băng muộn ưu tiên mép vòng cấm. Thừa người → giữ điểm cũ (bước tách điểm đến sẽ giãn ra).
const BOX_ZONES := [["Cột gần", Vector2(96.5, 3.5)], ["Cột xa", Vector2(97.0, -6.5)], ["Giữa vòng cấm", Vector2(92.0, -0.5)],
	["Mép vòng cấm", Vector2(84.5, 5.0)], ["Sau cột xa", Vector2(94.0, -13.0)]]
const CUTBACK_ZONES := [["Cột gần", Vector2(98.0, 3.2)], ["Cột xa", Vector2(97.5, -6.2)], ["Tuyến 2", Vector2(91.5, 0.5)],
	["Mép vòng cấm", Vector2(86.5, 3.8)], ["Sau cột xa", Vector2(94.0, -12.5)]]

static func _box_assign(m: Match, T: MTeam, cands: Array, ball_side: float, fwd: float) -> void:
	# Lấp vùng theo thứ tự quan trọng (cột gần → cột xa → giữa/tuyến 2 → mép → sau cột xa), mỗi vùng lấy người hợp nhất còn lại
	var bf := m.tf(T.idx, m.ball.pos)
	var zones: Array = CUTBACK_ZONES if (Cfg.CUTBACK and bf.x > 84.0 and absf(bf.y) > 10.5) else BOX_ZONES
	var left := cands.duplicate()
	for k in zones.size():
		if left.is_empty():
			return
		var best: MPlayer = null
		var bs := -1e9
		for p: MPlayer in left:
			var sc := _zone_fit(T, p, k, ball_side)
			if sc > bs or (is_equal_approx(sc, bs) and best != null and p.id < best.id):
				bs = sc
				best = p
		left.erase(best)
		var z: Vector2 = zones[k][1]
		_put(m, T, best, minf(z.x, fwd), z.y * ball_side, 0.85, String(zones[k][0]))

static func _aerial(p: MPlayer) -> float:
	return (p.e("hea") * 1.4 + p.e("jmp") + p.e("phy") * 0.6) / 300.0

static func _box_prio(p: MPlayer) -> float:
	return (2.0 if (p.role == "CF" or p.role == "SS") else 0.0) + _aerial(p) + p.ps_val("box") * 0.5

static func _zone_fit(T: MTeam, p: MPlayer, k: int, side: float) -> float:
	var cf := 1.0 if (p.role == "CF" or p.role == "SS") else 0.0
	var l := float(T.slot_def(p.slot).get("l", 0.0))
	var far := 1.0 if (signf(l) != side and absf(l) > 0.05 and (WIDE_ROLES.has(p.role) or ["LB", "RB", "LWB", "RWB"].has(p.role))) else 0.0
	var fbf := 1.0 if p.ps_val("fbf") > 0.0 else 0.0
	var late := 1.0 if (p.late_t > 0.0 or p.ps_val("late") > 0.0) else 0.0
	var mid := 1.0 if ["CMF", "AMF", "DMF"].has(p.role) else 0.0
	var air := _aerial(p)
	var lk_cent_b := 0.85 if Linkup.find_family(T, "centring").get("km") == p else 0.0
	match k:
		0:
			return cf * 2.0 + air * 1.5 + p.ps_val("box") * 0.5 + p.ps_val("target") * 0.3 + lk_cent_b
		1:
			return far * 2.2 + fbf * 1.0 + air * 1.0 + cf * 0.8
		2:
			return cf * 1.6 + late * 1.0 + air * 0.8 + p.ps_val("target") * 0.5 + p.ps_val("hole") * 0.9 + (0.65 if p.role == "AMF" else 0.0) + lk_cent_b
		3:
			return mid * 2.0 + late * 0.5 + p.e("kpw") / 120.0 - cf * 1.0
		4:
			return fbf * 2.0 + far * 1.2 - cf * 0.5
	return 0.0

## Khe hở giữa các hậu vệ trên hàng thủ đối phương (khung đội, trục ngang): khe rộng + gần mình, tránh làn đồng đội đã chạy.
## Người đọc trận kém (oaw thấp) chọn kém chuẩn hơn (lệch về làn đang đứng).
static func _gap_y(m: Match, T: MTeam, y0: float, opp_line: float, taken: Array, oaw: float) -> float:
	var ys: Array = [-33.0, 33.0]
	for o: MPlayer in (m.teams[1 - T.idx] as MTeam).on_pitch():
		if o.is_gk:
			continue
		var of := m.tf(T.idx, o.pos)
		if of.x > opp_line - 7.0:
			ys.append(of.y)
	ys.sort()
	var best := clampf(y0, -26.0, 26.0)
	var bs := -1e9
	var read := clampf((oaw - 55.0) / 40.0, 0.2, 1.0)
	for i in ys.size() - 1:
		var w := float(ys[i + 1]) - float(ys[i])
		if w < 6.0:
			continue
		var c := clampf((float(ys[i]) + float(ys[i + 1])) * 0.5, -27.0, 27.0)
		var sc := minf(w, 22.0) * 0.6 * read - absf(c - y0) * 0.45
		for t in taken:
			if absf(c - float(t)) < 7.0:
				sc -= 20.0
		if sc > bs:
			bs = sc
			best = c
	return best

static func _run_tag(p: MPlayer, pf: Vector2) -> String:
	if p.run_y > 900.0:
		return "Chạy sau lưng"
	return "Chạy chéo vào khe" if absf(p.run_y - pf.y) > 7.0 else "Chạy sau lưng"

## 1 đi – 1 về: đồng đội tấn công gần nhất (không đang chạy) lùi về làm điểm chuyền ~2.2 s, kéo hậu vệ theo ra khỏi khe.
static func _come_short(m: Match, T: MTeam, runner: MPlayer, rf: Vector2, opp_line: float) -> void:
	var best: MPlayer = null
	var bs := 0.0
	for q: MPlayer in T.on_pitch():
		if q == runner or q.is_gk or q.group() == "DF" or q.run_t > 0.0 or q.short_t > 0.0 or q.late_t > 0.0 or q == m.ball.owner:
			continue
		var qf := m.tf(T.idx, q.pos)
		var d := qf.distance_to(rf)
		if d > 18.0 or qf.x < opp_line - 16.0:
			continue
		var s := 1.0 - d / 20.0 + q.ps_val("drop") * 0.6 + q.ps_val("hole") * 0.3 + q.ps_val("space") * 0.3 - q.ps_val("run") * 0.3
		if s > bs:
			bs = s
			best = q
	if best != null and m.rng.randf() < 0.55:
		best.short_t = 2.2
		m.dbgc("run_come_short")

## Nhường làn biên: hậu vệ biên dâng sát biên mà người chạy cánh cùng phía cũng đứng biên gần đó (chênh < 12 m dọc)
## → người chạy cánh bó vào half-space và đứng cao hơn; nếu người chạy cánh là kiểu bám biên (Cross Specialist / Tấn công biên)
## thì hậu vệ biên bó vào trong thay. Người đang cầm bóng / chạy phối hợp / tranh bóng giữ nguyên.
static func _wing_lanes(m: Match, T: MTeam, carrier: MPlayer, fwd: float) -> void:
	for side in [-1.0, 1.0]:
		var fb: MPlayer = null
		var w: MPlayer = null
		for p: MPlayer in T.on_pitch():
			var l := float(T.slot_def(p.slot).get("l", 0.0))
			if signf(l) != side or absf(l) < 0.05:
				continue
			if ["LB", "RB", "LWB", "RWB"].has(p.role):
				fb = p
			elif WIDE_ROLES.has(p.role) and (w == null or float(T.slot_def(p.slot).get("d", 0.0)) > float(T.slot_def(w.slot).get("d", 0.0))):
				w = p
		if fb == null or w == null:
			continue
		var ft := m.tf(T.idx, fb.pos if fb == carrier else fb.shape_target)
		var wt := m.tf(T.idx, w.pos if w == carrier else w.shape_target)
		if ft.y * side < 24.0 or wt.y * side < 22.0 or absf(ft.x - wt.x) > 12.0:
			continue
		var busy := func(q: MPlayer) -> bool: return q == carrier or (q.run_t > 0.0 and q.run_kind != "") or q.mode == MPlayer.CHASE \
			or q.mode == MPlayer.RECEIVE or BOX_TAGS.has(q.shape_tag)
		var hug := w.ps_val("wide") > 0.0 or String(T.tac["style"]) == "out_wide"
		if (hug or busy.call(w)) and not busy.call(fb) and fb.ps_val("stay") <= 0.0:
			# Người chạy cánh giữ biên → hậu vệ biên bó vào half-space phía sau
			_put(m, T, fb, minf(ft.x, wt.x - 3.0), side * 15.0, fb.shape_urg, "Bó vào trong")
			m.dbgc("wing_fb_inside")
		elif not busy.call(w):
			_put(m, T, w, minf(maxf(wt.x, ft.x + 7.0), fwd - 0.5), side * lerpf(14.0, 11.0, w.ps_val("inside")), maxf(w.shape_urg, 0.65), "Nhường biên")
			m.dbgc("wing_w_inside")

## Tách điểm đến ở phần sân đối phương: không để 2 đồng đội cùng lao về 1 điểm (< RUN_SEP m). Người ưu tiên cao giữ đích
## (phối hợp > chạy sau lưng > băng muộn > vùng vòng cấm > đứng vị trí), người sau dạt ngang sang làn trống / lùi 1 tuyến.
static func _declutter(m: Match, T: MTeam, carrier: MPlayer) -> void:
	if not Cfg.RUN_SPREAD:
		return
	var fixed: Array = []
	if carrier != null:
		fixed.append(m.tf(T.idx, carrier.pos))
	var lst: Array = []
	for p: MPlayer in T.on_pitch():
		if p.is_gk or p == carrier or p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE:
			continue
		var tg := m.tf(T.idx, p.shape_target)
		if tg.x < 58.0:
			continue
		var pr := 1.0
		if p.run_t > 0.0 and p.run_kind != "":
			pr = 4.0
		elif p.mode == MPlayer.RUN:
			pr = 3.0
		elif p.late_t > 0.0:
			pr = 2.5
		elif BOX_TAGS.has(p.shape_tag):
			pr = 2.0
		if p.group() == "FW":
			pr += 0.1
		lst.append([pr, p.id, p, tg])
	lst.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) > float(c[0]) if not is_equal_approx(float(a[0]), float(c[0])) else String(a[1]) < String(c[1]))
	var sep := Cfg.RUN_SEP
	for e: Array in lst:
		var p: MPlayer = e[2]
		var tg: Vector2 = e[3]
		if _min_d(tg, fixed) >= sep:
			fixed.append(tg)
			continue
		var runner := p.mode == MPlayer.RUN or p.late_t > 0.0
		var offs: Array = [Vector2(0, 7), Vector2(0, -7), Vector2(0, 11), Vector2(0, -11), Vector2(0, 15), Vector2(0, -15)]
		if not runner:
			offs.append_array([Vector2(-7, 0), Vector2(-6, 6), Vector2(-6, -6), Vector2(-10, 0)])
		var best := tg
		var bs := -1e9
		for off: Vector2 in offs:
			var c := tg + off
			c.y = clampf(c.y, -31.5, 31.5)
			if not runner:
				c.x = minf(c.x, T.fwd_f)
			var sc := minf(_min_d(c, fixed), sep * 1.6) * 2.0 - off.length() * 0.3
			if sc > bs:
				bs = sc
				best = c
		p.shape_target = m.wf(T.idx, best.x, best.y)
		if p.run_t > 0.0 and p.run_kind == "" and p.run_y < 900.0:
			p.run_y = best.y
		fixed.append(best)
		m.dbgc("run_declutter")

const BOX_TAGS := ["Cột gần", "Cột xa", "Giữa vòng cấm", "Mép vòng cấm", "Sau cột xa", "Chờ tạt"]

static func _min_d(v: Vector2, pts: Array) -> float:
	var md := 99.0
	for q: Vector2 in pts:
		md = minf(md, v.distance_to(q))
	return md

static func _find_space(m: Match, T: MTeam, f: float, y: float) -> Vector2:
	var best := Vector2(f, y)
	var bs := -1.0
	var O: MTeam = m.teams[1 - T.idx]
	for k in 7:
		var cand := Vector2(f, y)
		if k > 0:
			cand += Vector2(6.0, 0).rotated(TAU * float(k) / 6.0)
		var w := m.wf(T.idx, cand.x, cand.y)
		var nd := 99.0
		for o: MPlayer in O.on_pitch():
			nd = minf(nd, o.pos.distance_to(w))
		if nd > bs:
			bs = nd
			best = cand
	return best

## Chạy chỗ sau lưng hàng thủ: cầu thủ "đứng trên vai" hậu vệ cuối, sẵn sàng bứt tốc khi có đường chọc khe.
static func _runs(m: Match, T: MTeam, carrier: MPlayer, opp_line: float, counter: bool, S: Dictionary) -> void:
	var cf := m.tf(T.idx, carrier.pos)
	var O: MTeam = m.teams[1 - T.idx]
	var ogk := O.gk()
	var gk_f := m.tf(T.idx, ogk.pos).x if ogk != null else Cfg.L
	var space := gk_f - opp_line
	for p: MPlayer in T.on_pitch():
		if p.is_gk or p == carrier:
			continue
		var pf := m.tf(T.idx, p.pos)
		if p.run_t > 0.0:
			# Chạy phối hợp: tới điểm hẹn (không vượt vạch việt vị trước khi bóng đi)
			if p.run_kind != "":
				if m.time < p.run_go_t:
					continue
				var rs: Vector2 = p.run_spot
				_put(m, T, p, minf(rs.x, opp_line - 0.3), rs.y, 1.0, String(RUN_TAGS.get(p.run_kind, "Chạy chỗ")))
				p.mode = MPlayer.RUN
				continue
			var tf_y := clampf(pf.y + p.run_side * 5.0, -26.0, 26.0)
			var rtag := "Chạy sau lưng"
			if Cfg.RUN_SPREAD and p.run_y < 900.0:
				tf_y = p.run_y
				rtag = _run_tag(p, pf)
			_put(m, T, p, opp_line + p.run_err - 0.4, tf_y, 1.0, rtag)
			p.mode = MPlayer.RUN
			continue
		p.run_kind = ""
		p.run_y = 999.0
		if p.mode == MPlayer.RUN:
			p.mode = MPlayer.SHAPE
		if p.run_cd > 0.0 or space < 9.0:
			continue
		var base_run := p.ps_val("run") + p.tv("incisive_run") * 0.4
		if T.has_adv("false_nine") and WIDE_ROLES.has(p.role):
			base_run += 0.4
		if base_run <= 0.05:
			continue
		var lk_rm := Linkup.run_mult(T, carrier, p)
		if not counter and cf.x < (24.0 if lk_rm >= 2.0 else 38.0):
			continue
		if pf.x < cf.x - 8.0 or pf.x < opp_line - 16.0:
			continue
		var pr := 0.055 * base_run * float(S["run"]) * lk_rm * (2.2 if counter else 1.0) * (0.55 + p.e("oaw") / 200.0)
		# Đuối sức: ít khởi động chạy chỗ hẳn
		pr *= 1.0 - 0.65 * p.tired()
		# Thời điểm chạy đọc người cầm bóng: đang có thời gian + hướng về khung thành → chạy nhiều hơn
		if Cfg.COMBOS and Cfg.COMBO_MASK & 8 and m.pressure(carrier) < 0.3 and carrier.face.dot((m.goal_pos(T.idx) - carrier.pos).normalized()) > 0.4:
			pr *= 1.3
		if m.rng.randf() < pr:
			p.run_t = 2.4
			p.run_cd = 4.5
			p.run_side = -signf(pf.y) * m.rng.randf_range(0.2, 1.0) if absf(pf.y) > 4.0 else m.rng.randf_range(-1.0, 1.0)
			# Người đọc trận kém dễ bị việt vị (chạy sớm)
			p.run_err = m.rng.randf_range(-0.7, 1.3) * (1.35 - p.e("oaw") / 100.0)
			var ry := pf.y
			if Cfg.RUN_SPREAD:
				# Chọn khe hở giữa các hậu vệ (rộng + gần mình, tránh làn đồng đội đang chạy) — người đọc trận tốt chọn khe chuẩn hơn
				var taken: Array = []
				for q: MPlayer in T.on_pitch():
					if q != p and q.run_t > 0.0 and q.run_y < 900.0:
						taken.append(q.run_y)
				ry = _gap_y(m, T, pf.y, opp_line, taken, p.e("oaw"))
				p.run_y = ry
				_come_short(m, T, p, pf, opp_line)
			_put(m, T, p, opp_line + p.run_err - 0.4, ry, 1.0, _run_tag(p, pf) if Cfg.RUN_SPREAD else "Chạy sau lưng")
			p.mode = MPlayer.RUN

# ─── PHỐI HỢP TẤN CÔNG ────────────────────────────────────────────────────────

## Gọi ngay khi có đường chuyền tới đồng đội: kích hoạt 1-2 (người chuyền băng lên nhận lại) hoặc người thứ 3
## (cầu thủ khác băng xuống chờ người nhận nhả / chọc khe). Tỉ lệ theo lối chơi + Tiki-taka + playstyle/trait.
static func on_pass(m: Match, p: MPlayer, q: MPlayer, kind: String) -> void:
	if not Cfg.COMBOS or q == null or q.team != p.team or p.is_gk or q.is_gk:
		return
	# Golden Combi: cả đường chọc khe giữa cặp cũng kéo theo pha băng lên nhận lại
	if kind != "pass" and kind != "lofted" and not (kind == "through" and Specials.golden_pair(p, q)):
		return
	var T: MTeam = m.teams[p.team]
	var pf := m.tf(p.team, p.pos)
	var qf := m.tf(p.team, q.pos)
	if qf.x < 38.0 or qf.x > 90.0:
		return
	var opp_line := m.offside_line_f(p.team)
	var ogk: MPlayer = (m.teams[1 - p.team] as MTeam).gk()
	var space := (m.tf(p.team, ogk.pos).x if ogk != null else Cfg.L) - opp_line
	var flair := 1.0
	if T.has_adv("tiki_taka"):
		flair *= 1.5
	match String(T.tac["style"]):
		"possession":
			flair *= 1.2
		"long_ball":
			flair *= 0.6
	# 1) Chuyền và băng lên nhận lại (1-2): vòng qua người kèm người nhận, phía người chuyền đang đứng
	var d := p.pos.distance_to(q.pos)
	# Golden Combi: cặp Tsubasa ⇄ Misaki gần như luôn ban bật 1-2 với nhau, kể cả xa hơn / sâu hơn
	var gold := Specials.golden_pair(p, q)
	var vert_entry := qf.x > pf.x + 5.5 and qf.x >= 48.0
	var q_pinned := false
	for o: MPlayer in (m.teams[1 - p.team] as MTeam).on_pitch():
		if o.is_gk:
			continue
		if o.pos.distance_to(q.pos) < 4.5 and m.tf(p.team, o.pos).x >= qf.x - 0.5:
			q_pinned = true
			break
	var lk_pq := Linkup.pair_for(T, p, q)
	var lk_cut := not lk_pq.is_empty() and String(lk_pq["family"]) == "cut_in"
	var w_ok := (pf.x > 40.0 and d > 6.0 and d < 22.0 and p.run_cd <= 0.0) or (gold and pf.x > 30.0 and d > 4.0 and d < 30.0)
	if Cfg.COMBO_MASK & 1 and (kind == "pass" or gold) and w_ok and p.role != "CB" and p.tired() < 0.6:
		var lane_open := m.nearest_opp_dist(p.team, m.wf(p.team, minf(qf.x + 6.0, opp_line - 1.0), pf.y)) > 3.8
		var pr := (0.14 + (0.12 if lane_open else 0.0)) * flair * (1.0 + p.tv("one_touch") * 0.5 + q.tv("one_touch") * 0.8 + p.tv("incisive_run") * 0.6 + p.ps_val("run") * 0.3) * (0.7 + p.e("oaw") / 300.0)
		if vert_entry and q_pinned and not gold and space >= 10.0:
			pr *= 0.65
		if lk_cut:
			pr = maxf(pr * 2.4, 0.68)
		if gold:
			pr = 1.0 if T.gc_goal > 0 else 0.85
		if m.rng.randf() < pr:
			var side := signf(pf.y - qf.y) if absf(pf.y - qf.y) > 1.0 else (1.0 if m.rng.randf() < 0.5 else -1.0)
			# Chuỗi Golden Combi: chạy zig-zag — lên 8 m, giãn ngang 8 m (không đâm sát người nhận → còn góc trả lại)
			var w_ahead := 8.0 if gold and T.gc_goal > 0 else 11.0
			var w_lat := 8.0 if gold and T.gc_goal > 0 else 5.0
			var w_y := clampf(qf.y * 0.45, -14.0, 14.0) if lk_cut else clampf(qf.y + side * w_lat, -30.0, 30.0)
			_start_combo(m, p, "wall", Vector2(minf(qf.x + w_ahead, opp_line - 0.4), w_y), 2.2, 4.0, q.id)
			q.wall_for = p.id
			q.wall_t = m.time
			return
	# 2) Người thứ 3 (Up-Back-Through): người nhận đứng quay lưng / bị kèm sau lưng / lùi nhận → 1 người khác băng xuống sau lưng hàng thủ
	if space < 9.0 or not (Cfg.COMBO_MASK & 2):
		return
	var slk := Linkup.find_family(T, "shadow")
	var drop := ["Lùi nhận bóng", "Số 9 ảo", "Làm tường"].has(q.shape_tag) or (q.group() == "FW" and qf.x < opp_line - 6.0)
	var base_p := 0.54 if (vert_entry and q_pinned) else (0.34 if drop else 0.14)
	if not slk.is_empty() and q == slk["cp"]:
		base_p = maxf(base_p, 0.72)
	if m.rng.randf() >= minf(0.84, base_p * flair):
		return
	var best: MPlayer = null
	var bs := 0.25
	for c: MPlayer in T.on_pitch():
		if c == p or c == q or c.is_gk or c.role == "CB" or c.run_t > 0.0 or c.run_cd > 0.0 or c.tired() >= 0.6:
			continue
		var cf := m.tf(c.team, c.pos)
		if cf.x < qf.x - 10.0 or cf.x > opp_line - 1.0:
			continue
		var dq := c.pos.distance_to(q.pos)
		if dq < 6.0 or dq > 26.0:
			continue
		var s := c.ps_val("run") + c.ps_val("late") * 0.6 + c.ps_val("hole") * 0.55 + c.tv("incisive_run") * 0.5 - dq / 60.0
		if ["AMF", "CMF", "SS", "LWF", "RWF", "LMF", "RMF"].has(c.role):
			s += 0.3
		if not slk.is_empty() and q == slk["cp"] and c == slk["km"]:
			s += 1.5
		if s > bs:
			bs = s
			best = c
	if best != null:
		var bf := m.tf(best.team, best.pos)
		_start_combo(m, best, "third", Vector2(opp_line - 0.4, clampf(bf.y * 0.6 + qf.y * 0.2, -24.0, 24.0)), 2.8, 5.0, q.id)
		q.third_for = best.id
		q.third_t = m.time
		if vert_entry and q_pinned:
			m.dbgc("ubt_trigger")

## Chạy nghi binh: tiền đạo dạt ra kênh giữa trung vệ – hậu vệ biên (hoặc lùi sâu nếu là số 9 ảo / tiền đạo lùi sâu)
## kéo trung vệ theo; 1 tiền vệ canh nhịp chậm ~0.6 s rồi băng vào khe vừa mở.
static func _decoy(m: Match, T: MTeam, carrier: MPlayer, opp_line: float) -> void:
	if not Cfg.COMBOS or not (Cfg.COMBO_MASK & 64) or carrier.group() == "FW":
		return
	var cf := m.tf(T.idx, carrier.pos)
	if cf.x < 45.0 or cf.x > 78.0 or m.pressure(carrier) > 0.5:
		return
	# Khối thủ lùi sâu sát vòng cấm thì không có khe để băng vào
	var ogk: MPlayer = (m.teams[1 - T.idx] as MTeam).gk()
	if opp_line > 84.0 or (m.tf(T.idx, ogk.pos).x if ogk != null else Cfg.L) - opp_line < 14.0:
		return
	var fw: MPlayer = null
	var bf := -1.0
	for p: MPlayer in T.on_pitch():
		if p.run_t > 0.0 and (p.run_kind == "decoy" or p.run_kind == "gap"):
			return
		if (p.role == "CF" or p.role == "SS") and p.run_t <= 0.0 and p.run_cd <= 0.0 and p.tired() < 0.6:
			var sc := 1.0 + p.ps_val("decoy") * 2.0 + p.ps_val("drop")
			if sc > bf:
				bf = sc
				fw = p
	if fw == null:
		return
	var pr := 0.035 * (1.0 + fw.ps_val("decoy") * 1.5 + (0.8 if T.has_adv("false_nine") else 0.0) + (0.5 if T.has_adv("tiki_taka") else 0.0))
	if m.rng.randf() >= pr:
		return
	var ff := m.tf(T.idx, fw.pos)
	# Người băng vào khe: tiền vệ / cánh bó vào phía sau tiền đạo
	var ex: MPlayer = null
	var be := 0.2
	for p: MPlayer in T.on_pitch():
		if p == fw or p == carrier or p.is_gk or p.group() == "DF" or p.run_t > 0.0 or p.run_cd > 0.0 or p.tired() >= 0.6:
			continue
		var pf := m.tf(T.idx, p.pos)
		if pf.x < cf.x - 6.0 or pf.x > opp_line - 3.0 or absf(pf.y - ff.y) > 22.0:
			continue
		var s := p.ps_val("late") + p.ps_val("hole") * 0.6 + p.ps_val("run") * 0.5 + p.tv("incisive_run") * 0.5 - absf(pf.y - ff.y) / 60.0
		if ["AMF", "CMF", "SS"].has(p.role):
			s += 0.35
		if s > be:
			be = s
			ex = p
	if ex == null:
		return
	var drop := fw.ps_val("drop") > 0.0 or T.has_adv("false_nine")
	var side := signf(cf.y) if absf(cf.y) > 4.0 else (1.0 if m.rng.randf() < 0.5 else -1.0)
	var dspot := Vector2(opp_line - 13.0, ff.y * 0.5) if drop else Vector2(opp_line - 1.0, side * 16.0)
	_start_combo(m, fw, "decoy", dspot, 2.6, 6.0, "")
	fw.combo_kind = ""
	var gap_spot := Vector2(opp_line - 0.4, clampf(ff.y, -12.0, 12.0))
	# Hậu vệ gần tiền đạo nhất có thể cắn câu (đọc trận kém dễ cắn): bám theo ~1.8 s, khe phía sau mở ra
	var vic: MPlayer = null
	var vd := 12.0
	for o: MPlayer in (m.teams[1 - T.idx] as MTeam).on_pitch():
		var dd := o.pos.distance_to(fw.pos)
		if not o.is_gk and o.group() == "DF" and dd < vd:
			vd = dd
			vic = o
	if vic != null and m.rng.randf() < clampf(1.35 - vic.e("daw") / 100.0 - vic.tv("mark"), 0.1, 0.85):
		vic.bite_on = fw.id
		vic.bite_until = m.time + 1.8
		m.dbgc("combo_bite")
		# Khe = đúng chỗ hậu vệ vừa bỏ trống; trung vệ đá cặp bọc lót chậm 1 nhịp
		var vf := m.tf(T.idx, vic.pos)
		gap_spot = Vector2(minf(vf.x, opp_line - 0.4), clampf(vf.y, -14.0, 14.0))
		var mate: MPlayer = null
		var md := 15.0
		for o2: MPlayer in (m.teams[1 - T.idx] as MTeam).on_pitch():
			var d2 := o2.pos.distance_to(vic.pos)
			if o2 != vic and not o2.is_gk and o2.group() == "DF" and d2 < md:
				md = d2
				mate = o2
		if mate != null:
			mate.wait = maxf(mate.wait, 0.45 - (mate.e("daw") - 60.0) * 0.006)
	_start_combo(m, ex, "gap", gap_spot, 2.6, 6.0, "", 0.6)

## Xoay vị trí cánh: bóng ở 1 cánh khu giữa sân, đội đang ổn định → kích hoạt ~7 s (hồi 16 s). Kiểm soát / Tiki-taka /
## Tấn công biên hay xoay hơn; cánh "Cánh tự do" (Roaming Flank) càng hay.
static func _rotation(m: Match, T: MTeam, carrier: MPlayer, bt: Vector2) -> float:
	if not Cfg.COMBOS or not (Cfg.COMBO_MASK & 32):
		return 0.0
	if m.time < T.rot_until:
		return T.rot_side
	if carrier == null or m.time < T.rot_cd_until or bt.x < 40.0 or bt.x > 80.0 or absf(bt.y) < 8.0:
		return 0.0
	var pr := 0.03
	if T.has_adv("tiki_taka"):
		pr *= 1.5
	if ["possession", "out_wide"].has(String(T.tac["style"])):
		pr *= 1.3
	if m.rng.randf() >= pr:
		return 0.0
	# Người cầm bóng thuộc tam giác thì giữ vị trí, 2 người còn lại đổi chỗ
	if _rot_trio(T, signf(bt.y)).is_empty():
		return 0.0
	T.rot_side = signf(bt.y)
	T.rot_start = m.time
	T.rot_until = m.time + 7.0
	T.rot_cd_until = m.time + 16.0
	m.dbgc("combo_rot_start")
	return T.rot_side

## [cánh, tiền vệ, hậu vệ biên] cùng phía (rỗng nếu thiếu người).
static func _rot_trio(T: MTeam, side: float) -> Array:
	var w: MPlayer = null
	var c: MPlayer = null
	var f: MPlayer = null
	var bc := -1e9
	for p: MPlayer in T.on_pitch():
		var l := float(T.slot_def(p.slot).get("l", 0.0))
		if WIDE_ROLES.has(p.role) and signf(l) == side:
			if w == null or FWD_ROLES.has(p.role):
				w = p
		elif ["LB", "RB", "LWB", "RWB"].has(p.role) and signf(l) == side:
			f = p
		elif (p.role == "CMF" or p.role == "AMF") and l * side > bc:
			bc = l * side
			c = p
	if w == null or c == null or f == null or w.run_t > 0.0 or c.run_t > 0.0 or f.run_t > 0.0:
		return []
	return [w, c, f]

## Bóng đang trên đường chuyền (chưa ai cầm): người đang chạy phối hợp / sau lưng vẫn tiếp tục chạy, không khựng lại chờ.
static func _keep_runs(m: Match, T: MTeam, opp_line: float) -> void:
	for p: MPlayer in T.on_pitch():
		if p.run_t <= 0.0 or p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE or m.time < p.run_go_t:
			continue
		if p.run_kind != "":
			_put(m, T, p, minf(p.run_spot.x, opp_line - 0.3), p.run_spot.y, 1.0, String(RUN_TAGS.get(p.run_kind, "Chạy chỗ")))
		else:
			var pf := m.tf(T.idx, p.pos)
			if Cfg.RUN_SPREAD and p.run_y < 900.0:
				_put(m, T, p, opp_line + p.run_err - 0.4, p.run_y, 1.0, _run_tag(p, pf))
			else:
				_put(m, T, p, opp_line + p.run_err - 0.4, clampf(pf.y + p.run_side * 5.0, -26.0, 26.0), 1.0, "Chạy sau lưng")
		p.mode = MPlayer.RUN

static func _start_combo(m: Match, p: MPlayer, kind: String, spot: Vector2, dur: float, cd: float, by: String, delay := 0.0) -> void:
	p.run_kind = kind
	p.run_spot = spot
	p.run_t = dur + delay
	p.run_cd = cd + delay
	p.run_go_t = m.time + delay
	if delay <= 0.0:
		p.mode = MPlayer.RUN
	p.shape_tag = String(RUN_TAGS.get(kind, ""))
	p.combo_kind = kind
	p.combo_t = m.time
	p.combo_by = by
	m.dbgc("combo_%s_start" % kind)
	# Hậu vệ gần người chạy mải nhìn bóng → phản ứng chậm 1 nhịp (người đọc trận tốt chậm ít) — lý do phối hợp ăn được
	var near: MPlayer = null
	var nd := 8.0
	for o: MPlayer in m.teams[1 - p.team].on_pitch():
		var dd := o.pos.distance_to(p.pos)
		if not o.is_gk and dd < nd:
			nd = dd
			near = o
	if near != null:
		near.wait = maxf(near.wait, 0.3 - (near.e("daw") - 60.0) * 0.006)

## Chồng biên / bó vào trong: cầu thủ chạy cánh cầm bóng ở 1/3 cuối → hậu vệ biên cùng phía băng vượt lên
## (cánh đứng trong → chồng biên ngoài; cánh ôm biên → bó vào half-space).
static func _overlap(m: Match, T: MTeam, carrier: MPlayer, opp_line: float) -> void:
	if not Cfg.COMBOS or not (Cfg.COMBO_MASK & 4) or carrier.group() == "DF":
		return
	var cf := m.tf(T.idx, carrier.pos)
	if cf.x < 52.0 or absf(cf.y) < 14.0:
		return
	var sgn := signf(cf.y)
	var fb: MPlayer = null
	for p: MPlayer in T.on_pitch():
		if p.run_t > 0.0 and (p.run_kind == "overlap" or p.run_kind == "underlap"):
			return
		if ["LB", "RB", "LWB", "RWB"].has(p.role) and signf(float(T.slot_def(p.slot).get("l", 0.0))) == sgn:
			fb = p
	if fb == null or fb.run_cd > 0.0 or fb.ps_val("stay") > 0.0 or fb.tired() > 0.6:
		return
	if m.tf(T.idx, fb.pos).x < cf.x - 30.0:
		return
	var pr := 0.07 * (1.0 + fb.ps_val("overlap") + (0.6 if T.has_adv("attacking_fullbacks") else 0.0) + (0.5 if String(T.tac["style"]) == "out_wide" else 0.0))
	if Cfg.FB_ACTIVE and absf(cf.y) > 26.0:
		pr *= 2.0   # cánh ôm biên → hậu vệ biên bó vào trong (underlap) nhiều hơn
	if m.rng.randf() >= pr:
		return
	var under := absf(cf.y) > 26.0
	_start_combo(m, fb, "underlap" if under else "overlap", Vector2(minf(cf.x + 10.0, opp_line - 0.4), sgn * (14.0 if under else 31.0)), 2.8, 7.0, carrier.id)

## Hỗ trợ người cầm bóng: kiểm soát / tiki-taka áp sát tạo tam giác.
static func _support(m: Match, T: MTeam, carrier: MPlayer, S: Dictionary) -> void:
	var tiki := T.has_adv("tiki_taka")
	var n := 1
	var blend := 0.45
	var sd := float(S["support"])
	if String(T.tac["style"]) == "possession":
		n = 2
		blend = 0.65
	if tiki:
		n = 3
		blend = 0.82
		sd *= 0.78
	var cf := m.tf(T.idx, carrier.pos)
	if cf.x < 45.0 and Cfg.SPREAD:
		# Triển khai ở phần sân nhà: giãn rộng hơn (≥ 11.5 m — 1 người áp sát là thoát được), tối đa 2 người hỗ trợ —
		# tam giác tiki-taka sát rạt chỉ hợp ở giữa sân / 1/3 cuối, ở sân nhà sẽ thành cả cụm chuyền qua lại
		n = mini(n, 2)
		blend = minf(blend, 0.6)
		sd = maxf(sd, 11.5)
	var cands: Array = []
	for p: MPlayer in T.on_pitch():
		if p.is_gk or p == carrier or p.mode == MPlayer.RUN or p.late_t > 0.0:
			continue
		# Trung vệ giữ vị trí (lối thoát phía sau / chiều ngang), không bị kéo vào cụm hỗ trợ
		if p.role == "CB" and (cf.x > 45.0 or Cfg.SPREAD):
			continue
		cands.append([p.pos.distance_to(carrier.pos), p])
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var fwdv := (m.goal_pos(T.idx) - carrier.pos).normalized()
	var angs := [0.9, -0.9, 2.6]
	if Cfg.SPREAD and cf.x < 45.0:
		angs = [0.9, -0.9, 2.5, -2.5, 0.0]
	# Điểm hỗ trợ rơi ra ngoài / sát biên thì bỏ (trước đây bị ép vào vạch → cả nhóm dồn 1 chỗ)
	var spots: Array = []
	for a in angs:
		var sp: Vector2 = carrier.pos + fwdv.rotated(float(a)) * sd
		var spf := m.tf(T.idx, sp)
		if Cfg.SPREAD and (absf(spf.y) > 30.5 or spf.x < 3.0):
			continue
		spots.append(sp)
	var used := {}
	for i in mini(n, cands.size()):
		var p: MPlayer = cands[i][1]
		var best_k := -1
		var bd := 1e9
		for k in spots.size():
			if used.has(k):
				continue
			var spot: Vector2 = spots[k]
			var dd := spot.distance_to(p.shape_target)
			if dd < bd:
				bd = dd
				best_k = k
		if best_k < 0:
			continue
		used[best_k] = true
		var spot2: Vector2 = spots[best_k]
		spot2.x = clampf(spot2.x, 1.0, Cfg.L - 1.0)
		spot2.y = clampf(spot2.y, 1.0, Cfg.W - 1.0)
		# Không đứng việt vị
		var sf := m.tf(T.idx, spot2)
		if sf.x > T.fwd_f:
			spot2 = m.wf(T.idx, T.fwd_f, sf.y)
		p.shape_target = p.shape_target.lerp(spot2, blend)
		p.shape_urg = 0.72
		p.shape_tag = "Hỗ trợ" if not tiki else "Tiki-taka"

## Hàng thủ đỡ người cầm bóng khi triển khai ở phần sân nhà (Cfg.BACK_SUPPORT) — xem chú thích ở Cfg.
static func _back_support(m: Match, T: MTeam, carrier: MPlayer) -> void:
	var cf := m.tf(T.idx, carrier.pos)
	if cf.x > 50.0 or T.counter_active(m.time) or carrier.is_gk:
		return
	var side := signf(cf.y) if absf(cf.y) > 2.0 else 1.0
	var cbs: Array = []
	var fbs: Array = []
	var dm: MPlayer = null      # tiền vệ trụ gần bóng nhất (không có thì tiền vệ trung tâm)
	for p: MPlayer in T.on_pitch():
		if p == carrier or p.is_gk or p.mode == MPlayer.RUN or p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE:
			continue
		if p.role == "CB":
			cbs.append(p)
		elif BACK_ROLES.has(p.role):
			fbs.append(p)
		elif p.role == "DMF" or p.role == "CMF":
			var better := dm == null or (p.role == "DMF" and dm.role != "DMF") 				or (p.role == dm.role and p.pos.distance_to(carrier.pos) < dm.pos.distance_to(carrier.pos))
			if better:
				dm = p
	# Trung vệ gần bóng trước
	cbs.sort_custom(func(a: MPlayer, c2: MPlayer) -> bool: return a.pos.distance_to(carrier.pos) < c2.pos.distance_to(carrier.pos))
	var fb_carrier := carrier.role != "CB" and BACK_ROLES.has(carrier.role)
	if fb_carrier:
		if cbs.size() >= 1:
			_show(m, T, cf, cbs[0], maxf(5.0, cf.x - 7.0), cf.y - side * 12.0, 0.7, "Đỡ lưng")
		if cbs.size() >= 2:
			_show(m, T, cf, cbs[1], maxf(4.0, cf.x - 10.0), side * 2.0, 0.65, "Bọc lót giữa")
		if cbs.size() >= 3:
			_show(m, T, cf, cbs[2], maxf(4.0, cf.x - 9.0), -side * 14.0, 0.65, "Bọc lót giữa")
		if dm != null:
			_show(m, T, cf, dm, cf.x + 3.0, cf.y - side * 11.0, 0.72, "Góc chuyền")
		for q: MPlayer in fbs:
			var qf := m.tf(T.idx, q.shape_target)
			if signf(qf.y) != side and not T.has_adv("attacking_fullbacks") and q.ps_val("overlap") <= 0.0:
				_show(m, T, cf, q, maxf(qf.x, cf.x - 2.0), -side * 16.0, 0.62, "Khép vào")
	elif carrier.role == "CB":
		for q: MPlayer in cbs:
			var qf2 := m.tf(T.idx, q.pos)
			if signf(qf2.y - cf.y) == -side or absf(qf2.y - cf.y) < 4.0:
				_show(m, T, cf, q, maxf(4.0, cf.x - 1.0), clampf(cf.y - side * 17.0, -22.0, 22.0), 0.68, "Tách rộng")
				break
		for q: MPlayer in fbs:
			var qf3 := m.tf(T.idx, q.shape_target)
			if signf(qf3.y) == side:
				_show(m, T, cf, q, maxf(qf3.x, cf.x + 12.0), side * 30.5, 0.7, "Mở biên")
		if dm != null:
			_show(m, T, cf, dm, cf.x + 10.0, cf.y - side * 4.0, 0.72, "Lùi nhận")

## Đứng chờ nhận bóng không đứng trơ: nhích tới / lui 1–2 m theo hướng về phía người cầm bóng ("chào bóng", mỗi người lệch pha).
static func _show(m: Match, T: MTeam, cf: Vector2, p: MPlayer, f: float, y: float, urg: float, tag: String) -> void:
	var dv := Vector2(cf.x - f, cf.y - y)
	if dv.length() > 0.5:
		var off := dv.normalized() * 1.6 * sin(m.time * 1.7 + float(p.num) * 1.3)
		f += off.x
		y += off.y
	_put(m, T, p, f, y, urg, tag)

## Mở góc chuyền: đồng đội cách người cầm bóng 6–30 m mà đường chuyền tới vị trí của mình bị đối thủ che (cách đường < 1.8 m)
## → dịch vuông góc 3.5 m về phía xa người che (không vượt vạch việt vị, trong sân).
static func _open_lanes(m: Match, T: MTeam, carrier: MPlayer) -> void:
	var O: MTeam = m.teams[1 - T.idx]
	for p: MPlayer in T.on_pitch():
		if p == carrier or p.is_gk or p.mode == MPlayer.RUN or p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE or p.late_t > 0.0:
			continue
		var tgt := p.shape_target
		var d := tgt.distance_to(carrier.pos)
		if d < 6.0 or d > 30.0:
			continue
		var dirv := (tgt - carrier.pos) / d
		var blocker: MPlayer = null
		for o: MPlayer in O.on_pitch():
			var along := (o.pos - carrier.pos).dot(dirv)
			if along > 1.5 and along < d - 1.0 and m._point_line_dist(o.pos, carrier.pos, tgt) < 1.8:
				blocker = o
				break
		if blocker == null:
			continue
		var perp := dirv.orthogonal()
		var sd := -signf((blocker.pos - carrier.pos).dot(perp))
		if sd == 0.0:
			sd = 1.0
		var nt := tgt + perp * sd * 3.5
		var nf := m.tf(T.idx, nt)
		nf.x = clampf(minf(nf.x, T.fwd_f), 2.0, Cfg.L - 2.0)
		nf.y = clampf(nf.y, -32.0, 32.0)
		p.shape_target = m.wf(T.idx, nf.x, nf.y)
		p.shape_urg = maxf(p.shape_urg, 0.68)
		if p.shape_tag == "":
			p.shape_tag = "Mở góc chuyền"

# ─── PHÒNG NGỰ ────────────────────────────────────────────────────────────────

static func _defend(m: Match, T: MTeam, bt: Vector2) -> void:
	T.rot_until = -99.0
	var S: Dictionary = T.style()
	var now := m.time
	var line_sl := _sl(T, "line", float(S["line_add"]))
	var comp := float(T.tac["compact"])
	var line_max := lerpf(21.0, 44.0, (line_sl - 1.0) / 9.0)
	var gap := 10.0
	if T.has_adv("deep_line"):
		line_max -= 5.0
		gap = 13.0
	if T.has_adv("offside_trap"):
		line_max += 3.0
		gap = 7.5
	# Bóng càng gần vòng cấm, hàng thủ càng bám sát bóng (không lùi dẹt xuống vạch 6 m)
	gap = lerpf(gap, 3.5, clampf((32.0 - bt.x) / 20.0, 0.0, 1.0))
	var line := clampf(bt.x - gap, minf(12.0, bt.x - 2.0), maxf(line_max, 15.0))
	if Cfg.BLOCKS:
		# Cả khối trượt theo bóng: bóng ở giữa sân → vạch = H; bóng về phía mình thì lùi (luôn sau bóng ≥ gap), sang sân đối phương thì dâng
		var bh := block_h(T)
		line = clampf(minf(bh + Cfg.BLOCK_SLOPE * (bt.x - 52.5), bt.x - gap), minf(12.0, bt.x - 2.0), bh + 8.0)
	line = maxf(line, 5.0)
	# Người cầm bóng KHÔNG bị áp sát → hàng thủ lùi lại chống chọc khe (bẫy việt vị thì lùi ít)
	var oc: MPlayer = m.ball.owner
	if oc != null and oc.team != T.idx and not oc.gk_hands:
		var ocf := m.tf(T.idx, oc.pos).x
		if m.pressure(oc) < 0.3 and ocf - line < 42.0 and ocf > line:
			var drop := 6.0
			if T.has_adv("offside_trap"):
				drop = 3.0
			if T.has_adv("deep_line"):
				drop = 8.0
			if Cfg.BLOCKS:
				drop *= 0.6   # khối đã tự lùi theo bóng — lùi thêm ít hơn (trước đây −6 m gần như liên tục kéo cả khối xuống)
			line = maxf(minf(13.0, ocf - 5.0), line - drop * clampf((ocf - line) / 12.0, 0.3, 1.0))
	# Bóng dạt biên sâu → hàng thủ lùi về bảo vệ vòng cấm (đón bóng tạt)
	if bt.x < 40.0:
		var wide := clampf((absf(bt.y) - 12.0) / 12.0, 0.0, 1.0)
		line = lerpf(line, maxf(7.0, bt.x * 0.45), wide * 0.8)
	var span := lerpf(36.0, 21.0, (comp - 1.0) / 9.0)
	if Cfg.BLOCKS:
		span *= lerpf(0.85, 1.05, clampf((block_h(T) - 24.0) / 22.0, 0.0, 1.0))   # khối thấp gọn dọc hơn (~25 m)
	if T.has_adv("swarm_box") and bt.x < 34.0:
		span *= 0.55
		line = minf(line, 8.0)
	var hw := lerpf(27.0, 17.0, (comp - 1.0) / 9.0)
	var shift := bt.y * 0.45
	T.line_f = line
	T.block_len = span
	var engage_f := float(S["engage"]) + (float(T.tac["press"]) - 5.0) * 4.0
	T.engage_f = engage_f
	T.engaged = bt.x <= engage_f or T.gegen_active(now) or bt.x < 30.0
	# Chốt phản công
	T.counter_man = null
	if T.has_adv("counter_target"):
		var bd := -1.0
		for p: MPlayer in T.on_pitch():
			if FWD_ROLES.has(p.role) and float(T.slot_def(p.slot).get("d", 0.0)) > bd:
				bd = float(T.slot_def(p.slot).get("d", 0.0))
				T.counter_man = p
	_man_marks(m, T)
	# Đối thủ triển khai từ thủ môn / trung vệ sâu trong vòng cấm: đội pressing cao dâng tiền đạo lên mép vòng cấm
	var fw_cap := 64.0
	var oc2: MPlayer = m.ball.owner
	if Cfg.BUILDUP and engage_f >= 86.0 and bt.x > 84.0 and oc2 != null and oc2.team != T.idx and (oc2.is_gk or oc2.role == "CB"):
		fw_cap = bt.x - 12.0
	var O: MTeam = m.teams[1 - T.idx]
	var opp_att: Array = []
	for o: MPlayer in O.on_pitch():
		if not o.is_gk:
			opp_att.append(o)
	var marked := {}
	# Che đường chuyền: đối thủ triển khai ở phần sân nhà của họ → điểm trên đường chuyền người cầm bóng → tiền vệ trụ / trung tâm gần nhất
	var cs: Array = []
	var oc3: MPlayer = m.ball.owner
	if Cfg.COVER_SHADOW and oc3 != null and oc3.team != T.idx and not oc3.gk_hands and m.tf(T.idx, oc3.pos).x > 55.0:
		var cf3 := m.tf(T.idx, oc3.pos)
		var mids: Array = []
		for o: MPlayer in O.on_pitch():
			if (o.role == "DMF" or o.role == "CMF") and o != oc3:
				var of3 := m.tf(T.idx, o.pos)
				if of3.x < cf3.x - 3.0 and of3.x > cf3.x - 30.0 and absf(of3.y - cf3.y) < 25.0:
					mids.append([o.pos.distance_to(oc3.pos), of3])
		mids.sort_custom(func(a: Array, b2: Array) -> bool: return float(a[0]) < float(b2[0]))
		for k in mini(2, mids.size()):
			var of4: Vector2 = mids[k][1]
			cs.append(cf3.lerp(of4, minf(0.4, 12.0 / maxf(1.0, cf3.distance_to(of4)))))
	_active_offside_trap(m, T, O, line, bt, now)
	var trap_active := Cfg.OFFSIDE_TRAP_ACTIVE and now < T.trap_until
	# Vị trí nền theo khối
	var plan: Array = []
	for p: MPlayer in T.on_pitch():
		if p.is_gk:
			continue
		var sd: Dictionary = T.slot_def(p.slot)
		var d := float(sd.get("d", 0.5))
		var l := float(sd.get("l", 0.0))
		if (p.role == "LWB" or p.role == "RWB") and bt.x < 62.0:
			d = 0.03
		var f := line + d * span
		var y := l * hw + shift
		var dw := clampf(float(p.psd.get("def", 0.6)) + p.tv("trackback"), 0.0, 1.2)
		var tag := ""
		if FWD_ROLES.has(p.role) or d > 0.85:
			if Cfg.BLOCKS:
				# Tiền đạo lùi sát khối: khối thấp chỉ dẫn trước 3 m (che đường chuyền vào tiền vệ), khối cao 9 m (dẫn pressing)
				var hk := clampf((block_h(T) - 24.0) / 22.0, 0.0, 1.0)
				f = maxf(f, line + span + (1.0 - minf(dw, 1.0)) * lerpf(3.0, 9.0, hk))
			else:
				f = maxf(f, minf(line + span + (1.0 - dw) * 12.0, 64.0))
			if fw_cap > 64.0:
				f = maxf(f, fw_cap)
		if not cs.is_empty() and FWD_ROLES.has(p.role) and p != T.counter_man:
			# Tiền đạo che đường chuyền vào tiền vệ: gần vị trí khối thì đứng hẳn lên điểm che, xa (khối thấp) thì chỉ dịch ngang
			var bi := -1
			var bd2 := 25.0
			for k in cs.size():
				var dk := (cs[k] as Vector2).distance_to(Vector2(f, y))
				if dk < bd2:
					bd2 = dk
					bi = k
			if bi >= 0:
				var pt: Vector2 = cs[bi]
				cs.remove_at(bi)
				if pt.x <= f + 8.0:
					f = pt.x
					y = pt.y
				else:
					y = lerpf(y, pt.y, 0.6)
				tag = "Che đường chuyền"
		if p == T.counter_man:
			f = maxf(f, 56.0)
			y = l * 8.0
			tag = "Chốt phản công"
		plan.append([p, f, y, dw, d, tag])
		p.def_base = Vector2(f, y)
	# Kèm người khu vực: mỗi người nhận 1 đối thủ gần vị trí nền nhất
	var bitten_map := {}
	for i in plan.size():
		var p: MPlayer = plan[i][0]
		if Cfg.COMBOS and p.bite_until > now and p.bite_on != "":
			for oo: MPlayer in opp_att:
				if oo.id == p.bite_on:
					bitten_map[i] = oo
					marked[oo] = true
					break
		if T.man_marks.has(p):
			var mo: MPlayer = T.man_marks[p]
			if mo != null and mo.on and m.tf(T.idx, mo.pos).x < 62.0:
				marked[mo] = true
	var pairs: Array = []
	for i in plan.size():
		var p: MPlayer = plan[i][0]
		if p == T.counter_man or T.man_marks.has(p) or bitten_map.has(i):
			continue
		if FWD_ROLES.has(p.role) and float(plan[i][3]) < 0.5:
			continue
		var bw := m.wf(T.idx, float(plan[i][1]), float(plan[i][2]))
		for o in opp_att:
			if marked.has(o):
				continue
			var od := (o as MPlayer).pos.distance_to(bw)
			if Cfg.DEF_PREDICT:
				# Chi phí = nửa theo vị trí nền + nửa theo vị trí THỰC (bàn giao người kèm khi đội hình đang chuyển trạng thái);
				# đang ở sau lưng đối thủ (xa khung thành mình hơn) thì nhường người đứng phía khung thành.
				# Quán tính: người đang kèm được ưu tiên giữ; người chạy chỗ / gần khung thành nguy hiểm hơn → kèm trước.
				var dact := p.pos.distance_to((o as MPlayer).pos)
				if od < 12.0 or dact < 10.0:
					var og := m.own_goal(T.idx)
					var eff := 0.5 * od + 0.5 * dact - (5.0 if o == p.mark_prev else 0.0)
					if p.pos.distance_to(og) > (o as MPlayer).pos.distance_to(og) + 2.0:
						eff += 6.0
					if o.mode == MPlayer.RUN or o.late_t > 0.0 or o.pos.distance_to(og) < 25.0:
						eff -= 2.0
					# Hậu vệ biên giữ hành lang cánh: người ở hành lang cánh bên mình (≤ 28 m trước vạch) ưu tiên giao cho hậu vệ biên
					if Cfg.FB_ACTIVE and ["LB", "RB", "LWB", "RWB"].has(p.role):
						var of2 := m.tf(T.idx, (o as MPlayer).pos)
						if of2.y * signf(float(T.slot_def(p.slot).get("l", 0.0))) > 14.0 and of2.x < line + 28.0:
							eff -= 4.0
					pairs.append([eff, i, o])
			elif od < 10.0:
				pairs.append([od, i, o])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var assigned := {}
	var mark_of := {}
	for pr in pairs:
		var i: int = pr[1]
		var o: MPlayer = pr[2]
		if assigned.has(i) or marked.has(o):
			continue
		assigned[i] = true
		marked[o] = true
		mark_of[i] = o
	var tight := T.has_adv("tight_marking")
	var own := m.own_goal(T.idx)
	for i in plan.size():
		var p: MPlayer = plan[i][0]
		var f: float = plan[i][1]
		var y: float = plan[i][2]
		var dw: float = plan[i][3]
		var d: float = plan[i][4]
		var tag: String = plan[i][5]
		var o: MPlayer = null
		var k := 0.0
		# Cắn câu tiền đạo nghi binh: bám theo hẳn (kể cả bước lên), bỏ trống khu vực của mình
		var bitten: MPlayer = bitten_map.get(i, null)
		if bitten != null:
			o = bitten
			k = 0.95
			tag = "Cắn câu"
		elif T.man_marks.has(p):
			o = T.man_marks[p]
			if m.tf(T.idx, o.pos).x < 62.0:
				k = 0.9
				tag = "Kèm người"
			else:
				o = null
		elif mark_of.has(i):
			o = mark_of[i]
			k = (0.75 if tight else 0.48) + p.tv("mark")
			if bt.x < 35.0 and m.tf(T.idx, o.pos).x < 30.0:
				k = maxf(k, 0.8)
			if Cfg.FB_ACTIVE and ["LB", "RB", "LWB", "RWB"].has(p.role) and bt.x < 55.0 \
					and bt.y * signf(float(T.slot_def(p.slot).get("l", 0.0))) > 12.0 and o.pos.distance_to(m.ball.pos) < 14.0:
				k = maxf(k, 0.8)
			if Cfg.DEF_PREDICT:
				# Càng gần khung thành / gần bóng càng kèm sát
				var dgo := o.pos.distance_to(own)
				k = maxf(k, lerpf(0.48, 0.88, clampf((32.0 - dgo) / 16.0, 0.0, 1.0)))
				if o.pos.distance_to(m.ball.pos) < 15.0:
					k += 0.1
			if o.mode == MPlayer.RUN and o.ps_val("decoy") > 0.0:
				k += 0.2
			if Cfg.COMBOS and o.mode == MPlayer.RUN and o.run_kind == "decoy":
				k += 0.45 * clampf(1.25 - p.e("daw") / 100.0, 0.3, 0.9)
			if tag == "":
				tag = "Theo người"
		if o != null:
			var mp := o.pos + (own - o.pos).normalized() * (1.0 if tight else 1.7) + (m.ball.pos - o.pos).normalized() * 0.5
			if Cfg.DEF_PREDICT:
				mp = _mark_point(m, T, p, o, tight)
			var mpf := m.tf(T.idx, mp)
			var nf := lerpf(f, mpf.x, clampf(k, 0.0, 0.95))
			var ny := lerpf(y, mpf.y, clampf(k, 0.0, 0.95))
			if d < 0.1 and not T.man_marks.has(p):
				# Hàng thủ giữ vạch: chỉ lùi theo người chạy sau lưng, không bị kéo lên (trừ áp sát / gần vòng cấm)
				var up := 5.0 if tight else 1.0
				if bt.x < 35.0:
					up = 8.0
				# Tiền đạo nghi binh lùi sâu: trung vệ cắn câu bước theo lên
				if Cfg.COMBOS and o.mode == MPlayer.RUN and o.run_kind == "decoy" and p.e("daw") < 85.0:
					up = maxf(up, 9.0)
				if bitten != null:
					up = 12.0
				# Hậu vệ biên được bước ra khỏi vạch đối mặt tiền đạo cánh khi bóng ở cánh mình (trung vệ bọc lót — _cover)
				if Cfg.FB_ACTIVE and ["LB", "RB", "LWB", "RWB"].has(p.role) and bt.x < 60.0 						and bt.y * signf(float(T.slot_def(p.slot).get("l", 0.0))) > 12.0 and o.pos.distance_to(m.ball.pos) < 14.0:
					up = maxf(up, 10.0)
				nf = clampf(nf, line - 14.0, line + up)
			f = nf
			y = ny
			p.mark_on = o
			p.mark_kind = tag if tag != "" else "Theo người"
		p.mark_prev = o
		# Lùi về khi bóng đã vượt qua mình
		var pf := m.tf(T.idx, p.pos).x
		var urg := 0.55
		if pf > bt.x + 4.0 and f < pf - 6.0:
			# Bóng đã vượt qua mình: chạy về (hậu vệ/tiền vệ nước rút khi bị phản công)
			var g := p.group()
			if g == "DF":
				urg = 0.85 + 0.15 * clampf(dw, 0.0, 1.0)
			elif g == "MF":
				urg = 0.6 + 0.35 * clampf(dw, 0.0, 1.0)
			else:
				urg = lerpf(0.45, 0.9, clampf(dw, 0.0, 1.0))
			if bt.x < 52.0:
				urg = minf(1.0, urg + 0.1)
			# Đuối sức: lùi về chậm hơn (khoảng trống cho đối thủ phản công cuối trận)
			urg *= 1.0 - 0.25 * p.tired()
			if tag == "":
				tag = "Lùi về"
		elif absf(pf - f) > 7.0:
			urg = 0.75
		# Khối dâng lên (bóng đi xa khung thành mình / bị chuyền về): còn tụt sau vị trí > 5 m → dâng nhanh cả khối
		if Cfg.BLOCKS and f > pf + 5.0 and p.group() != "FW":
			urg = maxf(urg, 0.82)
			if tag == "":
				tag = "Dâng lên"
		# Vừa mất bóng mà đang dâng xa vị trí phòng ngự → nước rút về ngay (hậu vệ / tiền vệ phòng ngự về nhanh nhất)
		if Cfg.FB_ACTIVE and now - T.lost_t < 6.0 and pf - f > 10.0:
			var bu_ := 0.92 if (BACK_ROLES.has(p.role) or p.role == "DMF") else 0.78
			urg = maxf(urg, bu_ * (1.0 - 0.25 * p.tired()))
			if tag == "" or tag == "Theo người":
				tag = "Lùi về"
		# Bám người: điểm kèm còn xa → chạy nhanh giữ vị trí phía khung thành (không đi bộ theo);
		# chạy CÙNG VẬN TỐC đối thủ (theo mức kèm k) để không tụt lại sau 2–3 m khi đối thủ chạy
		p.track_vel = Vector2.ZERO
		if Cfg.DEF_PREDICT and o != null:
			# Luôn di chuyển nhanh khi kèm (không đi bộ); đối thủ đang chạy nhanh / điểm kèm còn xa → gần hết tốc
			var ur := 0.7
			if p.pos.distance_to(m.wf(T.idx, f, y)) > 2.5 or o.vel.length() > 5.0:
				ur = 0.92
			urg = maxf(urg, ur - 0.2 * p.tired())
			p.track_vel = o.vel * clampf(k, 0.0, 1.0)
		if trap_active and BACK_ROLES.has(p.role) and p.mode != MPlayer.PRESS:
			if p == T.trap_lagger and now < T.trap_lag_until:
				f = minf(f, minf(line - 1.2, T.trap_line_f - 2.6))
				urg = minf(urg, 0.45)
				tag = "Bước trễ!"
				p.track_vel = Vector2.ZERO
			else:
				f = clampf(maxf(f, T.trap_line_f), line - 14.0, line + 4.5)
				urg = maxf(urg, 0.88)
				if tag == "" or tag == "Theo người" or tag == "Dâng lên":
					tag = "Dâng bẫy"
				p.track_vel = Vector2.ZERO
		_put(m, T, p, f, y, urg, tag)
	if Cfg.DEF_COVER:
		_track_runners(m, T, line)
	_pressers(m, T, bt)
	if Cfg.DEF_COVER:
		_cover(m, T, bt, line)

## Bẫy việt vị chủ động: đội bật offside_trap đồng loạt dâng hàng thủ ("Step up!") khi đối thủ sắp chọc khe / tiền đạo chạy sau lưng;
## hậu vệ daw thấp hoặc đuối sức có thể bước trễ 0.3–0.5 s (T.trap_lagger), tạo khe phá bẫy việt vị.
static func _active_offside_trap(m: Match, T: MTeam, O: MTeam, line: float, bt: Vector2, now: float) -> void:
	if not Cfg.OFFSIDE_TRAP_ACTIVE or not T.has_adv("offside_trap"):
		T.trap_until = -99.0
		T.trap_lagger = null
		return
	if now < T.trap_until or now < T.trap_cd_until:
		return
	var oc: MPlayer = m.ball.owner
	if oc == null or oc.team == T.idx or oc.gk_hands:
		return
	if line < 24.0 or line > 58.0 or bt.x < line + 3.0 or bt.x > line + 32.0:
		return
	var has_runner := false
	var max_oaw := 0.0
	for o: MPlayer in O.on_pitch():
		if o.is_gk or o == oc:
			continue
		var ofx := m.tf(T.idx, o.pos).x
		if ofx >= line - 4.0 and ofx <= line + 9.0:
			max_oaw = maxf(max_oaw, o.e("oaw"))
			if o.mode == MPlayer.RUN or o.run_t > 0.0 or o.late_t > 0.0:
				has_runner = true
	var facing_up := oc.face.dot((m.own_goal(T.idx) - oc.pos).normalized()) > 0.25 and oc.hold_t > 0.1
	if not has_runner and not facing_up:
		return
	var back: Array = []
	var caller: MPlayer = null
	var best_daw := -1.0
	for p: MPlayer in T.on_pitch():
		if BACK_ROLES.has(p.role) and p.mode != MPlayer.PRESS and p.mode != MPlayer.CHASE and p.mode != MPlayer.RECEIVE:
			back.append(p)
			if p.e("daw") > best_daw:
				best_daw = p.e("daw")
				caller = p
	if back.size() < 3 or caller == null:
		return
	T.trap_cd_until = now + 3.2
	var trig_p := clampf(0.45 + (0.20 if has_runner else 0.0) + (best_daw - 75.0) * 0.01, 0.30, 0.85)
	if m.rng.randf() >= trig_p:
		return
	T.trap_until = now + 0.90
	T.trap_line_f = minf(line + 2.6, minf(bt.x - 1.5, 62.0))
	T.trap_lagger = null
	T.trap_lag_until = -99.0
	var worst_b: MPlayer = null
	var worst_sc := -1.0
	for p: MPlayer in back:
		var lag_sc := clampf((78.0 - p.e("daw")) * 0.012 + p.tired() * 0.42 + ((max_oaw - 78.0) * 0.008 if max_oaw > 78.0 else 0.0), 0.03, 0.58)
		if lag_sc > worst_sc:
			worst_sc = lag_sc
			worst_b = p
	if worst_b != null and m.rng.randf() < worst_sc:
		T.trap_lagger = worst_b
		T.trap_lag_until = now + m.rng.randf_range(0.32, 0.50)
		m.dbgc("trap_lagger_pick")
	if now >= T.trap_fx_cd:
		T.trap_fx_cd = now + 2.5
		m.call_fx(caller, I18n.fx("call_step_up"))
	m.dbgc("trap_step_up")

const BACK_ROLES := ["CB", "LB", "RB", "LWB", "RWB"]

## Điểm kèm có dự đoán: vị trí đối thủ nhìn trước theo vận tốc (đọc trận càng tốt nhìn càng xa), người đọc tốt đoán thêm hướng
## chạy chỗ; đứng phía khung thành với khoảng cách theo vùng (gần bóng / gần khung thành → sát) và nghiêng về phía bóng.
## Lơ đễnh (đọc trận kém / đuối sức): đôi khi giữ điểm cũ thêm 1 nhịp (0.2 s).
static func _mark_point(m: Match, T: MTeam, p: MPlayer, o: MPlayer, tight: bool) -> Vector2:
	var read := clampf(clampf((p.e("daw") - 55.0) / 40.0, 0.0, 1.0) * (1.0 - 0.4 * p.tired()) + p.tv("mark") * 0.5, 0.0, 1.0)
	if p.mark_prev == o and p.mark_pt != Vector2.ZERO and m.rng.randf() < 0.08 * (1.0 - read) + 0.06 * p.tired():
		m.dbgc("def_lapse")
		return p.mark_pt
	var pred := o.pos + o.vel * lerpf(0.15, 0.7, read)
	if (o.mode == MPlayer.RUN or o.late_t > 0.0) and o.shape_target.distance_to(o.pos) > 2.0:
		pred += (o.shape_target - o.pos).normalized() * 2.5 * read
	var own := m.own_goal(T.idx)
	var gd := (own - pred).normalized()
	var dball := pred.distance_to(m.ball.pos)
	var cushion := lerpf(1.0, 3.2, clampf((dball - 8.0) / 25.0, 0.0, 1.0))
	if tight:
		cushion *= 0.6
	var dgoal := pred.distance_to(own)
	if dgoal < 20.0:
		cushion = minf(cushion, lerpf(0.9, 1.6, dgoal / 20.0))
	var shade := lerpf(1.2, 0.4, clampf(dball / 30.0, 0.0, 1.0))
	var mp := pred + gd * cushion + (m.ball.pos - pred).normalized() * shade
	p.mark_pt = mp
	return mp

## Theo người chạy: đối thủ chạy sau lưng / băng muộn / chạy phối hợp tới gần hàng thủ mình (≤ vạch + 16 m, trong phần sân
## nhà) mà chưa ai bám sát → người rảnh gần nhất (hậu vệ / tiền vệ, ưu tiên người đã đứng phía khung thành, đọc trận tốt)
## bám theo đứng phía khung thành, nhìn trước hướng chạy. Người đang kèm 1 đối thủ nguy hiểm hơn thì không bỏ người.
static func _track_runners(m: Match, T: MTeam, line: float) -> void:
	var O: MTeam = m.teams[1 - T.idx]
	var runners: Array = []
	for o: MPlayer in O.on_pitch():
		if o.is_gk or o == m.ball.owner or not (o.mode == MPlayer.RUN or o.late_t > 0.0 or o.run_t > 0.0):
			continue
		var of := m.tf(T.idx, o.pos)
		if of.x > line + 16.0 or of.x > 50.0:
			continue
		runners.append([of.x, o])
	runners.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) < float(c[0]))
	var used := {}
	for r: Array in runners:
		var o: MPlayer = r[1]
		var of := m.tf(T.idx, o.pos)
		var tracked := false
		for p: MPlayer in T.on_pitch():
			if p.mark_on == o and (p.mark_kind == "Kèm người" or p.mark_kind == "Cắn câu" or p.pos.distance_to(o.pos) < 3.0):
				tracked = true
		if tracked:
			continue
		var best: MPlayer = null
		var bs := 1e9
		for p: MPlayer in T.on_pitch():
			if p.is_gk or used.has(p) or p == T.counter_man or p.group() == "FW" or T.man_marks.has(p):
				continue
			if p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE:
				continue
			if Cfg.OFFSIDE_TRAP_ACTIVE and m.time < T.trap_until and BACK_ROLES.has(p.role) and (p != T.trap_lagger or m.time >= T.trap_lag_until):
				continue
			var d := p.pos.distance_to(o.pos)
			if d > 16.0:
				continue
			var pf := m.tf(T.idx, p.pos)
			var sc := p.time_to(d) + (1.0 if pf.x > of.x + 3.0 else 0.0) - (p.e("daw") - 70.0) * 0.01 + p.tired() * 0.6
			if p.mark_on != null and p.mark_on != o and m.tf(T.idx, p.mark_on.pos).x < of.x - 2.0 and p.mark_on.pos.distance_to(p.pos) < 6.0:
				sc += 1.5
			if sc < bs:
				bs = sc
				best = p
		if best == null:
			continue
		used[best] = true
		var lead := o.pos + o.vel * 0.35
		var tgt := lead + (m.own_goal(T.idx) - lead).normalized() * 1.3
		best.shape_target = tgt
		best.shape_urg = 0.95
		best.shape_tag = "Theo người chạy"
		best.mark_on = o
		best.mark_kind = "Theo người chạy"
		m.dbgc("def_track")

## Bọc lót: (1) hậu vệ bước ra áp sát / bị kéo dạt / cắn câu / dâng > 5 m khỏi vạch → hậu vệ kế bên (theo vị trí nền) lùi
## sau vạch 2 m, dịch 55% về chỗ trống; các hậu vệ còn lại dịch ngang 45% theo (dây chuyền), không để khe giữa hàng thủ.
## (2) Chỉ 1 người áp sát (tiền vệ / tiền đạo) ở giữa sân / phần sân nhà → 1 tiền vệ / hậu vệ rảnh đứng chắn 7 m phía sau,
## lệch vào trong (chặn đường đột phá trung lộ / đường chuyền xuyên tuyến).
static func _cover(m: Match, T: MTeam, bt: Vector2, line: float) -> void:
	var back: Array = []
	for p: MPlayer in T.on_pitch():
		if BACK_ROLES.has(p.role):
			back.append(p)
	if back.size() >= 3 and not (Cfg.OFFSIDE_TRAP_ACTIVE and m.time < T.trap_until):
		var out: MPlayer = null
		var od := 0.0
		for p: MPlayer in back:
			var tg := m.tf(T.idx, p.pos if p.mode == MPlayer.PRESS else p.shape_target)
			var dev := maxf(tg.x - line - 5.0, absf(tg.y - p.def_base.y) - 9.0)
			if p.mode == MPlayer.PRESS or p.mark_kind == "Cắn câu":
				dev = maxf(dev, 6.0)
			if dev > od:
				od = dev
				out = p
		if out != null:
			var cov: MPlayer = null
			var bd := 1e9
			for p: MPlayer in back:
				if p == out or p.mode == MPlayer.PRESS or p.mark_kind == "Theo người chạy" or p.mark_kind == "Cắn câu":
					continue
				var dd := absf(p.def_base.y - out.def_base.y)
				if dd < bd:
					bd = dd
					cov = p
			if cov != null and bd < 22.0:
				var cy := lerpf(cov.def_base.y, out.def_base.y, 0.55)
				var dy := cy - m.tf(T.idx, cov.shape_target).y
				_put(m, T, cov, minf(line - 2.0, m.tf(T.idx, cov.shape_target).x), cy, 0.85, "Bọc lót")
				cov.cover_for = out
				m.dbgc("def_cover")
				for p: MPlayer in back:
					if p == cov or p == out or p.mode == MPlayer.PRESS or p.mark_kind == "Theo người chạy":
						continue
					var tg2 := m.tf(T.idx, p.shape_target)
					_put(m, T, p, tg2.x, tg2.y + dy * 0.45, p.shape_urg, p.shape_tag)
	# (2) Chắn sau lưng người áp sát duy nhất
	var c: MPlayer = m.ball.owner
	if c == null or c.team == T.idx or T.pressers.size() != 1 or bt.x > 70.0:
		return
	var pr: MPlayer = T.pressers[0]
	if BACK_ROLES.has(pr.role):
		return
	var gs := (m.own_goal(T.idx) - c.pos).normalized()
	var cf := m.tf(T.idx, c.pos)
	var inward := m.wf(T.idx, cf.x, 0.0) - m.wf(T.idx, cf.x, cf.y)
	var spot := c.pos + gs * 7.0 + (inward.normalized() * minf(3.0, inward.length()) if inward.length() > 0.5 else Vector2.ZERO)
	var best: MPlayer = null
	var bs := 1e9
	for p: MPlayer in T.on_pitch():
		if p.is_gk or p == pr or BACK_ROLES.has(p.role) or p.mode == MPlayer.PRESS or p.mark_kind == "Theo người chạy" or p.mark_kind == "Kèm người":
			continue
		if p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE or p == T.counter_man:
			continue
		var d := p.pos.distance_to(spot)
		if d > 18.0:
			continue
		var sc := p.time_to(d) + (0.6 if p.group() == "FW" else 0.0)
		if sc < bs:
			bs = sc
			best = p
	if best != null:
		best.shape_target = spot
		best.shape_urg = maxf(best.shape_urg, 0.75)
		best.shape_tag = "Bọc lót"
		best.cover_for = pr
		m.dbgc("def_screen")

static func _man_marks(m: Match, T: MTeam) -> void:
	if not T.has_adv("man_marking"):
		T.man_marks = {}
		return
	# Giữ cặp hiện có nếu cả 2 còn trên sân
	for k in T.man_marks.keys():
		var a: MPlayer = k
		var b: MPlayer = T.man_marks[k]
		if not a.on or not b.on:
			T.man_marks.erase(k)
	if not T.man_marks.is_empty():
		return
	var O: MTeam = m.teams[1 - T.idx]
	var danger: MPlayer = null
	var dv := -1.0
	for o: MPlayer in O.on_pitch():
		if o.is_gk:
			continue
		var v := o.e("oaw") + o.e("fin") * 0.8 + o.e("spd") * 0.5 + (20.0 if FWD_ROLES.has(o.role) else 0.0)
		if v > dv:
			dv = v
			danger = o
	var best: MPlayer = null
	var bv := -1.0
	for p: MPlayer in T.on_pitch():
		if p.is_gk or (p.role != "CB" and p.role != "DMF"):
			continue
		var v := p.e("daw") + p.tv("mark") * 50.0 + p.e("spd") * 0.3
		if v > bv:
			bv = v
			best = p
	if best != null and danger != null:
		T.man_marks[best] = danger

static func _pressers(m: Match, T: MTeam, bt: Vector2) -> void:
	var c: MPlayer = m.ball.owner
	var prev_first: MPlayer = T.pressers[0] if not T.pressers.is_empty() else null
	for p: MPlayer in T.on_pitch():
		if p.mode == MPlayer.PRESS or p.mode == MPlayer.RUN:
			p.mode = MPlayer.SHAPE
	T.pressers = []
	if c == null or c.team == T.idx:
		return
	if c.gk_hands:
		return
	# Tín hiệu pressing: chuyền về / quay lưng (đặt ở Match) hoặc bị dồn sát biên dọc (xét tại đây)
	var trig := _trig_kind(m, T, c)
	var plk := Linkup.find_family(T, "press2")
	var press2_on := not plk.is_empty() and (T.engaged or bt.x < 48.0) and bt.x < 68.0 \
		and (plk["cp"] as MPlayer).pos.distance_to(c.pos) < 22.0 and (plk["km"] as MPlayer).pos.distance_to(c.pos) < 22.0
	# Khối chưa tới vạch bắt đầu pressing (bóng còn xa > 10 m): cả khối giữ dáng, không ai lên áp sát (khối thấp đứng chờ)
	if Cfg.BLOCKS and trig == "" and not press2_on and not T.engaged and m.tf(T.idx, c.pos).x > T.engage_f + 10.0:
		return
	var n := 1
	var press := float(T.tac["press"])
	# Thủ môn dẫn bóng bằng chân ngoài vòng cấm → ép tối thiểu 2 người, tiền đạo ưu tiên
	var gk_out := Cfg.GK_OUT_PRESS and c.is_gk and not m.in_box(c.team, c.pos)
	if T.engaged and press >= 6.0 or gk_out or press2_on:
		n = 2
	if T.gegen_active(m.time):
		n = 3
	if bt.x < 32.0:
		n = maxi(n, 2)
	if trig != "":
		n = maxi(n, 3 if press >= 7.0 else 2)
	var cands: Array = []
	var cf := m.tf(T.idx, c.pos).x
	var gs := (m.own_goal(T.idx) - c.pos).normalized()
	var danger := bt.x < 34.0
	for p: MPlayer in T.on_pitch():
		if p.is_gk or p == T.counter_man or (T.man_marks.has(p) and not danger):
			continue
		if p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE:
			continue
		if Cfg.PRESS_GAP and m.time < p.press_ban:
			continue
		if p.role == "DMF" and (T.has_adv("anchoring") or p.ps_val("anchor") > 0.0) and bt.x > 30.0:
			continue
		var dd := p.pos.distance_to(c.pos)
		var sc := p.time_to(dd) + 0.035 * p.shape_target.distance_to(c.pos)
		if danger:
			# Vùng nguy hiểm: người đứng chắn giữa bóng và khung thành ưu tiên bước ra
			sc = p.time_to(p.pos.distance_to(c.pos + gs * 1.5))
			if m.tf(T.idx, p.pos).x > cf + 0.5:
				sc += 0.8
		elif p.role == "CB" and bt.x > 26.0:
			sc += 0.7
		sc -= p.ps_val("press") * 0.3
		if press2_on and (p == plk["cp"] or p == plk["km"]):
			sc -= 0.55
		if Cfg.FB_ACTIVE and ["LB", "RB", "LWB", "RWB"].has(p.role):
			var cbf := m.tf(T.idx, c.pos)
			var fside := cbf.y * signf(float(T.slot_def(p.slot).get("l", 0.0)))
			if cbf.x < 60.0 and fside > 14.0:
				sc -= 0.9 if fside > 18.0 else 0.45
		if gk_out and (FWD_ROLES.has(p.role) or p.role == "AMF"):
			sc -= 0.5
		# Đuối sức: đồng đội còn sung đi áp sát thay
		sc += p.tired() * 0.8
		if Cfg.YELLOW_CAUTION and p.yellow >= 1:
			sc += 0.55 * m.yellow_caution(p)
		# Tiền đạo ít phòng ngự không pressing sâu trong phần sân nhà
		if FWD_ROLES.has(p.role) and bt.x < 40.0 and float(p.psd.get("def", 0.6)) < 0.4:
			sc += 1.0
		cands.append([sc, p])
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	# Người đã nhận áp sát vẫn giữ vai trừ khi người khác tới nhanh hơn rõ rệt (trước đây đổi vai liên tục → 2 người cùng lao)
	if Cfg.CALLS and prev_first != null:
		for i in cands.size():
			if cands[i][1] == prev_first and float(cands[i][0]) <= float(cands[0][0]) + 0.3:
				var keep: Array = cands[i]
				cands.remove_at(i)
				cands.push_front(keep)
				break
	for i in mini(n, cands.size()):
		var p: MPlayer = cands[i][1]
		p.mode = MPlayer.PRESS
		p.shape_tag = "Pressing" if T.engaged else "Chặn đường"
		if Cfg.YELLOW_CAUTION and p.yellow >= 1 and m.yellow_caution(p) >= 0.55 and not T.gegen_active(m.time) and not gk_out and trig == "":
			p.shape_tag = "Áp sát thận trọng"
		if T.gegen_active(m.time):
			p.shape_tag = "Gegenpress"
		if gk_out:
			p.shape_tag = "Ép thủ môn"
			if i == 0:
				m.call_fx(p, I18n.fx("call_keeper_out"))
		elif trig != "":
			p.shape_tag = String({"back": "Ép chuyền về", "back_to_goal": "Ép sau lưng", "line": "Ép biên"}.get(trig, "Pressing"))
			if i == 0 and m.time - T.trig_called > 2.5:
				T.trig_called = m.time
				m.call_fx(p, I18n.fx("call_press"))
		T.pressers.append(p)
	if press2_on and T.pressers.has(plk["cp"]) and T.pressers.has(plk["km"]):
		(plk["cp"] as MPlayer).shape_tag = "Link-up Press"
		(plk["km"] as MPlayer).shape_tag = "Link-up Press"

## Tín hiệu pressing đang áp vào người cầm bóng c: "back" / "back_to_goal" (đặt ở Match) hoặc "line" (bị dồn sát biên dọc — đặt tại
## đây qua Match.press_trigger: pressing ≥ 4, trong tầm vạch bắt đầu pressing + 25 m); "" = không có.
static func _trig_kind(m: Match, T: MTeam, c: MPlayer) -> String:
	if not Cfg.PRESS_TRIG or c == null:
		return ""
	if m.time < T.trig_until and T.trig_on == c:
		return T.trig_kind
	var cf := m.tf(T.idx, c.pos)
	if absf(cf.y) > 27.5 and not c.is_gk:
		m.press_trigger(T.idx, c, "line")
		if m.time < T.trig_until and T.trig_on == c:
			return T.trig_kind
	return ""

## Gọi mỗi tick cho cầu thủ đang pressing.
static func press_target(m: Match, p: MPlayer) -> void:
	var T: MTeam = m.teams[p.team]
	var c: MPlayer = m.ball.owner
	if c == null or c.team == p.team:
		p.target = p.shape_target
		p.urg = p.shape_urg
		# Bóng lỏng / đội mình vừa giành lại: thôi áp sát ngay (trước đây giữ chế độ cũ tới 0.2 s → 2 người cùng lao)
		if Cfg.CALLS:
			p.mode = MPlayer.SHAPE
		return
	var own := m.own_goal(p.team)
	var gs := (own - c.pos).normalized()
	var idx := T.pressers.find(p)
	p.track_vel = c.vel
	var press := float(T.tac["press"])
	var danger := m.tf(p.team, c.pos).x < 32.0
	# Pressing theo tín hiệu: người 1 lao vào hết tốc, người 2–3 khoá đường chuyền (sát biên → khoá phía trong sân)
	var trig := _trig_kind(m, T, c)
	if trig != "" and not (c.is_gk and not m.in_box(c.team, c.pos)):
		if idx <= 0:
			p.target = c.pos + gs * 0.8
			p.urg = 1.0
		else:
			var side2 := 1.0 if idx % 2 == 1 else -1.0
			var lat := gs.orthogonal() * 3.5 * side2
			if trig == "line":
				lat = (Vector2(c.pos.x, Cfg.CY) - c.pos).normalized() * 4.0
			p.target = c.pos + gs * 2.5 + lat
			p.urg = 0.92
		return
	# Thủ môn dẫn bóng ngoài vòng cấm: người 1 bứt tốc lao thẳng vào chắn hướng phá, người 2 chặn giữa TM và khung thành trống
	if Cfg.GK_OUT_PRESS and c.is_gk and not m.in_box(c.team, c.pos):
		if idx <= 0:
			p.target = c.pos + gs * 0.7
		else:
			var gl := m.goal_pos(p.team)
			p.target = c.pos + (gl - c.pos).normalized() * minf(6.0, c.pos.distance_to(gl) * 0.5)
		p.urg = 1.0
		p.hunt_until = m.time + 0.3
		return
	if T.engaged or T.gegen_active(m.time) or danger:
		if idx <= 0:
			var yc := m.yellow_caution(p)
			p.target = c.pos + gs * (0.9 + yc * 0.45)
			p.urg = 0.78 + press * 0.022 + (0.12 if T.gegen_active(m.time) else 0.0)
			if danger:
				p.urg = 1.0
		else:
			var side := 1.0 if idx % 2 == 1 else -1.0
			p.target = c.pos + gs * 3.0 + gs.orthogonal() * 3.5 * side
			p.urg = 0.82
	else:
		p.target = c.pos + gs * 4.5
		p.urg = 0.62

# ─── THỦ MÔN ──────────────────────────────────────────────────────────────────

static func gk_ai(m: Match, p: MPlayer, dt: float) -> void:
	var b := m.ball
	var tb := b.pos - p.pos
	if tb.length() > 0.1:
		p.face = p.face.lerp(tb.normalized(), 0.25).normalized()
	# Cú sút đang tới
	if b.owner == null and (b.kind == "shot" or b.kind == "header") and b.kicker != null and b.kicker.team != p.team:
		var reaction := p.react
		if m.gameplay_version >= 3 and b.kind == "shot" and not b.freekick and b.special == "":
			# Thủ môn đã ở tư thế chờ có thể đổ người sớm hơn một nhịp.
			var ready := 1.0 - smoothstep(1.0, 5.0, p.vel.length())
			reaction -= 0.045 * ready * clampf((p.e("gaw") - 55.0) / 30.0, 0.0, 1.0)
		if m.time - b.kick_time < reaction:
			return
		if p.dive_for == b.kick_time:
			p.dive_t = maxf(p.dive_t, 0.1)
			return
		if p.dive_t <= 0.0:
			p.dive_for = b.kick_time
			p.dive_start = m.time
			# Bóng xoáy: thủ môn chỉ đọc được một phần đường cong (đọc tình huống TM cao đọc tốt hơn)
			if b.special == "twin":
				# Twin Shot: bóng sút đôi lắc cực gắt, thủ môn chỉ đọc được phần nhỏ quỹ đạo
				b.rebuild_path(0.30, 0.30)
			elif b.dip > 0.0:
				# Drive Shot: TM chỉ đọc được 1/3 cú cắm xuống
				b.rebuild_path(1.0, 0.35)
			elif b.spin != 0.0:
				# Đá phạt: TM đứng sau tường chuẩn bị sẵn → đọc tốt hơn cú cứa lòng bất ngờ
				var read := clampf(0.33 + p.e("gaw") * 0.004, 0.55, 0.82)
				if b.freekick:
					read = clampf(read + 0.15, 0.8, 0.97)
				b.rebuild_path(read)
			elif b.path_dirty:
				b.rebuild_path()
			var best := p.pos
			var bd := 1e9
			for k in range(1, mini(14, b.path.size())):
				var pt: Vector3 = b.path[k]
				var v2 := Vector2(pt.x, pt.y)
				# Mẫu dự báo cách nhau 0,1 s, bóng có thể đi 3 m giữa hai mẫu.
				# Lao tới điểm gần nhất trên đường bóng dự đoán, giữ sai số đọc độ xoáy.
				if m.gameplay_version >= 3 and b.kind == "shot" and not b.freekick:
					var prev: Vector3 = b.path[k - 1]
					v2 = Geometry2D.get_closest_point_to_segment(p.pos, Vector2(prev.x, prev.y), v2)
				var dd := v2.distance_to(p.pos)
				if dd < bd:
					bd = dd
					best = v2
			p.target = best
			p.dive_t = 0.55
			p.dive_dir = (best - p.pos).normalized() if best.distance_to(p.pos) > 0.2 else Vector2.ZERO
			p.urg = 1.0
		return
	# Ra đón bóng tạt / bóng bổng rơi vào khu 5m50 mở rộng nếu kịp tới trước
	if b.owner == null and b.kicker != null and b.kicker.team != p.team and ["cross", "lofted", "clear", "throw", "gk", "loose"].has(b.kind):
		if b.path_dirty:
			b.rebuild_path()
		var zone_f := 7.0 + p.ps_val("sweeper") * 4.0 + (p.e("gaw") - 75.0) * 0.05
		for k in range(1, mini(32, b.path.size())):
			var pt: Vector3 = b.path[k]
			if pt.z > 2.6:
				continue
			var pf := m.tf(p.team, Vector2(pt.x, pt.y))
			if pf.x <= zone_f and pf.x >= 0.0 and absf(pf.y) <= 10.0:
				var tk := float(k) * 0.1
				if p.time_to(maxf(0.0, p.pos.distance_to(Vector2(pt.x, pt.y)) - 1.2)) + 0.1 <= tk:
					p.target = Vector2(pt.x, pt.y)
					p.urg = 1.0
					p.shape_tag = "Ra đón bóng"
					if m.time - p.claim_t > 1.0:
						m.call_fx(p, I18n.fx("call_keeper"))
					p.claim_t = m.time
					return
			if pf.x < -1.0:
				break
	if p.mode == MPlayer.CHASE or p.mode == MPlayer.RECEIVE:
		if gk_reach_ok(m, p, p.recv_point):
			p.target = p.recv_point
			p.urg = 1.0
			return
	var bt := m.tf(p.team, b.pos)
	var dist := bt.length()
	var out := clampf(dist * 0.09, 0.8, 4.2)
	# Đối mặt 1-1: không còn hậu vệ chắn giữa người cầm bóng và khung thành → lao ra thu hẹp góc
	var c: MPlayer = b.owner
	if c != null and c.team != p.team and dist < 19.0 and absf(bt.y) < 18.0:
		var own := m.own_goal(p.team)
		var covered := false
		for q: MPlayer in m.teams[p.team].on_pitch():
			if q == p:
				continue
			if m._point_line_dist(q.pos, c.pos, own) < 1.6 and q.pos.distance_to(own) < c.pos.distance_to(own):
				covered = true
				break
		if not covered:
			var rush := clampf(dist - 2.6, 0.8, 9.0)
			var dirc := bt.normalized()
			p.target = m.wf(p.team, maxf(0.6, dirc.x * rush), dirc.y * rush)
			p.urg = 1.0
			p.shape_tag = "Lao ra"
			return
	if p.ps_val("sweeper") > 0.0 and bt.x > 50.0:
		out = clampf((bt.x - 40.0) * 0.22, 4.0, 12.0)
	if p.ps_val("line_gk") > 0.0:
		out *= 0.75
	var dirv := bt.normalized() if dist > 0.1 else Vector2.RIGHT
	var pos := dirv * out
	pos.x = maxf(pos.x, 0.6)
	pos.y = clampf(pos.y, -Cfg.GOAL_HALF - 1.0, Cfg.GOAL_HALF + 1.0) if out < 5.0 else pos.y
	p.target = m.wf(p.team, pos.x, pos.y)
	p.urg = 0.6

# ─── BÓNG CHẾT: xếp vị trí + chọn người đá ───────────────────────────────────

static func set_piece(m: Match) -> void:
	var r: Dictionary = m.restart
	var kind := String(r["kind"])
	var t := int(r["team"])
	var bpos: Vector2 = r["pos"] if kind != "kickoff" else Vector2(Cfg.L * 0.5, Cfg.CY)
	var A: MTeam = m.teams[t]
	var D: MTeam = m.teams[1 - t]
	if kind == "goalkick":
		roll_buildup(m, A)
	# Dàn nền như đang tấn công / phòng ngự quanh vị trí bóng
	var keep_owner := m.ball.owner
	var keep_poss := m.poss_team
	m.ball.owner = null
	var keep_pos := m.ball.pos
	m.ball.pos = bpos
	m.poss_team = t
	_attack(m, A, m.tf(t, bpos))
	var offs := Cfg.OFFSIDE_BACK and bool(r.get("offside", false))
	if offs:
		# Vừa bị thổi việt vị: đội phạm lỗi lùi về dàn lại đội hình như khi bóng ở giữa sân — không đứng chờ trước khung thành
		# đối phương (đối phương đá phạt nhanh phất dài là thành phản công vào đội hình đang dâng cao)
		var vb := m.tf(1 - t, bpos)
		vb.x = minf(vb.x, Cfg.OFFSIDE_BACK_X)
		m.ball.pos = m.wf(1 - t, vb.x, vb.y)
		_defend(m, D, vb)
		m.ball.pos = bpos
	else:
		_defend(m, D, m.tf(1 - t, bpos))
	m.ball.pos = keep_pos
	m.ball.owner = keep_owner
	m.poss_team = keep_poss
	for p: MPlayer in m.on:
		p.mode = MPlayer.SET
		p.target = p.shape_target
		p.run_t = 0.0
		p.late_t = 0.0
		if offs and p.team == D.idx and not p.is_gk and p.pos.distance_to(p.target) > 8.0:
			p.shape_tag = "Lùi về"
	var gkA := A.gk()
	var gkD := D.gk()
	if gkD != null:
		gkD.target = m.wf(D.idx, 1.0, clampf(m.tf(D.idx, bpos).y * 0.15, -2.0, 2.0))
	if gkA != null and kind != "goalkick":
		gkA.target = m.wf(A.idx, clampf(m.tf(A.idx, bpos).x * 0.1, 1.0, 12.0), 0.0)
	var taker: MPlayer = null
	match kind:
		"kickoff":
			taker = _kickoff(m, A, D)
		"throw":
			taker = _throw_setup(m, A, D, bpos)
		"goalkick":
			taker = gkA
		"corner":
			taker = _corner(m, A, D, bpos)
			Specials.skylab_corner(m, A, taker, bpos)
		"freekick":
			taker = _freekick(m, A, D, bpos, bool(r.get("indirect", false)))
		"penalty":
			taker = _penalty(m, A, D, bpos)
	if taker == null:
		taker = _nearest(A, bpos, true)
	r["taker"] = taker
	if taker != null:
		taker.target = bpos - (m.goal_pos(t) - bpos).normalized() * 0.6
	# Ném biên: đối thủ phải đứng cách người ném tối thiểu 2 m (luật) — giữ 3 m
	if kind == "throw":
		for p: MPlayer in D.on_pitch():
			var dv0: Vector2 = p.target - bpos
			if dv0.length() < 3.0:
				p.target = bpos + (dv0.normalized() if dv0.length() > 0.1 else Vector2(0, 1.0 if bpos.y < Cfg.CY else -1.0)) * 3.0
	# Đối thủ phải cách bóng 9.15 m (trừ ném biên)
	if kind != "throw":
		for p: MPlayer in D.on_pitch():
			if bool(r.get("wall", false)) and r.has("wall_ids") and (r["wall_ids"] as Array).has(p):
				continue
			var dv: Vector2 = p.target - bpos
			if dv.length() < 9.3:
				p.target = bpos + (dv.normalized() if dv.length() > 0.1 else (m.own_goal(D.idx) - bpos).normalized()) * 9.3
	if kind == "goalkick":
		_goalkick_press(m, A, D)

## Ném biên: người ném = hậu vệ biên / chạy cánh cùng phía; 3 phương án nhận (ngắn · dọc biên · bên trong);
## ném xa vào vòng cấm nếu có trait Long Throw ở 1/3 cuối. Đối phương kèm từng người nhận.
static func _throw_setup(m: Match, A: MTeam, D: MTeam, bpos: Vector2) -> MPlayer:
	var bf := m.tf(A.idx, bpos)
	var ys := signf(bf.y) if absf(bf.y) > 0.1 else 1.0
	var taker: MPlayer = null
	var bsc := 1e9
	for p: MPlayer in A.on_pitch():
		if p.is_gk:
			continue
		var pl := float(A.slot_def(p.slot).get("l", 0.0))
		var same := signf(pl) == ys and absf(pl) > 0.5
		var sc := p.pos.distance_to(bpos)
		if same and ["LB", "RB", "LWB", "RWB"].has(p.role):
			sc -= 14.0
		elif same and ["LMF", "RMF", "LWF", "RWF"].has(p.role):
			sc -= 7.0
		if bf.x > 70.0 and p.tv("long_throw") > 0.0:
			sc -= 30.0
		if p.role == "CB" or p.role == "CF" or p.role == "SS":
			sc += 8.0
		if sc < bsc:
			bsc = sc
			taker = p
	var used := {taker: true}
	var opts := {}
	var long_throw := taker != null and bf.x > 70.0 and taker.tv("long_throw") > 0.0
	if long_throw:
		# Ném xa như đá phạt góc: dồn người không chiến tốt vào vòng cấm
		var heads: Array = []
		for p: MPlayer in A.on_pitch():
			if not p.is_gk and p != taker:
				heads.append([_aerial_score(p), p])
		heads.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) > float(c[0]))
		var spots := [Vector2(98.0, ys * 3.0), Vector2(95.0, 0.0), Vector2(97.5, -ys * 4.0), Vector2(91.0, ys * 6.0)]
		for i in mini(spots.size(), heads.size()):
			var p: MPlayer = heads[i][1]
			var s: Vector2 = spots[i]
			p.target = m.wf(A.idx, minf(s.x, maxf(bf.x, m.offside_line_f(A.idx)) - 0.5), s.y)
			used[p] = true
		m.restart["long_throw"] = true
	var spots2 := {
		"short": Vector2(clampf(bf.x - 4.0, 3.0, 100.0), ys * (Cfg.CY - 7.0)),
		"line": Vector2(minf(bf.x + 12.0, 97.0), ys * (Cfg.CY - 3.5)),
		"inside": Vector2(clampf(bf.x + 3.0, 3.0, 100.0), ys * (Cfg.CY - 16.0)),
	}
	for name in ["short", "line", "inside"]:
		if name == "line" and bf.x > 92.0:
			continue
		var sp: Vector2 = spots2[name]
		var spw := m.wf(A.idx, sp.x, sp.y)
		var bp: MPlayer = null
		var bd := 1e9
		for p: MPlayer in A.on_pitch():
			if p.is_gk or used.has(p):
				continue
			if p.role == "CB" and bf.x > 35.0:
				continue
			if name == "line" and p.group() == "DF" and not ["LB", "RB", "LWB", "RWB"].has(p.role):
				continue
			var dd := p.pos.distance_to(spw)
			if dd < bd:
				bd = dd
				bp = p
		if bp != null and bd < 30.0:
			bp.target = spw
			used[bp] = true
			opts[name] = bp
	m.restart["throw_opts"] = opts
	# Phòng ngự: kèm từng người nhận (đứng phía khung thành nhà, sát 1.3 m)
	var dused := {}
	var own := m.own_goal(D.idx)
	for name in opts:
		var o_p: MPlayer = opts[name]
		var bm: MPlayer = null
		var bd2 := 1e9
		for q: MPlayer in D.on_pitch():
			if q.is_gk or dused.has(q):
				continue
			var dd2 := q.pos.distance_to(o_p.target)
			if dd2 < bd2:
				bd2 = dd2
				bm = q
		if bm != null and bd2 < 25.0:
			bm.target = o_p.target + (own - o_p.target).normalized() * 1.3
			dused[bm] = true
	return taker

static func _nearest(T: MTeam, pos: Vector2, no_gk: bool) -> MPlayer:
	var best: MPlayer = null
	var bd := 1e9
	for p: MPlayer in T.on_pitch():
		if no_gk and p.is_gk:
			continue
		var dd := p.pos.distance_to(pos)
		if dd < bd:
			bd = dd
			best = p
	return best

static func _kickoff(m: Match, A: MTeam, D: MTeam) -> MPlayer:
	var center := Vector2(Cfg.L * 0.5, Cfg.CY)
	for T in [A, D]:
		var TT: MTeam = T
		for p: MPlayer in TT.on_pitch():
			var q := m.tf(TT.idx, p.target)
			if p.is_gk:
				q = Vector2(2.0, 0.0)
			else:
				var sd: Dictionary = TT.slot_def(p.slot)
				q.x = lerpf(14.0, 49.0, float(sd.get("d", 0.5)))
				q.y = float(sd.get("l", 0.0)) * 24.0
			p.target = m.wf(TT.idx, q.x, q.y)
	# Đội phát bóng: 2 người giữa sân
	var taker: MPlayer = null
	var mate: MPlayer = null
	var bd := -1.0
	for p: MPlayer in A.on_pitch():
		var dd := float(A.slot_def(p.slot).get("d", 0.0))
		if p.is_gk:
			continue
		if dd > bd:
			bd = dd
			mate = taker
			taker = p
		elif mate == null or dd > float(A.slot_def(mate.slot).get("d", 0.0)):
			mate = p
	if taker != null:
		taker.target = center - (m.goal_pos(A.idx) - center).normalized() * 0.6
	if mate != null:
		mate.target = m.wf(A.idx, 50.5, 5.0)
	# Đối thủ ngoài vòng tròn giữa sân
	for p: MPlayer in D.on_pitch():
		var dv: Vector2 = p.target - center
		if dv.length() < 9.5:
			p.target = center + (m.own_goal(D.idx) - center).normalized() * 9.6 + Vector2(0, dv.y)
	return taker

static func _aerial_score(p: MPlayer) -> float:
	return p.e("hea") * 0.4 + p.e("jmp") * 0.4 + (float(p.d.get("h", 180)) - 180.0) * 1.2 + p.tv("aerial")

static func _corner(m: Match, A: MTeam, D: MTeam, bpos: Vector2) -> MPlayer:
	if Cfg.SETPIECE_PRO:
		return SetPieces.setup_corner(m, A, D, bpos)
	var side := signf(m.tf(A.idx, bpos).y)
	if side == 0.0:
		side = 1.0
	# Người đá phạt góc: tạt tốt nhất
	var taker: MPlayer = null
	var bv := -1.0
	for p: MPlayer in A.on_pitch():
		if p.is_gk:
			continue
		var v := p.e("lof") * 0.5 + p.e("cur") * 0.3 + p.e("spk") * 0.2 + p.tv("cross") * 100.0
		if v > bv:
			bv = v
			taker = p
	# Mục tiêu đánh đầu: 5 người không chiến tốt nhất
	var heads: Array = []
	for p: MPlayer in A.on_pitch():
		if p.is_gk or p == taker:
			continue
		heads.append([_aerial_score(p), p])
	heads.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var spots := [Vector2(99.5, side * 3.0), Vector2(94.0, 0.0), Vector2(98.5, -side * 4.0),
		Vector2(100.5, 0.0), Vector2(96.0, -side * 8.0), Vector2(87.0, side * 6.0), Vector2(87.0, -side * 7.0)]
	var box_men: Array = []
	for i in heads.size():
		var p: MPlayer = heads[i][1]
		if i < spots.size():
			var s: Vector2 = spots[i]
			p.target = m.wf(A.idx, s.x, s.y)
			box_men.append(p)
		else:
			p.target = m.wf(A.idx, 55.0, (float(i) - 8.5) * 9.0)
	# Phòng ngự: kèm người trong vòng cấm, 1 người cột gần, 1-2 người ở lại
	var defs: Array = []
	for p: MPlayer in D.on_pitch():
		if not p.is_gk:
			defs.append([_aerial_score(p), p])
	defs.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var stay := 1 if not D.has_adv("counter_target") else 2
	for i in defs.size():
		var p: MPlayer = defs[i][1]
		if i < box_men.size():
			var o: MPlayer = box_men[i]
			var of := m.tf(A.idx, o.target)
			p.target = m.wf(A.idx, minf(of.x + 1.0, 103.5), of.y * 0.9)
		elif i < defs.size() - stay:
			var zs := [Vector2(102.5, side * 3.0), Vector2(99.5, 0.0), Vector2(89.0, 0.0), Vector2(90.0, side * 8.0)]
			var z: Vector2 = zs[(i - box_men.size()) % zs.size()]
			p.target = m.wf(A.idx, z.x, z.y)
		else:
			p.target = m.wf(D.idx, 45.0, float(i % 2) * 10.0 - 5.0)
	return taker

static func _freekick(m: Match, A: MTeam, D: MTeam, bpos: Vector2, indirect: bool) -> MPlayer:
	return SetPieces.setup_freekick(m, A, D, bpos, indirect)

static func _penalty(m: Match, A: MTeam, D: MTeam, bpos: Vector2) -> MPlayer:
	var taker: MPlayer = null
	var bv := -1.0
	for p: MPlayer in A.on_pitch():
		if p.is_gk:
			continue
		var v := p.e("fin") * 0.6 + p.e("spk") * 0.3 + p.tv("pen") * 100.0
		if v > bv:
			bv = v
			taker = p
	for T in [A, D]:
		var TT: MTeam = T
		var i := 0
		for p: MPlayer in TT.on_pitch():
			if p.is_gk or p == taker:
				continue
			# Đứng ngoài vòng cấm, sau vạch bóng
			var fa := m.tf(A.idx, p.target)
			fa.x = minf(fa.x, Cfg.L - Cfg.BOX_D - 1.5)
			if fa.x > 80.0:
				fa.y = clampf(fa.y, -18.0, 18.0)
			p.target = m.wf(A.idx, fa.x, fa.y)
			i += 1
	var gk := D.gk()
	if gk != null:
		gk.target = m.wf(D.idx, 0.4, 0.0)
	return taker
