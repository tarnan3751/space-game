extends HarnessScenario
## The base's idles over whole cycles and at the play camera (docs/reference/art-style.md,
## **Animation**), the strips anim_base's short ones cannot judge, the HUD hidden and the base's own
## views hidden. Long: run it with `--timeout 1200`.
##
## For every type but the walls and the traps, its level 1 and its top level, each a BuildingView of
## the scenario's own at the field's middle, two strips of STRIP_FRAMES spanning the type's longest
## cycle (cycle_of: the slowest moving part over both levels, CYCLE_LEAST to CYCLE_MOST seconds), so
## the last frame is one cycle after the first and a loop's seam shows as a difference between them:
## "<type>-play", both levels side by side at the play camera (IsoCamera.START_ZOOM_SIZE, cropped, so
## its pixels are the window's own as the player sees them), and "<type>-<top>-cycle", the top level
## framed whole (the larger of its site height and its footprint, with a margin, fills the cropped
## tile). Then "row-<type>", ROW_COUNT of each ROW_TYPES at its top level in a row a cell apart, at
## the play camera uncropped, ROW_FRAMES over ROW_SECONDS: identical buildings must not move in
## lockstep. Checks: every view showed its model.

const STRIP_FRAMES := 8
const CYCLE_LEAST := 1.6
const CYCLE_MOST := 9.0
const ROW_TYPES: Array[String] = ["missile_battery", "crystal_harvester", "metal_extractor"]
const ROW_COUNT := 6
const ROW_FRAMES := 8
const ROW_SECONDS := 3.5


func run(main: MainScript) -> void:
	main.hud.visible = false
	for view: BuildingView in main.base_view.views.values():
		view.visible = false
	var catalog: Catalog = main.catalog
	var middle := Vector2i(catalog.grid_size.x / 2, catalog.grid_size.y / 2)
	var views := 0
	var shown := 0
	for type: String in catalog.types():
		var kind := catalog.battle_class(type)
		if kind == Catalog.CLASS_WALL or kind == Catalog.CLASS_TRAP:
			continue
		var size := catalog.size_of(type)
		var top := catalog.max_level(type)
		var cycle := maxf(cycle_of(catalog, type, 1), cycle_of(catalog, type, top))
		var step := roundi(cycle * 1000.0 / (STRIP_FRAMES - 1))
		var pair: Array[BuildingView] = []
		for k: int in 2:
			var level := 1 if k == 0 else top
			var view := _view(main, type, level, middle + Vector2i((size + 1) * (k * 2 - 1) / 2, 0))
			pair.append(view)
			views += 1
			shown += 1 if view.site_height() > 0.0 else 0
		say("%s: longest cycle %.2f s, a frame every %d ms" % [type, cycle, step])
		var between := (pair[0].position + pair[1].position) * 0.5
		await _frame(main, IsoCamera.START_ZOOM_SIZE, between + Vector3(0.0, 1.0, 0.0))
		await frames(3)
		await strip("%s-play" % type, STRIP_FRAMES, step, true)
		pair[0].visible = false
		var high := pair[1].site_height()
		var whole := maxf(high, size) * 1.3 * 2.0
		await _frame(main, whole, pair[1].position + Vector3(0.0, high * 0.5, 0.0))
		await frames(3)
		await strip("%s-%d-cycle" % [type, top], STRIP_FRAMES, step, true)
		for view: BuildingView in pair:
			view.queue_free()
		await frames(1)
	for type: String in ROW_TYPES:
		var size := catalog.size_of(type)
		var row: Array[BuildingView] = []
		for k: int in ROW_COUNT:
			row.append(_view(main, type, catalog.max_level(type), middle + Vector2i((k - ROW_COUNT / 2) * (size + 1), 0)))
		await _frame(main, IsoCamera.START_ZOOM_SIZE, (row[0].position + row[-1].position) * 0.5 + Vector3(0.0, 1.0, 0.0))
		await frames(3)
		await strip("row-%s" % type, ROW_FRAMES, roundi(ROW_SECONDS * 1000.0 / (ROW_FRAMES - 1)))
		for view: BuildingView in row:
			view.queue_free()
		await frames(1)
	check(views > 0 and shown == views, "every type but the walls and the traps showed its model (%d of %d)" % [shown, views])


## The longest cycle among the moving parts of `type` at `level`, in seconds: a swing's or a slide's
## period, a spin's full turn; CYCLE_LEAST to CYCLE_MOST (a model with none takes CYCLE_LEAST, the
## surface effects' PULSE period, about).
static func cycle_of(catalog: Catalog, type: String, level: int) -> float:
	var p := BuildingModels.parts_of(type, level, catalog.size_of(type), BuildingModels.tier_of(catalog, type, level))
	var longest := CYCLE_LEAST
	for motion: Motion in p.motions:
		var period := motion.period
		if motion.kind == Motion.Kind.SPIN:
			period = TAU / absf(motion.rate) if motion.rate != 0.0 else 0.0
		elif motion.amplitude == 0.0:
			period = 0.0
		longest = maxf(longest, period)
	return minf(longest, CYCLE_MOST)


## frame_world twice: from a far zoom the first pan lands off centre (it unprojects before the
## camera has taken its new size), the second corrects it.
func _frame(main: MainScript, size: float, at: Vector3) -> void:
	frame_world(main, size, at)
	await frames(1)
	frame_world(main, size, at)


## A finished view of `type` at `level` on `cell`, under main.
func _view(main: MainScript, type: String, level: int, cell: Vector2i) -> BuildingView:
	var catalog: Catalog = main.catalog
	var size := catalog.size_of(type)
	var view := BuildingView.new()
	view.setup(0, type, level, size, BuildingModels.tier_of(catalog, type, level))
	view.position = main.base_view.cell_to_world(cell, size)
	main.add_child(view)
	return view
