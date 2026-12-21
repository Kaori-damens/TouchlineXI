class_name MatchScreen
extends Control

## Màn trận đấu: sân 2D + bảng tỉ số + danh sách 2 đội (thể lực/điểm) + bình luận + thống kê.
## Người chơi KHÔNG điều khiển cầu thủ — chỉ: tạm dừng, tua nhanh, chiến thuật, thay người.

var main: Main
var m: Match
var user := 0
var pv: PitchView
var speed := 1.0
var paused := false
var acc := 0.0
var lbl_score: Label
var lbl_clock: Label
var lbl_star: Label
var lbl_home: Label
var lbl_away: Label
var poss_bar: UIK.Bar
var lists: Array = [null, null]
var feed: VBoxContainer
var stats_box: VBoxContainer
var stat_rows: Array = []        # StatCompare.Row trên HUD (tạo 1 lần, cập nhật số)
var speed_btns: Array = []
var overlay: Control = null
var card_pop: PlayerCard = null
var _last_ev := -1
var _tick_ui := 0.0
var btn_tac: Button
var btn_layer: Button
var btn_names: Button
var _subs_seen := [0, 0]
var spectate := false
var view_team := 0
var _list_keys := ["", ""]
var _list_rows: Array = [[], []]
var _tick_card := 0.0
var _last_perf_log := -10000
var performance_log_path := "user://performance.log"

const MAX_CATCHUP_TICKS := 60
const FRAME_SIM_BUDGET_USEC := 8000

const TOP := 66.0
const SIDE := 270.0
const BOTTOM := 182.0

func setup(main_: Main, match_: Match, user_team: int) -> void:
	main = main_
	m = match_
	user = user_team
	_build()
	var audio := MatchAudio.new()
	add_child(audio)
	audio.setup(m)
	if not main.preview_context.is_empty():
		var back := UIK.button(I18n.t("← Bàn dựng", "← Desk"), main.end_preview, UIK.PANEL2, 18)
		UIK.place(back, Vector2(1480, 70), Vector2(160, 42))
		add_child(back)

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = UIK.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	pv = PitchView.new()
	UIK.place(pv, Vector2(SIDE, TOP), Vector2(1920 - SIDE * 2, 1080 - TOP - BOTTOM))
	pv.m = m
	pv.highlight_mode = not main.preview_context.is_empty()
	pv.gui_input.connect(_pitch_input)
	add_child(pv)
	_build_top()
	for t in 2:
		var p := UIK.panel(UIK.PANEL)
		UIK.place(p, Vector2(0 if t == 0 else 1920 - SIDE, TOP), Vector2(SIDE, 1080 - TOP))
		add_child(p)
		var v := UIK.vbox(3)
		p.add_child(v)
		lists[t] = v
	_build_bottom()
	_refresh_lists()

