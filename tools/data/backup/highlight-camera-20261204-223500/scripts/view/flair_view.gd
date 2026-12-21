class_name FlairView
extends RefCounted

## Chỉ vẽ trạng thái của mô phỏng. Tiến trình tính theo thời gian trận để replay đồng nhất.
static func color_of(kind: String) -> Color:
	if kind == "banana_pass" or kind == "banana_loft":
		return Color("#9fe8ff")
	if kind == "knuckle":
		return Color("#ddb7ff")
	if kind == "rising":
		return Color("#ffbd73")
	if kind == "dipping":
		return Color("#8cffbb")
	if kind == "finesse" or kind == "trivela" or kind == "chip":
		return Color("#ffd985")
	if kind == "loft_curve" or kind == "outside":
		return Color("#8eeeff")
	if kind == "sombrero" or kind == "trivela_pass":
		return Color("#ffdb7a")
	if kind == "volley" or kind == "bicycle":
		return Color("#ffbda3")
	return Color("#c2afff")

static func pose(m: Match, p: MPlayer) -> Dictionary:
	var result := {"air": 0.0, "turn": 0.0, "lean": Vector2.ZERO}
	if p.flair.is_empty():
		return result
	var kind := String(p.flair["kind"])
	var u := Flair.progress(m, p)
	var dir: Vector2 = p.flair.get("dir", p.face)
	var side := float(p.flair.get("side", 1.0))
	if kind == "bicycle":
		result["air"] = sin(u * PI) * 1.4
		result["turn"] = -sin(u * PI) * 1.8
	elif kind == "volley":
		result["air"] = sin(u * PI) * 0.45
		result["turn"] = sin(u * PI) * 0.5
	elif kind == "marseilleTurn":
		result["turn"] = TAU * u * side
	elif Flair.DRIBBLES.has(kind):
		result["lean"] = dir.orthogonal() * side * sin(u * TAU) * 0.28
		result["turn"] = sin(u * TAU) * 0.65 * side
	elif kind == "heel":
		result["turn"] = sin(u * PI) * 0.3
	return result

static func feet(v: PitchView, p: MPlayer, pos: Vector2, r: float) -> void:
	if p.flair.is_empty():
		return
	var kind := String(p.flair["kind"])
	var u := Flair.progress(v.m, p)
	var dir: Vector2 = p.flair.get("dir", p.face)
	var side := float(p.flair.get("side", 1.0))
	var col := color_of(kind)
	var a := sin(PI * u)
	if kind == "beaten":
		if bool(p.flair.get("nutmeg", false)):
			for s in [-1.0, 1.0]:
				var foot: Vector2 = pos + dir.orthogonal() * r * 1.3 * s
				v.draw_line(pos, foot, Color(1, 1, 1, 0.55), r * 0.35)
				v.draw_circle(foot, r * 0.3, Color("#dde6ef"))
		return
	var facing := dir.rotated(float(pose(v.m, p)["turn"]))
	var kick := sin(PI * u)
	for s in [-1.0, 1.0]:
		var offset: Vector2 = facing.orthogonal() * s * r * 0.65
		var forward := 0.7 + (kick * 1.1 if s == side else -kick * 0.35)
		if kind == "heel":
			forward = -0.8 - kick * 0.6 if s == side else 0.7
		if kind == "bicycle":
			offset += Vector2(0, -s * kick * r * 1.4)
		var foot: Vector2 = pos + offset + facing * r * forward
		v.draw_line(pos + offset * 0.4, foot, Color(0.93, 0.95, 1.0, 0.8), maxf(2.0, r * 0.35))
		v.draw_circle(foot, r * 0.28, Color("#f3f5ff"))
		v.draw_circle(foot, r * 0.28, col.darkened(0.3), false, 1.0)
	if kind == "marseilleTurn":
		v.draw_arc(pos, r * 2.0, dir.angle(), dir.angle() + TAU * u * side, 40, Color(col.r, col.g, col.b, 0.8 * a), 2.5, true)
	elif Flair.DRIBBLES.has(kind):
		for i in range(1, 4):
			var ghost := pos - dir * r * float(i) * 0.9 + dir.orthogonal() * sin(u * TAU - i * 0.5) * r * 0.4
			v.draw_circle(ghost, r * (1.0 - i * 0.08), Color(col.r, col.g, col.b, 0.1 * a * (4 - i)), false, 1.5)

