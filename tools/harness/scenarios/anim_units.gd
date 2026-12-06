extends HarnessScenario
## The units' animation as frame strips (docs/reference/battle-view.md, **Units**), for the
## animation audit: every unit type in the catalog's order, each in a battle of its own opened
## through main.open_battle (a practice battle: nothing applied), one unit at LEVEL against one
## target, a Metal Silo at TARGET_LEVEL (its sturdiest, so it stands through every strip) on
## TARGET_CELL. The unit is deployed through
## BattleView.deploy (no touch) on the cell up and to the screen's right of the target, beyond its
## reach by WALK_UNITS or WALK_SECONDS of its speed, whichever is more, so it walks or flies across
## the screen through every strip of its approach before it fires.
##
## First every effect a unit's shot, hit or death draws is drawn once off the screen (_warm), so the
## shaders they need are compiled before any strip: a first blast compiled inside a strip held a
## frame 300 ms.
##
## The battle HUD is hidden. Strips, each logged with its camera size: "<unit>-move" (MOVE_FRAMES at
## MOVE_STEP_MS), framed on the unit where it will be half-way through the strip, at its MOVE_ZOOM,
## or for the infantry (INFANTRY) cropped to the centre half of the window at a view INFANTRY_VIEW
## high; "<unit>-fire" (FIRE_FRAMES at FIRE_STEP_MS), framed with frame_span on the unit and its
## target's middle (FIRE_MARGIN, at least FIRE_MIN; cropped for the infantry), starting
## FIRE_LEAD_MS before its second shot.
##
## Close strips, cropped, at CLOSE_ZOOM times the model's height (camera size 3 to 6), for the
## limbs: "<unit>-close-bank" for a hovering type (BANKERS), "<unit>-close-turn" for any other, from
## its deploy, where it turns about 90 degrees onto its course (CLOSE_FRAMES at CLOSE_STEP_MS);
## "<unit>-close-move" after the settle, framed on the middle of its path, over two of its steps
## (CLOSE_FRAMES, the step two steps' time over them, CLOSE_STEP_MS at least, CLOSE_MOVE_STEP_MS at
## most), before the wide move strip; "<unit>-close-stop", the move-to-fire transition, from
## STOP_LEAD seconds before its first hit to after it (STOP_FRAMES at STOP_STEP_MS), framed on where
## it stops: the battle is first run once to that hit (_first_hit, the sim being deterministic, it
## comes on the same tick again), so the strip starts on time (the breacher's
## "breacher-close-charge": its run-in, its
## dive and its blast, CHARGE_FRAMES at CHARGE_STEP_MS, in place of a fire strip, since it blows
## itself up on its first blow); "<unit>-close-fire" after the wide fire strip, from just before a
## shot, over two shots (CLOSE_FIRE_FRAMES, the step two shots' time over them, CLOSE_FIRE_STEP_MS
## at most), but for a recoiling type (KICKERS), whose kick and return a slow step would miss, one
## shot at DEATH_CLOSE_FRAMES and DEATH_CLOSE_STEP_MS; and "<unit>-close-death"
## (DEATH_CLOSE_FRAMES at DEATH_CLOSE_STEP_MS), staged on the unit attacking in place (framed lower
## and wider by its lowest point's height as drawn, so a falling aircraft stays in the tile) through
## BattleUnits.die (the view's death; the sim's unit lives on, unseen).
##
## Then the effects lane's block, for every unit type: "<unit>-impact" (IMPACT_FRAMES at
## IMPACT_STEP_MS), a close strip (IMPACT_VIEW across, cropped) on the near side of the target as
## the unit's second shot leaves and lands (its projectile, its impact; the brawler's punch, the
## breacher's charge). Then for each type with a weapon on either side (TWIN_FRONT)
## "<unit>-close-twin": a battle of its own, the unit deployed up the screen of the target so it
## fires three-quarters towards the camera, its close strip over two shots (TWIN_FRAMES, the step
## two shots' time over them), so both sides' kicks and muzzles show. Then for every type
## "<unit>-hit" (HIT_FRAMES at HIT_STEP_MS), close on the unit attacking a level 1 Railgun
## (HIT_TURRET_LEVEL, which hits ground and air but takes several shots to kill anything) from just
## after its first hit, so a hit it survives shows; and "<unit>-death" (DEATH_FRAMES at
## DEATH_STEP_MS): the unit walks or flies on two Railguns (DEATH_TURRET at DEATH_TURRET_LEVEL,
## which hit ground and air) and is shot down, the battle run at WAIT_SPEED until one shot is left in
## it and a railgun has it as its target; the strip, close on the unit (DEATH_VIEW, cropped), starts
## then, and the ticks it ran over are logged beside the tick the unit died on: the sim's death, so
## its effects (BattleView, the weapon record's) show.
##
## Then one type of each class above the Base tier (TIERED, at its top level):
## "<unit>-L<level>-close-move" and "<unit>-L<level>-close-fire", as at level 1. Last the play
## camera (_squad): a mixed squad of every type (SQUAD) against a small defended base (two laser
## turrets and a railgun round the silo), framed on the squad's middle, "squad-walk-24",
## "squad-fight-24" and "squad-deaths-24" at the start zoom and "squad-walk-10" and
## "squad-fight-10" at the closest a player zooms, each cropped to the centre half of the window, so
## a unit is as many pixels tall as the player sees it.
##
## Checks: each battle opens, the unit moves in its move strip, fires (its target's hull drops, or
## the breacher is gone), hits in its impact strip and each death strip's unit is shot down; a
## hovering type banks as it turns, a ground type turns at least TURN_SEEN in its turn strip, every
## type that fires has fired by the end of its stop strip, a twin-weaponed type's shots alternate
## sides (its drawn state's parity) in its fire and its twin strip, a unit is hit in its hit strip,
## a staged death is no longer drawn after its death's seconds, and the squad walks and fights.
## Headless the strips are skipped and the checks still run. Each battle is ended (surrender) and
## left before the next. Long: run it with `--timeout 900`.

