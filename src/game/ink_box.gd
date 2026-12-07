class_name InkBox
extends StyleBox
## The ink style's box (docs/reference/hud.md, **Shapes**): the shape every button, panel, trough,
## chip and card of the HUD takes from the theme. Square corners and an ink border; a hard ink
## shadow offset down and right, with no blur; slanted like italics (`slant`, CSS's skewX) and turned
## (`turn`) about its centre, while the control's text and icons stay upright; a bright fill's lighter
## cel band over its left share, cut on a diagonal; on a panel, ink halftone dots in its top-right
## corner fading out towards the lower left; on a card, a coloured header block with its band and
## dots, an ink line under it. Pressed, the box moves onto its shadow (`sink`); a raised one moves
## with its shadow (`offset`).
##
## The whole box is one triangle array (HudIcon.Pen), so one draw call, the dots included. It is
## built once per rect it is drawn in and kept (a box is shared by every control of its variation),
## so a redraw only hands the kept arrays to the renderer again.

## The cel band: the left share of the box, cut on a line square to this angle (CSS's
## linear-gradient angle: 0 points up, 90 right).
const BAND_SHARE := 0.3
const BAND_ANGLE := 112.0
## The panels' halftone: a dot this far from the next, this big, of the ink at this strength in the
## top-right corner, fading along FADE_ANGLE to nothing at FADE_END of the way across.
const DOT_PERIOD := 12.0
const DOT_RADIUS := 2.5
const DOT_STRENGTH := 0.5
const FADE_ANGLE := 205.0
const FADE_END := 0.58
## A card's header block: its band (a wider share than a button's) and its dots.
const HEADER_BAND_SHARE := 0.44
const HEADER_BAND_ANGLE := 118.0
const HEADER_DOT_PERIOD := 10.0
const HEADER_DOT_RADIUS := 2.35
const HEADER_DOT_STRENGTH := 0.3
const HEADER_LINE := 4.0
## How many rects a box keeps its drawing for; a new one past that drops the oldest.
const KEPT := 8

@export var fill: Color = Color.WHITE
## The lighter band over the left share; transparent for none.
@export var band: Color = Color.TRANSPARENT
## The border's width, in pixels, and its colour: ink, but for a selected card's cyan.
@export var border: float = 4.0
@export var border_color: Color = Hud.INK
## The hard shadow's offset; zero for none.
@export var shadow: Vector2 = Vector2.ZERO
## Degrees: negative leans the box right at the top, as italics do.
@export var slant: float = 0.0
## Degrees, clockwise, about the box's centre.
@export var turn: float = 0.0
## The box with its shadow moved (a raised tab), and the box alone moved onto its shadow (pressed).
@export var offset: Vector2 = Vector2.ZERO
@export var sink: Vector2 = Vector2.ZERO
## A bottom panel docked on the screen's edge: no border and no shadow, an ink line `border` thick
## along its top.
@export var docked: bool = false
## The panel's halftone in its top-right corner.
@export var halftone: bool = false
## A card's header block across its top, inside the border, this tall (0 for none): its fill, its
## band and dots, and an ink line under it.
@export var header: float = 0.0
@export var header_fill: Color = Color.WHITE
@export var header_band: Color = Color.TRANSPARENT

var _kept: Dictionary[Rect2, HudIcon.Pen] = {}


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var pen: HudIcon.Pen = _kept.get(rect)
	if pen == null:
		pen = HudIcon.Pen.new()
		paint(pen, rect)
		if _kept.size() >= KEPT:
			# The oldest goes; a dictionary keeps its keys in the order they came.
			_kept.erase(_kept.keys()[0])
		_kept[rect] = pen
	pen.draw_on(to_canvas_item)


## A copy with every setting (the exported ones; not the kept drawings), for a variation's other
## states.
func copy() -> InkBox:
	return duplicate() as InkBox


## Adds the box drawn in `rect` to `pen`.
func paint(pen: HudIcon.Pen, rect: Rect2) -> void:
	var at := Rect2(rect.position + offset, rect.size)
	if docked:
		_paint_docked(pen, at)
		return
	var local := Rect2(-at.size / 2.0, at.size)
	var place := frame(at.get_center(), slant, turn)
	if shadow != Vector2.ZERO and shadow != sink:
		var cast := Transform2D(place.x, place.y, place.origin + shadow)
		pen.add_fill(cast * corners(local), Hud.INK, true)
	place.origin += sink
	pen.add_fill(place * corners(local), fill, border <= 0.0)
	if band.a > 0.0:
		pen.add_fill(place * band_shape(local, BAND_SHARE, BAND_ANGLE), band, false)
	if header > 0.0:
		var block := Rect2(local.position + Vector2(border, border), Vector2(local.size.x - 2.0 * border, header))
		pen.add_fill(place * corners(block), header_fill, false)
		if header_band.a > 0.0:
			pen.add_fill(place * band_shape(block, HEADER_BAND_SHARE, HEADER_BAND_ANGLE), header_band, false)
		dots(pen, place, block, HEADER_DOT_PERIOD, HEADER_DOT_RADIUS, Color(Hud.INK, HEADER_DOT_STRENGTH))
		pen.add_fill(place * corners(Rect2(block.position.x, block.end.y, block.size.x, HEADER_LINE)), Hud.INK, false)
	if halftone:
		dots(pen, place, local.grow(-border), DOT_PERIOD, DOT_RADIUS, Color(Hud.INK, DOT_STRENGTH), local)
	if border > 0.0:
		pen.add_stroke(place * corners(local.grow(-border / 2.0)), border, border_color, true)