static func lift(v: PitchView, z: float) -> float:
	return z * v.sc * (0.85 if v.m.ball.flair_tag == "sombrero" else (0.7 if ["loft_curve", "trivela_pass"].has(v.m.ball.flair_tag) else 0.55))

static func ball_effect(v: PitchView, ground: Vector2, ball: Vector2, r: float, z: float) -> void:
	var tag := v.m.ball.flair_tag
	var col := color_of(tag)
	if tag == "":
		return
	if tag == "knuckle":
		for i in 3:
			var angle := v.m.ball.flight_age * (14.0 + i * 3.0) + float(i) * TAU / 3
			v.draw_arc(ball, r * (1.6 + i * 0.28), angle, angle + 0.9, 10, Color(col.r, col.g, col.b, 0.45), 1.2, true)
	if z > 0.65:
		# Bóng đổ và dấu chiếu mảnh giúp đọc độ cao.
		v.draw_circle(ground, r * 1.25, Color(1, 1, 1, 0.15), false, 1.0)
		var n := int(clampf(ground.distance_to(ball) / 7.0, 0.0, 128.0))
		for i in range(1, n):
			v.draw_circle(ground.lerp(ball, float(i) / n), 0.8, Color(1, 1, 1, 0.2))
	v.draw_circle(ball, r * 2.0, Color(col.r, col.g, col.b, 0.12))
	v.draw_circle(ball, r * 1.35, Color(col.r, col.g, col.b, 0.75), false, 1.5)

static func effects(v: PitchView) -> void:
	for f: Dictionary in v.m.fx:
		if String(f["kind"]) != "flair":
			continue
		var age := float(f["age"])
		var p: MPlayer = f["p"]
		var kind := String(f["sid"])
		var col := color_of(kind)
		var pos := v.w2s(p.prev.lerp(p.pos, v.alpha))
		var opacity := 1.0 - smoothstep(0.8, 1.5, age)
		if age < 0.42:
			var u := age / 0.42
			v.draw_arc(v.w2s(f["pos"]), v.sc * (0.7 + u * 2.0), 0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - u) * 0.85), 2.0, true)
			for k in 6:
				var ray := Vector2.RIGHT.rotated(float(k) * TAU / 6.0)
				v.draw_line(v.w2s(f["pos"]) + ray * v.sc * (0.8 + u), v.w2s(f["pos"]) + ray * v.sc * (1.2 + u * 2.0), Color(col.r, col.g, col.b, (1.0 - u) * 0.7), 1.5, true)
		var fs := int(clampf(v.sc * 1.6, 16.0, 21.0))
		var text := String(f["text"])
		var width := v.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0
		var label_pos := pos - Vector2(width * 0.5, v.sc * 4.5 + sin(minf(1.0, age * 3.0) * PI * 0.5) * 5.0)
		label_pos.x = clampf(label_pos.x, 5.0, maxf(5.0, v.size.x - width - 5.0))
		label_pos.y = maxf(5.0, label_pos.y)
		var rect := Rect2(label_pos, Vector2(width, fs + 12.0))
		v.draw_style_box(UIK.sbox(Color(0.03, 0.07, 0.12, 0.88 * opacity), Color(col.r, col.g, col.b, 0.65 * opacity), 5, 1, 0), rect)
		v.draw_string(v.font, label_pos + Vector2(9, fs + 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.r, col.g, col.b, opacity))

