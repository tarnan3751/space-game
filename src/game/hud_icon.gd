class_name HudIcon
extends Control
## A HUD icon drawn in code, vector, from no asset file, in the set the owner chose, "Sticker"
## (docs/reference/hud.md, **Icons**): chunky objects in full colour, each part a flat fill with its
## cel shading and an ink outline with round joins, cut out like a sticker, the whole silhouette
## under a paper keyline, an ink edge past it and the HUD's hard shadow. Each icon has its own
## colours; a caller that prints a mark in one colour for its role (the paper cross on a red close
## button) gives that colour (`tint`). Every icon is drawn twice over: the large drawing above
## SMALL_SIZE px, the small one at it and under (no keyline, no shadow, a heavier outline, the fine
## details dropped, the strokes widened), picked by the size it is drawn at. The shapes are laid out
## on a 64-unit box (ICON_BOX), scaled to the rect they are painted into; the sticker's edge reaches
## a little past it. A control draws only when it is built or resized, and the whole icon is one
## triangle array, so one draw call (`Pen`).

## The box the Pen's own shapes are laid out in (fit(): the sector map's minimap), its outline, the
## edge between two facets and the offset of a shape's shadow, in units.
const BOX := 40.0
const OUTLINE := 2.5
const EDGE := 2.0
const SHADOW_OFFSET := Vector2(2, 2)
## The icons' box, in units: the set's grid.
const ICON_BOX := 64.0
## At this size and under (the rect's shorter side, px) an icon takes its small drawing.
const SMALL_SIZE := 32.0
## The large drawing, in units: a part's ink outline, the paper keyline round the whole silhouette,
## the ink past the keyline, and the hard shadow's offset.
const STICKER_OUTLINE := 3.0
const KEYLINE := 2.6
const KEY_INK := 1.6
const STICKER_SHADOW := Vector2(3, 3.6)
## The small drawing's outline, in units, and how much wider its strokes are.
const SMALL_OUTLINE := 4.6
const SMALL_STROKE := 1.25
## A detail's outline (a mark inside a part, not on the silhouette) as a share of a part's.
const DETAIL_OUTLINE := 0.7
## The most a sampled curve strays from the true one, in units: under a tenth of a pixel at 128 px.
const CURVE_TOLERANCE := 0.04
## The most bytes the tessellated icons kept hold (_drawings), counted from their arrays (a point eight
## bytes, a colour sixteen): past it the oldest are dropped.
const DRAWINGS_BYTES := 4 * 1024 * 1024
## How far a placed curve may stray from its sampled points when they are thinned (px).
const THIN := 0.12
## How many numbers each path command takes (_path).
const PATH_ARGS := {"M": 2, "L": 2, "H": 1, "V": 1, "A": 7, "C": 6, "Q": 4, "Z": 0}
## A hole in a filled shape narrower than this (px) is filled over (_fill).
const HOLE_MIN := 1.5
## The starburst ("starburst"): its points, its inner radius as a share of its outer, its turn, its
## ink outline and its hard shadow, in pixels.
const BURST_POINTS := 12
const BURST_INNER := 0.74
const BURST_TURN := 10.0
const BURST_OUTLINE := 2.5
const BURST_SHADOW := Vector2(3, 3)

## The resources, "metal", "crystal" and "antimatter", and "drones"; "army" (the army's housing);
## a unit's crew, "human", "piloted" or "autonomous"; an ability's effect, "swarm", "emp" or
## "strike"; a mark, "lock", "clock", "chevron", "star", "skull", "cross", "gear", "alert", "info",
## "speaker", "muted" or "scan"; the info panel's stat marks, "hull", "damage", "range", "rate",
## "targets" or "hidden"; or "starburst", a count's badge. Anything else draws a plain gem.
var kind: String = ""
## The whole mark in one colour, its inner marks in ink or paper against it (a role's: the paper
## cross on a red close button); transparent, the icon's own colours.
var tint: Color = Color.TRANSPARENT

## Each kind's drawing, parsed once from the table (_table).
static var _icons: Dictionary[String, IconDef] = {}
## The icons tessellated, each kind at each side in each tint ("kind:side:tint"), oldest first, and
## the bytes their arrays hold; DRAWINGS_BYTES at most, the oldest dropped first past it (a walk
## through the base's panels and the battle's tray keeps about thirty-five, 1.3 MB; every kind at four sides
## already fills it).
static var _drawings: Dictionary[String, Drawing] = {}
static var _drawings_bytes: int = 0


func _draw() -> void:
	var pen := Pen.new()
	paint(pen, kind, Rect2(Vector2.ZERO, size), tint)
	pen.draw(self)


## What the icon draws covers, in its parent's coordinates: its rect, and past it, when the large
## drawing, the sticker's keyline, ink edge and hard shadow (extent_of).
func drawn_rect() -> Rect2:
	return extent_of(get_rect())


## What an icon painted into `rect` covers: the box it is fitted to, grown by the sticker's keyline,
## ink edge and antialiasing when the large drawing, its hard shadow further down and right.
static func extent_of(rect: Rect2) -> Rect2:
	var side := float(roundi(minf(rect.size.x, rect.size.y)))
	var box := Rect2(rect.position + (rect.size - Vector2.ONE * side) * 0.5, Vector2.ONE * side)
	if side <= SMALL_SIZE:
		return box.grow(SMALL_OUTLINE / 2.0 * side / ICON_BOX + Pen.FEATHER / 2.0)
	var scale := side / ICON_BOX
	var grow := (STICKER_OUTLINE / 2.0 + KEYLINE + KEY_INK) * scale + Pen.FEATHER / 2.0
	return box.grow_individual(grow, grow, grow + STICKER_SHADOW.x * scale, grow + STICKER_SHADOW.y * scale)


## Shows another icon; it redraws only when it changed.
func show_icon(new_kind: String) -> void:
	if new_kind == kind:
		return
	kind = new_kind
	queue_redraw()


