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
	if kind == "no_look":
		return Color("#6ef3d6")
	if kind == "goal_line_clear":
		return Color("#ff7b72")
	if kind == "slide_keep":
		return Color("#5eead4")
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
				var foot: Vector2 = pos + dir.orthogonal() * r * 1.45 * s
				v.draw_line(pos, foot, Color(1, 1, 1, 0.85), maxf(2.0, r * 0.4))
				v.draw_circle(foot, r * 0.34, Color("#e8f1fa"))
				v.draw_circle(foot, r * 0.34, Color("#182434"), false, 1.2)
			var gap_a: Vector2 = pos - dir * r * 1.6
			var gap_b: Vector2 = pos + dir * r * (1.8 + 1.8 * u)
			v.draw_line(gap_a, gap_b, Color(1.0, 0.9, 0.45, 0.9 * (1.0 - u * 0.6)), maxf(2.0, r * 0.35), true)
			if u > 0.32:
				v.draw_string(v.font, pos + Vector2(-r, -r * 1.35), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(maxf(12.0, r * 1.15)), Color(1.0, 0.85, 0.4, 1.0 - u * 0.5))
		elif bool(p.flair.get("nolook", false)):
			var look_end: Vector2 = pos + dir * r * 2.6
			v.draw_line(pos + dir * r * 0.9, look_end, Color(1.0, 0.78, 0.35, 0.8 * (1.0 - u)), 2.0, true)
			v.draw_string(v.font, pos + Vector2(-r, -r * 1.35), "!", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(maxf(12.0, r * 1.1)), Color(1.0, 0.78, 0.35, 1.0 - u * 0.4))
		return
	if kind == "no_look":
		var fake_dir: Vector2 = p.flair.get("fake_dir", p.face)
		var f_a: Vector2 = pos + fake_dir * r * 1.0
		var f_b: Vector2 = pos + fake_dir * (r * 3.8)
		for seg in 4:
			var t0 := float(seg) / 4.0
			var t1 := t0 + 0.16
			v.draw_line(f_a.lerp(f_b, t0), f_a.lerp(f_b, t1), Color(1.0, 0.82, 0.3, 0.9 * (1.0 - u)), 2.2, true)
		var real_a: Vector2 = pos + dir * r * 0.9
		var real_b: Vector2 = pos + dir * (r * 3.4)
		v.draw_line(real_a, real_b, Color(col.r, col.g, col.b, 0.9 * (1.0 - u * 0.7)), 2.5, true)
		return
	if kind == "gk_fooled":
		var style := String(p.flair.get("style", ""))
		if style == "chip":
			for s in [-1.0, 1.0]:
				v.draw_circle(pos + dir * r * 1.4 + dir.orthogonal() * r * 0.55 * s, r * 0.32, Color(0.95, 0.95, 0.95, 0.85 * (1.0 - u * 0.5)))
			v.draw_arc(pos, r * 2.0, -PI * 0.8, -PI * 0.2, 16, Color(1.0, 0.85, 0.5, 0.65 * (1.0 - u)), 2.0, true)
		elif style == "knuckle":
			v.draw_arc(pos, r * (1.4 + u * 0.9), 0, TAU, 18, Color(0.86, 0.72, 1.0, 0.65 * (1.0 - u)), 1.8, true)
			v.draw_string(v.font, pos + Vector2(-r, -r * 1.4), "!?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(maxf(12.0, r * 1.05)), Color(0.9, 0.8, 1.0, 1.0 - u * 0.5))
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
	var tag := v.m.ball.flair_tag
	var k := 0.55
	if tag == "sombrero":
		k = 0.9
	elif tag == "chip":
		k = 0.92
	elif tag == "dipping":
		k = 0.88
	elif tag == "rising":
		k = 0.84
	elif tag == "knuckle":
		k = 0.68
	elif ["banana_loft", "loft_curve", "trivela_pass"].has(tag):
		k = 0.75
	return z * v.sc * k

static func ball_effect(v: PitchView, ground: Vector2, ball: Vector2, r: float, z: float) -> void:
	var tag := v.m.ball.flair_tag
	var col := color_of(tag)
	if tag == "":
		return
	if tag == "knuckle":
		for i in 3:
			var angle := v.m.ball.flight_age * (15.0 + i * 4.5) + float(i) * TAU / 3
			v.draw_arc(ball, r * (1.6 + i * 0.28), angle, angle + 0.95, 10, Color(col.r, col.g, col.b, 0.52), 1.3, true)
	elif tag == "rising" and v.m.ball.vz > 0.4:
		v.draw_arc(ball + Vector2(0, r * 0.45), r * 1.75, PI * 0.15, PI * 0.85, 14, Color(col.r, col.g, col.b, 0.55), 1.6, true)
	elif tag == "dipping" and v.m.ball.vz < -1.2:
		v.draw_arc(ball - Vector2(0, r * 0.45), r * 1.75, -PI * 0.85, -PI * 0.15, 14, Color(col.r, col.g, col.b, 0.58), 1.6, true)
	elif (tag == "finesse" or tag == "trivela") and absf(v.m.ball.spin) > 0.05:
		var a0 := v.m.ball.vel.angle() + signf(v.m.ball.spin) * 0.5
		v.draw_arc(ball, r * 1.65, a0, a0 + signf(v.m.ball.spin) * 2.1, 14, Color(col.r, col.g, col.b, 0.55), 1.5, true)
	if z > 0.35:
		# Bóng đổ và dấu chiếu mảnh giúp đọc độ cao.
		v.draw_set_transform(ground + Vector2(1, 1.5), 0.0, Vector2(1.35, 0.65))
		v.draw_circle(Vector2.ZERO, r * 1.2, Color(0, 0, 0, 0.28))
		v.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		v.draw_circle(ground, r * 1.25, Color(col.r, col.g, col.b, 0.24), false, 1.1)
		var n := int(clampf(ground.distance_to(ball) / 6.5, 0.0, 128.0))
		for i in range(1, n):
			v.draw_circle(ground.lerp(ball, float(i) / n), 0.9, Color(1, 1, 1, 0.26))
	v.draw_circle(ball, r * 2.0, Color(col.r, col.g, col.b, 0.14))
	v.draw_circle(ball, r * 1.35, Color(col.r, col.g, col.b, 0.78), false, 1.6)

static func effects(v: PitchView) -> void:
	var best_sig := {}
	var best_sig_age := 99.0
	for f: Dictionary in v.m.fx:
		if String(f["kind"]) != "flair":
			continue
		var age := float(f["age"])
		var life := float(f.get("life", 1.5))
		var p: MPlayer = f["p"]
		var kind := String(f["sid"])
		var col := color_of(kind)
		var sig := bool(f.get("sig", false))
		var pos := v.w2s(p.prev.lerp(p.pos, v.alpha))
		var opacity := 1.0 - smoothstep(maxf(0.5, life - 0.55), life, age)
		if sig:
			if age < 0.65:
				var u := age / 0.65
				var wp := v.w2s(f["pos"])
				v.draw_arc(wp, v.sc * (0.9 + u * 2.6), 0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - u) * 0.85), 2.4, true)
				v.draw_arc(pos, v.sc * (1.2 + u * 1.4), 0, TAU, 32, Color(1, 1, 1, (1.0 - u) * 0.55), 1.5, true)
			if age < best_sig_age:
				best_sig = f
				best_sig_age = age
			var fs_mini := int(clampf(v.sc * 1.2, 12.0, 15.0))
			var text_mini := String(f["text"])
			var w_mini := v.font.get_string_size(text_mini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_mini).x + 14.0
			var lpos := pos - Vector2(w_mini * 0.5, v.sc * 3.9 + sin(minf(1.0, age * 3.0) * PI * 0.5) * 4.0)
			lpos.x = clampf(lpos.x, 5.0, maxf(5.0, v.size.x - w_mini - 5.0))
			lpos.y = maxf(5.0, lpos.y)
			v.draw_style_box(UIK.sbox(Color(0.03, 0.07, 0.12, 0.85 * opacity), Color(col.r, col.g, col.b, 0.7 * opacity), 4, 1, 0), Rect2(lpos, Vector2(w_mini, fs_mini + 8.0)))
			v.draw_string(v.font, lpos + Vector2(7, fs_mini + 2), text_mini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_mini, Color(col.r, col.g, col.b, opacity))
		else:
			var fs := int(clampf(v.sc * 1.15, 11.0, 14.0))
			var text := String(f["text"])
			var width := v.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12.0
			var label_pos := pos - Vector2(width * 0.5, v.sc * 3.6 + sin(minf(1.0, age * 3.0) * PI * 0.5) * 3.0)
			label_pos.x = clampf(label_pos.x, 5.0, maxf(5.0, v.size.x - width - 5.0))
			label_pos.y = maxf(5.0, label_pos.y)
			var rect := Rect2(label_pos, Vector2(width, fs + 8.0))
			v.draw_style_box(UIK.sbox(Color(0.03, 0.07, 0.12, 0.68 * opacity), Color(col.r, col.g, col.b, 0.42 * opacity), 4, 1, 0), rect)
			v.draw_string(v.font, label_pos + Vector2(6, fs + 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.r, col.g, col.b, 0.9 * opacity))
	if not best_sig.is_empty():
		_draw_broadcast_card(v, best_sig)

