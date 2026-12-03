extends HarnessScenario
## The defences' animation as frame strips (docs/reference/battle-view.md, **Shots and impacts**),
## for the animation audit: every building type with a targets class in the catalog's order (the
## guns and the traps; walls and the shield generator have none), each at level 1 and at its top
## level in practice battles of its own opened through main.open_battle, its HUD hidden and no unit
## selected.
##
## The field: a Metal Silo at DECOY_LEVEL on DECOY_CELL, the defence beside the unit's cell, below
## it on the screen (DEFENCE_CELL; a trap on the unit's own cell, UNIT_CELL), and one unit of the class the defence
## targets deployed on UNIT_CELL, next to the silo, which it attacks without moving, inside every
## gun's range: a Brawler on the ground (its blows land on the silo, so no shot of its own crosses
## the strip), a Jet Trooper in the air (its small cyan bolts are told from every anti-air gun's).
## Every strip here is shot on the battle's clock (_battle_strip: BattleView.frame_step, each frame
## the same seconds of battle, whatever it took to capture), so its frames are evenly spaced.
##
## Per defence and level (level 1, then the top level):
## - "<defence>-<level>-fire": framed with frame_span on the defence's head and the unit (MARGIN, at
##   least MIN_VIEW) and cropped to the centre half of the window, from the moment the defence takes
##   the unit as its target (BattleSim.building_target), so it holds the head turning, the shot
##   leaving its muzzle with its flash and its landing (FIRE_FRAMES at FIRE_STEP_MS of battle, or
##   STEPS's for the slow ones: the shells, the well's pull). The gravity well at level 1 is shot
##   at level 5 (LEVELS) over 2.4 s, so its hold shows, then "gravity_well-release",
##   RELEASE_FRAMES at RELEASE_STEP_MS from just before the hold ends, the vortex fading out.
## - at level 1, "<defence>-impact": a close strip (IMPACT_VIEW across, cropped) on the unit from
##   its next shot (BattleEffects.bolts_fired moving with the defence's colour last),
##   IMPACT_FRAMES at IMPACT_STEP_MS or IMPACT_STEPS's for the slow ones, so its projectile's
##   arrival and its impact show large.
## - "<defence>-<level>-play": a battle of its own at the play camera (PLAY_ZOOM, uncropped)
##   centred between the defence and the unit, from its taking the unit as its target, as the fire
##   strip: the shot as a player sees it.
## Per trap: "<trap>-1-fire" (close, cropped) and "<trap>-<top>-play" (the play camera), each
## TRAP_FRAMES at TRAP_STEP_MS from the unit's deploy on it (the flak mine's beside it, TRAP_OFFSET,
## so its canister's flight shows): its spring, its pop, its blast and what it leaves.
## Checks: every type with a weapon in the catalog (a defence or trap that targets, holds, throws
## or shields; every unit) has a weapon record of its own (Weapons.has); the defence acted on the
## unit (its hull dropped, it was held, or the trap went off).
##
## Then "building-fall": a Hover Tank on a Drone Bay, the strip (FALL_FRAMES at FALL_STEP_MS)
## started FALL_LEAD_MS before the shot that fells it: the flash, the fall, the dust and the rubble,
## then every heap a battle can leave (each footprint in each accent, in its variants and turns)
## beside it, "rubble-heaps-24-*" and "rubble-heaps-12-*"; and "fall-<type>" for the bigger footprints (FALLS: 3x3, 4x4, 5x5) at level 1, a top-level Titan
## felling each, from just before its last shot (the battle stepped a tick a frame while it waits).
## "wall-break" (and "wall-break-play" at the play camera): a Breacher at BREACHER_LEVEL (its blast is more than a level 1 wall's hull) on a
## Barrier Wall, the strip started as it closes in. Each of those layouts keeps a silo far off, so
## the battle does not end at the fall. Last, "unit-<unit>-play": every unit type at level 1 firing
## on a level 10 silo at the play camera (UNIT_FRAMES at FIRE_STEP_MS from just before a shot); and
## "death-<unit>-play", a Hover Tank's wreck and a Gunship's crash at the play camera (DYING).

