class_name CoachPicker
extends Control

signal chosen(id: String)
var selected := "auto"
var team_club: Dictionary = {}
var detail: VBoxContainer
var cards := {}

const PROF_KEY := {
	"possessionGame": "possession", "quickCounter": "quick_counter",
	"longBallCounter": "long_ball_counter", "outWide": "out_wide",
	"longBall": "long_ball",
}
const BOOST_STAT := {
	"lowPass": "lpa", "loftedPass": "lof", "ballWinning": "bwi",
	"defensiveAwareness": "daw", "offensiveAwareness": "oaw",
	"stamina": "sta", "speed": "spd", "acceleration": "acc", "physicalContact": "phy",
	"ballControl": "bct", "dribbling": "dri", "finishing": "fin", "kickingPower": "kpw",
	"tightPossession": "tpo", "balance": "bal", "aggression": "agg",
}

static func portrait(id: String) -> Control:
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := String(Coaches.definition(id).get("portrait", ""))
	if path != "" and ResourceLoader.exists(path):
		rect.texture = load(path)
	return rect

static func summary(id: String, callback: Callable) -> Control:
	var b := UIK.button("", callback, UIK.PANEL2)
	var image := portrait(id)
	UIK.place(image, Vector2(12, 8), Vector2(110, 160))
	b.add_child(image)
	var v := UIK.vbox(4)
	UIK.place(v, Vector2(140, 12), Vector2(715, 148))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(UIK.label(I18n.t("HLV  ·  ", "Coach  ·  ") + Coaches.title(id), 25, UIK.GOLD, true))
	v.add_child(UIK.label(Coaches.style_title(id), 20, UIK.ACCENT))
	var links: Array = []
	for link: Dictionary in Coaches.definition(id).get("linkups", []):
		links.append(link["name"])
	var txt := " · ".join(links) if not links.is_empty() else Coaches.desc(id)
	var info := UIK.label(txt, 16, UIK.DIM)
	info.clip_text = true
	v.add_child(info)
	v.add_child(UIK.label(I18n.t("Chọn thẻ HLV  →", "Select Coach Card  →"), 18, UIK.TEXT, true))
	for child in v.get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func setup(id: String, side: String, club: Dictionary = {}) -> void:
	selected = Coaches.valid(id)
	team_club = club
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", UIK.sbox(UIK.BG, UIK.LINE))
	UIK.place(bg, Vector2(30, 25), Vector2(1860, 1030))
	add_child(bg)
	var head := UIK.label(I18n.t("CHỌN THẺ HLV  /  ", "SELECT COACH CARD  /  ") + side, 30, UIK.GOLD, true)
	UIK.place(head, Vector2(60, 44), Vector2(1600, 48))
	add_child(head)
	var close := UIK.button(I18n.t("Hủy", "Cancel"), _cancel, UIK.PANEL2, 20)
	UIK.place(close, Vector2(1710, 44), Vector2(150, 48))
	add_child(close)
	var sc := ScrollContainer.new()
	sc.name = "CoachGallery"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UIK.place(sc, Vector2(60, 110), Vector2(1110, 850))
	add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)
	for coach in Coaches.order():
		var card := UIK.button("", _preview.bind(String(coach)), UIK.PANEL2, 18, coach == selected)
		card.custom_minimum_size = Vector2(260, 300)
		grid.add_child(card)
		cards[coach] = card
		var image := portrait(coach)
		UIK.place(image, Vector2(20, 10), Vector2(220, 202))
		card.add_child(image)
		if not Coaches.is_card(coach):
			var icon := UIK.label("XI", 64, UIK.ACCENT, true)
			icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UIK.place(icon, Vector2(20, 60), Vector2(220, 90))
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(icon)
		var name_label := UIK.label(Coaches.title(coach), 19, UIK.TEXT, true)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		UIK.place(name_label, Vector2(8, 214), Vector2(244, 30))
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(name_label)
		var style := UIK.wrap_label(Coaches.style_title(coach), 16, UIK.ACCENT, 238)
		style.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIK.place(style, Vector2(11, 249), Vector2(238, 45))
		style.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(style)
		if coach == selected:
			sc.call_deferred("ensure_control_visible", card)
	var ds := ScrollContainer.new()
	ds.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UIK.place(ds, Vector2(1200, 110), Vector2(650, 850))
	add_child(ds)
	detail = UIK.vbox(10)
	detail.custom_minimum_size.x = 620
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ds.add_child(detail)
	var hint := UIK.label(I18n.t("Chọn thẻ để xem chi tiết, rồi xác nhận cho đội.", "Select a coach card to view details, then confirm."), 18, UIK.DIM)
	UIK.place(hint, Vector2(60, 988), Vector2(1100, 36))
	add_child(hint)
	var use := UIK.button(I18n.t("Dùng HLV này  ✓", "Use This Coach  ✓"), _confirm, Color("#1d6b4f"), 23)
	use.name = "ConfirmCoach"
	UIK.place(use, Vector2(1200, 982), Vector2(650, 52))
	add_child(use)
	_show_detail()

func _preview(id: String) -> void:
	selected = id
	for key in cards:
		UIK.style_button(cards[key], UIK.PANEL2, key == selected)
	_show_detail()