const LEVEL := 1
const SEED := 20261024
const TARGET := "metal_silo"
const TARGET_LEVEL := 10
const TARGET_CELL := Vector2i(22, 22)
## Field units beyond its reach the unit starts, at least, and seconds of its speed at least, so it
## moves through every strip of its approach.
const WALK_UNITS := 4000
const WALK_SECONDS := 5.0
## Ticks after the deploy before the move strip: the heading turned and the gait eased in.
const SETTLE_TICKS := 6
const MOVE_FRAMES := 8
const MOVE_STEP_MS := 100
const FIRE_FRAMES := 8
const FIRE_STEP_MS := 50
const FIRE_LEAD_MS := 100
## Camera sizes: a unit alone, by its size (MOVE_ZOOM, UNIT_ZOOM for one not listed), so it
## fills about a sixth of the frame's height; the infantry, cropped, and the height of the view
## its tile shows; the margin round a unit and its target in a fire strip and the least view.
const MOVE_ZOOM := {"titan": 7.0, "gunship": 6.0, "bomber": 6.0, "siege_walker": 5.0, "hover_tank": 5.0}
const UNIT_ZOOM := 4.0
const INFANTRY: Array[String] = ["ranger", "breacher", "jet_trooper", "brawler"]
const INFANTRY_VIEW := 2.5
const FIRE_MARGIN := 1.5
const FIRE_MIN := 4.5
## The death strips' killer (it hits ground and air, hard enough to end a titan inside WAIT_TICKS),
## their frames and the least view, and the speed the battle runs at while a strip waits.
const DEATH_TURRET := "railgun"
const DEATH_TURRET_LEVEL := 7
const DEATH_FRAMES := 16
const DEATH_STEP_MS := 80
const DEATH_VIEW := 3.5
## The battle's step a frame (seconds of battle) for the skimmer killed as its shot is held
## (_shot_as_it_dies): the phone's frame rate.
const SHOT_STEP := 1.0 / 60.0
const WAIT_SPEED := 2
## The hit strips: the turret's level (20 a shot, every 0.4 s), the frames and their step.
const HIT_TURRET_LEVEL := 1
const HIT_FRAMES := 16
const HIT_STEP_MS := 40
## The impact strips: frames, step and the least view.
const IMPACT_FRAMES := 14
const IMPACT_STEP_MS := 70
const IMPACT_VIEW := 3.0
## How close the self-destructing unit is to its reach when its impact strip starts, field units.
const CHARGE_UNITS := 120
## The close strips: the camera's size per unit of the model's height (cropped to its centre
## half), and its least and most; the frames and their steps.
const CLOSE_ZOOM := 2.4
const CLOSE_MIN := 3.0
const CLOSE_MAX := 6.0
const CLOSE_FRAMES := 12
const CLOSE_STEP_MS := 60
const CLOSE_MOVE_STEP_MS := 250
const CLOSE_FIRE_FRAMES := 16
const CLOSE_FIRE_STEP_MS := 320
## The move-to-fire strip: how long before its first hit it starts, its frames and step; the
## breacher's charge strip, its frames and step; the speed its first hit is found at.
const STOP_LEAD := 0.6
const STOP_FRAMES := 20
const STOP_STEP_MS := 100
const CHARGE_FRAMES := 20
const CHARGE_STEP_MS := 50
const FIND_SPEED := 4
## The types whose shots kick a gun back (Rig.AIM's kick, the slides).
const KICKERS: Array[String] = ["ranger", "siege_walker", "hover_tank", "titan"]
const DEATH_CLOSE_FRAMES := 12
const DEATH_CLOSE_STEP_MS := 70
## The hovering types, which bank, and the least bank (radians) a turn onto its course must show;
## the least turn (radians) a ground type's turn strip must show.
const BANKERS: Array[String] = ["jet_trooper", "skimmer", "hover_tank", "gunship", "bomber"]
const BANK_SEEN := 0.1
const TURN_SEEN := 0.5
## The share of its turn a type's turn time is measured to, and how much longer the titan must take
## than the ranger.
const TURN_SHARE := 0.8
const TURN_HEAVIER := 2.0
## The player's view of a unit firing (_play_view): deployed down the screen of the silo, so it fires
## away from the camera, at the start zoom and the closest, PLAY_FRAMES at PLAY_STEP_MS.
const PLAY_VIEW: Array[String] = ["ranger", "dune_runner", "gunship"]
const PLAY_FRAMES := 16
const PLAY_STEP_MS := 40
## The breachers' bunch (_bunch): BUNCH breachers deployed a tick apart on a short wall, BUNCH_WALL
## cells long in front of the silo; a walking breacher drawn pitched (its up's y under BUNCH_UPRIGHT)
## longer than a dive and its rise is a failure, as is a breacher that dies without a death drawn.
const BUNCH := 8
const BUNCH_WALL := 3
const BUNCH_UPRIGHT := 0.8
## How many breachers that gave up a dive the harness kills (BattleUnits.die and the view's death),
## so the death after a given-up dive is tested every run: as many as the bunch at BUNCH_STEP sees
## getting up, the same in every run, headless or rendered; the bunch strip's frames, from the first
## dive.
const BUNCH_FORCED := 2
const BUNCH_FRAMES := 24
## The bunch's battle step a frame (seconds of battle): the phone's frame rate, and the others it is
## run again at, for the charges alone; its strip's step; and how far from a killed breacher's body
## its dust must stand (its puffs are thrown within POOF_SIZE of it).
const BUNCH_STEP := 1.0 / 60.0
const BUNCH_STEPS: Array[float] = [1.0 / 30.0, 1.0 / 90.0, 1.0 / 120.0, 1.0 / 144.0, 1.0 / 240.0]
## The bunch's changing steps, each frame's in turn: a hitch (BUNCH_HITCH a frame once every
## BUNCH_HITCH_EVERY frames, BUNCH_STEP between) and an uneven run of steps (BUNCH_UNEVEN).
const BUNCH_HITCH := 0.2
const BUNCH_HITCH_EVERY := 50
const BUNCH_UNEVEN: Array[float] = [0.016, 0.06, 0.016, 0.07, 0.016, 0.08]
## The breachers' crowd (the bunch's `crowded` layout, the reviewer's): CROWD breachers one a tick on
## a wall CROWD_SILOS silos long with two laser turrets and a grav trap beyond it, where some reach
## their wall's face with no blow to come and stand at it.
const CROWD := 40
const CROWD_SILOS := 3
const CROWD_SEED := 777
const BUNCH_STRIP_STEP := 0.06
const BUNCH_DUST_REACH := 0.4
## The types with a weapon on each side whose rig takes turns (the brawler's punches, the walkers'
## recoils), by the parity in their drawn state.
const TWINS: Array[String] = ["brawler", "siege_walker", "titan"]
## The types with twin guns shot from the front (their twin strip), its frames.
const TWIN_FRONT: Array[String] = ["dune_runner", "siege_walker", "titan", "gunship"]
const TWIN_FRAMES := 16
## The types that close in to attack, whose close fire strip would stand in the silo's shadow on
## the screen's right: deployed on its lit side instead.
const LIT_SIDE: Array[String] = ["brawler"]
## One type of each class (a figure, a walker, a machine, an aircraft) shot again at its top level,
## above the Base tier.
const TIERED := {"ranger": 8, "titan": 4, "hover_tank": 6, "gunship": 6}
## The squad at the play camera: how many of each type, deployed by script from SQUAD_CELL along a
## row, one a tick; the defences round the silo; the strips' frames and steps.
const SQUAD := {"ranger": 6, "breacher": 2, "jet_trooper": 2, "brawler": 3, "dune_runner": 2, "skimmer": 2,
	"siege_walker": 1, "hover_tank": 1, "titan": 1, "gunship": 1, "bomber": 1}
const SQUAD_CELL := Vector2i(34, 8)
const SQUAD_WALK_TICK := 50
const SQUAD_FRAMES := 12
const SQUAD_STEP_MS := 100
## The longest wait for any one moment, in ticks (a minute of battle).
const WAIT_TICKS := 1200

var _catalog: Catalog
## Per type, how long its turn onto its course took (_turn), for the heavy-turn check.
var _turn_seconds: Dictionary[String, float] = {}


