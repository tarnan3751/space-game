extends HarnessScenario
## The battle's effects as frame strips (docs/reference/battle-view.md, **Shots and impacts**,
## **The field and the buildings**), for the animation audit, each battle a practice battle opened
## through main.open_battle, its HUD hidden and no unit selected; abilities cast through
## BattleView.cast and units deployed through BattleView.deploy (no touch).
##
## The abilities: a Laser Turret and a Metal Silo at SILO_LEVEL, two Hover Tanks attacking the
## silo from beside it inside the turret's range, one of each ability brought. "swarm-dome"
## (SWARM_FRAMES at SWARM_STEP_MS) from a Repair Swarm cast on the tanks; "emp-ring" (8 at 50 ms)
## from an EMP Burst cast on the turret, then "emp-grey" (EMP_FRAMES at EMP_STEP_MS) over its
## stun and its waking, and "emp-wake" (WAKE_FRAMES at 50 ms, close) from just before it wakes from
## a second burst: its wake flash; "strike-marker" (8 at 100 ms) from an Orbital Strike cast on the silo,
## "strike-land" (LAND_FRAMES at 50 ms) from LAND_LEAD_TICKS before it lands, the bolt, the
## fireball and the rings, and "strike-smoke" (8 at 150 ms) after it.
##
## The shield: a Shield Generator beside a silo a Hover Tank attacks: "shield-hit" (8 at 100 ms)
## as its shots land on the pool, "shield-drop" (8 at 100 ms) from just before the shot that
## empties it, and both again in a battle of its own at the play camera ("-play"). The rubble: a Hover Tank fells a Drone Bay; "rubble-settle" (12 at 100 ms) from the
## fall, "smoke-column" (8 at 150 ms) framed up the column SMOKE_DELAY_SECONDS later.
##
## The abilities are shot twice, each time a battle of its own: close (the sizes above), then at
## the play camera (PLAY_ZOOM, each strip's name ending "-play"; no emp-wake). Every strip is shot on
## the battle's clock (_battle_strip: BattleView.frame_step, each frame the same seconds of battle
## whatever it took to capture), so its frames are evenly spaced.
##
## Last, the crowds, the ground rings' pool (BattleEffects.MAX_GROUND_RINGS) and the beams'
## (MAX_BEAMS) under the battle's own events. First the legal worst case at the top Command Center
## level, built from the catalog (_legal_plan): every defence at its most (Catalog.max_count) packed
## in a block, the mortars and the orbital cannon on its east face, firing at LEGAL_TARGETS hover
## tanks deployed beside it before the window opens (the cannon's shells each reserve a warning
## ring); every trap at its most, each sprung by a unit deployed on it (an air trap by a gunship);
## and the Foundry's stock of LEGAL_STOCK abilities, Orbital Strikes (eight rings each, reserved at
## the cast) and EMP Bursts (two rings each, then a beat ring a building they disable, each cast
## where it disables the most defences), all in one frame, at every mix from six strikes to six EMPs
## ("crowd-legal-<s>s-<e>e-play"), the worst mix logged: no ground ring and no beam may be refused.
## Then past the limit, beyond any legal attack: CROWD_DEFENCES laser turrets and CROWD_SHIELDS
## shield generators, CROWD_EMPS EMP Bursts over them, CROWD_TRAPS grav traps (three rings each) and
## CROWD_MINES mega mines sprung by hover tanks, and CROWD_STRIKES Orbital Strikes round the block
## in the same frame ("crowd-emp-play"). Each is held CROWD_TICKS at the play camera and shot
## SHOT_AFTER frames after its peak. A full list refuses the newest entry (Timed.add: the oldest
## stays) and counts it in `dropped`. Checks past the limit: the pool fills (the strikes' rings
## alone, sixteen of eight, would) and overflows without an error; the first strike's rings are all
## kept and the last's are the ones refused; the pool frees and takes new rings once the strikes
## land. Every crowd: the stun crackles drop nothing; any EMPs disable some of the block; every trap
## springs; and in a rendered run the most draw calls and primitives over the hold and its render
## CPU a frame on average (the frames round the screenshot left out) stay under the Cost ceilings
## (CROWD_DRAWS, CROWD_PRIMITIVES, CROWD_RENDER_MS), with at most one frame over CROWD_RENDER_MS
## (the first-use compile frame). Logged: the defences disabled, the most rings and beams live and
## how many refused, every Timed list's refusals, and the frame's cost at the peak (its render CPU
## the most over the SHOT_AFTER frames after it, read a frame late) and over the hold. Last, the
## pull (_pull_crowd): PULL_CROWD rangers caught by one grav trap beside two ion beams and three
## railguns: the pulls (BattleEffects.MAX_PULLS at once) never make the beam pool refuse a shot.
##
## Checks: every cast is accepted, the turret is shown disabled, the strike hits the silo, the
## shield's pool empties and the drone bay falls.

