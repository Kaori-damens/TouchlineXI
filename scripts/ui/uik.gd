class_name UIK
extends RefCounted

## Bộ dựng giao diện dùng chung — tông tối kiểu eFootball, chữ trắng, điểm nhấn xanh ngọc.

const BG := Color("#0b111b")
const PANEL := Color("#141e2d")
const PANEL2 := Color("#1b2840")
const LINE := Color("#2b3d5c")
const TEXT := Color("#eef3fb")
const DIM := Color("#8fa3c0")
const ACCENT := Color("#19e3a1")
const BLUE := Color("#3fa9f5")
const GOLD := Color("#ffd166")
const RED := Color("#ff5d5d")
const ORANGE := Color("#ff9f43")
const PURPLE := Color("#b388ff")

static var _bold: FontVariation

static func bold() -> FontVariation:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.6
	return _bold

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = ThemeDB.fallback_font
	t.default_font_size = 18
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", sbox(PANEL, LINE, 10, 1))
	var clear := StyleBoxFlat.new()
	clear.bg_color = Color(0, 0, 0, 0)
	t.set_stylebox("panel", "ScrollContainer", clear)
	t.set_stylebox("grabber", "VScrollBar", sbox(LINE, LINE, 6, 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", sbox(DIM, DIM, 6, 0))
	t.set_stylebox("scroll", "VScrollBar", sbox(PANEL2, PANEL2, 6, 0))
	t.set_stylebox("panel", "TooltipPanel", sbox(Color("#0e1726"), ACCENT, 8, 1))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", 17)
	# Thanh trượt
	t.set_stylebox("slider", "HSlider", sbox(LINE, LINE, 4, 0, 6))
	t.set_stylebox("grabber_area", "HSlider", sbox(ACCENT, ACCENT, 4, 0, 6))
	t.set_stylebox("grabber_area_highlight", "HSlider", sbox(ACCENT, ACCENT, 4, 0, 6))
	return t

static func sbox(bg: Color, border := LINE, radius := 10, bw := 1, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s

static func label(text: String, fs := 18, col := TEXT, is_bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if is_bold:
		l.add_theme_font_override("font", bold())
	return l

static func wrap_label(text: String, fs := 16, col := DIM, width := 300.0) -> Label:
	var l := label(text, fs, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l

static func button(text: String, cb: Callable, col := PANEL2, fs := 18, active := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	style_button(b, col, active)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b

static func style_button(b: Button, col: Color, active := false) -> void:
	var base := col
	var border := LINE
	if active:
		base = col.lerp(ACCENT, 0.25)
		border = ACCENT
	b.add_theme_stylebox_override("normal", sbox(base, border, 8, 2 if active else 1))
	b.add_theme_stylebox_override("hover", sbox(base.lightened(0.12), ACCENT if active else DIM, 8, 2 if active else 1))
	b.add_theme_stylebox_override("pressed", sbox(base.darkened(0.15), ACCENT, 8, 2))
	b.add_theme_stylebox_override("disabled", sbox(base.darkened(0.3), LINE, 8, 1))
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))

static func panel(bg := PANEL, border := LINE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(bg, border, 10, 1, 12))
	return p

static func vbox(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep := 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func place(c: Control, pos: Vector2, sz: Vector2) -> Control:
	c.position = pos
	c.size = sz
	return c

static func sta_color(s: float) -> Color:
	if s > 65.0:
		return Color("#3ddc84")
	if s > 45.0:
		return Color("#ffd166")
	if s > 30.0:
		return Color("#ff9f43")
	return Color("#ff5d5d")

static func rating_color(r: float) -> Color:
	if r >= 8.0:
		return Color("#19e3a1")
	if r >= 7.0:
		return Color("#9be15d")
	if r >= 6.0:
		return Color("#ffd166")
	return Color("#ff7b6b")

static func stat_color(v: float) -> Color:
	if v >= 90.0:
		return Color("#19e3a1")
	if v >= 80.0:
		return Color("#9be15d")
	if v >= 70.0:
		return Color("#ffd166")
	if v >= 60.0:
		return Color("#ff9f43")
	return Color("#ff5d5d")

static func fit_color(f: float) -> Color:
	if f >= 0.95:
		return Color("#19e3a1")
	if f >= 0.85:
		return Color("#ffd166")
	return Color("#ff5d5d")


## Thanh ngang đơn giản (vẽ tay).
class Bar extends Control:
	var value := 0.5
	var col := Color.WHITE
	var bg := Color(1, 1, 1, 0.08)
	func _init(v := 0.5, c := Color.WHITE, sz := Vector2(100, 8)) -> void:
		value = v
		col = c
		custom_minimum_size = sz
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func set_v(v: float, c: Color) -> void:
		value = v
		col = c
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), bg)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * clampf(value, 0.0, 1.0), size.y)), col)
