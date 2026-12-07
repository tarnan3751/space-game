extends HarnessScenario
## The cards' pictures under interleaved requests (docs/reference/hud.md, **Pictures**): a picture
## must be its own model's, however the requests come and however the frames are drawn. Right after
## boot it starts the base's prerender (the build cards' pictures), asks at once for every unit's
## picture and for some buildings at a level (the battle's deploy cards' and the info panel's
## requests), toggles the prerender off and on again as opening a battle and coming back does, and
## waits for all of them, while only some frames are drawn: the engine's own drawing is off and a
## node draws every other frame (Skipper), as a window that is hidden or covered now and then is
## drawn (the harness's Drawer draws a frame after one left undrawn).
## Then a second ModelPreview renders each of those keys alone, one after another in the reverse
## order, as the reference, and every picture's silhouette (its pixels with alpha over a half) is
## checked against its reference's, the two laid over each other by their bounds' centres (a hovering
## unit bobs on the clock): their overlap over their union at least SAME_SHAPE. A picture read back
## before its own model drew is the model before it, or nothing; one drawn before the frame's
## transforms reached the renderer is misframed, its moved parts astray; either fails. Rendered
## only: a headless run draws no picture.

## The share of two silhouettes' union they must both cover to be the same model's (folded parts
## move on the clock, so two renders of one model differ a little).
const SAME_SHAPE := 0.85
## The buildings asked for at a level past 1, as the info panel asks.
const LEVELS := [["command_center", 10], ["laser_turret", 10], ["metal_extractor", 5]]


func run(main: MainScript) -> void:
	if DisplayServer.get_name() == "headless":
		say("the pictures' check skipped (headless: nothing is drawn)")
		return
	var catalog: Catalog = main.state.catalog
	var preview: ModelPreview = main.hud.preview()
	await frames(2)
	var keys := PackedStringArray()
	for unit: String in catalog.unit_types():
		keys.append(ModelPreview.unit_key(unit, UnitModels.tier_of(catalog, unit, 1)))
	for entry: Array in LEVELS:
		keys.append(ModelPreview.building_key(catalog, entry[0], entry[1]))
	var skipper := Skipper.new()
	main.add_child(skipper)
	RenderingServer.render_loop_enabled = false
	main.hud.prerender(true)
	await frames(1)
	preview.request(keys)
	preview.run(true)
	await frames(3)
	main.hud.prerender(false)
	preview.run(true)
	await frames(2)
	main.hud.prerender(true)
	var waited := 0
	while not preview.is_done() and waited < 3000:
		await frames(1)
		waited += 1
	check(preview.is_done(), "every picture was made (%d frames)" % waited)
	RenderingServer.render_loop_enabled = true
	skipper.queue_free()

	var reference := ModelPreview.new()
	reference.setup(catalog, PackedStringArray())
	main.add_child(reference)
	var wrong := PackedStringArray()
	for i: int in range(keys.size() - 1, -1, -1):
		var key := keys[i]
		reference.request(PackedStringArray([key]))
		reference.run(true)
		waited = 0
		while reference.texture_of(key) == null and waited < 600:
			await frames(1)
			waited += 1
		var got := preview.texture_of(key)
		var want := reference.texture_of(key)
		if got == null or want == null:
			wrong.append("%s (missing)" % key)
			continue
		var same := _overlap(got.get_image(), want.get_image())
		say("%s: silhouettes overlap %.2f" % [key, same])
		if same < SAME_SHAPE:
			wrong.append("%s (%.2f)" % [key, same])
	reference.queue_free()
	check(wrong.is_empty(), "every picture is its own model's, against one rendered alone (wrong: %s)" % ", ".join(wrong))


## Draws every other frame, last in it, while the engine's own drawing is off.
class Skipper extends Node:
	var _odd: bool = false

	func _ready() -> void:
		process_priority = (1 << 30) - 1

	func _process(delta: float) -> void:
		_odd = not _odd
		if _odd:
			RenderingServer.force_draw(false, delta)


## The overlap of two pictures' silhouettes over their union, `b`'s moved so its silhouette's bounds
## share `a`'s centre: 1 for the same shape, 0 for none in common; 0 when either is empty.
func _overlap(a: Image, b: Image) -> float:
	var box_a := _bounds(a)
	var box_b := _bounds(b)
	if not box_a.has_area() or not box_b.has_area():
		return 0.0
	var shift := Vector2i((box_b.get_center() - box_a.get_center()).round())
	var both := 0
	var either := 0
	for y: int in a.get_height():
		for x: int in a.get_width():
			var in_a := a.get_pixel(x, y).a > 0.5
			var at := Vector2i(x, y) + shift
			var in_b := at.x >= 0 and at.y >= 0 and at.x < b.get_width() and at.y < b.get_height() \
				and b.get_pixel(at.x, at.y).a > 0.5
			if in_a and in_b:
				both += 1
			if in_a or in_b:
				either += 1
	return float(both) / either


## The bounds of `image`'s pixels with alpha over a half.
func _bounds(image: Image) -> Rect2:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				low = low.min(Vector2(x, y))
				high = high.max(Vector2(x + 1, y + 1))
	return Rect2(low, high - low) if high.x > low.x else Rect2()
