class_name PitchView
extends Control

## Vẽ sân 2D nhìn từ trên + cầu thủ + bóng + lớp phân tích chiến thuật. Chỉ ĐỌC Match.

var m: Match = null
var alpha := 1.0                 # nội suy giữa tick trước và tick hiện tại
var show_tactics := true         # vạch hàng thủ, khối đội hình, nhãn hành vi
var show_names := true
var highlight_mode := false     # Zoom/cận cảnh chỉ dành cho highlight, không dùng trong trận chính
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
const BL_IMPACTS := [
	"blKaiserImpact", "blKaiserMagnus", "blBigBangDrive", "blDragonDrive", "blTwoGunVolley", "blHeroCannon",
	"bl_kaiser", "bl_magnus", "bl_bigbang", "bl_dragon", "bl_twogun", "bl_hero",
]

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
	if is_instance_valid(m) and not m.disposed and is_instance_valid(m.ball):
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
	if b.special != "" and Specials.TRAIL.has(b.special) and (Cfg.BL_FX or not b.special.begins_with("bl_")):
		_trail_col = Specials.TRAIL[b.special]

func w2s(p: Vector2) -> Vector2:
	return origin + p * sc

func s2w(p: Vector2) -> Vector2:
	return (p - origin) / sc

func _draw() -> void:
	# Rung màn hình khi vừa tung Tiger Shot / Skylab hoặc va chạm khung thành / bàn Signature
	var shake := Vector2.ZERO
	if m != null and not m.disposed:
		for f: Dictionary in m.fx:
			var kind := String(f["kind"])
			var age := float(f["age"])
			if m.has_bluelock and Cfg.BL_FX and kind == "special" and age < 0.32 and BL_IMPACTS.has(f.get("sid", "")):
				var decay := 1.0 - age / 0.32
				shake = Vector2(sin(_t * 85.0), cos(_t * 69.0)) * 3.4 * decay * decay
				break
			if highlight_mode and kind == "special" and ["tigerShot", "fireShot", "levinShot", "dragonCannon", "fullMetalPhantom", "skylabHurricane", "sepakTakraw"].has(String(f.get("sid", ""))) and age < 0.6:
				shake = Vector2(sin(_t * 91.0), cos(_t * 77.0)) * 7.0 * (1.0 - age / 0.6)
				break
			elif ((kind == "net_ripple" and bool(f.get("sig", false))) or kind == "post_hit") and age < 0.28:
				shake = Vector2(sin(_t * 83.0), cos(_t * 71.0)) * 2.8 * (1.0 - age / 0.28)
	origin += shake
	_draw_pitch()
	if is_instance_valid(m) and not m.disposed and is_instance_valid(m.ball):
		if show_tactics:
			_draw_tactics()
		var bl := m.has_bluelock and Cfg.BL_FX
		if bl:
			EgoView.draw_metavision(self)
		_draw_players()
		if bl:
			_draw_fx() # Giữ bóng ở trên tia liên kết, radar và hiệu ứng va chạm.
		_draw_ball()
		if not bl:
			_draw_fx()
		_draw_var()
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
		# Khung thành + lưới rung khi bóng vào lưới
		_draw_goal_net(side, gx, lw)
	# Cờ góc
	for cp in [Vector2(0, 0), Vector2(Cfg.L, 0), Vector2(0, Cfg.W), Vector2(Cfg.L, Cfg.W)]:
		draw_arc(w2s(cp), 1.0 * sc, 0, TAU, 12, LINE, lw)
	# Khu kỹ thuật (hai bên đường biên dưới vạch giữa sân)
	for ti in 2:
		var tx := 42.0 if ti == 0 else 54.5
		draw_rect(Rect2(w2s(Vector2(tx, Cfg.W + 0.55)), Vector2(8.5, 1.65) * sc), Color(1, 1, 1, 0.36), false, maxf(1.0, lw * 0.7))
		if m != null and ti < m.teams.size():
			var bench_col: Color = (m.teams[ti] as MTeam).c1
			bench_col.a = 0.55
			draw_rect(Rect2(w2s(Vector2(tx + 0.5, Cfg.W + 1.75)), Vector2(7.5, 0.45) * sc), bench_col)
	draw_line(w2s(Vector2(Cfg.L * 0.5, Cfg.W + 0.4)), w2s(Vector2(Cfg.L * 0.5, Cfg.W + 1.8)), Color(1, 1, 1, 0.45), maxf(1.0, lw * 0.7))

