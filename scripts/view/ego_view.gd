class_name EgoView
extends RefCounted

## Lớp vẽ thuần CanvasItem. Không thay đổi trạng thái trận hay dùng RNG.
const INK := Color("#08111F")
const CYAN := Color("#36E6FF")
const GREEN := Color("#35FF91")
const ROSE := Color("#258AFF")
const PINK := Color("#FF41AC")
const RED := Color("#FF253F")
const GOLD := Color("#FFD633")
const LOCK := Color("#D8FF32")
const PASS := {"handled": false, "add_band": 0}
const LOCAL := {"handled": true, "add_band": 0}
const BAND := {"handled": true, "add_band": 1}
const AWAKENINGS := ["blTwoGunVolley", "blKaiserMagnus", "blBigBangDrive", "blDestroyerFlow"]
const SIDES := [-1.0, 1.0]

# Bộ đệm hình học dùng lại giữa các lệnh vẽ trên luồng chính.
static var _tri := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

static func _enabled(v: PitchView) -> bool:
	return Cfg.BL_FX and is_instance_valid(v) and is_instance_valid(v.m) and not v.m.disposed \
		and v.m.has_bluelock and is_instance_valid(v.m.ball) and v.sc > 0.0 and is_finite(v.sc) \
		and v.origin.is_finite() and v.size.is_finite() and is_finite(v._t) and is_finite(v.alpha) and is_finite(v.m.time)

static func _at(v: PitchView, p: MPlayer) -> Vector2:
	if not is_instance_valid(p) or not p.pos.is_finite() or not p.prev.is_finite():
		return Vector2.INF
	return v.w2s(p.prev.lerp(p.pos, v.alpha))

static func _triangle(v: PitchView, x: Vector2, y: Vector2, z: Vector2, col: Color) -> void:
	if absf((y - x).cross(z - x)) < 0.01:
		return
	_tri[0] = x
	_tri[1] = y
	_tri[2] = z
	v.draw_colored_polygon(_tri, col)

static func _diamond(v: PitchView, c: Vector2, u: Vector2, w: Vector2, col: Color) -> void:
	_quad[0] = c + u
	_quad[1] = c + w
	_quad[2] = c - u
	_quad[3] = c - w
	v.draw_colored_polygon(_quad, col)

static func _scope(v: PitchView, c: Vector2, r: float, col: Color) -> void:
	for i in 4:
		var d := Vector2.from_angle(i * PI * 0.5)
		v.draw_line(c + d * r, c + d * r * 1.32, col, 1.6, true)
		v.draw_arc(c, r * 1.1, d.angle() + 0.16, d.angle() + 1.41, 7, col, 1.0, true)

static func _scan(v: PitchView, c: Vector2, r: float, phase: float, col: Color) -> void:
	v.draw_arc(c, r, phase, phase + TAU, 7, col, 1.35, true)
	for i in 6:
		var d := Vector2.from_angle(phase + i * TAU / 6.0)
		v.draw_line(c + d * r * 0.92, c + d * r * 1.12, col, 2.0, true)
	v.draw_arc(c, r * 0.85, phase, phase + 1.1, 10, col, 2.0, true)

static func draw_metavision(v: PitchView) -> void:
	if not _enabled(v):
		return
	var m := v.m
	for p: MPlayer in m.on:
		if not is_instance_valid(p) or not p.on or not is_finite(p.meta_fx_until) or m.time >= p.meta_fx_until or p.meta_target == Vector2.ZERO:
			continue
		var c := _at(v, p)
		var target := v.w2s(p.meta_target)
		if not c.is_finite() or not target.is_finite():
			continue
		var fade := clampf((p.meta_fx_until - m.time) * 3.0, 0.0, 1.0)
		_scan(v, c, v.sc * (2.65 + 0.15 * sin(v._t * 6.0)), v._t, Color(CYAN, 0.48 * fade))
		if c.distance_squared_to(target) > 1.0:
			v.draw_dashed_line(c, target, Color(CYAN, 0.6 * fade), 1.3, 6.0)
		var axis := Vector2.from_angle(0.4 * sin(v._t * 3.0)) * v.sc
		_diamond(v, target, axis * 0.78, axis.orthogonal() * 0.78, Color(INK, 0.75 * fade))
		_diamond(v, target, axis * 0.55, axis.orthogonal() * 0.55, Color(CYAN, fade))
		_diamond(v, target, axis * 0.28, axis.orthogonal() * 0.28, Color(INK, fade))
	for team: MTeam in m.teams:
		if not is_instance_valid(team) or m.time >= team.blueprint_until:
			continue
		var center := v.w2s(m.ball.prev_pos.lerp(m.ball.pos, v.alpha))
		if center.is_finite():
			for i in range(-1, 2):
				var point := center + Vector2(0, i * 3.0 * v.sc)
				var span := Vector2(7, -1.5 * team.dir) * v.sc
				v.draw_line(point - span, point + span, Color(GOLD, 0.32), 1.0, true)
				var cross := center + Vector2(4.0 * i, -0.86 * i * team.dir) * v.sc
				v.draw_line(cross - Vector2.UP * v.sc * 3.0, cross + Vector2.UP * v.sc * 3.0, Color(GOLD, 0.24), 1.0, true)
		break

