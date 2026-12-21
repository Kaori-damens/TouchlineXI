class_name PitchView
extends Control

## Vẽ sân 2D nhìn từ trên + cầu thủ + bóng + lớp phân tích chiến thuật. Chỉ ĐỌC Match.

var m: Match = null
var alpha := 1.0                 # nội suy giữa tick trước và tick hiện tại
var show_tactics := true         # vạch hàng thủ, khối đội hình, nhãn hành vi
var show_names := true
var highlight: MPlayer = null    # cầu thủ đang chọn trong UI
var sc := 10.0
var origin := Vector2.ZERO
var font: Font
var _t := 0.0
var _trail: Array = []          # vị trí bóng gần đây (thế giới) để vẽ vệt — thấy rõ đường cong
var _trail_col := Color.WHITE
var _ball_phase := 0.0          # pha xoay hoa văn bóng
var _ball_dir := Vector2.RIGHT
var _last_ball := Vector2.ZERO

const GRASS_A := Color("#2f7d3a")
const GRASS_B := Color("#2a7134")
const LINE := Color(1, 1, 1, 0.82)

func _ready() -> void:
	clip_contents = true
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var margin := 2.6
	sc = minf(size.x / (Cfg.L + margin * 2.0), size.y / (Cfg.W + margin * 2.0))
	origin = (size - Vector2(Cfg.L, Cfg.W) * sc) * 0.5

func _process(dt: float) -> void:
	_t += dt
	_layout()
	if m != null:
		FlairView.camera(self)
		_update_ball_fx()
	queue_redraw()

func _update_ball_fx() -> void:
	var b := m.ball
	var bp := b.prev_pos.lerp(b.pos, alpha)
	var mv := bp - _last_ball
	var dlen := mv.length()
	if dlen > 6.0:
		_trail.clear()
	elif dlen > 0.0005:
		if b.flight_style != "knuckle":
			_ball_phase = fmod(_ball_phase + dlen / 0.7, 1.0)
		_ball_dir = mv / dlen
	_last_ball = bp
	_trail_col = Color(1, 0.85, 0.3) if b.curl_tag == "trivela" else (Color(0.6, 0.95, 1.0) if b.curl_tag == "curl" or b.curl_tag == "fk" else Color(1, 1, 1))
	if b.special != "" and Specials.TRAIL.has(b.special):
		_trail_col = Specials.TRAIL[b.special]

func w2s(p: Vector2) -> Vector2:
	return origin + p * sc

func s2w(p: Vector2) -> Vector2:
	return (p - origin) / sc

func _draw() -> void:
	# Rung màn hình khi vừa tung Tiger Shot / Skylab (dịch origin trong lúc vẽ)
	var shake := Vector2.ZERO
	if m != null:
		for f: Dictionary in m.fx:
			if String(f["kind"]) == "special" and ["tigerShot", "skylabHurricane"].has(String(f.get("sid", ""))) and float(f["age"]) < 0.6:
				shake = Vector2(sin(_t * 91.0), cos(_t * 77.0)) * 7.0 * (1.0 - float(f["age"]) / 0.6)
	origin += shake
	_draw_pitch()
	if m != null:
		if show_tactics:
			_draw_tactics()
		_draw_players()
		_draw_ball()
		_draw_fx()
		FlairView.effects(self)
		FlairView.closeup(self)
		FlairView.flight_panel(self)
	origin -= shake

# ─── Sân ──────────────────────────────────────────────────────────────────────