func _build_top() -> void:
	var top := ColorRect.new()
	top.color = Color("#0e1726")
	UIK.place(top, Vector2.ZERO, Vector2(1920, TOP))
	add_child(top)
	var H: MTeam = m.teams[0]
	var A: MTeam = m.teams[1]
	_crest(Vector2(560, 14), H)
	lbl_home = UIK.label(H.name, 26, UIK.TEXT, true)
	lbl_home.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIK.place(lbl_home, Vector2(200, 14), Vector2(350, 40))
	add_child(lbl_home)
	lbl_score = UIK.label("0 - 0", 34, Color.WHITE, true)
	lbl_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIK.place(lbl_score, Vector2(610, 8), Vector2(150, 44))
	add_child(lbl_score)
	_crest(Vector2(770, 14), A)
	lbl_away = UIK.label(A.name, 26, UIK.TEXT, true)
	UIK.place(lbl_away, Vector2(820, 14), Vector2(350, 40))
	add_child(lbl_away)
	lbl_clock = UIK.label("0'", 26, UIK.ACCENT, true)
	UIK.place(lbl_clock, Vector2(40, 14), Vector2(140, 40))
	add_child(lbl_clock)
	if m.has_bluelock:
		# Dành chỗ cho cả hai đồng hồ khi hai Master vào sân cùng lúc.
		var dual := H.anime_series == "blue_lock" and A.anime_series == "blue_lock"
		var clock_width := 374.0 if dual else 292.0
		lbl_star = UIK.label("", 13 if dual else 14, Color("#FFD633"), true)
		lbl_star.add_theme_stylebox_override("normal", UIK.sbox(Color("#302716"), Color("#A58428"), 13, 1, 5))
		lbl_star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_star.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_star.visible = false
		UIK.place(lbl_star, Vector2(10, 34), Vector2(clock_width, 27))
		add_child(lbl_star)
		UIK.place(lbl_clock, Vector2(10, 0), Vector2(clock_width, 33))
		lbl_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_clock.add_theme_font_size_override("font_size", 22)
		lbl_home.position.x = clock_width + 18.0
		for team_label: Label in [lbl_home, lbl_away]:
			var width := UIK.bold().get_string_size(team_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			var limit := 532.0 - clock_width if team_label == lbl_home else 280.0
			team_label.add_theme_font_size_override("font_size", mini(26, floori(26.0 * limit / maxf(width, 1.0))))
			team_label.size.x = limit
	poss_bar = UIK.Bar.new(0.5, H.c1, Vector2(150, 6))
	poss_bar.bg = A.c1
	UIK.place(poss_bar, Vector2(610, 54), Vector2(150, 6))
	add_child(poss_bar)
	var x := 1110.0
	for sp in [0.0, 1.0, 2.0, 4.0, 8.0]:
		var txt := "⏸" if sp == 0.0 else "×%d" % int(sp)
		var b := UIK.button(txt, _set_speed.bind(sp), UIK.PANEL2, 18, sp == speed)
		UIK.place(b, Vector2(x, 14), Vector2(58, 40))
		add_child(b)
		speed_btns.append([sp, b])
		x += 62.0
	btn_tac = UIK.button(I18n.t("📋 Xem chiến thuật 2 đội", "📋 Inspect Both Tactics") if spectate else I18n.t("📋 Chiến thuật / Thay người", "📋 Tactics / Subs"), _open_tactics, Color("#1d4d3c"), 18)
	UIK.place(btn_tac, Vector2(1426, 12), Vector2(300, 44))
	add_child(btn_tac)
	btn_layer = UIK.button(I18n.t("Phân tích", "Overlay"), _toggle_layer, UIK.PANEL2, 15, pv.show_tactics)
	UIK.place(btn_layer, Vector2(1736, 6), Vector2(90, 27))
	add_child(btn_layer)
	btn_names = UIK.button(I18n.t("Tên", "Names"), _toggle_names, UIK.PANEL2, 15, pv.show_names)
	UIK.place(btn_names, Vector2(1830, 6), Vector2(80, 27))
	var hint := UIK.label(I18n.t("Bấm cầu thủ để xem", "Click player to inspect"), 12, UIK.DIM)
	UIK.place(hint, Vector2(1740, 40), Vector2(170, 20))
	add_child(hint)
	add_child(btn_names)
	(speed_btns[0][1] as Button).tooltip_text = I18n.t("Tạm dừng / tiếp tục (phím Space)", "Pause / Resume (Space)")

## Nút copy mã trận (đổi chữ "✔ Đã copy" 1.5 s).
func copy_button(code: String) -> Button:
	var b := UIK.button("📋 Copy", func() -> void: pass, UIK.PANEL2, 13)
	b.custom_minimum_size = Vector2(80, 22)
	b.tooltip_text = I18n.t("Copy mã trận — dán vào \"Xem lại trận\" ở màn hình chính để xem lại y hệt", "Copy match code — paste in Replays on main menu to replay identically")
	b.pressed.connect(func() -> void:
		Replays.copy(code)
		b.text = I18n.t("✔ Đã copy", "✔ Copied")
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if is_instance_valid(b):
				b.text = "📋 Copy"))
	return b

func _crest(pos: Vector2, T: MTeam) -> void:
	var c := ColorRect.new()
	c.color = T.c1
	UIK.place(c, pos, Vector2(34, 40))
	add_child(c)
	var s := ColorRect.new()
	s.color = T.c2
	UIK.place(s, pos + Vector2(12, 0), Vector2(10, 40))
	add_child(s)