const SEED := 20261024
const LEVEL := 1
const DECOY := "metal_silo"
const DECOY_LEVEL := 1
const DECOY_CELL := Vector2i(30, 22)
const UNIT_CELL := Vector2i(34, 23)
const DEFENCE_CELL := Vector2i(33, 26)
const GROUND_UNIT := "brawler"
const AIR_UNIT := "jet_trooper"
const FIRE_FRAMES := 16
const FIRE_STEP_MS := 33
## [frames, step ms of battle] for the defences whose shot takes longer than FIRE_FRAMES at
## FIRE_STEP_MS.
const STEPS := {
	"plasma_mortar": [12, 120],
	"arc_tower": [16, 20],
	"orbital_cannon": [16, 150],
	"gravity_well": [24, 100],
}
## The traps' strips, from the deploy that springs them.
const TRAP_FRAMES := 16
const TRAP_STEP_MS := 50
## The margin round a fire strip's two ends and the least height of the view its cropped tile
## shows (frame_span); the play camera's size.
const MARGIN := 1.5
const MIN_VIEW := 4.5
const PLAY_ZOOM := 24.0
## The defences shown at a level of their own (the gravity well at its longest hold but one, so
## its fire strip holds the vortex over two seconds), and its release strip: how many ticks before
## the hold ends it starts, its frames and their step.
const LEVELS := {"gravity_well": 5}
const WELL := "gravity_well"
const RELEASE_LEAD_TICKS := 6
const RELEASE_FRAMES := 8
const RELEASE_STEP_MS := 80
## The gravity well holding three gunships: their cells, the strip's frames and step.
const THREE_UNIT := "gunship"
const THREE_CELLS: Array[Vector2i] = [Vector2i(34, 23), Vector2i(36, 23), Vector2i(35, 21)]
const THREE_FRAMES := 16
const THREE_STEP_MS := 100
## The close impact strips: the least view, the frames and their step, and the slow ones'.
const IMPACT_VIEW := 3.0
const IMPACT_FRAMES := 8
const IMPACT_STEP_MS := 50
const IMPACT_STEPS := {
	"plasma_mortar": [10, 120],
	"orbital_cannon": [12, 150],
	"gravity_well": [8, 150],
	"missile_battery": [10, 60],
}
## The fall and the wall's break; the bigger falls (type, the unit felling it) and the Titan's level.
const FALL_TARGET := "drone_bay"
const FALL_CELL := Vector2i(24, 24)
const FAR_CELL := Vector2i(4, 4)
const FALL_FRAMES := 12
const FALL_STEP_MS := 100
## How long before the felling shot the fall strip starts, so the shot is in it.
const FALL_LEAD_MS := 250
const FALL_ZOOM := 6.0
## The heaps shot beside the fall: the first heap's cell, the cells between rows, and the close-ups'
## camera size.
const HEAPS_CELL := Vector2i(27, 4)
const HEAP_ROW := 6
const HEAPS_ZOOM := 12.0
const FALLS: Array[String] = ["metal_silo", "command_center", "hangar"]
const FELLER := "titan"
const BIG_FALL_FRAMES := 16
const BIG_FALL_STEP_MS := 80
const BIG_FALL_ZOOM := 9.0
const WALL := "barrier_wall"
const BREACHER := "breacher"
const BREACHER_LEVEL := 4
const BREAK_FRAMES := 12
const BREAK_STEP_MS := 50
const BREAK_ZOOM := 5.0
const CLOSING_UNITS := 400
## Every unit firing at the play camera: its silo, the strip's frames, and how long before its shot
## the strip starts.
const UNIT_SILO_LEVEL := 10
const UNIT_FRAMES := 12
const UNIT_LEAD_MS := 66
const WAIT_TICKS := 1200
## The traps whose unit is deployed off their cell (so its canister's flight shows), by how much.
const TRAP_OFFSET := {"flak_mine": Vector2i(2, 0)}
## The deaths shot at the play camera (a wreck, a crash), the strip's frames and step.
const DYING: Array[String] = ["hover_tank", "gunship"]
const DEATH_FRAMES := 20
const DEATH_STEP_MS := 80

