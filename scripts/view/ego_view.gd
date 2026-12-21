class_name EgoView
extends RefCounted

## Lớp vẽ thuần CanvasItem. Không thay đổi trạng thái trận hay dùng RNG.
const INK := Color("#08111F")
const CYAN := Color("#36E6FF")
const GREEN := Color("#35FF91")
const GOLD := Color("#FFD633")
const LOCK := Color("#D8FF32")
const PASS := {"handled": false, "add_band": 0}
const LOCAL := {"handled": true, "add_band": 0}
const BAND := {"handled": true, "add_band": 1}
const AWAKENINGS := ["blTwoGunVolley", "blKaiserMagnus", "blBigBangDrive", "blDestroyerFlow"]
const SIDES := [-1.0, 1.0]

# Bộ đệm hình học dùng lại giữa các lệnh vẽ trên luồng chính.
static var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

static func _enabled(v: PitchView) -> bool:
	return Cfg.BL_FX and is_instance_valid(v) and is_instance_valid(v.m) and not v.m.disposed \
		and v.m.has_bluelock and is_instance_valid(v.m.ball) and v.sc > 0.0 and is_finite(v.sc) \
		and v.origin.is_finite() and v.size.is_finite() and is_finite(v._t) and is_finite(v.alpha) and is_finite(v.m.time)

static func _at(v: PitchView, p: MPlayer) -> Vector2:
	if not is_instance_valid(p) or not p.pos.is_finite() or not p.prev.is_finite():
		return Vector2.INF
	return v.w2s(p.prev.lerp(p.pos, v.alpha))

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
		var phase := m.time / PixelArt.CYCLE
		PixelArt.fx(v, PixelArt.TARGET, c, v.sc * 6.0, phase, Color(CYAN, fade))
		PixelArt.between(v, PixelArt.LINK, c, target, v.sc * 1.8, phase, Color(CYAN, 0.6 * fade))
		PixelArt.prop(v, PixelArt.LOCK, target, v.sc * 1.6)
	for team: MTeam in m.teams:
		if not is_instance_valid(team) or m.time >= team.blueprint_until:
			continue
		var center := v.w2s(m.ball.prev_pos.lerp(m.ball.pos, v.alpha))
		if center.is_finite():
			PixelArt.fx(v, PixelArt.TARGET, center, v.sc * 14.0, m.time / PixelArt.CYCLE, Color(GOLD, 0.55))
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
			var row: int = PixelArt.MOTIFS.get(motif, PixelArt.FLOW)
			PixelArt.fx(v, row, pos, r * 5.2, now / PixelArt.CYCLE, tint)
		if (sprint or motif == "speed_lines") and p.vel.is_finite() and p.vel.length_squared() > 0.01:
			PixelArt.fx(v, PixelArt.SPRINT, pos - p.vel.normalized() * r * 2, r * 4, now / PixelArt.CYCLE, tint, p.vel.angle())
	if not flowing and p.ego_value >= 50.0 and is_finite(p.ego_value):
		var power := minf(p.ego_value * 0.01, 1.0)
		tint = CYAN.lerp(GREEN, power * 2.0 - 1.0)
		v.draw_arc(pos, r * 1.39, -2.84, -0.30, 16, Color(INK, 0.62), 3.4, true)
		v.draw_arc(pos, r * 1.39, -2.84, -2.84 + 2.54 * power, 16, Color(tint, power), 2.3, true)
	if now < p.predator_until and p.face.is_finite() and not p.face.is_zero_approx():
		var front := p.face.normalized() * r
		var eye := pos + front * 1.92
		PixelArt.prop(v, PixelArt.EYE, eye, r * 1.25, p.face.angle())
	var q := p.ace_target
	if is_instance_valid(q) and q.on and p.pos.is_finite() and q.pos.is_finite():
		var dist := p.pos.distance_to(q.pos)
		var target := _at(v, q)
		if target.is_finite() and dist < (18.0 if chains else 16.0):
			if pos.distance_to(target) > r * 3.0:
				var trim := pos.direction_to(target) * r * 1.45
				PixelArt.between(v, PixelArt.LINK, pos + trim, target - trim, r, now / PixelArt.CYCLE, Color(LOCK, 0.65))
			PixelArt.fx(v, PixelArt.TARGET, target, r * 3.8, now / PixelArt.CYCLE, Color(LOCK, 0.8))

static func _burst(v: PitchView, at: Vector2, col: Color, age: float, a: float, scale: float) -> void:
	if at.is_finite() and age < 1.12:
		PixelArt.fx(v, PixelArt.PULSE, at, v.sc * (4.0 + scale * 2), age / 1.12, Color(col, a))
		PixelArt.fx(v, PixelArt.FLOW, at, v.sc * (3.0 + scale), age / PixelArt.CYCLE, Color(col, a))

static func _link(v: PitchView, x: Vector2, y: Vector2, col: Color, age: float, a: float) -> void:
	if not x.is_finite() or not y.is_finite() or x.distance_to(y) < v.sc * 3.5:
		return
	var trim := x.direction_to(y) * v.sc * 1.55
	PixelArt.between(v, PixelArt.LINK, x + trim, y - trim, v.sc * 3, age / PixelArt.CYCLE, Color(col, a))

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
	if age < 0.48:
		PixelArt.fx(v, PixelArt.LIGHTNING, at, v.sc * 9, age / 0.48)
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
		if age < 0.6:
			PixelArt.fx(v, PixelArt.IMPACT, at, v.sc * 8, age / 0.6)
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
				PixelArt.between(v, PixelArt.LINK, at, target, v.sc, age / PixelArt.CYCLE, Color(col, 0.45 * a))
			PixelArt.fx(v, PixelArt.TARGET, at, v.sc * 5.5, age / PixelArt.CYCLE, Color(col, a))
			_chip(v, at, title, col, a, fsz)
		"ego_weapon":
			_burst(v, at, col, age, a, 1.25)
			_chip(v, at, "◆ " + title, col, a, fsz)
		"ego_flow":
			_burst(v, at, col, age, a, 3.0)
			_banner(v, f, "◆ FLOW · " + title, "", col, age, a, fsz, bands)
			return BAND
		"ego_star":
			PixelArt.fx(v, PixelArt.MOTIFS["star_gold"], at, v.sc * 9, age / PixelArt.CYCLE, Color(GOLD, a))
			_burst(v, at, GOLD, age, a, 2.3)
			_banner(v, f, "👑 STAR CHANGE", "", GOLD, age, a, fsz, bands)
			return BAND
	return LOCAL