func _draw_goal_net(side: int, gx: float, lw: float) -> void:
	var s_out := -1.0 if side == 0 else 1.0
	var bx := gx + s_out * 2.0
	var y0 := Cfg.CY - Cfg.GOAL_HALF
	var y1 := Cfg.CY + Cfg.GOAL_HALF
	var ripple := {}
	if m != null and not m.disposed:
		for f: Dictionary in m.fx:
			if String(f["kind"]) == "net_ripple" and int(f.get("side", -1)) == side:
				ripple = f
				break
	var bulge := 0.0
	var hit_y := Cfg.CY
	var r_age := 0.0
	var r_sig := false
	if not ripple.is_empty():
		r_age = float(ripple["age"])
		hit_y = float(ripple.get("y", Cfg.CY))
		r_sig = bool(ripple.get("sig", false))
		var spd := (ripple.get("vel", Vector2.ZERO) as Vector2).length()
		var amp := clampf(spd / 28.0, 0.45, 1.35) * (1.25 if r_sig else 0.85)
		bulge = amp * exp(-r_age * 3.5) * (0.55 + 0.45 * sin(r_age * 28.0))
	var segs := 6
	var back_pts := PackedVector2Array()
	for i in segs + 1:
		var yy := lerpf(y0, y1, float(i) / float(segs))
		var w := exp(-pow((yy - hit_y) / 1.8, 2.0))
		back_pts.append(w2s(Vector2(bx + s_out * bulge * w, yy)))
	var poly := PackedVector2Array([w2s(Vector2(gx, y0))])
	poly.append_array(back_pts)
	poly.append(w2s(Vector2(gx, y1)))
	draw_colored_polygon(poly, Color(1, 1, 1, 0.22 if bulge > 0.05 else 0.16))
	# Mắt lưới dọc/ngang
	for i in range(1, segs):
		var yy := lerpf(y0, y1, float(i) / float(segs))
		draw_line(w2s(Vector2(gx, yy)), back_pts[i], Color(1, 1, 1, 0.25), 1.0)
	for j in [0.33, 0.67]:
		var prev_p := Vector2.INF
		for i in segs + 1:
			var yy := lerpf(y0, y1, float(i) / float(segs))
			var pt := w2s(Vector2(gx, yy)).lerp(back_pts[i], j)
			if prev_p != Vector2.INF:
				draw_line(prev_p, pt, Color(1, 1, 1, 0.22), 1.0)
			prev_p = pt
	draw_line(w2s(Vector2(gx, y0)), back_pts[0], Color(1, 1, 1, 0.9), lw)
	draw_line(w2s(Vector2(gx, y1)), back_pts[-1], Color(1, 1, 1, 0.9), lw)
	draw_polyline(back_pts, Color(1, 1, 1, 0.9), lw)
	draw_line(w2s(Vector2(gx, y0)), w2s(Vector2(gx, y1)), Color(1, 1, 1, 0.95), lw)
	if not ripple.is_empty() and r_age < 0.45:
		var fa := 1.0 - r_age / 0.45
		draw_arc(w2s(Vector2(gx + s_out * 0.6, hit_y)), sc * (0.6 + r_age * 3.5), 0, TAU, 24, Color(1.0, 0.95, 0.7, 0.75 * fa), 2.0)

# ─── Lớp chiến thuật ──────────────────────────────────────────────────────────

func _draw_tactics() -> void:
	PitchOverlays.draw_tactics(self)

func _dashed(a: Vector2, b: Vector2, col: Color, w: float, dash: float) -> void:
	PitchOverlays.dashed(self, a, b, col, w, dash)

# ─── Cầu thủ ──────────────────────────────────────────────────────────────────

func _team_col(T: MTeam) -> Color:
	return T.c1