var _catalog: Catalog


func run(main: MainScript) -> void:
	_catalog = main.catalog
	_check_weapons()
	var shot := 0
	for type: String in _catalog.types():
		if _catalog.targets_of(type) == "":
			continue
		var trap := _catalog.battle_class(type) == Catalog.CLASS_TRAP
		await _fire(main, type, LEVEL, false)
		if not trap:
			await _fire(main, type, LEVEL, true)
		await _fire(main, type, _catalog.max_level(type), true)
		if not trap:
			await _fire(main, type, _catalog.max_level(type), false)
		shot += 1
	check(shot >= 15, "%d defences and traps shot" % shot)
	await _well_three(main)
	await _building_fall(main)
	for type: String in FALLS:
		await _big_fall(main, type)
	await _wall_break(main, false)
	await _wall_break(main, true)
	for unit: String in _catalog.unit_types():
		await _unit_fire(main, unit)
	for unit: String in DYING:
		await _death_play(main, unit)


## One defence or trap `type` at `level` acting on a unit of its class: close and cropped, or at the
## play camera (`play`).
func _fire(main: MainScript, type: String, level: int, play: bool) -> void:
	var trap := _catalog.battle_class(type) == Catalog.CLASS_TRAP
	var unit := AIR_UNIT if _catalog.targets_of(type) == "air" else GROUND_UNIT
	var cell := UNIT_CELL if trap else DEFENCE_CELL
	var shown_level: int = LEVELS.get(type, level) if level == LEVEL else level
	var buildings := [
		{"id": 1, "type": DECOY, "level": DECOY_LEVEL, "cell": [DECOY_CELL.x, DECOY_CELL.y]},
		{"id": 2, "type": type, "level": shown_level, "cell": [cell.x, cell.y]},
	]
	if not _open(main, buildings, unit, LEVEL):
		return
	var view: BattleView = main.battle
	var size := _catalog.size_of(type)
	var head := view.field.cell_to_world(cell, size) + Vector3(0.0, 1.5 if not trap else 0.0, 0.0)
	var at := view.field.cell_to_world(UNIT_CELL, 1) + Vector3(0.0, 0.5, 0.0)
	if play:
		frame_world(main, PLAY_ZOOM, (head + at) * 0.5)
	else:
		frame_span(main, head, at, MARGIN, MIN_VIEW, true)
	await frames(3)
	var from: Vector2i = UNIT_CELL + (TRAP_OFFSET.get(type, Vector2i.ZERO) as Vector2i)
	var deploy: Array[Dictionary] = [{"op": "deploy", "tick": view.sim.tick + 1, "unit": unit,
		"cell": [from.x, from.y]}]
	view.script_commands(deploy)
	var name := "%s-%d-%s" % [type, shown_level, "play" if play else "fire"]
	if trap:
		await _until(view, func() -> bool: return view.sim.unit_count() > 0)
		await _battle_strip(main, view, name, TRAP_FRAMES, TRAP_STEP_MS, not play)
	else:
		await _until(view, func() -> bool: return view.sim.building_target(2) != 0 or view.sim.army.hold_until[0] > 0)
		var steps: Array = STEPS.get(type, [FIRE_FRAMES, FIRE_STEP_MS])
		await _battle_strip(main, view, name, int(steps[0]), int(steps[1]), not play)
	check(view.sim.unit_count() == 1, "a %s deployed by the %s" % [unit, type])
	var acted := func() -> bool:
		return view.sim.unit_hp(1) < view.sim.unit_max_hp(1) or view.sim.army.hold_until[0] > 0 \
			or view.sim.is_destroyed(2)
	await _until(view, acted)
	check(acted.call(), "the %s %d acted on the %s (hull %d of %d)" % [type, shown_level, unit, view.sim.unit_hp(1),
		view.sim.unit_max_hp(1)])
	if type == WELL and level == LEVEL and not play:
		var ends := view.sim.army.hold_until[0]
		await _until(view, func() -> bool: return view.sim.tick >= ends - RELEASE_LEAD_TICKS)
		await _battle_strip(main, view, "%s-release" % type, RELEASE_FRAMES, RELEASE_STEP_MS, true)
	if not trap and not play and level == LEVEL and not view.sim.is_over() \
			and view.sim.unit_state(1) != BattleArmy.DEAD:
		var target := view.units.aim_point(1)
		frame_span(main, target, target, MARGIN, IMPACT_VIEW, true)
		var seen := view.effects.bolts_fired
		var colour := Weapons.of(type).color
		await _until(view, func() -> bool:
			return view.effects.bolts_fired > seen and view.effects.last_bolt_color == colour)
		var close: Array = IMPACT_STEPS.get(type, [IMPACT_FRAMES, IMPACT_STEP_MS])
		await _battle_strip(main, view, "%s-impact" % type, int(close[0]), int(close[1]), true)
	await _leave(main)