func run(main: MainScript) -> void:
	_catalog = main.catalog
	var types := _catalog.unit_types()
	check(types.size() == 11, "the catalog has eleven unit types (%d)" % types.size())
	await _warm(main)
	for unit: String in types:
		await _move_and_fire(main, unit, LEVEL, true)
	for unit: String in types:
		await _impact(main, unit)
	for unit: String in TWIN_FRONT:
		await _twin(main, unit)
	for unit: String in types:
		await _hit(main, unit)
	for unit: String in types:
		await _death(main, unit)
	await _shot_as_it_dies(main)
	for unit: String in TIERED:
		await _move_and_fire(main, unit, int(TIERED[unit]), false)
	check(_turn_seconds.has("titan") and _turn_seconds.has("ranger") and float(_turn_seconds["titan"])
		>= TURN_HEAVIER * float(_turn_seconds["ranger"]), "the titan turns slower than the ranger (%.2f s against %.2f s)"
		% [float(_turn_seconds.get("titan", -1.0)), float(_turn_seconds.get("ranger", -1.0))])
	for unit: String in PLAY_VIEW:
		await _play_view(main, unit)
	await _bunch(main, [BUNCH_STEP], "at a %.1f ms step" % (BUNCH_STEP * 1000.0), true)
	for step: float in BUNCH_STEPS:
		await _bunch(main, [step], "at a %.1f ms step" % (step * 1000.0), false)
	var hitched: Array[float] = []
	for k: int in BUNCH_HITCH_EVERY:
		hitched.append(BUNCH_HITCH if k == BUNCH_HITCH_EVERY / 2 else BUNCH_STEP)
	for crowded: bool in [false, true]:
		var tag := " (the crowd)" if crowded else ""
		if crowded:
			await _bunch(main, [BUNCH_STEP], "at a %.1f ms step%s" % [BUNCH_STEP * 1000.0, tag], false, true)
		await _bunch(main, hitched, "with a %.0f ms hitch every %d frames%s" % [BUNCH_HITCH * 1000.0, BUNCH_HITCH_EVERY, tag],
			false, crowded)
		await _bunch(main, BUNCH_UNEVEN, "at uneven steps%s" % tag, false, crowded)
	await _squad(main)


## Draws every effect a unit's shot, landing or death makes once, off the screen, in a battle of its
## own, so their shaders are compiled before the strips.
func _warm(main: MainScript) -> void:
	var target := {"id": 1, "type": TARGET, "level": TARGET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y]}
	if not _open(main, [target], "ranger"):
		return
	var view: BattleView = main.battle
	var at := view.building_centre(1) + Vector3(0.0, 0.5, 0.0)
	var now := view.clock()
	for size: int in 3:
		view.effects.blast(at, 0.6 + 0.4 * size, size, now, true)
	for unit: String in _catalog.unit_types():
		var weapon := Weapons.of(unit)
		view.effects.land(weapon, at, 1.0, now)
		view.effects.fire(weapon, at + Vector3(2.0, 0.5, 2.0), at, 1, 0, 0.5, now, true)
	view.effects.puff(at, 0.3, Weapons.DUST, now, 0.6, 0.3)
	view.effects.debris(at, 4, 0.5, 0.1, now, MaterialKit.WALL, MaterialKit.HULL_DARK)
	frame_world(main, 8.0, at)
	await frames(20)
	await _leave(main)


## One `unit` at `level` against the target. With `full`: its turn or bank strip, its close move,
## move, stop (or charge) and fire strips, then its close fire and staged death; without, only its
## close move and close fire, named for its level.
func _move_and_fire(main: MainScript, unit: String, level: int, full: bool) -> void:
	var size := _catalog.size_of(TARGET)
	var target := {"id": 1, "type": TARGET, "level": TARGET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y]}
	if not _open(main, [target], unit, level):
		return
	var view: BattleView = main.battle
	var tag := unit if full else "%s-L%d" % [unit, level]
	var reach := int(_catalog.unit_level_stats(unit, level).get("range_units", 0))
	var walk := maxi(WALK_UNITS, int(_catalog.unit_speed(unit) * WALK_SECONDS))
	var cell := _start_cell(reach + walk, size, LIT_SIDE.has(unit))
	var hit_tick := 0
	if full:
		hit_tick = await _first_hit(main, unit, level, cell, [target])
		if not _open(main, [target], unit, level):
			return
		view = main.battle
	check(view.deploy(unit, cell) == "", "%s deployed on %s" % [tag, cell])
	var close := _close_zoom(unit)
	if full:
		await _turn(main, unit, close)
	await _until(view, func() -> bool: return view.sim.tick >= SETTLE_TICKS)
	var crop := INFANTRY.has(unit)
	var speed := _catalog.unit_speed(unit) / 1000.0
	var close_from := view.units.aim_point(1)
	var close_goal := view.building_centre(1)
	var close_heading := Vector3(close_goal.x - close_from.x, 0.0, close_goal.z - close_from.z).normalized()
	var step := clampi(roundi(2.0 * view.units.stride(1) / speed * 1000.0 / CLOSE_FRAMES), CLOSE_STEP_MS,
		CLOSE_MOVE_STEP_MS)
	var close_travel := speed * CLOSE_FRAMES * step / 1000.0
	frame_world(main, close, close_from + close_heading * close_travel * 0.5)
	var from := view.sim.unit_position(1)
	await strip("%s-close-move" % tag, CLOSE_FRAMES, step, true)
	if full:
		var zoom: float = INFANTRY_VIEW * 2.0 if crop else MOVE_ZOOM.get(unit, UNIT_ZOOM)
		var at := view.units.aim_point(1)
		var goal := view.building_centre(1)
		var heading := Vector3(goal.x - at.x, 0.0, goal.z - at.z).normalized()
		var travel := speed * MOVE_FRAMES * MOVE_STEP_MS / 1000.0
		frame_world(main, zoom, at + heading * travel * 0.5)
		await strip("%s-move" % unit, MOVE_FRAMES, MOVE_STEP_MS, crop)
	await _until(view, func() -> bool: return view.sim.unit_position(1) != from)
	check(view.sim.unit_position(1) != from, "%s moved (from %s to %s)" % [tag, from, view.sim.unit_position(1)])

	var rect := Rect2i(TARGET_CELL * 1000, Vector2i.ONE * size * 1000)
	var hull := view.sim.building_hp(1)
	if full:
		await _stop(main, unit, close, hit_tick)
		if _catalog.unit_self_destructs(unit):
			await _until(view, func() -> bool: return view.sim.building_hp(1) < hull)
			check(view.sim.building_hp(1) < hull, "%s hit the %s (hull %d of %d)" % [unit, TARGET,
				view.sim.building_hp(1), hull])
			await _leave(main)
			return
		# The fire strip, started before its second shot.
		await _until(view, func() -> bool: return view.sim.unit_state(1) == BattleArmy.ATTACKING)
		await _until(view, func() -> bool: return view.sim.army.cooldown[0] > FIRE_LEAD_MS)
		await _until(view, func() -> bool: return view.sim.army.cooldown[0] <= FIRE_LEAD_MS)
		var at := view.units.aim_point(1)
		var goal := view.building_centre(1) + Vector3(0.0, 0.6, 0.0)
		frame_span(main, at, goal, FIRE_MARGIN, FIRE_MIN, crop)
		await strip("%s-fire" % unit, FIRE_FRAMES, FIRE_STEP_MS, crop)
	await _until(view, func() -> bool: return view.sim.building_hp(1) < hull)
	check(view.sim.building_hp(1) < hull, "%s hit the %s (hull %d of %d)" % [tag, TARGET, view.sim.building_hp(1), hull])
	await _close_fire_and_death(main, unit, close, level, tag, full)
	await _leave(main)


