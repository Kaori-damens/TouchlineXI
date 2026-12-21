class_name MenuScreen
extends Control

## Màn chọn đội: đội của bạn + đối thủ + thời lượng trận.

var main: Main
var pick := ["barca", "inter"]
var grids: Array = [null, null]
var team_scrolls: Array = [null, null]
var _scroll_positions := [0, 0]
const DURATIONS := [[120.0, "4 phút"], [180.0, "6 phút"], [300.0, "10 phút"]]

func setup(main_: Main) -> void:
	main = main_
	pick = [main.home_key, main.away_key]
	_build()

func _build() -> void:
	var first_build := team_scrolls[0] == null
	for side in 2:
		if is_instance_valid(team_scrolls[side]):
			_scroll_positions[side] = team_scrolls[side].scroll_vertical
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = UIK.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := UIK.label("TOUCHLINE XI", 54, UIK.ACCENT, true)
	UIK.place(title, Vector2(60, 30), Vector2(900, 70))
	add_child(title)
	var sub := UIK.label("Hai HLV máy đối đầu — tạo trận đấu, theo dõi series và chọn highlight để làm video.", 20, UIK.DIM)
	UIK.place(sub, Vector2(64, 100), Vector2(1700, 30))
	add_child(sub)
	DB.ensure()
	for side in 2:
		var t0 := "ĐỘI NHÀ (máy chỉ đạo)" if main.spectate else "ĐỘI CỦA BẠN"
		var lbl := UIK.label(t0 if side == 0 else "ĐỐI THỦ (máy chỉ đạo)", 24, UIK.TEXT if side == 0 else UIK.ORANGE, true)
		UIK.place(lbl, Vector2(60 + side * 930, 150), Vector2(800, 36))
		add_child(lbl)
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		UIK.place(scroll, Vector2(60 + side * 930, 196), Vector2(880, 514))
		add_child(scroll)
		team_scrolls[side] = scroll
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 12)
		g.add_theme_constant_override("v_separation", 6)
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(g)
		grids[side] = g
		for c in DB.clubs:
			var card := _card(c, side)
			g.add_child(card)
			if first_build and String(c["key"]) == String(pick[side]):
				scroll.call_deferred("ensure_control_visible", card)
		if not first_build:
			scroll.set_deferred("scroll_vertical", _scroll_positions[side])
	for side in 2:
		var id: String = main.home_coach if side == 0 else main.away_coach
		var card := CoachPicker.summary(id, _open_coaches.bind(side))
		card.name = "HomeCoach" if side == 0 else "AwayCoach"
		UIK.place(card, Vector2(60 + side * 930, 728), Vector2(880, 176))
		add_child(card)
	var series_btn := UIK.button("Series / Giải đấu", _open_series, UIK.PANEL2, 18)
	UIK.place(series_btn, Vector2(1480, 1010), Vector2(380, 44))
	add_child(series_btn)
	var desk_btn := UIK.button("Bàn dựng highlight", _last_highlights, UIK.PANEL2, 18)
	UIK.place(desk_btn, Vector2(1060, 1010), Vector2(400, 44))
	add_child(desk_btn)
	# Thời lượng
	var dl := UIK.label("Thời lượng trận (tốc độ ×1):", 18, UIK.DIM)
	UIK.place(dl, Vector2(60, 930), Vector2(300, 30))
	add_child(dl)
	var x := 330.0
	for d in DURATIONS:
		var b := UIK.button(String(d[1]), _set_dur.bind(float(d[0])), UIK.PANEL2, 18, is_equal_approx(Cfg.HALF_SECONDS, float(d[0])))
		UIK.place(b, Vector2(x, 924), Vector2(110, 40))
		add_child(b)
		x += 118.0
	var rp := UIK.button("📼  Xem lại trận", _open_replays, Color("#3a2f5c"), 18)
	rp.tooltip_text = "Dán mã trận (nút Copy trong trận / màn kết quả) hoặc chọn trận gần đây để xem lại y hệt"
	UIK.place(rp, Vector2(700, 924), Vector2(300, 40))
	add_child(rp)
	var note := UIK.label("Trận có thể tua ×2 / ×4 / ×8. Dữ liệu cầu thủ: thẻ eFootball (playstyle + skill làm trait).", 15, UIK.DIM)
	UIK.place(note, Vector2(60, 980), Vector2(1200, 26))
	add_child(note)
	var audio := CheckBox.new()
	audio.text = "Âm thanh sân"
	audio.button_pressed = Cfg.CONTENT_AUDIO
	audio.toggled.connect(func(on: bool) -> void: Cfg.CONTENT_AUDIO = on)
	UIK.place(audio, Vector2(60, 1020), Vector2(300, 38))
	add_child(audio)
	var camera := CheckBox.new()
	camera.text = "Camera nhấn skill"
	camera.button_pressed = Cfg.FLAIR_CAMERA
	camera.toggled.connect(func(on: bool) -> void: Cfg.FLAIR_CAMERA = on)
	UIK.place(camera, Vector2(370, 1020), Vector2(340, 38))
	add_child(camera)
	var closeup := CheckBox.new()
	closeup.text = "Cận cảnh skill"
	closeup.button_pressed = Cfg.FLAIR_CLOSEUP
	closeup.toggled.connect(func(on: bool) -> void: Cfg.FLAIR_CLOSEUP = on)
	UIK.place(closeup, Vector2(730, 1020), Vector2(300, 38))
	add_child(closeup)
	var sp := UIK.button("👁  Xem 2 HLV máy đấu nhau" if main.spectate else "🧑‍💼  Bạn chỉ đạo đội nhà", _toggle_spectate, UIK.PANEL2, 18, main.spectate)
	UIK.place(sp, Vector2(1060, 940), Vector2(400, 60))
	sp.tooltip_text = "Bấm để đổi: tự chỉ đạo đội của bạn, hoặc ngồi xem 2 HLV máy đấu nhau (máy tự chọn chiến thuật, thay người, chỉnh giờ nghỉ)."
	add_child(sp)
	var go := UIK.button(("Bắt đầu xem  ▶" if main.spectate else "Chiến thuật trước trận  ▶"), _go, Color("#1d6b4f"), 24)
	UIK.place(go, Vector2(1480, 940), Vector2(380, 60))
	add_child(go)