func _draw_players() -> void:
	var r := maxf(7.0, 1.12 * sc)
	var fs := int(maxf(11.0, r * 1.0))
	# Vẽ toàn bộ aura trước thân người để không phủ số áo khi tranh chấp.
	if m.has_bluelock and Cfg.BL_FX:
		for p: MPlayer in m.on:
			if is_instance_valid(p) and p.ego_active:
				var pos := w2s(p.prev.lerp(p.pos, alpha))
				EgoView.draw_player_aura(self, p, pos, r)
	for ex: Dictionary in m.sub_exits:
		var pe: MPlayer = ex["p"]
		var Te: MTeam = m.teams[pe.team]
		var epos := w2s((ex["prev"] as Vector2).lerp(ex["pos"] as Vector2, alpha))
		var fade := clampf(1.0 - float(ex["fade"]) / 0.65, 0.0, 1.0)
		var ebody := Te.c1
		var erim := Te.c2
		if pe.is_gk:
			ebody = Color("#f2c94c") if pe.team == 0 else Color("#56ccf2")
			erim = Color(0.1, 0.1, 0.1)
		ebody.a = 0.80 * fade
		erim.a = 0.85 * fade
		var eface: Vector2 = ex["face"]
		draw_circle(epos + Vector2(1.5, 2.0), r, Color(0, 0, 0, 0.24 * fade))
		draw_line(epos, epos + eface * r * 1.4, Color(1, 1, 1, 0.45 * fade), maxf(1.4, r * 0.16))
		draw_circle(epos, r, ebody)
		draw_arc(epos, r, 0, TAU, 20, erim, maxf(1.5, r * 0.2))
		var etc := Color.BLACK if ebody.get_luminance() > 0.55 else Color.WHITE
		etc.a = 0.9 * fade
		draw_string(font, epos + Vector2(-r, fs * 0.36), str(pe.num), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, etc)
		if show_names:
			draw_string(font, epos + Vector2(-60, r + fs * 0.95), pe.short, HORIZONTAL_ALIGNMENT_CENTER, 120, int(fs * 0.82), Color(1, 1, 1, 0.78 * fade))
		draw_string(font, epos + Vector2(-50, -r - 6), "▼ RA", HORIZONTAL_ALIGNMENT_CENTER, 100, int(fs * 0.82), Color(1.0, 0.46, 0.40, 0.95 * fade))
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
		var gk_v: Dictionary = _gk_vis(p) if p.is_gk else {}
		var gk_air := float(gk_v.get("gk_air", 0.0))
		pos -= Vector2(0, float(flair_pose["air"]) * sc * 0.75 + gk_air * sc * 0.65)
		pos += (flair_pose["lean"] as Vector2) * sc
		var body := T.c1
		var rim := T.c2
		if p.is_gk:
			body = Color("#f2c94c") if p.team == 0 else Color("#56ccf2")
			rim = Color(0.1, 0.1, 0.1)
		var spd := p.vel.length()
		var dive_active := bool(gk_v.get("dive", false))
		var dd: Vector2 = gk_v.get("dd", p.face)
		var dive_el := float(gk_v.get("dive_el", 0.0))
		var dive_land := float(gk_v.get("land", 0.0))
		var jump_air := float(gk_v.get("jump_air", 0.0))
		var rush_kind := String(gk_v.get("rush", ""))
		# Vệt bứt tốc
		if spd > p.vmax * 0.82 and m.phase == Match.PLAY and not dive_active:
			var dv := p.vel / spd
			var ln := r * 1.6 * (spd / p.vmax)
			for off in [-0.45, 0.45]:
				var o := dv.orthogonal() * r * float(off)
				draw_line(pos - dv * r * 1.1 + o, pos - dv * (r * 1.1 + ln) + o, Color(1, 1, 1, 0.35), maxf(1.2, r * 0.14))
		# Bóng đổ (TM bay người dùng bóng bầu dục tách khỏi thân theo gk_air để rõ độ cao bật nhảy)
		if p.is_gk and dive_active:
			var sh_off := Vector2(1.5, 2.2) + Vector2(0, gk_air * sc * 0.15)
			draw_set_transform(gpos + sh_off, dd.angle(), Vector2(1.55, 0.62))
			draw_circle(Vector2.ZERO, r, Color(0, 0, 0, clampf(0.30 - gk_air * 0.04, 0.14, 0.34)))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_circle(gpos + Vector2(1.5, 2.0), r * (1.0 + (air + gk_air) * 0.08), Color(0, 0, 0, clampf(0.28 + air * 0.03 - gk_air * 0.03, 0.14, 0.36)))
		# Hướng mặt
		if not dive_active:
			draw_line(pos, pos + p.face * r * 1.55, Color(1, 1, 1, 0.55), maxf(1.5, r * 0.18))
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
			elif p.ground_kind == "ankle":
				# Bị lừa mất trụ: hai vệt cày cỏ + dấu trượt
				for sgn in [-0.35, 0.35]:
					var off := gd.orthogonal() * r * float(sgn)
					draw_line(pos - gd * r * 0.6 + off, pos - gd * r * 3.0 + off, Color(0.76, 0.65, 0.44, 0.65), maxf(1.6, r * 0.28))
				draw_string(font, pos + Vector2(-r, -r * 1.15), "!", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(fs * 1.05), Color("#ffd166"))
			elif p.ground_kind == "drafter":
				# Cầu thủ nằm ngang sau hàng rào chắn gầm
				draw_circle(pos + gd * r * 1.15, r * 0.35, Color(0.95, 0.95, 0.95, 0.85))
		elif p.is_gk and dive_active:
			# Thủ môn bay người & tiếp đất: cố định theo hướng bay dd, vệt bay phía sau, găng vươn dài
			if dive_el < 0.48:
				for k in 3:
					var t_off := dd.orthogonal() * r * (float(k) - 1.0) * 0.48
					var t_len := r * (2.6 - absf(float(k) - 1.0) * 0.55)
					draw_line(pos - dd * r * 0.8 + t_off, pos - dd * t_len + t_off, Color(body.r, body.g, body.b, 0.38), maxf(1.6, r * 0.22))
					draw_line(pos - dd * r * 0.7 + t_off, pos - dd * (t_len * 0.8) + t_off, Color(1, 1, 1, 0.42), maxf(1.2, r * 0.14))
				var sc_air := Vector2(1.78, 0.68) * (1.0 + gk_air * 0.06)
				draw_set_transform(pos, dd.angle(), sc_air)
				draw_circle(Vector2.ZERO, r, body)
				draw_arc(Vector2.ZERO, r, 0, TAU, 20, rim, maxf(1.5, r * 0.2))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				for sgn in [-1.0, 1.0]:
					var g_pt := pos + dd * r * 1.95 + dd.orthogonal() * r * 0.42 * float(sgn)
					draw_circle(g_pt, r * 0.36, rim)
					draw_circle(g_pt, r * 0.27, Color(0.98, 0.98, 0.98))
			else:
				draw_line(pos - dd * r * 0.7, pos - dd * r * 2.5, Color(0.76, 0.68, 0.48, 0.45 * dive_land), maxf(2.0, r * 0.45))
				var sx := lerpf(1.12, 1.65, dive_land)
				var sy := lerpf(0.92, 0.72, dive_land)
				draw_set_transform(pos, dd.angle(), Vector2(sx, sy))
				draw_circle(Vector2.ZERO, r, body.darkened(0.06 * dive_land))
				draw_arc(Vector2.ZERO, r, 0, TAU, 20, rim, maxf(1.5, r * 0.2))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				for sgn in [-1.0, 1.0]:
					var g_ret := pos + dd * r * lerpf(0.75, 1.55, dive_land) + dd.orthogonal() * r * lerpf(0.65, 0.44, dive_land) * float(sgn)
					draw_circle(g_ret, r * 0.32, Color(0.95, 0.95, 0.95, 0.95))
		else:
			if p.is_gk:
				if rush_kind == "rush" or rush_kind == "claim":
					var rcol := Color(1.0, 0.72, 0.22, 0.34) if rush_kind == "rush" else Color(0.32, 0.92, 1.0, 0.34)
					var fa := p.face.angle()
					var fan := PackedVector2Array([pos])
					for si in 9:
						var aa := lerpf(fa - 0.62, fa + 0.62, float(si) / 8.0)
						fan.append(pos + Vector2.RIGHT.rotated(aa) * r * 2.5)
					draw_colored_polygon(fan, Color(rcol.r, rcol.g, rcol.b, 0.16))
					draw_arc(pos, r * 2.5, fa - 0.62, fa + 0.62, 14, rcol, 1.8)
					if show_tactics and p.pos.distance_to(p.target) > 1.8:
						_arrow(pos, w2s(p.target), Color(rcol.r, rcol.g, rcol.b, 0.78))
				elif rush_kind == "shuffle" and spd > 0.1:
					var sv := p.vel / spd
					for sgn in [-0.45, 0.45]:
						var so := sv.orthogonal() * r * float(sgn)
						draw_line(pos - sv * r * 1.0 + so, pos - sv * r * 2.0 + so, Color(1, 1, 1, 0.28), maxf(1.2, r * 0.14))
			if not p.flair.is_empty():
				var turn := float(flair_pose["turn"])
				draw_set_transform(pos, p.face.angle() + turn, Vector2(1.12, 0.88))
				draw_circle(Vector2.ZERO, r, body)
				draw_arc(Vector2.ZERO, r, 0, TAU, 20, rim, maxf(1.5, r * 0.2))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			elif Cfg.PHYSICAL_DUEL and not p.is_gk and p.jostle_role == "barge" and p.jostle_with != null:
				var bang := (p.jostle_with.pos - p.pos).angle()
				draw_set_transform(pos, bang, Vector2(1.10, 0.90))
				draw_circle(Vector2.ZERO, r, body)
				draw_arc(Vector2.ZERO, r, 0, TAU, 20, rim, maxf(1.5, r * 0.2))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			elif Cfg.PHYSICAL_DUEL and not p.is_gk and p.jostle_role == "shield" and p.arm_strength > 0.15:
				draw_set_transform(pos, p.face.angle(), Vector2(0.92, 1.10))
				draw_circle(Vector2.ZERO, r, body)
				draw_arc(Vector2.ZERO, r, 0, TAU, 20, rim, maxf(1.5, r * 0.2))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_circle(pos, r, body)
				draw_arc(pos, r, 0, TAU, 20, rim, maxf(1.5, r * 0.2))
			if Cfg.PHYSICAL_DUEL and not p.is_gk and (p.jostle_role == "fend" or p.jostle_role == "shield") and p.arm_strength > 0.15 and p.arm_dir.length_squared() > 0.01:
				var adir := p.arm_dir.normalized()
				var side := adir.orthogonal()
				var sh_pos := pos + adir * r * 0.55 + side * r * 0.42
				var ext := lerpf(1.08, 1.72, p.arm_strength)
				var hand_pos := pos + adir * r * ext
				draw_line(sh_pos, hand_pos, rim, maxf(3.2, r * 0.46))
				draw_line(sh_pos, hand_pos, body.lightened(0.08), maxf(2.0, r * 0.30))
				draw_circle(hand_pos, r * 0.28, rim)
				draw_circle(hand_pos, r * 0.21, Color("#f0c6a0"))
				if p.jostle_with != null:
					draw_arc(hand_pos, r * 0.48, adir.angle() - 0.85, adir.angle() + 0.85, 8, Color(1.0, 0.92, 0.55, 0.45 + 0.4 * p.arm_strength), 1.6)
			if Cfg.PHYSICAL_DUEL and not p.is_gk and p.jostle_role == "barge" and p.jostle_with != null and p.pos.distance_to(p.jostle_with.pos) < 1.85:
				var opp_pos := w2s(p.jostle_with.prev.lerp(p.jostle_with.pos, alpha))
				var mid_s := (pos + opp_pos) * 0.5
				var bang2 := (opp_pos - pos).angle()
				draw_arc(mid_s, r * 0.55, bang2 - 1.1, bang2 + 1.1, 8, Color(1.0, 0.62, 0.24, 0.72), maxf(1.5, r * 0.22))
			if p.is_gk:
				for sgn in [-1.0, 1.0]:
					var gp := pos + p.face * r * 0.68 + p.face.orthogonal() * r * 0.72 * float(sgn)
					var gr := r * 0.27
					if rush_kind == "rush" or rush_kind == "claim":
						gp = pos + p.face * r * 0.52 + p.face.orthogonal() * r * 1.08 * float(sgn)
						gr = r * 0.31
					elif jump_air > 0.08:
						gp = pos + p.face * r * 0.55 - Vector2(0, r * 0.55) + p.face.orthogonal() * r * 0.52 * float(sgn)
						gr = r * 0.31
					draw_circle(gp, gr + 0.8, rim)
					draw_circle(gp, gr, Color(0.96, 0.96, 0.96))
		FlairView.feet(self, p, pos, r)
		if air > 0.0:
			# Skylab: vòng xoáy quanh người đang bay
			for k in 3:
				var a0 := _t * 9.0 + float(k) * 2.1
				draw_arc(pos, r * (1.45 + float(k) * 0.35), a0, a0 + 2.3, 14, Color(0.3, 0.9, 1.0, 0.75), 2.5)
		# Hiệu ứng thủ môn: đấm / đẩy = vòng toả + tia tác động; bắt dính = chớp sáng
		if p.is_gk and m.time - p.gk_anim_t < 0.6:
			var k := (m.time - p.gk_anim_t) / 0.6
			if p.gk_anim == "punch" or p.gk_anim == "parry":
				draw_arc(pos, r * (1.3 + k * 2.2), 0, TAU, 24, Color(1, 0.6, 0.3, 1.0 - k), 3.0)
				draw_arc(pos, r * (1.0 + k * 1.5), 0, TAU, 20, Color(1, 0.88, 0.55, (1.0 - k) * 0.7), 1.8)
				for ti in 6:
					var ta := float(ti) * TAU / 6.0 + 0.3
					draw_line(pos + Vector2.RIGHT.rotated(ta) * r * (1.1 + k * 1.1), pos + Vector2.RIGHT.rotated(ta) * r * (1.5 + k * 2.4), Color(1, 0.78, 0.35, (1.0 - k) * 0.85), 1.6)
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
		if m.time < p.sub_enter_until:
			var sa := clampf((p.sub_enter_until - m.time) / 1.0, 0.0, 1.0)
			draw_arc(pos, r + maxf(3.0, r * 0.38), 0, TAU, 24, Color(0.32, 0.96, 0.56, 0.82 * sa), 2.2)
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
			if m.has_bluelock and Cfg.BL_FX and p.is_flow(m.time):
				draw_string_outline(font, pos + Vector2(-60, r + fs * 0.95), nm, HORIZONTAL_ALIGNMENT_CENTER, 120, int(fs * 0.82), 4, EgoView.INK)
				col = Color.WHITE
			draw_string(font, pos + Vector2(-60, r + fs * 0.95), nm, HORIZONTAL_ALIGNMENT_CENTER, 120, int(fs * 0.82), col)
		var raw_tg := _raw_tag(p)
		var tg := I18n.tag(raw_tg)
		var show_tg := raw_tg != "" and m.phase == Match.PLAY and (raw_tg == "Bứt tốc" or raw_tg == "Ôm bóng" or show_tactics)
		if show_tg:
			var tcol := Color(0.55, 1.0, 0.75, 0.98) if raw_tg == "Bứt tốc" else Color(1, 0.93, 0.6, 0.95)
			draw_string(font, pos + Vector2(-70, -r - 6), tg, HORIZONTAL_ALIGNMENT_CENTER, 140, int(fs * 0.8), tcol)
		if m.time < p.sub_enter_until:
			var sa2 := clampf((p.sub_enter_until - m.time) / 1.0, 0.0, 1.0)
			draw_string(font, pos + Vector2(-50, -r - (20.0 if show_tg else 6.0)), I18n.t("▲ VÀO", "▲ IN"), HORIZONTAL_ALIGNMENT_CENTER, 100, int(fs * 0.82), Color(0.42, 1.0, 0.64, 0.96 * sa2))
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