const SEED := 20261024
const UNIT := "hover_tank"
const SILO := "metal_silo"
const SILO_LEVEL := 10
const SILO_CELL := Vector2i(30, 22)
const TURRET := "laser_turret"
const TURRET_CELL := Vector2i(30, 26)
const UNIT_CELLS: Array[Vector2i] = [Vector2i(34, 23), Vector2i(34, 24)]
const ZOOM := 6.0
const WIDE_ZOOM := 8.0
const PLAY_ZOOM := 24.0
const SWARM_FRAMES := 10
const SWARM_STEP_MS := 200
const EMP_FRAMES := 20
const EMP_STEP_MS := 200
## The close strip of the turret waking from a second EMP burst: its view, how many ticks before
## the wake it starts, its frames.
const WAKE_ZOOM := 4.0
const WAKE_LEAD_TICKS := 2
const WAKE_FRAMES := 8
const LAND_FRAMES := 16
const LAND_LEAD_TICKS := 12
const SHIELD := "shield_generator"
const SHIELD_CELL := Vector2i(30, 26)
const LEAD_MS := 100
const FALL_TARGET := "drone_bay"
const FALL_CELL := Vector2i(24, 24)
const FAR_CELL := Vector2i(4, 4)
const SMOKE_DELAY_SECONDS := 2.0
const WAIT_TICKS := 1200
## The crowd: its defences (laser turrets, in rows of four from CROWD_CELL) and shield generators,
## the EMP Bursts cast over them (EMP_CELLS), the grav traps and mega mines the tanks are deployed on
## (TRAP_ROW, from its first cell, two cells apart), the strikes cast round it (the first at
## STRIKE_FROM, two cells apart in rows of eight), how long it is held, and the Cost ceilings
## (docs/reference/art-style.md, **Cost**).
const CROWD_CELL := Vector2i(16, 16)
const CROWD_DEFENCE := "laser_turret"
const CROWD_DEFENCES := 16
const CROWD_SHIELDS := 3
const CROWD_EMPS := 6
const EMP_CELLS: Array[Vector2i] = [Vector2i(18, 18), Vector2i(24, 18), Vector2i(18, 24), Vector2i(24, 24),
	Vector2i(21, 21), Vector2i(20, 29)]
const CROWD_TRAPS := 6
const CROWD_MINES := 2
const TRAP_ROW := Vector2i(34, 14)
const CROWD_STRIKES := 16
const STRIKE_FROM := Vector2i(12, 34)
const SHOT_AFTER := 3
const CROWD_TICKS := 60
const CROWD_DRAWS := 1600
## The legal crowd, from the catalog at its top Command Center level: every defence at its most
## (Catalog.max_count), packed column by column from LEGAL_FROM, LEGAL_HEIGHT cells tall, the types
## in LEGAL_EAST last so they stand on the block's east face, in range of LEGAL_TARGETS hover tanks
## deployed LEGAL_ASIDE cells east of it; every trap at its most in rows of LEGAL_TRAP_ROW from
## LEGAL_TRAPS_FROM, LEGAL_TRAP_STEP apart, each sprung by a unit deployed on it (an air trap by a
## gunship); the Foundry's stock of LEGAL_STOCK abilities, EMP Bursts (each cast where it disables
## the most defences not yet covered) and Orbital Strikes (from LEGAL_STRIKES_FROM, LEGAL_STRIKE_STEP
## apart), in every mix.
const LEGAL_FROM := Vector2i(4, 4)
const LEGAL_HEIGHT := 18
const LEGAL_EAST: Array[String] = ["plasma_mortar", "orbital_cannon"]
const LEGAL_TARGETS := 9
const LEGAL_ASIDE := 3
const LEGAL_TRAPS_FROM := Vector2i(4, 25)
const LEGAL_TRAP_ROW := 10
const LEGAL_TRAP_STEP := 4
const LEGAL_STOCK := 6
const LEGAL_STRIKES_FROM := Vector2i(4, 42)
const LEGAL_STRIKE_STEP := 5
const AIR_UNIT := "gunship"
## The silo far off that keeps the battle going, clear of the block, the traps and the strikes.
const LEGAL_SILO := Vector2i(42, 42)
const PULL_CROWD := 100
const PULL_FRAMES := 400
const PULL_CELL := Vector2i(24, 24)
const PULL_DEFENCES := {"ion_beam": [Vector2i(20, 21), Vector2i(20, 26)],
	"railgun": [Vector2i(27, 20), Vector2i(27, 27), Vector2i(22, 29)]}