func _card(c: Dictionary, side: int) -> Control:
	var key := String(c["key"])
	var selected := String(pick[side]) == key
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(280, 106)
	UIK.style_button(b, UIK.PANEL2, selected)
	b.pressed.connect(func() -> void:
		pick[side] = key
		_build())
	var col1 := Color(String(c["c1"]))
	var col2 := Color(String(c["c2"]))
	var stripe := ColorRect.new()
	stripe.color = col1
	UIK.place(stripe, Vector2(10, 8), Vector2(14, 90))
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(stripe)
	var s2 := ColorRect.new()
	s2.color = col2
	UIK.place(s2, Vector2(24, 8), Vector2(6, 90))
	s2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(s2)
	var tac: Dictionary = c["tac"]
	var players: Array = c["players"]
	var sum := 0.0
	for p in players:
		sum += float(p["ovr"])
	var stars: Array = []
	var sorted_p := players.duplicate()
	sorted_p.sort_custom(func(a: Dictionary, bb: Dictionary) -> bool: return int(a["ovr"]) > int(bb["ovr"]))
	for i in 3:
		stars.append(DB.short_name(String(sorted_p[i]["name"])))
	var v := UIK.vbox(0)
	UIK.place(v, Vector2(42, 4), Vector2(236, 98))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var n := UIK.label(String(c["name"]), 20, UIK.TEXT, true)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	# Hạng trình độ theo OVR trung bình (CLB hư cấu ghi chú riêng)
	var avg := sum / players.size()
	var tier := "Siêu sao" if avg >= 90.0 else ("Mạnh" if avg >= 82.0 else ("Khá" if avg >= 75.0 else "Trung bình"))
	var tcol := UIK.GOLD if avg >= 90.0 else (UIK.ACCENT if avg >= 82.0 else (UIK.BLUE if avg >= 75.0 else UIK.ORANGE))
	if bool(c.get("national", false)):
		var legends := 0
		for p: Dictionary in players:
			if not bool(p.get("loan", false)): legends += 1
		tier = "Huyền thoại (max cấp)" if legends >= 12 else "Tuyển chọn (max cấp)"
	var tag := " · hư cấu" if bool(c.get("fictional", false)) else ""
	var tl := UIK.label("OVR %.1f · %s%s" % [avg, tier, tag], 15, tcol, true)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tl)
	for txt in ["%s · %s" % [String(Tac.STYLES[String(tac["style"])]["vi"]), String(Tac.FORMATIONS[String(tac["fm"])]["name"])], ", ".join(stars)]:
		var l := UIK.label(txt, 15, UIK.DIM)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.clip_text = true
		v.add_child(l)
	if selected:
		var tick := UIK.label("✔", 24, UIK.ACCENT, true)
		UIK.place(tick, Vector2(248, 2), Vector2(30, 30))
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tick)
	return b