## Nhãn nội bộ trên đầu cầu thủ (rỗng = không hiện).
func _raw_tag(p: MPlayer) -> String:
	if p == m.ball.owner:
		if p.carry_tag != "":
			return p.carry_tag
		if Cfg.PHYSICAL_DUEL and p.jostle_role == "fend" and p.arm_strength > 0.25:
			return "Tay cản"
		if Cfg.PHYSICAL_DUEL and p.jostle_role == "shield":
			return "Che bóng"
		return ""
	if Cfg.PHYSICAL_DUEL and p.jostle_role == "barge":
		return "Tì đè"
	if Cfg.PHYSICAL_DUEL and p.jostle_role == "clash":
		return "Tranh 50-50"
	if p.mode == MPlayer.RECEIVE and m.ball.owner == null and m.ball_pass_open and m.ball.intended == p:
		return "Bứt tốc" if p.vel.length() > p.vmax * 0.8 else "Đón bóng"
	if p.shape_tag != "" and _tag_visible(p):
		return p.shape_tag
	return ""

func _tag_visible(p: MPlayer) -> bool:
	# Chỉ hiện nhãn đáng chú ý (tránh rối)
	return p.mode == MPlayer.RUN or p.mode == MPlayer.PRESS or p.late_t > 0.0 or ["Chốt phản công", "Kèm người", "Làm tường", "Số 9 ảo", "Lùi nhận bóng", "Dâng biên", "Băng cột xa", "Neo", "Lùi phát động", "Trung vệ dâng", "Cắt vào", "Tiki-taka", "Chờ tạt", "Ra đón bóng", "Lao ra", "Xoay vị trí", "Cắn câu", "Bọc lót", "Theo người chạy", "Lùi về", "Kéo về nhận", "Chạy chéo vào khe", "Nhường biên", "Bó vào trong",
		"Cột gần", "Cột xa", "Giữa vòng cấm", "Mép vòng cấm", "Sau cột xa", "Hỗ trợ trong", "Bó vào giữa", "Ép thủ môn", "Che vạch vôi", "Skylab", "Golden Combi", "Che đường chuyền", "Dâng lên", "Đỡ lưng", "Bọc lót giữa", "Góc chuyền", "Khép vào", "Tách rộng", "Mở biên", "Lùi nhận", "Mở góc chuyền", "Dâng bẫy", "Bước trễ!", "Twin Shot!", "Tì đè", "Tay cản", "Che bóng", "Tranh 50-50"].has(p.shape_tag)