## Adds the `icon`, fitted to `rect`, to `pen`: the large drawing, or the small one at SMALL_SIZE and
## under; in its own colours, or all in `tint` unless it is transparent. The icon is a square of the
## rect's shorter side rounded to a whole pixel, centred in the rect (a rect that is not square
## leaves room either side of it), at the rect's own position, fractions of a pixel included. Each
## kind at each side in each tint is tessellated once and kept (_drawings): painting it again only
## copies its triangles into the pen at the square's corner.
static func paint(pen: Pen, icon: String, rect: Rect2, tint: Color = Color.TRANSPARENT) -> void:
	if icon == "starburst":
		pen.fit(rect)
		for shadow: bool in [true, false]:
			pen.shadow = shadow
			_starburst(pen, Hud.GOLD if tint.a == 0.0 else tint)
		pen.shadow = false
		return
	var side := roundi(minf(rect.size.x, rect.size.y))
	if side <= 0:
		return
	var key := "%s:%d:%s" % [icon, side, tint.to_html()]
	var drawing: Drawing = _drawings.get(key)
	if drawing == null:
		var fresh := Pen.new()
		_tessellate(fresh, icon, side, tint)
		drawing = fresh.flattened()
		_keep(key, drawing)
	pen.add_triangles(drawing.points, drawing.colors, rect.position + (rect.size - Vector2.ONE * side) * 0.5)


## Keeps `drawing` under `key`, dropping the oldest drawings kept while they hold more than
## DRAWINGS_BYTES.
static func _keep(key: String, drawing: Drawing) -> void:
	_drawings[key] = drawing
	_drawings_bytes += drawing.bytes()
	while _drawings_bytes > DRAWINGS_BYTES and _drawings.size() > 1:
		var oldest: String = _drawings.keys()[0]
		_drawings_bytes -= _drawings[oldest].bytes()
		_drawings.erase(oldest)


## Draws `icon`, `side` px square at the origin, into `pen`, as paint() describes.
static func _tessellate(pen: Pen, icon: String, side: int, tint: Color) -> void:
	var def := _def(icon)
	var scale := side / ICON_BOX
	var place := Transform2D(0.0, Vector2(scale, scale), 0.0, Vector2.ZERO)
	var small := side <= SMALL_SIZE
	var outline := (SMALL_OUTLINE if small else STICKER_OUTLINE) * scale
	if not small:
		# Under the whole icon, its silhouette three times: the hard shadow, the ink edge and the
		# paper keyline.
		var grow := (STICKER_OUTLINE / 2.0 + KEYLINE + KEY_INK) * scale
		var cast := Transform2D(0.0, Vector2(scale, scale), 0.0, place.origin + STICKER_SHADOW * scale)
		for layer: int in 3:
			for part: Part in def.parts:
				if part.silhouette:
					_grown(pen, part, cast if layer == 0 else place, scale,
						(STICKER_OUTLINE / 2.0 + KEYLINE) * scale if layer == 2 else grow,
						Hud.PAPER if layer == 2 else Hud.INK)
	for part: Part in def.parts:
		if small and not part.small:
			continue
		_part(pen, def, part, place, scale, outline, small, tint)


## The drawing of `icon`, parsed from the table once; a plain gem for an unknown kind.
static func _def(icon: String) -> IconDef:
	if _icons.is_empty():
		_icons = _table()
	return _icons.get(icon, _icons["gem"])


## `part`'s silhouette grown `grow` px past its edge, in `color`: a fill, or a stroke widened.
static func _grown(pen: Pen, part: Part, place: Transform2D, scale: float, grow: float, color: Color) -> void:
	if part.width > 0.0:
		_fill(pen, _stroke(part, place, part.width * scale / 2.0 + grow), color)
	else:
		_fill(pen, Geometry2D.offset_polygon(_thin(place * part.lines[0]), grow, Geometry2D.JOIN_ROUND), color)


## One part: a stroke over its ink one, or a fill, its shading and its ink outline. The outline is
## drawn under the fill grown half its width, and the fill and its shading shrunk half its width over
## it: the same pixels as an outline stroked over them.
static func _part(pen: Pen, def: IconDef, part: Part, place: Transform2D, scale: float, outline: float,
		small: bool, tint: Color) -> void:
	var color := _colour(def, part, tint)
	var width := outline * (DETAIL_OUTLINE if part.detail() else 1.0)
	if part.width > 0.0:
		var half := part.width * scale * (SMALL_STROKE if small else 1.0) / 2.0
		if color != Hud.INK:
			_fill(pen, _stroke(part, place, half + width), Hud.INK)
		_fill(pen, _stroke(part, place, half), color)
		return
	var shape := _thin(place * part.lines[0])
	var inner: Array[PackedVector2Array] = []
	if color == Hud.INK:
		inner.append(shape)
	else:
		_fill(pen, Geometry2D.offset_polygon(shape, width / 2.0, Geometry2D.JOIN_ROUND), Hud.INK)
		inner = Geometry2D.offset_polygon(shape, -width / 2.0, Geometry2D.JOIN_ROUND)
	_fill(pen, inner, color)
	for shade: Part in part.shades:
		if small and not shade.small:
			continue
		var shade_color := _colour(def, shade, tint)
		var cut: Array[PackedVector2Array] = []
		if shade.width > 0.0:
			cut = _stroke(shade, place, shade.width * scale / 2.0)
		else:
			cut.append(_thin(place * shade.lines[0]))
		if shade.role == "accent" or shade.role == "paper":
			var ring := width * DETAIL_OUTLINE / 2.0
			var edge: Array[PackedVector2Array] = []
			var face: Array[PackedVector2Array] = []
			for piece: PackedVector2Array in cut:
				edge.append_array(Geometry2D.offset_polygon(piece, ring, Geometry2D.JOIN_ROUND))
				face.append_array(Geometry2D.offset_polygon(piece, -ring, Geometry2D.JOIN_ROUND))
			_fill(pen, _within(edge, inner), Hud.INK)
			cut = face
		_fill(pen, _within(cut, inner), shade_color)


## A part's colour: its role's in the icon's three colours (the body's, its light's, its dark's), ink,
## paper or its accent's own; or, under a `tint`, the tint, its ink and paper marks in ink against a
## light tint and in paper against a dark one.
static func _colour(def: IconDef, part: Part, tint: Color) -> Color:
	if tint.a > 0.0:
		if part.role == "ink" or part.role == "paper":
			return Hud.INK if tint.get_luminance() > 0.5 else Hud.PAPER
		return tint
	match part.role:
		"body":
			return def.base
		"light":
			return def.light
		"dark":
			return def.dark
		"ink":
			return Hud.INK
		"paper":
			return Hud.PAPER
	return part.color


## `part`'s stroke `half` px either side of its lines, round joined, its ends round or square cut.
static func _stroke(part: Part, place: Transform2D, half: float) -> Array[PackedVector2Array]:
	var end := Geometry2D.END_JOINED if part.closed else (Geometry2D.END_ROUND if part.round_cap else Geometry2D.END_BUTT)
	var out: Array[PackedVector2Array] = []
	for line: PackedVector2Array in part.lines:
		out.append_array(Geometry2D.offset_polyline(_thin(place * line), half, Geometry2D.JOIN_ROUND, end))
	return out