## A docked panel: its fill, the ink line along its top and the halftone.
func _paint_docked(pen: HudIcon.Pen, at: Rect2) -> void:
	pen.add_fill(corners(at), fill, false)
	dots(pen, Transform2D(0.0, at.position), docked_dots(at.size, border), DOT_PERIOD, DOT_RADIUS,
		Color(Hud.INK, DOT_STRENGTH), Rect2(Vector2.ZERO, at.size))
	pen.add_fill(corners(Rect2(at.position, Vector2(at.size.x, border))), Hud.INK, false)


## Where a docked panel `size` big, its top line `line` thick, lays its dots out, from its own origin:
## under the line, so a cover over part of it (the card strip's fade) can lay out the same grid.
static func docked_dots(size: Vector2, line: float) -> Rect2:
	return Rect2(Vector2(0, line), size - Vector2(0, line))


## A slanted box (`slant` degrees) in `rect` of the space `place` maps from, as a strip or a chip on
## a card is drawn: its hard shadow (`shadow`, none when zero), `fill` and its ink border.
static func slab(pen: HudIcon.Pen, place: Transform2D, rect: Rect2, slant_degrees: float, color: Color,
		width: float, cast: Vector2) -> void:
	var local := Rect2(-rect.size / 2.0, rect.size)
	var at := place * frame(rect.get_center(), slant_degrees, 0.0)
	if cast != Vector2.ZERO:
		pen.add_fill(Transform2D(at.x, at.y, at.origin + cast) * corners(local), Hud.INK, true)
	pen.add_fill(at * corners(local), color, width <= 0.0)
	if width > 0.0:
		pen.add_stroke(at * corners(local.grow(-width / 2.0)), width, Hud.INK, true)


## The map from a box's own space, centred on its middle, to its place: slanted by `slant_degrees`
## (CSS's skewX), turned by `turn_degrees` and moved to `centre`.
static func frame(centre: Vector2, slant_degrees: float, turn_degrees: float) -> Transform2D:
	var skewed := Transform2D(Vector2(1, 0), Vector2(tan(deg_to_rad(slant_degrees)), 1), Vector2.ZERO)
	var place := skewed.rotated(deg_to_rad(turn_degrees))
	place.origin = centre
	return place


static func corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)])


## How far along a CSS linear gradient at `angle_degrees` across `rect` the point `at` lies, 0 at
## its start corner and 1 at the opposite one.
static func along(rect: Rect2, angle_degrees: float, at: Vector2) -> float:
	var angle := deg_to_rad(angle_degrees)
	var direction := Vector2(sin(angle), -cos(angle))
	var length := absf(rect.size.x * sin(angle)) + absf(rect.size.y * cos(angle))
	return (at - rect.get_center()).dot(direction) / length + 0.5


## The part of `rect` within `share` of a gradient at `angle_degrees`: the cel band's shape.
static func band_shape(rect: Rect2, share: float, angle_degrees: float) -> PackedVector2Array:
	var angle := deg_to_rad(angle_degrees)
	var direction := Vector2(sin(angle), -cos(angle))
	var length := absf(rect.size.x * sin(angle)) + absf(rect.size.y * cos(angle))
	var limit := (share - 0.5) * length
	var shape := PackedVector2Array()
	var points := corners(rect)
	for i: int in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var da := (a - rect.get_center()).dot(direction) - limit
		var db := (b - rect.get_center()).dot(direction) - limit
		if da <= 0.0:
			shape.append(a)
		if (da < 0.0) != (db < 0.0):
			shape.append(a.lerp(b, da / (da - db)))
	return shape


## The halftone over `rect` (in the space `place` maps from): a dot of `color` every `period` px,
## `radius` across, its grid from `rect`'s corner. Given a `fade_span` (the whole panel, in the same
## space), the dots fade from `color` at its top-right corner to nothing FADE_END of the way to its
## lower left (corner_fade).
static func dots(pen: HudIcon.Pen, place: Transform2D, rect: Rect2, period: float, radius: float, color: Color,
		fade_span: Rect2 = Rect2()) -> void:
	var columns := floori(rect.size.x / period)
	var rows := floori(rect.size.y / period)
	for row: int in rows:
		for column: int in columns:
			var at := rect.position + Vector2(column + 0.5, row + 0.5) * period
			var strength := color.a
			if fade_span.has_area():
				strength *= corner_fade(fade_span, at)
				if strength < 0.02:
					continue
			pen.add_dot(place * at, radius, Color(color, strength))


## The panels' halftone strength at `at` in a panel `span`: 1 at its top-right corner, falling to 0
## FADE_END of the way along FADE_ANGLE.
static func corner_fade(span: Rect2, at: Vector2) -> float:
	return clampf(1.0 - along(span, FADE_ANGLE, at) / FADE_END, 0.0, 1.0)