# ─── Xem lại trận ─────────────────────────────────────────────────────────────

var _rp_overlay: Control = null
var _rp_input: LineEdit
var _rp_msg: Label
var _rp_go: Button
var _rp_pending := {}

func _open_replays() -> void:
	if _rp_overlay != null:
		return
	_rp_pending = {}
	_rp_overlay = Control.new()
	_rp_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rp_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_rp_overlay.add_child(dim)
	var pnl := UIK.panel()
	UIK.place(pnl, Vector2(330, 90), Vector2(1260, 880))
	_rp_overlay.add_child(pnl)
	var v := UIK.vbox(10)
	pnl.add_child(v)
	v.add_child(UIK.label("📼  XEM LẠI TRẬN", 28, UIK.ACCENT, true))
	var row := UIK.hbox(10)
	v.add_child(row)
	_rp_input = LineEdit.new()
	_rp_input.placeholder_text = "Dán mã trận, vd TXI-barca-atletico-123456789-300-s  (hoặc chỉ số seed → dùng 2 đội đang chọn)"
	_rp_input.custom_minimum_size = Vector2(980, 44)
	_rp_input.add_theme_font_size_override("font_size", 18)
	_rp_input.text_submitted.connect(func(_t: String) -> void: _replay_from_input())
	_rp_input.text_changed.connect(func(_t: String) -> void:
		_rp_pending = {}
		_rp_go.text = "▶  Xem")
	row.add_child(_rp_input)
	_rp_go = UIK.button("▶  Xem", _replay_from_input, Color("#1d6b4f"), 18)
	_rp_go.custom_minimum_size = Vector2(200, 44)
	row.add_child(_rp_go)
	_rp_msg = UIK.wrap_label("Trận xem 2 HLV máy: mã trận là đủ để xem lại y hệt. Trận bạn tự chỉ đạo: diễn biến y hệt khi xem từ danh sách bên dưới (máy này lưu lại mọi lần bạn đổi chiến thuật / thay người).", 15, UIK.DIM, 1200.0)
	v.add_child(_rp_msg)
	v.add_child(UIK.label("TRẬN GẦN ĐÂY", 16, UIK.DIM, true))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1220, 560)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var lst := UIK.vbox(6)
	lst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lst)
	var recs := Replays.load_all()
	if recs.is_empty():
		lst.add_child(UIK.label("Chưa có trận nào — đá xong 1 trận là trận đó vào đây.", 16, UIK.DIM))
	for r: Dictionary in recs:
		lst.add_child(_replay_row(r))
	var close := UIK.button("Đóng", _close_replays, UIK.PANEL2, 18)
	close.custom_minimum_size = Vector2(160, 44)
	v.add_child(close)
	_rp_input.grab_focus()

