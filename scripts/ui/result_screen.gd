class_name ResultScreen
extends Control

## Màn kết quả: tỉ số, người ghi bàn, thống kê chiến thuật, điểm cầu thủ, trait đã kích hoạt.

var main: Main
var m: Match
var user := 0
var tab := 0
var body: Control

func setup(main_: Main, match_: Match, user_team: int) -> void:
	main = main_
	m = match_
	user = user_team
	_rebuild()

func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = UIK.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var x := 1180.0
	for i in 2:
		var b := UIK.button([I18n.t("Tổng quan", "Overview"), I18n.t("Phân tích chiến thuật", "Tactical Analysis")][i], _set_tab.bind(i), UIK.PANEL2, 18, tab == i)
		UIK.place(b, Vector2(x, 30), Vector2(240 if i == 1 else 160, 46))
		add_child(b)
		x += 250.0 if i == 0 else 0.0
	var again := UIK.button(I18n.t("↻ Đá lại", "↻ Rematch"), main.show_prematch, UIK.PANEL2, 18)
	UIK.place(again, Vector2(1665, 30), Vector2(125, 46))
	add_child(again)
	var menu := UIK.button("Menu", main.show_menu, UIK.PANEL2, 18)
	UIK.place(menu, Vector2(1800, 30), Vector2(100, 46))
	add_child(menu)
	var desk := UIK.button(I18n.t("Bàn dựng highlight", "Highlight Desk"), _open_desk, UIK.PANEL2, 16)
	UIK.place(desk, Vector2(850, 30), Vector2(210, 44))
	add_child(desk)
	var series_btn := UIK.button("Series", main.show_series, UIK.PANEL2, 16)
	UIK.place(series_btn, Vector2(1070, 30), Vector2(100, 44))
	add_child(series_btn)
	# Mã trận + Copy (dán vào "Xem lại trận" ở màn hình chính)
	if m.code != "":
		var cr := UIK.hbox(8)
		UIK.place(cr, Vector2(1250, 84), Vector2(650, 34))
		add_child(cr)
		var cl := UIK.label((I18n.t("📼 Xem lại · ", "📼 Replay · ") if m.replay else "") + I18n.t("Mã trận: ", "Match Code: ") + m.code, 15, UIK.GOLD)
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cr.add_child(cl)
		var cb := UIK.button("📋 Copy", func() -> void: pass, UIK.PANEL2, 15)
		cb.pressed.connect(func() -> void:
			Replays.copy(m.code)
			cb.text = I18n.t("✔ Đã copy", "✔ Copied"))
		cr.add_child(cb)
	if tab == 0:
		_build()
	else:
		_analysis()

func _set_tab(i: int) -> void:
	tab = i
	_rebuild()