static func draw_player_aura(v: PitchView, p: MPlayer, pos: Vector2, r: float) -> void:
	if not _enabled(v) or not is_instance_valid(p) or not p.ego_active or not pos.is_finite() or not is_finite(r) or r <= 0.0:
		return
	var now := v.m.time
	var flowing := p.is_flow(now)
	var sprint := now < p.ego_sprint_until
	var chains := false
	var tint := CYAN
	if flowing or sprint:
		var style := BlueLock.motif_of(p)
		var motif := String(style["motif"])
		tint = GOLD if motif == "star_gold" else style["col"]
		chains = flowing and motif == "chains"
		if flowing:
			var pulse := 0.5 + 0.5 * sin(v._t * 7.0)
			v.draw_circle(pos, r * 1.47, Color(INK, 0.78), true, -1.0, true)
			v.draw_arc(pos, r * (1.52 + 0.09 * pulse), 0, TAU, 32, Color(tint, 0.20 + 0.15 * pulse), r * 0.62, true)
			v.draw_arc(pos, r * 1.46, 0, TAU, 32, Color(tint, 0.92), 1.9, true)
			_motif(v, pos, r, motif, tint, style["accent"])
		if (sprint or motif == "speed_lines") and p.vel.is_finite() and p.vel.length_squared() > 0.01:
			var back := -p.vel.normalized() * r
			if sprint:
				for k in range(1, 4):
					v.draw_circle(pos + back * k * 0.72, r * (1.0 - k * 0.13), Color(tint, (4 - k) * 0.12))
			for k in range(-2, 3):
				var start := pos + back.orthogonal() * k * 0.54 + back * 0.85
				var length := 2.6 - absf(k) * 0.42 + 0.25 * sin(v._t * 21.0 + k)
				_triangle(v, start, start + back * length, start + back.orthogonal() * 0.15, Color(tint, 0.8))
	if not flowing and p.ego_value >= 50.0 and is_finite(p.ego_value):
		var power := minf(p.ego_value * 0.01, 1.0)
		tint = CYAN.lerp(GREEN, power * 2.0 - 1.0)
		v.draw_arc(pos, r * 1.39, -2.84, -0.30, 16, Color(INK, 0.62), 3.4, true)
		v.draw_arc(pos, r * 1.39, -2.84, -2.84 + 2.54 * power, 16, Color(tint, power), 2.3, true)
	if now < p.predator_until and p.face.is_finite() and not p.face.is_zero_approx():
		var front := p.face.normalized() * r
		var eye := pos + front * 1.92
		_diamond(v, eye, front * 0.52, front.orthogonal() * 0.38, Color("#630D23"))
		_diamond(v, eye, front * 0.39, front.orthogonal() * 0.26, RED)
		v.draw_circle(eye, r * 0.11, Color.WHITE)
	var q := p.ace_target
	if is_instance_valid(q) and q.on and p.pos.is_finite() and q.pos.is_finite():
		var dist := p.pos.distance_to(q.pos)
		var target := _at(v, q)
		if target.is_finite() and dist < (18.0 if chains else 16.0):
			if pos.distance_to(target) > r * 3.0:
				var trim := pos.direction_to(target) * r * 1.45
				v.draw_dashed_line(pos + trim, target - trim, Color(LOCK, 0.65), 1.3, 5.0)
			_scope(v, target, r * 1.36, Color(LOCK, 0.8))

