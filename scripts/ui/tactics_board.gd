class_name TacticsBoard
extends Control

## ═══════════════════════════════════════════════════════════════════════════
## BẢNG CHIẾN THUẬT — dùng chung trước trận (đổi đội hình tự do) và trong trận
## (đổi vị trí ngay, thay người chờ bóng chết). Bấm cầu thủ A rồi B để đổi/thay.
## ═══════════════════════════════════════════════════════════════════════════

signal changed

var m: Match
var t := 0
var live := false
var sel: MPlayer = null
var card: PlayerCard
var root: Control
var read_only := false            # chế độ xem 2 HLV máy: chỉ xem, không sửa

const PITCH_POS := Vector2(16, 0)
const PITCH_SZ := Vector2(560, 770)

func setup(match_: Match, team: int, is_live: bool) -> void:
	m = match_
	t = team
	live = is_live
	refresh()

func refresh() -> void:
	if root != null:
		root.queue_free()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var T: MTeam = m.teams[t]
	_build_pitch(T)
	_build_linkup_box(T)
	_build_bench(T)
	_build_tactics(T)
	card = PlayerCard.new()
	UIK.place(card, Vector2(1000, 520), Vector2(904, 480))
	root.add_child(card)
	if sel != null:
		card.show_player(sel, m, live)
	else:
		if read_only:
			card.show_none(I18n.t("Chế độ xem: bấm 1 cầu thủ để xem chỉ số / playstyle / trait. HLV máy tự chỉnh chiến thuật và thay người.", "Spectate mode: click a player to inspect stats, playstyle & traits. AI coach handles tactics and subs."))
		else:
			card.show_none(I18n.t("Bấm 1 cầu thủ để xem chỉ số / playstyle / trait. Bấm tiếp cầu thủ khác để ĐỔI VỊ TRÍ, hoặc bấm 1 người dự bị để THAY NGƯỜI.", "Click a player to inspect stats, playstyle & traits. Click another starter to SWAP, or a bench player to SUB."))

# ─── Sân sơ đồ ────────────────────────────────────────────────────────────────

func _build_pitch(T: MTeam) -> void:
	var pitch := MiniPitch.new()
	UIK.place(pitch, PITCH_POS, PITCH_SZ)
	root.add_child(pitch)
	var fm := String(T.tac["fm"])
	var sl: Array = Tac.slots(fm)
	for si in sl.size():
		var p: MPlayer = T.xi[si] if si < T.xi.size() else null
		var pos := _slot_pos(sl[si])
		if p == null:
			var ghost := UIK.label("✕", 26, UIK.RED, true)
			UIK.place(ghost, PITCH_POS + pos - Vector2(10, 18), Vector2(30, 30))
			root.add_child(ghost)
			continue
		var chip := Chip.new()
		chip.setup(p, T, live, p == sel, _pending_out(T, p))
		UIK.place(chip, PITCH_POS + pos - Vector2(62, 34), Vector2(124, 86))
		chip.clicked.connect(_on_click.bind(p))
		root.add_child(chip)

func _slot_pos(s: Dictionary) -> Vector2:
	var role := String(s["r"])
	if role == "GK":
		return Vector2(PITCH_SZ.x * 0.5, PITCH_SZ.y - 52)
	var d := float(s.get("d", 0.5))
	var l := float(s.get("l", 0.0))
	var y := PITCH_SZ.y - 160.0 - d * (PITCH_SZ.y - 270.0)
	var x := PITCH_SZ.x * 0.5 + l * (PITCH_SZ.x * 0.5 - 70.0)
	return Vector2(x, y)

func _pending_out(T: MTeam, p: MPlayer) -> MPlayer:
	for pr in T.pending:
		if pr[0] == p:
			return pr[1]
	return null

