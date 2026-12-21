class_name HighlightDesk
extends Control

var main: Main
var rec := {}
var items: Array = []
var checks: Array = []
var exporter: HighlightExport
var status: Label
var out_dir: LineEdit
var replay: CheckBox
var export_button: Button
var back_button: Button
var preview_buttons: Array = []

func setup(main_: Main, record_: Dictionary, items_: Array) -> void:
	main = main_
	rec = record_.duplicate(true)
	items = items_.duplicate(true)
	_build()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = UIK.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var head := UIK.label(I18n.tf("BÀN DỰNG HIGHLIGHT — %s", "HIGHLIGHT DESK — %s", [String(rec.get("code", ""))]), 28, UIK.ACCENT, true)
	UIK.place(head, Vector2(40, 25), Vector2(1550, 50))
	add_child(head)
	back_button = UIK.button("← Menu", main.show_menu, UIK.PANEL2, 18)
	UIK.place(back_button, Vector2(1700, 25), Vector2(170, 46))
	add_child(back_button)
	var info := UIK.label(I18n.t("Chọn pha • Sửa tiêu đề và mốc giây mô phỏng • Xem trước • Xuất từng clip và bản tổng hợp", "Select clips • Edit title & sim timestamps • Preview • Export individual & reel MP4s"), 18, UIK.DIM)
	UIK.place(info, Vector2(40, 85), Vector2(1150, 34))
	add_child(info)
	var top := UIK.button("Top 5", _select_items.bind(5), UIK.PANEL2, 16)
	UIK.place(top, Vector2(1240, 85), Vector2(190, 36))
	add_child(top)
	var all := UIK.button(I18n.t("Chọn tất cả", "Select All"), _select_items.bind(-1), UIK.PANEL2, 16)
	UIK.place(all, Vector2(1450, 85), Vector2(190, 36))
	add_child(all)
	var none := UIK.button(I18n.t("Bỏ chọn", "Deselect"), _select_items.bind(0), UIK.PANEL2, 16)
	UIK.place(none, Vector2(1660, 85), Vector2(210, 36))
	add_child(none)
	var scroll := ScrollContainer.new()
	UIK.place(scroll, Vector2(40, 135), Vector2(1830, 650))
	add_child(scroll)
	var v := UIK.vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	if items.is_empty():
		v.add_child(UIK.label(I18n.t("Bản ghi này chưa có highlight. Chạy một trận mới để thu thập các tình huống.", "No highlights recorded yet. Play a match to collect key moments."), 22, UIK.GOLD))
	for item: Dictionary in items:
		var panel := UIK.panel()
		v.add_child(panel)
		var row := UIK.hbox(14)
		panel.add_child(row)
		var check := CheckBox.new()
		check.button_pressed = bool(item.get("selected", true))
		check.toggled.connect(func(on: bool) -> void: item["selected"] = on)
		checks.append(check)
		row.add_child(check)
		var thumb := Thumb.new()
		thumb.frame = item.get("frame", {})
		thumb.custom_minimum_size = Vector2(200, 130)
		row.add_child(thumb)
		var text_col := UIK.vbox(10)
		text_col.custom_minimum_size.x = 1040
		row.add_child(text_col)
		text_col.add_child(UIK.label(I18n.tf("%s · %s · Điểm nổi bật %d", "%s · %s · Weight %d", [item["min"], item["kind"], item["weight"]]), 16, UIK.GOLD))
		var title_ := LineEdit.new()
		title_.text = String(item["title"])
		title_.max_length = 100
		title_.text_changed.connect(func(text: String) -> void: item["title"] = text)
		text_col.add_child(title_)
		var timing := UIK.hbox(12)
		text_col.add_child(timing)
		timing.add_child(UIK.label(I18n.t("Từ giây", "From sec"), 16, UIK.DIM))
		var start := SpinBox.new()
		start.max_value = 10000
		start.step = 0.1
		start.value = float(item["frm"])
		start.value_changed.connect(func(value: float) -> void: item["frm"] = value)
		timing.add_child(start)
		timing.add_child(UIK.label(I18n.t("Đến giây", "To sec"), 16, UIK.DIM))
		var end := SpinBox.new()
		end.max_value = 10000
		end.step = 0.1
		end.value = float(item["until"])
		end.value_changed.connect(func(value: float) -> void: item["until"] = value)
		timing.add_child(end)
		var preview := UIK.button(I18n.t("▶ Xem trước", "▶ Preview"), _preview.bind(item), UIK.PANEL2, 18)
		preview_buttons.append(preview)
		row.add_child(preview)
	out_dir = LineEdit.new()
	out_dir.text = ProjectSettings.globalize_path("res://videos/exports").path_join("%s_%d" % [String(rec.get("code", "tran")), Time.get_unix_time_from_system()])
	UIK.place(out_dir, Vector2(40, 815), Vector2(1500, 44))
	add_child(out_dir)
	var folder := UIK.button(I18n.t("Chọn thư mục", "Choose Folder"), _choose_dir, UIK.PANEL2, 18)
	UIK.place(folder, Vector2(1560, 815), Vector2(310, 44))
	add_child(folder)
	replay = CheckBox.new()
	replay.text = I18n.t("Thêm replay 0,5× cuối mỗi clip (tốc độ đoạn chính giữ nguyên)", "Append 0.5× slow-mo replay after each clip (main clip stays 1×)")
	UIK.place(replay, Vector2(40, 875), Vector2(1200, 40))
	add_child(replay)
	export_button = UIK.button(I18n.t("Xuất MP4 đã chọn", "Export Selected MP4s"), _export, Color("#1d6b4f"), 22)
	export_button.disabled = items.is_empty() or not bool(rec.get("spectate", true))
	UIK.place(export_button, Vector2(1440, 875), Vector2(430, 54))
	add_child(export_button)
	var camera := CheckBox.new()
	camera.name = "HighlightCamera"
	camera.text = I18n.t("Zoom skill trong highlight", "Zoom skills in highlights")
	camera.button_pressed = Cfg.FLAIR_CAMERA
	camera.toggled.connect(func(on: bool) -> void: Cfg.FLAIR_CAMERA = on)
	UIK.place(camera, Vector2(40, 925), Vector2(410, 40))
	add_child(camera)
	var closeup := CheckBox.new()
	closeup.name = "HighlightCloseup"
	closeup.text = I18n.t("Cận cảnh skill / quỹ đạo bóng", "Close-up skills / ball arc")
	closeup.button_pressed = Cfg.FLAIR_CLOSEUP
	closeup.toggled.connect(func(on: bool) -> void: Cfg.FLAIR_CLOSEUP = on)
	UIK.place(closeup, Vector2(480, 925), Vector2(600, 40))
	add_child(closeup)
	status = UIK.wrap_label(I18n.t("Ảnh thu nhỏ ghi lại vị trí cầu thủ tại sự kiện. Bản xuất giữ thứ tự thời gian đã chọn.", "Thumbnails capture player positions at the event. Exports preserve chronological order."), 17, UIK.DIM, 1800)
	UIK.place(status, Vector2(40, 980), Vector2(1800, 70))
	add_child(status)
	exporter = HighlightExport.new()
	add_child(exporter)