static func _motif(v: PitchView, c: Vector2, r: float, motif: String, col: Color, accent: Color) -> void:
	var t := v._t
	match motif:
		"puzzle", "rose", "shards":
			var rose := motif == "rose"
			for i in (7 if rose else 5):
				var angle := i * TAU / (7.0 if rose else 5.0) + t * (0.85 if rose else 1.5)
				var u := Vector2.from_angle(angle) * r
				var w := u.orthogonal()
				var at := c + u * (1.88 + 0.12 * sin(t * 5.0 + i))
				if rose:
					_diamond(v, at, u * 0.62 + w * 0.32, w * 0.36, Color(ROSE, 0.9))
					_triangle(v, at, at + u * 0.62 + w * 0.32, at - w * 0.36, Color(accent, 0.85))
				elif motif == "puzzle" and i % 2 == 0:
					_diamond(v, at, (u + w) * 0.24, (w - u) * 0.24, GREEN)
					v.draw_circle(at + w * 0.27, r * 0.115, GREEN)
					v.draw_circle(at + u * 0.21, r * 0.11, INK)
				else:
					var tip := 0.65 + 0.32 * sin(i * 3.0 + t * 6.0)
					_triangle(v, at - u * 0.38, at + w * 0.28, at + u * tip - w * 0.55, col if i % 2 else accent)
			if rose:
				_scope(v, c, r * 2.28, accent)
		"wings":
			for side: float in SIDES:
				for i in 3:
					var root := c + Vector2(1.15 * side, 0.33 - i * 0.28) * r
					var elbow := root + Vector2(side * 0.95, -0.25 - i * 0.13) * r
					var tip := elbow + Vector2(side * (0.46 + i * 0.28), -0.42 - i * 0.28 + 0.18 * sin(t * 5.0)) * r
					_triangle(v, root, elbow, tip, Color(col, 0.9))
					v.draw_line(elbow, tip, accent, 1.6, true)
		"monster", "serpent":
			var snake := motif == "serpent"
			for i in (2 if snake else 4):
				var prev := c
				for j in 10:
					var phi := t * 2.0 + i * (PI if snake else PI * 0.5) + j * 0.17
					var rad := 1.78 + 0.24 * sin(phi * 5.0 - t * 6.0) if snake else 1.24 + j * 0.13
					var pt := c + Vector2.from_angle(phi) * rad * r
					if j > 0:
						v.draw_line(prev, pt, col if snake else INK, 4.2 - j * 0.31, true)
						v.draw_line(prev, pt, accent if snake else col, 1.25, true)
					prev = pt
				if snake:
					v.draw_circle(prev, r * 0.19, accent)
		"void_trap":
			for side: float in SIDES:
				var phase := side * t * 1.4
				v.draw_arc(c, r * 1.94, phase, phase + 2.42, 18, col, 1.2, true)
				_spark(v, c + Vector2.from_angle(phase) * r * 1.94, r * 0.52, col)
		"crown", "star_gold":
			var royal := motif == "star_gold"
			if royal:
				v.draw_arc(c, 1.8 * r, 0, TAU, 32, GOLD, 1.3, true)
				for i in 10:
					var ray := Vector2.from_angle(t * 0.64 + i * TAU / 10.0) * r
					_triangle(v, c + ray * 1.82, c + ray * 1.82 + ray.orthogonal() * 0.16, c + ray * (2.5 if i % 2 == 0 else 2.12), GOLD)
			var base := c - Vector2(0, 1.6 + 0.08 * sin(t * 5.0)) * r
			for i in range(-1, 2):
				var foot := base + Vector2(i * 0.42, 0) * r
				var tip := base + Vector2(i * 0.86, -0.73 if i else -1.0) * r
				_triangle(v, foot - Vector2.RIGHT * r * 0.26, foot + Vector2.RIGHT * r * 0.26, tip, col)
				v.draw_circle(tip, r * 0.10, Color.WHITE if royal else RED)
			v.draw_line(base - Vector2.RIGHT * r * 0.65, base + Vector2.RIGHT * r * 0.65, GOLD if royal else INK, 2.0)
		"prism", "chains":
			var prism := motif == "prism"
			var count := 3 if prism else 10
			for i in count:
				var phase := t + i * TAU / count
				var at := c + Vector2.from_angle(phase) * r * 1.92
				var edge := Color.from_hsv(fposmod(t * 0.22 + i * 0.28, 1.0), 0.55, 1.0) if prism else col
				v.draw_arc(at, r * (0.6 if prism else 0.46), phase, phase + TAU, 4 if prism else 7, edge, 1.7, true)
				if not prism:
					var link := at + Vector2.from_angle(phase + PI * 0.5) * r * 0.42
					v.draw_line(link, link + Vector2.from_angle(phase + 1.88) * r * 0.42, accent, 1.6, true)
		"claws":
			for i in 3:
				var tip := c + Vector2(0.54 + i * 0.46, -2.32 + i * 0.18) * r
				_triangle(v, tip, tip + Vector2(0.92, 1.86) * r, tip + Vector2(0.68, 1.64) * r, accent if i == 1 else col)
		"metavision":
			_scan(v, c, 2.12 * r, t * 1.2, CYAN)