func _build() -> void:
	var H: MTeam = m.teams[0]
	var A: MTeam = m.teams[1]
	var res := "DRAW"
	var me: MTeam = m.teams[user]
	var op: MTeam = m.teams[1 - user]
	if me.score > op.score:
		res = "WIN"
	elif me.score < op.score:
		res = "LOSS"
	var res_txt := I18n.t("HOÀ", "DRAW") if res == "DRAW" else (I18n.t("THẮNG", "WIN") if res == "WIN" else I18n.t("THUA", "LOSS"))
	var title := UIK.label(I18n.t("KẾT THÚC TRẬN", "FULL TIME") if main.spectate else I18n.tf("KẾT THÚC TRẬN — %s", "FULL TIME — %s", [res_txt]), 30, UIK.ACCENT if res == "WIN" else (UIK.RED if res == "LOSS" else UIK.GOLD), true)
	UIK.place(title, Vector2(60, 24), Vector2(900, 44))
	add_child(title)
	var score := UIK.label("%s  %d - %d  %s" % [H.name, H.score, A.score, A.name], 44, Color.WHITE, true)
	UIK.place(score, Vector2(60, 70), Vector2(1400, 60))
	add_child(score)
	# Người ghi bàn
	var gl := UIK.vbox(2)
	UIK.place(gl, Vector2(60, 136), Vector2(900, 140))
	add_child(gl)
	for e in m.events:
		if String(e["kind"]) == "goal":
			gl.add_child(UIK.label("%s  %s" % [String(e["min"]), String(e["text"])], 17, m.teams[int(e["team"])].c1.lightened(0.4)))
	# Thống kê đội
	var sp := UIK.panel()
	UIK.place(sp, Vector2(60, 290), Vector2(620, 700))
	add_child(sp)
	var sv := UIK.vbox(5)
	sp.add_child(sv)
	var hdr := UIK.hbox(0)
	sv.add_child(hdr)
	var hl := UIK.label(H.short, 18, StatCompare.team_col(H), true)
	hl.custom_minimum_size.x = 200
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hdr.add_child(hl)
	var ht := UIK.label(I18n.t("THỐNG KÊ", "STATS"), 15, UIK.DIM, true)
	ht.custom_minimum_size.x = 196
	ht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_child(ht)
	hdr.add_child(UIK.label(A.short, 18, StatCompare.team_col(A), true))
	sv.add_child(UIK.label(I18n.tf("Lối chơi: %s  ·  %s", "Style: %s  ·  %s", [I18n.style_name(String(H.tac["style"])), I18n.style_name(String(A.tac["style"]))]), 14, UIK.DIM))
	for d: Dictionary in StatCompare.rows(m, true):
		var row := StatCompare.Row.new(Vector2(596, 26), 16, 196.0)
		row.set_data(d, StatCompare.team_col(H), StatCompare.team_col(A))
		sv.add_child(row)
	var kd := StatCompare.key_diffs(m, 3)
	if not kd.is_empty():
		sv.add_child(UIK.label(I18n.t("ĐIỂM KHÁC BIỆT", "KEY DIFFERENCES"), 15, UIK.GOLD, true))
		for s in kd:
			sv.add_child(UIK.wrap_label("• " + String(s), 15, UIK.TEXT, 590.0))
	# Điểm cầu thủ
	var motm: MPlayer = null
	for t in 2:
		var T: MTeam = m.teams[t]
		var pp := UIK.panel()
		UIK.place(pp, Vector2(700 + t * 410, 136), Vector2(400, 854))
		add_child(pp)
		var v := UIK.vbox(2)
		pp.add_child(v)
		v.add_child(UIK.label(I18n.tf("%s — ĐIỂM CẦU THỦ", "%s — PLAYER RATINGS", [T.short]), 17, T.c1.lightened(0.4), true))
		var used: Array = []
		for p: MPlayer in T.squad:
			if p.used:
				used.append(p)
				if motm == null or p.rating > motm.rating:
					motm = p
		used.sort_custom(func(a: MPlayer, b: MPlayer) -> bool: return a.rating > b.rating)
		for p: MPlayer in used:
			var h := UIK.hbox(6)
			var rl := UIK.label("%.1f" % p.rating, 17, UIK.rating_color(p.rating), true)
			rl.custom_minimum_size.x = 40
			h.add_child(rl)
			var pos := UIK.label(p.role if p.slot >= 0 else String(p.d["pos"]), 13, UIK.BLUE)
			pos.custom_minimum_size.x = 38
			h.add_child(pos)
			var extra := ""
			if int(p.st["g"]) > 0:
				extra += " ⚽×%d" % int(p.st["g"])
			if int(p.st["a"]) > 0:
				extra += " 🅰×%d" % int(p.st["a"])
			if p.sub_min > 0:
				extra += I18n.tf(" (vào %d')", " (on %d')", [p.sub_min])
			if p.subbed_off:
				extra += " ↓"
			var nl := UIK.label(p.short + extra, 15, UIK.TEXT)
			nl.clip_text = true
			nl.custom_minimum_size.x = 250
			h.add_child(nl)
			h.add_child(UIK.label("%d'" % int(p.st["min"]), 13, UIK.DIM))
			v.add_child(h)
	# Trait đã kích hoạt + cầu thủ xuất sắc
	var tp := UIK.panel()
	UIK.place(tp, Vector2(1530, 136), Vector2(360, 854))
	add_child(tp)
	var tv := UIK.vbox(4)
	tp.add_child(tv)
	if motm != null:
		tv.add_child(UIK.label(I18n.t("CẦU THỦ XUẤT SẮC", "MAN OF THE MATCH"), 17, UIK.GOLD, true))
		tv.add_child(UIK.label("%s (%s) — %.1f" % [motm.name, m.teams[motm.team].short, motm.rating], 18, UIK.TEXT, true))
	tv.add_child(UIK.label(" ", 6))
	tv.add_child(UIK.label(I18n.t("DẪN ĐẦU TỪNG HẠNG MỤC", "MATCH LEADERS"), 17, UIK.ACCENT, true))
	for ld in StatCompare.leaders(m):
		var lp: MPlayer = ld[1]
		var lh := UIK.hbox(6)
		var lc := UIK.label(String(ld[0]), 14, UIK.DIM)
		lc.custom_minimum_size.x = 150
		lh.add_child(lc)
		var ln := UIK.label("%s ×%d" % [lp.short, int(ld[2])], 15, StatCompare.team_col(m.teams[lp.team]), true)
		ln.clip_text = true
		ln.custom_minimum_size.x = 170
		lh.add_child(ln)
		tv.add_child(lh)
	tv.add_child(UIK.label(" ", 6))
	tv.add_child(UIK.label(I18n.t("TRAIT ĐÃ TẠO KHÁC BIỆT", "IMPACTFUL TRAITS"), 17, UIK.PURPLE, true))
	var agg := {}
	for T: MTeam in m.teams:
		for p: MPlayer in T.squad:
			var tfx: Dictionary = p.st.get("tfx", {})
			for k in tfx:
				var key := "%s|%s" % [String(k), p.short]
				agg[key] = int(agg.get(key, 0)) + int(tfx[k])
	var keys := agg.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(agg[a]) > int(agg[b]))
	if keys.is_empty():
		tv.add_child(UIK.label(I18n.t("(chưa có)", "(none)"), 15, UIK.DIM))
	for i in mini(16, keys.size()):
		var parts := String(keys[i]).split("|")
		tv.add_child(UIK.label("%s — %s ×%d" % [Traits.name_of(parts[0]), parts[1], int(agg[keys[i]])], 15, UIK.TEXT))