func _choose_dir() -> void:
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	dialog.dir_selected.connect(func(dir: String) -> void: out_dir.text = dir.path_join("export_%d" % Time.get_unix_time_from_system()))
	dialog.close_requested.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(1000, 650))

func _valid(item: Dictionary) -> bool:
	return float(item["frm"]) >= 0.0 and float(item["until"]) > float(item["frm"]) and float(item["until"]) <= float(rec.get("duration", 10000)) and float(item["until"]) - float(item["frm"]) <= 120.0

func _select_items(limit: int) -> void:
	var order := range(items.size())
	order.sort_custom(func(a: int, b: int) -> bool: return int(items[a]["weight"]) > int(items[b]["weight"]))
	for i in checks.size():
		(checks[i] as CheckBox).button_pressed = limit < 0 or order.find(i) < limit

func _preview(item: Dictionary) -> void:
	if not _valid(item):
		status.text = I18n.t("Mốc kết thúc phải sau mốc bắt đầu; mỗi clip tối đa 120 giây.", "End time must be after start time; max 120s per clip.")
		return
	main.preview_highlight(rec, item, items)

func _export() -> void:
	var chosen: Array = []
	for i in items.size():
		if (checks[i] as CheckBox).button_pressed:
			if not _valid(items[i]):
				status.text = I18n.t("Có clip có khoảng thời gian không hợp lệ (tối đa 120 giây).", "A selected clip has an invalid time range (max 120s).")
				return
			chosen.append(items[i])
	if chosen.is_empty():
		status.text = I18n.t("Chọn ít nhất một tình huống để xuất.", "Select at least one highlight to export.")
		return
	if HighlightExport.ffmpeg_path() == "":
		status.text = I18n.t("Chưa có FFmpeg. Đặt ffmpeg.exe vào tools/bin để xuất MP4.", "FFmpeg not found. Place ffmpeg.exe in tools/bin to export MP4.")
		return
	var job := Highlights.write_job(rec, chosen, out_dir.text, replay.button_pressed)
	if job == "" or not exporter.start(job):
		status.text = I18n.t("Không bắt đầu được xuất video. Kiểm tra thư mục đầu ra.", "Could not start export. Check output directory.")
		return
	export_button.disabled = true
	back_button.disabled = true
	for button: Button in preview_buttons:
		button.disabled = true

func _process(_dt: float) -> void:
	if exporter != null and exporter.status != "":
		status.text = exporter.status
		if exporter.worker == null:
			export_button.disabled = false
			back_button.disabled = false
			for button: Button in preview_buttons:
				button.disabled = false

class Thumb extends Control:
	var frame := {}
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#164b39"))
		var scale_ := Vector2(size.x / Cfg.L, size.y / Cfg.W)
		draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color("#8aa99a"), false)
		draw_line(Vector2(size.x / 2, 0), Vector2(size.x / 2, size.y), Color("#8aa99a"))
		draw_arc(size / 2, 14, 0, TAU, 24, Color("#8aa99a"))
		for p: Array in frame.get("players", []):
			draw_circle(Vector2(float(p[0]), float(p[1])) * scale_, 3.5, Color("#ffc14d") if int(p[2]) == 0 else Color("#70baff"))
		var ball: Array = frame.get("ball", [52.5, 34.0])
		draw_circle(Vector2(float(ball[0]), float(ball[1])) * scale_, 2.5, Color.WHITE)
