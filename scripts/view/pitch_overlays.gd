class_name PitchOverlays

## Lớp phủ vẽ sân 2D: chiến thuật, nét đứt, nhãn bóng chết, VAR broadcast và tuyệt chiêu — tách từ PitchView.

const MARK_COLS := {"Theo người": Color(1, 1, 1, 0.34), "Kèm người": Color(1.0, 0.85, 0.3, 0.85),
	"Theo người chạy": Color(1.0, 0.62, 0.2, 0.85), "Cắn câu": Color(1.0, 0.3, 0.3, 0.9)}

static func draw_tactics(v: PitchView) -> void:
	var m: Match = v.m
	var sc: float = v.sc
	var alpha: float = v.alpha
	var font: Font = v.font
	for T: MTeam in m.teams:
		var col := v._team_col(T)
		col.a = 0.55
		var in_poss := m.poss_team == T.idx
		# Vạch hàng thủ (khi phòng ngự) hoặc vạch dâng (khi tấn công)
		var f := T.line_f if not in_poss else T.att_line_f
		var a := m.wf(T.idx, f, -34.0)
		var b := m.wf(T.idx, f, 34.0)
		dashed(v, v.w2s(a), v.w2s(b), col, maxf(2.0, sc * 0.18), 10.0)
		var lbl := (I18n.tf("Hàng thủ %.0fm", "Def Line %.0fm", [f])) if not in_poss else (I18n.tf("Dâng %.0fm", "Att Line %.0fm", [f]))
		if Cfg.BLOCKS and not in_poss:
			lbl = "%s · %s" % [I18n.tag(Brain.block_name(T)), lbl]
		var lp := v.w2s(m.wf(T.idx, f, -31.0 * float(T.dir)))
		v.draw_string(font, lp + Vector2(4, -4), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(11.0, sc * 1.1)), col.lightened(0.3))
		# Khối phòng ngự
		if not in_poss:
			var r0 := m.wf(T.idx, T.line_f, -30.0)
			var r1 := m.wf(T.idx, T.line_f + T.block_len, 30.0)
			var rr := Rect2(v.w2s(Vector2(minf(r0.x, r1.x), minf(r0.y, r1.y))), (Vector2(absf(r1.x - r0.x), absf(r1.y - r0.y))) * sc)
			var fill := v._team_col(T)
			fill.a = 0.06
			v.draw_rect(rr, fill)
	# Phòng ngự: đường kèm người (khu vực mờ · kèm cứng đậm · theo người chạy cam · cắn câu đỏ) + bọc lót
	for p: MPlayer in m.on:
		if m.poss_team == p.team or m.phase != Match.PLAY:
			continue
		var pp := v.w2s(p.prev.lerp(p.pos, alpha))
		if p.mark_on != null and p.mark_on.on:
			var op := v.w2s(p.mark_on.prev.lerp(p.mark_on.pos, alpha))
			var mc: Color = MARK_COLS.get(p.mark_kind, Color(1, 1, 1, 0.22))
			var mw := 2.4 if p.mark_kind != "Theo người" else 1.5
			dashed(v, pp, op, mc, mw, 4.0 if p.mark_kind == "Theo người" else 7.0)
		if p.cover_for != null:
			v.draw_arc(v.w2s(p.target), maxf(5.0, sc * 0.9), 0, TAU, 16, Color(0.45, 0.85, 1.0, 0.7), 1.5)
	# Vạch việt vị của đội đang tấn công
	if m.poss_team >= 0 and m.phase == Match.PLAY:
		var T: MTeam = m.teams[m.poss_team] as MTeam
		var off := m.offside_line_f(T.idx)
		var a2 := m.wf(T.idx, off, -34.0)
		var b2 := m.wf(T.idx, off, 34.0)
		dashed(v, v.w2s(a2), v.w2s(b2), Color(1, 0.95, 0.3, 0.35), 1.5, 6.0)
	# Đường bóng dự kiến (chuyền / sút)
	var bl := m.ball
	if bl.owner == null and bl.kicker != null and (bl.kind == "pass" or bl.kind == "through" or bl.kind == "lofted" or bl.kind == "cross" or bl.kind == "gk"):
		dashed(v, v.w2s(bl.pos), v.w2s(bl.target), Color(1, 1, 1, 0.35), 1.5, 5.0)
		v.draw_arc(v.w2s(bl.target), 0.7 * sc, 0, TAU, 16, Color(1, 1, 1, 0.5), 1.5)