## Every building type that targets, holds, throws or shields, and every unit type, has a weapon
## record of its own.
func _check_weapons() -> void:
	var missing := PackedStringArray()
	var listed := 0
	for type: String in _catalog.types():
		var stats := _catalog.level_stats(type, 1)
		var armed := _catalog.targets_of(type) not in ["", "none"] or int(stats.get("hold_ms", 0)) > 0 \
			or int(stats.get("throw_cells", 0)) > 0 or int(stats.get("shield_hp", 0)) > 0
		if armed:
			listed += 1
			if not Weapons.has(type):
				missing.append(type)
	for unit: String in _catalog.unit_types():
		listed += 1
		if not Weapons.has(unit):
			missing.append(unit)
	check(missing.is_empty(), "every one of %d armed types and units has a weapon record (missing: %s)" % [listed,
		", ".join(missing)])


## A gravity well at its LEVELS level holding three Gunships at once: "gravity_well-three"
## (THREE_FRAMES at THREE_STEP_MS, cropped) from the deploys, a vortex to each and the well's glow
## and swirl once.
func _well_three(main: MainScript) -> void:
	var buildings := [
		{"id": 1, "type": DECOY, "level": DECOY_LEVEL, "cell": [DECOY_CELL.x, DECOY_CELL.y]},
		{"id": 2, "type": WELL, "level": LEVELS[WELL], "cell": [DEFENCE_CELL.x, DEFENCE_CELL.y]},
	]
	if not _open(main, buildings, THREE_UNIT, LEVEL, THREE_CELLS.size()):
		return
	var view: BattleView = main.battle
	var head := view.field.cell_to_world(DEFENCE_CELL, _catalog.size_of(WELL)) + Vector3(0.0, 1.5, 0.0)
	var at := view.field.cell_to_world(UNIT_CELL, 1) + Vector3(0.0, 0.5, 0.0)
	frame_span(main, head, at, MARGIN + 1.0, MIN_VIEW, true)
	await frames(3)
	var deploys: Array[Dictionary] = []
	for cell: Vector2i in THREE_CELLS:
		deploys.append({"op": "deploy", "tick": view.sim.tick + 1, "unit": THREE_UNIT, "cell": [cell.x, cell.y]})
	view.script_commands(deploys)
	await _until(view, func() -> bool: return view.sim.building_target(2) != 0 or view.sim.army.hold_until[0] > 0)
	await _battle_strip(main, view, "%s-three" % WELL, THREE_FRAMES, THREE_STEP_MS, true)
	var holding := func() -> int:
		var count := 0
		for u: int in view.sim.unit_count():
			if view.sim.army.hold_until[u] > 0:
				count += 1
		return count
	await _until(view, func() -> bool: return holding.call() == THREE_CELLS.size())
	var held: int = holding.call()
	check(held == THREE_CELLS.size(), "the gravity well held %d of %d gunships" % [held, THREE_CELLS.size()])
	await _leave(main)


