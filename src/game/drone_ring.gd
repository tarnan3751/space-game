class_name DroneRing
extends Control
## The top bar's drones (docs/reference/hud.md, **Drone meter**): how many of the base's drones
## are free, as a resource meter's twin at the row's right end, built from the same parts as
## Hud._build_meter so the theme styles it as it styles them: the slanted trough (`MeterTrough`,
## Hud.meter_trough), the drone icon standing over the trough's left end (Hud.meter_icon),
## and "free / all" right-aligned in `MeterText`. The trough is divided: in its left part a slanted
## slot per drone with an ink border, free ones in the select cyan, busy ones in the panel's colour;
## in its right part the count, in a room of its own that no slot reaches. The meter is as wide as the
## most drones the data allows need (most_drones), so the slots never narrow. The slots are one
## triangle array (`HudIcon.Pen`), redrawn only when set_counts changes a count, never per frame. It
## stops a touch on it, as any opaque part of the HUD does; its parts take none.

## The slots: from SLOTS_LEFT (in the meter's coordinates), each SLOT_WIDTH wide and SLOT_GAP from
## the next, SLOT_INSET in from the meter's top and bottom, with a SLOT_BORDER ink border.
const SLOTS_LEFT := 62.0
const SLOT_WIDTH := 15.0
const SLOT_GAP := 4.0
const SLOT_INSET := 13.0
const SLOT_BORDER := 2.0
## The count's room ends Hud.METER_TEXT_RIGHT in from the meter's end, as the resource meters' amounts
## do, COUNT_GAP clear of the last slot's slanted edge at the most drones, the digits' outline reaching
## into the gap; it is as wide as the widest count up to the most, measured in MeterText (_fit_count).
const COUNT_GAP := 12.0

var _most: int = 0
var _free: int = 0
var _total: int = 0
var _slots: Control
var _text: Label
var _icon: HudIcon


## A meter with room for `most` drones (most_drones of the catalog): their slots, and the count's room
## once the theme gives its font.
func _init(most: int) -> void:
	_most = maxi(most, 1)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	Hud.meter_trough(self)
	_slots = Control.new()
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.draw.connect(_draw_slots)
	add_child(_slots)
	_slots.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text = Label.new()
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.theme_type_variation = &"MeterText"
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.text = "0 / 0"
	add_child(_text)
	_text.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	# A count wider than its room grows left, over the slots, where the harness sees it.
	_text.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	# The count's room is measured when the theme reaches the label: deferred, as the label is told of
	# a change before it can read the theme's font.
	_text.theme_changed.connect(_refit, CONNECT_DEFERRED)
	_fit_count(0.0)
	_icon = Hud.meter_icon(self, "drones")


func _refit() -> void:
	_fit_count(_widest_count())


## Gives the count a room `room` wide and the meter the width that needs: the slots at the most
## drones, slant included, COUNT_GAP, the room and the amount's margin at the end, to the pixel.
func _fit_count(room: float) -> void:
	_text.offset_left = -Hud.METER_TEXT_RIGHT - room
	_text.offset_right = -Hud.METER_TEXT_RIGHT
	custom_minimum_size = Vector2(ceilf(_slot_bounds(_most - 1).end.x + COUNT_GAP + room + Hud.METER_TEXT_RIGHT),
		Hud.METER_SIZE.y)


## The widest count up to the most drones, "free / all", in the count's font, to the pixel.
func _widest_count() -> float:
	var widest := 0.0
	for all: int in range(1, _most + 1):
		for free: int in all + 1:
			widest = maxf(widest, _text_width("%d / %d" % [free, all]))
	return ceilf(widest)


## `text`'s advance in the count's font and size.
func _text_width(text: String) -> float:
	return _text.get_theme_font(&"font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
		_text.get_theme_font_size(&"font_size")).x


## Redraws only when a count changed.
func set_counts(free_drones: int, all_drones: int) -> void:
	if free_drones == _free and all_drones == _total:
		return
	_free = free_drones
	_total = all_drones
	_text.text = "%d / %d" % [_free, _total]
	_slots.queue_redraw()


func free_count() -> int:
	return _free


func total_count() -> int:
	return _total


## The most drones a base can have: every building type's most builders at any level times the most
## of it a base may own at any Command Center level.
static func most_drones(catalog: Catalog) -> int:
	var most := 0
	for type: String in catalog.types():
		var builders := 0
		for level: int in range(1, catalog.max_level(type) + 1):
			builders = maxi(builders, int(catalog.level_stats(type, level).get("builders", 0)))
		var count := 0
		for cc: int in range(1, catalog.max_cc_level() + 1):
			count = maxi(count, catalog.max_count(type, cc))
		most += builders * count
	return most


## How far a box `height` tall reaches past its rect on each side, slanted as the meters are.
static func _lean(height: float) -> float:
	return absf(tan(deg_to_rad(Hud.SLANT_METER))) * height / 2.0


## Slot `index`'s rect before its slant.
static func _slot(index: int) -> Rect2:
	return Rect2(SLOTS_LEFT + index * (SLOT_WIDTH + SLOT_GAP), SLOT_INSET, SLOT_WIDTH,
		Hud.METER_SIZE.y - 2.0 * SLOT_INSET)


## Slot `index`'s bounds, its slant and its border included.
static func _slot_bounds(index: int) -> Rect2:
	var slot := _slot(index)
	return slot.grow_individual(_lean(slot.size.y), 0.0, _lean(slot.size.y), 0.0)


## What the drone icon draws covers, its sticker's edge and shadow included, in the meter's
## coordinates: for the harness.
func icon_rect() -> Rect2:
	return _icon.drawn_rect()


## The bounds of every slot shown, in the meter's coordinates: for the harness.
func slot_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for i: int in _total:
		rects.append(_slot_bounds(i))
	return rects


## What lies inside the trough's border at every height, its slanted sides allowed for, in the
## meter's coordinates: for the harness.
func trough_rect() -> Rect2:
	var height := size.y - 2.0 * Hud.METER_TROUGH_INSET
	var inside := _lean(height - 2.0 * Hud.BORDER) + Hud.BORDER
	return Rect2(Hud.METER_TROUGH_LEFT + inside, Hud.METER_TROUGH_INSET + Hud.BORDER,
		size.x - Hud.METER_TROUGH_LEFT - 2.0 * inside, height - 2.0 * Hud.BORDER)


## The count's text as drawn, its outline included, across the trough's inside height, in the meter's
## coordinates: right-aligned at the end of the label as laid out. For the harness.
func count_rect() -> Rect2:
	var reach := _text.get_theme_constant(&"outline_size") / float(Hud.OUTLINE_PER_PX)
	var width := _text_width(_text.text) + 2.0 * reach
	var inside := trough_rect()
	return Rect2(_text.get_rect().end.x + reach - width, inside.position.y, width, inside.size.y)


## A slot per drone from SLOTS_LEFT, slanted as the trough is, each its one size: free ones cyan, busy
## ones the panel's colour, each in its ink border.
func _draw_slots() -> void:
	var pen := HudIcon.Pen.new()
	for i: int in _total:
		InkBox.slab(pen, Transform2D.IDENTITY, _slot(i), Hud.SLANT_METER, Hud.ACCENT if i < _free else Hud.PANEL,
			SLOT_BORDER, Vector2.ZERO)
	pen.draw(_slots)