static func dashed(v: PitchView, a: Vector2, b: Vector2, col: Color, w: float, dash: float) -> void:
	var d := a.distance_to(b)
	if not a.is_finite() or not b.is_finite() or d < 1.0 or dash <= 0.0:
		return
	var dir := (b - a) / d
	var t := 0.0
	var count := 0
	while t < d and count < 256:
		v.draw_line(a + dir * t, a + dir * minf(t + dash, d), col, w)
		t += dash * 2.0
		count += 1

static func draw_setpiece_label(v: PitchView, fsz: int) -> void:
	var m: Match = v.m
	if m.phase != Match.DEAD or not Cfg.SETPIECE_PRO or m.restart.is_empty():
		return
	var sp_lbl := String(m.restart.get("sp_label", ""))
	if sp_lbl == "":
		return
	var sc: float = v.sc
	var origin: Vector2 = v.origin
	var font: Font = v.font
	var sp_bp := v.w2s(m.ball.pos)
	var sp_sz := int(maxf(11.0, fsz * 0.85))
	var sp_w := font.get_string_size(sp_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, sp_sz).x + 16.0
	var sp_y := sp_bp.y - sc * 3.0 if m.ball.pos.y > 9.0 else sp_bp.y + sc * 2.2
	var sp_x := clampf(sp_bp.x - sp_w * 0.5, origin.x + 8.0, origin.x + Cfg.L * sc - sp_w - 8.0)
	var sp_rc := Rect2(Vector2(sp_x, sp_y), Vector2(sp_w, sp_sz * 1.45))
	var atk_t := int(m.restart.get("team", -1))
	var sp_col := (m.teams[atk_t] as MTeam).c1 if atk_t >= 0 and atk_t < m.teams.size() else Color("#38bdf8")
	v.draw_rect(sp_rc, Color(0.06, 0.09, 0.14, 0.88))
	v.draw_rect(sp_rc, sp_col.lightened(0.25), false, 1.5)
	v.draw_string(font, sp_rc.position + Vector2(8.0, sp_sz * 1.08), sp_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, sp_sz, Color(0.96, 0.98, 1.0, 0.96))

