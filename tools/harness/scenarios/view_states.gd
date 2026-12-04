extends HarnessScenario
## The comic style's view states on a fresh base, each checked and screenshotted close up: the
## selected Command Center's gold outlines, the Command Center lifted as it is dragged (gold, raised,
## its folded parts held), the placement ghost tinted (its outline plain) on a free spot and on a
## taken one, where its body and its red tile draw over the Command Center that blocks it, a new
## building's site, and the build panel with its locked cards; the cell grid shows only with the
## ghost. Also says the fresh base's draw calls and fps.

const CLOSE_UP_SIZE := 12.0


func run(main: MainScript) -> void:
	await main.get_tree().create_timer(2.1).timeout  # TIME_FPS then covers a settled second.
	say("fresh base: %d draw calls, %d fps" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.TIME_FPS)])
	var cc_id := 0
	for id: int in main.state.buildings:
		if main.state.buildings[id].type == "command_center":
			cc_id = id
	var cc: BuildingState = main.state.buildings[cc_id]
	var cc_view: BuildingView = main.base_view.views[cc_id]
	zoom_to(main, CLOSE_UP_SIZE, cc_view.position)
	main.placement.select(cc_id)
	check(_all_overridden(cc_view, true, MaterialKit.ink_selected()), "the selected building's outlines are gold")
	check(not main.base_view.is_grid_shown(), "the grid is hidden with a building selected")
	await _shot("selected")
	# Lifted: a drag from the Command Center's first cell, held at a free spot two cells along.
	var press := main.camera.unproject_position(main.base_view.cell_to_world(cc.cell, 1))
	var finger := main.camera.unproject_position(main.base_view.cell_to_world(cc.cell + Vector2i(0, 2), 1))
	main.world_input.drag_started.emit(press)
	main.world_input.dragged.emit(finger, finger - press)
	await frames(1)
	var lifted: BuildingView = main.base_view.views[cc_id]
	var model := lifted.get_child(0) as Node3D
	check(main.base_view.dragging_id == cc_id and model.position.y > 0.0 and BuildingModels.held_at(model) != 0.0,
		"the dragged Command Center is lifted, its folded parts held")
	await _shot("lifted")
	main.world_input.dragged.emit(press, press - finger)
	main.world_input.drag_ended.emit(press)
	await frames(2)
	main.placement.select(0)
	check(_all_overridden(cc_view, true, null), "deselecting clears the outline override")
	main.placement.begin_place("metal_extractor")
	var ghost: BuildingView = null
	for child: Node in main.base_view.get_children():
		if child is BuildingView and (child as BuildingView).building_id == 0:
			ghost = child
	tap_cell(main, cc.cell + Vector2i(1, 6))
	check(main.placement.ghost_is_valid() and _all_overridden(ghost, false, MaterialKit.ghost_valid())
		and _all_overridden(ghost, true, null), "the ghost on a free spot takes the valid tint, its outline plain")
	check(main.base_view.is_grid_shown(), "the grid shows while placing")
	await _shot("ghost-valid")
	tap_cell(main, cc.cell + Vector2i(1, 1))
	check(not main.placement.ghost_is_valid() and _all_overridden(ghost, false, MaterialKit.ghost_invalid())
		and MaterialKit.ghost_invalid().shader == MaterialKit.TOON_GHOST_SHADER and _tile_over(ghost)
		and _all_overridden(ghost, true, MaterialKit.ink_over()),
		"the ghost on the Command Center takes the invalid tint, drawn over it as one object, its outline and its tile too")
	await _shot("ghost-invalid")
	tap_cell(main, cc.cell + Vector2i(1, 6))
	main.placement.confirm_place()
	main.placement.select(0)
	check(main.state.buildings[main.state.last_added_id].level == 0, "the new building is under construction")
	check(not main.base_view.is_grid_shown(), "the grid is hidden once the building is placed")
	await _shot("construction")
	await open_build_menu(main)
	await wait_seconds(main, 1.0)
	await screenshot("locked")


## Whether a view's footprint tile draws over what stands on its spot (no depth test).
func _tile_over(view: BuildingView) -> bool:
	for node: Node in view.get_children():
		var tile := node as MeshInstance3D
		if tile != null and tile.mesh is PlaneMesh:
			return (tile.material_override as StandardMaterial3D).no_depth_test
	return false


## Whether every outline (or body) instance under a view's model and scaffold overrides with
## `material`. A body whose surface 0 is a hologram (a moving part made only of HOLO parts) is
## never overridden, by design, so it passes with no override.
func _all_overridden(view: BuildingView, outlines: bool, material: Material) -> bool:
	for node: Node in view.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.has_meta(BuildingModels.OUTLINE_META) != outlines or mesh.get_parent() == view:
			continue
		var override := mesh.get_surface_override_material(0)
		if mesh.mesh.surface_get_material(0) == MaterialKit.holo():
			if override != null:
				return false
		elif override != material:
			return false
	return true


## A screenshot once the window has caught up: it shows a frame or two behind the scene.
func _shot(name: String) -> void:
	await frames(6)
	await screenshot(name)