static func camera(v: PitchView) -> void:
	if not Cfg.FLAIR_CAMERA:
		return
	var focus := Vector2(Cfg.L, Cfg.W) * 0.5
	var amount := 0.0
	for f: Dictionary in v.m.fx:
		if f["kind"] != "flair" or ["loft_curve", "trivela_pass", "banana_pass", "banana_loft", "knuckle", "rising", "dipping", "finesse", "trivela", "chip"].has(f.get("sid", "")):
			continue
		var age := float(f["age"])
		var weight := smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(0.85, 1.5, age))
		if weight > amount:
			amount = weight
			focus = (f["p"] as MPlayer).pos
	if amount <= 0.001:
		return
	var base_origin := v.origin
	v.sc *= 1.0 + 0.1 * amount
	var centered := (v.size - Vector2(Cfg.L, Cfg.W) * v.sc) * 0.5
	var desired := v.size * 0.5 - focus * v.sc
	desired.x = clampf(desired.x, minf(centered.x, v.size.x - Cfg.L * v.sc), maxf(centered.x, 0.0))
	desired.y = clampf(desired.y, minf(centered.y, v.size.y - Cfg.W * v.sc), maxf(centered.y, 0.0))
	v.origin = base_origin.lerp(desired, amount)

## Cận cảnh dùng chính vị trí/độ cao hiện tại, không dựng lại hoặc làm chậm trận.
static func closeup(v: PitchView) -> void:
	if not Cfg.FLAIR_CLOSEUP:
		return
	var selected := {}
	for f: Dictionary in v.m.fx:
		if f["kind"] == "flair" and not ["loft_curve", "trivela_pass", "banana_pass", "banana_loft", "knuckle", "rising", "dipping", "finesse", "trivela", "chip"].has(f.get("sid", "")) and float(f["age"]) < 1.5:
			selected = f
	if selected.is_empty():
		return
	var p: MPlayer = selected["p"]
	var kind := String(selected["sid"])
	var color := color_of(kind)
	var focus := p.pos
	if v.m.ball.pos.distance_to(p.pos) < 7.0:
		focus = p.pos.lerp(v.m.ball.pos, 0.35)
	var pp := v.w2s(p.pos)
	var card := Rect2(Vector2(18 if pp.x > v.size.x * 0.5 else v.size.x - 358, 55 if pp.y > v.size.y * 0.5 else v.size.y - 258), Vector2(340, 236))
	v.draw_style_box(UIK.sbox(Color("#101b29"), color.darkened(0.35), 8, 2, 0), card)
	var field := Rect2(card.position + Vector2(8, 38), card.size - Vector2(16, 46))
	v.draw_rect(field, Color("#28693c"))
	var scale_ := field.size.x / 12.0
	for k in range(-8, 9):
		var x := field.get_center().x + (float(k) * 3.0 - fmod(focus.x, 3.0)) * scale_
		if x > field.position.x and x < field.end.x:
			v.draw_line(Vector2(x, field.position.y), Vector2(x, field.end.y), Color(1, 1, 1, 0.035), scale_ * 1.5)
	var title := "%s • %s" % [p.short, String(Flair.LABELS.get(kind, "SKILL"))]
	var title_size := 16
	while title_size > 12 and v.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > card.size.x - 24:
		title_size -= 1
	v.draw_string(v.font, card.position + Vector2(12, 26), title, HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 24, title_size, color)
	var safe := field.grow(-9.0)
	var previous := Vector2.INF
	for h: Vector3 in v.m.ball.hist:
		var point := field.get_center() + (Vector2(h.x, h.y) - focus) * scale_ - Vector2(0, h.z * scale_ * 0.85)
		if safe.has_point(point) and previous != Vector2.INF and safe.has_point(previous):
			v.draw_line(previous, point, Color(color.r, color.g, color.b, 0.5), 2.0, true)
		previous = point
	for q: MPlayer in v.m.on:
		var base := field.get_center() + (q.prev.lerp(q.pos, v.alpha) - focus) * scale_
		if not field.grow(-22.0).has_point(base):
			continue
		var qpose := pose(v.m, q)
		var pos := base + (qpose["lean"] as Vector2) * scale_ - Vector2(0, float(qpose["air"]) * scale_ * 0.75)
		if not field.grow(-17.0).has_point(pos):
			continue
		var r := 13.5
		var body: Color = v.m.teams[q.team].c1
		if q.is_gk:
			body = Color("#f2c94c") if q.team == 0 else Color("#56ccf2")
		v.draw_circle(base + Vector2(2, 4), r, Color(0, 0, 0, 0.25))
		v.draw_set_transform(pos, q.face.angle() + float(qpose["turn"]), Vector2(1.15, 0.85) if not q.flair.is_empty() else Vector2.ONE)
		v.draw_circle(Vector2.ZERO, r, body)
		v.draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color(0.95, 0.98, 1.0, 0.85), 1.5, true)
		v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		feet(v, q, pos, r)
		v.draw_string(v.font, pos + Vector2(-r, 5), str(q.num), HORIZONTAL_ALIGNMENT_CENTER, r * 2, 15, Color.BLACK if body.get_luminance() > 0.55 else Color.WHITE)
	var ground := field.get_center() + (v.m.ball.prev_pos.lerp(v.m.ball.pos, v.alpha) - focus) * scale_
	var z := lerpf(v.m.ball.prev_z, v.m.ball.z, v.alpha)
	var top := ground - Vector2(0, z * scale_ * 0.85)
	if safe.has_point(ground):
		v.draw_set_transform(ground + Vector2(1, 2), 0, Vector2(1.3, 0.55))
		v.draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.55))
		v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if safe.has_point(top):
		if safe.has_point(ground) and z > 0.5:
			v.draw_line(ground, top, Color(1, 1, 1, 0.2), 1.0)
		v.draw_circle(top, 8.0, Color(color.r, color.g, color.b, 0.25))
		v.draw_circle(top, 5.5, Color("#121927"))
		v.draw_circle(top, 4.0, Color.WHITE)
		v.draw_circle(top + Vector2(1, -1), 1.4, Color("#182434"))