func _build_linkup_box(T: MTeam) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIK.sbox(UIK.PANEL, UIK.LINE, 8, 1, 10))
	UIK.place(panel, Vector2(16, 778), Vector2(560, 212))
	root.add_child(panel)
	var v := UIK.vbox(5)
	if T.anime_series == "blue_lock":
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		panel.add_child(scroll)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(v)
	else:
		panel.add_child(v)
	var cid := String(T.tac.get("coach", "auto"))
	v.add_child(UIK.label(I18n.tf("HLV: %s  ·  LINK-UP PLAY", "Coach: %s  ·  LINK-UP PLAY", [Coaches.title(cid)]), 16, UIK.PURPLE, true))
	if T.anime_series == "blue_lock":
		var pairs := BlueLock.active_chem_pairs(T)
		var mint := Color("#44FFCE")
		v.add_child(UIK.label(I18n.fx("bl_chem_ready", [pairs.size()]), 14, mint, true))
		for pair: Dictionary in pairs:
			var pa: MPlayer = pair["a"]
			var pb: MPlayer = pair["b"]
			if is_instance_valid(pa) and is_instance_valid(pb):
				v.add_child(UIK.label("    %s ⇄ %s  ·  %s" % [pa.short, pb.short, pair["name"]], 14, mint))
	if Cfg.SPECIALS:
		if Cfg.SP_GOLDEN_PAIR_CLOSE:
			var ga: MPlayer = null
			var gb: MPlayer = null
			for gp: MPlayer in T.on_pitch():
				if gp.tv("sp_golden") > 0.0:
					if ga == null:
						ga = gp
					elif gb == null:
						gb = gp
						break
			if ga != null and gb != null:
				var cm := Specials.combi_meta(ga, gb)
				var cname := String(cm["pass_title"]).trim_suffix("!")
				v.add_child(UIK.wrap_label(I18n.tf("★ %s: %s ⇄ %s — chủ động bám gần hỗ trợ 1-2", "★ %s: %s ⇄ %s — actively stay close for 1-2 links", [cname, ga.short, gb.short]), 14, UIK.GOLD, 536))
		var sky_names: Array = []
		var is_sepak := false
		for sp_p: MPlayer in T.on_pitch():
			if sp_p.tv("sp_skylab") > 0.0:
				sky_names.append(sp_p.short)
				if sp_p.tv("sp_sepak") > 0.0:
					is_sepak = true
		if sky_names.size() >= 2:
			var sname := "Sepak Takraw" if is_sepak else "Skylab Hurricane"
			v.add_child(UIK.wrap_label(I18n.tf("★ %s: %s — phối hợp bật phóng trên không trong vòng cấm", "★ %s: %s — aerial launch combo inside the box", [sname, ", ".join(sky_names)]), 14, Color("#4dd0e1"), 536))
	if not Coaches.is_card(cid):
		v.add_child(UIK.wrap_label(I18n.t("Đang dùng hồ sơ mặc định (chọn thẻ HLV ở menu để bật Link-up Play).", "Using default profile (pick a Coach Card on menu to enable Link-up Play)."), 14, UIK.DIM, 536))
		return
	var active_map := {}
	for lkv in Linkup.active_links(T):
		var lk: Dictionary = lkv
		active_map[int(lk["id"])] = lk
	for lv in Coaches.definition(cid).get("linkups", []):
		var link: Dictionary = lv
		var lid := int(link["id"])
		var lname := String(link["name"])
		if active_map.has(lid):
			var act: Dictionary = active_map[lid]
			var cp: MPlayer = act["cp"]
			var km: MPlayer = act["km"]
			v.add_child(UIK.wrap_label("✓ %s  ·  %s (%s) ↔ %s (%s)" % [lname, cp.short, cp.role, km.short, km.role], 15, UIK.ACCENT, 536))
		else:
			var cp_s: Dictionary = link["centerpiece"]
			var km_s: Dictionary = link["keyman"]
			v.add_child(UIK.wrap_label(I18n.tf("○ %s  ·  cần %s (%s) + %s (%s)", "○ %s  ·  needs %s (%s) + %s (%s)", [lname, I18n.playstyle_name(String(cp_s["style"])), "/".join(cp_s["positions"]), I18n.playstyle_name(String(km_s["style"])), "/".join(km_s["positions"])]), 14, UIK.DIM, 536))

# ─── Dự bị ────────────────────────────────────────────────────────────────────