func _show_detail() -> void:
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	var d := Coaches.definition(selected)
	detail.add_child(UIK.label(Coaches.title(selected), 32, UIK.GOLD, true))
	detail.add_child(UIK.wrap_label(I18n.t("Áp dụng: ", "Active Style: ") + Coaches.style_title(selected), 22, UIK.ACCENT, 610))
	detail.add_child(UIK.wrap_label(Coaches.desc(selected), 18, UIK.TEXT, 610))
	if not Coaches.is_card(selected):
		return
	detail.add_child(UIK.label(I18n.t("ĐỘ THÀNH THẠO TRÊN THẺ", "TEAM PLAYSTYLE PROFICIENCY"), 18, UIK.DIM, true))
	for key in ["possessionGame", "quickCounter", "longBallCounter", "outWide", "longBall", "overload"]:
		var row := UIK.hbox(10)
		detail.add_child(row)
		var plabel := I18n.t("Overload · chưa mô phỏng", "Overload · not simulated") if key == "overload" else I18n.style_name(String(PROF_KEY[key]))
		var label_ := UIK.label(plabel, 18, UIK.DIM if key == "overload" else UIK.TEXT)
		label_.custom_minimum_size.x = 375
		row.add_child(label_)
		var value := int(d["proficiencies"][key])
		row.add_child(UIK.label(str(value), 22, UIK.GOLD if value >= 88 else UIK.TEXT, true))
	detail.add_child(UIK.label(I18n.t("LINK-UP  ·  PHỐI HỢP ĐẶC TRƯNG", "LINK-UP PLAY  ·  SIGNATURE PAIR"), 18, UIK.PURPLE, true))
	var previews := Linkup.preview_for_club(selected, team_club)
	var links_arr: Array = d["linkups"]
	for i in links_arr.size():
		var link: Dictionary = links_arr[i]
		var lname := String(link["name"])
		var fam := Linkup.family_of(lname)
		var fvi := Linkup.family_label(fam)
		detail.add_child(UIK.label(lname + ((" · " + fvi) if fvi != "" else ""), 20, UIK.TEXT, true))
		for role in ["centerpiece", "keyman"]:
			var info: Dictionary = link[role]
			var prefix := I18n.t("Người khởi xướng", "Centerpiece") if role == "centerpiece" else I18n.t("Người phối hợp", "Keyman")
			detail.add_child(UIK.wrap_label("%s: %s · %s" % [prefix, I18n.playstyle_name(String(info["style"])), "/".join(info["positions"])], 17, UIK.DIM, 610))
		if i < previews.size():
			var pv: Dictionary = previews[i]
			var st := String(pv["status"])
			if st == "active":
				detail.add_child(UIK.wrap_label(I18n.tf("✓ Kích hoạt sẵn trong đội hình: %s (%s) ↔ %s (%s)", "✓ Active in starting XI: %s (%s) ↔ %s (%s)", [pv["cp_name"], pv["cp_role"], pv["km_name"], pv["km_role"]]), 16, Color("#5de296"), 610))
			elif st == "bench":
				detail.add_child(UIK.wrap_label(I18n.tf("◐ Đủ người trong danh sách 23 (cần xếp vào sân): %s (%s) ↔ %s (%s)", "◐ Available in squad (sub into XI): %s (%s) ↔ %s (%s)", [pv["cp_name"], pv["cp_role"], pv["km_name"], pv["km_role"]]), 16, UIK.GOLD, 610))
			else:
				detail.add_child(UIK.wrap_label(I18n.t("✕ Đội hình hiện tại thiếu playstyle phù hợp", "✕ Squad lacks a matching playstyle pair"), 16, UIK.DIM, 610))
	var boosts: Array = []
	for boost: Dictionary in d["boosts"]:
		var bkey := String(BOOST_STAT.get(String(boost["stat"]), ""))
		var bname := I18n.stat_name(bkey) if bkey != "" else String(boost["stat"])
		boosts.append("%s +%d" % [bname, int(boost["amount"])])
	detail.add_child(UIK.wrap_label(I18n.t("Booster trên thẻ: ", "Manager Booster: ") + " · ".join(boosts), 18, UIK.GOLD, 610))
	detail.add_child(UIK.wrap_label(I18n.t("Link-up Play kích hoạt trong trận (linh hoạt theo nhóm vị trí). Booster chỉ để tham khảo, chỉ số MAX + SMART được giữ nguyên.", "Link-up Play triggers live in match across flexible role groups. Booster stats are informational; base MAX + SMART stats stay intact."), 17, UIK.DIM, 610))
	detail.add_child(UIK.wrap_label(I18n.t("Sở trường áp dụng là mức cao nhất trong 5 lối chơi đã mô phỏng. Đội giữ sơ đồ xuất phát; HLV máy vẫn điều chỉnh theo trận.", "Active playstyle is the highest among the 5 simulated proficiencies. Team keeps starting formation; AI coach still adapts in-game."), 17, UIK.DIM, 610))
	detail.add_child(UIK.wrap_label(I18n.t("Nguồn thẻ: ", "Card Source: ") + String(d["source"]), 14, UIK.DIM, 610))

func _confirm() -> void:
	chosen.emit(selected)
	queue_free()

func _cancel() -> void:
	queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