## The camera size a close strip of `unit` is framed at: CLOSE_ZOOM times its model's height.
func _close_zoom(unit: String) -> float:
	return clampf(CLOSE_ZOOM * UnitModels.meshes(unit, Parts.Tier.BASE).body.get_aabb().size.y, CLOSE_MIN, CLOSE_MAX)


## `unit`'s turn from its deploy onto its course, framed at `close`: "<unit>-close-bank" for a
## hovering type, checked to bank; "<unit>-close-turn" for any other, checked to turn.
func _turn(main: MainScript, unit: String, close: float) -> void:
	var view: BattleView = main.battle
	await _until(view, func() -> bool: return view.units.drawn() > 0)
	var start := view.units.aim_point(1)
	var aim := view.building_centre(1)
	var course := Vector3(aim.x - start.x, 0.0, aim.z - start.z).normalized()
	frame_world(main, close, start + course * _catalog.unit_speed(unit) / 1000.0 * CLOSE_FRAMES * CLOSE_STEP_MS / 2000.0)
	var banked := [0.0]
	var turned := [0.0]
	var started := view.clock()
	var samples := PackedVector2Array()
	var watch := func() -> void:
		banked[0] = maxf(banked[0], absf(view.units.drawn_state(1).r - Rig.BANK_BASE))
		var now := view.units.drawn_transform(1).basis.z
		var off := absf(angle_difference(BattleUnits.DEPLOY_YAW, atan2(now.x, now.z)))
		turned[0] = maxf(turned[0], off)
		samples.append(Vector2(view.clock() - started, off))
	main.get_tree().process_frame.connect(watch)
	var until := view.clock() + CLOSE_FRAMES * CLOSE_STEP_MS / 1000.0
	var banks := BANKERS.has(unit)
	await strip("%s-close-%s" % [unit, "bank" if banks else "turn"], CLOSE_FRAMES, CLOSE_STEP_MS, true)
	await _until(view, func() -> bool: return view.clock() >= until)
	main.get_tree().process_frame.disconnect(watch)
	if banks:
		check(banked[0] >= BANK_SEEN, "%s banked into its turn (%.2f radians at most)" % [unit, banked[0]])
	else:
		check(turned[0] >= TURN_SEEN, "%s turned onto its course (%.2f radians)" % [unit, turned[0]])
	# How long it took to turn TURN_SHARE of the way (UM-12: a heavy type turns slower).
	for sample: Vector2 in samples:
		if sample.y >= turned[0] * TURN_SHARE:
			_turn_seconds[unit] = sample.x
			break
	say("%s turned %.0f%% of its %.2f radians in %.2f s" % [unit, TURN_SHARE * 100.0, turned[0],
		float(_turn_seconds.get(unit, -1.0))])


## The tick of `unit`'s (at `level`) first hit on the target deployed on `cell` among `buildings`,
## found by running the battle once at FIND_SPEED, then leaving it; 0 if it never comes.
func _first_hit(main: MainScript, unit: String, level: int, cell: Vector2i, buildings: Array) -> int:
	var view: BattleView = main.battle
	view.deploy(unit, cell)
	view.speed = FIND_SPEED
	var hull := view.sim.building_hp(1)
	await _until(view, func() -> bool: return view.sim.building_hp(1) < hull)
	var tick := view.sim.tick if view.sim.building_hp(1) < hull else 0
	await _leave(main)
	return tick


## `unit` stopping to fire: from STOP_LEAD seconds before its first hit, on `hit_tick`, framed at
## `close` on where it will stop, to after it; the breacher's run-in, dive and blast
## ("breacher-close-charge").
func _stop(main: MainScript, unit: String, close: float, hit_tick: int) -> void:
	var view: BattleView = main.battle
	var lead_ticks := roundi(STOP_LEAD / BattleView.TICK_SECONDS)
	await _until(view, func() -> bool: return view.sim.tick >= hit_tick - lead_ticks)
	var lead := _catalog.unit_speed(unit) * STOP_LEAD
	var at := view.units.aim_point(1)
	var goal := view.building_centre(1)
	var heading := Vector3(goal.x - at.x, 0.0, goal.z - at.z).normalized()
	var hull := view.sim.building_hp(1)
	var charges := _catalog.unit_self_destructs(unit)
	if charges:
		frame_span(main, at + heading * lead / 2000.0, at + heading * (lead / 1000.0 + 1.0), 0.8, close * 0.5, true)
		await strip("%s-close-charge" % unit, CHARGE_FRAMES, CHARGE_STEP_MS, true)
		await _until(view, func() -> bool: return view.sim.unit_state(1) == BattleArmy.DEAD)
		await frames(2)
		var until := view.clock() + view.units.death_seconds(1)
		await _until(view, func() -> bool: return view.clock() >= until)
		await frames(2)
		check(view.units.drawn() == 0, "the breacher is gone after its charge (%d drawn)" % view.units.drawn())
		return
	frame_world(main, close * 1.25, at + heading * lead / 1000.0 * 0.6)
	var ends := view.clock() + STOP_FRAMES * STOP_STEP_MS / 1000.0
	var hit_at := [-1.0]
	var watch := func() -> void:
		if hit_at[0] < 0.0 and view.sim.building_hp(1) < hull:
			hit_at[0] = view.clock()
	main.get_tree().process_frame.connect(watch)
	await strip("%s-close-stop" % unit, STOP_FRAMES, STOP_STEP_MS, true)
	await _until(view, func() -> bool: return view.clock() >= ends)
	main.get_tree().process_frame.disconnect(watch)
	check(hit_at[0] >= 0.0 and hit_at[0] <= ends, "%s stopped and fired by the end of its stop strip (at %.2f s, the strip to %.2f s)"
		% [unit, hit_at[0], ends])


