extends HarnessScenario
## The construction drone and the site on the real build times (docs/reference/art-style.md,
## **Construction site**): a Metal Silo placed on a fresh base shows its model as the site, a
## hologram rising solid from the ground, and gets a drone over it, which descends, moves, and fires
## its laser at a point on the site; as the build goes on (the clock advanced to a quarter, a half and
## three quarters of it) the site rises and the drone's work point with it; when the silo is finished
## the finished model plays its finish (a flash, a ring, a pop), the view has no drone and processes
## only for its moving parts and the finish while the old drone peels away and frees itself. The
## timer label sits above the drone's flight, over the site and over the model. Strips (8 frames):
## "site-arrive" at the play camera (size 24, cropped), "site-<percent>" close (CLOSE_UP_SIZE,
## cropped) and "site-<percent>-play" at the play camera at each quarter, "site-finish" from just
## before the finish through the drone's leaving, close and at FINISH_STEP_MS, and the same for the
## upgrade, "upgrade-50", "upgrade-50-play" and "upgrade-finish". Then, the Command Center taken to level 2 (the metal and the
## crystal topped up by the scenario: the start's amounts and caps do not cover both upgrades),
## an upgrade of the silo gets a drone again, firing at the finished model. Last, a Metal
## Extractor finishes while the player drags it: the dragged view is kept, now showing the
## finished model, and its drone leaves clear of that model's top (site_height()). Last, a
## finished model with no moving part (the first such type at level 1) does not process.

const CLOSE_UP_SIZE := 10.0
## How long to wait for the drone's first shot: arriving, an orbit and the swoop take about 5 s.
const FIRE_WAIT_SECONDS := 10.0
const STRIP_FRAMES := 8
const STRIP_STEP_MS := 150
const FINISH_STEP_MS := 70
## The shares of the build the site is shown at, and how long the reveal is given to ease there.
## The shares of the build the drone's work is checked at, and those of them shot as strips.
const SHARES: Array[float] = [0.1, 0.25, 0.4, 0.5, 0.6, 0.75, 0.9]
const SHOT_SHARES: Array[float] = [0.25, 0.5, 0.75]
## How far from the reveal line a shot may land, in world units (the line moves on while the drone
## flies there, in steps of a 64th of the site's height).
const ON_LINE := 0.06
const EASE_SECONDS := 1.5
## How long after a finish the leaving drone is looked at: past its dip, before it frees itself.
const LEAVE_LOOK := 0.45


