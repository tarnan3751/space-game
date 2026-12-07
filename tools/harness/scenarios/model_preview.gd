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
## unit bobs on the clock): their overlap over their union at least SAME_SHAPE. The pictures carry the
## sticker's edge, the same round any model, so it is eroded off before they are compared; every
## picture must carry its paper keyline. A picture read back
## before its own model drew is the model before it, or nothing; one drawn before the frame's
## transforms reached the renderer is misframed, its moved parts astray; either fails. Rendered
## only: a headless run draws no picture.

## The share of two silhouettes' union they must both cover to be the same model's (folded parts
## move on the clock, so two renders of one model differ a little).
const SAME_SHAPE := 0.85
## The fewest pixels of the keyline's paper, opaque, a picture's sticker edge shows.
const KEYLINE_PIXELS := 200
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
	var unedged := PackedStringArray()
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
		var keyline := _paper(got.get_image())
		say("%s: silhouettes overlap %.2f, %d keyline pixels" % [key, same, keyline])
		if same < SAME_SHAPE:
			wrong.append("%s (%.2f)" % [key, same])
		if keyline < KEYLINE_PIXELS:
			unedged.append("%s (%d)" % [key, keyline])
	reference.queue_free()
	check(wrong.is_empty(), "every picture is its own model's, against one rendered alone (wrong: %s)" % ", ".join(wrong))
	check(unedged.is_empty(), "every picture carries its sticker's paper keyline (without: %s)" % ", ".join(unedged))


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
## share `a`'s centre: 1 for the same shape, 0 for none in common; 0 when either is empty. A silhouette
## is the picture's pixels with alpha over a half with the sticker's edge eroded off (_model_mask), so
## it is the model's and the edge, the same round any model, does not make two shapes look alike.
func _overlap(a: Image, b: Image) -> float:
	var size := Vector2i(a.get_width(), a.get_height())
	var mask_a := _model_mask(a)
	var mask_b := _model_mask(b)
	var box_a := _bounds(mask_a, size)
	var box_b := _bounds(mask_b, size)
	if not box_a.has_area() or not box_b.has_area():
		return 0.0
	var shift := Vector2i((box_b.get_center() - box_a.get_center()).round())
	var both := 0
	var either := 0
	for y: int in size.y:
		for x: int in size.x:
			var in_a := mask_a[y * size.x + x] == 1
			var at := Vector2i(x, y) + shift
			var in_b := at.x >= 0 and at.y >= 0 and at.x < size.x and at.y < size.y and mask_b[at.y * size.x + at.x] == 1
			if in_a and in_b:
				both += 1
			if in_a or in_b:
				either += 1
	return float(both) / either


## `image`'s pixels with alpha over a half (1), eroded by the sticker's edge's reach (ModelPreview's
## keyline and ink): a pixel stays only when every pixel within the reach across and down is set.
func _model_mask(image: Image) -> PackedByteArray:
	var width := image.get_width()
	var height := image.get_height()
	var mask := PackedByteArray()
	mask.resize(width * height)
	for y: int in height:
		for x: int in width:
			mask[y * width + x] = 1 if image.get_pixel(x, y).a > 0.5 else 0
	var reach := ceili(ModelPreview.KEYLINE + ModelPreview.EDGE_INK)
	for across: bool in [true, false]:
		var eroded := PackedByteArray()
		eroded.resize(width * height)
		var lines := height if across else width
		var length := width if across else height
		for line: int in lines:
			# A pixel stays when the run of set pixels through it reaches `reach` either side.
			var run := PackedInt32Array()
			run.resize(length + 1)
			for k: int in length:
				var index := line * width + k if across else k * width + line
				run[k + 1] = run[k] + mask[index]
			for k: int in length:
				var low := k - reach
				var high := k + reach + 1
				var index := line * width + k if across else k * width + line
				eroded[index] = 1 if low >= 0 and high <= length and run[high] - run[low] == high - low else 0
		mask = eroded
	return mask


## The bounds of `mask`'s set pixels, `size` across.
func _bounds(mask: PackedByteArray, size: Vector2i) -> Rect2:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for y: int in size.y:
		for x: int in size.x:
			if mask[y * size.x + x] == 1:
				low = low.min(Vector2(x, y))
				high = high.max(Vector2(x + 1, y + 1))
	return Rect2(low, high - low) if high.x > low.x else Rect2()



## How many of `image`'s pixels are the keyline's paper, opaque.
func _paper(image: Image) -> int:
	var count := 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.95 and absf(pixel.r - Hud.PAPER.r) + absf(pixel.g - Hud.PAPER.g) + absf(pixel.b - Hud.PAPER.b) < 0.03:
				count += 1
	return count
