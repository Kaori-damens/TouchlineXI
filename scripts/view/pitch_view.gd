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
var _trail_col := Color.WHITE
var _ball_phase := 0.0          # pha xoay hoa văn bóng
var _last_ball := Vector2.ZERO

const GRASS_A := Color("#2f7d3a")
const GRASS_B := Color("#2a7134")
const LINE := Color(1, 1, 1, 0.82)
const BL_IMPACTS := [
	"blKaiserImpact", "blKaiserMagnus", "blBigBangDrive", "blDragonDrive", "blTwoGunVolley", "blHeroCannon",
	"bl_kaiser", "bl_magnus", "bl_bigbang", "bl_dragon", "bl_twogun", "bl_hero",
]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	if dlen <= 6.0 and dlen > 0.0005 and b.flight_style != "knuckle":
		_ball_phase = fmod(_ball_phase + dlen / 0.7, 1.0)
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
	if not ripple.is_empty() and r_age < 0.75:
		PixelArt.fx(self, PixelArt.GOAL, w2s(Vector2(gx, hit_y)), sc * 9.0, r_age / 0.75)

# ─── Lớp chiến thuật ──────────────────────────────────────────────────────────

func _draw_tactics() -> void:
	PitchOverlays.draw_tactics(self)

func _dashed(a: Vector2, b: Vector2, col: Color, w: float, dash: float) -> void:
	PitchOverlays.dashed(self, a, b, col, w, dash)

# ─── Cầu thủ ──────────────────────────────────────────────────────────────────

func _team_col(T: MTeam) -> Color:
	return T.c1

func _draw_players() -> void:
	# Hiển thị đủ 26 pixel khi cửa sổ đạt 1600×900, tránh làm mất nét số áo.
	var scale_px := maxf(0.01, get_screen_transform().get_scale().x)
	var r := maxf(1.36 * sc, minf(13.0 / scale_px, 1.50 * sc))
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
		PixelArt.prop(self, PixelArt.SHADOW, epos + Vector2.DOWN * 2, r * 2.6, 0, Color(Color.WHITE, fade))
		PixelArt.cap(self, pe, Te, epos, r, fade)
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
		var gk_v: Dictionary = _gk_vis(p) if p.is_gk else {}
		var gk_air := float(gk_v.get("gk_air", 0.0))
		pos -= Vector2(0, float(flair_pose["air"]) * sc * 0.75 + gk_air * sc * 0.65)
		pos += (flair_pose["lean"] as Vector2) * sc
		_draw_cap(p, T, pos, gpos, r, gk_v, flair_pose)
		# Thể lực (vòng cung dưới)
		var stc := Color("#6fcf97") if p.stamina > 60.0 else (Color("#f2c94c") if p.stamina > 35.0 else Color("#eb5757"))
		draw_arc(pos, r + maxf(2.0, r * 0.28), PI * 0.15, PI * 0.15 + PI * 0.7 * (p.stamina / 100.0), 12, stc, maxf(1.5, r * 0.2))
		if p == m.ball.owner:
			draw_arc(pos, r + maxf(4.0, r * 0.55), 0, TAU, 24, Color(1, 1, 1, 0.9), 2.0)
		if p == highlight:
			draw_arc(pos, r + maxf(7.0, r * 0.85), 0, TAU, 28, Color("#ffd166"), 2.5)
		if m.time < p.sub_enter_until:
			var sa := clampf((p.sub_enter_until - m.time) / 1.0, 0.0, 1.0)
			PixelArt.fx(self, PixelArt.TARGET, pos, r * 3.5, 1.0 - sa, Color(0.32, 0.96, 0.56, sa))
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