## A Hover Tank fells a Drone Bay.
func _building_fall(main: MainScript) -> void:
	var buildings := [
		{"id": 1, "type": FALL_TARGET, "level": 1, "cell": [FALL_CELL.x, FALL_CELL.y]},
		{"id": 2, "type": DECOY, "level": 1, "cell": [FAR_CELL.x, FAR_CELL.y]},
	]
	if not _open(main, buildings, "hover_tank", LEVEL):
		return
	var view: BattleView = main.battle
	var size := _catalog.size_of(FALL_TARGET)
	var damage := int(_catalog.unit_level_stats("hover_tank", LEVEL).get("damage", 0))
	check(view.deploy("hover_tank", FALL_CELL + Vector2i(size + 1, -1)) == "", "a hover tank deployed by the drone bay")
	frame_world(main, FALL_ZOOM, view.building_centre(1) + Vector3(0.0, 0.5, 0.0))
	var due := func() -> bool:
		return view.sim.building_hp(1) <= damage and view.sim.unit_state(1) == BattleArmy.ATTACKING \
			and view.sim.army.cooldown[0] <= FALL_LEAD_MS
	await _until(view, due)
	await _battle_strip(main, view, "building-fall", FALL_FRAMES, FALL_STEP_MS, false)
	await _until(view, func() -> bool: return view.sim.is_destroyed(1))
	check(view.sim.is_destroyed(1), "the drone bay fell")
	await _heaps(main, view)
	await _leave(main)


## Every heap a battle can leave (BuildingModels.create_rubble), laid out beside the fallen drone
## bay's: a row per accent (RubbleModels.ACCENTS), a heap per footprint 1 to 5 along it, each in the
## variant and the quarter turn the battle view could give it (cycling along the rows, so every turn
## shows), shot at the play camera, "rubble-heaps-24-1" and "-2" (half the rows each), and close,
## "rubble-heaps-12-1" to "-3" (two rows each).
func _heaps(main: MainScript, view: BattleView) -> void:
	var heaps := Node3D.new()
	view.add_child(heaps)
	var accents: Array[String] = []
	accents.assign(BuildingModels.RubbleModels.ACCENTS.keys())
	var rows: Array[Vector3] = []
	for row: int in accents.size():
		var x := 0
		for size: int in range(1, 6):
			var turn := row + size
			var heap := BuildingModels.create_rubble(size, accents[row], turn % BuildingModels.RubbleModels.VARIANTS)
			heap.position = view.field.cell_to_world(HEAPS_CELL + Vector2i(x, HEAP_ROW * row), size)
			heap.rotation.y = PI * 0.5 * (turn % 4)
			heaps.add_child(heap)
			x += size + 1
		rows.append(view.field.cell_to_world(HEAPS_CELL + Vector2i(x / 2, HEAP_ROW * row + 2), 0))
	for half: int in 2:
		zoom_to(main, 24.0, (rows[3 * half] + rows[3 * half + 2]) * 0.5)
		await frames(4)
		await screenshot("rubble-heaps-24-%d" % (half + 1))
	for pair: int in 3:
		frame_world(main, HEAPS_ZOOM, (rows[2 * pair] + rows[2 * pair + 1]) * 0.5)
		await frames(4)
		await screenshot("rubble-heaps-12-%d" % (pair + 1))
	heaps.queue_free()


## A top-level Titan fells a level 1 `type` (a bigger footprint): "fall-<type>", from just before
## its last shot, the battle stepped a tick a frame while it closes in and wears the hull down.
func _big_fall(main: MainScript, type: String) -> void:
	var buildings := [
		{"id": 1, "type": type, "level": 1, "cell": [FALL_CELL.x, FALL_CELL.y]},
		{"id": 2, "type": DECOY, "level": 1, "cell": [FAR_CELL.x, FAR_CELL.y]},
	]
	var level := _catalog.unit_max_level(FELLER)
	if not _open(main, buildings, FELLER, level):
		return
	var view: BattleView = main.battle
	var size := _catalog.size_of(type)
	var damage := int(_catalog.unit_level_stats(FELLER, level).get("damage", 0))
	check(view.deploy(FELLER, FALL_CELL + Vector2i(size + 1, -1)) == "", "a titan deployed by the %s" % type)
	frame_world(main, BIG_FALL_ZOOM, view.building_centre(1) + Vector3(0.0, 0.8, 0.0))
	var due := func() -> bool:
		return view.sim.building_hp(1) <= damage and view.sim.unit_state(1) == BattleArmy.ATTACKING \
			and view.sim.army.cooldown[0] <= FALL_LEAD_MS
	view.frame_step = BattleView.TICK_SECONDS
	await _until(view, due)
	await _battle_strip(main, view, "fall-%s" % type, BIG_FALL_FRAMES, BIG_FALL_STEP_MS, false)
	await _until(view, func() -> bool: return view.sim.is_destroyed(1))
	check(view.sim.is_destroyed(1), "the %s fell" % type)
	await _leave(main)