func _arrow(a: Vector2, b: Vector2, col: Color) -> void:
	if a.distance_to(b) < 8.0:
		return
	draw_line(a, b, col, 2.0)
	var d := (b - a).normalized()
	draw_line(b, b - d.rotated(0.45) * 9.0, col, 2.0)
	draw_line(b, b - d.rotated(-0.45) * 9.0, col, 2.0)

## Suy ra tư thế hình ảnh thuần túy cho thủ môn từ trạng thái sẵn có của MPlayer/Match (chỉ ĐỌC, không RNG).
func _gk_vis(p: MPlayer) -> Dictionary:
	var spd := p.vel.length()
	var dive_el := m.time - p.dive_start if p.dive_start > 0.0 else -1.0
	var dive_active := p.dive_t > 0.0 or (p.dive_start > 0.0 and dive_el >= 0.0 and dive_el < 0.78)
	if not dive_active and p.gk_anim == "parry" and m.time - p.gk_anim_t >= 0.0 and m.time - p.gk_anim_t < 0.42:
		dive_active = true
		dive_el = m.time - p.gk_anim_t
	var dd := p.face
	if p.dive_dir.length() > 0.1:
		dd = p.dive_dir.normalized()
	elif spd > 0.5:
		dd = p.vel / spd
	elif m.ball.pos.distance_to(p.pos) > 0.2:
		dd = (m.ball.pos - p.pos).normalized()
	var dive_air := 0.0
	var dive_land := 0.0
	if dive_active:
		var el := clampf(dive_el, 0.0, 0.78)
		if el < 0.48:
			dive_air = sin(PI * clampf(el / 0.48, 0.0, 1.0)) * (1.55 if (m.ball.z > 1.1 or p.gk_anim == "parry") else 1.15)
		else:
			dive_land = clampf(1.0 - (el - 0.48) / 0.30, 0.0, 1.0)
	var jump_air := 0.0
	if ["claim", "punch"].has(p.gk_anim) and m.time - p.gk_anim_t >= 0.0 and m.time - p.gk_anim_t < 0.50:
		jump_air = sin(PI * clampf((m.time - p.gk_anim_t) / 0.50, 0.0, 1.0)) * 1.45
	var rush_kind := ""
	if not dive_active and m.phase == Match.PLAY:
		if p.shape_tag == "Lao ra" or (p.mode == MPlayer.CHASE and spd > 2.2):
			rush_kind = "rush"
		elif p.shape_tag == "Ra đón bóng":
			rush_kind = "claim"
		elif spd > 1.8 and absf((p.vel / spd).dot(p.face.orthogonal())) > 0.55:
			rush_kind = "shuffle"
	return {"dive": dive_active, "dive_el": maxf(0.0, dive_el), "dd": dd, "land": dive_land, "gk_air": maxf(dive_air, jump_air), "jump_air": jump_air, "rush": rush_kind}