# ─── Tab phân tích: bản đồ nhiệt + vị trí trung bình ──────────────────────────

func _analysis() -> void:
	var title := UIK.label(I18n.t("PHÂN TÍCH CHIẾN THUẬT — mọi sơ đồ quay về hướng tấn công sang phải", "TACTICAL ANALYSIS — both teams shown attacking right →"), 26, UIK.ACCENT, true)
	UIK.place(title, Vector2(40, 30), Vector2(1100, 44))
	add_child(title)
	var heads := [
		I18n.t("Khu vực cầm bóng (bản đồ nhiệt)", "Possession Heatmap"),
		I18n.t("Vị trí trung bình khi CÓ bóng", "Avg Positions (IN Possession)"),
		I18n.t("Vị trí trung bình khi KHÔNG bóng", "Avg Positions (OUT of Possession)"),
	]
	for t in 2:
		var T: MTeam = m.teams[t]
		var y := 96.0 + t * 482.0
		var nl := UIK.label("%s — %s · %s" % [T.name, I18n.style_name(String(T.tac["style"])), String(Tac.FORMATIONS[String(T.tac["fm"])]["name"])], 20, T.c1.lightened(0.35), true)
		UIK.place(nl, Vector2(40, y), Vector2(1200, 30))
		add_child(nl)
		for k in 3:
			var hl := UIK.label(heads[k], 15, UIK.DIM)
			UIK.place(hl, Vector2(40 + k * 620, y + 32), Vector2(600, 24))
			add_child(hl)
			var f := MiniField.new()
			f.setup(m, t, k)
			UIK.place(f, Vector2(40 + k * 620, y + 58), Vector2(600, 400))
			add_child(f)


