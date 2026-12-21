class_name SeriesScreen
extends Control

var main: Main
var selected := ""
var picks: Array = []
var title_edit: LineEdit
var mode: OptionButton
var notice: Label

func setup(main_: Main) -> void:
	main = main_
	picks = [main.home_key]
	if main.away_key != main.home_key:
		picks.append(main.away_key)
	_build()

func _build() -> void:
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = UIK.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var head := UIK.label(I18n.t("SERIES CONTENT — LỊCH ĐẤU & TIẾN TRÌNH", "SERIES MODE — FIXTURES & STANDINGS"), 30, UIK.ACCENT, true)
	UIK.place(head, Vector2(40, 25), Vector2(1450, 50))
	add_child(head)
	var back := UIK.button("← Menu", main.show_menu, UIK.PANEL2, 18)
	UIK.place(back, Vector2(1700, 25), Vector2(170, 46))
	add_child(back)
	var left_scroll := ScrollContainer.new()
	left_scroll.name = "SeriesFormScroll"
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UIK.place(left_scroll, Vector2(40, 100), Vector2(590, 920))
	add_child(left_scroll)
	var left := UIK.vbox(10)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.custom_minimum_size.x = 570
	left_scroll.add_child(left)
	left.add_child(UIK.label(I18n.t("TẠO SERIES", "CREATE SERIES"), 21, UIK.GOLD, true))
	title_edit = LineEdit.new()
	title_edit.placeholder_text = I18n.t("Tên series, ví dụ: Tsubasa chinh phục huyền thoại", "Series name, e.g. Tsubasa Road to Legends")
	left.add_child(title_edit)
	mode = OptionButton.new()
	for name_ in [
		I18n.t("Vòng tròn một lượt (2–8 đội)", "Single Round-Robin (2–8 clubs)"),
		I18n.t("Hành trình: đội chọn đầu gặp từng đối thủ", "Gauntlet: first pick faces each club"),
		I18n.t("Tái đấu: hai đội, hai lượt đổi sân", "Home & Away Rematch (2 clubs)"),
	]:
		mode.add_item(name_)
	left.add_child(mode)
	left.add_child(UIK.wrap_label(I18n.tf("Chọn đội theo thứ tự. HLV hai đội đang chọn ở menu được giữ; các đội khác dùng bản sắc gốc. Thời lượng: %d phút/trận.", "Select teams in order. Menu coaches are kept for the first two; others use club defaults. Match length: %d min.", [int(Cfg.HALF_SECONDS / 30.0)]), 16, UIK.DIM, 560))
	var grid := GridContainer.new()
	grid.columns = 2
	left.add_child(grid)
	for club: Dictionary in DB.clubs:
		var check := CheckBox.new()
		var key := String(club["key"])
		check.text = String(club["name"])
		check.button_pressed = picks.has(key)
		check.toggled.connect(func(on: bool) -> void:
			if on and not picks.has(key):
				picks.append(key)
			elif not on:
				picks.erase(key)
			notice.text = I18n.t("Thứ tự chọn: ", "Selected: ") + ", ".join(picks))
		grid.add_child(check)
	left.add_child(UIK.button(I18n.t("Tạo & lưu series", "Create & Save Series"), _create, Color("#1d6b4f"), 19))
	notice = UIK.wrap_label(I18n.t("Thứ tự chọn: ", "Selected: ") + ", ".join(picks), 16, UIK.GOLD, 560)
	left.add_child(notice)
	left.add_child(UIK.label(I18n.t("SERIES ĐÃ LƯU", "SAVED SERIES"), 21, UIK.ACCENT, true))
	var saved_scroll := ScrollContainer.new()
	saved_scroll.custom_minimum_size = Vector2(560, 300)
	left.add_child(saved_scroll)
	var saved := UIK.vbox(8)
	saved.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	saved_scroll.add_child(saved)
	var all := ContentSeries.load_all()
	if selected == "" and not all.is_empty():
		selected = String(all[-1]["id"])
	var current := {}
	for s: Dictionary in all:
		var id := String(s["id"])
		saved.add_child(UIK.button(String(s["title"]), _select.bind(id), UIK.PANEL2, 17, selected == id))
		if selected == id:
			current = s
	if not current.is_empty():
		_details(current)

func _select(id: String) -> void:
	selected = id
	_build()