# ─── Bóng ─────────────────────────────────────────────────────────────────────

func _draw_ball() -> void:
	var b := m.ball
	var pos := b.prev_pos.lerp(b.pos, alpha)
	var z := lerpf(b.prev_z, b.z, alpha)
	var p := w2s(pos)
	var r := maxf(3.5, 0.42 * sc) * (1.0 + z * (0.20 if b.flair_tag != "" else 0.12))
	# Vệt bóng (thấy rõ đường cong của bóng xoáy) — lịch sử vị trí ghi trong engine
	var hist := b.hist
	var spc := b.special
	if not Cfg.BL_FX and spc.begins_with("bl_"):
		spc = ""
	var custom_trail := m.has_bluelock and spc.begins_with("bl_") and EgoView.draw_bl_ball_trail(self, b, hist, r)
	var n := 0 if custom_trail else hist.size()
	var wk := 2.6 if spc == "tiger" else (2.4 if spc == "twin" else (1.8 if spc != "" else 1.0))
	var apex_i := -1
	var apex_z := 0.35
	for ai in n:
		var hz := (hist[ai] as Vector3).z
		if hz > apex_z:
			apex_z = hz
			apex_i = ai
	for i in range(1, n):
		var a3: Vector3 = hist[i - 1]
		var b3: Vector3 = hist[i]
		var ga := w2s(Vector2(a3.x, a3.y))
		var gb := w2s(Vector2(b3.x, b3.y))
		var pa := ga - Vector2(0, FlairView.lift(self, a3.z))
		var pb := gb - Vector2(0, FlairView.lift(self, b3.z))
		var u_seg := float(i) / maxf(1.0, float(n))
		if (b.flair_tag != "" or spc != "") and b3.z > 0.22:
			var sa := 0.24 * u_seg
			draw_line(ga, gb, Color(0.05, 0.12, 0.08, sa * 1.35), maxf(2.0, r * 0.55), true)
			draw_line(ga, gb, Color(0.85, 0.96, 1.0, sa * 0.72), 1.0, true)
			if i % 3 == 0:
				draw_line(gb, pb, Color(1, 1, 1, sa * 0.88), 1.0, true)
		var c := FlairView.color_of(b.flair_tag) if b.flair_tag != "" else _trail_col
		c.a = 0.72 * pow(u_seg, 1.45)
		if b.flair_tag != "":
			var glow := c
			glow.a *= 0.24
			draw_line(pa, pb, glow, maxf(4.2, r * 2.1 * u_seg), true)
		if spc != "":
			var cg := c
			cg.a *= 0.35
			draw_line(pa, pb, cg, maxf(3.0, r * 1.7 * wk * u_seg))
			c.a = minf(1.0, c.a * 1.7)
		draw_line(pa, pb, c, maxf(1.5, r * 0.72 * wk * u_seg), true)
		if b.flair_tag == "knuckle":
			var seg_d := (pb - pa).normalized()
			if seg_d.length_squared() > 0.01:
				var kn_o1 := seg_d.orthogonal() * sin(float(i - 1) * 1.15 + _t * 10.0) * r * 0.52 * u_seg
				var kn_o2 := seg_d.orthogonal() * sin(float(i) * 1.15 + _t * 10.0) * r * 0.52 * u_seg
				draw_line(pa + kn_o1, pb + kn_o2, Color(0.95, 0.88, 1.0, c.a * 0.85), maxf(1.3, r * 0.32), true)
				if i % 2 == 0:
					var tick_n := seg_d.orthogonal() * (1.0 if (i / 2) % 2 == 0 else -1.0) * r * 0.92
					draw_line(pb, pb + tick_n, Color(c.r, c.g, c.b, c.a * 0.75), 1.35, true)
		elif b.flair_tag == "rising" and b3.z > a3.z + 0.015:
			draw_line(pa, pb, Color(1.0, 0.94, 0.72, c.a * 0.92), maxf(1.5, r * 0.45 * u_seg), true)
			if i % 4 == 0:
				draw_line(pb, pb + Vector2(0, -r * 0.75), Color(1.0, 0.85, 0.45, c.a * 0.7), 1.2, true)
		elif b.flair_tag == "dipping":
			if b3.z < a3.z - 0.015:
				draw_line(pa, pb, Color(0.85, 1.0, 0.92, c.a * 0.95), maxf(1.6, r * 0.48 * u_seg), true)
			if i == apex_i:
				draw_circle(pb, maxf(2.4, r * 0.42), Color(0.75, 1.0, 0.88, 0.85))
		elif b.flair_tag == "chip":
			if i % 2 == 0:
				draw_circle(pb, maxf(1.6, r * 0.28 * u_seg), Color(1.0, 0.95, 0.78, c.a * 0.95))
			if i == apex_i:
				draw_circle(pb, maxf(2.5, r * 0.42), Color(1.0, 0.92, 0.65, 0.88))
		elif (b.flair_tag == "finesse" or b.flair_tag == "trivela") and u_seg > 0.35:
			draw_line(pa, pb, Color(1.0, 0.96, 0.82, c.a * 0.65), maxf(1.2, r * 0.35 * u_seg), true)
		if spc == "tiger" and i % 2 == 0:
			# Lửa: đốm cam lập loè dọc vệt
			var fl := 0.5 + 0.5 * sin(_t * 40.0 + float(i) * 1.7)
			draw_circle(pb + Vector2(sin(_t * 33.0 + i), cos(_t * 29.0 + i)) * r * 0.6, r * (0.35 + 0.5 * u_seg), Color(1.0, 0.35 + 0.4 * fl, 0.05, 0.55 * u_seg))
		if spc == "twin":
			var seg_t := (pb - pa).normalized()
			if seg_t.length_squared() > 0.01:
				var nrm := seg_t.orthogonal()
				var ph_a := float(i - 1) * 0.72 + _t * 14.0
				var ph_b := float(i) * 0.72 + _t * 14.0
				var amp := r * 0.85 * (0.35 + 0.65 * u_seg)
				draw_line(pa + nrm * sin(ph_a) * amp, pb + nrm * sin(ph_b) * amp, Color(1.0, 0.43, 0.78, minf(1.0, c.a * 1.45)), maxf(1.8, r * 0.65))
				draw_line(pa - nrm * sin(ph_a) * amp, pb - nrm * sin(ph_b) * amp, Color(1.0, 0.86, 0.32, minf(1.0, c.a * 1.40)), maxf(1.8, r * 0.65))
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
	if spc != "" and b.owner == null:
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
	PitchOverlays.draw_setpiece_label(self, fsz)
	for f: Dictionary in m.fx:
		var kind := String(f["kind"])
		var age := float(f["age"])
		var life := float(f["life"])
		var a := clampf(minf(age * 6.0, (life - age) * 3.0), 0.0, 1.0)
		if m.has_bluelock and kind.begins_with("ego_"):
			var er := EgoView.draw_fx(self, f, age, a, fsz, bands)
			if bool(er["handled"]):
				bands += int(er["add_band"])
				continue
		var T: MTeam = m.teams[int(f["team"])] if int(f["team"]) >= 0 else null
		if kind == "flair" or kind == "net_ripple":
			continue
		if kind == "twin_impact":
			var u_tw := clampf(age / maxf(0.01, life), 0.0, 1.0)
			var tp := w2s(f["pos"])
			var p1: MPlayer = f.get("p")
			var p2: MPlayer = f.get("mate")
			if p1 != null:
				draw_line(w2s(p1.prev.lerp(p1.pos, alpha)), tp, Color(1.0, 0.43, 0.78, 0.92 * a), 4.0)
			if p2 != null:
				draw_line(w2s(p2.prev.lerp(p2.pos, alpha)), tp, Color(1.0, 0.86, 0.32, 0.92 * a), 4.0)
			draw_arc(tp, sc * (0.6 + u_tw * 2.8), 0, TAU, 28, Color(1.0, 0.43, 0.78, (1.0 - u_tw) * 0.95), 3.0)
			draw_arc(tp, sc * (0.4 + u_tw * 2.1), 0, TAU, 24, Color(1.0, 0.86, 0.32, (1.0 - u_tw) * 0.95), 2.4)
			continue
		if kind == "trap_var":
			var has_lag := bool(f.get("has_lag", false))
			var line_sx := w2s(Vector2(float(f.get("line_wx", 0.0)), Cfg.CY)).x
			var lag_sx := w2s(Vector2(float(f.get("lag_wx", 0.0)), Cfg.CY)).x
			var att_sx := w2s(Vector2(float(f.get("att_wx", 0.0)), Cfg.CY)).x
			var y0 := origin.y
			var y1 := origin.y + Cfg.W * sc
			var flash := a * (0.7 + 0.3 * sin(age * 16.0))
			if has_lag and absf(lag_sx - line_sx) > 2.0:
				var zx := minf(line_sx, lag_sx)
				var zw := absf(lag_sx - line_sx)
				draw_rect(Rect2(Vector2(zx, y0), Vector2(zw, y1 - y0)), Color(1.0, 0.32, 0.24, 0.14 * a))
				_dashed(Vector2(line_sx, y0), Vector2(line_sx, y1), Color(1.0, 0.88, 0.32, 0.55 * flash), 1.6, 8.0)
			var dcol := Color(1.0, 0.30, 0.25, 0.90 * flash) if has_lag else Color(0.22, 0.95, 0.55, 0.82 * flash)
			draw_line(Vector2(lag_sx, y0), Vector2(lag_sx, y1), dcol, 2.2)
			draw_line(Vector2(att_sx, y0), Vector2(att_sx, y1), Color(0.25, 0.96, 0.62, 0.85 * a), 1.8)
			var def_p: MPlayer = f.get("def_p")
			if def_p != null:
				var ds := w2s(def_p.prev.lerp(def_p.pos, alpha))
				draw_arc(ds, maxf(8.0, 1.25 * sc), 0, TAU, 24, dcol, 2.4)
			var att_p: MPlayer = f.get("att_p")
			var anch := w2s(att_p.prev.lerp(att_p.pos, alpha)) if att_p != null else w2s(f["pos"])
			if att_p != null:
				draw_arc(anch, maxf(8.0, 1.25 * sc), 0, TAU, 24, Color(0.25, 0.98, 0.65, 0.92 * a), 2.4)
			var vtxt := String(f["text"])
			var vsz := int(maxf(11.0, fsz * 0.95))
			var vw := font.get_string_size(vtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, vsz).x + 14.0
			var vpos := Vector2(clampf(anch.x, origin.x + vw * 0.5 + 4.0, origin.x + Cfg.L * sc - vw * 0.5 - 4.0), clampf(anch.y - sc * 2.8, y0 + vsz + 4.0, y1 - 8.0))
			var vrect := Rect2(vpos - Vector2(vw * 0.5, vsz * 0.9), Vector2(vw, vsz * 1.4))
			var vbg := Color(0.28, 0.06, 0.06, 0.90 * a) if has_lag else Color(0.05, 0.24, 0.14, 0.90 * a)
			var vbd := Color(1.0, 0.38, 0.28, 0.95 * a) if has_lag else Color(0.28, 0.96, 0.60, 0.95 * a)
			draw_rect(vrect, vbg)
			draw_rect(vrect, vbd, false, 1.6)
			draw_string(font, vrect.position + Vector2(7, vsz * 1.05), vtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, vsz, Color(1.0, 0.97, 0.92, a))
			continue
		if kind == "linkup":
			var pa: MPlayer = f["a"]
			var pb: MPlayer = f["b"]
			var sa := w2s(pa.prev.lerp(pa.pos, alpha))
			var sb := w2s(pb.prev.lerp(pb.pos, alpha))
			var lcol := Color(0.76, 0.44, 1.0, 0.78 * a)
			_dashed(sa, sb, lcol, 2.4, 8.0)
			var lr := maxf(7.0, 1.12 * sc) + 4.0
			draw_arc(sa, lr, 0, TAU, 24, lcol, 2.2)
			draw_arc(sb, lr, 0, TAU, 24, lcol, 2.2)
			var ltxt := "🔗 LINK-UP · " + String(f["text"])
			var lsz := int(maxf(11.0, fsz * 0.85))
			var lw := font.get_string_size(ltxt, HORIZONTAL_ALIGNMENT_LEFT, -1, lsz).x + 14.0
			var mid := (sa + sb) * 0.5 - Vector2(0, sc * 2.2)
			var lrect := Rect2(mid - Vector2(lw * 0.5, lsz * 0.9), Vector2(lw, lsz * 1.4))
			draw_rect(lrect, Color(0.14, 0.08, 0.24, 0.85 * a))
			draw_rect(lrect, Color(0.76, 0.44, 1.0, 0.85 * a), false, 1.5)
			draw_string(font, lrect.position + Vector2(7, lsz * 1.05), ltxt, HORIZONTAL_ALIGNMENT_LEFT, -1, lsz, Color(0.95, 0.86, 1.0, a))
			continue
		if kind == "post_hit":
			var hp := w2s(f["pos"])
			var u := age / maxf(0.01, life)
			draw_arc(hp, sc * (0.7 + u * 2.4), 0, TAU, 24, Color(1.0, 0.92, 0.6, (1.0 - u) * 0.9), 2.4)
			for k in 6:
				var ray := Vector2.RIGHT.rotated(float(k) * TAU / 6.0 + 0.25)
				draw_line(hp + ray * sc * (0.4 + u * 0.7), hp + ray * sc * (0.9 + u * 2.1), Color(1.0, 0.85, 0.4, (1.0 - u) * 0.85), 1.8)
			continue
		if kind == "special":
			if not Cfg.BL_FX and String(f.get("sid", "")).begins_with("bl"):
				continue
			_draw_special(f, age, a, fsz, bands)
			bands += 1
		elif kind == "gcount":
			# Golden Combi: đếm đường ban bật "×3 / ×4 / ×5" nảy lên trên đầu người nhận
			var gp: MPlayer = f["p"]
			var gpos := w2s(gp.prev.lerp(gp.pos, alpha)) + Vector2(0, -sc * 3.2 - age * 18.0)
			var gs := int(fsz * 2.9 * (1.0 + 0.45 * (1.0 - minf(1.0, age * 7.0))))
			var gt := String(f["text"])
			var gw := font.get_string_size(gt, HORIZONTAL_ALIGNMENT_LEFT, -1, gs).x
			var gc: Color = f.get("col", Specials.color_of("goldenCombi").lightened(0.3))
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

func _draw_var() -> void:
	PitchOverlays.draw_var(self)

func _draw_special(f: Dictionary, age: float, a: float, fsz: int, idx: int) -> void:
	PitchOverlays.draw_special(self, f, age, a, fsz, idx)