func run(main: MainScript) -> void:
	var state: BaseState = main.state
	var placement: PlacementController = main.placement
	placement.begin_place("metal_silo")
	check(placement.ghost_is_valid(), "the silo's ghost found a free spot")
	placement.confirm_place()
	var id := state.last_added_id
	check(state.buildings.has(id) and state.buildings[id].is_busy(), "the silo is under construction")
	placement.select(0)
	await frames(1)
	var view: BuildingView = main.base_view.views[id]
	var drone := view.drone()
	check(drone != null, "the site has a construction drone")
	if drone == null:
		return
	check(_instances(drone) == 4, "the drone is four instances (%d)" % _instances(drone))
	var body := drone.get_child(0).get_child(0) as MeshInstance3D
	check(body.mesh.get_surface_count() == 2 and body.mesh.surface_get_material(1) == MaterialKit.holo(),
		"the drone's body has its hologram rotors on a second surface")
	check(view.is_processing(), "the view processes while the drone works")
	check(view.is_model_visible() and _site_dressed(view), "the site shows the silo's model under its hologram")
	var positions: Array[Vector3] = [drone.drone_position()]
	frame_world(main, IsoCamera.START_ZOOM_SIZE, view.position + Vector3(0, 1, 0))
	await strip("site-arrive", STRIP_FRAMES, STRIP_STEP_MS, true)
	zoom_to(main, CLOSE_UP_SIZE, view.position + Vector3(0, 1, 0))
	await _wait(main, 0.5)
	positions.append(drone.drone_position())
	check(positions[1].y < positions[0].y - 1.0, "it descends on arrival (%.2f to %.2f high)" % [positions[0].y, positions[1].y])
	await screenshot("arriving")
	await _wait(main, 1.5)
	positions.append(drone.drone_position())
	say("drone at %s, %s, %s" % positions)
	check(positions[2].distance_to(positions[1]) > 0.3, "it moves on round the site")
	check(await _until_firing(main, drone), "it fires within %d s" % FIRE_WAIT_SECONDS)
	_check_beam(drone, view.footprint_size)
	_check_label(view, drone)
	await frames(2)
	await screenshot("firing")
	# A fifth of a second on, to compare: the sparks flicker, the rotors turn, the beam flows.
	await _wait(main, 0.2)
	await screenshot("firing-later")

	# The site rises with the build, and the drone's work with it, on the reveal line.
	var total := int(state.catalog.level_stats("metal_silo", 1)["build_seconds"])
	var misses := await _rise(main, id, total, "site")
	var worst := 0.0
	for miss: float in misses:
		worst = maxf(worst, absf(miss))
	check(misses.size() == SHARES.size() and worst <= ON_LINE,
		"every shot from 10 to 90 %% of the build hits the reveal line (off it by %s)" % [misses])

	# Finished: the new level's view plays the finish, then has no drone and processes only for its
	# moving parts (the silo's plunger pump); the old drone peels away.
	var finish := await _finish_strip(main, id, "site-finish")
	var built: BuildingView = main.base_view.views[id]
	check(state.buildings[id].level == 1 and built != view, "the silo is finished at level 1, in a new view")
	check(finish[0], "the finished silo played its finish")
	check(finish[2], "the drone leaves under the base view, dipping and then climbing clear (%.2f to %.2f)"
		% [finish[3], finish[4]])
	check(built.drone() == null, "the finished silo has no drone")
	await _wait(main, BuildingView.FINISH_SECONDS)
	check(not built.is_finishing() and built.is_processing() == _moves(built),
		"after its finish the silo's view processes only for its moving parts")
	check(not _site_dressed(built), "the finished silo wears its own materials")
	await screenshot("leaving")
	await _wait(main, 0.6)
	frame_world(main, IsoCamera.START_ZOOM_SIZE, built.position + Vector3(0, 1, 0))
	await frames(3)
	say("draw calls with the silo finished, at the play camera: %d"
		% Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	check(not is_instance_valid(drone), "the old drone frees itself once it has left")

	# An upgrade gets a drone again, over the finished model.
	var cc_id := 0
	for building_id: int in state.buildings:
		if state.buildings[building_id].type == "command_center":
			cc_id = building_id
	state.resources["metal"] = int(state.catalog.level_stats("command_center", 2)["cost"]["metal"])
	placement.select(cc_id)
	placement.upgrade_selected()
	placement.select(0)
	check(state.buildings[cc_id].is_busy(), "the Command Center upgrades")
	# Upgraded in place: the standing Command Center stays, the next level's hologram over it, rising
	# from the ground as the old one gives way above the line; its dish and mast turn solid by the
	# end with the rest (the reveal's top is everything the model draws).
	var cc_total := int(state.catalog.level_stats("command_center", 2)["build_seconds"])
	for share: float in [0.1, 0.5, 0.95]:
		advance(maxi(roundi(cc_total * share) - (cc_total - state.seconds_left(cc_id)), 0))
		main.base_view.sync(state)
		await _wait(main, EASE_SECONDS)
		var cc_view: BuildingView = main.base_view.views[cc_id]
		check(_site_dressed(cc_view) and cc_view.is_model_visible(),
			"at %d %% the Command Center's next level stands over the standing one" % roundi(share * 100))
		await _strips(main, cc_view, "upgrade-cc-%d" % roundi(share * 100))
		say("draw calls with the Command Center's upgrade at %d %%, at the play camera: %d" % [roundi(share * 100),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	check((await _finish_strip(main, cc_id, "upgrade-cc-finish"))[0], "the upgraded Command Center played its finish")
	await _wait(main, 1.0)
	frame_world(main, IsoCamera.START_ZOOM_SIZE, (main.base_view.views[cc_id] as BuildingView).position + Vector3(0, 1, 0))
	await frames(3)
	say("draw calls with the Command Center at level 2, at the play camera: %d"
		% Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	state.resources["crystal"] = int(state.catalog.level_stats("metal_silo", 2)["cost"]["crystal"])
	placement.select(id)
	placement.upgrade_selected()
	check(state.buildings[id].is_busy() and state.buildings[id].target_level == 2, "the silo upgrades to level 2")
	placement.select(0)
	await frames(1)
	var upgrading: BuildingView = main.base_view.views[id]
	drone = upgrading.drone()
	check(drone != null, "the upgrade has a construction drone")
	if drone == null:
		return
	check(_instances(drone) == 4, "the drone is four instances (%d)" % _instances(drone))
	await _wait(main, 1.0)
	check(_site_dressed(upgrading) and upgrading.is_model_visible(),
		"the upgrade's site is the next level's model, over the standing one")
	_check_clear(drone, upgrading.site_height(), "on its orbit the drone clears the model")
	check(await _until_firing(main, drone), "it fires within %d s" % FIRE_WAIT_SECONDS)
	_check_beam(drone, upgrading.footprint_size)
	_check_label(upgrading, drone)
	await frames(2)
	await screenshot("upgrading")
	var upgrade_total := int(state.catalog.level_stats("metal_silo", 2)["build_seconds"])
	advance(upgrade_total / 2 - (upgrade_total - state.seconds_left(id)))
	main.base_view.sync(state)
	await _wait(main, EASE_SECONDS)
	await _strips(main, upgrading, "upgrade-50")
	check((await _finish_strip(main, id, "upgrade-finish"))[0], "the upgraded silo played its finish")

	# Finished while dragged: the view is kept (BaseView leaves a dragged view alone until it is
	# dropped), so its site gives way to the finished model under the drone, which must leave clear
	# of that model.
	var cost: Dictionary = state.catalog.level_stats("metal_extractor", 1)["cost"]
	for res: String in cost:
		state.resources[res] = maxi(state.resources[res], int(cost[res]))
	placement.begin_place("metal_extractor")
	check(placement.ghost_is_valid(), "the extractor's ghost found a free spot")
	placement.confirm_place()
	var dragged_id := state.last_added_id
	check(state.buildings.has(dragged_id) and state.buildings[dragged_id].level == 0
		and state.buildings[dragged_id].is_busy(), "the extractor is under construction")
	placement.select(dragged_id)
	await frames(1)
	var dragged: BuildingView = main.base_view.views[dragged_id]
	var centre := main.get_viewport().get_visible_rect().size * 0.5
	main.camera.pan(centre, centre - main.camera.unproject_position(dragged.position + Vector3(0, 1, 0)))
	await _wait(main, 1.5)
	# From the centre of the footprint's first cell to the next cell's: a move one cell along x.
	var start: Vector2i = state.buildings[dragged_id].cell
	var drop := start + Vector2i(1, 0)
	var press := main.camera.unproject_position(main.base_view.cell_to_world(start, 1))
	var finger := main.camera.unproject_position(main.base_view.cell_to_world(drop, 1))
	main.world_input.drag_started.emit(press)
	main.world_input.dragged.emit(finger, finger - press)
	await frames(1)
	check(main.base_view.dragging_id == dragged_id and state.check_move(dragged_id, drop) == "",
		"the extractor is being dragged to a free spot")
	drone = dragged.drone()
	check(drone != null and not drone.is_leaving(), "its drone works while it is dragged")
	if drone == null:
		return
	advance(state.seconds_left(dragged_id))
	main.base_view.sync(state)
	await frames(1)
	check(state.buildings[dragged_id].level == 1 and main.base_view.views[dragged_id] == dragged
		and dragged.is_model_visible() and not _site_dressed(dragged),
		"finished while dragged, the kept view shows the finished model, its site's materials off")
	check(dragged.drone() == drone and drone.is_leaving(), "the drone leaves the dragged view")
	_check_clear(drone, dragged.site_height(), "the leaving drone starts clear of the finished model")
	# site_height() includes the lift: the dragged model stands LIFT_HEIGHT higher.
	say("lifted, the finished model's top is %.2f" % dragged.site_height())
	check(dragged.is_finishing(), "finished while dragged, the kept view plays the finish")
	await screenshot("finished-while-dragged")
	# Dropped at once, while the old drone still leaves: the new view does not play it again.
	check(is_instance_valid(drone) and drone.is_leaving(), "the drone is still leaving as the extractor is dropped")
	main.world_input.drag_ended.emit(finger)
	await frames(1)
	check(not (main.base_view.views[dragged_id] as BuildingView).is_finishing(),
		"dropped at once, the extractor's new view does not play the finish a second time")
	await _wait(main, 1.0)
	check(main.base_view.dragging_id == 0 and main.base_view.views[dragged_id].drone() == null,
		"dropped, the extractor's view has no drone")
	var moved: BuildingView = main.base_view.views[dragged_id]
	check(state.buildings[dragged_id].cell == drop
		and moved.position.is_equal_approx(main.base_view.cell_to_world(drop, moved.footprint_size)),
		"the move landed: the extractor and its view at %s" % drop)
	_check_grid(state)
	await _check_still(main)


## Waits in steps of a tenth of a second until the drone fires, up to FIRE_WAIT_SECONDS.
func _until_firing(main: MainScript, drone: ConstructionDrone) -> bool:
	for step: int in int(FIRE_WAIT_SECONDS * 10):
		if drone.is_firing():
			return true
		await _wait(main, 0.1)
	return drone.is_firing()


## Advances building `id`'s build (of `total` seconds) to each of SHARES in turn, lets the site
## ease there and the drone take a new shot, and at SHOT_SHARES shoots `name`-<percent> close and at
## the play camera. Returns how far each shot's hit is from the reveal line.
func _rise(main: MainScript, id: int, total: int, name: String) -> Array[float]:
	var state: BaseState = main.state
	var misses: Array[float] = []
	for share: float in SHARES:
		advance(maxi(roundi(total * share) - (total - state.seconds_left(id)), 0))
		main.base_view.sync(state)
		var view: BuildingView = main.base_view.views[id]
		await _wait(main, EASE_SECONDS)
		var drone := view.drone()
		while drone != null and drone.is_firing():
			await frames(1)
		if drone != null and await _until_firing(main, drone):
			misses.append(drone.beam_ends()[1].y - view.site_reveal())
			say("at %d %% the beam hits %.3f, the reveal line %.3f" % [roundi(share * 100), drone.beam_ends()[1].y,
				view.site_reveal()])
		if SHOT_SHARES.has(share):
			await _strips(main, view, "%s-%d" % [name, roundi(share * 100)])
			say("draw calls with the %s at %d %%: %d" % [name, roundi(share * 100),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	return misses


## `name` close (CLOSE_UP_SIZE) and `name`-play at the play camera, both cropped, on `view`, the
## base's other views hidden for the close one (the Command Center stands in front of the site).
func _strips(main: MainScript, view: BuildingView, name: String) -> void:
	_alone(main, view, true)
	frame_world(main, CLOSE_UP_SIZE, view.position + Vector3(0, view.site_height() * 0.5, 0))
	await frames(2)
	await strip(name, STRIP_FRAMES, STRIP_STEP_MS, true)
	_alone(main, view, false)
	frame_world(main, IsoCamera.START_ZOOM_SIZE, view.position + Vector3(0, 1, 0))
	await frames(2)
	await strip(name + "-play", STRIP_FRAMES, STRIP_STEP_MS, true)


## Hides (or shows again) the base's views but `view`.
func _alone(main: MainScript, view: BuildingView, on: bool) -> void:
	for other: BuildingView in main.base_view.views.values():
		if other != view:
			other.visible = not on


## Finishes building `id`'s build two frames into a strip `name`, close and cropped at
## FINISH_STEP_MS: the last of the site, the finish and the drone peeling away. Returns what
## _finish_after saw.
func _finish_strip(main: MainScript, id: int, name: String) -> Array:
	var view: BuildingView = main.base_view.views[id]
	_alone(main, view, true)
	frame_world(main, CLOSE_UP_SIZE, view.position + Vector3(0, view.site_height() * 0.5, 0))
	await frames(2)
	var seen := [false, false, false, 0.0, 0.0]
	_finish_after(main, id, seen)
	await strip(name, STRIP_FRAMES, FINISH_STEP_MS, true)
	while not seen[1]:
		await frames(1)
	_alone(main, main.base_view.views[id], false)
	return seen


## Two frames on, finishes building `id`'s build and syncs the base; notes in `seen` whether its
## view plays its finish a frame later (0), and, LEAVE_LOOK seconds on, whether the old drone is
## leaving under the base view and has climbed clear of where it worked (2; from 3 to 4); then
## that it is done (1). Started without await, beside a strip.
func _finish_after(main: MainScript, id: int, seen: Array) -> void:
	await frames(2)
	var state: BaseState = main.state
	var drone := (main.base_view.views[id] as BuildingView).drone()
	var from := drone.drone_position().y if drone != null else 0.0
	advance(state.seconds_left(id))
	main.base_view.sync(state)
	await frames(1)
	seen[0] = (main.base_view.views[id] as BuildingView).is_finishing()
	await _wait(main, LEAVE_LOOK)
	seen[3] = from
	seen[4] = drone.drone_position().y if is_instance_valid(drone) else 0.0
	seen[2] = is_instance_valid(drone) and drone.is_leaving() and drone.get_parent() == main.base_view \
		and seen[4] > from + 0.3
	seen[1] = true


## Whether a view's model wears a site's materials: a body with the site's hologram over it.
func _site_dressed(view: BuildingView) -> bool:
	for node: Node in view.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).material_overlay != null:
			return true
	return false


## The beam runs from the drone's emitter down to a point on the site, within the footprint and
## the models' slack and within ON_LINE of the reveal line the view gave it, and the drone's lowest
## point clears the site's top.
func _check_beam(drone: ConstructionDrone, size: int) -> void:
	var ends := drone.beam_ends()
	var reach := size * 0.5 + 0.15
	var top := drone.site_height()
	check(absf(ends[1].x) <= reach and absf(ends[1].z) <= reach and drone.work_line() >= 0.0
		and absf(ends[1].y - drone.work_line()) <= ON_LINE,
		"the beam hits the site on its reveal line (%.2f, %.2f, %.2f; the line at %.2f, the site %.2f high)"
		% [ends[1].x, ends[1].y, ends[1].z, drone.work_line(), top])
	check(ends[0].y > ends[1].y + 0.5 and ends[0].distance_to(drone.drone_position()) < 0.6,
		"the beam starts at the drone, above the point")
	_check_clear(drone, top, "firing, the drone clears the site")


## The drone's lowest point is CLEARANCE above `top` or more.
func _check_clear(drone: ConstructionDrone, top: float, what: String) -> void:
	var lowest := drone.drone_position().y - drone.reach_below()
	check(lowest >= top + ConstructionDrone.CLEARANCE - 0.001,
		"%s: its lowest point %.2f, the top %.2f" % [what, lowest, top])


## The grid's occupancy, cell by cell, is exactly every building's footprint.
func _check_grid(state: BaseState) -> void:
	var grid := BaseGrid.new(state.grid.width, state.grid.height)
	for building: BuildingState in state.buildings.values():
		grid.occupy(building.id, building.cell, state.catalog.size_of(building.type))
	var wrong := 0
	for y: int in grid.height:
		for x: int in grid.width:
			wrong += 1 if state.grid.occupant_at(Vector2i(x, y)) != grid.occupant_at(Vector2i(x, y)) else 0
	check(wrong == 0, "the grid's occupancy matches every footprint (%d cells differ)" % wrong)


## The view's timer label is above the highest point the drone reaches while it works, and
## above the drone now.
func _check_label(view: BuildingView, drone: ConstructionDrone) -> void:
	var label: Label3D = null
	for child: Node in view.get_children():
		if child is Label3D:
			label = child as Label3D
	check(label != null and label.visible and label.position.y >= drone.ceiling() + BuildingView.LABEL_OVER_DRONE - 0.001
		and label.position.y >= drone.drone_position().y + BuildingView.LABEL_OVER_DRONE,
		"the timer label is above the drone's flight (at %.2f; the drone reaches %.2f, is at %.2f)"
		% [label.position.y if label != null else 0.0, drone.ceiling(), drone.drone_position().y])


## A finished model with no moving part does not process: a view of the first type in the catalog
## whose level 1 has none, made beside the base and freed again.
func _check_still(main: MainScript) -> void:
	var catalog: Catalog = main.catalog
	for type: String in catalog.types():
		var view := BuildingView.new()
		view.setup(0, type, 1, catalog.size_of(type), BuildingModels.tier_of(catalog, type, 1))
		if _moves(view):
			view.free()
			continue
		main.add_child(view)
		await frames(1)
		check(not view.is_processing(), "a finished %s at level 1, with no moving part, does not process" % type)
		view.queue_free()
		return
	check(false, "some type has no moving part at level 1")


## Whether a view's model has a moving part (BuildingModels.MOVE_META).
func _moves(view: BuildingView) -> bool:
	for child: Node in view.find_children("*", "Node3D", true, false):
		if child.has_meta(BuildingModels.MOVE_META):
			return true
	return false


func _instances(node: Node) -> int:
	var count := 0
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			count += 1
		count += _instances(child)
	return count


func _wait(main: MainScript, seconds: float) -> void:
	await main.get_tree().create_timer(seconds).timeout