static func _draw_broadcast_card(v: PitchView, f: Dictionary) -> void:
	var age := float(f["age"])
	var life := float(f.get("life", 2.3))
	var p: MPlayer = f["p"]
	var kind := String(f["sid"])
	var col := color_of(kind)
	var T: MTeam = v.m.teams[p.team]
	var enter := smoothstep(0.0, 0.22, age)
	var fade := clampf(minf(age * 6.0, (life - age) / 0.35), 0.0, 1.0)
	var card_w := clampf(v.size.x * 0.34, 340.0, 440.0)
	var card_h := 58.0
	var base_y := v.origin.y + Cfg.W * v.sc - card_h - 12.0
	base_y = clampf(base_y, 12.0, maxf(12.0, v.size.y - card_h - 10.0))
	var slide := (1.0 - enter) * 26.0
	var rect := Rect2(Vector2(v.size.x * 0.5 - card_w * 0.5, base_y + slide), Vector2(card_w, card_h))
	var bg := Color(0.04, 0.08, 0.14, 0.93 * fade)
	var border := Color(col.r, col.g, col.b, 0.85 * fade)
	v.draw_style_box(UIK.sbox(bg, border, 7, 2, 0), rect)
	v.draw_rect(Rect2(rect.position + Vector2(2, 4), Vector2(6.0, card_h - 8.0)), Color(T.c1.r, T.c1.g, T.c1.b, fade))
	var badge_c := rect.position + Vector2(30.0, card_h * 0.5)
	v.draw_circle(badge_c, 16.0, Color(T.c1.r, T.c1.g, T.c1.b, fade))
	v.draw_arc(badge_c, 16.0, 0, TAU, 24, Color(T.c2.r, T.c2.g, T.c2.b, 0.9 * fade), 1.6, true)
	var num_col := Color.BLACK if T.c1.get_luminance() > 0.55 else Color.WHITE
	num_col.a = fade
	v.draw_string(v.font, badge_c + Vector2(-14, 5), str(p.num), HORIZONTAL_ALIGNMENT_CENTER, 28, 15, num_col)
	var tx := rect.position.x + 56.0
	var title := String(f["text"])
	var ts := 17
	var tw := v.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
	v.draw_string(v.font, Vector2(tx, rect.position.y + 25.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Color(col.r, col.g, col.b, fade))
	var who := "  •  %s  (%s)" % [p.short, T.short]
	v.draw_string(v.font, Vector2(tx + tw, rect.position.y + 25.0), who, HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - (tx + tw) - 10.0, 15, Color(0.95, 0.97, 1.0, fade))
	var metric := String(f.get("metric", ""))
	var detail := String(f.get("detail", ""))
	var sub := metric if detail == "" else (detail if metric == "" else "%s  ·  %s" % [metric, detail])
	if sub == "":
		sub = "Pha xử lý đẳng cấp"
	v.draw_string(v.font, Vector2(tx, rect.position.y + 46.0), sub, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 68.0, 13, Color(0.75, 0.84, 0.92, 0.92 * fade))

static func camera(v: PitchView) -> void:
	if not v.highlight_mode or not Cfg.FLAIR_CAMERA:
		return
	var focus := Vector2(Cfg.L, Cfg.W) * 0.5
	var amount := 0.0
	for f: Dictionary in v.m.fx:
		if f["kind"] != "flair" or ["loft_curve", "trivela_pass", "banana_pass", "banana_loft", "knuckle", "rising", "dipping", "finesse", "trivela", "chip"].has(f.get("sid", "")):
			continue
		var age := float(f["age"])
		var life := float(f.get("life", 1.5))
		var weight := smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(maxf(0.6, life - 0.65), life, age))
		if weight > amount:
			amount = weight
			focus = (f["p"] as MPlayer).pos
	if amount <= 0.001:
		return
	var base_origin := v.origin
	v.sc *= 1.0 + 0.14 * amount
	var centered := (v.size - Vector2(Cfg.L, Cfg.W) * v.sc) * 0.5
	var desired := v.size * 0.5 - focus * v.sc
	desired.x = clampf(desired.x, minf(centered.x, v.size.x - Cfg.L * v.sc), maxf(centered.x, 0.0))
	desired.y = clampf(desired.y, minf(centered.y, v.size.y - Cfg.W * v.sc), maxf(centered.y, 0.0))
	v.origin = base_origin.lerp(desired, amount)