func _build_bench(T: MTeam) -> void:
	var col := UIK.vbox(5)
	UIK.place(col, Vector2(596, 0), Vector2(384, 1000))
	root.add_child(col)
	var hdr := I18n.t("DỰ BỊ", "BENCH") if not live else I18n.tf("DỰ BỊ  ·  Đã thay %d/%d", "BENCH  ·  Subs %d/%d", [T.subs_used, Cfg.SUBS_MAX])
	col.add_child(UIK.label(hdr, 20, UIK.ACCENT, true))
	if live and not T.pending.is_empty():
		col.add_child(UIK.label(I18n.t("Chờ bóng chết để thay:", "Queued for next stoppage:"), 15, UIK.GOLD))
		for i in T.pending.size():
			var pr: Array = T.pending[i]
			var h := UIK.hbox(6)
			h.add_child(UIK.label("⏳ %s ➜ %s" % [(pr[1] as MPlayer).short, (pr[0] as MPlayer).short], 15, UIK.GOLD))
			h.add_child(UIK.button(I18n.t("Huỷ", "Cancel"), _cancel_sub.bind(i), UIK.PANEL2, 14))
			col.add_child(h)
	if live and m.phase != Match.HALFTIME:
		col.add_child(UIK.wrap_label(I18n.t("Thay người diễn ra ở lần bóng chết kế tiếp (ném biên, phạt góc, phát bóng...).", "Substitutions happen at the next stoppage (throw-in, corner, goal kick...)."), 14, UIK.DIM, 370))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(384, 780)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	var list := UIK.vbox(4)
	list.custom_minimum_size.x = 370
	sc.add_child(list)
	var bench: Array = T.bench.duplicate()
	bench.sort_custom(func(a: MPlayer, b: MPlayer) -> bool:
		var ga := ["GK", "DF", "MF", "FW"].find(String(Tac.ROLE_GROUP.get(String(a.d["pos"]), "MF")))
		var gb := ["GK", "DF", "MF", "FW"].find(String(Tac.ROLE_GROUP.get(String(b.d["pos"]), "MF")))
		if ga != gb:
			return ga < gb
		return a.ovr() > b.ovr())
	for p: MPlayer in bench:
		var row := BenchRow.new()
		var gone := live and (p.used or p.subbed_off)
		var pend := false
		for pr in T.pending:
			if pr[1] == p:
				pend = true
		var fit_txt := ""
		if sel != null and sel.on and sel.team == t and sel.slot >= 0:
			var f := Tac.fit(p.d, sel.role)
			fit_txt = I18n.tf("  hợp %s: %d%%", "  %s fit: %d%%", [sel.role, int(f * 100.0)])
		row.setup(p, gone, pend, p == sel, fit_txt)
		row.custom_minimum_size = Vector2(368, 50)
		if not gone and not pend:
			row.clicked.connect(_on_click.bind(p))
		list.add_child(row)
	# Cầu thủ đã thay ra
	if live:
		for p: MPlayer in T.squad:
			if p.subbed_off or p.sent_off:
				var row2 := BenchRow.new()
				row2.setup(p, true, false, false, I18n.t("  (đã rời sân)", "  (subbed off)") if p.subbed_off else "  🟥")
				row2.custom_minimum_size = Vector2(368, 50)
				list.add_child(row2)

# ─── Chiến thuật ──────────────────────────────────────────────────────────────