const CROWD_PRIMITIVES := 2100000
const CROWD_RENDER_MS := 6.0

var _catalog: Catalog


func run(main: MainScript) -> void:
	_catalog = main.catalog
	await _abilities(main, false)
	await _abilities(main, true)
	await _shield(main, false)
	await _shield(main, true)
	await _rubble(main)
	var worst := ""
	var highest := -1
	for emps: int in LEGAL_STOCK + 1:
		var plan := _legal_plan(LEGAL_STOCK - emps, emps)
		var most: int = await _crowd(main, plan)
		if most > highest:
			highest = most
			worst = plan["name"]
	say("the legal crowds' worst mix: %s, %d ground rings live at most of %d" % [worst, highest,
		BattleEffects.MAX_GROUND_RINGS])
	await _crowd(main, _overflow_plan())
	await _pull_crowd(main)


## The three abilities over a turret, a silo and two tanks, close or at the play camera (`play`).
func _abilities(main: MainScript, play: bool) -> void:
	var tail := "-play" if play else ""
	var buildings := [
		{"id": 1, "type": SILO, "level": SILO_LEVEL, "cell": [SILO_CELL.x, SILO_CELL.y]},
		{"id": 2, "type": TURRET, "level": 1, "cell": [TURRET_CELL.x, TURRET_CELL.y]},
	]
	var stock := {}
	for ability: String in _catalog.ability_types():
		stock[ability] = 2 if ability == "emp_burst" else 1
	if not _open(main, buildings, {UNIT: 3}, stock):
		return
	var view: BattleView = main.battle
	for cell: Vector2i in UNIT_CELLS:
		check(view.deploy(UNIT, cell) == "", "a hover tank deployed on %s" % cell)
	await _until(view, func() -> bool:
		return view.sim.unit_hp(1) < view.sim.unit_max_hp(1) or view.sim.unit_hp(2) < view.sim.unit_max_hp(2))

	# The swarm, on the tanks.
	var tanks := view.field.cell_to_world(UNIT_CELLS[0], 1)
	frame_world(main, PLAY_ZOOM if play else ZOOM, tanks)
	await frames(2)
	check(view.cast("repair_swarm", UNIT_CELLS[0]) == "", "the repair swarm is cast on the tanks")
	await _battle_strip(main, view, "swarm-dome" + tail, SWARM_FRAMES, SWARM_STEP_MS)

	# The EMP, on the turret: its ring, then the grey over the stun and the waking.
	var turret := view.building_centre(2)
	frame_world(main, PLAY_ZOOM if play else ZOOM, turret)
	await frames(2)
	check(view.cast("emp_burst", TURRET_CELL + Vector2i.ONE) == "", "the EMP burst is cast on the turret")
	await _battle_strip(main, view, "emp-ring" + tail, 8, 50)
	await _until(view, func() -> bool: return view.is_shown_disabled(2))
	check(view.is_shown_disabled(2), "the turret is shown disabled")
	var wakes := view.sim.combat.disabled_until[view.sim.layout.index_of(2)]
	await _battle_strip(main, view, "emp-grey" + tail, EMP_FRAMES, EMP_STEP_MS)

	# The EMP again, and the turret waking from it close up: its flash.
	await _until(view, func() -> bool: return view.sim.tick > wakes + 2)
	if not play:
		frame_world(main, WAKE_ZOOM, turret + Vector3(0.0, 0.6, 0.0))
		await frames(2)
		check(view.cast("emp_burst", TURRET_CELL + Vector2i.ONE) == "", "the EMP burst is cast on the turret again")
		await _until(view, func() -> bool: return view.is_shown_disabled(2))
		wakes = view.sim.combat.disabled_until[view.sim.layout.index_of(2)]
		await _until(view, func() -> bool: return view.sim.tick >= wakes - WAKE_LEAD_TICKS)
		await _battle_strip(main, view, "emp-wake", WAKE_FRAMES, 50)
		var ended := view.sim.tick
		await _until(view, func() -> bool: return not view.is_shown_disabled(2))
		check(not view.is_shown_disabled(2), "the turret woke on tick %d (the emp-wake strip ended on tick %d)" % [wakes, ended])

	# The strike, on the silo: the marker, the landing, the smoke.
	var silo := view.building_centre(1)
	frame_world(main, PLAY_ZOOM if play else WIDE_ZOOM, silo + Vector3(0.0, 1.5, 0.0))
	await frames(2)
	var hull := view.sim.building_hp(1)
	var cast_tick := view.sim.tick
	check(view.cast("orbital_strike", SILO_CELL + Vector2i.ONE) == "", "the orbital strike is cast on the silo")
	var delay := int(_catalog.ability_level_stats("orbital_strike", 1).get("delay_ms", 0)) / BattleSim.TICK_MS
	await _battle_strip(main, view, "strike-marker" + tail, 8, 100)
	await _until(view, func() -> bool: return view.sim.tick >= cast_tick + delay - LAND_LEAD_TICKS)
	await _battle_strip(main, view, "strike-land" + tail, LAND_FRAMES, 50)
	await _battle_strip(main, view, "strike-smoke" + tail, 8, 150)
	await _until(view, func() -> bool: return view.sim.tick > cast_tick + delay)
	check(view.sim.building_hp(1) < hull - 400, "the strike hit the silo (hull %d from %d)" % [view.sim.building_hp(1), hull])
	await _leave(main)