## `points` (px) with the points dropped that the line from the last point kept to a later one
## passes within THIN of: the curves are sampled for the largest icon, finer than a smaller one needs.
static func _thin(points: PackedVector2Array) -> PackedVector2Array:
	var kept := PackedVector2Array([points[0]])
	var from := 0
	var to := 2
	while to < points.size():
		var start := points[from]
		var end := points[to]
		var straight := true
		for k: int in range(from + 1, to):
			if Geometry2D.get_closest_point_to_segment(points[k], start, end).distance_squared_to(points[k]) > THIN * THIN:
				straight = false
				break
		if not straight:
			from = to - 1
			kept.append(points[from])
		to += 1
	kept.append(points[points.size() - 1])
	return kept


## The parts of `shapes` inside `region` (simple polygons each).
static func _within(shapes: Array[PackedVector2Array], region: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for shape: PackedVector2Array in shapes:
		for area: PackedVector2Array in region:
			out.append_array(Geometry2D.intersect_polygons(shape, area))
	return out


## Fills `polygons`, as Geometry2D's boolean and offset functions return them: outer contours and the
## holes in them, wound the other way. A contour with a hole is cut in two across the hole, the halves
## overlapping by up to a pixel, so their feathers leave no seam; a hole under HOLE_MIN px across is
## filled over.
static func _fill(pen: Pen, polygons: Array[PackedVector2Array], color: Color, depth: int = 0) -> void:
	if polygons.size() == 1:
		_fill_simple(pen, polygons[0], color)
		return
	var holes: Array[PackedVector2Array] = []
	var outers: Array[PackedVector2Array] = []
	for polygon: PackedVector2Array in polygons:
		var hole := false
		for other: PackedVector2Array in polygons:
			if other != polygon and Geometry2D.is_polygon_clockwise(other) != Geometry2D.is_polygon_clockwise(polygon) \
					and Geometry2D.is_point_in_polygon(polygon[0], other):
				hole = true
				break
		if hole:
			holes.append(polygon)
		else:
			outers.append(polygon)
	for outer: PackedVector2Array in outers:
		var inside: Array[PackedVector2Array] = []
		var cut_through := Rect2()
		for hole: PackedVector2Array in holes:
			var box := _bounds(hole)
			if box.size.x >= HOLE_MIN and Geometry2D.is_point_in_polygon(hole[0], outer):
				inside.append(hole)
				cut_through = box
		if inside.is_empty() or depth > 4:
			_fill_simple(pen, outer, color)
			continue
		var bounds := _bounds(outer).grow(2.0)
		var cut := cut_through.get_center().x
		var overlap := minf(Pen.FEATHER, cut_through.size.x / 4.0)
		for half: Rect2 in [Rect2(bounds.position, Vector2(cut + overlap - bounds.position.x, bounds.size.y)),
				Rect2(Vector2(cut - overlap, bounds.position.y), Vector2(bounds.end.x - cut + overlap, bounds.size.y))]:
			var pieces := Geometry2D.intersect_polygons(outer, InkBox.corners(half))
			for hole: PackedVector2Array in inside:
				var left: Array[PackedVector2Array] = []
				for piece: PackedVector2Array in pieces:
					left.append_array(Geometry2D.clip_polygons(piece, hole))
				pieces = left
			_fill(pen, pieces, color, depth + 1)


## A simple polygon filled, its edge antialiased: shrunk half a pixel, thinned, then feathered a pixel
## out.
static func _fill_simple(pen: Pen, polygon: PackedVector2Array, color: Color) -> void:
	var shrunk := Geometry2D.offset_polygon(polygon, -0.5 * Pen.FEATHER, Geometry2D.JOIN_MITER)
	if shrunk.is_empty():
		pen.add_fill(polygon, color, true)
	for piece: PackedVector2Array in shrunk:
		# The offsets' round joins sample their arcs finely: thinned like a curve.
		pen.add_fill(_thin(piece) if piece.size() > 3 else piece, color, true)


static func _bounds(points: PackedVector2Array) -> Rect2:
	var box := Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		box = box.expand(point)
	return box


## A starburst of BURST_POINTS points round the box's centre, its inner radius BURST_INNER of its
## outer, turned BURST_TURN degrees: flat in the colour, in a BURST_OUTLINE ink outline over a
## BURST_SHADOW hard shadow, both in pixels whatever the burst's size.
static func _starburst(pen: Pen, tint: Color) -> void:
	var centre := Vector2(20, 20)
	var points := PackedVector2Array()
	var outer := 18.0
	for k: int in BURST_POINTS * 2:
		var radius := outer if k % 2 == 0 else outer * BURST_INNER
		var angle := deg_to_rad(BURST_TURN) - PI / 2.0 + PI * k / BURST_POINTS
		points.append(centre + Vector2.from_angle(angle) * radius)
	if pen.shadow:
		pen.add_fill(pen.place(points, BURST_SHADOW), Hud.INK, true)
		return
	pen.add_fill(pen.place(points), tint, false)
	pen.add_stroke(pen.place(points), BURST_OUTLINE, Hud.INK, true)


## An icon tessellated: its triangles, three points each and no indices, for a square at the origin,
## and each point's colour. Shared: a pen copies them, never keeps them.
class Drawing:
	var points: PackedVector2Array
	var colors: PackedColorArray

	## What its arrays hold: a point is two floats, a colour four.
	func bytes() -> int:
		return points.size() * 8 + colors.size() * 16


# --- The set: every icon's parts on the 64-unit box ---------------------------------

## One icon's drawing: its three colours (its body's, its light's and its dark's) and its parts, in
## the order they are drawn.
class IconDef:
	var base: Color
	var light: Color
	var dark: Color
	var parts: Array[Part] = []

	func _init(base_color: String, light_color: String, dark_color: String, all: Array) -> void:
		base = Color(base_color)
		light = Color(light_color)
		dark = Color(dark_color)
		parts.assign(all)


## A part of an icon: its lines on the box (the first is a filled part's outline; a stroked one has
## any number), its role (which of the icon's colours it takes: "body", "light", "dark", "ink", "paper",
## or "accent", in its own colour), a stroke's width (0 for a fill) and its ends, whether it belongs to
## the silhouette under the icon, whether the small drawing keeps it, and the shading drawn over its
## fill (parts too). Built by the table's helpers (_poly, _circ and so on) and these setters, which
## return the part.
class Part:
	var lines: Array[PackedVector2Array] = []
	var closed: bool = true
	var role: String = "body"
	var color: Color = Color.WHITE
	var width: float = 0.0
	var round_cap: bool = true
	var silhouette: bool = true
	var small: bool = true
	var shades: Array[Part] = []

	## The part takes `new_role`; the silhouette holds a body, its light and its dark, and no mark.
	func as_role(new_role: String) -> Part:
		role = new_role
		silhouette = role == "body" or role == "light" or role == "dark"
		return self

	func dark() -> Part:
		return as_role("dark")

	func light() -> Part:
		return as_role("light")

	func ink() -> Part:
		return as_role("ink")

	func paper() -> Part:
		return as_role("paper")

	func accent(hex: String) -> Part:
		color = Color(hex)
		return as_role("accent")

	## Stroked `stroke_width` wide rather than filled.
	func stroked(stroke_width: float) -> Part:
		width = stroke_width
		return self

	## A stroke's ends cut square at its ends rather than round.
	func butt() -> Part:
		round_cap = false
		return self

	func sil(on: bool) -> Part:
		silhouette = on
		return self

	## A detail the small drawing drops.
	func large() -> Part:
		small = false
		return self

	func shaded(over: Array) -> Part:
		shades.assign(over)
		return self

	## A mark inside the icon rather than on its silhouette: its outline is thinner.
	func detail() -> bool:
		return not silhouette and (role == "ink" or role == "paper" or role == "accent")


## Every icon (tools/harness/out/ui-icons/gen_icons.py's ICONS, set A): its colours and its parts.
static func _table() -> Dictionary[String, IconDef]:
	var speaker := [6, 24, 18, 24, 32, 11, 32, 53, 18, 40, 6, 40]
	var icons: Dictionary[String, IconDef] = {
		"metal": IconDef.new("7FB2EE", "D6E8FF", "4470B0", [
			_poly([52, 17, 46, 30, 51, 51, 59, 36]).dark(),
			_poly([12, 30, 46, 30, 51, 51, 7, 51]).shaded([_rr(19, 37, 20, 7, 2).dark().large()]),
			_poly([19, 17, 52, 17, 46, 30, 12, 30]).light(),
		]),
		"crystal": IconDef.new("D05CFF", "F3CBFF", "8A22C8", [
			_poly([15, 25, 24, 34, 23, 56, 11, 56, 6, 39]).shaded([_poly([15, 25, 6, 39, 11, 56, 15, 56]).light()]),
			_poly([49, 27, 58, 41, 53, 56, 41, 56, 40, 36]).shaded([_poly([49, 27, 58, 41, 53, 56, 49, 56]).dark()]),
			_poly([32, 5, 43, 25, 37, 57, 27, 57, 21, 25]).shaded([_poly([32, 5, 21, 25, 27, 57, 32, 57]).light(),
				_poly([32, 5, 43, 25, 32, 25]).dark().large()]),
		]),
		"antimatter": IconDef.new("6B5BFF", "FFE135", "3A2BC0", [
			_ell(32, 32, 28, 10.5, -38).accent("FF4FC3").stroked(4.6).sil(true),
			_ell(32, 32, 28, 10.5, 38).accent("FF4FC3").stroked(4.6).sil(true).large(),
			_circ(32, 32, 11.5).shaded([_path("M32,20.5 A11.5,11.5 0 0 1 32,43.5 A17,17 0 0 0 32,20.5 Z").dark(),
				_circ(28.5, 28.5, 3.6).paper().large()]),
			_circ(53.5, 14.5, 4.6).accent("FFE135").sil(true),
			_circ(10.5, 14.5, 4.6).accent("FFE135").sil(true).large(),
		]),
		"drones": IconDef.new("3EDCFF", "C6F6FF", "1593C4", [
			_poly([23, 45, 18, 57, 24, 57, 28, 47]).dark(),
			_poly([41, 45, 46, 57, 40, 57, 36, 47]).dark(),
			_rr(8, 21, 6, 9, 2).dark(),
			_rr(50, 21, 6, 9, 2).dark(),
			_rr(6, 26, 52, 8, 4).dark(),
			_ell(11, 17, 11, 4.2, 0).paper().sil(true),
			_ell(53, 17, 11, 4.2, 0).paper().sil(true),
			_rr(18, 23, 28, 25, 11).shaded([_path("M22,34 Q22,26 30,25 L40,25 Q32,28 31,36 Z").light().large()]),
			_circ(32, 37, 7.5).paper(),
			_circ(33, 38, 3.4).ink(),
		]),
		"army": IconDef.new("FF8A1F", "FFD08F", "C7500A", [
			_path("M8,57 C8,43 19,38 32,38 C45,38 56,43 56,57 Z").shaded([
				_path("M32,38 C45,38 56,43 56,57 L44,57 C44,48 40,43 32,42 Z").dark()]),
			_circ(32, 22, 15).shaded([_path("M20,15 A15,15 0 0 1 32,7 A20,20 0 0 0 21,22 Z").light().large()]),
			_rr(21, 18, 24, 10, 5).accent("3EDCFF"),
		]),
		"clock": IconDef.new("FFFDF3", "FFFFFF", "CFCBE0", [
			_circ(32, 32, 24).shaded([_path("M32,8 A24,24 0 0 1 32,56 A33,33 0 0 0 32,8 Z").dark().large()]),
			_path("M32,17 L32,32 L42,38").ink().stroked(5.5).sil(false),
			_circ(32, 32, 3).ink().large(),
		]),
		"lock": IconDef.new("FFE135", "FFF48F", "D9A400", [
			_path("M20,31 V22 A12,12 0 0 1 44,22 V31").paper().stroked(7).butt().sil(true),
			_rr(12, 28, 40, 29, 6).shaded([_poly([12, 28, 26, 28, 18, 57, 12, 57]).light().large()]),
			_path("M32,38 A4.5,4.5 0 1 1 31.9,38 M32,42 L32,49").ink().stroked(5).sil(false),
		]),
		"star": IconDef.new("FFE135", "FFF8B8", "E0A000", [
			_star(32, 34, 27, 11.5, 5, -90).shaded([_poly([32, 7, 32, 34, 21.1, 25.1, 25.3, 24.7]).light(),
				_poly([32, 34, 57.7, 25.7, 39.1, 24.3]).dark().large(),
				_poly([32, 34, 47.9, 55.8, 43.0, 37.6]).dark().large()]),
		]),
		"skull": IconDef.new("FFFDF3", "FFFFFF", "CFCBE0", [
			_rr(21, 40, 22, 17, 4).shaded([_path("M28,48 V57 M36,48 V57").ink().stroked(2.6).sil(false).large()]),
			_path("M32,6 C46,6 54,16 54,28 C54,37 49,42 44,44 L20,44 C15,42 10,37 10,28 C10,16 18,6 32,6 Z").shaded([
				_path("M44,44 C49,42 54,37 54,28 C54,16 46,6 32,6 C42,10 47,20 46,30 C46,37 45,41 44,44 Z").dark().large()]),
			_ell(23, 29, 6, 7, 0).ink(),
			_ell(41, 29, 6, 7, 0).ink(),
			_poly([32, 35, 28.5, 41, 35.5, 41]).ink().large(),
		]),
		"gear": IconDef.new("FFFDF3", "FFFFFF", "CFCBE0", [
			_gear(32, 32, 26, 19, 8),
			_circ(32, 32, 8).ink(),
		]),
		"cross": IconDef.new("FF3B5C", "FF8FA3", "B8143A", [
			_poly([14, 8, 32, 26, 50, 8, 56, 14, 38, 32, 56, 50, 50, 56, 32, 38, 14, 56, 8, 50, 26, 32, 8, 14]),
		]),
		"chevron": IconDef.new("FFE135", "FFF48F", "D9A400", [
			_poly([22, 7, 48, 32, 22, 57, 12, 47, 27, 32, 12, 17]).shaded([_poly([22, 7, 48, 32, 41, 32, 17, 12]).light().large()]),
		]),
		"alert": IconDef.new("FF3B5C", "FF8FA3", "B8143A", [
			_circ(32, 32, 25).shaded([_path("M32,7 A25,25 0 0 0 7,32 A32,32 0 0 1 32,7 Z").light().large()]),
			_rr(28, 15, 8, 22, 3).paper(),
			_circ(32, 46, 4.6).paper(),
		]),
		"info": IconDef.new("3B2FB0", "7C6FF0", "1A124F", [
			_circ(32, 32, 25),
			_circ(32, 18, 4.6).paper(),
			_poly([26, 26, 36, 26, 36, 44, 40, 44, 40, 50, 24, 50, 24, 44, 28, 44, 28, 32, 26, 32]).paper(),
		]),
		"hull": IconDef.new("5BE36A", "C4F8B8", "1E9A3C", [
			_path("M32,5 L55,13 V31 C55,45 45,55 32,60 C19,55 9,45 9,31 V13 Z").shaded([
				_path("M32,5 L55,13 V31 C55,45 45,55 32,60 Z").dark()]),
			_plus(32, 31, 11, 4).paper().large(),
		]),
		"damage": IconDef.new("FF4A2E", "FF9166", "B81E0A", [
			_star(32, 32, 28, 15, 8, -80),
			_star(32, 32, 15, 7.5, 8, -58).accent("FFE135"),
		]),
		"range": IconDef.new("3EDCFF", "C6F6FF", "1593C4", [
			_path("M12,13 A39,39 0 0 1 51,52").stroked(6.5).butt(),
			_path("M12,27 A25,25 0 0 1 37,52").stroked(6.5).butt(),
			_circ(15, 49, 7.5).accent("FFE135").sil(true),
		]),
		"rate": IconDef.new("FFFDF3", "FFFFFF", "CFCBE0", [
			_rr(27, 4, 10, 10, 2).accent("FFE135").sil(true),
			_poly([48, 12, 54, 18, 50, 22, 44, 16]).accent("FFE135").sil(true).large(),
			_circ(32, 36, 21),
			_poly([36, 21, 24, 38, 31, 38, 28, 51, 40, 33, 33, 33]).accent("FF4A2E"),
		]),
		"targets": IconDef.new("FFFDF3", "FFFFFF", "CFCBE0", [
			_circ(32, 32, 17).stroked(6.5),
			_rr(28.5, 3, 7, 15, 2),
			_rr(28.5, 46, 7, 15, 2),
			_rr(3, 28.5, 15, 7, 2),
			_rr(46, 28.5, 15, 7, 2),
			_circ(32, 32, 5).accent("FF3B5C").sil(true),
		]),
		"hidden": IconDef.new("FFFDF3", "FFFFFF", "CFCBE0", [
			_path("M4,32 Q32,6 60,32 Q32,58 4,32 Z"),
			_circ(32, 32, 10.5).accent("8A6BFF"),
			_circ(32, 32, 4.5).ink().large(),
			_path("M13,55 L51,9").accent("FF3B5C").stroked(7).sil(true),
		]),
		"swarm": IconDef.new("8CFF5A", "D8FFC2", "3FB81E", [
			_hexagon(51, 15, 8.5, 30).dark(),
			_hexagon(53, 46, 6.5, 30).dark(),
			_hexagon(28, 34, 22, 30).shaded([_poly([28, 12, 8.9, 23, 8.9, 45, 14, 48, 14, 26, 28, 18]).light().large()]),
			_plus(28, 34, 12, 4.4).paper(),
		]),
		"emp": IconDef.new("5B8CFF", "B9CEFF", "2A4FC0", [
			_circ(32, 32, 24).stroked(6),
			_poly([38, 2, 16, 35, 29, 35, 24, 62, 49, 26, 35, 26, 42, 2]).accent("FFE135").sil(true),
		]),
		"strike": IconDef.new("FF3B5C", "FF8FA3", "B8143A", [
			_circ(27, 38, 19).stroked(6),
			_circ(27, 38, 5.5),
			_poly([53, 3, 61, 11, 40, 32, 44, 36, 22, 43, 29, 21, 33, 25]).accent("FFE135").sil(true),
		]),
		"human": IconDef.new("FF8A1F", "FFD08F", "C7500A", [
			_rr(19, 48, 26, 9, 3).dark(),
			_path("M9,36 C9,19 19,8 32,8 C45,8 55,19 55,36 L55,44 Q55,51 48,51 L16,51 Q9,51 9,44 Z").shaded([
				_path("M15,26 C18,17 24,12 32,11 C26,15 22,20 21,28 Z").light().large()]),
			_rr(15, 27, 34, 15, 7).accent("3EDCFF"),
			_rr(20, 31, 10, 4, 2).paper().large(),
		]),
		"piloted": IconDef.new("FF8A1F", "FFD08F", "C7500A", [
			_rr(38, 20, 23, 6, 2).dark(),
			_rr(17, 14, 25, 17, 5).shaded([_rr(21, 18, 10, 7, 2).accent("3EDCFF").large()]),
			_poly([6, 31, 58, 31, 54, 43, 10, 43]),
			_rr(5, 40, 54, 16, 8).dark(),
			_circ(15, 48, 4.3).paper(),
			_circ(32, 48, 4.3).paper(),
			_circ(49, 48, 4.3).paper(),
		]),
		"autonomous": IconDef.new("FF8A1F", "FFD08F", "C7500A", [
			_path("M32,19 L32,9").ink().stroked(4).sil(true),
			_circ(32, 7, 4.5).accent("3EDCFF").sil(true),
			_rr(5, 28, 8, 14, 2).dark(),
			_rr(51, 28, 8, 14, 2).dark(),
			_rr(11, 17, 42, 38, 7).shaded([_poly([11, 24, 24, 17, 18, 17, 11, 22]).light().large()]),
			_rr(17, 26, 30, 12, 5).ink(),
			_circ(25, 32, 3.2).accent("3EDCFF"),
			_circ(39, 32, 3.2).accent("3EDCFF"),
			_path("M24,46 H40").ink().stroked(3.4).sil(false).large(),
		]),
		"speaker": IconDef.new("FFFDF3", "FFFFFF", "CFCBE0", [
			_poly(speaker),
			_path("M40,23 Q47,32 40,41").stroked(5.5),
			_path("M47,14 Q60,32 47,50").stroked(5.5),
		]),
		"muted": IconDef.new("FFFDF3", "FFFFFF", "CFCBE0", [
			_poly(speaker),
			_path("M40,22 L58,42 M58,22 L40,42").accent("FF3B5C").stroked(6.5).sil(true),
		]),
		"scan": IconDef.new("1A124F", "3B2FB0", "0D0A1A", [
			_circ(32, 32, 25),
			_path("M32,32 L32,7 A25,25 0 0 1 54.6,21.4 Z").accent("3EDCFF"),
			_circ(32, 32, 13).accent("3EDCFF").stroked(2.6).sil(false).large(),
			_circ(44, 43, 3.6).accent("FFE135"),
			_circ(32, 32, 3.2).paper(),
		]),
		# Not in the set: a cut gem, for a resource with no icon of its own.
		"gem": IconDef.new("3EDCFF", "C6F6FF", "1593C4", [
			_poly([20, 12, 44, 12, 56, 26, 32, 56, 8, 26]).shaded([_poly([20, 12, 32, 26, 8, 26]).light()]),
		]),
	}
	return icons


## A part filled within the polygon through `coords` (x, y, x, y...).
static func _poly(coords: Array) -> Part:
	var points := PackedVector2Array()
	for i: int in range(0, coords.size(), 2):
		points.append(Vector2(float(coords[i]), float(coords[i + 1])))
	return _part_of([points], true)


static func _part_of(lines: Array, closed: bool) -> Part:
	var part := Part.new()
	part.lines.assign(lines)
	part.closed = closed
	return part


## A circle round (`cx`, `cy`), `r` across.
static func _circ(cx: float, cy: float, r: float) -> Part:
	return _ell(cx, cy, r, r, 0.0)


## An ellipse round (`cx`, `cy`), `rx` by `ry`, turned `degrees` about its centre.
static func _ell(cx: float, cy: float, rx: float, ry: float, degrees: float) -> Part:
	var points := PackedVector2Array()
	var steps := _steps(maxf(rx, ry), TAU)
	var turn := deg_to_rad(degrees)
	for i: int in steps:
		var angle := TAU * i / steps
		points.append(Vector2(cx, cy) + Vector2(rx * cos(angle), ry * sin(angle)).rotated(turn))
	return _part_of([points], true)


## A rectangle at (`x`, `y`), `w` by `h`, its corners rounded `r` (SVG's rect with rx).
static func _rr(x: float, y: float, w: float, h: float, r: float) -> Part:
	var radius := minf(r, minf(w, h) / 2.0)
	var points := PackedVector2Array()
	var corners: Array[Vector2] = [Vector2(x + w - radius, y + radius), Vector2(x + w - radius, y + h - radius),
		Vector2(x + radius, y + h - radius), Vector2(x + radius, y + radius)]
	var steps := maxi(_steps(radius, TAU) / 4, 2)
	for k: int in 4:
		var from := -PI / 2.0 + k * PI / 2.0
		for i: int in steps + 1:
			points.append(corners[k] + Vector2.from_angle(from + PI / 2.0 * i / steps) * radius)
	return _part_of([points], true)


## A star of `n` points round (`cx`, `cy`), its points `r1` out and its notches `r2`, the first point
## at `degrees`.
static func _star(cx: float, cy: float, r1: float, r2: float, n: int, degrees: float) -> Part:
	var points := PackedVector2Array()
	for i: int in n * 2:
		var angle := deg_to_rad(degrees + i * 180.0 / n)
		points.append(Vector2(cx, cy) + Vector2.from_angle(angle) * (r1 if i % 2 == 0 else r2))
	return _part_of([points], true)


## A cog of `n` teeth round (`cx`, `cy`): the teeth's tops `r1` out, their roots `r2`.
static func _gear(cx: float, cy: float, r1: float, r2: float, n: int) -> Part:
	var points := PackedVector2Array()
	var step := 360.0 / n
	for i: int in n:
		for at: Vector2 in [Vector2(-0.30, r2), Vector2(-0.18, r1), Vector2(0.18, r1), Vector2(0.30, r2)]:
			points.append(Vector2(cx, cy) + Vector2.from_angle(deg_to_rad(i * step + at.x * step - 90.0)) * at.y)
	return _part_of([points], true)


## A hexagon round (`cx`, `cy`), its corners `r` out, the first at `degrees`.
static func _hexagon(cx: float, cy: float, r: float, degrees: float) -> Part:
	var points := PackedVector2Array()
	for i: int in 6:
		points.append(Vector2(cx, cy) + Vector2.from_angle(deg_to_rad(degrees + i * 60.0)) * r)
	return _part_of([points], true)


## A "+" round (`cx`, `cy`), each arm `a` from it and `t` either side of its axis.
static func _plus(cx: float, cy: float, a: float, t: float) -> Part:
	return _poly([cx - t, cy - a, cx + t, cy - a, cx + t, cy - t, cx + a, cy - t, cx + a, cy + t, cx + t, cy + t,
		cx + t, cy + a, cx - t, cy + a, cx - t, cy + t, cx - a, cy + t, cx - a, cy - t, cx - t, cy - t])


## A part from SVG path data in absolute commands (M, L, H, V, A, C, Q, Z): each subpath one line,
## its curves sampled; closed (filled) when it ends in Z.
static func _path(data: String) -> Part:
	var tokens := PackedStringArray()
	var pattern := RegEx.create_from_string("[A-Za-z]|-?[0-9]*\\.?[0-9]+")
	for found: RegExMatch in pattern.search_all(data):
		tokens.append(found.get_string())
	var lines: Array[PackedVector2Array] = []
	var line := PackedVector2Array()
	var at := Vector2.ZERO
	var command := ""
	var i := 0
	while i < tokens.size():
		if tokens[i].is_valid_float():
			# A repeated command (a move's further pairs are lines).
			if command == "M":
				command = "L"
		else:
			command = tokens[i]
			i += 1
		var n: Array[float] = []
		var count: int = PATH_ARGS[command]
		for k: int in count:
			n.append(tokens[i + k].to_float())
		i += n.size()
		match command:
			"M":
				if line.size() > 1:
					lines.append(line)
				at = Vector2(n[0], n[1])
				line = PackedVector2Array([at])
			"L":
				at = Vector2(n[0], n[1])
				line.append(at)
			"H":
				at = Vector2(n[0], at.y)
				line.append(at)
			"V":
				at = Vector2(at.x, n[0])
				line.append(at)
			"A":
				var to := Vector2(n[5], n[6])
				line.append_array(_arc(at, Vector2(n[0], n[1]), n[2], n[3] != 0.0, n[4] != 0.0, to))
				at = to
			"C":
				var to := Vector2(n[4], n[5])
				line.append_array(_bezier([at, Vector2(n[0], n[1]), Vector2(n[2], n[3]), to]))
				at = to
			"Q":
				var to := Vector2(n[2], n[3])
				line.append_array(_bezier([at, Vector2(n[0], n[1]), to]))
				at = to
			"Z":
				# The fill closes itself: drop a last point on the first.
				if line.size() > 1 and line[line.size() - 1].distance_to(line[0]) < 0.001:
					line.remove_at(line.size() - 1)
	if line.size() > 1:
		lines.append(line)
	return _part_of(lines, data.contains("Z"))


## Points along SVG's elliptical arc from `from` to `to`, radii `radii` turned `degrees`, after
## the start: the centre found as SVG's implementation notes find it (F.6.5).
static func _arc(from: Vector2, radii: Vector2, degrees: float, large: bool, sweep: bool, to: Vector2) -> PackedVector2Array:
	if from.is_equal_approx(to):
		return PackedVector2Array()
	var r := radii.abs()
	var turn := deg_to_rad(degrees)
	var half := ((from - to) / 2.0).rotated(-turn)
	var reach := half.x * half.x / (r.x * r.x) + half.y * half.y / (r.y * r.y)
	if reach > 1.0:
		r *= sqrt(reach)
	var num := r.x * r.x * r.y * r.y - r.x * r.x * half.y * half.y - r.y * r.y * half.x * half.x
	var den := r.x * r.x * half.y * half.y + r.y * r.y * half.x * half.x
	var coef := sqrt(maxf(0.0, num / den)) * (-1.0 if large == sweep else 1.0)
	var centre_turned := Vector2(coef * r.x * half.y / r.y, -coef * r.y * half.x / r.x)
	var centre := centre_turned.rotated(turn) + (from + to) / 2.0
	var u := (half - centre_turned) / r
	var v := (-half - centre_turned) / r
	var start := u.angle()
	var sweep_angle := u.angle_to(v)
	if not sweep and sweep_angle > 0.0:
		sweep_angle -= TAU
	elif sweep and sweep_angle < 0.0:
		sweep_angle += TAU
	var steps := maxi(_steps(maxf(r.x, r.y), absf(sweep_angle)), 2)
	var points := PackedVector2Array()
	for i: int in range(1, steps + 1):
		var angle := start + sweep_angle * i / steps
		points.append(centre + (Vector2(cos(angle), sin(angle)) * r).rotated(turn))
	return points


## Points along a quadratic or cubic Bézier through `control` (its start first), after the start.
static func _bezier(control: Array) -> PackedVector2Array:
	var length := 0.0
	for k: int in range(1, control.size()):
		length += control[k - 1].distance_to(control[k])
	var steps := clampi(ceili(length / 1.2), 6, 64)
	var points := PackedVector2Array()
	for i: int in range(1, steps + 1):
		var t := float(i) / steps
		var s := 1.0 - t
		if control.size() == 3:
			points.append(control[0] * s * s + control[1] * 2.0 * s * t + control[2] * t * t)
		else:
			points.append(control[0] * s * s * s + control[1] * 3.0 * s * s * t + control[2] * 3.0 * s * t * t
				+ control[3] * t * t * t)
	return points


## How many steps a curve of `radius` turning `angle` takes to stray at most CURVE_TOLERANCE.
static func _steps(radius: float, angle: float) -> int:
	var per := acos(clampf(1.0 - CURVE_TOLERANCE / maxf(radius, CURVE_TOLERANCE), -1.0, 1.0)) * 2.0
	return maxi(ceili(angle / per), 3)


## Builds an icon (or the drone meter's slots) as one triangle array, so it costs one draw call: the
## renderer draws every draw_polygon and draw_polyline on its own. Shapes are given in box
## units (fit() maps the box onto a rect); in the shadow pass only shadows are added. Strokes
## and shadows get a 1 px feather that fades to nothing, in place of the renderer's
## antialiasing; fills are left hard, since their outlines cover their edges.
class Pen:
	const FEATHER := 1.0
	## A halftone dot's sides.
	const DOT_SIDES := 6

	var shadow: bool = false
	var _origin: Vector2 = Vector2.ZERO
	var _scale: float = 1.0
	## Lines thin with the icon below full size, so a small one is not all ink.
	var _thinning: float = 1.0
	var _points: PackedVector2Array = PackedVector2Array()
	var _colors: PackedColorArray = PackedColorArray()
	var _indices: PackedInt32Array = PackedInt32Array()
	## Triangles three points at a time, with no indices: the icons copied in (add_triangles), and
	## everything added before them, moved here (_flush) so the order holds.
	var _flat_points: PackedVector2Array = PackedVector2Array()
	var _flat_colors: PackedColorArray = PackedColorArray()

	## Maps the 40-unit box onto `rect`, centred, at the scale of its shorter side.
	func fit(rect: Rect2) -> void:
		_scale = minf(rect.size.x, rect.size.y) / HudIcon.BOX
		_origin = rect.position + (rect.size - Vector2.ONE * HudIcon.BOX * _scale) * 0.5
		_thinning = clampf(_scale, 0.6, 1.0)

	## A part's silhouette: its shadow in the shadow pass, else its flat fill.
	func shape(points: PackedVector2Array, fill: Color) -> void:
		if shadow:
			add_fill(place(points, HudIcon.SHADOW_OFFSET), Hud.SHADOW, true)
		else:
			add_fill(place(points), fill, false)

	func facet(points: PackedVector2Array, fill: Color) -> void:
		if not shadow:
			add_fill(place(points), fill, false)

	func outline(points: PackedVector2Array, width: float = HudIcon.OUTLINE) -> void:
		if not shadow:
			add_stroke(place(points), width * _thinning, Hud.INK, true)

	func place(points: PackedVector2Array, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
		var placed := PackedVector2Array()
		for point: Vector2 in points:
			placed.append(_origin + point * _scale + offset)
		return placed

	## A filled simple polygon, in pixels; `feathered` fades its edge out over FEATHER.
	func add_fill(at: PackedVector2Array, color: Color, feathered: bool) -> void:
		var base := _points.size()
		for point: Vector2 in at:
			_points.append(point)
			_colors.append(color)
		for index: int in Geometry2D.triangulate_polygon(at):
			_indices.append(base + index)
		if not feathered:
			return
		var count := at.size()
		# The normals point out of one winding and into the other.
		var outward := -1.0 if Geometry2D.is_point_in_polygon(at[0] + _normal(at, 0, true) * 0.5, at) else 1.0
		var fringe := _points.size()
		for i: int in count:
			_points.append(at[i] + _normal(at, i, true) * _miter(at, i, true) * FEATHER * outward)
			_colors.append(Color(color, 0.0))
		for i: int in count:
			var j := (i + 1) % count
			_quad(base + i, base + j, fringe + j, fringe + i)

	## A stroke along `at`, in pixels, `width` wide, with a feather either side.
	func add_stroke(at: PackedVector2Array, width: float, color: Color, closed: bool) -> void:
		var count := at.size()
		var base := _points.size()
		var clear := Color(color, 0.0)
		for i: int in count:
			var normal := _normal(at, i, closed)
			var reach := _miter(at, i, closed)
			var half := width * 0.5 * reach
			var fade := (width * 0.5 + FEATHER) * reach
			for side: float in [fade, half, -half, -fade]:
				_points.append(at[i] + normal * side)
			_colors.append_array(PackedColorArray([clear, color, color, clear]))
		var segments := count if closed else count - 1
		for i: int in segments:
			var a := base + i * 4
			var b := base + ((i + 1) % count) * 4
			for lane: int in 3:
				_quad(a + lane, a + lane + 1, b + lane + 1, b + lane)

	## A convex polygon, in pixels, each point in its own colour, the colours blending across it.
	func add_shade(at: PackedVector2Array, shades: PackedColorArray) -> void:
		var base := _points.size()
		_points.append_array(at)
		_colors.append_array(shades)
		for i: int in range(1, at.size() - 1):
			_indices.append_array(PackedInt32Array([base, base + i, base + i + 1]))

	## A small round dot, in pixels, as a fan of DOT_SIDES with no feather: the halftone's.
	func add_dot(centre: Vector2, radius: float, color: Color) -> void:
		var base := _points.size()
		_points.append(centre)
		_colors.append(color)
		for i: int in DOT_SIDES:
			_points.append(centre + Vector2.from_angle(TAU * i / DOT_SIDES) * radius)
			_colors.append(color)
		for i: int in DOT_SIDES:
			_indices.append_array(PackedInt32Array([base, base + 1 + i, base + 1 + (i + 1) % DOT_SIDES]))

	## Adds triangles three `points` at a time, each point in its colour, moved by `offset`: a kept
	## icon's (HudIcon.Drawing). The arrays are copied, never kept or changed.
	func add_triangles(points: PackedVector2Array, colors: PackedColorArray, offset: Vector2) -> void:
		_flush()
		_flat_points.append_array(Transform2D(0.0, offset) * points)
		_flat_colors.append_array(colors)

	## Everything added, as triangles three points at a time: a drawing to keep (HudIcon.paint).
	func flattened() -> HudIcon.Drawing:
		_flush()
		var drawing := HudIcon.Drawing.new()
		drawing.points = _flat_points.duplicate()
		drawing.colors = _flat_colors.duplicate()
		return drawing

	## Moves the indexed triangles added since the last flush to the unindexed ones, in order.
	func _flush() -> void:
		for index: int in _indices:
			_flat_points.append(_points[index])
			_flat_colors.append(_colors[index])
		_points.clear()
		_colors.clear()
		_indices.clear()

	## How many triangles have been added, for the harness.
	func triangle_count() -> int:
		return (_indices.size() + _flat_points.size()) / 3

	## Submits everything added as one triangle array on `item`'s canvas item.
	func draw(item: CanvasItem) -> void:
		draw_on(item.get_canvas_item())

	## The same, on the canvas item `rid` (a StyleBox draws on its control's: InkBox): indexed, or with
	## an icon copied in, three points a triangle.
	func draw_on(rid: RID) -> void:
		if _flat_points.is_empty():
			if not _indices.is_empty():
				RenderingServer.canvas_item_add_triangle_array(rid, _indices, _points, _colors)
			return
		_flush()
		RenderingServer.canvas_item_add_triangle_array(rid, PackedInt32Array(), _flat_points, _flat_colors)

	func _quad(a: int, b: int, c: int, d: int) -> void:
		_indices.append_array(PackedInt32Array([a, b, c, a, c, d]))

	## The unit normal at point `i`: across the line there, or between its two segments at a
	## corner.
	func _normal(at: PackedVector2Array, i: int, closed: bool) -> Vector2:
		var count := at.size()
		var before := at[i] - at[(i - 1 + count) % count] if closed or i > 0 else Vector2.ZERO
		var after := at[(i + 1) % count] - at[i] if closed or i < count - 1 else Vector2.ZERO
		var sum := before.normalized().orthogonal() + after.normalized().orthogonal()
		return sum.normalized()

	## How much farther than on a straight line an edge sits from point `i` along its normal,
	## so a corner's sides keep their width; at most 3, for a very sharp corner.
	func _miter(at: PackedVector2Array, i: int, closed: bool) -> float:
		var count := at.size()
		if not closed and (i == 0 or i == count - 1):
			return 1.0
		var after := (at[(i + 1) % count] - at[i]).normalized().orthogonal()
		return 1.0 / maxf(_normal(at, i, closed).dot(after), 1.0 / 3.0)