func _build_tactics(T: MTeam) -> void:
	var col := UIK.vbox(8)
	UIK.place(col, Vector2(1000, 0), Vector2(904, 590))
	root.add_child(col)
	# Sơ đồ
	var r1 := UIK.hbox(6)
	r1.add_child(_sec(I18n.t("SƠ ĐỒ", "FORMATION")))
	for fm in Tac.FORMATION_ORDER:
		var b := UIK.button(String(Tac.FORMATIONS[fm]["name"]), _set_fm.bind(fm), UIK.PANEL2, 16, String(T.tac["fm"]) == fm)
		b.custom_minimum_size = Vector2(88, 36)
		r1.add_child(b)
	col.add_child(r1)
	# Lối chơi
	var r2 := UIK.hbox(6)
	r2.add_child(_sec(I18n.t("LỐI CHƠI", "STYLE")))
	for st in Tac.STYLE_ORDER:
		var sd: Dictionary = Tac.STYLES[st]
		var b2 := UIK.button(I18n.style_name(String(st)), _set_style.bind(st), UIK.PANEL2, 16, String(T.tac["style"]) == st)
		b2.custom_minimum_size = Vector2(140, 40)
		b2.tooltip_text = "%s\n%s" % [String(sd["en"]), I18n.style_desc(String(st))]
		r2.add_child(b2)
	col.add_child(r2)
	var cur_st := String(T.tac["style"])
	var cur: Dictionary = Tac.STYLES[cur_st]
	var dsc := UIK.wrap_label("▸ %s (%s): %s" % [I18n.style_name(cur_st), String(cur["en"]), I18n.style_desc(cur_st)], 15, UIK.TEXT, 880)
	dsc.custom_minimum_size = Vector2(880, 44)
	col.add_child(dsc)
	# Thanh trượt
	for s in Tac.SLIDERS:
		var key := String(s[0])
		var sdesc := I18n.slider_desc(key, String(s[2]))
		var r := UIK.hbox(10)
		var nl := UIK.label(I18n.slider_name(key, String(s[1])), 17, UIK.TEXT, true)
		nl.custom_minimum_size.x = 170
		nl.tooltip_text = sdesc
		nl.mouse_filter = Control.MOUSE_FILTER_STOP
		r.add_child(nl)
		var sl := HSlider.new()
		sl.min_value = 1
		sl.max_value = 10
		sl.step = 1
		sl.value = float(T.tac[key])
		sl.custom_minimum_size = Vector2(300, 26)
		sl.focus_mode = Control.FOCUS_NONE
		sl.editable = not read_only
		var vl := UIK.label(str(int(T.tac[key])), 18, UIK.ACCENT, true)
		vl.custom_minimum_size.x = 30
		sl.value_changed.connect(func(v: float) -> void:
			vl.text = str(int(v))
			_set_slider(key, int(v)))
		r.add_child(sl)
		r.add_child(vl)
		var dl := UIK.label(sdesc, 13, UIK.DIM)
		dl.clip_text = true
		dl.custom_minimum_size.x = 340
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dl.tooltip_text = sdesc
		dl.mouse_filter = Control.MOUSE_FILTER_STOP
		r.add_child(dl)
		col.add_child(r)
	# Chỉ dẫn nâng cao
	for side in ["att", "def"]:
		var r3 := HFlowContainer.new()
		r3.add_theme_constant_override("h_separation", 6)
		r3.add_theme_constant_override("v_separation", 6)
		r3.add_child(_sec(I18n.t("CHỈ DẪN TẤN CÔNG", "ATTACKING INST.") if side == "att" else I18n.t("CHỈ DẪN PHÒNG NGỰ", "DEFENSIVE INST."), 210))
		for a in Tac.ADV_ORDER:
			var ad: Dictionary = Tac.ADV[a]
			if String(ad["side"]) != side:
				continue
			var on: bool = (T.tac["adv"] as Array).has(a)
			var b3 := UIK.button(I18n.adv_name(String(a)), _toggle_adv.bind(a), UIK.PANEL2, 15, on)
			b3.tooltip_text = I18n.adv_desc(String(a))
			b3.custom_minimum_size.y = 34
			r3.add_child(b3)
		col.add_child(r3)
	col.add_child(UIK.label(I18n.t("Tối đa 2 chỉ dẫn tấn công + 2 phòng ngự (như eFootball). Rê chuột lên nút để xem mô tả.", "Max 2 attacking + 2 defensive instructions. Hover any button for details."), 13, UIK.DIM))
	# Đối thủ
	var O: MTeam = m.teams[1 - t]
	var advs: Array = []
	for a in O.tac["adv"]:
		advs.append(I18n.adv_name(String(a)))
	col.add_child(UIK.wrap_label(I18n.tf("Đối thủ %s: %s · %s · %s", "Opponent %s: %s · %s · %s", [O.name, I18n.style_name(String(O.tac["style"])), String(Tac.FORMATIONS[String(O.tac["fm"])]["name"]), ", ".join(advs) if not advs.is_empty() else "—"]), 15, UIK.ORANGE, 880))