## A shield generator's pool over a silo, taking a tank's shots until it empties: close, or at the
## play camera (`play`, the strips' names ending "-play").
func _shield(main: MainScript, play: bool) -> void:
	var tail := "-play" if play else ""
	var buildings := [
		{"id": 1, "type": SILO, "level": SILO_LEVEL, "cell": [SILO_CELL.x, SILO_CELL.y]},
		{"id": 2, "type": SHIELD, "level": 1, "cell": [SHIELD_CELL.x, SHIELD_CELL.y]},
	]
	if not _open(main, buildings, {UNIT: 2}, {}):
		return
	var view: BattleView = main.battle
	var damage := int(_catalog.unit_level_stats(UNIT, 1).get("damage", 0))
	frame_world(main, PLAY_ZOOM if play else WIDE_ZOOM, (view.building_centre(1) + view.building_centre(2)) * 0.5)
	check(view.deploy(UNIT, UNIT_CELLS[0]) == "", "a hover tank deployed by the silo")
	await _until(view, func() -> bool: return view.sim.shield_hp(2) < int(_catalog.level_stats(SHIELD, 1).get("shield_hp", 0)))
	await _battle_strip(main, view, "shield-hit" + tail, 8, 100)
	var due := func() -> bool:
		return view.sim.shield_hp(2) <= damage and view.sim.army.cooldown[0] <= LEAD_MS
	await _until(view, due)
	await _battle_strip(main, view, "shield-drop" + tail, 8, 100)
	await _until(view, func() -> bool: return view.sim.shield_hp(2) == 0)
	check(view.sim.shield_hp(2) == 0, "the shield's pool emptied")
	await _leave(main)


## A drone bay's rubble settling and its smoke rising.
func _rubble(main: MainScript) -> void:
	var buildings := [
		{"id": 1, "type": FALL_TARGET, "level": 1, "cell": [FALL_CELL.x, FALL_CELL.y]},
		{"id": 2, "type": SILO, "level": 1, "cell": [FAR_CELL.x, FAR_CELL.y]},
	]
	if not _open(main, buildings, {UNIT: 2}, {}):
		return
	var view: BattleView = main.battle
	var size := _catalog.size_of(FALL_TARGET)
	check(view.deploy(UNIT, FALL_CELL + Vector2i(size + 1, -1)) == "", "a hover tank deployed by the drone bay")
	var centre := view.building_centre(1)
	frame_world(main, ZOOM, centre + Vector3(0.0, 0.5, 0.0))
	await _until(view, func() -> bool: return view.sim.is_destroyed(1))
	check(view.sim.is_destroyed(1), "the drone bay fell")
	await _battle_strip(main, view, "rubble-settle", 12, 100)
	await main.get_tree().create_timer(SMOKE_DELAY_SECONDS).timeout
	frame_world(main, ZOOM, centre + Vector3(0.0, 1.5, 0.0))
	await frames(2)
	await _battle_strip(main, view, "smoke-column", 8, 150)
	await _leave(main)


## A strip (strip()) on the battle's clock: each of `count` consecutive frames `step_ms` of battle
## after the last (BattleView.frame_step; at most four ticks, 200 ms, a frame), however long each
## takes to capture; headless, where no frame is saved, the battle still runs through what it would
## show. The frame step is off after it.
func _battle_strip(main: MainScript, view: BattleView, name: String, count: int, step_ms: int) -> void:
	view.frame_step = step_ms / 1000.0
	say("strip %s on the battle's clock: %d frames, %d ms of battle apart" % [name, count, step_ms])
	var started := Engine.get_process_frames()
	await strip(name, count, 1)
	while Engine.get_process_frames() - started < count + 2:
		await main.get_tree().process_frame
	view.frame_step = 0.0