## A Breacher blows up a Barrier Wall: close, or at the play camera (`play`, "wall-break-play").
func _wall_break(main: MainScript, play: bool) -> void:
	var buildings := [
		{"id": 1, "type": WALL, "level": 1, "cell": [FALL_CELL.x, FALL_CELL.y]},
		{"id": 2, "type": DECOY, "level": 1, "cell": [FAR_CELL.x, FAR_CELL.y]},
	]
	if not _open(main, buildings, BREACHER, BREACHER_LEVEL):
		return
	var view: BattleView = main.battle
	var reach := int(_catalog.unit_level_stats(BREACHER, BREACHER_LEVEL).get("range_units", 0))
	check(view.deploy(BREACHER, FALL_CELL + Vector2i(4, -3)) == "", "a breacher deployed near the wall")
	frame_world(main, PLAY_ZOOM if play else BREAK_ZOOM, view.field.cell_to_world(FALL_CELL + Vector2i(1, -1), 1))
	var rect := Rect2i(FALL_CELL * 1000, Vector2i(1000, 1000))
	await _until(view, func() -> bool: return view.sim.unit_state(1) == BattleArmy.WALKING)
	await _until(view, func() -> bool:
		return _gap(view.sim.unit_position(1), rect) <= reach + CLOSING_UNITS or view.sim.unit_state(1) != BattleArmy.WALKING)
	await _battle_strip(main, view, "wall-break-play" if play else "wall-break", BREAK_FRAMES, BREAK_STEP_MS, false)
	await _until(view, func() -> bool: return view.sim.is_destroyed(1))
	check(view.sim.is_destroyed(1), "the wall fell")
	await _leave(main)


## Unit type `unit` at level 1 firing on a level 10 silo at the play camera: "unit-<unit>-play" from
## just before a shot (the breacher's charge as it reaches the silo).
func _unit_fire(main: MainScript, unit: String) -> void:
	var buildings := [
		{"id": 1, "type": DECOY, "level": UNIT_SILO_LEVEL, "cell": [DECOY_CELL.x, DECOY_CELL.y]},
		{"id": 2, "type": DECOY, "level": 1, "cell": [FAR_CELL.x, FAR_CELL.y]},
	]
	if not _open(main, buildings, unit, LEVEL):
		return
	var view: BattleView = main.battle
	check(view.deploy(unit, UNIT_CELL + Vector2i(2, 0)) == "", "a %s deployed by the silo" % unit)
	frame_world(main, PLAY_ZOOM, view.building_centre(1) + Vector3(1.5, 0.5, 0.0))
	view.frame_step = BattleView.TICK_SECONDS
	var due := func() -> bool:
		return view.sim.unit_state(1) == BattleArmy.ATTACKING and view.sim.army.cooldown[0] <= UNIT_LEAD_MS \
			and view.sim.army.cooldown[0] > 0
	if unit == BREACHER:
		var reach := int(_catalog.unit_level_stats(BREACHER, LEVEL).get("range_units", 0))
		var rect := Rect2i(DECOY_CELL * 1000, Vector2i.ONE * _catalog.size_of(DECOY) * 1000)
		due = func() -> bool:
			return _gap(view.sim.unit_position(1), rect) <= reach + CLOSING_UNITS \
				or view.sim.unit_state(1) != BattleArmy.WALKING
	await _until(view, due)
	await _battle_strip(main, view, "unit-%s-play" % unit, UNIT_FRAMES, FIRE_STEP_MS, false)
	await _leave(main)