## The close fire strip of `unit` (at `level`, named by `tag`) attacking in place, over two shots,
## then with `full` its staged death, both framed at `close` on the unit.
func _close_fire_and_death(main: MainScript, unit: String, close: float, level: int, tag: String, full: bool) -> void:
	var view: BattleView = main.battle
	var fire_ms := int(_catalog.unit_level_stats(unit, level).get("fire_ms", 1000))
	var step := clampi(fire_ms * 2 / CLOSE_FIRE_FRAMES, CLOSE_STEP_MS, CLOSE_FIRE_STEP_MS)
	await _until(view, func() -> bool: return view.sim.army.cooldown[0] > FIRE_LEAD_MS)
	await _until(view, func() -> bool: return view.sim.army.cooldown[0] <= FIRE_LEAD_MS)
	frame_world(main, close, view.units.aim_point(1))
	var sides := [false, false]
	var watch := func() -> void:
		var state := view.units.drawn_state(1)
		if state.g < 0.0:
			sides[1 if state.r >= 2.0 else 0] = true
	main.get_tree().process_frame.connect(watch)
	if KICKERS.has(unit):
		await strip("%s-close-fire" % tag, DEATH_CLOSE_FRAMES, DEATH_CLOSE_STEP_MS, true)
	else:
		await strip("%s-close-fire" % tag, CLOSE_FIRE_FRAMES, step, true)
	if TWINS.has(unit):
		await _until(view, func() -> bool: return sides[0] and sides[1])
	main.get_tree().process_frame.disconnect(watch)
	if TWINS.has(unit):
		check(sides[0] and sides[1], "%s's shots alternate sides (left %s, right %s)" % [tag, sides[0], sides[1]])
	if not full:
		return
	var at := view.units.aim_point(1)
	var low := at.y - UnitModels.meshes(unit, Parts.Tier.BASE).body.get_aabb().size.y * 0.5
	frame_world(main, close + low, at - Vector3(0.0, low * 0.5, 0.0))
	view.units.die(1, view.clock())
	var shown := view.units.drawn()
	await strip("%s-close-death" % unit, DEATH_CLOSE_FRAMES, DEATH_CLOSE_STEP_MS, true)
	var until := view.clock() + view.units.death_seconds(1)
	await _until(view, func() -> bool: return view.clock() >= until)
	await frames(2)
	check(view.units.drawn() == shown - 1, "%s's staged death played out in %.2f s (%d drawn, %d before)"
		% [unit, view.units.death_seconds(1), view.units.drawn(), shown])


## `unit` firing as the player sees it: deployed down the screen of the silo, so it fires away from
## the camera; "<unit>-play-24" and "<unit>-play-10" (PLAY_FRAMES at PLAY_STEP_MS, cropped, so its
## pixels are the player's) from just before a shot.
func _play_view(main: MainScript, unit: String) -> void:
	var size := _catalog.size_of(TARGET)
	var target := {"id": 1, "type": TARGET, "level": TARGET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y]}
	if not _open(main, [target], unit):
		return
	var view: BattleView = main.battle
	var reach := int(_catalog.unit_level_stats(unit, LEVEL).get("range_units", 0))
	var steps := maxi(1, ceili((reach + 1000) / 1414.0))
	var cell := Vector2i(TARGET_CELL.x + size + steps, TARGET_CELL.y + size + steps)
	check(view.deploy(unit, cell) == "", "%s deployed down the screen of the %s on %s" % [unit, TARGET, cell])
	view.speed = WAIT_SPEED
	await _until(view, func() -> bool: return view.sim.unit_state(1) == BattleArmy.ATTACKING)
	view.speed = 1
	for zoom: float in [24.0, 10.0]:
		await _until(view, func() -> bool: return view.sim.army.cooldown[0] > FIRE_LEAD_MS)
		await _until(view, func() -> bool: return view.sim.army.cooldown[0] <= FIRE_LEAD_MS)
		frame_world(main, zoom, view.units.aim_point(1))
		await strip("%s-play-%d" % [unit, int(zoom)], PLAY_FRAMES, PLAY_STEP_MS, true)
	await _leave(main)