func _draw_pitch() -> void:
	var outer := Rect2(origin - Vector2(3.5, 3.5) * sc, Vector2(Cfg.L + 7.0, Cfg.W + 7.0) * sc)
	draw_rect(outer, GRASS_B)
	var stripes := 14
	for i in stripes:
		var x0 := Cfg.L / stripes * i
		draw_rect(Rect2(w2s(Vector2(x0, 0)), Vector2(Cfg.L / stripes, Cfg.W) * sc), GRASS_A if i % 2 == 0 else GRASS_B)
	var lw := maxf(1.5, sc * 0.12)
	draw_rect(Rect2(w2s(Vector2.ZERO), Vector2(Cfg.L, Cfg.W) * sc), LINE, false, lw)
	draw_line(w2s(Vector2(Cfg.L * 0.5, 0)), w2s(Vector2(Cfg.L * 0.5, Cfg.W)), LINE, lw)
	draw_arc(w2s(Vector2(Cfg.L * 0.5, Cfg.CY)), 9.15 * sc, 0, TAU, 64, LINE, lw)
	draw_circle(w2s(Vector2(Cfg.L * 0.5, Cfg.CY)), lw * 1.2, LINE)
	for side in [0, 1]:
		var gx := 0.0 if side == 0 else Cfg.L
		var s := 1.0 if side == 0 else -1.0
		# Vòng cấm
		var bx := gx if side == 0 else gx - Cfg.BOX_D
		draw_rect(Rect2(w2s(Vector2(bx, Cfg.CY - Cfg.BOX_HALF)), Vector2(Cfg.BOX_D, Cfg.BOX_HALF * 2.0) * sc), LINE, false, lw)
		var sx := gx if side == 0 else gx - Cfg.SIX_D
		draw_rect(Rect2(w2s(Vector2(sx, Cfg.CY - Cfg.SIX_HALF)), Vector2(Cfg.SIX_D, Cfg.SIX_HALF * 2.0) * sc), LINE, false, lw)
		draw_circle(w2s(Vector2(gx + s * Cfg.PEN_D, Cfg.CY)), lw * 1.2, LINE)
		# Cung vòng cấm
		var c := w2s(Vector2(gx + s * Cfg.PEN_D, Cfg.CY))
		var a0 := -0.927 if side == 0 else PI - 0.927
		draw_arc(c, 9.15 * sc, a0, a0 + 1.854, 24, LINE, lw)
		# Khung thành
		var gw := 2.0 * sc
		var gr := Rect2(w2s(Vector2(gx - (2.0 if side == 0 else 0.0), Cfg.CY - Cfg.GOAL_HALF)), Vector2(2.0, Cfg.GOAL_HALF * 2.0) * sc)
		draw_rect(gr, Color(1, 1, 1, 0.18))
		draw_rect(gr, Color(1, 1, 1, 0.9), false, lw)
		var _u := gw
	# Cờ góc
	for cp in [Vector2(0, 0), Vector2(Cfg.L, 0), Vector2(0, Cfg.W), Vector2(Cfg.L, Cfg.W)]:
		draw_arc(w2s(cp), 1.0 * sc, 0, TAU, 12, LINE, lw)

# ─── Lớp chiến thuật ──────────────────────────────────────────────────────────

func _draw_tactics() -> void:
	for T: MTeam in m.teams:
		var col := _team_col(T)
		col.a = 0.55
		var in_poss := m.poss_team == T.idx
		# Vạch hàng thủ (khi phòng ngự) hoặc vạch dâng (khi tấn công)
		var f := T.line_f if not in_poss else T.att_line_f
		var a := m.wf(T.idx, f, -34.0)
		var b := m.wf(T.idx, f, 34.0)
		_dashed(w2s(a), w2s(b), col, maxf(2.0, sc * 0.18), 10.0)
		var lbl := ("Hàng thủ %.0fm" % f) if not in_poss else ("Dâng %.0fm" % f)
		if Cfg.BLOCKS and not in_poss:
			lbl = "%s · %s" % [Brain.block_name(T), lbl]
		var lp := w2s(m.wf(T.idx, f, -31.0 * float(T.dir)))
		draw_string(font, lp + Vector2(4, -4), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(11.0, sc * 1.1)), col.lightened(0.3))
		# Khối phòng ngự
		if not in_poss:
			var r0 := m.wf(T.idx, T.line_f, -30.0)
			var r1 := m.wf(T.idx, T.line_f + T.block_len, 30.0)
			var rr := Rect2(w2s(Vector2(minf(r0.x, r1.x), minf(r0.y, r1.y))), (Vector2(absf(r1.x - r0.x), absf(r1.y - r0.y))) * sc)
			var fill := _team_col(T)
			fill.a = 0.06
			draw_rect(rr, fill)
	# Phòng ngự: đường kèm người (khu vực mờ · kèm cứng đậm · theo người chạy cam · cắn câu đỏ) + bọc lót
	for p: MPlayer in m.on:
		if m.poss_team == p.team or m.phase != Match.PLAY:
			continue
		var pp := w2s(p.prev.lerp(p.pos, alpha))
		if p.mark_on != null and p.mark_on.on:
			var op := w2s(p.mark_on.prev.lerp(p.mark_on.pos, alpha))
			var mc: Color = MARK_COLS.get(p.mark_kind, Color(1, 1, 1, 0.22))
			var mw := 2.4 if p.mark_kind != "Theo người" else 1.5
			_dashed(pp, op, mc, mw, 4.0 if p.mark_kind == "Theo người" else 7.0)
		if p.cover_for != null:
			draw_arc(w2s(p.target), maxf(5.0, sc * 0.9), 0, TAU, 16, Color(0.45, 0.85, 1.0, 0.7), 1.5)
	# Vạch việt vị của đội đang tấn công
	if m.poss_team >= 0 and m.phase == Match.PLAY:
		var T: MTeam = m.teams[m.poss_team]
		var off := m.offside_line_f(T.idx)
		var a2 := m.wf(T.idx, off, -34.0)
		var b2 := m.wf(T.idx, off, 34.0)
		_dashed(w2s(a2), w2s(b2), Color(1, 0.95, 0.3, 0.35), 1.5, 6.0)
	# Đường bóng dự kiến (chuyền / sút)
	var bl := m.ball
	if bl.owner == null and bl.kicker != null and (bl.kind == "pass" or bl.kind == "through" or bl.kind == "lofted" or bl.kind == "cross" or bl.kind == "gk"):
		_dashed(w2s(bl.pos), w2s(bl.target), Color(1, 1, 1, 0.35), 1.5, 5.0)
		draw_arc(w2s(bl.target), 0.7 * sc, 0, TAU, 16, Color(1, 1, 1, 0.5), 1.5)