func _build_bottom() -> void:
	var bp := UIK.panel(UIK.PANEL)
	UIK.place(bp, Vector2(SIDE, 1080 - BOTTOM), Vector2(1920 - SIDE * 2, BOTTOM))
	add_child(bp)
	var h := UIK.hbox(16)
	bp.add_child(h)
	var fv := UIK.vbox(2)
	fv.custom_minimum_size = Vector2(900, 160)
	h.add_child(fv)
	var head := UIK.hbox(8)
	fv.add_child(head)
	var hl := UIK.label(I18n.t("BÌNH LUẬN", "COMMENTARY"), 14, UIK.DIM, true)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	if m.code != "":
		head.add_child(UIK.label((I18n.t("📼 Đang xem lại · ", "📼 Replay · ") if m.replay else "") + I18n.t("Mã trận: ", "Code: ") + m.code, 13, UIK.GOLD if m.replay else UIK.DIM))
		head.add_child(copy_button(m.code))
	feed = UIK.vbox(1)
	fv.add_child(feed)
	for i in 6:
		var line := UIK.label("", 16)
		line.clip_text = true
		line.custom_minimum_size.x = 850
		line.visible = false
		feed.add_child(line)
	stats_box = UIK.vbox(0)
	h.add_child(stats_box)
	for i in StatCompare.rows(m, false).size():
		var r := StatCompare.Row.new(Vector2(440, 21), 14, 124.0)
		stats_box.add_child(r)
		stat_rows.append(r)

# ─── Vòng lặp ─────────────────────────────────────────────────────────────────

func _process(dt: float) -> void:
	if m == null or m.disposed:
		return
	if not main.preview_context.is_empty() and (m.time >= float(main.preview_context["until"]) or m.phase == Match.FULLTIME):
		paused = true
		return
	# Chốt an toàn: không còn bảng nào mở mà trận vẫn đang nghỉ giữa hiệp → sang hiệp 2 (trước đây có đường làm trận treo)
	if overlay == null and m.phase == Match.HALFTIME and m.pause_request == "":
		m.start_second_half()
	if overlay == null and not paused and m.phase != Match.FULLTIME:
		# Tuyệt chiêu vừa tung: phát chậm (chỉ hình — trận vẫn đá đúng từng bước)
		var slow := 1.0
		if Cfg.SPECIALS and m.time < m.slowmo_until:
			slow = lerpf(1.0, Cfg.SP_SLOWMO, clampf((m.slowmo_until - m.time) / 0.4, 0.0, 1.0))
		# Giữ tick cố định, giới hạn phần chạy bù để khựng một lần không gây nghẽn dây chuyền.
		acc = minf(acc + minf(dt, 0.25) * speed * slow, Cfg.DT * MAX_CATCHUP_TICKS)
		var started := Time.get_ticks_usec()
		var guard := 0
		while acc >= Cfg.DT and guard < MAX_CATCHUP_TICKS:
			m.step()
			acc -= Cfg.DT
			guard += 1
			if m.pause_request != "" or Time.get_ticks_usec() - started >= FRAME_SIM_BUDGET_USEC:
				break
		if dt > 0.15 or Time.get_ticks_usec() - started >= FRAME_SIM_BUDGET_USEC:
			_log_stall(dt, guard, Time.get_ticks_usec() - started)
		pv.alpha = clampf(acc / Cfg.DT, 0.0, 1.0)
	if not main.preview_context.is_empty() and m.phase == Match.FULLTIME:
		paused = true
		return
	if m.pause_request == "halftime":
		m.pause_request = ""
		acc = 0.0
		_show_halftime()
	elif m.pause_request == "fulltime":
		m.pause_request = ""
		acc = 0.0
		main.show_result(m, user)
		return
	_tick_ui -= dt
	if _tick_ui <= 0.0:
		_tick_ui = 0.25
		_update_hud()