## BUNCH breachers deployed a tick apart on a short wall (BUNCH_WALL cells) before the silo, a laser
## turret shooting some of them down: those
## whose wall falls to another's charge give up their dives and get up. Every frame, a walking
## breacher drawn pitched (its up's y under BUNCH_UPRIGHT) is timed: none may stay so longer than a
## dive, its wait and its rise; every breacher that dies with no charge of its own plays a death
## (its drawn fade above 0); every charge that goes off was drawn pitched, at its dive's end, as its
## blow came (none popping upright to dive again); and the first BUNCH_FORCED breachers seen getting
## up from a given-up dive are killed by the harness, each checked to play its death and to throw
## its dust: the view marks the puffs thrown (its `_wrecked`) and Weapons.DUST puffs stand over its
## body (BUNCH_DUST_REACH); exactly BUNCH_FORCED must be seen. The whole battle runs on the battle's
## clock (BattleView.frame_step, each frame the next of `steps` in turn, `named` in its checks), so
## every frame shows the same seconds of battle headless and rendered: the view's give-ups, which it
## times by its own clock, and so the breachers the harness kills, are the same in every run. Every
## run also checks that no dive cuts short the rise from a dive given up on the same target. Run
## `asserted` at BUNCH_STEP, the phone's frame rate, with every check and "breacher-bunch"
## (BUNCH_FRAMES, 60 ms of battle apart, shot as _battle_strip does) framing the wall from the first
## dive; then again at each of BUNCH_STEPS, with a hitch and at uneven steps, with no strip, checked
## that no charge goes off upright, no walking breacher stays pitched, none vanishes and none dives
## again from a rise on the same target, so a charge's dive holds at any frame rate; and `crowded`,
## the breachers' crowd (CROWD), at BUNCH_STEP, with the hitch and at uneven steps.
func _bunch(main: MainScript, steps: Array[float], named: String, asserted: bool, crowded: bool = false) -> void:
	var size := _catalog.size_of(TARGET)
	var buildings: Array = []
	var count := BUNCH
	var seed := SEED
	if crowded:
		count = CROWD
		seed = CROWD_SEED
		var id := 1
		for k: int in CROWD_SILOS:
			buildings.append({"id": id, "type": TARGET, "level": TARGET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y + k * (size + 1)]})
			id += 1
		for k: int in CROWD_SILOS * (size + 1):
			buildings.append({"id": id, "type": "barrier_wall", "level": 1, "cell": [TARGET_CELL.x + size + 1, TARGET_CELL.y + k]})
			id += 1
		for row: int in [4, 10]:
			buildings.append({"id": id, "type": "laser_turret", "level": 3, "cell": [TARGET_CELL.x - 3, TARGET_CELL.y + row]})
			id += 1
		buildings.append({"id": id, "type": "grav_trap", "level": 1, "cell": [TARGET_CELL.x + size + 4, TARGET_CELL.y + 6]})
	else:
		buildings.append({"id": 1, "type": TARGET, "level": TARGET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y]})
		buildings.append({"id": 2 + BUNCH_WALL, "type": "laser_turret", "level": 3,
			"cell": [TARGET_CELL.x + size + 3, TARGET_CELL.y + 4]})
		for k: int in BUNCH_WALL:
			buildings.append({"id": 2 + k, "type": "barrier_wall", "level": 1,
				"cell": [TARGET_CELL.x + size + 1, TARGET_CELL.y + k]})
	var setup := {
		"seed": seed,
		"attacker": {"army": {"breacher": count + 1}, "unit_levels": {"breacher": LEVEL}, "abilities": {},
			"ability_levels": {}},
		"defender": {"buildings": buildings, "resources": {}},
		"commands": [],
	}
	var error := main.open_battle(setup, true)
	check(error == "", "the breachers' battle opens: '%s'" % error)
	if error != "":
		return
	main.battle_hud.visible = false
	main.battle.select_unit("")
	var view: BattleView = main.battle
	view.frame_step = steps[0]
	var commands: Array[Dictionary] = []
	for k: int in count:
		var cell := Vector2i(TARGET_CELL.x + size + 7, TARGET_CELL.y + (4 if crowded else 0) + k % 3)
		commands.append({"op": "deploy", "tick": k, "unit": "breacher", "cell": [cell.x, cell.y]})
	view.script_commands(commands)
	var limit := BattleUnits.CHARGE_DIVE + BattleUnits.CHARGE_WAIT + BattleUnits.CHARGE_RISE + 0.1
	var pitched_since: Dictionary[int, float] = {}
	var worst := [0.0]
	var died: Dictionary[int, bool] = {}
	var played: Dictionary[int, bool] = {}
	# Each charge that went off: the drawn up's y as its blow was read (the dive's end, not upright).
	var blows: Dictionary[int, float] = {}
	# Breachers that gave up a dive and are then killed, by the harness, before their next charge.
	var forced: Dictionary[int, bool] = {}
	var dusted: Dictionary[int, bool] = {}
	var dived := [false]
	# The frames so far and whether the strip holds the step; per breacher, its rise and dive as
	# last seen and the target of the dive it last gave up; dives begun from a rise on that target.
	var frame := [0, false]
	var last_rise: Dictionary[int, float] = {}
	var last_dive: Dictionary[int, float] = {}
	var gave_on: Dictionary[int, int] = {}
	var again := [0]
	var watch := func() -> void:
		if not frame[1]:
			view.frame_step = steps[frame[0] % steps.size()]
		frame[0] += 1
		for unit: int in range(1, view.sim.unit_count() + 1):
			var u := unit - 1
			var rise: float = view.units._rise_at[u]
			var dive: float = view.units._dive_at[u]
			if rise >= 0.0 and last_rise.get(unit, -1.0) < 0.0:
				gave_on[unit] = view.units._dive_for[u]
			if dive >= 0.0 and last_dive.get(unit, -1.0) < 0.0 and last_rise.get(unit, -1.0) >= 0.0 \
					and not view.units.charging(unit) and gave_on.get(unit, 0) == view.units._dive_for[u]:
				again[0] += 1
			last_rise[unit] = rise
			last_dive[unit] = dive
			var state := view.sim.unit_state(unit)
			var up := view.units.drawn_transform(unit).basis.y.normalized().y
			if forced.has(unit):
				if view.units.drawn_state(unit).a > 0.0:
					played[unit] = true
				if view._wrecked.has(unit) and _dust_over(view, unit):
					dusted[unit] = true
				continue
			if state == BattleArmy.DEAD:
				if not died.has(unit):
					died[unit] = view.units.charging(unit)
					if died[unit]:
						blows[unit] = up
				if view.units.drawn_state(unit).a > 0.0:
					played[unit] = true
				pitched_since.erase(unit)
				continue
			if up < BUNCH_UPRIGHT:
				dived[0] = true
			if view.units.rising(unit) and forced.size() < BUNCH_FORCED:
				forced[unit] = true
				view.units.die(unit, view.clock())
				view._death(unit)
				continue
			if state != BattleArmy.WALKING or up >= BUNCH_UPRIGHT:
				pitched_since.erase(unit)
			elif not pitched_since.has(unit):
				pitched_since[unit] = view.clock()
			else:
				worst[0] = maxf(worst[0], view.clock() - pitched_since[unit])
	main.get_tree().process_frame.connect(watch)
	await _until(view, func() -> bool: return dived[0])
	if asserted:
		frame_world(main, 6.0, Vector3(view.building_centre(2).x + 1.0, 0.4, view.building_centre(3).z))
		frame[1] = true
		view.frame_step = BUNCH_STRIP_STEP
		var started := Engine.get_process_frames()
		await strip("breacher-bunch", BUNCH_FRAMES, 1, true)
		while Engine.get_process_frames() - started < BUNCH_FRAMES + 2:
			await main.get_tree().process_frame
		frame[1] = false
	await _until(view, func() -> bool: return view.sim.army.alive == 0 and view.sim.army.left_total() <= 1)
	await frames(30)
	main.get_tree().process_frame.disconnect(watch)
	view.frame_step = 0.0
	var vanished := 0
	for unit: int in died:
		if not died[unit] and not played.has(unit):
			vanished += 1
	var upright := 0
	for unit: int in blows:
		if blows[unit] >= BUNCH_UPRIGHT:
			upright += 1
	var forced_ok := 0
	for unit: int in forced:
		if played.has(unit) and dusted.has(unit):
			forced_ok += 1
	var at := named
	say("breachers %s: %d died, %d by their own charge; the longest a walking one was drawn pitched %.2f s; %d killed after giving up a dive; %d dives again from a rise on the same target"
		% [at, died.size(), died.values().count(true), worst[0], forced.size(), again[0]])
	check(again[0] == 0, "no breacher dives again from its rise on the target it gave up %s (%d did)" % [at, again[0]])
	check(worst[0] <= limit, "no walking breacher stays drawn in a dive %s (%.2f s at most, %.2f allowed)" % [at, worst[0], limit])
	check(vanished == 0, "every breacher that dies without its charge plays its death %s (%d vanished)" % [at, vanished])
	check(blows.size() > 0 and upright == 0, "every charge goes off at its dive's end, not upright, %s (%d of %d charges drawn upright as their blow came)"
		% [at, upright, blows.size()])
	if asserted:
		check(forced.size() == BUNCH_FORCED and forced_ok == forced.size(),
			"a breacher killed after giving up a dive dies its death and throws its dust (%d of %d; %d needed)" % [forced_ok,
			forced.size(), BUNCH_FORCED])
	await _leave(main)


## Whether a Weapons.DUST puff stands within BUNCH_DUST_REACH of unit `unit`'s body (on the ground).
func _dust_over(view: BattleView, unit: int) -> bool:
	var puffs := view.effects._puffs
	var body := view.units.body_point(unit)
	for i: int in puffs.count:
		if puffs.color[i] == Weapons.DUST \
				and Vector2(puffs.at[i].x - body.x, puffs.at[i].z - body.z).length() <= BUNCH_DUST_REACH:
			return true
	return false


# --- The effects' strips -----------------------------------------------------------