## Unit type `unit` at level 1 shot down by two level 7 Railguns at the play camera: "death-<unit>-play"
## (DEATH_FRAMES at DEATH_STEP_MS) from when one more volley fells it, the battle stepped a tick a
## frame while it waits: its wreck or its crash as a player sees it.
func _death_play(main: MainScript, unit: String) -> void:
	var buildings := [
		{"id": 1, "type": DECOY, "level": DECOY_LEVEL, "cell": [DECOY_CELL.x, DECOY_CELL.y]},
		{"id": 2, "type": "railgun", "level": 7, "cell": [DEFENCE_CELL.x, DEFENCE_CELL.y]},
		{"id": 3, "type": "railgun", "level": 7, "cell": [DEFENCE_CELL.x + 4, DEFENCE_CELL.y]},
	]
	if not _open(main, buildings, unit, LEVEL):
		return
	var view: BattleView = main.battle
	var damage := int(_catalog.level_stats("railgun", 7).get("damage", 0))
	check(view.deploy(unit, UNIT_CELL) == "", "a %s deployed by the railguns" % unit)
	frame_world(main, PLAY_ZOOM, view.field.cell_to_world(UNIT_CELL, 1))
	view.frame_step = BattleView.TICK_SECONDS
	await _until(view, func() -> bool: return view.sim.unit_count() > 0 and view.sim.unit_hp(1) <= damage * 2)
	await _battle_strip(main, view, "death-%s-play" % unit, DEATH_FRAMES, DEATH_STEP_MS, false)
	check(view.sim.unit_state(1) == BattleArmy.DEAD, "the %s was shot down" % unit)
	await _leave(main)


## A strip (strip()) on the battle's clock: each of `count` consecutive frames `step_ms` of battle
## after the last (BattleView.frame_step), however long each takes to capture; headless, where no
## frame is saved, the battle still runs through what it would show. The frame step is off after
## it.
func _battle_strip(main: MainScript, view: BattleView, name: String, count: int, step_ms: int, crop: bool) -> void:
	view.frame_step = step_ms / 1000.0
	say("strip %s on the battle's clock: %d frames, %d ms of battle apart" % [name, count, step_ms])
	var started := Engine.get_process_frames()
	await strip(name, count, 1, crop)
	while Engine.get_process_frames() - started < count + 2:
		await main.get_tree().process_frame
	view.frame_step = 0.0


## Opens a practice battle of `buildings` against `unit` at `level`, its HUD hidden and no unit
## selected (no red zone), so the strips show only the field; false if it is refused. The army
## brings a second, never deployed, so the battle does not end when the first falls.
func _open(main: MainScript, buildings: Array, unit: String, level: int, deployed: int = 1) -> bool:
	var setup := {
		"seed": SEED,
		"attacker": {"army": {unit: deployed + 1}, "unit_levels": {unit: level}, "abilities": {}, "ability_levels": {}},
		"defender": {"buildings": buildings, "resources": {}},
		"commands": [],
	}
	var error := main.open_battle(setup, true)
	check(error == "", "the battle opens: '%s'" % error)
	if error != "":
		return false
	main.battle_hud.visible = false
	main.battle.select_unit("")
	return true


## Ends the battle if it runs and leaves it; the base comes back.
func _leave(main: MainScript) -> void:
	var view: BattleView = main.battle
	view.frame_step = 0.0
	if not view.sim.is_over():
		view.surrender()
	await frames(2)
	view.leave()
	await frames(2)
	check(main.battle == null, "the battle was left")


## The distance in field units from `at` to the rectangle `rect` (field units).
func _gap(at: Vector2i, rect: Rect2i) -> int:
	var dx := maxi(maxi(rect.position.x - at.x, at.x - rect.end.x), 0)
	var dy := maxi(maxi(rect.position.y - at.y, at.y - rect.end.y), 0)
	return int(sqrt(float(dx * dx + dy * dy)))


## Waits a frame at a time until `done` holds, the battle ends or WAIT_TICKS pass.
func _until(view: BattleView, done: Callable) -> void:
	var limit := view.sim.tick + WAIT_TICKS
	while not done.call() and not view.sim.is_over() and view.sim.tick < limit:
		await frames(1)