static func _spark(v: PitchView, c: Vector2, r: float, col: Color) -> void:
	_diamond(v, c, Vector2.UP * r, Vector2.RIGHT * r * 0.36, col)
	_diamond(v, c, Vector2.UP * r * 0.22, Vector2.RIGHT * r * 0.8, Color.WHITE)

# MBall.hist là PackedVector3Array. Nhận cả Array từ công cụ xem lại mà không sao chép.
static func draw_bl_ball_trail(v: PitchView, b: MBall, hist: Variant, r: float) -> bool:
	if not _enabled(v) or not is_instance_valid(b) or not b.special.begins_with("bl_") or not is_finite(r) or r <= 0.0:
		return false
	if not (hist is PackedVector3Array or hist is Array) or hist.size() < 2:
		return false
	var sid := b.special
	var tint: Color = Specials.TRAIL.get(sid, CYAN)
	match sid:
		"bl_kaiser", "bl_magnus": tint = ROSE
		"bl_direct", "bl_twogun": tint = GREEN
		"bl_dragon", "bl_bigbang": tint = PINK
	var n: int = hist.size()
	var prev := Vector2.INF
	var drew := false
	for i in n:
		var sample: Vector3 = hist[i]
		if not sample.is_finite():
			prev = Vector2.INF
			continue
		var pt := v.w2s(Vector2(sample.x, sample.y)) - Vector2(0, FlairView.lift(v, sample.z))
		if pt.is_finite() and prev.is_finite() and prev.distance_squared_to(pt) > 0.01:
			var k := float(i) / (n - 1)
			var d := prev.direction_to(pt) * r
			var w := d.orthogonal()
			var size := r * (0.15 + 0.85 * k)
			var hot := RED if tint == PINK else tint
			v.draw_line(prev, pt, Color(hot, 0.23 * k), size * 3.9, true)
			v.draw_line(prev, pt, Color(tint, 0.92 * k), size * 1.68, true)
			v.draw_line(prev, pt, Color(Color.WHITE, k), maxf(1.0, size * 0.54), true)
			var flank := w * (1.0 if i % 2 else -1.0)
			var chip := pt + flank * (1.1 + 0.55 * sin(i * 1.4 + v._t * 5.0))
			match sid:
				"bl_kaiser", "bl_magnus":
					if i % 3 == 0:
						_diamond(v, chip, d * 0.86 + flank * 0.42, w * 0.4, Color(ROSE, 0.88))
						v.draw_line(chip, chip + d * 0.86 + flank * 0.42, Color("#94DEFF"), 1.2, true)
					var phase := i * 0.63 - v._t * 12.0
					var wa := sin(phase - 0.63) if sid == "bl_magnus" else 0.7
					var wb := sin(phase) if sid == "bl_magnus" else 0.7
					for side: float in SIDES:
						v.draw_line(prev + w * wa * side * 1.6, pt + w * wb * side * 1.6, Color(CYAN, k * 0.82), 1.15, true)
				"bl_direct", "bl_twogun":
					if i % 3 == 0:
						_diamond(v, chip, d * 0.65, w * 0.65, Color(GREEN, 0.84))
						v.draw_circle(chip + (d + w) * 0.36, r * 0.23, GREEN)
						v.draw_circle(chip - (d + w) * 0.28, r * 0.20, INK)
				"bl_dragon", "bl_bigbang":
					if i % 4 == 0:
						for side: float in SIDES:
							_triangle(v, pt, pt - d * 2.8 + w * 2.35 * side, pt - d + w * side * 0.55, Color(PINK, 0.84))
				"bl_chem", "bl_reflex", "bl_sae", "bl_planet":
					var bolt := Color(PINK if sid == "bl_sae" or sid == "bl_planet" else CYAN, k)
					v.draw_line(prev - flank * 0.96, pt + flank * 0.96, bolt, 1.7, true)
				"bl_five":
					if i % 3 == 0:
						_spark(v, chip, 0.9 * r, Color("#DDE8FF"))
				_:
					if not drew:
						v.draw_arc(prev, r * 2.1, 0, TAU, 24, Color(tint, 0.75), 1.7, true)
						v.draw_arc(prev, r * 2.8, 0, TAU, 24, Color(tint, 0.28), 1.1, true)
			drew = true
		prev = pt
	return drew