## One `unit` against the target, from close by: its impact strip, close on the side of the target
## it hits, from just before its second shot.
func _impact(main: MainScript, unit: String) -> void:
	var size := _catalog.size_of(TARGET)
	var target := {"id": 1, "type": TARGET, "level": TARGET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y]}
	if not _open(main, [target], unit):
		return
	var view: BattleView = main.battle
	var reach := int(_catalog.unit_level_stats(unit, LEVEL).get("range_units", 0))
	check(view.deploy(unit, _start_cell(reach + 1000, size)) == "", "%s deployed by the %s" % [unit, TARGET])
	var hull := view.sim.building_hp(1)
	view.speed = WAIT_SPEED
	if _catalog.unit_self_destructs(unit):
		var rect := Rect2i(TARGET_CELL * 1000, Vector2i.ONE * size * 1000)
		await _until(view, func() -> bool: return view.sim.unit_state(1) == BattleArmy.WALKING)
		await _until(view, func() -> bool:
			return _gap(view.sim.unit_position(1), rect) <= reach + CHARGE_UNITS or view.sim.unit_state(1) != BattleArmy.WALKING)
	else:
		await _until(view, func() -> bool: return view.sim.unit_state(1) == BattleArmy.ATTACKING)
		hull = view.sim.building_hp(1)
		await _until(view, func() -> bool: return view.sim.army.cooldown[0] > FIRE_LEAD_MS)
		await _until(view, func() -> bool: return view.sim.army.cooldown[0] <= FIRE_LEAD_MS * 2)
	view.speed = 1
	var at := view.units.aim_point(1)
	var centre := view.building_centre(1) + Vector3(0.0, 0.6, 0.0)
	var side := centre + (Vector3(at.x, centre.y, at.z) - centre).normalized() * size * 0.5
	frame_span(main, side, side, FIRE_MARGIN, IMPACT_VIEW, true)
	await strip("%s-impact" % unit, IMPACT_FRAMES, IMPACT_STEP_MS, true)
	await _until(view, func() -> bool: return view.sim.building_hp(1) < hull)
	check(view.sim.building_hp(1) < hull, "%s hit the %s in its impact strip (hull %d of %d)" % [unit, TARGET,
		view.sim.building_hp(1), hull])
	await _leave(main)


## One twin-gunned `unit` attacking the target from up the screen, so it fires three-quarters
## towards the camera: its close strip over two shots, checked to alternate sides.
func _twin(main: MainScript, unit: String) -> void:
	var size := _catalog.size_of(TARGET)
	var target := {"id": 1, "type": TARGET, "level": TARGET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y]}
	if not _open(main, [target], unit):
		return
	var view: BattleView = main.battle
	var reach := int(_catalog.unit_level_stats(unit, LEVEL).get("range_units", 0))
	var steps := maxi(1, ceili((reach + 1000) / 1000.0))
	var cell := Vector2i(TARGET_CELL.x - 1 - steps / 2, TARGET_CELL.y - 1 - steps)
	check(view.deploy(unit, cell) == "", "%s deployed up the screen of the %s on %s" % [unit, TARGET, cell])
	view.speed = WAIT_SPEED
	await _until(view, func() -> bool: return view.sim.unit_state(1) == BattleArmy.ATTACKING)
	await _until(view, func() -> bool: return view.sim.army.cooldown[0] > FIRE_LEAD_MS)
	await _until(view, func() -> bool: return view.sim.army.cooldown[0] <= FIRE_LEAD_MS)
	view.speed = 1
	var fire_ms := int(_catalog.unit_level_stats(unit, LEVEL).get("fire_ms", 1000))
	var step := clampi((fire_ms * 2 + 300) / TWIN_FRAMES, CLOSE_STEP_MS, CLOSE_FIRE_STEP_MS)
	frame_world(main, _close_zoom(unit), view.units.aim_point(1))
	# A side is seen when a shot starts at its muzzle, as the unit was drawn as it fired.
	var sides := [false, false]
	var seen := [view.effects.bolts_fired]
	var watch := func() -> void:
		if view.effects.bolts_fired == seen[0]:
			return
		seen[0] = view.effects.bolts_fired
		var from := view.effects.last_bolt_from
		var left := from.distance_to(view.units.socket_point(1, "muzzle"))
		var right := from.distance_to(view.units.socket_point(1, "muzzle_2"))
		sides[0 if left < right else 1] = true
	main.get_tree().process_frame.connect(watch)
	await strip("%s-close-twin" % unit, TWIN_FRAMES, step, true)
	await _until(view, func() -> bool: return sides[0] and sides[1])
	main.get_tree().process_frame.disconnect(watch)
	check(sides[0] and sides[1], "%s's twin shots alternate sides (left %s, right %s)" % [unit, sides[0], sides[1]])
	await _leave(main)


## One `unit` attacking a level 1 Railgun that hits it: its hit strip, close on it from just after
## its first hit, so the next lands in the strip.
func _hit(main: MainScript, unit: String) -> void:
	var size := _catalog.size_of(DEATH_TURRET)
	var turret := {"id": 1, "type": DEATH_TURRET, "level": HIT_TURRET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y]}
	if not _open(main, [turret], unit):
		return
	var view: BattleView = main.battle
	var reach := int(_catalog.unit_level_stats(unit, LEVEL).get("range_units", 0))
	check(view.deploy(unit, _start_cell(reach + 1000, size)) == "", "%s deployed in the turret's range" % unit)
	await _until(view, func() -> bool: return view.units.drawn() > 0)
	var whole := view.sim.unit_max_hp(1)
	await _until(view, func() -> bool: return view.sim.unit_hp(1) < whole)
	var hp := view.sim.unit_hp(1)
	frame_world(main, _close_zoom(unit) * 1.25, view.units.aim_point(1))
	var ends := view.clock() + HIT_FRAMES * HIT_STEP_MS / 1000.0
	await strip("%s-hit" % unit, HIT_FRAMES, HIT_STEP_MS, true)
	await _until(view, func() -> bool: return view.clock() >= ends)
	check(view.sim.unit_hp(1) < hp, "%s was hit in its hit strip (hull %d, %d before)" % [unit, view.sim.unit_hp(1), hp])
	await _leave(main)


## A skimmer killed on the frame its shot is held (its hit and its death on one tick, as the sim
## can bring them): killed in the view (BattleUnits.die and the view's death) from the view's
## `stepped`, which comes after the step's events and before the draw that would fire the shot, the
## battle on the battle's clock (SHOT_STEP a frame). Checks: no beam ever starts at it after
## (BattleEffects' beams by the unit at their start), and the silo's hit is still heard
## (`building_hit`).
func _shot_as_it_dies(main: MainScript) -> void:
	var target := {"id": 1, "type": TARGET, "level": TARGET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y]}
	if not _open(main, [target], "skimmer"):
		return
	var view: BattleView = main.battle
	view.frame_step = SHOT_STEP
	var reach := int(_catalog.unit_level_stats("skimmer", LEVEL).get("range_units", 0))
	check(view.deploy("skimmer", _start_cell(reach + 1000, _catalog.size_of(TARGET))) == "", "a skimmer deployed by the %s" % TARGET)
	var killed := [false]
	var heard := [{}]
	var kill := func() -> void:
		if not killed[0] and view.units._held_at[0] >= 0.0:
			killed[0] = true
			heard[0] = heard_counts(main)
			view.units.die(1, view.clock())
			view._death(1)
	view.stepped.connect(kill)
	await _until(view, func() -> bool: return killed[0])
	view.stepped.disconnect(kill)
	var beams := [0]
	var watch := func() -> void:
		var list := view.effects._beams
		for i: int in list.count:
			if list.unit[i] == 1:
				beams[0] += 1
	main.get_tree().process_frame.connect(watch)
	await frames(30)
	main.get_tree().process_frame.disconnect(watch)
	view.frame_step = 0.0
	check(killed[0] and beams[0] == 0, "a skimmer killed as its shot is held draws no beam after (%d frames with one)" % beams[0])
	if killed[0]:
		check_heard(main, heard[0], &"building_hit", 1, "the held shot's hit on the silo")
	await _leave(main)