func _sec(text: String, w := 110) -> Label:
	var l := UIK.label(text, 15, UIK.DIM, true)
	l.custom_minimum_size.x = w
	return l

# ─── Hành động ────────────────────────────────────────────────────────────────

func _on_click(p: MPlayer) -> void:
	var T: MTeam = m.teams[t]
	if read_only:
		sel = null if sel == p else p
		refresh()
		return
	if sel == null or sel == p:
		sel = null if sel == p else p
		refresh()
		return
	var a := sel
	var b := p
	sel = null
	var a_on := a.on and a.slot >= 0
	var b_on := b.on and b.slot >= 0
	if a_on and b_on:
		m.user_cmd(t, "swap", [a.id, b.id])
	elif a_on != b_on:
		var out_p := a if a_on else b
		var in_p := b if a_on else a
		if live:
			if not m.user_cmd(t, "sub", [out_p.id, in_p.id]):
				_toast(I18n.t("Không thay được (hết lượt thay hoặc cầu thủ đã ra sân).", "Cannot substitute (no subs left or player already used)."))
		else:
			m.user_cmd(t, "lineup", [out_p.id, in_p.id])
	else:
		sel = p
	refresh()
	changed.emit()

func _cancel_sub(i: int) -> void:
	if read_only:
		return
	m.user_cmd(t, "cancel", [i])
	refresh()

func _set_fm(fm: String) -> void:
	if read_only:
		return
	m.user_cmd(t, "fm", [fm, live])
	refresh()
	changed.emit()

func _set_style(st: String) -> void:
	if read_only:
		return
	m.user_cmd(t, "tac", ["style", st, I18n.tf("Lối chơi: %s", "Style: %s", [I18n.style_name(st)]) if live else ""])
	refresh()
	changed.emit()

func _set_slider(key: String, v: int) -> void:
	if read_only:
		return
	m.user_cmd(t, "tac", [key, v, ""])
	changed.emit()

func _toggle_adv(a: String) -> void:
	if read_only:
		return
	var adv: Array = (m.teams[t].tac["adv"] as Array).duplicate()
	var note := ""
	if adv.has(a):
		adv.erase(a)
	else:
		var side := String(Tac.ADV[a]["side"])
		var same: Array = []
		for x in adv:
			if String(Tac.ADV[x]["side"]) == side:
				same.append(x)
		if same.size() >= 2:
			adv.erase(same[0])
		adv.append(a)
		if live:
			note = I18n.tf("Chỉ dẫn: %s", "Instruction: %s", [I18n.adv_name(a)])
	m.user_cmd(t, "tac", ["adv", adv, note])
	refresh()
	changed.emit()

func _toast(msg: String) -> void:
	var l := UIK.label(msg, 18, UIK.RED, true)
	UIK.place(l, Vector2(600, 960), Vector2(900, 30))
	add_child(l)
	get_tree().create_timer(2.5).timeout.connect(l.queue_free)


## Sân dọc nhỏ (tấn công hướng lên).
class MiniPitch extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("#1f5a2c"))
		for i in 10:
			if i % 2 == 0:
				draw_rect(Rect2(0, size.y / 10.0 * i, size.x, size.y / 10.0), Color("#23642f"))
		var c := Color(1, 1, 1, 0.55)
		draw_rect(r.grow(-6), c, false, 2.0)
		draw_line(Vector2(6, size.y * 0.5), Vector2(size.x - 6, size.y * 0.5), c, 2.0)
		draw_arc(size * 0.5, 60, 0, TAU, 40, c, 2.0)
		var bw := size.x * 0.58
		var bh := size.y * 0.15
		draw_rect(Rect2((size.x - bw) * 0.5, 6, bw, bh), c, false, 2.0)
		draw_rect(Rect2((size.x - bw) * 0.5, size.y - 6 - bh, bw, bh), c, false, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(14, 28), I18n.t("▲ Hướng tấn công", "▲ Attack Direction"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.6))


