class_name DroneRing
extends Control
## The top bar's drones (docs/reference/hud.md, **Drone meter**): how many of the base's drones
## are free, as a resource meter's twin at the row's right end, built from the same parts as
## Hud._build_meter so the theme styles it as it styles them: the slanted trough (`MeterTrough`,
## Hud.meter_trough), the drone icon on its paper disc over the trough's left end (Hud.meter_icon),
## and "free / all" right-aligned in `MeterText`. In the trough, a slanted slot per drone with an
## ink border: free ones in the select cyan, busy ones in the panel's colour. The slots are one
## triangle array (`HudIcon.Pen`), redrawn only when set_counts changes a count, never per frame. It
## stops a touch on it, as any opaque part of the HUD does; its parts take none.

const SIZE := Vector2(218, Hud.METER_SIZE.y)
## The slots: from SLOTS_LEFT (in the meter's coordinates), each at most SLOT_WIDTH wide and SLOT_GAP
## from the next, SLOT_INSET in from the meter's top and bottom, with a SLOT_BORDER ink border; they
## end where the text's place, TEXT_WIDTH, begins.
const SLOTS_LEFT := 62.0
const SLOT_WIDTH := 15.0
const SLOT_GAP := 4.0
const SLOT_INSET := 13.0
const SLOT_BORDER := 2.0
const TEXT_WIDTH := 48.0

var _free: int = 0
var _total: int = 0
var _slots: Control
var _text: Label


func _init() -> void:
	custom_minimum_size = SIZE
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
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text.offset_left = Hud.METER_DISC
	_text.offset_right = -Hud.METER_TEXT_RIGHT
	Hud.meter_icon(self, "drones", Hud.ACCENT)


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


## A slot per drone from SLOTS_LEFT, slanted as the trough is, narrower when they would reach the
## text: free ones cyan, busy ones the panel's colour, each in its ink border.
func _draw_slots() -> void:
	if _total == 0:
		return
	var room := SIZE.x - Hud.METER_TEXT_RIGHT - TEXT_WIDTH - SLOTS_LEFT
	var width := minf(SLOT_WIDTH, (room - SLOT_GAP * (_total - 1)) / _total)
	var height := SIZE.y - 2.0 * SLOT_INSET
	var pen := HudIcon.Pen.new()
	for i: int in _total:
		var slot := Rect2(SLOTS_LEFT + i * (width + SLOT_GAP), SLOT_INSET, width, height)
		InkBox.slab(pen, Transform2D.IDENTITY, slot, Hud.SLANT_METER, Hud.ACCENT if i < _free else Hud.PANEL,
			SLOT_BORDER, Vector2.ZERO)
	pen.draw(_slots)