static func _burst(v: PitchView, at: Vector2, col: Color, age: float, a: float, scale: float) -> void:
	var u := minf(1.0, age / 1.12)
	if u >= 1.0 or not at.is_finite():
		return
	var rad := v.sc * (1.55 + scale * (1.0 - (1.0 - u) * (1.0 - u)))
	var glow := Color(col, a * (1.0 - u))
	_scan(v, at, rad, age * 1.35, glow)
	for i in 12:
		var ray := Vector2.from_angle(i * TAU / 12.0 + age * 1.35)
		var start := at + ray * rad
		var tip := start + ray * scale * v.sc * (0.50 if i % 2 else 0.92) * (1.0 - u)
		_triangle(v, start, start + ray.orthogonal() * v.sc * 0.27, tip, glow)

static func _link(v: PitchView, x: Vector2, y: Vector2, col: Color, age: float, a: float) -> void:
	if not x.is_finite() or not y.is_finite() or x.distance_to(y) < v.sc * 3.5:
		return
	var trim := x.direction_to(y) * v.sc * 1.55
	var from := x + trim
	var to := y - trim
	v.draw_line(from, to, Color(col, a * 0.24), 7.0, true)
	v.draw_line(from, to, Color(col, a), 2.0, true)
	var t := fposmod(age * 1.7, 1.0)
	v.draw_line(from.lerp(to, maxf(0.0, t - 0.22)), from.lerp(to, t), Color(Color.WHITE, a), 2.3, true)
	_diamond(v, from.lerp(to, 0.5), trim * 0.48, trim.orthogonal() * 0.28, Color(Color.WHITE, a))

static func _text(v: PitchView, center: Vector2, title: String, fs: int, width: float, col: Color) -> void:
	if title.is_empty() or width <= 1.0:
		return
	var font := UIK.bold()
	var measured := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if measured > width:
		fs = maxi(9, floori(fs * width / measured))
	var baseline := (center + Vector2(-width * 0.5, (font.get_ascent(fs) - font.get_descent(fs)) * 0.5)).round()
	v.draw_string_outline(font, baseline, title, HORIZONTAL_ALIGNMENT_CENTER, width, fs, 4, Color(INK, col.a))
	v.draw_string(font, baseline, title, HORIZONTAL_ALIGNMENT_CENTER, width, fs, col)

# Tránh đặt chữ lên bóng đang bay và số áo khi cầu thủ đứng sát nhau.
static func _occupied(v: PitchView, area: Rect2) -> bool:
	var b := v.m.ball
	var ball := v.w2s(b.prev_pos.lerp(b.pos, v.alpha))
	var z := lerpf(b.prev_z, b.z, v.alpha)
	if ball.is_finite() and is_finite(z) and area.has_point(ball - Vector2(0, FlairView.lift(v, z))):
		return true
	for p: MPlayer in v.m.on:
		var pos := _at(v, p)
		if pos.is_finite() and area.has_point(pos):
			return true
	return false