const MARK_COLS := {"Theo người": Color(1, 1, 1, 0.34), "Kèm người": Color(1.0, 0.85, 0.3, 0.85),
	"Theo người chạy": Color(1.0, 0.62, 0.2, 0.85), "Cắn câu": Color(1.0, 0.3, 0.3, 0.9)}

func _dashed(a: Vector2, b: Vector2, col: Color, w: float, dash: float) -> void:
	var d := a.distance_to(b)
	if not a.is_finite() or not b.is_finite() or d < 1.0 or dash <= 0.0:
		return
	var dir := (b - a) / d
	var t := 0.0
	var count := 0
	while t < d and count < 256:
		draw_line(a + dir * t, a + dir * minf(t + dash, d), col, w)
		t += dash * 2.0
		count += 1

# ─── Cầu thủ ──────────────────────────────────────────────────────────────────

func _team_col(T: MTeam) -> Color:
	return T.c1

func _draw_players() -> void:
	var r := maxf(7.0, 1.12 * sc)
	var fs := int(maxf(11.0, r * 1.0))
	for p: MPlayer in m.on:
		var T: MTeam = m.teams[p.team]
		var pos := w2s(p.prev.lerp(p.pos, alpha))
		var gpos := pos
		var air := 0.0
		if p.air_t > 0.0 and p.air_max > 0.0:
			air = p.air_h * sin(PI * clampf(1.0 - p.air_t / p.air_max, 0.0, 1.0))
			pos -= Vector2(0, air * sc * 0.55)
		var flair_pose := FlairView.pose(m, p)
		air += float(flair_pose["air"])
		pos -= Vector2(0, float(flair_pose["air"]) * sc * 0.75)
		pos += (flair_pose["lean"] as Vector2) * sc
		var body := T.c1
		var rim := T.c2
		if p.is_gk:
			body = Color("#f2c94c") if p.team == 0 else Color("#56ccf2")
			rim = Color(0.1, 0.1, 0.1)
		var spd := p.vel.length()
		# Vệt bứt tốc
		if spd > p.vmax * 0.82 and m.phase == Match.PLAY:
			var dv := p.vel / spd
			var ln := r * 1.6 * (spd / p.vmax)
			for off in [-0.45, 0.45]:
				var o := dv.orthogonal() * r * float(off)
				draw_line(pos - dv * r * 1.1 + o, pos - dv * (r * 1.1 + ln) + o, Color(1, 1, 1, 0.35), maxf(1.2, r * 0.14))
		# Bóng đổ
		draw_circle(gpos + Vector2(1.5, 2.0), r * (1.0 + air * 0.1), Color(0, 0, 0, 0.28 + air * 0.03))
		# Hướng mặt
		draw_line(pos, pos + p.face * r * 1.55, Color(1, 1, 1, 0.55), maxf(1.5, r * 0.18))
		var diving := p.is_gk and p.dive_t > 0.0 and spd > 2.0
		if p.ground_t > 0.0:
			# Nằm sân (xoạc / va nhau / ăn vạ): thân dẹt theo hướng ngã; xoạc có vệt cỏ phía sau; ăn vạ có "?!"
			var gd := p.ground_dir
			if p.ground_kind == "slide":
				draw_line(pos - gd * r * 0.6, pos - gd * r * 3.2, Color(0.82, 0.72, 0.5, 0.55), maxf(2.0, r * 0.55))
			draw_set_transform(pos, gd.angle(), Vector2(1.65, 0.62))
			draw_circle(Vector2.ZERO, r, body.darkened(0.15))
			draw_arc(Vector2.ZERO, r, 0, TAU, 20, rim, maxf(1.5, r * 0.2))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if p.ground_kind == "appeal":
				draw_string(font, pos + Vector2(-r, -r * 1.2), "?!", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(fs * 1.1), Color("#ffd166"))
			elif p.ground_kind == "face":
				# Face Block: sao bay quanh đầu
				for k in 3:
					var ang := _t * 6.0 + float(k) * TAU / 3.0
					draw_string(font, pos + Vector2(cos(ang) * r * 1.3 - 5.0, sin(ang) * r * 0.6 - r * 0.9), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * 0.75), Color("#ffd166"))
			elif p.ground_kind == "skylab":
				# Bệ phóng Skylab: nằm ngửa, 2 bàn chân chĩa về người bay
				for sgn in [-1.0, 1.0]:
					draw_circle(pos + gd * r * 1.45 + gd.orthogonal() * r * 0.4 * float(sgn), r * 0.32, rim)
			elif p.ground_kind == "blown":
				# Bị Tiger Shot hất văng: vệt cháy phía sau
				draw_line(pos - gd * r * 0.9, pos - gd * r * 3.0, Color(1.0, 0.45, 0.15, 0.6), maxf(2.0, r * 0.5))
		elif diving:
			# Thủ môn bay người: thân kéo dài theo hướng lao + 2 găng ở đầu
			var dd := p.vel / spd
			draw_set_transform(pos, dd.angle(), Vector2(1.7, 0.72))
			draw_circle(Vector2.ZERO, r, body)
			draw_arc(Vector2.ZERO, r, 0, TAU, 20, rim, maxf(1.5, r * 0.2))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for sgn in [-1.0, 1.0]:
				draw_circle(pos + dd * r * 1.85 + dd.orthogonal() * r * 0.45 * float(sgn), r * 0.32, Color(0.95, 0.95, 0.95))
		else:
			if not p.flair.is_empty():
				var turn := float(flair_pose["turn"])
				draw_set_transform(pos, p.face.angle() + turn, Vector2(1.12, 0.88))
				draw_circle(Vector2.ZERO, r, body)
				draw_arc(Vector2.ZERO, r, 0, TAU, 20, rim, maxf(1.5, r * 0.2))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_circle(pos, r, body)
				draw_arc(pos, r, 0, TAU, 20, rim, maxf(1.5, r * 0.2))
		FlairView.feet(self, p, pos, r)
		if air > 0.0:
			# Skylab: vòng xoáy quanh người đang bay
			for k in 3:
				var a0 := _t * 9.0 + float(k) * 2.1
				draw_arc(pos, r * (1.45 + float(k) * 0.35), a0, a0 + 2.3, 14, Color(0.3, 0.9, 1.0, 0.75), 2.5)
		# Hiệu ứng thủ môn: đấm / đẩy = vòng toả; bắt dính = chớp sáng
		if p.is_gk and m.time - p.gk_anim_t < 0.6:
			var k := (m.time - p.gk_anim_t) / 0.6
			if p.gk_anim == "punch" or p.gk_anim == "parry":
				draw_arc(pos, r * (1.3 + k * 2.2), 0, TAU, 24, Color(1, 0.6, 0.3, 1.0 - k), 3.0)
			elif p.gk_anim == "catch" or p.gk_anim == "claim":
				draw_arc(pos, r * (1.2 + k * 1.2), 0, TAU, 24, Color(0.6, 1.0, 0.7, 1.0 - k), 2.5)
		# Thể lực (vòng cung dưới)
		var stc := Color("#6fcf97") if p.stamina > 60.0 else (Color("#f2c94c") if p.stamina > 35.0 else Color("#eb5757"))
		draw_arc(pos, r + maxf(2.0, r * 0.28), PI * 0.15, PI * 0.15 + PI * 0.7 * (p.stamina / 100.0), 12, stc, maxf(1.5, r * 0.2))
		var num := str(p.num)
		var tc := Color.BLACK if body.get_luminance() > 0.55 else Color.WHITE
		draw_string(font, pos + Vector2(-r, fs * 0.36), num, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, tc)
		if p == m.ball.owner:
			draw_arc(pos, r + maxf(4.0, r * 0.55), 0, TAU, 24, Color(1, 1, 1, 0.9), 2.0)
		if p == highlight:
			draw_arc(pos, r + maxf(7.0, r * 0.85), 0, TAU, 28, Color("#ffd166"), 2.5)
		if p.stun > 0.0:
			draw_string(font, pos + Vector2(r, -r), "✕", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ff6b6b"))
		if p.yellow > 0:
			draw_rect(Rect2(pos + Vector2(r * 0.6, -r * 1.4), Vector2(r * 0.45, r * 0.6)), Color("#f2c94c"))
		# Thể lực thấp: thanh nhỏ dưới chân (cam → đỏ) để thấy ai đang đuối
		if show_tactics and p.stamina < 45.0 and not p.is_gk:
			var bw := r * 1.9
			var bpos := pos + Vector2(-bw * 0.5, r + 2.0)
			draw_rect(Rect2(bpos, Vector2(bw, 3.0)), Color(0, 0, 0, 0.55))
			var sc2 := Color(1.0, 0.55, 0.15).lerp(Color(1.0, 0.15, 0.15), clampf((45.0 - p.stamina) / 20.0, 0.0, 1.0))
			draw_rect(Rect2(bpos, Vector2(bw * p.stamina / 100.0, 3.0)), sc2)
		if show_names:
			var nm := p.short
			var col := Color(1, 1, 1, 0.85)
			draw_string(font, pos + Vector2(-60, r + fs * 0.95), nm, HORIZONTAL_ALIGNMENT_CENTER, 120, int(fs * 0.82), col)
		var tg := _display_tag(p)
		if tg != "" and m.phase == Match.PLAY:
			var always := tg == "Bứt tốc" or tg == "Ôm bóng"
			if always or show_tactics:
				var tcol := Color(0.55, 1.0, 0.75, 0.98) if tg == "Bứt tốc" else Color(1, 0.93, 0.6, 0.95)
				draw_string(font, pos + Vector2(-70, -r - 6), tg, HORIZONTAL_ALIGNMENT_CENTER, 140, int(fs * 0.8), tcol)
		# Mũi tên chạy chỗ / chạy đón bóng
		if show_tactics and (p.mode == MPlayer.RUN or p.late_t > 0.0):
			var tgt := w2s(p.target)
			_arrow(pos, tgt, Color(1, 0.95, 0.4, 0.75))
		elif p.mode == MPlayer.RECEIVE and m.ball.owner == null and m.ball_pass_open and m.ball.intended == p and p.pos.distance_to(p.recv_point) > 3.0:
			_arrow(pos, w2s(p.recv_point), Color(0.55, 1.0, 0.75, 0.8))
		# Mũi tên phòng ngự: áp sát (đỏ cam) · bọc lót (xanh lam) · theo người chạy (cam) · lùi về / dịch gấp (trắng xanh)
		elif show_tactics and m.poss_team != p.team and m.phase == Match.PLAY and not p.is_gk and p.pos.distance_to(p.target) > 3.5:
			var ac := Color(0.8, 0.9, 1.0, 0.0)
			if p.mode == MPlayer.PRESS:
				ac = Color(1.0, 0.45, 0.35, 0.8)
			elif p.cover_for != null:
				ac = Color(0.45, 0.85, 1.0, 0.85)
			elif p.mark_kind == "Theo người chạy":
				ac = Color(1.0, 0.62, 0.2, 0.85)
			elif p.shape_urg >= 0.75:
				ac = Color(0.8, 0.9, 1.0, 0.6)
			if ac.a > 0.0:
				_arrow(pos, w2s(p.target), ac)

## Nhãn hiển thị trên đầu cầu thủ (rỗng = không hiện).
func _display_tag(p: MPlayer) -> String:
	if p == m.ball.owner:
		return p.carry_tag
	if p.mode == MPlayer.RECEIVE and m.ball.owner == null and m.ball_pass_open and m.ball.intended == p:
		return "Bứt tốc" if p.vel.length() > p.vmax * 0.8 else "Đón bóng"
	if p.shape_tag != "" and _tag_visible(p):
		return p.shape_tag
	return ""

func _tag_visible(p: MPlayer) -> bool:
	# Chỉ hiện nhãn đáng chú ý (tránh rối)
	return p.mode == MPlayer.RUN or p.mode == MPlayer.PRESS or p.late_t > 0.0 or ["Chốt phản công", "Kèm người", "Làm tường", "Số 9 ảo", "Lùi nhận bóng", "Dâng biên", "Băng cột xa", "Neo", "Lùi phát động", "Trung vệ dâng", "Cắt vào", "Tiki-taka", "Chờ tạt", "Ra đón bóng", "Lao ra", "Xoay vị trí", "Cắn câu", "Bọc lót", "Theo người chạy", "Lùi về", "Kéo về nhận", "Chạy chéo vào khe", "Nhường biên", "Bó vào trong",
		"Cột gần", "Cột xa", "Giữa vòng cấm", "Mép vòng cấm", "Sau cột xa", "Hỗ trợ trong", "Bó vào giữa", "Ép thủ môn", "Che vạch vôi", "Skylab", "Golden Combi", "Che đường chuyền", "Dâng lên", "Đỡ lưng", "Bọc lót giữa", "Góc chuyền", "Khép vào", "Tách rộng", "Mở biên", "Lùi nhận", "Mở góc chuyền"].has(p.shape_tag)

func _arrow(a: Vector2, b: Vector2, col: Color) -> void:
	if a.distance_to(b) < 8.0:
		return
	draw_line(a, b, col, 2.0)
	var d := (b - a).normalized()
	draw_line(b, b - d.rotated(0.45) * 9.0, col, 2.0)
	draw_line(b, b - d.rotated(-0.45) * 9.0, col, 2.0)

# ─── Bóng ─────────────────────────────────────────────────────────────────────

func _draw_ball() -> void:
	var b := m.ball
	var pos := b.prev_pos.lerp(b.pos, alpha)
	var z := lerpf(b.prev_z, b.z, alpha)
	var p := w2s(pos)
	var r := maxf(3.5, 0.42 * sc) * (1.0 + z * 0.12)
	# Vệt bóng (thấy rõ đường cong của bóng xoáy) — lịch sử vị trí ghi trong engine
	var hist := b.hist
	var n := hist.size()
	var spc := b.special
	var wk := 2.6 if spc == "tiger" else (1.8 if spc != "" else 1.0)
	for i in range(1, n):
		var a3: Vector3 = hist[i - 1]
		var b3: Vector3 = hist[i]
		var pa := w2s(Vector2(a3.x, a3.y)) - Vector2(0, FlairView.lift(self, a3.z))
		var pb := w2s(Vector2(b3.x, b3.y)) - Vector2(0, FlairView.lift(self, b3.z))
		if b.flair_tag == "banana_loft" and b3.z > 0.6:
			draw_line(w2s(Vector2(a3.x, a3.y)), w2s(Vector2(b3.x, b3.y)), Color(0.6, 0.9, 1.0, 0.18 * float(i) / maxf(1, n)), 1.2, true)
		var c := FlairView.color_of(b.flair_tag) if b.flair_tag != "" else _trail_col
		c.a = 0.7 * pow(float(i) / float(n), 1.5)
		if b.flair_tag != "":
			var glow := c
			glow.a *= 0.2
			draw_line(pa, pb, glow, maxf(4.0, r * 2.0 * float(i) / float(n)), true)
		if spc != "":
			var cg := c
			cg.a *= 0.35
			draw_line(pa, pb, cg, maxf(3.0, r * 1.7 * wk * float(i) / float(n)))
			c.a = minf(1.0, c.a * 1.7)
		draw_line(pa, pb, c, maxf(1.5, r * 0.7 * wk * float(i) / float(n)))
		if spc == "tiger" and i % 2 == 0:
			# Lửa: đốm cam lập loè dọc vệt
			var fl := 0.5 + 0.5 * sin(_t * 40.0 + float(i) * 1.7)
			draw_circle(pb + Vector2(sin(_t * 33.0 + i), cos(_t * 29.0 + i)) * r * 0.6, r * (0.35 + 0.5 * float(i) / float(n)), Color(1.0, 0.35 + 0.4 * fl, 0.05, 0.55 * float(i) / float(n)))
	draw_set_transform(p + Vector2(1.0, 2.0), 0, Vector2(1.25, 0.65))
	draw_circle(Vector2.ZERO, maxf(3.0, 0.38 * sc) * (1.0 + z * 0.05), Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var bp := p - Vector2(0, FlairView.lift(self, z))
	FlairView.ball_effect(self, p, bp, r, z)
	draw_circle(bp, r + 1.5, Color(0.02, 0.04, 0.06, 0.85))
	# Thủ môn ôm bóng: 2 găng ôm quanh bóng
	if b.owner != null and b.owner.gk_hands:
		var f := b.owner.face
		for sgn in [-1.0, 1.0]:
			draw_circle(bp + f.orthogonal() * r * 0.95 * float(sgn), r * 0.55, Color(0.92, 0.92, 0.92))
	if b.special != "" and b.owner == null:
		var gc := _trail_col
		gc.a = 0.35 + 0.15 * sin(_t * 20.0)
		draw_circle(bp, r * 1.9, gc)
	draw_circle(bp, r, Color.WHITE)
	# Hoa văn xoay theo hướng lăn
	for k in 3:
		var ph := fmod(_ball_phase + float(k) / 3.0, 1.0)
		var along := (ph * 2.0 - 1.0) * r * 0.8
		var lat := (float(k) - 1.0) * r * 0.42
		var sz := r * 0.34 * sin(ph * PI)
		if sz > 0.4:
			draw_circle(bp + _ball_dir * along + _ball_dir.orthogonal() * lat, sz, Color(0.12, 0.12, 0.12))
	draw_arc(bp, r, 0, TAU, 14, Color(0.1, 0.1, 0.1), maxf(1.0, r * 0.22))

# ─── Hiệu ứng ─────────────────────────────────────────────────────────────────

func _draw_fx() -> void:
	var fsz := int(maxf(12.0, sc * 1.3))
	var banner_y := origin.y + 8.0
	var badges: Array = []
	var bands := 0
	for f: Dictionary in m.fx:
		var kind := String(f["kind"])
		var age := float(f["age"])
		var life := float(f["life"])
		var a := clampf(minf(age * 6.0, (life - age) * 3.0), 0.0, 1.0)
		var T: MTeam = m.teams[int(f["team"])] if int(f["team"]) >= 0 else null
		if kind == "flair":
			continue
		if kind == "special":
			_draw_special(f, age, a, fsz, bands)
			bands += 1
		elif kind == "gcount":
			# Golden Combi: đếm đường ban bật "×3 / ×4 / ×5" nảy lên trên đầu người nhận
			var gp: MPlayer = f["p"]
			var gpos := w2s(gp.prev.lerp(gp.pos, alpha)) + Vector2(0, -sc * 3.2 - age * 18.0)
			var gs := int(fsz * 2.9 * (1.0 + 0.45 * (1.0 - minf(1.0, age * 7.0))))
			var gt := String(f["text"])
			var gw := font.get_string_size(gt, HORIZONTAL_ALIGNMENT_LEFT, -1, gs).x
			var gc := Specials.color_of("goldenCombi").lightened(0.3)
			draw_string_outline(font, gpos - Vector2(gw * 0.5, 0), gt, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, 8, Color(0.25, 0.12, 0.0, 0.9 * a))
			draw_string(font, gpos - Vector2(gw * 0.5, 0), gt, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Color(gc.r, gc.g, gc.b, a))
		elif kind == "banner":
			var txt := String(f["text"])
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fsz * 1.5)).x + 40.0
			var rect := Rect2(Vector2(size.x * 0.5 - w * 0.5, banner_y), Vector2(w, fsz * 2.2))
			var bg := T.c1 if T != null else Color(0.1, 0.1, 0.1)
			bg = bg.darkened(0.25)
			bg.a = 0.88 * a
			draw_rect(rect, bg)
			draw_rect(rect, Color(1, 1, 1, 0.7 * a), false, 2.0)
			var tc := Color.WHITE
			tc.a = a
			draw_string(font, rect.position + Vector2(20, fsz * 1.55), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fsz * 1.5), tc)
			banner_y += fsz * 2.5
		elif kind == "tactic":
			# HLV đổi chiến thuật: thẻ màu đội trượt vào ở góc trên, phía phần sân nhà của đội đó
			var tt := String(f["text"])
			var tsz := int(fsz * 1.05)
			var tw := font.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x + 30.0
			var th := tsz * 1.9
			var slide := (1.0 - minf(1.0, age * 5.0)) * 50.0
			var on_left := T == null or T.dir == 1
			var tx := origin.x + 10.0 - slide if on_left else origin.x + Cfg.L * sc - tw - 10.0 + slide
			var trc := Rect2(Vector2(tx, origin.y + 10.0), Vector2(tw, th))
			var tbg := (T.c1 if T != null else Color(0.1, 0.1, 0.1)).darkened(0.35)
			tbg.a = 0.9 * a
			draw_rect(trc, tbg)
			draw_rect(Rect2(trc.position, Vector2(5.0, th)), Color(1, 0.85, 0.3, a))
			draw_rect(trc, Color(1, 1, 1, 0.6 * a), false, 1.5)
			draw_string(font, trc.position + Vector2(15, th * 0.68), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, Color(1, 1, 1, a))
		elif kind == "whistle":
			# Còi trọng tài: vòng tròn nở ra quanh bóng + nốt nhạc
			var wp := w2s(f["pos"])
			draw_arc(wp, sc * (1.2 + age * 5.0), 0, TAU, 32, Color(1, 1, 1, 0.8 * a), 2.5)
			draw_string(font, wp + Vector2(-10, -sc * 2.6), "♪", HORIZONTAL_ALIGNMENT_CENTER, 20, int(fsz * 1.4), Color(1, 1, 1, a))
		elif kind == "call":
			# Lời hô "Mine!" / "Keeper's!" — bong bóng nhỏ trên đầu, chỉ ở lớp phân tích
			if not show_tactics:
				continue
			var pc: MPlayer = f["p"]
			var ppos := w2s(pc.prev.lerp(pc.pos, alpha)) + Vector2(0, -sc * 2.3)
			var ct := String(f["text"])
			var cw := font.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fsz * 0.8)).x + 12.0
			var cr := Rect2(ppos - Vector2(cw * 0.5, fsz * 1.2), Vector2(cw, fsz * 1.1))
			draw_rect(cr, Color(1, 1, 1, 0.92 * a))
			draw_colored_polygon(PackedVector2Array([ppos + Vector2(-4, -fsz * 0.1), ppos + Vector2(4, -fsz * 0.1), ppos + Vector2(0, 5)]), Color(1, 1, 1, 0.92 * a))
			draw_string(font, cr.position + Vector2(6, fsz * 0.82), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fsz * 0.8), Color(0.08, 0.08, 0.1, a))
		elif kind == "trait":
			var p: MPlayer = f["p"]
			var pos := w2s(p.pos) + Vector2(0, -sc * 2.6 - age * 14.0)
			# Xếp chồng huy hiệu gần nhau, không đè lên nhau
			for bpos in badges:
				if (bpos as Vector2).distance_to(pos) < fsz * 1.3:
					pos.y = (bpos as Vector2).y - fsz * 1.45
			badges.append(pos)
			var txt2 := "★ " + String(f["text"])
			var w2 := font.get_string_size(txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fsz * 0.9)).x + 14.0
			var rr := Rect2(pos - Vector2(w2 * 0.5, fsz * 0.9), Vector2(w2, fsz * 1.3))
			draw_rect(rr, Color(0.12, 0.05, 0.3, 0.85 * a))
			draw_rect(rr, Color(0.75, 0.55, 1.0, a), false, 1.5)
			draw_string(font, rr.position + Vector2(7, fsz * 0.95), txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fsz * 0.9), Color(1, 0.95, 1, a))
		else:
			var pos3 := w2s(f["pos"]) + Vector2(0, -sc * 3.6 - age * 10.0)
			var c := Color(1, 1, 0.6, a)
			draw_string(font, pos3 - Vector2(60, 0), String(f["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, int(fsz * 1.1), c)

## Tuyệt chiêu: chớp sáng khung hình đầu, vòng sáng + gai toả quanh người tung chiêu (+ vệt nối người cùng cặp),
## băng chữ chéo trượt vào ở 1/5 trên sân (tên chiêu cỡ lớn viền đen + tên cầu thủ), vệt tốc độ chạy ngang băng.
func _draw_special(f: Dictionary, age: float, a: float, fsz: int, idx: int) -> void:
	var col := Specials.color_of(String(f.get("sid", "")))
	var sp_p: MPlayer = f["p"]
	var pp := w2s(sp_p.prev.lerp(sp_p.pos, alpha))
	if sp_p.air_t > 0.0 and sp_p.air_max > 0.0:
		pp -= Vector2(0, sp_p.air_h * sin(PI * clampf(1.0 - sp_p.air_t / sp_p.air_max, 0.0, 1.0)) * sc * 0.55)
	if age < 0.12:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.28 * (1.0 - age / 0.12)))
	var fade := clampf(1.0 - age / 1.6, 0.0, 1.0)
	for k in 3:
		var kk := fmod(age * 1.6 + float(k) / 3.0, 1.0)
		draw_arc(pp, sc * (1.2 + kk * 4.5), 0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - kk) * 0.85 * fade), 3.0)
	for k in 14:
		var ang := float(k) / 14.0 * TAU + age * 2.0
		var l1 := sc * (1.7 + 0.4 * sin(_t * 20.0 + float(k)))
		var l2 := l1 + sc * (1.0 + age * 2.5)
		draw_line(pp + Vector2.RIGHT.rotated(ang) * l1, pp + Vector2.RIGHT.rotated(ang) * l2, Color(col.r, col.g, col.b, 0.7 * fade), 2.0)
	var mate = f.get("mate")
	if mate != null and is_instance_valid(mate):
		var mq: MPlayer = mate
		var mp := w2s(mq.prev.lerp(mq.pos, alpha))
		draw_line(pp, mp, Color(col.r, col.g, col.b, 0.3 * fade), 9.0)
		draw_line(pp, mp, Color(1, 1, 1, 0.85 * fade), 2.5)
		draw_arc(mp, sc * 1.6, 0, TAU, 28, Color(col.r, col.g, col.b, 0.8 * fade), 3.0)
	# Băng chữ chéo NỬA MÀN HÌNH phía phần sân nhà của đội tung chiêu (như thẻ đổi chiến thuật): trượt vào từ mép ngoài,
	# đầu trong vát chéo; nền chuyển màu (mép ngoài đậm → đầu trong màu chiêu), vạch màu đội ở mép ngoài
	var T: MTeam = m.teams[int(f.get("team", sp_p.team))]
	var on_left := T.dir == 1
	var half := size.x * 0.5
	var bh := fsz * 5.0
	var by := origin.y + Cfg.W * sc * 0.1 + float(idx) * (bh + 10.0)
	var slide := 1.0 - minf(1.0, age * 5.0)
	slide = slide * slide
	var off := slide * (half + 160.0) * (-1.0 if on_left else 1.0)
	var skew := bh * 0.42
	var outer := (-20.0 if on_left else size.x + 20.0) + off
	var inner := (half - 10.0 if on_left else half + 10.0) + off
	var sg := 1.0 if on_left else -1.0
	var poly := PackedVector2Array([Vector2(outer, by), Vector2(inner + sg * skew, by), Vector2(inner - sg * skew, by + bh), Vector2(outer, by + bh)])
	var c_out := col.darkened(0.78)
	c_out.a = 0.9 * a
	var c_in := col.darkened(0.35)
	c_in.a = 0.82 * a
	draw_polygon(poly, PackedColorArray([c_out, c_in, c_in, c_out]))
	draw_line(poly[0], poly[1], Color(col.r, col.g, col.b, a), 4.0)
	draw_line(poly[3], poly[2], Color(col.r, col.g, col.b, a), 4.0)
	draw_line(poly[1], poly[2], Color(1, 1, 1, 0.9 * a), 3.0)
	# Vạch màu đội ở mép ngoài
	var sx := 0.0 + off if on_left else size.x - 12.0 + off
	draw_rect(Rect2(Vector2(sx, by), Vector2(12.0, bh)), Color(T.c1.r, T.c1.g, T.c1.b, a))
	# Vệt tốc độ chạy trong băng (hướng từ mép ngoài vào trong)
	var bx0 := minf(outer, inner)
	var bw := absf(inner - outer)
	for k in 8:
		var yy := by + bh * (0.12 + 0.76 * fmod(float(k) * 0.37, 1.0))
		var ph := fmod(_t * 900.0 + float(k) * 211.0, bw + 200.0) - 100.0
		var xx := bx0 + (ph if on_left else bw - ph)
		draw_line(Vector2(xx, yy), Vector2(xx - sg * 110.0, yy), Color(1, 1, 1, 0.14 * a), 2.0)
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
	draw_string_outline(font, Vector2(tx, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, 12, Color(0, 0, 0, 0.9 * a))
	draw_string(font, Vector2(tx, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Color(light.r, light.g, light.b, a))
	var sub := String(f.get("sub", ""))
	var ss := int(fsz * 1.45)
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x
	var sxp := cx - sw * 0.5
	draw_string_outline(font, Vector2(sxp, by + bh * 0.86), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, 6, Color(0, 0, 0, 0.85 * a))
	draw_string(font, Vector2(sxp, by + bh * 0.86), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, Color(1, 1, 1, a))