## The legal crowd at `strikes` Orbital Strikes and `emps` EMP Bursts (the header's): its plan for
## _crowd.
func _legal_plan(strikes: int, emps: int) -> Dictionary:
	var top := _catalog.max_cc_level()
	var defences: Array[String] = []
	var east: Array[String] = []
	var trap_types: Array[String] = []
	for type: String in _catalog.types():
		var most := _catalog.max_count(type, top)
		for k: int in most:
			match _catalog.battle_class(type):
				Catalog.CLASS_DEFENSE:
					if LEGAL_EAST.has(type):
						east.append(type)
					else:
						defences.append(type)
				Catalog.CLASS_TRAP:
					trap_types.append(type)
	defences.append_array(east)
	var buildings := []
	var centres: Array[Vector2i] = []
	var at := LEGAL_FROM
	var column := 0
	for type: String in defences:
		var size := _catalog.size_of(type)
		if at.y + size > LEGAL_FROM.y + LEGAL_HEIGHT:
			at = Vector2i(at.x + column, LEGAL_FROM.y)
			column = 0
		buildings.append({"id": buildings.size() + 1, "type": type, "level": 1, "cell": [at.x, at.y]})
		centres.append(at * 1000 + Vector2i.ONE * size * 500)
		at.y += size
		column = maxi(column, size)
	var east_edge := at.x + column
	var guarded := buildings.size()
	var traps: Array[Vector2i] = []
	var springers: Array[String] = []
	for k: int in trap_types.size():
		var cell := LEGAL_TRAPS_FROM + Vector2i(LEGAL_TRAP_STEP * (k % LEGAL_TRAP_ROW), LEGAL_TRAP_STEP * (k / LEGAL_TRAP_ROW))
		traps.append(cell)
		springers.append(AIR_UNIT if _catalog.targets_of(trap_types[k]) == "air" else UNIT)
		buildings.append({"id": buildings.size() + 1, "type": trap_types[k], "level": 1, "cell": [cell.x, cell.y]})
	buildings.append({"id": buildings.size() + 1, "type": SILO, "level": 1, "cell": [LEGAL_SILO.x, LEGAL_SILO.y]})
	var targets: Array[Vector2i] = []
	for k: int in LEGAL_TARGETS:
		targets.append(Vector2i(east_edge + LEGAL_ASIDE, LEGAL_FROM.y + 2 * k))
	# Each EMP where it disables the most defences not yet covered (by their centres, as the sim).
	var reach := float(_catalog.ability_radius("emp_burst"))
	var covered: Dictionary[int, bool] = {}
	var bursts: Array[Vector2i] = []
	for e: int in emps:
		var best := LEGAL_FROM
		var gain := -1
		for x: int in range(LEGAL_FROM.x, east_edge):
			for y: int in range(LEGAL_FROM.y, LEGAL_FROM.y + LEGAL_HEIGHT):
				var point := Vector2i(x, y) * 1000 + Vector2i.ONE * 500
				var count := 0
				for b: int in centres.size():
					if not covered.has(b) and Vector2(centres[b] - point).length() <= reach:
						count += 1
				if count > gain:
					gain = count
					best = Vector2i(x, y)
		bursts.append(best)
		var hit := best * 1000 + Vector2i.ONE * 500
		for b: int in centres.size():
			if Vector2(centres[b] - hit).length() <= reach:
				covered[b] = true
	var strike_cells: Array[Vector2i] = []
	for k: int in strikes:
		strike_cells.append(LEGAL_STRIKES_FROM + Vector2i(LEGAL_STRIKE_STEP * k, 0))
	var army := {UNIT: LEGAL_TARGETS + springers.count(UNIT) + 1, AIR_UNIT: springers.count(AIR_UNIT) + 1}
	return {"name": "the legal crowd at %d strikes and %d EMPs" % [strikes, emps], "shot": "crowd-legal-%ds-%de-play" % [strikes,
		emps], "legal": true, "buildings": buildings, "guarded": guarded, "traps": traps, "springers": springers,
		"targets": targets, "firing": _ids_of(buildings, LEGAL_EAST), "emps": bursts, "strikes": strike_cells, "army": army,
		"covered": covered.size(), "centre": Vector2i((LEGAL_FROM.x + east_edge) / 2, LEGAL_FROM.y + LEGAL_HEIGHT)}