static func _chip(v: PitchView, c: Vector2, title: String, col: Color, a: float, fs: int) -> void:
	if not c.is_finite() or v.size.x < 64.0 or v.size.y < 48.0:
		return
	var half := minf(v.size.x * 0.44, UIK.bold().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5 + 13.0)
	var h := fs * 0.86
	var x := clampf(c.x, half + 2.0, v.size.x - half - 2.0)
	var center := Vector2(x, c.y)
	for i in 6:
		var dy := v.sc * 3.4 + h + floorf(i * 0.5) * (h * 2.0 + 4.0)
		center.y = c.y + (-dy if i % 2 == 0 else dy)
		if center.y < h + 2.0 or center.y > v.size.y - h - 2.0:
			continue
		var rect := Rect2(center - Vector2(half, h), Vector2(half, h) * 2.0)
		if not _occupied(v, rect.grow(v.sc * 1.15)):
			_slash(v, center, half, h, 5.0, Color(INK, 0.93 * a), Color(col, a), 1.3)
			_text(v, center, title, fs, 2.0 * half - 18.0, Color(col.lightened(0.42), a))
			return

static func _slash(v: PitchView, c: Vector2, w: float, h: float, skew: float, fill: Color, edge: Color, weight: float) -> void:
	_quad[0] = c + Vector2(-w + skew, -h)
	_quad[1] = c + Vector2(w, -h)
	_quad[2] = c + Vector2(w - skew, h)
	_quad[3] = c + Vector2(-w, h)
	v.draw_colored_polygon(_quad, fill)
	for i in 4:
		v.draw_line(_quad[i], _quad[(i + 1) % 4], edge, weight, true)

static func _banner(v: PitchView, f: Dictionary, title: String, tag: String, col: Color, age: float, a: float, fs: int, idx: int) -> void:
	var major := not tag.is_empty()
	var team := int(f.get("team", -1))
	if team < 0 or team >= v.m.teams.size() or not is_instance_valid(v.m.teams[team]):
		return
	var side := -1.0 if (v.m.teams[team] as MTeam).dir == 1 else 1.0
	var slide := maxf(0.0, 1.0 - age * 4.8)
	var w := minf(v.size.x * 0.235, fs * (20.0 if major else 15.5))
	var h := fs * (2.42 if major else 1.72)
	var y := fs * (3.6 + idx * 5.65)
	var x := v.size.x * 0.5 + side * (v.size.x * 0.5 - w - fs)
	var c := Vector2(x, y)
	var area := Rect2(c - Vector2(w, h), Vector2(w, h) * 2.0).grow(v.sc * 1.2)
	if _occupied(v, area):
		area.position.y += v.size.y - 2.0 * y
		if not _occupied(v, area):
			c.y = v.size.y - y
	c.x += side * slide * slide * (2.0 * w + fs)
	var cut := h * 0.84
	_slash(v, c, w, h, cut, Color(INK, 0.96 * a), Color(col, a), 2.6 if major else 1.8)
	# Lưới lục giác chìm và ba vạch xiên ở hai đầu.
	for dir: float in SIDES:
		for j in 3:
			var at := c + Vector2(dir * (w - cut - h * 0.42 - j * h * 0.51), (j % 2 - 0.5) * h * 0.48)
			v.draw_arc(at, h * 0.32, 0, TAU, 7, Color(col, 0.24 * a), 1.1, true)
			var offset := dir * (w - cut * 0.5 - 6.0 - 6.0 * j)
			var slant := Vector2(cut * 0.42, -h * 0.84)
			var mark := c + Vector2(offset, 0)
			v.draw_line(mark - slant, mark + slant, Color(col, a * (0.9 - 0.26 * j)), 3.0, true)
	var width := 2.0 * (w - cut - 18.0)
	if major:
		_text(v, c - Vector2(0, h * 0.64), tag, fs, width, Color(col.lightened(0.38), a))
	var sub := String(f.get("sub", ""))
	var dy := 0.0 if major or sub.is_empty() else -h * 0.34
	_text(v, c + Vector2(0, dy), title, roundi(fs * (1.92 if major else 1.32)), width, Color(Color.WHITE, a))
	_text(v, c + Vector2(0, h * (0.66 if major else 0.43)), sub, fs, width, Color(col.lightened(0.56), a))