## Nhật ký ngắn chỉ ghi lúc khựng; giữ mã trận để tái hiện, không ghi mỗi khung hình.
func _log_stall(dt: float, ticks: int, usec: int) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_perf_log < 5000:
		return
	_last_perf_log = now
	var path := performance_log_path
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	if f.get_length() > 65536:
		f.close()
		f = FileAccess.open(path, FileAccess.WRITE)
		if f == null: return
	f.seek_end()
	f.store_line(JSON.stringify({"code": m.code, "minute": m.minute_str(), "tick": m.tick, "speed": speed,
		"frame_ms": snappedf(dt * 1000.0, 0.1), "sim_ms": usec / 1000.0, "steps": ticks,
		"static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT), "fx": m.fx.size(), "ball_z": m.ball.z}))

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_SPACE and overlay == null:
		_set_speed(0.0 if not paused else maxf(1.0, speed))
		get_viewport().set_input_as_handled()

func _set_speed(sp: float) -> void:
	if sp == 0.0:
		paused = not paused
	else:
		speed = sp
		paused = false
	for pr in speed_btns:
		var b: Button = pr[1]
		var on: bool = (float(pr[0]) == 0.0 and paused) or (float(pr[0]) == speed and not paused)
		UIK.style_button(b, UIK.PANEL2, on)

func _toggle_layer() -> void:
	pv.show_tactics = not pv.show_tactics
	UIK.style_button(btn_layer, UIK.PANEL2, pv.show_tactics)

func _toggle_names() -> void:
	pv.show_names = not pv.show_names
	UIK.style_button(btn_names, UIK.PANEL2, pv.show_names)

# ─── HUD ──────────────────────────────────────────────────────────────────────

func _update_hud() -> void:
	var H: MTeam = m.teams[0]
	var A: MTeam = m.teams[1]
	lbl_score.text = "%d - %d" % [H.score, A.score]
	var half_txt := "H1" if m.half == 1 else "H2"
	lbl_clock.text = "%s  %s" % [m.minute_str(), half_txt]
	if m.has_bluelock:
		var stars := ""
		for T: MTeam in m.teams:
			if is_instance_valid(T.star_master) and m.time < T.star_until:
				if not stars.is_empty():
					stars += " · "
				stars += "%s %s (%ds)" % [T.short, T.star_master.short, ceili(T.star_until - m.time)]
		lbl_star.visible = not stars.is_empty()
		if lbl_star.visible:
			lbl_star.text = "👑 STAR CHANGE: " + stars
	var tot := float(H.stats["poss"]) + float(A.stats["poss"])
	poss_bar.set_v(float(H.stats["poss"]) / maxf(1.0, tot), H.c1)
	# Bình luận
	if m.events.size() - 1 != _last_ev:
		_last_ev = m.events.size() - 1
		var shown := 0
		var i := m.events.size() - 1
		while i >= 0 and shown < 6:
			var e: Dictionary = m.events[i]
			i -= 1
			var k := String(e["kind"])
			if k == "miss" and shown > 3:
				continue
			var col := UIK.TEXT
			var t := int(e["team"])
			if t >= 0:
				col = m.teams[t].c1.lightened(0.35) if m.teams[t].c1.get_luminance() < 0.6 else m.teams[t].c1
			if k == "goal":
				col = UIK.GOLD
			var l := feed.get_child(shown) as Label
			l.text = "%s  %s" % [String(e["min"]), String(e["text"])]
			l.add_theme_color_override("font_color", col)
			l.add_theme_font_size_override("font_size", 18 if k == "goal" else 16)
			l.add_theme_font_override("font", UIK.bold() if k in ["goal", "sub", "tactic", "special", "skill"] else ThemeDB.fallback_font)
			l.visible = true
			shown += 1
		for j in range(shown, 6):
			feed.get_child(j).visible = false
	# Thống kê: bên trội in đậm + màu đội, ▲ khi chênh lớn, thanh 2 màu
	var srows := StatCompare.rows(m, false)
	for i in mini(srows.size(), stat_rows.size()):
		(stat_rows[i] as StatCompare.Row).set_data(srows[i], StatCompare.team_col(H), StatCompare.team_col(A))
	if m.teams[0].subs_used != _subs_seen[0] or m.teams[1].subs_used != _subs_seen[1]:
		_subs_seen = [m.teams[0].subs_used, m.teams[1].subs_used]
	_refresh_lists()
	_tick_card -= 0.25
	if card_pop != null and pv.highlight != null and _tick_card <= 0.0 and overlay == null:
		_tick_card = 1.0
		card_pop.show_player(pv.highlight, m, true)

func _refresh_lists() -> void:
	for t in 2:
		var T: MTeam = m.teams[t]
		var roster: Array = []
		for p: MPlayer in T.xi:
			roster.append(p.id if p != null else "")
		var pending: Array = []
		for pair: Array in T.pending:
			pending.append([pair[0].id, pair[1].id])
		var key := JSON.stringify([T.tac, T.mentality, T.auto_tactics, T.subs_used, roster, pending, Cfg.BLOCKS, Cfg.AI_ADAPT, spectate, user, I18n.lang])
		if key == _list_keys[t]:
			for row: Row in _list_rows[t]:
				row.update(m, _pending_in(T, row.player))
			continue
		_list_keys[t] = key
		_list_rows[t].clear()
		var v: VBoxContainer = lists[t]
		for c in v.get_children():
			c.queue_free()
		var who := I18n.t("  (máy)", "  (AI)") if spectate else (I18n.t("  (BẠN)", "  (YOU)") if t == user else "")
		var hdr := UIK.label(("%s%s" % [T.short, who]), 20, T.c1.lightened(0.3), true)
		v.add_child(hdr)
		v.add_child(UIK.label(I18n.t("HLV: ", "Coach: ") + Coaches.title(String(T.tac.get("coach", "auto"))), 13, UIK.GOLD))
		v.add_child(UIK.label("%s · %s" % [String(Tac.FORMATIONS[String(T.tac["fm"])]["name"]), I18n.style_name(String(T.tac["style"]))], 14, UIK.DIM))
		if Cfg.BLOCKS:
			v.add_child(UIK.label(I18n.tf("%s (vạch ~%.0f m)", "%s (line ~%.0f m)", [I18n.tag(Brain.block_name(T)), Brain.block_h(T)]), 13, UIK.DIM))
		if Cfg.AI_ADAPT and T.auto_tactics and T.mentality != 0:
			var mc := UIK.RED if T.mentality > 0 else Color("#6fb7ff")
			v.add_child(UIK.label(I18n.tf("Tâm thế: %s", "Mentality: %s", [I18n.mentality_name(T.mentality)]), 14, mc, true))
		var advs: Array = []
		for a in T.tac["adv"]:
			advs.append(I18n.adv_name(String(a)))
		if not advs.is_empty():
			v.add_child(UIK.wrap_label(", ".join(advs), 13, UIK.DIM, 236))
		v.add_child(UIK.label(I18n.tf("Thay người %d/%d%s", "Subs %d/%d%s", [T.subs_used, Cfg.SUBS_MAX, ("  ⏳%d" % T.pending.size()) if not T.pending.is_empty() else ""]), 13, UIK.GOLD if not T.pending.is_empty() else UIK.DIM))
		for si in T.xi.size():
			var p: MPlayer = T.xi[si]
			if p == null:
				v.add_child(UIK.label(I18n.t("   — (thẻ đỏ)", "   — (red card)"), 14, UIK.RED))
				continue
			var row := Row.new()
			row.setup(p, m, _pending_in(T, p))
			row.custom_minimum_size = Vector2(240, 44)
			row.clicked.connect(_select.bind(p))
			v.add_child(row)
			_list_rows[t].append(row)

func _pending_in(T: MTeam, p: MPlayer) -> MPlayer:
	for pr in T.pending:
		if pr[0] == p:
			return pr[1]
	return null

func _select(p: MPlayer) -> void:
	if pv.highlight == p:
		pv.highlight = null
		if card_pop != null:
			card_pop.queue_free()
			card_pop = null
		return
	pv.highlight = p
	if card_pop == null:
		card_pop = PlayerCard.new()
		UIK.place(card_pop, Vector2(SIDE + 10, TOP + 10), Vector2(620, 300))
		add_child(card_pop)
		card_pop.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed:
				_select(pv.highlight))
	card_pop.show_player(p, m, true)

func _pitch_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var w := pv.s2w(ev.position)
		var best: MPlayer = null
		var bd := 2.2
		for p: MPlayer in m.on:
			var dd := p.pos.distance_to(w)
			if dd < bd:
				bd = dd
				best = p
		if best != null:
			_select(best)

# ─── Overlay: chiến thuật / nghỉ giữa hiệp ───────────────────────────────────

func _open_tactics() -> void:
	if overlay != null:
		return
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = UIK.BG
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	var tt := view_team if spectate else user
	var head := I18n.tf("XEM CHIẾN THUẬT — %s (HLV máy)", "TACTICS VIEW — %s (AI Coach)", [m.teams[tt].name]) if spectate else I18n.tf("CHỈ ĐẠO — %s", "MANAGING — %s", [m.teams[user].name])
	var title := UIK.label("%s   (%s · %s %d-%d %s)" % [head, m.minute_str(), m.teams[0].short, m.teams[0].score, m.teams[1].score, m.teams[1].short], 26, UIK.ACCENT, true)
	UIK.place(title, Vector2(20, 14), Vector2(1200, 40))
	overlay.add_child(title)
	var board := TacticsBoard.new()
	UIK.place(board, Vector2(0, 70), Vector2(1920, 1010))
	overlay.add_child(board)
	board.read_only = spectate
	board.setup(m, tt, true)
	if spectate:
		var sw := UIK.button(I18n.tf("⇄ Xem đội %s", "⇄ View %s", [m.teams[1 - tt].short]), _switch_view, UIK.PANEL2, 18)
		UIK.place(sw, Vector2(1340, 12), Vector2(280, 46))
		overlay.add_child(sw)
	var go := UIK.button(I18n.t("▶  Tiếp tục trận", "▶  Resume Match"), _close_tactics, Color("#1d6b4f"), 22)
	UIK.place(go, Vector2(1640, 10), Vector2(260, 50))
	overlay.add_child(go)
	if not spectate:
		var auto := CheckBox.new()
		auto.text = I18n.t("Trợ lý tự thay người mệt", "Assistant Auto-Sub Tired")
		auto.button_pressed = m.teams[user].auto_subs
		auto.add_theme_font_size_override("font_size", 16)
		auto.toggled.connect(func(on: bool) -> void: m.user_cmd(user, "auto", [on]))
		UIK.place(auto, Vector2(1340, 18), Vector2(290, 34))
		overlay.add_child(auto)

func _switch_view() -> void:
	view_team = 1 - view_team
	# Dựng lại bảng của đội kia — đang nghỉ giữa hiệp thì dựng lại đúng màn nghỉ (giữ nút "Đá hiệp 2")
	var ht := m.phase == Match.HALFTIME
	if overlay != null:
		overlay.queue_free()
		overlay = null
	if ht:
		_show_halftime()
	else:
		_open_tactics()

func _close_tactics() -> void:
	if overlay != null:
		overlay.queue_free()
		overlay = null
	# Đóng bảng (bằng bất kỳ nút nào) khi đang nghỉ giữa hiệp → đá luôn hiệp 2, không để trận treo
	if m.phase == Match.HALFTIME:
		m.start_second_half()
	_refresh_lists()

func _show_halftime() -> void:
	_open_tactics()
	var H: MTeam = m.teams[0]
	var A: MTeam = m.teams[1]
	var info := UIK.label(I18n.tf("NGHỈ GIỮA HIỆP  ·  %s %d - %d %s  ·  Sút %d-%d · xG %.2f-%.2f · Kiểm soát %d%%", "HALF TIME  ·  %s %d - %d %s  ·  Shots %d-%d · xG %.2f-%.2f · Poss %d%%", [
		H.short, H.score, A.score, A.short, H.stats["sh"], A.stats["sh"], H.stats["xg"], A.stats["xg"],
		int(100.0 * float(H.stats["poss"]) / maxf(1.0, float(H.stats["poss"]) + float(A.stats["poss"])))]), 20, UIK.GOLD, true)
	UIK.place(info, Vector2(20, 1040), Vector2(1600, 34))
	overlay.add_child(info)
	# Khoảng trống dưới danh sách dự bị
	var cp := UIK.panel()
	UIK.place(cp, Vector2(597, 756), Vector2(372, 276))
	overlay.add_child(cp)
	var cv := UIK.vbox(0)
	cp.add_child(cv)
	cv.add_child(UIK.label(I18n.tf("SO SÁNH HIỆP 1 — %s vs %s", "1ST HALF STATS — %s vs %s", [H.short, A.short]), 14, UIK.DIM, true))
	for d: Dictionary in StatCompare.rows(m, false):
		var r := StatCompare.Row.new(Vector2(346, 21), 13, 112.0)
		r.set_data(d, StatCompare.team_col(H), StatCompare.team_col(A))
		cv.add_child(r)
	for s in StatCompare.key_diffs(m, 2):
		cv.add_child(UIK.wrap_label("• " + String(s), 13, UIK.GOLD, 346.0))
	# Nút ▶ vẫn gọi _close_tactics — đang nghỉ giữa hiệp nên tự đá hiệp 2
	for c in overlay.get_children():
		if c is Button and (c as Button).text.begins_with("▶"):
			(c as Button).text = I18n.t("▶  Đá hiệp 2", "▶  2nd Half")


## Dòng cầu thủ trong danh sách đội.
class Row extends PanelContainer:
	signal clicked
	var player: MPlayer
	var name_label: Label
	var rating_label: Label
	var stamina_bar: UIK.Bar
	var panel_style: StyleBoxFlat
	func setup(p: MPlayer, m: Match, pend: MPlayer) -> void:
		player = p
		panel_style = UIK.sbox(UIK.PANEL2, UIK.LINE, 6, 1, 6)
		add_theme_stylebox_override("panel", panel_style)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var h := UIK.hbox(6)
		add_child(h)
		var n := UIK.label("%2d" % p.num, 15, UIK.DIM, true)
		n.custom_minimum_size.x = 22
		h.add_child(n)
		var r := UIK.label(p.role, 13, UIK.BLUE, true)
		r.custom_minimum_size.x = 36
		h.add_child(r)
		var v := UIK.vbox(1)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label = UIK.label("", 15, UIK.TEXT, true)
		name_label.clip_text = true
		name_label.custom_minimum_size.x = 100
		v.add_child(name_label)
		stamina_bar = UIK.Bar.new(1.0, UIK.ACCENT, Vector2(100, 5))
		v.add_child(stamina_bar)
		h.add_child(v)
		rating_label = UIK.label("", 15, UIK.TEXT, true)
		h.add_child(rating_label)
		update(m, pend)
	func update(m: Match, pend: MPlayer) -> void:
		var p := player
		panel_style.bg_color = UIK.PANEL2 if p != m.ball.owner else UIK.PANEL2.lerp(UIK.ACCENT, 0.25)
		var nm := p.short
		if m.has_bluelock and p.ego_active:
			var flowing := p.is_flow(m.time)
			panel_style.border_color = (Color("#FFD633") if p.is_master else Color("#36E6FF")) if flowing else UIK.LINE
			if flowing:
				nm = "◆ " + nm
		if p.yellow > 0:
			nm += " 🟨"
		if p.stamina < 35.0 and not p.is_gk:
			nm += " 🥵"
		var active := false
		for k in p.cond_on:
			if bool(p.cond_on[k]):
				active = true
		if active:
			nm += " ★"
		if pend != null:
			nm += " ⏳"
		name_label.text = nm
		stamina_bar.set_v(p.stamina / 100.0, UIK.sta_color(p.stamina))
		var rt := Ratings.live(m, p)
		rating_label.text = "%.1f" % rt
		rating_label.add_theme_color_override("font_color", UIK.rating_color(rt))
		tooltip_text = I18n.tf("%s · %s · thể lực %d", "%s · %s · stamina %d", [p.name, I18n.playstyle_name(p.ps), int(p.stamina)])
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit()
			accept_event()