## The crowd past the limit (the header's): its plan for _crowd.
func _overflow_plan() -> Dictionary:
	var buildings := []
	for k: int in CROWD_DEFENCES:
		var cell := CROWD_CELL + Vector2i(3 * (k % 4), 3 * (k / 4))
		buildings.append({"id": buildings.size() + 1, "type": CROWD_DEFENCE, "level": 1, "cell": [cell.x, cell.y]})
	for k: int in CROWD_SHIELDS:
		var cell := CROWD_CELL + Vector2i(3 * k, 12)
		buildings.append({"id": buildings.size() + 1, "type": SHIELD, "level": 1, "cell": [cell.x, cell.y]})
	var guarded := buildings.size()
	var traps: Array[Vector2i] = []
	var springers: Array[String] = []
	for k: int in CROWD_TRAPS + CROWD_MINES:
		var cell := TRAP_ROW + Vector2i(3 * (k / 4), 3 * (k % 4))
		traps.append(cell)
		springers.append(UNIT)
		buildings.append({"id": buildings.size() + 1, "type": "grav_trap" if k < CROWD_TRAPS else "mega_mine", "level": 1,
			"cell": [cell.x, cell.y]})
	buildings.append({"id": buildings.size() + 1, "type": SILO, "level": 1, "cell": [FAR_CELL.x, FAR_CELL.y]})
	var strike_cells: Array[Vector2i] = []
	for k: int in CROWD_STRIKES:
		strike_cells.append(STRIKE_FROM + Vector2i(2 * (k % 8), -2 * (k / 8)))
	var targets: Array[Vector2i] = []
	return {"name": "the crowd", "shot": "crowd-emp-play", "legal": false, "buildings": buildings, "guarded": guarded,
		"traps": traps, "springers": springers, "targets": targets, "firing": PackedInt32Array(), "emps": EMP_CELLS,
		"strikes": strike_cells, "army": {UNIT: traps.size() + 1}, "covered": 0, "centre": CROWD_CELL + Vector2i(8, 8)}


## The ids in `buildings` of the types in `types`.
func _ids_of(buildings: Array, types: Array[String]) -> PackedInt32Array:
	var ids := PackedInt32Array()
	for building: Dictionary in buildings:
		if types.has(str(building["type"])):
			ids.append(int(building["id"]))
	return ids