func _create() -> void:
	if mode.selected == 2 and picks.size() != 2:
		notice.text = I18n.t("Tái đấu cần chọn đúng 2 đội.", "Rematch mode requires exactly 2 clubs.")
		return
	var coaches := {main.home_key: main.home_coach, main.away_key: main.away_coach}
	var s := ContentSeries.create(title_edit.text, ["league", "tour", "rematch"][mode.selected], picks, coaches, Cfg.HALF_SECONDS, int(Time.get_unix_time_from_system()) % 100000000)
	if s.is_empty():
		notice.text = I18n.t("Cần chọn từ 2 đến 8 đội khác nhau.", "Please select 2 to 8 distinct clubs.")
		return
	var all := ContentSeries.load_all()
	all.append(s)
	if not ContentSeries.save_all(all):
		notice.text = I18n.t("Không lưu được series. Kiểm tra quyền ghi dữ liệu.", "Failed to save series. Check write permissions.")
		return
	selected = String(s["id"])
	_build()

func _details(s: Dictionary) -> void:
	var scroll := ScrollContainer.new()
	UIK.place(scroll, Vector2(650, 100), Vector2(1220, 930))
	add_child(scroll)
	var v := UIK.vbox(12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	v.add_child(UIK.label(String(s["title"]), 28, UIK.GOLD, true))
	var next := ContentSeries.next_index(s)
	if next >= 0:
		v.add_child(UIK.button(I18n.tf("▶ Xem / quay tập %d tiếp theo", "▶ Watch / Record Ep. %d", [next + 1]), main.play_episode.bind(s), Color("#1d6b4f"), 22))
	else:
		v.add_child(UIK.label(I18n.t("ĐÃ HOÀN THÀNH SERIES", "SERIES COMPLETED"), 22, UIK.ACCENT, true))
	v.add_child(UIK.label(I18n.t("BẢNG ĐIỂM  ·  Hạng | Đội | Trận | T–H–B | Bàn | Điểm", "STANDINGS  ·  Pos | Club | P | W–D–L | GF:GA | Pts"), 18, UIK.DIM, true))
	var rank := 1
	for r: Dictionary in ContentSeries.standings(s):
		v.add_child(UIK.label(I18n.tf("%d. %s   ·   %d trận   ·   %d–%d–%d   ·   %d:%d   ·   %d điểm", "%d. %s   ·   %d P   ·   %d–%d–%d   ·   %d:%d   ·   %d pts", [rank, DB.club(r["key"])["name"], r["played"], r["win"], r["draw"], r["loss"], r["gf"], r["ga"], r["pts"]]), 20, UIK.TEXT))
		rank += 1
	v.add_child(UIK.label(I18n.t("CÁC TẬP", "EPISODES"), 21, UIK.ACCENT, true))
	for i in s["fixtures"].size():
		var f: Dictionary = s["fixtures"][i]
		var h := UIK.hbox(10)
		v.add_child(h)
		var score := "%d–%d" % [f["score"][0], f["score"][1]] if f.has("score") else "vs"
		var text := I18n.tf("Tập %d: %s %s %s", "Ep %d: %s %s %s", [i + 1, DB.club(f["home"])["name"], score, DB.club(f["away"])["name"]])
		var label_ := UIK.label(text, 19, UIK.TEXT)
		label_.custom_minimum_size.x = 820
		h.add_child(label_)
		if f.has("rec"):
			h.add_child(UIK.button("Highlight", main.show_highlights.bind(f["rec"], f["rec"].get("highlights", [])), UIK.PANEL2, 16))
	v.add_child(UIK.label(I18n.t("HLV CHO CÁC TẬP TIẾP THEO — có thể đổi trước trận tái đấu", "COACHES FOR NEXT EPISODES — editable before rematch"), 18, UIK.GOLD, true))
	for key in s["clubs"]:
		var row := UIK.hbox(12)
		v.add_child(row)
		var label_ := UIK.label(String(DB.club(key)["name"]), 18, UIK.TEXT)
		label_.custom_minimum_size.x = 350
		row.add_child(label_)
		var profile := OptionButton.new()
		for id in Coaches.order():
			profile.add_item(Coaches.title(id))
		profile.select(Coaches.order().find(Coaches.valid(String(s["coaches"].get(key, "auto")))))
		profile.item_selected.connect(_set_profile.bind(String(s["id"]), String(key)))
		row.add_child(profile)

func _set_profile(index: int, id: String, key: String) -> void:
	var all := ContentSeries.load_all()
	for s: Dictionary in all:
		if String(s["id"]) == id:
			s["coaches"][key] = Coaches.order()[index]
	if not ContentSeries.save_all(all):
		notice.text = I18n.t("Không lưu được thay đổi HLV.", "Failed to save coach change.")
		return
	_build()