static func draw_var(v: PitchView) -> void:
	var m: Match = v.m
	if m == null or m.var_review.is_empty():
		return
	var sc: float = v.sc
	var origin: Vector2 = v.origin
	var font: Font = v.font
	var vr := m.var_review
	var kind := String(vr.get("kind", ""))
	var stage := String(vr.get("stage", "checking"))
	var age := float(vr.get("age", 0.0))
	var dur := maxf(0.1, float(vr.get("dur", 2.4)))
	var check_t := maxf(0.1, float(vr.get("check_t", 1.5)))
	var alpha_v := clampf(minf(age * 6.0, (dur - age) * 4.0), 0.0, 1.0)
	var pulse := 0.72 + 0.28 * sin(v._t * 14.0)
	var y0 := origin.y
	var y1 := origin.y + Cfg.W * sc
	var fsz := int(clampf(sc * 1.15, 11.0, 18.0))
	if kind == "offside":
		var line_sx := v.w2s(Vector2(float(vr.get("line_wx", 0.0)), Cfg.CY)).x
		var att_sx := v.w2s(Vector2(float(vr.get("att_wx", 0.0)), Cfg.CY)).x
		if absf(att_sx - line_sx) > 1.0:
			var zx := minf(line_sx, att_sx)
			var zw := absf(att_sx - line_sx)
			var strip_col := Color(1.0, 0.25, 0.25, 0.14 * alpha_v) if bool(vr.get("verdict_red", false)) else Color(0.20, 0.90, 0.50, 0.12 * alpha_v)
			v.draw_rect(Rect2(Vector2(zx, y0), Vector2(zw, y1 - y0)), strip_col)
		dashed(v, Vector2(line_sx, y0), Vector2(line_sx, y1), Color(0.20, 0.94, 0.48, 0.92 * alpha_v), 1.7, 7.0)
		dashed(v, Vector2(att_sx, y0), Vector2(att_sx, y1), Color(1.0, 0.26, 0.26, 0.94 * alpha_v), 1.7, 7.0)
		var pass_s := v.w2s(vr.get("pass_pos", Vector2.ZERO))
		var def_s := v.w2s(vr.get("def_pos", Vector2.ZERO))
		var att_s := v.w2s(vr.get("att_pos", Vector2.ZERO))
		dashed(v, pass_s, att_s, Color(1.0, 0.92, 0.55, 0.45 * alpha_v), 1.3, 6.0)
		v.draw_circle(pass_s, maxf(4.0, sc * 0.50), Color(1.0, 1.0, 1.0, 0.90 * alpha_v))
		v.draw_circle(pass_s, maxf(2.6, sc * 0.34), Color(1.0, 0.78, 0.18, 0.95 * alpha_v))
		v.draw_arc(def_s, maxf(7.5, sc * 1.15), 0, TAU, 24, Color(0.20, 0.94, 0.48, 0.92 * alpha_v), 2.2)
		v.draw_arc(att_s, maxf(7.5, sc * 1.15), 0, TAU, 24, Color(1.0, 0.26, 0.26, 0.95 * alpha_v), 2.2)
	elif kind == "penalty":
		var def_t := int(vr.get("def_team", 0))
		var c_tl := v.w2s(m.wf(def_t, Cfg.BOX_D, -Cfg.BOX_HALF))
		var c_bl := v.w2s(m.wf(def_t, Cfg.BOX_D, Cfg.BOX_HALF))
		var g_tl := v.w2s(m.wf(def_t, 0.0, -Cfg.BOX_HALF))
		var g_bl := v.w2s(m.wf(def_t, 0.0, Cfg.BOX_HALF))
		var bcol := Color(0.32, 0.88, 1.0, 0.85 * pulse * alpha_v)
		dashed(v, c_tl, c_bl, bcol, 2.2, 8.0)
		dashed(v, g_tl, c_tl, Color(bcol.r, bcol.g, bcol.b, 0.55 * alpha_v), 1.6, 8.0)
		dashed(v, g_bl, c_bl, Color(bcol.r, bcol.g, bcol.b, 0.55 * alpha_v), 1.6, 8.0)
		var dot_s := v.w2s(vr.get("dot_pos", Vector2.ZERO))
		v.draw_arc(dot_s, maxf(8.0, sc * (1.0 + 0.35 * pulse)), 0, TAU, 24, Color(1.0, 0.84, 0.25, 0.92 * alpha_v), 2.3)
		v.draw_circle(dot_s, maxf(3.5, sc * 0.42), Color(1.0, 0.32, 0.26, 0.95 * alpha_v))
	elif kind == "red_card":
		var dot_r := v.w2s(vr.get("dot_pos", Vector2.ZERO))
		v.draw_arc(dot_r, maxf(9.0, sc * (1.2 + 0.4 * pulse)), 0, TAU, 24, Color(1.0, 0.28, 0.22, 0.94 * alpha_v), 2.5)
		v.draw_circle(dot_r, maxf(3.5, sc * 0.42), Color(1.0, 0.72, 0.20, 0.95 * alpha_v))
	# Khung bảng broadcast kiểu TV ở mép trên giữa sân
	var is_verdict := stage == "verdict"
	var vred := bool(vr.get("verdict_red", false))
	var title_txt := String(vr.get("verdict_text", "VAR CHECK")) if is_verdict else String(vr.get("header", "VAR CHECK"))
	var sub_txt := String(vr.get("verdict_sub", "")) if is_verdict else I18n.t("Đang kiểm tra tình huống...", "Reviewing incident...")
	var tsz := int(maxf(12.0, fsz * 1.08))
	var ssz := int(maxf(10.0, fsz * 0.84))
	var w_title := font.get_string_size(title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x
	var w_sub := font.get_string_size(sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, ssz).x
	var card_w := maxf(maxf(w_title, w_sub) + 34.0, 220.0)
	var card_h := float(tsz + ssz) + 22.0
	var card_rect := Rect2(Vector2(origin.x + Cfg.L * sc * 0.5 - card_w * 0.5, origin.y + 12.0), Vector2(card_w, card_h))
	var bg := Color(0.07, 0.09, 0.16, 0.93 * alpha_v)
	var acc := Color(1.0, 0.80, 0.24, alpha_v)
	if is_verdict:
		bg = Color(0.32, 0.06, 0.08, 0.94 * alpha_v) if vred else Color(0.05, 0.26, 0.14, 0.94 * alpha_v)
		acc = Color(1.0, 0.30, 0.28, alpha_v) if vred else Color(0.24, 0.96, 0.56, alpha_v)
	v.draw_rect(card_rect, bg)
	v.draw_rect(Rect2(card_rect.position, Vector2(6.0, card_h)), acc)
	v.draw_rect(card_rect, acc, false, 1.6)
	v.draw_string(font, card_rect.position + Vector2(15.0, float(tsz) + 5.0), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, Color(1.0, 1.0, 1.0, alpha_v))
	v.draw_string(font, card_rect.position + Vector2(15.0, float(tsz + ssz) + 11.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, ssz, Color(0.88, 0.92, 0.96, 0.92 * alpha_v))
	if not is_verdict:
		var prog := clampf(age / check_t, 0.0, 1.0)
		var bar_y := card_rect.position.y + card_h - 4.0
		v.draw_rect(Rect2(Vector2(card_rect.position.x + 14.0, bar_y), Vector2((card_w - 22.0) * prog, 2.5)), acc)

## Tuyệt chiêu: chớp sáng khung hình đầu, vòng sáng + gai toả quanh người tung chiêu (+ vệt nối người cùng cặp),
## băng chữ chéo trượt vào ở 1/5 trên sân (tên chiêu cỡ lớn viền đen + tên cầu thủ), vệt tốc độ chạy ngang băng.
static func draw_special(v: PitchView, f: Dictionary, age: float, a: float, fsz: int, idx: int) -> void:
	if String(f.get("sid", "")).begins_with("bl"):
		EgoView.draw_bl_special(v, f, age, a, fsz, idx)
		return
	var m: Match = v.m
	var sc: float = v.sc
	var origin: Vector2 = v.origin
	var alpha: float = v.alpha
	var font: Font = v.font
	var sz: Vector2 = v.size
	var col := Specials.color_of(String(f.get("sid", "")))
	var sp_p: MPlayer = f["p"]
	var pp := v.w2s(sp_p.prev.lerp(sp_p.pos, alpha))
	if sp_p.air_t > 0.0 and sp_p.air_max > 0.0:
		pp -= Vector2(0, sp_p.air_h * sin(PI * clampf(1.0 - sp_p.air_t / sp_p.air_max, 0.0, 1.0)) * sc * 0.55)
	if age < 0.12:
		v.draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, 0.28 * (1.0 - age / 0.12)))
	var fade := clampf(1.0 - age / 1.6, 0.0, 1.0)
	for k in 3:
		var kk := fmod(age * 1.6 + float(k) / 3.0, 1.0)
		v.draw_arc(pp, sc * (1.2 + kk * 4.5), 0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - kk) * 0.85 * fade), 3.0)
	for k in 14:
		var ang := float(k) / 14.0 * TAU + age * 2.0
		var l1 := sc * (1.7 + 0.4 * sin(v._t * 20.0 + float(k)))
		var l2 := l1 + sc * (1.0 + age * 2.5)
		v.draw_line(pp + Vector2.RIGHT.rotated(ang) * l1, pp + Vector2.RIGHT.rotated(ang) * l2, Color(col.r, col.g, col.b, 0.7 * fade), 2.0)
	var mate = f.get("mate")
	if mate != null and is_instance_valid(mate):
		var mq: MPlayer = mate
		var mp := v.w2s(mq.prev.lerp(mq.pos, alpha))
		v.draw_line(pp, mp, Color(col.r, col.g, col.b, 0.3 * fade), 9.0)
		v.draw_line(pp, mp, Color(1, 1, 1, 0.85 * fade), 2.5)
		v.draw_arc(mp, sc * 1.6, 0, TAU, 28, Color(col.r, col.g, col.b, 0.8 * fade), 3.0)
	# Băng chữ chéo NỬA MÀN HÌNH phía phần sân nhà của đội tung chiêu (như thẻ đổi chiến thuật): trượt vào từ mép ngoài,
	# đầu trong vát chéo; nền chuyển màu (mép ngoài đậm → đầu trong màu chiêu), vạch màu đội ở mép ngoài
	var T: MTeam = m.teams[int(f.get("team", sp_p.team))] as MTeam
	var on_left := T.dir == 1
	var half := sz.x * 0.5
	var bh := fsz * 5.0
	var by := origin.y + Cfg.W * sc * 0.1 + float(idx) * (bh + 10.0)
	var slide := 1.0 - minf(1.0, age * 5.0)
	slide = slide * slide
	var off := slide * (half + 160.0) * (-1.0 if on_left else 1.0)
	var skew := bh * 0.42
	var outer := (-20.0 if on_left else sz.x + 20.0) + off
	var inner := (half - 10.0 if on_left else half + 10.0) + off
	var sg := 1.0 if on_left else -1.0
	var poly := PackedVector2Array([Vector2(outer, by), Vector2(inner + sg * skew, by), Vector2(inner - sg * skew, by + bh), Vector2(outer, by + bh)])
	var c_out := col.darkened(0.78)
	c_out.a = 0.9 * a
	var c_in := col.darkened(0.35)
	c_in.a = 0.82 * a
	v.draw_polygon(poly, PackedColorArray([c_out, c_in, c_in, c_out]))
	v.draw_line(poly[0], poly[1], Color(col.r, col.g, col.b, a), 4.0)
	v.draw_line(poly[3], poly[2], Color(col.r, col.g, col.b, a), 4.0)
	v.draw_line(poly[1], poly[2], Color(1, 1, 1, 0.9 * a), 3.0)
	# Vạch màu đội ở mép ngoài
	var sx := 0.0 + off if on_left else sz.x - 12.0 + off
	v.draw_rect(Rect2(Vector2(sx, by), Vector2(12.0, bh)), Color(T.c1.r, T.c1.g, T.c1.b, a))
	# Vệt tốc độ chạy trong băng (hướng từ mép ngoài vào trong)
	var bx0 := minf(outer, inner)
	var bw := absf(inner - outer)
	for k in 8:
		var yy := by + bh * (0.12 + 0.76 * fmod(float(k) * 0.37, 1.0))
		var ph := fmod(v._t * 900.0 + float(k) * 211.0, bw + 200.0) - 100.0
		var xx := bx0 + (ph if on_left else bw - ph)
		v.draw_line(Vector2(xx, yy), Vector2(xx - sg * 110.0, yy), Color(1, 1, 1, 0.14 * a), 2.0)
	# Tên chiêu (co cỡ cho vừa nửa màn hình) + tên cầu thủ bên dưới, canh giữa phần băng
	var title := String(f["text"])
	var avail := half - skew * 2.0 - 70.0
	var ts := int(fsz * 3.6)
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
	if tw > avail:
		ts = int(float(ts) * avail / tw)
		tw = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
	var cx := (outer + inner) * 0.5 + sg * 6.0
	var tx := cx - tw * 0.5
	var ty := by + bh * 0.55
	var light := col.lightened(0.6)
	v.draw_string_outline(font, Vector2(tx, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, 12, Color(0, 0, 0, 0.9 * a))
	v.draw_string(font, Vector2(tx, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Color(light.r, light.g, light.b, a))
	var sub := String(f.get("sub", ""))
	var ss := int(fsz * 1.45)
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x
	var sxp := cx - sw * 0.5
	v.draw_string_outline(font, Vector2(sxp, by + bh * 0.86), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, 6, Color(0, 0, 0, 0.85 * a))
	v.draw_string(font, Vector2(sxp, by + bh * 0.86), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, Color(1, 1, 1, a))