## The ground rings' pool under a crowd's `plan` (the header's): its targets deployed first and,
## once the plan's firing defences have a target each, in one frame its EMP Bursts and its Orbital
## Strikes cast and a unit deployed on each trap; then held CROWD_TICKS. The legal crowd refuses no
## ground ring and no beam; past the limit nothing errors, the oldest rings stay and the newest are
## refused; either way the frame stays inside the Cost ceilings. Returns the most ground rings live.
func _crowd(main: MainScript, plan: Dictionary) -> int:
	var legal: bool = plan["legal"]
	var name: String = plan["name"]
	var guarded: int = plan["guarded"]
	var traps: Array[Vector2i] = plan["traps"]
	var springers: Array[String] = plan["springers"]
	var strike_cells: Array[Vector2i] = plan["strikes"]
	var emps: Array[Vector2i] = plan["emps"]
	var strikes := strike_cells.size()
	var abilities := {}
	if emps.size() > 0:
		abilities["emp_burst"] = emps.size()
	if strikes > 0:
		abilities["orbital_strike"] = strikes
	if not _open(main, plan["buildings"], plan["army"], abilities):
		return 0
	var view: BattleView = main.battle
	var rings := view.effects._ground_rings
	frame_world(main, PLAY_ZOOM, view.field.cell_to_world(plan["centre"], 1))
	var viewport_rid := main.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
	await frames(2)
	var targets: Array[Vector2i] = plan["targets"]
	if not targets.is_empty():
		var ahead: Array[Dictionary] = []
		for cell: Vector2i in targets:
			ahead.append({"op": "deploy", "tick": view.sim.tick + 1, "unit": UNIT, "cell": [cell.x, cell.y]})
		view.script_commands(ahead)
		var firing: PackedInt32Array = plan["firing"]
		var aimed := func() -> bool:
			for id: int in firing:
				if view.sim.building_target(id) == 0:
					return false
			return true
		await _until(view, aimed)
		check(aimed.call(), "%s: its mortars and its cannon have targets before the window (%d)" % [name, firing.size()])
	for cell: Vector2i in emps:
		check(view.cast("emp_burst", cell) == "", "an EMP burst is cast on %s at %s" % [name, cell])
	var deploys: Array[Dictionary] = []
	for k: int in traps.size():
		deploys.append({"op": "deploy", "tick": view.sim.tick + 1, "unit": springers[k], "cell": [traps[k].x, traps[k].y]})
	view.script_commands(deploys)
	var spots: Array[Vector3] = []
	for k: int in strikes:
		spots.append(view.field.cell_to_world(strike_cells[k], 1))
		check(view.cast("orbital_strike", strike_cells[k]) == "", "strike %d is cast round %s" % [k, name])
	var most := 0
	var beams_peak := 0
	var disabled := 0
	var peak := {"draws": 0, "primitives": 0, "render": 0.0}
	var worst := {"draws": 0, "primitives": 0}
	# The render thread's CPU time is read a frame late (and some frames of a hidden window read 0),
	# so the peak's is the most over the SHOT_AFTER frames after it; the frames round the screenshot
	# (a stall of its own) are left out of the average.
	var peak_render := 0
	var render_sum := 0.0
	var render_frames := 0
	var slowest := 0.0
	var over := 0
	var skip := 0
	var first_kept := 0
	var last_kept := 0
	var freed := false
	var took := false
	var last_live := 0
	var limit := view.sim.tick + CROWD_TICKS
	# The screenshot comes SHOT_AFTER frames after the pool first fills, so the peak's own frame is
	# measured without it.
	var shoot_in := -1
	var shot := false
	while view.sim.tick < limit and not view.sim.is_over():
		await frames(1)
		var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var primitives := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var render := RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
		worst["draws"] = maxi(worst["draws"], draws)
		worst["primitives"] = maxi(worst["primitives"], primitives)
		if skip > 0:
			skip -= 1
		else:
			render_sum += render
			render_frames += 1
			slowest = maxf(slowest, render)
			if render > CROWD_RENDER_MS:
				over += 1
		if peak_render > 0:
			peak_render -= 1
			peak["render"] = maxf(peak["render"], render)
		var live := rings.count
		beams_peak = maxi(beams_peak, view.effects._beams.count)
		if live > most:
			most = live
			peak = {"draws": draws, "primitives": primitives, "render": 0.0}
			peak_render = SHOT_AFTER
			if not shot:
				shoot_in = SHOT_AFTER
			# The strikes' rings at the fullest: the first strike's and the last's.
			if strikes > 0:
				first_kept = _rings_at(rings, spots[0])
				last_kept = _rings_at(rings, spots[strikes - 1])
		# The count only rises when a ring is taken: once the full pool has freed, a rise is a new ring.
		if freed and live > last_live:
			took = true
		if most == BattleEffects.MAX_GROUND_RINGS and live < most:
			freed = true
		last_live = live
		var down := 0
		for b: int in range(1, guarded + 1):
			if view.is_shown_disabled(b):
				down += 1
		disabled = maxi(disabled, down)
		if shoot_in == 0:
			shot = true
			await screenshot(plan["shot"])
			skip = 3
		shoot_in -= 1
	say("%s: %d buildings shown disabled at most (%d under its bursts); %d ground rings live at most of %d, %d refused; %d beams live at most of %d; the first strike kept %d rings, the last %d"
		% [name, disabled, plan["covered"], most, BattleEffects.MAX_GROUND_RINGS, rings.dropped, beams_peak,
		BattleEffects.MAX_BEAMS, first_kept, last_kept])
	say("%s's refusals by list: fireballs %d, flashes %d, rings %d, sparks %d, puffs %d, glows %d, stuns %d, scorches %d; beams %d (shots %d)"
		% [name, view.effects._fireballs.dropped, view.effects._flashes.dropped, view.effects._rings.dropped,
		view.effects._sparks.dropped, view.effects._puffs.dropped, view.effects._glows.dropped, view.effects._stuns.dropped,
		view.effects._scorches.dropped, view.effects._beams.dropped, view.effects._beams.dropped_shots])
	var render_mean := render_sum / maxi(render_frames, 1)
	var cost := "%d draw calls, %d primitives, %.2f ms render CPU at the peak; over the hold at most %d draw calls and %d primitives, %.2f ms render CPU a frame on average over %d frames (ceilings %d, %d, %.1f ms)" % [
		peak["draws"], peak["primitives"], peak["render"], worst["draws"], worst["primitives"], render_mean, render_frames,
		CROWD_DRAWS, CROWD_PRIMITIVES, CROWD_RENDER_MS]
	say("%s's frame: %s" % [name, cost])
	say("%s's slowest frame: %.2f ms render CPU; %d of %d frames over %.1f ms" % [name, slowest, over, render_frames,
		CROWD_RENDER_MS])
	if legal:
		check(rings.dropped == 0 and view.effects._beams.dropped == 0,
			"%s refuses no ground ring (%d live at most of %d, %d refused) and no beam (%d at most of %d, %d refused)" % [name,
			most, BattleEffects.MAX_GROUND_RINGS, rings.dropped, beams_peak, BattleEffects.MAX_BEAMS, view.effects._beams.dropped])
	else:
		check(most == BattleEffects.MAX_GROUND_RINGS and rings.dropped > 0,
			"the crowd fills the ground rings' pool (%d of %d) and overflows it (%d refused) without an error" % [most,
			BattleEffects.MAX_GROUND_RINGS, rings.dropped])
		check(first_kept == 8 and last_kept < 8,
			"a full pool keeps the oldest rings and refuses the newest (the first strike kept %d of 8, the last %d)" % [first_kept,
			last_kept])
		check(freed and took, "the pool frees as the strikes land and takes new rings after (%s, %s)" % [freed, took])
	var sprung := 0
	for k: int in traps.size():
		if view.sim.is_destroyed(guarded + 1 + k):
			sprung += 1
	check(sprung == traps.size(), "%s's traps all sprang (%d of %d)" % [name, sprung, traps.size()])
	check(view.effects._stuns.dropped == 0, "%s drops no stun crackle (%d)" % [name, view.effects._stuns.dropped])
	if not emps.is_empty():
		check(disabled > 0, "%s's bursts disabled some of it (%d)" % [name, disabled])
	if not harness.headless:
		check(worst["draws"] <= CROWD_DRAWS and worst["primitives"] <= CROWD_PRIMITIVES and render_mean <= CROWD_RENDER_MS,
			"%s's frame stays inside the Cost ceilings: %s" % [name, cost])
		check(over <= 1, "%s has at most one frame over %.1f ms render CPU, the first-use compile frame (%d)" % [name,
			CROWD_RENDER_MS, over])
	RenderingServer.viewport_set_measure_render_time(viewport_rid, false)
	await _leave(main)
	return most