static func draw_bl_special(v: PitchView, f: Dictionary, age: float, a: float, fsz: int, idx: int) -> void:
	if not _enabled(v) or not is_finite(age) or not is_finite(a):
		return
	var at := _at(v, f.get("p"))
	if not at.is_finite():
		return
	var sid := String(f.get("sid", ""))
	var col := Specials.color_of(sid)
	if age < 0.16:
		for i in 4:
			var stroke := (i + 1) * 5.0
			var rect := Rect2(Vector2.ZERO, v.size).grow(-stroke * 0.5)
			v.draw_rect(rect, Color(col, (1.0 - age / 0.16) * (0.28 - i * 0.065)), false, 5.0)
	_burst(v, at, col, age, a, 4.0)
	_link(v, at, _at(v, f.get("mate")), col, age, a)
	var tag := "◆ AWAKENING" if AWAKENINGS.has(sid) else "◆ BLUE LOCK"
	_banner(v, f, String(f.get("text", "")), tag, col, age, a, fsz, idx)

static func draw_fx(v: PitchView, f: Dictionary, age: float, a: float, fsz: int, bands: int) -> Dictionary:
	var kind := String(f.get("kind", ""))
	match kind:
		"ego_meta", "ego_chem", "ego_flow", "ego_clash", "ego_star", "ego_weapon":
			if not _enabled(v) or not is_finite(age) or not is_finite(a):
				return LOCAL
		_:
			return PASS
	var col: Color = f.get("col", CYAN)
	var title := String(f.get("text", ""))
	var at := _at(v, f.get("p"))
	if kind == "ego_chem" or kind == "ego_clash":
		var x := _at(v, f.get("a"))
		var y := _at(v, f.get("b"))
		if not x.is_finite() or not y.is_finite():
			return LOCAL
		at = x.lerp(y, 0.5)
		if kind == "ego_chem":
			_link(v, x, y, col, age, a)
			_chip(v, at, "◆ " + title, col, a, fsz)
			return LOCAL
		for side: float in SIDES:
			var ray := Vector2(side, 1.0) * v.sc
			var flash := a * maxf(0.0, 1.0 - age * 0.8)
			for end: float in SIDES:
				var start := at + ray * end * 1.2
				var tip := at + ray * end * (2.2 + age)
				v.draw_line(start, tip, Color(col, 0.48 * flash), 7.0, true)
				v.draw_line(start, tip, Color(Color.WHITE, flash), 2.0, true)
		_banner(v, f, "⚡ " + title, "", col, age, a, fsz, bands)
		return BAND
	if not at.is_finite():
		return LOCAL
	match kind:
		"ego_meta":
			var player: MPlayer = f["p"]
			var dest: Vector2 = f.get("target", Vector2.ZERO)
			var target := v.w2s(dest)
			var scanned := v.m.time < player.meta_fx_until and player.meta_target == dest
			if not scanned and dest != Vector2.ZERO and target.is_finite() and target.distance_to(at) > v.sc * 1.6:
				v.draw_dashed_line(at + at.direction_to(target) * v.sc * 1.6, target, Color(col, 0.45 * a), 1.0, 6.0)
			v.draw_arc(at, v.sc * (1.7 + age * 2.8), age * 4.0, age * 4.0 + 4.8, 30, Color(col, 0.74 * a), 1.6, true)
			_chip(v, at, title, col, a, fsz)
		"ego_weapon":
			_burst(v, at, col, age, a, 1.25)
			_chip(v, at, "◆ " + title, col, a, fsz)
		"ego_flow":
			_burst(v, at, col, age, a, 3.0)
			_banner(v, f, "◆ FLOW · " + title, "", col, age, a, fsz, bands)
			return BAND
		"ego_star":
			for side: float in SIDES:
				for i in 3:
					var base := at + Vector2(side * (1.4 + i * 0.42), 0.55) * v.sc
					var top := base - Vector2(0, 6.5 - i * 1.5 + sin(age * 6.0)) * v.sc
					_triangle(v, base, base + Vector2.RIGHT * v.sc * 0.33 * side, top, Color(GOLD, a * 0.72))
			_burst(v, at, GOLD, age, a, 2.3)
			_banner(v, f, "👑 STAR CHANGE", "", GOLD, age, a, fsz, bands)
			return BAND
	return LOCAL