func _replay_row(r: Dictionary) -> Control:
	var h := UIK.hbox(10)
	var names: Array = r.get("names", [r.get("home", "?"), r.get("away", "?")])
	var sc: Array = r.get("score", [0, 0])
	var dt := UIK.label(String(r.get("date", "")), 15, UIK.DIM)
	dt.custom_minimum_size.x = 120
	h.add_child(dt)
	var mt := UIK.label("%s  %d - %d  %s" % [names[0], int(sc[0]), int(sc[1]), names[1]], 18, UIK.TEXT, true)
	mt.custom_minimum_size.x = 520
	mt.clip_text = true
	h.add_child(mt)
	var mode := "👁 2 HLV máy" if bool(r.get("spectate", true)) else "🧑‍💼 Bạn chỉ đạo (%d thao tác)" % (r.get("cmds", []) as Array).size()
	var md := UIK.label("%s · %d'" % [mode, int(round(float(r.get("half", 300.0)) * 2.0 / 60.0))], 15, UIK.DIM)
	md.custom_minimum_size.x = 300
	h.add_child(md)
	var go := UIK.button("▶ Xem lại", func() -> void: _start_replay(r), Color("#1d6b4f"), 16)
	go.custom_minimum_size = Vector2(130, 36)
	h.add_child(go)
	var cp := UIK.button("📋", func() -> void: pass, UIK.PANEL2, 16)
	cp.tooltip_text = "Copy mã trận " + String(r.get("code", ""))
	cp.custom_minimum_size = Vector2(52, 36)
	cp.pressed.connect(func() -> void:
		Replays.copy(String(r.get("code", "")))
		cp.text = "✔")
	h.add_child(cp)
	return h

func _replay_from_input() -> void:
	var txt := _rp_input.text.strip_edges()
	if not _rp_pending.is_empty():
		_start_replay(_rp_pending)
		return
	var rec := Replays.parse(txt)
	if rec.is_empty() and txt.is_valid_int():
		rec = {"home": String(pick[0]), "away": String(pick[1]), "seed": int(txt), "half": Cfg.HALF_SECONDS, "spectate": main.spectate}
		rec["code"] = Replays.code_of(String(pick[0]), String(pick[1]), int(txt), Cfg.HALF_SECONDS, main.spectate)
	if rec.is_empty():
		_rp_msg.text = "⚠ Mã không hợp lệ. Định dạng: TXI-<đội nhà>-<đội khách>-<seed>-<giây mỗi hiệp>-<s|c> (nút Copy trong trận / màn kết quả)."
		_rp_msg.add_theme_color_override("font_color", UIK.ORANGE)
		return
	var full := Replays.find(String(rec["code"]))
	if not full.is_empty():
		_start_replay(full)
		return
	if not bool(rec["spectate"]):
		# Trận bạn chỉ đạo mà máy này không có nhật ký thao tác → bấm lần 2 để vẫn xem (đội bạn đứng yên chiến thuật ban đầu)
		_rp_pending = rec
		_rp_go.text = "▶  Vẫn xem"
		_rp_msg.text = "⚠ Trận bạn chỉ đạo nhưng máy này không có nhật ký thao tác — diễn biến sẽ khác bản gốc từ lần đổi chiến thuật / thay người đầu tiên. Bấm \"Vẫn xem\" để tiếp tục."
		_rp_msg.add_theme_color_override("font_color", UIK.ORANGE)
		return
	_start_replay(rec)

func _start_replay(rec: Dictionary) -> void:
	if not main.start_replay(rec):
		_rp_msg.text = "⚠ Không mở được trận (đội không còn trong dữ liệu?)."
		_rp_msg.add_theme_color_override("font_color", UIK.ORANGE)

func _close_replays() -> void:
	if _rp_overlay != null:
		_rp_overlay.queue_free()
		_rp_overlay = null

func _toggle_spectate() -> void:
	main.spectate = not main.spectate
	_build()

func _set_dur(d: float) -> void:
	Cfg.HALF_SECONDS = d
	_build()

func _go() -> void:
	main.active_series.clear()
	main.home_key = String(pick[0])
	main.away_key = String(pick[1])
	main.show_prematch()

func _open_coaches(side: int) -> void:
	var picker := CoachPicker.new()
	picker.name = "CoachPicker"
	add_child(picker)
	picker.setup(main.home_coach if side == 0 else main.away_coach, "ĐỘI NHÀ" if side == 0 else "ĐỘI KHÁCH")
	picker.chosen.connect(_choose_coach.bind(side))

func _choose_coach(id: String, side: int) -> void:
	if side == 0:
		main.home_coach = id
	else:
		main.away_coach = id
	_build()

func _last_highlights() -> void:
	var all := Replays.load_all()
	if not all.is_empty():
		main.show_highlights(all[0], all[0].get("highlights", []))
	else:
		main.show_highlights({"code": "Chưa có trận"}, [])

func _open_series() -> void:
	main.home_key = String(pick[0])
	main.away_key = String(pick[1])
	main.show_series()