## Chip cầu thủ trên sân sơ đồ.
class Chip extends Control:
	signal clicked
	var p: MPlayer
	var T: MTeam
	var live := false
	var selected := false
	var pend_in: MPlayer = null
	func setup(pl: MPlayer, tm: MTeam, is_live: bool, is_sel: bool, pending: MPlayer) -> void:
		p = pl
		T = tm
		live = is_live
		selected = is_sel
		pend_in = pending
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = "%s · %s\n%s" % [p.name, I18n.playstyle_name(p.ps), I18n.playstyle_desc(p.ps)]
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit()
			accept_event()
	func _draw() -> void:
		var f := ThemeDB.fallback_font
		var c := Vector2(size.x * 0.5, 30)
		var r := 21.0
		if selected:
			draw_circle(c, r + 8, Color(1, 0.82, 0.4, 0.35))
		draw_circle(c + Vector2(1, 2), r, Color(0, 0, 0, 0.35))
		var body := T.c1 if not p.is_gk else Color("#f2c94c")
		draw_circle(c, r, body)
		draw_arc(c, r, 0, TAU, 28, UIK.fit_color(p.fitm), 3.0)
		var tc := Color.BLACK if body.get_luminance() > 0.55 else Color.WHITE
		draw_string(f, c + Vector2(-r, 7), str(p.num), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 19, tc)
		# Vai trò
		draw_string(f, Vector2(0, 11), p.role, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
		draw_string(f, Vector2(size.x - 40, 11), str(p.ovr()), HORIZONTAL_ALIGNMENT_RIGHT, 40, 13, UIK.GOLD)
		# Tên
		draw_string(f, Vector2(0, 68), p.short, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color.WHITE)
		if live:
			var w := 70.0
			draw_rect(Rect2((size.x - w) * 0.5, 74, w, 6), Color(0, 0, 0, 0.45))
			draw_rect(Rect2((size.x - w) * 0.5, 74, w * p.stamina / 100.0, 6), UIK.sta_color(p.stamina))
			if p.yellow > 0:
				draw_rect(Rect2(c.x + r - 2, c.y - r, 9, 13), Color("#f2c94c"))
		if pend_in != null:
			draw_string(f, Vector2(0, 86), "⏳ " + pend_in.short, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, UIK.GOLD)
		elif Linkup.is_member(T, p):
			draw_string(f, Vector2(c.x - r - 12, c.y + 5), "🔗", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIK.PURPLE)


## Dòng cầu thủ dự bị.
class BenchRow extends PanelContainer:
	signal clicked
	func setup(p: MPlayer, gone: bool, pending: bool, selected: bool, extra: String) -> void:
		var bg := UIK.PANEL2 if not selected else UIK.PANEL2.lerp(UIK.GOLD, 0.25)
		add_theme_stylebox_override("panel", UIK.sbox(bg, UIK.GOLD if selected else UIK.LINE, 8, 1, 8))
		mouse_filter = Control.MOUSE_FILTER_STOP
		var h := UIK.hbox(8)
		add_child(h)
		var dim := gone or pending
		var col := UIK.DIM if dim else UIK.TEXT
		h.add_child(UIK.label("%2d" % p.num, 16, UIK.DIM, true))
		var pos := UIK.label(String(p.d["pos"]), 15, UIK.BLUE if not dim else UIK.DIM, true)
		pos.custom_minimum_size.x = 40
		h.add_child(pos)
		var v := UIK.vbox(0)
		var player_name := UIK.label(p.short, 16, col, true)
		if p.is_master and not gone:
			var title := UIK.hbox(5)
			player_name.clip_text = true
			player_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title.add_child(player_name)
			title.add_child(UIK.label("👑 STAR CHANGE", 12, Color("#FFD633"), true))
			v.add_child(title)
		else:
			v.add_child(player_name)
		var detail := UIK.label(I18n.playstyle_name(p.ps) + extra + (I18n.t("  ⏳ chờ vào sân", "  ⏳ coming on") if pending else ""), 12, UIK.DIM)
		detail.clip_text = p.is_master
		v.add_child(detail)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		h.add_child(UIK.label(str(p.ovr()), 18, UIK.GOLD if not dim else UIK.DIM, true))
		tooltip_text = "%s · %s\n%s" % [p.name, I18n.playstyle_name(p.ps), I18n.playstyle_desc(p.ps)]
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit()
			accept_event()
