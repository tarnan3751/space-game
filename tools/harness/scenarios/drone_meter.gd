extends HarnessScenario
## The top bar's drone meter (docs/reference/hud.md, **Drone meter**), rendered. On a fresh base
## the real meter is set to each of COUNTS in turn, free then all, and shot beside the resource
## meters (01-0of1 .. 07-5of5), each checked for its counts, its text, its place at the end of the
## top bar's row and its count clear of its slots; then the most drones the data allows
## (DroneRing.most_drones), all free and all busy, shot the same when COUNTS does not hold them; then
## every count again at 2x on the panel colour, in two columns (2x). Before the shots every count up
## to the most is checked clear, unshot. Clear: the count's rectangle meets no slot's, both lie
## inside the trough, and what the drone icon draws (its sticker's edge and shadow included) meets
## neither (_check_clear).
## The game's tick is held while the meter shows counts the base does not have, so the HUD's
## refresh does not put the real ones back; the animation clock is fixed so the resource meters'
## glint stands still.

const COUNTS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 3), Vector2i(3, 3), Vector2i(2, 5),
	Vector2i(0, 5), Vector2i(5, 5)]
const ZOOMED_ROWS := 4
const ZOOMED_GAP := Vector2(40, 20)


func run(main: MainScript) -> void:
	var hud: Hud = main.hud
	await frames(4)
	fix_clock(1.0)
	var meter := hud.drones_panel()
	var real := Vector2i(meter.free_count(), meter.total_count())
	var row := hud.resource_panel("metal").get_parent()
	var most := DroneRing.most_drones(main.state.catalog)
	var counts: Array[Vector2i] = COUNTS.duplicate()
	for most_count: Vector2i in [Vector2i(most, most), Vector2i(0, most)]:
		if not counts.has(most_count):
			counts.append(most_count)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var all_clear := true
	for all: int in range(1, most + 1):
		for free: int in all + 1:
			meter.set_counts(free, all)
			all_clear = _check_clear(meter, false) and all_clear
	check(all_clear, "every count up to %d / %d is clear of the slots" % [most, most])
	for count: Vector2i in counts:
		meter.set_counts(count.x, count.y)
		await frames(3)
		var text := _text(meter)
		check(meter.free_count() == count.x and meter.total_count() == count.y and text == "%d / %d" % [count.x, count.y],
			"the meter shows %d of %d free, reading \"%s\"" % [meter.free_count(), meter.total_count(), text])
		check(meter.get_parent() == row and meter.get_index() == row.get_child_count() - 1,
			"the meter ends the top bar's row")
		_check_clear(meter, true)
		await screenshot("%dof%d" % [count.x, count.y])
	meter.set_counts(real.x, real.y)

	var backdrop := ColorRect.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.color = Color(Hud.PANEL, 1.0)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_screen(backdrop)
	var zoomed := Control.new()
	zoomed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zoomed.position = Vector2(40, 40)
	zoomed.scale = Vector2(2, 2)
	backdrop.add_child(zoomed)
	for i: int in COUNTS.size():
		var copy := DroneRing.new(most)
		copy.set_counts(COUNTS[i].x, COUNTS[i].y)
		zoomed.add_child(copy)
	# A frame under the theme has the copies measure their counts' rooms, and so their widths.
	await frames(1)
	for i: int in COUNTS.size():
		var copy: DroneRing = zoomed.get_child(i)
		copy.position = Vector2(i / ZOOMED_ROWS, i % ZOOMED_ROWS) * (copy.custom_minimum_size + ZOOMED_GAP)
	await frames(3)
	await screenshot("2x")
	backdrop.queue_free()

	main.process_mode = Node.PROCESS_MODE_INHERIT
	release_clock()


## Whether the count's rectangle meets no slot's, it and every slot lie inside the trough, and the
## icon's drawing meets neither; checked
## when `record`, else only a failure is.
func _check_clear(meter: DroneRing, record: bool) -> bool:
	var count := meter.count_rect()
	var trough := meter.trough_rect()
	var slots := meter.slot_rects()
	var icon := meter.icon_rect()
	var clear := trough.encloses(count) and not icon.intersects(count)
	for slot: Rect2 in slots:
		clear = clear and trough.encloses(slot) and not slot.intersects(count) and not slot.intersects(icon)
	var last := slots[slots.size() - 1] if not slots.is_empty() else Rect2()
	var first := slots[0] if not slots.is_empty() else Rect2()
	if record or not clear:
		check(clear, "at %d / %d the count (%.1f to %.1f) is clear of the slots (%.1f to %.1f) and of the icon (to %.1f), inside the trough (%.1f to %.1f)"
			% [meter.free_count(), meter.total_count(), count.position.x, count.end.x, first.position.x, last.end.x,
			icon.end.x, trough.position.x, trough.end.x])
	return clear


## The meter's text: its one Label's.
func _text(meter: DroneRing) -> String:
	return (meter.find_children("*", "Label", true, false)[0] as Label).text