## Cận cảnh dùng chính vị trí/độ cao hiện tại, không dựng lại hoặc làm chậm trận.
static func closeup(v: PitchView) -> void:
	if not v.highlight_mode or not Cfg.FLAIR_CLOSEUP:
		return
	var selected := {}
	for f: Dictionary in v.m.fx:
		if f["kind"] == "flair" and not ["loft_curve", "trivela_pass", "banana_pass", "banana_loft", "knuckle", "rising", "dipping", "finesse", "trivela", "chip"].has(f.get("sid", "")) and float(f["age"]) < float(f.get("life", 1.5)):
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
		if q.ground_t > 0.0:
			var gd := q.ground_dir
			if q.ground_kind == "slide" or q.ground_kind == "ankle":
				v.draw_line(pos - gd * r * 0.5, pos - gd * r * 2.5, Color(0.82, 0.72, 0.5, 0.55), r * 0.45)
			v.draw_set_transform(pos, gd.angle(), Vector2(1.55, 0.62))
			v.draw_circle(Vector2.ZERO, r, body.darkened(0.15))
			v.draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color(0.95, 0.98, 1.0, 0.75), 1.5, true)
			v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		else:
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
	var style_k := b.flight_style if ["knuckle", "rising", "dipping", "chip"].has(b.flight_style) else ("twin" if b.special == "twin" else "")
	if not v.highlight_mode or not Cfg.FLAIR_CLOSEUP or b.owner != null or style_k == "" or b.hist.size() < 2:
		return
	var is_lat := style_k == "knuckle" or style_k == "twin"
	var rect := Rect2(Vector2(18, v.size.y - 248), Vector2(340, 226))
	var col: Color = Specials.color_of("twinShot") if style_k == "twin" else (Specials.TRAIL[style_k] as Color if Specials.TRAIL.has(style_k) else color_of(style_k))
	var title_txt := ("TWIN SHOT!" if style_k == "twin" else String(BallStyles.NAMES[style_k]))
	var cue_txt := String({"rising": "↑ VÚT LÊN", "dipping": "↓ CẮM XUỐNG", "knuckle": "〰 LẮC NGANG", "chip": "⌒ LỐP QUA TM", "twin": "⚡ LẮC KÉP"}.get(style_k, ""))
	v.draw_style_box(UIK.sbox(Color("#101b29"), col.darkened(0.35), 8, 2, 0), rect)
	v.draw_string(v.font, rect.position + Vector2(12, 25), "%s • %s" % [title_txt, cue_txt], HORIZONTAL_ALIGNMENT_LEFT, 316, 15, col)
	var field := Rect2(rect.position + Vector2(10, 38), rect.size - Vector2(20, 48))
	v.draw_rect(field, Color("#225a36"))
	var max_z := 3.2
	for h: Vector3 in b.hist:
		max_z = maxf(max_z, h.z + 0.35)
	var distance := maxf(16.0, b.flight_origin.distance_to(b.target))
	var floor_y := field.end.y - 10.0
	var span_y := field.size.y - 25.0
	var span_x := field.size.x - 16.0
	var x0 := field.position.x + 8.0
	if is_lat:
		var cy_f := field.get_center().y
		v.draw_line(Vector2(x0, cy_f), Vector2(x0 + span_x, cy_f), Color(1, 1, 1, 0.24), 1.0)
		var rail_off := 0.5 * (field.size.y - 30) / 3.0
		for sg in [-1.0, 1.0]:
			v.draw_line(Vector2(x0, cy_f + rail_off * sg), Vector2(x0 + span_x, cy_f + rail_off * sg), Color(1, 1, 1, 0.09), 1.0)
	else:
		for mz: float in [1.0, 2.0]:
			var gy: float = floor_y - mz / max_z * span_y
			v.draw_line(Vector2(x0, gy), Vector2(x0 + span_x, gy), Color(1, 1, 1, 0.08), 1.0)
		# Vẽ khung thành (xà ngang 2.44m + lưới) ở mép phải và vị trí thủ môn
		var bar_y := floor_y - Cfg.GOAL_H / max_z * span_y
		var goal_x := x0 + span_x - 2.0
		v.draw_rect(Rect2(Vector2(goal_x - 8.0, bar_y), Vector2(10.0, floor_y - bar_y)), Color(1, 1, 1, 0.12))
		v.draw_line(Vector2(goal_x - 8.0, bar_y), Vector2(goal_x + 2.0, bar_y), Color(1, 1, 1, 0.85), 2.5)
		v.draw_line(Vector2(goal_x, bar_y), Vector2(goal_x, floor_y), Color(1, 1, 1, 0.85), 2.5)
		v.draw_string(v.font, Vector2(goal_x - 38.0, bar_y - 3.0), "2.44m", HORIZONTAL_ALIGNMENT_RIGHT, 38, 10, Color(1, 1, 1, 0.55))
		var gk_d := b.flight_origin.distance_to(b.flight_gk_pos)
		if gk_d > 1.0 and gk_d < distance:
			var gk_x := x0 + minf(gk_d / distance, 0.94) * span_x
			var gk_h := 1.85 / max_z * span_y
			v.draw_line(Vector2(gk_x, floor_y), Vector2(gk_x, floor_y - gk_h * 0.72), Color(0.95, 0.82, 0.3, 0.75), 3.0)
			v.draw_circle(Vector2(gk_x, floor_y - gk_h * 0.82), 4.0, Color(0.95, 0.82, 0.3, 0.85))
	var prev := Vector2.INF
	var last := Vector2.ZERO
	var base_y_ref := field.get_center().y if is_lat else floor_y
	for h: Vector3 in b.hist:
		var d := b.flight_origin.distance_to(Vector2(h.x, h.y))
		var y := floor_y - maxf(h.z, 0.0) / max_z * span_y
		if is_lat:
			var lateral := (Vector2(h.x, h.y) - b.flight_origin).cross(b.flight_axis)
			y = field.get_center().y - clampf(lateral, -1.5, 1.5) * (field.size.y - 30) / 3.0
		var point := Vector2(x0 + minf(d / distance, 1.0) * span_x, y)
		if prev != Vector2.INF:
			v.draw_colored_polygon(PackedVector2Array([Vector2(prev.x, base_y_ref), prev, point, Vector2(point.x, base_y_ref)]), Color(col.r, col.g, col.b, 0.14))
			v.draw_line(prev, point, Color(col.r, col.g, col.b, 0.90), 2.6, true)
		prev = point
		last = point
	v.draw_line(Vector2(field.position.x, floor_y), Vector2(field.end.x, floor_y), Color(1, 1, 1, 0.5), 1)
	v.draw_circle(last, 6.5, Color(0, 0, 0, 0.5))
	v.draw_circle(last, 4.5, Color.WHITE)
