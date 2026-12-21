class_name PixelArt
extends RefCounted

const MARKER := preload("res://assets/pixel/marker.png")
const DIGITS := preload("res://assets/pixel/digits.png")
const PROPS := preload("res://assets/pixel/props.png")
const EFFECTS := preload("res://assets/pixel/effects.png")

# Theo thứ tự tag trong effects.aseprite, mỗi hàng sáu khung.
enum { IMPACT, TURN, FIRE, SPRINT, SLIDE, STARS, LIGHTNING, PULSE, TARGET, FLOW, TWIN, COMET, GOAL, LINK }
enum { BALL, BALL_2, BALL_3, BALL_4, GLOVE, BOOT, FACING, SHADOW, BALL_SHADOW, EYE, LOCK, MARK }
const MOTIFS := {
	"puzzle": 14, "rose": 15, "shards": 16, "wings": 17, "monster": 18, "void_trap": 19,
	"crown": 20, "speed_lines": 21, "prism": 22, "serpent": 23, "claws": 24, "chains": 25,
	"star_gold": 26, "metavision": 27,
}
const CYCLE := 0.45

static func player(v: CanvasItem, p: MPlayer, team: MTeam, at: Vector2, r: float, opacity := 1.0) -> void:
	var color := team.c1
	if p.is_gk:
		color = Color("#ffca28") if p.team == 0 else Color("#45dafa")
	var corner := (at - Vector2.ONE * r).round()
	v.draw_texture_rect(MARKER, Rect2(corner, Vector2.ONE * r * 2.0), false, Color(color, opacity))
	# Căn giữa cả cụm số, mỗi chữ số rộng 6 pixel, cách nhau 2 pixel.
	var ink := Color("#101728") if color.srgb_to_linear().get_luminance() > 0.20 else Color.WHITE
	var number := str(p.num)
	var unit := r / 12.0
	var x := 13 - 4 * number.length()
	for digit in number:
		var rect := Rect2(corner + Vector2(x, 7) * unit, Vector2(6, 10) * unit)
		v.draw_texture_rect_region(DIGITS, rect, Rect2(int(digit) * 6, 0, 6, 10), Color(ink, opacity))
		x += 8

static func prop(v: CanvasItem, id: int, pos: Vector2, size: float, angle := 0.0, col := Color.WHITE) -> void:
	v.draw_set_transform(pos.round(), angle)
	v.draw_texture_rect_region(PROPS, Rect2(Vector2.ONE * -size * 0.5, Vector2.ONE * size),
			Rect2(12 * id, 0, 12, 12), col)
	v.draw_set_transform(Vector2.ZERO, 0.0)

## Pha 0..1 cho hiệu ứng đơn, thời gian trận / CYCLE cho hiệu ứng lặp.
static func fx(v: CanvasItem, id: int, pos: Vector2, size: float, phase: float, tint := Color.WHITE, angle := 0.0, width := 0.0) -> void:
	var frame := posmod(floori(phase * 6.0), 6)
	var extent := Vector2(width if width > 0.0 else size, size)
	v.draw_set_transform(pos, angle)
	v.draw_texture_rect_region(EFFECTS, Rect2(-extent * 0.5, extent), Rect2(frame * 32, id * 32, 32, 32), tint)
	v.draw_set_transform(Vector2.ZERO, 0.0)

static func between(v: CanvasItem, id: int, start: Vector2, end: Vector2, size: float, phase: float, tint := Color.WHITE) -> void:
	var delta := end - start
	if delta.length_squared() < 0.01 or not delta.is_finite():
		return
	fx(v, id, (start + end) * 0.5, size, phase, tint, delta.angle(), delta.length())
