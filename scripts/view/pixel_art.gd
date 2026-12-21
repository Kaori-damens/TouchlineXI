class_name PixelArt
extends RefCounted

## Tách lớp của Aseprite để giữ hai màu áo của từng đội.
const KIT := preload("res://assets/pixel/kit.png")
const STRIPE := preload("res://assets/pixel/stripe.png")
const ENAMEL := preload("res://assets/pixel/enamel.png")
const FACES := preload("res://assets/pixel/faces.png")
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

static func cap(v: CanvasItem, p: MPlayer, team: MTeam, at: Vector2, r: float, opacity := 1.0) -> void:
	var primary := team.c1
	if primary.s > 0.4:
		primary.v = minf(1.0, primary.v * 1.48)
	var secondary := team.c2
	if p.is_gk:
		primary = Color("#ffca28") if p.team == 0 else Color("#45dafa")
		secondary = Color("#1c2647")
	var unit := r / 13.0
	var corner := (at - Vector2.ONE * r).round()
	var dest := Rect2(corner, Vector2.ONE * 26.0 * unit)
	var tint := Color(Color.WHITE, opacity)
	v.draw_texture_rect(KIT, dest, false, Color(primary, opacity))
	v.draw_texture_rect(STRIPE, dest, false, Color(secondary, opacity))
	v.draw_texture_rect(ENAMEL, dest, false, tint)
	var portrait := (p.id if p.id != "" else p.name).hash() % 12
	v.draw_texture_rect_region(FACES, Rect2(corner + Vector2(6, 1) * unit, Vector2(14, 14) * unit),
			Rect2(portrait * 14, 0, 14, 14), tint)
	var number := str(p.num)
	var x := roundf(13.0 - number.length() * 2.5)
	for digit in number:
		v.draw_texture_rect_region(DIGITS, Rect2(corner + Vector2(x, 15) * unit, Vector2(4, 6) * unit),
				Rect2(int(digit) * 4, 0, 4, 6), tint)
		x += 5.0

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