## One grav trap catching PULL_CROWD rangers deployed on it at once beside two ion beams and three
## railguns (PULL_DEFENCES), watched PULL_FRAMES frames: its pulls (BattleEffects.MAX_PULLS at once)
## must never make the beam pool refuse a defence's shot.
func _pull_crowd(main: MainScript) -> void:
	var buildings := [{"id": 1, "type": "grav_trap", "level": 1, "cell": [PULL_CELL.x, PULL_CELL.y]}]
	var id := 2
	for type: String in PULL_DEFENCES:
		for cell: Vector2i in PULL_DEFENCES[type]:
			buildings.append({"id": id, "type": type, "level": 1, "cell": [cell.x, cell.y]})
			id += 1
	buildings.append({"id": id, "type": SILO, "level": 1, "cell": [FAR_CELL.x, FAR_CELL.y]})
	if not _open(main, buildings, {"ranger": PULL_CROWD + 1}, {}):
		return
	var view: BattleView = main.battle
	var deploys: Array[Dictionary] = []
	for k: int in PULL_CROWD:
		deploys.append({"op": "deploy", "tick": view.sim.tick + 1, "unit": "ranger", "cell": [PULL_CELL.x, PULL_CELL.y]})
	view.script_commands(deploys)
	var most := 0
	var pulls := 0
	for f: int in PULL_FRAMES:
		await frames(1)
		var live := view.effects._beams
		most = maxi(most, live.count)
		var now := 0
		for i: int in live.count:
			now += live.follows[i]
		pulls = maxi(pulls, now)
	var beams := view.effects._beams
	say("the pull: %d rangers on one grav trap (sprung %s), %d beams live at most, %d of them pulls; %d refused, %d of them shots"
		% [PULL_CROWD, view.sim.is_destroyed(1), most, pulls, beams.dropped, beams.dropped_shots])
	check(view.sim.is_destroyed(1) and pulls <= BattleEffects.MAX_PULLS and beams.dropped_shots == 0,
		"a grav trap catching %d rangers draws at most %d pulls (%d) and the beam pool refuses no shot (%d)" % [PULL_CROWD,
		BattleEffects.MAX_PULLS, pulls, beams.dropped_shots])
	await _leave(main)


## How many of `rings`' live entries stand on `spot`'s ground spot (x and z).
func _rings_at(rings: BattleEffects.Timed, spot: Vector3) -> int:
	var found := 0
	for i: int in rings.count:
		if absf(rings.at[i].x - spot.x) < 0.01 and absf(rings.at[i].z - spot.z) < 0.01:
			found += 1
	return found


## Opens a practice battle of `buildings` against `army` (level 1) bringing `abilities`, its HUD
## hidden and no unit selected; false if it is refused. Each army brings one unit more than the
## scenario deploys, so the battle does not end when the deployed fall.
func _open(main: MainScript, buildings: Array, army: Dictionary, abilities: Dictionary) -> bool:
	var setup := {
		"seed": SEED,
		"attacker": {"army": army, "unit_levels": {}, "abilities": abilities, "ability_levels": {}},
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
	if not view.sim.is_over():
		view.surrender()
	await frames(2)
	view.leave()
	await frames(2)
	check(main.battle == null, "the battle was left")


## Waits a frame at a time until `done` holds, the battle ends or WAIT_TICKS pass.
func _until(view: BattleView, done: Callable) -> void:
	var limit := view.sim.tick + WAIT_TICKS
	while not done.call() and not view.sim.is_over() and view.sim.tick < limit:
		await frames(1)