## One `unit` walking or flying on the Railgun, shot down: its death strip.
func _death(main: MainScript, unit: String) -> void:
	var size := _catalog.size_of(DEATH_TURRET)
	var turret := {"id": 1, "type": DEATH_TURRET, "level": DEATH_TURRET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y]}
	var second := {"id": 2, "type": DEATH_TURRET, "level": DEATH_TURRET_LEVEL,
		"cell": [TARGET_CELL.x - size - 1, TARGET_CELL.y + size + 1]}
	if not _open(main, [turret, second], unit):
		return
	var view: BattleView = main.battle
	var reach := int(_catalog.unit_level_stats(unit, LEVEL).get("range_units", 0))
	var damage := int(_catalog.level_stats(DEATH_TURRET, DEATH_TURRET_LEVEL).get("damage", 0))
	check(view.deploy(unit, _start_cell(reach + 1000, size)) == "", "%s deployed in the turret's range" % unit)
	view.speed = WAIT_SPEED
	# Drawn first: before the deploy's step the unit is not in the sim, and its hull and place read 0.
	await _until(view, func() -> bool: return view.units.drawn() > 0)
	await _until(view, func() -> bool:
		return view.sim.unit_hp(1) <= damage and (view.sim.building_target(1) == 1 or view.sim.building_target(2) == 1))
	view.speed = 1
	var at := view.units.aim_point(1)
	frame_span(main, Vector3(at.x, at.y * 0.5, at.z), Vector3(at.x, at.y * 0.5, at.z), FIRE_MARGIN, DEATH_VIEW, true)
	var started := view.sim.tick
	await strip("%s-death" % unit, DEATH_FRAMES, DEATH_STEP_MS, true)
	var ended := view.sim.tick
	await _until(view, func() -> bool: return view.sim.unit_state(1) == BattleArmy.DEAD)
	check(view.sim.unit_state(1) == BattleArmy.DEAD, "the %s was shot down by tick %d (the strip ran from tick %d to %d)"
		% [unit, view.sim.tick, started, ended])
	await _leave(main)


## The squad at the play camera: every type (SQUAD) deployed along a row by script, one a tick,
## walking on a silo guarded by two laser turrets and a railgun; strips at the start zoom and the
## closest, framed on the squad's middle.
func _squad(main: MainScript) -> void:
	var silo := {"id": 1, "type": TARGET, "level": TARGET_LEVEL, "cell": [TARGET_CELL.x, TARGET_CELL.y]}
	var buildings := [silo,
		{"id": 2, "type": "laser_turret", "level": 3, "cell": [TARGET_CELL.x + 4, TARGET_CELL.y - 2]},
		{"id": 3, "type": "laser_turret", "level": 3, "cell": [TARGET_CELL.x - 2, TARGET_CELL.y - 3]},
		{"id": 4, "type": DEATH_TURRET, "level": 3, "cell": [TARGET_CELL.x + 4, TARGET_CELL.y + 3]}]
	var army := {}
	var levels := {}
	for unit: String in SQUAD:
		army[unit] = int(SQUAD[unit]) + 1
		levels[unit] = LEVEL
	var setup := {
		"seed": SEED,
		"attacker": {"army": army, "unit_levels": levels, "abilities": {}, "ability_levels": {}},
		"defender": {"buildings": buildings, "resources": {}},
		"commands": [],
	}
	var error := main.open_battle(setup, true)
	check(error == "", "the squad's battle opens: '%s'" % error)
	if error != "":
		return
	main.battle_hud.visible = false
	main.battle.select_unit("")
	var view: BattleView = main.battle
	var commands: Array[Dictionary] = []
	var k := 0
	for unit: String in SQUAD:
		for n: int in int(SQUAD[unit]):
			var cell := SQUAD_CELL + Vector2i(k % 8 - 4, k / 8)
			commands.append({"op": "deploy", "tick": k, "unit": unit, "cell": [cell.x, cell.y]})
			k += 1
	view.script_commands(commands)
	await _until(view, func() -> bool: return view.sim.tick >= SQUAD_WALK_TICK)
	check(view.units.drawn() == k, "the squad is deployed (%d of %d drawn)" % [view.units.drawn(), k])
	for size: float in [24.0, 10.0]:
		frame_world(main, size, _squad_middle(view))
		await strip("squad-walk-%d" % int(size), SQUAD_FRAMES, SQUAD_STEP_MS, true)
	var fighting := func() -> bool:
		var attacking := 0
		for unit: int in range(1, view.sim.unit_count() + 1):
			if view.sim.unit_state(unit) == BattleArmy.ATTACKING:
				attacking += 1
		return attacking >= 6
	await _until(view, fighting)
	check(fighting.call(), "the squad fights (six or more attacking)")
	for size: float in [24.0, 10.0]:
		frame_world(main, size, _squad_middle(view))
		await strip("squad-fight-%d" % int(size), SQUAD_FRAMES, SQUAD_STEP_MS, true)
	frame_world(main, 24.0, _squad_middle(view))
	await strip("squad-deaths-24", SQUAD_FRAMES, SQUAD_STEP_MS, true)
	await _leave(main)


## The squad's middle on the ground: its units' drawn places averaged, the dead left out.
func _squad_middle(view: BattleView) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for unit: int in range(1, view.sim.unit_count() + 1):
		if view.sim.unit_state(unit) != BattleArmy.DEAD:
			var at := view.units.aim_point(unit)
			sum += Vector3(at.x, 0.4, at.z)
			n += 1
	return sum / maxi(n, 1)


## Opens a practice battle of `buildings` against one `unit` at `level`, its HUD hidden and no unit
## selected (no red zone), so the strips show only the field; false if it is refused. The army
## brings a second, never deployed, so the battle does not end (and its result panel open) when the
## first falls.
func _open(main: MainScript, buildings: Array, unit: String, level: int = LEVEL) -> bool:
	var setup := {
		"seed": SEED,
		"attacker": {"army": {unit: 2}, "unit_levels": {unit: level}, "abilities": {}, "ability_levels": {}},
		"defender": {"buildings": buildings, "resources": {}},
		"commands": [],
	}
	var error := main.open_battle(setup, true)
	check(error == "", "the battle for %s opens: '%s'" % [unit, error])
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


## The deploy cell up and to the screen's right of the footprint at TARGET_CELL of `size`, or with
## `lit` down and to its left, on the side the sun lights, at least `distance` field units from its
## nearest corner, and outside the deploy zone.
func _start_cell(distance: int, size: int, lit: bool = false) -> Vector2i:
	var steps := maxi(1, ceili((distance / sqrt(2.0) - 500.0) / 1000.0))
	if lit:
		return Vector2i(TARGET_CELL.x - 1 - steps, TARGET_CELL.y + size + steps)
	return Vector2i(TARGET_CELL.x + size + steps, TARGET_CELL.y - 1 - steps)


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