func _draw_cap(p: MPlayer, team: MTeam, pos: Vector2, ground: Vector2, r: float, keeper: Dictionary, pose: Dictionary) -> void:
	var dive := bool(keeper.get("dive", false))
	var rush := String(keeper.get("rush", ""))
	var reaching := rush == "rush" or rush == "claim"
	var down := p.ground_t > 0.0
	var direction := p.face
	if down:
		direction = p.ground_dir
	elif dive:
		direction = keeper["dd"]
	var cycle := m.time / PixelArt.CYCLE
	PixelArt.prop(self, PixelArt.SHADOW, ground + Vector2(1, 3), r * 2.65)
	if down:
		if p.ground_kind in ["slide", "ankle", "blown"]:
			var trail := PixelArt.FIRE if p.ground_kind == "blown" else PixelArt.SLIDE
			PixelArt.fx(self, trail, pos - direction * r * 1.9, r * 3.4, cycle, Color.WHITE, direction.angle())
		if p.ground_kind == "face":
			PixelArt.fx(self, PixelArt.STARS, pos + Vector2.UP * r, r * 3.0, cycle)
		elif p.ground_kind in ["appeal", "ankle"]:
			draw_string(font, pos + Vector2(-r, -r * 1.2), "?!", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(r), Color("#ffd166"))
	elif dive:
		var landing := float(keeper["dive_el"]) >= 0.48
		PixelArt.fx(self, PixelArt.SLIDE if landing else PixelArt.SPRINT, pos - direction * r * 1.8, r * 3.5, cycle, Color.WHITE, direction.angle())
	elif m.phase == Match.PLAY and (p.vel.length() > p.vmax * 0.82 or rush == "shuffle"):
		PixelArt.fx(self, PixelArt.SPRINT, pos - p.vel.normalized() * r * 1.75, r * 2.4, cycle + p.num * 0.15, Color(Color.WHITE, 0.75), p.vel.angle())
	if not down and not dive:
		var facing := direction.rotated(float(pose["turn"]))
		PixelArt.prop(self, PixelArt.FACING, pos + facing * r * 1.16, r * 0.78, facing.angle())
	if reaching:
		PixelArt.fx(self, PixelArt.TARGET, pos, r * 4.0, cycle, Color("#ffcc55") if rush == "rush" else Color("#62faff"))
		if show_tactics and p.pos.distance_to(p.target) > 1.8:
			_arrow(pos, w2s(p.target), Color(0.55, 0.95, 1, 0.8))
	if p.air_t > 0.0 or float(pose["air"]) > 0.0:
		PixelArt.fx(self, PixelArt.TURN, pos, r * 4.2, cycle)
	if Cfg.PHYSICAL_DUEL and not p.is_gk and is_instance_valid(p.jostle_with):
		if p.jostle_role == "barge" and p.pos.distance_to(p.jostle_with.pos) < 1.85:
			var other := w2s(p.jostle_with.prev.lerp(p.jostle_with.pos, alpha))
			PixelArt.fx(self, PixelArt.IMPACT, (pos + other) * 0.5, r * 3.4, cycle)
		elif p.jostle_role in ["fend", "shield"] and p.arm_strength > 0.15:
			PixelArt.prop(self, PixelArt.GLOVE, pos + p.arm_dir.normalized() * r * 1.14, r * 0.85, p.arm_dir.angle() + PI * 0.5)
	if p.is_gk:
		var elapsed := m.time - p.gk_anim_t
		if elapsed >= 0.0 and elapsed < 0.6:
			if p.gk_anim in ["punch", "parry"]:
				PixelArt.fx(self, PixelArt.IMPACT, pos + direction * r, r * 6.0, elapsed / 0.6)
			elif p.gk_anim in ["catch", "claim"]:
				PixelArt.fx(self, PixelArt.PULSE, pos, r * 5.2, elapsed / 0.6, Color("#80ffba"))
	FlairView.feet(self, p, pos, r)
	if down or dive:
		# Chỉ nghiêng nắp khi ngã, giữ chân dung và số áo đúng chiều.
		var tilt := clampf(direction.angle(), -0.35, 0.35) if down else direction.y * 0.3
		draw_set_transform(pos, tilt, Vector2(1.1, 0.8))
		PixelArt.cap(self, p, team, Vector2.ZERO, r)
		draw_set_transform(Vector2.ZERO, 0)
	else:
		PixelArt.cap(self, p, team, pos, r)
	if (p.is_gk and not down) or (down and p.ground_kind == "skylab"):
		var reach := lerpf(1.76, 1.0, float(keeper.get("land", 0))) if dive else (1.35 if down else 0.75)
		var spread := 0.46 if dive or down else (1.14 if reaching else 0.75)
		for sign_: float in [-1.0, 1.0]:
			var offset := direction * reach + direction.orthogonal() * spread * sign_
			if float(keeper.get("jump_air", 0)) > 0.08:
				offset.y -= 0.55
			PixelArt.prop(self, PixelArt.BOOT if down else PixelArt.GLOVE, pos + offset * r, r * 0.83, direction.angle() + PI * 0.5)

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
	var bp := p - Vector2(0, FlairView.lift(self, z))
	var spc := b.special if Cfg.BL_FX or not b.special.begins_with("bl_") else ""
	var tint := FlairView.color_of(b.flair_tag) if b.flair_tag != "" else _trail_col
	var phase := m.time / PixelArt.CYCLE
	# Bám các điểm lịch sử thật, kể cả cú sút cong và bóng bổng.
	var prev := Vector2.INF
	var hist := b.hist
	for i in hist.size():
		var sample := hist[i]
		var pt := w2s(Vector2(sample.x, sample.y)) - Vector2(0, FlairView.lift(self, sample.z))
		if prev.is_finite() and pt.is_finite():
			var u := float(i) / hist.size()
			var thick := 4.0 if spc != "" else (2.8 if b.flair_tag != "" else 1.7)
			PixelArt.between(self, PixelArt.LINK, prev, pt, r * thick * (0.5 + u), phase, Color(tint, 0.8 * u))
		prev = pt
	PixelArt.prop(self, PixelArt.BALL_SHADOW, p + Vector2(1, 2), maxf(8, sc))
	if b.owner == null and b.vel.length_squared() > 0.1:
		var kind := PixelArt.COMET
		if spc in ["tiger", "fire", "dragon", "bl_dragon", "bl_bigbang"]:
			kind = PixelArt.FIRE
		elif spc == "twin":
			kind = PixelArt.TWIN
		elif spc in ["levin", "bl_kaiser", "bl_magnus"] or b.flair_tag == "knuckle":
			kind = PixelArt.LIGHTNING
		if spc != "" or b.flair_tag != "" or b.vel.length() > 12.0:
			var length := r * (9.0 if spc != "" else 5.5)
			PixelArt.fx(self, kind, bp - b.vel.normalized() * length * 0.39, length, phase, tint if kind == PixelArt.COMET else Color.WHITE, b.vel.angle())
		if b.flair_tag in ["trivela", "finesse", "loft_curve", "banana_pass", "banana_loft"]:
			PixelArt.fx(self, PixelArt.TURN, bp, r * 4.8, phase, tint)
	if b.owner != null and b.owner.gk_hands:
		for side: float in [-1.0, 1.0]:
			PixelArt.prop(self, PixelArt.GLOVE, bp + b.owner.face.orthogonal() * r * side, r * 1.65, b.owner.face.angle() + PI * 0.5)
	PixelArt.prop(self, floori(_ball_phase * 4.0), bp, r * 3.05)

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
				PixelArt.between(self, PixelArt.LINK, w2s(p1.prev.lerp(p1.pos, alpha)), tp, sc * 2.8, u_tw, Color(1.0, 0.43, 0.78, a))
			if p2 != null:
				PixelArt.between(self, PixelArt.LINK, w2s(p2.prev.lerp(p2.pos, alpha)), tp, sc * 2.8, u_tw, Color(1.0, 0.86, 0.32, a))
			PixelArt.fx(self, PixelArt.IMPACT, tp, sc * 7, u_tw)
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
			PixelArt.between(self, PixelArt.LINK, sa, sb, sc * 2, age / PixelArt.CYCLE, lcol)
			PixelArt.fx(self, PixelArt.TARGET, sa, sc * 4, age / PixelArt.CYCLE, lcol)
			PixelArt.fx(self, PixelArt.TARGET, sb, sc * 4, age / PixelArt.CYCLE, lcol)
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
			PixelArt.fx(self, PixelArt.IMPACT, hp, sc * 7, u)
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
			PixelArt.fx(self, PixelArt.PULSE, wp, sc * 9.0, age / life, Color(Color.WHITE, a))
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