## Sân ngang nhỏ: bản đồ nhiệt / vị trí trung bình.
class MiniField extends Control:
	var m: Match
	var t := 0
	var kind := 0
	func setup(match_: Match, team: int, k: int) -> void:
		m = match_
		t = team
		kind = k
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var pad := 10.0
		var sc := minf((size.x - pad * 2.0) / Cfg.L, (size.y - pad * 2.0) / Cfg.W)
		var o := Vector2((size.x - Cfg.L * sc) * 0.5, (size.y - Cfg.W * sc) * 0.5)
		var W := func(f: float, yl: float) -> Vector2: return o + Vector2(f, yl + Cfg.CY) * sc
		draw_rect(Rect2(o, Vector2(Cfg.L, Cfg.W) * sc), Color("#1f5a2c"))
		var T: MTeam = m.teams[t]
		if kind == 0:
			var h: PackedFloat32Array = m.heat[t]
			var mx := 0.001
			for v in h:
				mx = maxf(mx, v)
			var cw := Cfg.L / Match.HEAT_W * sc
			var ch := Cfg.W / Match.HEAT_H * sc
			for cy in Match.HEAT_H:
				for cx in Match.HEAT_W:
					var v := h[cy * Match.HEAT_W + cx] / mx
					if v <= 0.02:
						continue
					var col := Color(1.0, 0.85 - v * 0.6, 0.1, 0.12 + v * 0.75)
					draw_rect(Rect2(o + Vector2(cx * cw, cy * ch), Vector2(cw, ch)), col)
		var lc := Color(1, 1, 1, 0.6)
		draw_rect(Rect2(o, Vector2(Cfg.L, Cfg.W) * sc), lc, false, 1.5)
		draw_line(W.call(Cfg.L * 0.5, -Cfg.CY), W.call(Cfg.L * 0.5, Cfg.CY), lc, 1.5)
		draw_arc(W.call(Cfg.L * 0.5, 0.0), 9.15 * sc, 0, TAU, 32, lc, 1.5)
		draw_rect(Rect2(W.call(0.0, -Cfg.BOX_HALF), Vector2(Cfg.BOX_D, Cfg.BOX_HALF * 2.0) * sc), lc, false, 1.5)
		draw_rect(Rect2(W.call(Cfg.L - Cfg.BOX_D, -Cfg.BOX_HALF), Vector2(Cfg.BOX_D, Cfg.BOX_HALF * 2.0) * sc), lc, false, 1.5)
		var font := ThemeDB.fallback_font
		draw_string(font, o + Vector2(Cfg.L * sc - 90, 18), I18n.t("Tấn công ➜", "Attack ➜"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.7))
		if kind == 0:
			return
		# Vị trí trung bình
		var idx := 0 if kind == 1 else 2
		var line_sum := 0.0
		var line_n := 0
		for p: MPlayer in T.squad:
			if not m.avgpos.has(p):
				continue
			var a: Array = m.avgpos[p]
			var n := int(a[idx + 1])
			if n < 40:
				continue
			var q: Vector2 = (a[idx] as Vector2) / float(n)
			var pos: Vector2 = W.call(q.x, q.y)
			var r := 12.0
			var body := T.c1 if not p.is_gk else Color("#f2c94c")
			draw_circle(pos, r, body)
			draw_arc(pos, r, 0, TAU, 20, T.c2, 2.0)
			var tc := Color.BLACK if body.get_luminance() > 0.55 else Color.WHITE
			draw_string(font, pos + Vector2(-r, 5), str(p.num), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 13, tc)
			draw_string(font, pos + Vector2(-50, r + 13), p.short, HORIZONTAL_ALIGNMENT_CENTER, 100, 12, Color(1, 1, 1, 0.85))
			if p.group() == "DF" and p.slot >= 0 or (p.subbed_off and String(Tac.ROLE_GROUP.get(String(p.d["pos"]), "")) == "DF"):
				line_sum += q.x
				line_n += 1
		if line_n > 0:
			var lf := line_sum / line_n
			var a2: Vector2 = W.call(lf, -Cfg.CY)
			var b2: Vector2 = W.call(lf, Cfg.CY)
			var yy := a2.y
			while yy < b2.y:
				draw_line(Vector2(a2.x, yy), Vector2(a2.x, minf(yy + 6, b2.y)), Color(1, 0.9, 0.3, 0.85), 2.0)
				yy += 12.0
			draw_string(font, Vector2(a2.x + 4, b2.y - 6), I18n.tf("Hàng thủ TB %.0f m", "Avg Line %.0f m", [lf]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.9, 0.3))

func _open_desk() -> void:
	var rec := Replays.record_of(main, m)
	main.show_highlights(rec, rec["highlights"])