## Góc ngang chỉ vẽ quỹ đạo đã bay, giúp đọc bóng vút lên/cắm xuống trên sân top-down.
static func flight_panel(v: PitchView) -> void:
	var b := v.m.ball
	if not Cfg.FLAIR_CLOSEUP or b.owner != null or not ["knuckle", "rising", "dipping"].has(b.flight_style) or b.hist.size() < 2:
		return
	var rect := Rect2(Vector2(18, v.size.y - 248), Vector2(340, 226))
	var col := color_of(b.flight_style)
	v.draw_style_box(UIK.sbox(Color("#101b29"), col.darkened(0.35), 8, 2, 0), rect)
	v.draw_string(v.font, rect.position + Vector2(12, 25), String(BallStyles.NAMES[b.flight_style]) + (" • Lắc ngang" if b.flight_style == "knuckle" else " • Góc ngang"), HORIZONTAL_ALIGNMENT_LEFT, 316, 15, col)
	var field := Rect2(rect.position + Vector2(10, 38), rect.size - Vector2(20, 48))
	v.draw_rect(field, Color("#225a36"))
	var max_z := 3.0
	for h: Vector3 in b.hist:
		max_z = maxf(max_z, h.z + 0.3)
	var distance := maxf(20.0, b.flight_origin.distance_to(b.target))
	var prev := Vector2.INF
	var last := Vector2.ZERO
	for h: Vector3 in b.hist:
		var d := b.flight_origin.distance_to(Vector2(h.x, h.y))
		var y := field.end.y - 10 - maxf(h.z, 0.0) / max_z * (field.size.y - 25)
		if b.flight_style == "knuckle":
			var lateral := (Vector2(h.x, h.y) - b.flight_origin).cross(b.flight_axis)
			y = field.get_center().y - clampf(lateral, -1.5, 1.5) * (field.size.y - 30) / 3.0
		var point := Vector2(field.position.x + 8 + minf(d / distance, 1.0) * (field.size.x - 16), y)
		if prev != Vector2.INF:
			v.draw_line(prev, point, Color(col.r, col.g, col.b, 0.8), 2.5, true)
		prev = point
		last = point
	v.draw_line(Vector2(field.position.x, field.end.y - 10), Vector2(field.end.x, field.end.y - 10), Color(1, 1, 1, 0.5), 1)
	v.draw_circle(last, 6.5, Color(0, 0, 0, 0.5))
	v.draw_circle(last, 4.5, Color.WHITE)
