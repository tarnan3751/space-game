class_name BattleUnits
extends Node3D
## The attacker's units in battle (docs/reference/battle-view.md): every unit of a type drawn from
## one MultiMesh of its body and one of its outline (UnitModels.meshes, in the tier of the
## attacker's level), so an army costs a few draws a type however many there are.
##
## Each instance's transform carries where the unit is and which way it faces, its custom data
## (INSTANCE_CUSTOM, effects.gdshaderinc) what the shaders animate: x the gait's phase in steps
## walked, y how much of the gait shows, z the hit flash, w the death's fade. A hovering type's x
## is Rig.BANK_BASE plus its bank in radians instead (Rig.BANK): its turn rate (the drawn
## heading's change a second) times BANK_GAIN, at most BANK_MAX, eased at BANK_EASE. A type whose mesh carries a channel that
## reads the aim (Rig.AIMING: the ranger's arms, a gun's slide, the brawler's punch, the bomber's bay)
## aims while it attacks: its gait eases out, then its aim's share rises to 1 (AIM_EASE), and while
## it shows y is minus that share and x the fire phase (_fire_phase: the seconds since its shot, then
## the wind-up to its next, Rig), plus 2 after
## an odd shot (the shot's index, from 0, mod 2: the parity a twin weapon's sides take turns on,
## `muzzle` the left on even shots, `muzzle_2` the right on odd ones; Rig); leaving the attack, the
## aim eases out before the gait or the bank comes back, so nothing snaps. While it aims, a type
## whose aimed muzzle (on Rig.AIM) does not point straight ahead (the ranger's rifle, carried
## across its body) turns by the yaw of its level direction off +Z, so the muzzle points at its
## target; a muzzle within AIM_YAW_VERTICAL of straight up or down gives no yaw. A wheeled type steps at
## WHEEL_STRIDE, half its wheels' turn, so its wheels (Rig.WHEEL) roll with the ground. Positions are
## interpolated here only, between the sim's last two ticks (after_step keeps both); the sim is
## read, never changed. A walking ground unit hops (the gait) at a step per STRIDE of its height
## walked (a walker at a step its legs reach, its x Rig.HEAVY_BASE more, which the shaders walk
## without a hop); a wheeled one only jolts (GAIT_SHARE); a hovering or flying one bobs by its own surface
## flags. A unit turns smoothly towards where it last moved, or towards the building it attacks.
## A unit's shots (shoot()) are drawn by its type's weapon record (Weapons, BattleEffects.fire),
## leaving the record's sockets in turn, one a shot (the shot's index, from 0, picks it: a twin
## weapon's `muzzle` on even shots, `muzzle_2` on odd ones; the bomber's `bay`), where the model
## has them (Rig.posed, as the shaders pose the part it is on) with a muzzle flash, or its middle; a blow that brings no shot (a
## melee unit's, read from the sim's UNIT_HIT events) starts the fire phase and counts as a shot all
## the same, so the brawler's fists punch in turn; socket_point() gives any of its
## sockets (`muzzle`, `muzzle_2`, `bay`, `exhaust`, …) as last drawn. An aiming unit's shot is held
## until its aim's share reaches AIM_READY, so a bolt never leaves a rifle still rising. A hit
## flashes it for HIT_SECONDS and flinches it (_body, the body layer: a shot's kick, a hit's flinch,
## a hovering type's rock and lean, a melee blow's lunge, all on the instance's transform). A death
## plays over its class's seconds (death_seconds(): FIGURE_DEATH, MACHINE_DEATH), the rig posing the
## model dying from its fade (w), and at its end the unit is drawn no more; the fall is the
## instance's transform, so every part and the outline go together. A figure (a ground type walking
## on Rig.HIP_L and HIP_R) is knocked back as it topples along the screen's width; a walker (on the
## heavy hips) drops where it stands as its legs fold; any other ground machine rolls over its side's
## bottom edge (DEATH_ROLL, DEATH_ROLL_DEFAULT) and settles to the ground, a hovering one dropping
## first; an air unit spirals down, nose first, to the ground over its whole death; a charging unit
## dives onto its target (charge()). Each falls over the first FALL_SHARE of its death, faster as it
## goes, and lies where it fell; through all of it the lowest of the model's extreme points (_hull,
## and _hull_dead as the rig poses it dying) is kept at or above the ground, so no part ever shows
## through it, and a falling aircraft comes to rest on it. A thrown unit (a grav trap) flies to where it
## landed on an arc.
## Damaged units show a health bar (BattleEffects.bar), its fill eased towards the hull left.
## An air unit is drawn FLIGHT_MIDDLE high in battle (its model's middle that far over the ground,
## higher than it is built, so it flies over the walls and the roofs): the lift is on its instance's
## transform, so its sockets, its bar, its shadow, its bank and its fall go with it; it appears at
## that height and its death spirals down from it to the ground. Its aim point is its lifted middle;
## rest_point() is its middle as built, where its death's effects go.
##
## From FAR_ZOOM out the MultiMeshes draw each type's far version (UnitModels.meshes, far: fewer
## sides), where a unit is a few dozen pixels tall: a full army in its near version would take the
## battle over the Cost ceilings (docs/reference/art-style.md), since every instance of a
## MultiMesh is drawn wherever the camera looks.

## How long a death lasts, until the body is gone: a figure's, and a machine's or an aircraft's
## (BattleView's effects read death_seconds()).
const FIGURE_DEATH := 0.75
const MACHINE_DEATH := 0.6
## The share of a death the fall takes (an aircraft's is the whole of it: it is gone as it hits the
## ground, under its crash's blast); the body lies where it fell for the rest, and is gone at its end.
const FALL_SHARE := 0.45
## A figure's topple (80 degrees, backwards along the screen's width: _fall_way) as it is knocked
## back KNOCK_BACK, and its bounce as it
## lands (BOUNCE high, over BOUNCE_SHARE of the death); a walker's drop where it stands, pitched
## forward (12 degrees) and rolled to one side (6) as its legs fold, squashed LAND_SQUASH as it lands
## (over BOUNCE_SHARE); a ground machine's roll over its side (110 for the light dune runner, 35 for
## the rest), a hovering one's drop first, over HOVER_FAIL of its fall, as its hover fails; and an
## aircraft's spin (turns), nose-down pitch (25) and roll (30) on its way down.
const TOPPLE := 1.3963
const KNOCK_BACK := 0.16
const BOUNCE := 0.05
const BOUNCE_SHARE := 0.12
const WALKER_PITCH := 0.2094
const WALKER_ROLL := 0.1047
const LAND_SQUASH := 0.1
const HOVER_FAIL := 0.35
## A charging unit's (the breacher's, Weapons.Kind.CHARGE) run-in, its lean forward as it closes on
## its target (CHARGE_LEAN at the face, from CHARGE_RUN_IN world units out), and its dive onto it:
## timed from the sim's steps (after_step), not from the frames that happen to be drawn, to end on
## the step its blow (the sim's, whose blast BattleView draws at once) is due, the ticks its speed
## takes to bring it within its reach; CHARGE_DIVE seconds, pitching CHARGE_PITCH (70 degrees) as it
## leaps CHARGE_REACH forward and CHARGE_HOP up, its body gone under its blast. A dive given up
## (below) is not begun again on the same target. Its blow poses it at least CHARGE_LATE of the way
## through the dive at once, whatever was running, never back (charge()), so the frame its blow is
## drawn in always shows it diving, never upright, at any frame rate: at most CHARGE_LAST of the way
## through, so the dive's own end (its body gone, its death over) never comes before that frame.
const CHARGE_LEAN := 0.35
const CHARGE_RUN_IN := 1.5
const CHARGE_DIVE := 0.12
const CHARGE_PITCH := 1.2217
const CHARGE_REACH := 0.3
const CHARGE_HOP := 0.12
const CHARGE_LATE := 0.9
const CHARGE_LAST := 0.99
## A dive whose blow has not come CHARGE_WAIT after it ended (another breacher's blast took its wall,
## or its target changed) is given up: the breacher gets back up over CHARGE_RISE and walks on.
const CHARGE_WAIT := 0.1
const CHARGE_RISE := 0.25
## Every how many vertices one is posed for a model's extreme points posed dead (_dead_extremes).
const DEAD_SAMPLE := 3
## How far over the ground a fallen model's lowest extreme point is kept (its extreme points are a
## few vertices, so a vertex between them may lie a little lower).
const GROUND_MARGIN := 0.03
const DEATH_ROLL := {"dune_runner": 1.9199, "hover_tank": 1.2217}
const DEATH_ROLL_DEFAULT := 0.6109
const SPIRAL_TURNS := 1.5
const DIVE_PITCH := 0.4363
const DIVE_ROLL := 0.5236
const HIT_SECONDS := 0.12
## How fast the gait's share follows walking or standing (a second), and how fast a unit turns
## (the share of the way a second, as an exponential rate), per type and for any other: the infantry
## snap round, the heavy machines swing. A walker turning on the spot faster than TURN_STEPPING
## (radians a second) steps through the turn: its gait shows, its phase moving by the arc its hips
## turn through, and it aims only once it faces its target.
const GAIT_EASE := 8.0
const TURN_RATE := {"dune_runner": 9.0, "skimmer": 8.0, "jet_trooper": 8.0, "gunship": 6.0, "hover_tank": 5.0,
	"siege_walker": 5.0, "bomber": 4.0, "titan": 3.5}
const TURN_RATE_DEFAULT := 12.0
const TURN_STEPPING := 0.6
## A step's length as a share of the model's height, and the least movement a frame that counts
## as walking (world units). A walker's step is its legs' instead: twice its hip's height times the
## sine of its hips' swing (Rig.HEAVY_HIP at its gait's share), so the planted foot keeps its place.
const STRIDE := 0.45
const WALKING := 0.0005
## The gait's share at full stride per ground type, 1 for any other: a jolt rather than a hop for a
## unit on wheels; a shorter swing for the titan, so its step fits its legs and its weight.
const GAIT_SHARE := {"dune_runner": 0.3, "titan": 0.7}
## A wheeled type's step (world units): half its wheels' circumference, since Rig.WHEEL turns them
## half a turn a step.
const WHEEL_STRIDE := {"dune_runner": PI * UnitModels.VehicleModels.RUNNER_WHEEL}
## How fast a wheeled type stopping to aim rolls on to a whole step (steps a second), so its wheels
## stand as Rig.WHEEL holds them while it aims: half a turn a step, and a wheel's cap reads the
## same turned half round.
const ROLL_OUT := 4.0
## A hovering unit's bank: radians per radian a second of turn, the most either way (25 degrees
## in the air, 12 for a ground unit hovering low, whose hull would dip into the ground), and how
## fast it follows (the share of the way a second, as an exponential rate).
const BANK_GAIN := 0.2
const BANK_MAX := 0.4363
const BANK_MAX_GROUND := 0.2094
const BANK_EASE := 10.0
## The way a unit faces as it is deployed, before it turns onto its course (towards the camera's
## right): so every unit, an aircraft too, turns onto its course, banking if it hovers.
const DEPLOY_YAW := PI * 0.25
## Where a unit's gait starts, by its id: the id times the golden ratio's fraction, wrapped (steps),
## so units deployed together never hop in step, and a replay walks them the same.
const PHASE_SPREAD := 0.618034
## A thrown unit's flight.
const THROW_SECONDS := 0.45
const THROW_HEIGHT := 1.6
## How high an air unit's middle flies in battle (world units over the ground), per type; its
## model's own height over its origin is made up to it by a lift on the instance.
const FLIGHT_MIDDLE := {"jet_trooper": 1.5, "skimmer": 2.0, "gunship": 4.0, "bomber": 4.0}
## How fast a health bar's fill follows the hull, and how high over a unit's top it floats.
const BAR_EASE := 10.0
const BAR_OVER := 0.25
## The camera size from which the far versions are drawn.
const FAR_ZOOM := 20.0
## How fast a rigged unit's aim's share follows attacking or not (a second), and the share from
## which its held shot is fired.
const AIM_EASE := 10.0
## How near to vertical (radians) an aimed muzzle's direction gives its type no turn as it aims.
const AIM_YAW_VERTICAL := 0.5236
const AIM_READY := 0.9
## A deploy's sound (deploy_ground, deploy_air) varies its pitch this much, so a smear walks.
const DEPLOY_JITTER := 0.1
## The body layer (_body): a shot's kick on the whole body, per type, as (the pitch back, radians;
## the shove back, world units; the lift, world units; the seconds it takes to ease home), from the
## shot (a burst's each round). A hovering type springs past its rest once on the way home.
const RECOIL := {
	"ranger": Vector4(0.32, 0.2, 0.0, 0.14), "jet_trooper": Vector4(0.22, 0.1, 0.0, 0.22),
	"dune_runner": Vector4(0.12, 0.06, 0.0, 0.1), "skimmer": Vector4(0.0, 0.12, 0.0, 0.18),
	"siege_walker": Vector4(0.18, 0.12, 0.0, 0.32), "hover_tank": Vector4(0.25, 0.22, 0.0, 0.5),
	"titan": Vector4(0.12, 0.12, 0.0, 0.42), "gunship": Vector4(0.2, 0.05, 0.0, 0.25),
	"bomber": Vector4(0.08, 0.0, 0.22, 0.7),
}
## A hit's flinch over FLINCH_SECONDS, eased out: a figure squashes by FLINCH_SQUASH (and widens
## half as much) and is shoved back FLINCH_SHOVE; a machine is shoved back and pitched back by
## FLINCH_PITCH; an aircraft drops FLINCH_DROP as well.
const FLINCH_SECONDS := 0.22
## A figure's kick also squashes it this much (and widens it half as much), so it reads at the play
## camera's 25 pixels.
const KICK_SQUASH := 0.2
const FLINCH_SQUASH := 0.2
const FLINCH_SHOVE := 0.1
const FLINCH_PITCH := 0.1
const FLINCH_DROP := 0.1
## A hovering type's rock as it sets off and stops (radians, nose down as it sets off, up as it
## stops), from how far its moving share lags behind its moving (eased at GO_EASE a second), and its
## lean into its flight at full speed (radians, nose down).
const ROCK := {"jet_trooper": 0.15, "skimmer": 0.12, "hover_tank": 0.12, "gunship": 0.14, "bomber": 0.06}
## A melee type's (the brawler's, Weapons.Kind.MELEE) blows: it is drawn standing at its target's
## face, its fist's reach at a punch's full stretch short of it and STAND_INSET into the footprint,
## stepping in over the last STAND_RAMP of its way to its reach (a view's offset, at most STAND_OFF,
## eased at STAND_EASE world units a second; the sim's place is untouched); each blow lunges it LUNGE
## forward and pitches it LUNGE_PITCH as the fist goes out, and its wind-up rocks it back WIND_PITCH.
const STAND_OFF := 0.7
const STAND_INSET := 0.2
const STAND_RAMP := 1.5
const STAND_EASE := 2.0
const LUNGE := 0.08
const LUNGE_PITCH := 0.12
const WIND_PITCH := 0.06
const LEAN := {"jet_trooper": 0.44, "skimmer": 0.1, "hover_tank": 0.04, "gunship": 0.14}
const GO_EASE := 4.0
## How little of a rock or a lean is left before the body layer stops looking at it.
const GO_STILL := 0.01
## An air unit with a fixed forward gun attacking: its nose pitched down at what it shoots (the
## near face of its target, BattleView.HIT_HEIGHT up), at most this much (radians), per type, in
## its attack's share.
const ATTACK_PITCH := {"gunship": 0.8, "jet_trooper": 0.35}

## Plays a deploy's sound; BattleView gives it before setup().
var audio: Audio
var _sim: BattleSim
var _grid: Vector2i
## Each building's centre on the ground (world x and z), for a unit facing its target, and its
## footprint's size in cells, for how far a unit stands from its face.
var _centres: Dictionary[int, Vector2] = {}
var _sizes: Dictionary[int, int] = {}

## Per unit type in the battle (its index in the sim's list of types): the MultiMeshes, the
## buffer they share, how many are drawn this frame, the gait's share while it walks, a step's
## length, the lift an air unit flies at over its model's height (FLIGHT_MIDDLE), the model's top
## and its middle's height as drawn (where shots hit and leave), the lift included.
var _types := PackedStringArray()
var _type_of_name: Dictionary[String, int] = {}
var _bodies: Array[MultiMesh] = []
var _outlines: Array[MultiMesh] = []
var _near: Array[BuildingModels.Meshes] = []
var _far: Array[BuildingModels.Meshes] = []
## Whether the far versions are drawn now.
var _far_shown: bool = false
var _buffers: Array[BattleEffects.Instances] = []
var _drawn := PackedInt32Array()
## Per type, how many it drew last frame: a type that draws none two frames running uploads nothing.
var _drawn_last := PackedInt32Array()
var _hop := PackedFloat32Array()
var _stride := PackedFloat32Array()
## Per type, whether it rolls on wheels (WHEEL_STRIDE).
var _wheeled := PackedByteArray()
## Per type, a walker's hips' height (its legs' length) and half their spacing (0 for any other
## type); its turn rate (TURN_RATE) and its share of the way turned this frame.
var _leg := PackedFloat32Array()
var _hip_out := PackedFloat32Array()
var _turn_rate := PackedFloat32Array()
var _turn := PackedFloat32Array()
var _altitude := PackedFloat32Array()
var _top := PackedFloat32Array()
var _middle := PackedFloat32Array()
## Per type: whether it aims (its mesh carries a channel of Rig.AIMING), whether it hovers (its
## x carries its bank), the seconds between its shots, its sockets by name and its `muzzle` socket (null
## for none), the yaw it turns by at full aim so that muzzle points ahead, and its weapon record.
var _aims := PackedByteArray()
var _hovers := PackedByteArray()
var _bank_max := PackedFloat32Array()
var _fire_seconds := PackedFloat32Array()
var _sockets: Array[Dictionary] = []
var _muzzles: Array[LowPolyMesh.Socket] = []
var _aim_yaw := PackedFloat32Array()
var _weapons: Array[Weapons.Weapon] = []
## Per type, 1 for an air unit (catalog.unit_class); the air units deployed and alive.
var _air := PackedByteArray()
var _air_count := 0
## Per type: how it dies (Fall), how long that takes, how far a machine rolls, its model's bounds
## (the lowest point, over which an aircraft and a hovering machine come down) and its extreme
## points (_extremes) as built and posed dead (the death's pose at its end, Rig), which a falling
## model is kept above the ground by; whether it charges (the breacher).
enum Fall { FIGURE, WALKER, MACHINE, AIRCRAFT }
var _fall := PackedInt32Array()
var _death_seconds := PackedFloat32Array()
var _roll := PackedFloat32Array()
var _box: Array[AABB] = []
var _hull: Array[PackedVector3Array] = []
var _hull_dead: Array[PackedVector3Array] = []
## The extreme points posed dead, by mesh, kept from battle to battle (_dead_extremes).
static var _dead_hulls: Dictionary[Mesh, PackedVector3Array] = {}
var _charges := PackedByteArray()
## Per type: whether it strikes in melee, its fist's reach forward at a punch's full stretch, and its
## reach in the sim (world units).
var _melee := PackedByteArray()
var _reach := PackedFloat32Array()
var _range := PackedFloat32Array()
## Per type, its body layer (_body): its shot's kick (RECOIL), its rock and lean (ROCK, LEAN) and the
## point its body pitches about (its feet on the ground, or a hovering or flying one's middle).
var _recoil := PackedVector4Array()
var _rock := PackedFloat32Array()
var _lean := PackedFloat32Array()
var _attack_pitch := PackedFloat32Array()
## Per type: how long after a shot its body kicks (RECOIL's seconds, a burst's later rounds' too),
## past which, with no flinch, a unit skips the body layer; how near its target's centre a melee type
## starts to step in to stand at its face (STAND_RAMP past its reach) and a charging type to lean in
## (CHARGE_RUN_IN), from a corner of the biggest footprint (0 for any other type); its speed (world
## units a second).
var _kick_for := PackedFloat32Array()
## Per type: how long a burst's later rounds keep coming after a shot (0 for one round), and their gap.
var _burst_for := PackedFloat32Array()
var _burst_gap := PackedFloat32Array()
var _near_from := PackedFloat32Array()
var _speed := PackedFloat32Array()
var _pivot := PackedVector3Array()

## Per unit (id - 1), as many as the sim has deployed: its type, its place at the last two ticks
## and as last drawn (world x and z), its heading, gait phase and share, when its hit flash began,
## when it died (-1 alive), when a throw began (-1 none) and from where, its health bar's fill.
var _count := 0
var _type := PackedInt32Array()
var _prev := PackedVector2Array()
var _cur := PackedVector2Array()
var _shown := PackedVector2Array()
var _yaw := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _gait := PackedFloat32Array()
var _flash_at := PackedFloat32Array()
var _death_at := PackedFloat32Array()
var _throw_at := PackedFloat32Array()
var _throw_from := PackedVector2Array()
var _bar := PackedFloat32Array()
## Per unit: its aim's share (its attack's, for any type; an aiming type's rig reads it), its bank,
## how many shots it has fired, when its last shot left (-1
## none), its instance state and transform as last drawn (Rig), and the shot it holds until it is
## ready (shoot()): when it was fired (-1 none), where to, at which building, with what impact.
var _aim := PackedFloat32Array()
var _bank := PackedFloat32Array()
var _shots := PackedInt32Array()
var _fired_at := PackedFloat32Array()
var _state := PackedColorArray()
var _drawn_as: Array[Transform3D] = []
var _held_at := PackedFloat32Array()
## Per unit: its moving share for its body's rock and lean, eased at GO_EASE; when a charging unit
## began its dive (-1 none).
var _go := PackedFloat32Array()
var _dive_at := PackedFloat32Array()
## Per unit: its fall once it has fallen and is posed dead (its landing's bounce or squash on top),
## kept, and whether it does.
var _lain: Array[Transform3D] = []
var _lies := PackedByteArray()
## Per unit: a melee unit's offset from its place in the sim to where it is drawn standing (world x
## and z), and the offset it eases towards, worked out once a sim step (_step_near).
var _offset := PackedVector2Array()
var _stand_to := PackedVector2Array()
## Per unit, a charging one's, worked out once a sim step (_step_near): how far it has still to go to
## its reach (world units; INF far from its target), its lean's share as it runs in, and the target
## of the dive it began; whether its blow came (charge()), when it began getting up from a dive
## given up (-1 none), and whether it gave up a dive on that target (it dives on it no more).
var _gap_left := PackedFloat32Array()
var _lean_k := PackedFloat32Array()
var _dive_for := PackedInt32Array()
var _charged := PackedByteArray()
var _rise_at := PackedFloat32Array()
var _spent := PackedByteArray()
## Per unit: whether the last step brought it a blow (UNIT_HIT), not yet matched by a shot.
var _blow := PackedByteArray()
var _held_to := PackedVector3Array()
var _held_building := PackedInt32Array()
var _held_impact := PackedFloat32Array()


## Call once, before adding to the tree: a MultiMesh pair for each type of `army` (unit: count),
## in the tier of its level in `levels`, for the battle `sim` on a field of `grid`; `centres` are
## the buildings' centres and `sizes` their footprints' sizes. `area` bounds every instance.
func setup(sim: BattleSim, catalog: Catalog, army: Dictionary, levels: Dictionary, grid: Vector2i,
		centres: Dictionary[int, Vector2], sizes: Dictionary[int, int], area: AABB) -> void:
	_sim = sim
	_grid = grid
	_centres = centres
	_sizes = sizes
	var widest := 1
	for size: int in sizes.values():
		widest = maxi(widest, size)
	var names := PackedStringArray()
	for unit: String in army:
		if catalog.has_unit(unit) and int(army[unit]) > 0:
			names.append(unit)
	names.sort()
	var capacity := 0
	for unit: String in names:
		capacity += int(army[unit])
	_resize(capacity)
	for unit: String in names:
		var level := clampi(int(levels.get(unit, 1)), 1, catalog.unit_max_level(unit))
		var tier := UnitModels.tier_of(catalog, unit, level)
		var meshes := UnitModels.meshes(unit, tier)
		_near.append(meshes)
		_far.append(UnitModels.meshes(unit, tier, true))
		var count := int(army[unit])
		_type_of_name[unit] = _types.size()
		_types.append(unit)
		_bodies.append(_multimesh(meshes.body, count, area, true))
		_outlines.append(_multimesh(meshes.outline, count, area, false))
		_buffers.append(BattleEffects.Instances.new(count))
		_drawn.append(0)
		_drawn_last.append(0)
		var box := meshes.body.get_aabb()
		var hovers := _has_flag(meshes.body, Surf.BOB)
		_aims.append(1 if _aiming(meshes.body) else 0)
		_hovers.append(1 if hovers else 0)
		_fire_seconds.append(maxf(0.05, int(catalog.unit_level_stats(unit, level).get("fire_ms", 1000)) / 1000.0))
		_sockets.append(meshes.sockets)
		var muzzle: LowPolyMesh.Socket = meshes.sockets.get("muzzle")
		_muzzles.append(muzzle)
		_aim_yaw.append(_muzzle_yaw(muzzle))
		_weapons.append(Weapons.of(unit))
		var ground := catalog.unit_class(unit) == "ground"
		_air.append(0 if ground else 1)
		_bank_max.append(BANK_MAX_GROUND if ground else BANK_MAX)
		_hop.append(0.0 if hovers or not ground else float(GAIT_SHARE.get(unit, 1.0)))
		var altitude := 0.0
		if not ground:
			altitude = float(FLIGHT_MIDDLE.get(unit, box.get_center().y)) - box.get_center().y
		_altitude.append(altitude)
		_top.append(box.end.y + altitude)
		_middle.append(box.get_center().y + altitude)
		var fall := Fall.MACHINE
		if not ground:
			fall = Fall.AIRCRAFT
		elif _has_channel(meshes.body, Rig.HIP_L):
			fall = Fall.FIGURE
		elif _has_channel(meshes.body, Rig.HIP_HEAVY_L):
			fall = Fall.WALKER
		_fall.append(fall)
		var hip := _joint(meshes.body, Rig.HIP_HEAVY_L) if fall == Fall.WALKER else Vector3.ZERO
		var leg := hip.y
		_leg.append(leg)
		_hip_out.append(absf(hip.x))
		_turn_rate.append(float(TURN_RATE.get(unit, TURN_RATE_DEFAULT)))
		_wheeled.append(1 if WHEEL_STRIDE.has(unit) else 0)
		_turn.append(0.0)
		if fall == Fall.WALKER:
			_stride.append(2.0 * leg * sin(Rig.HEAVY_HIP * _hop[_hop.size() - 1]))
		else:
			_stride.append(float(WHEEL_STRIDE.get(unit, STRIDE * box.size.y)))
		_death_seconds.append(FIGURE_DEATH if fall == Fall.FIGURE else MACHINE_DEATH)
		_roll.append(float(DEATH_ROLL.get(unit, DEATH_ROLL_DEFAULT)))
		_box.append(box)
		_hull.append(_extremes(meshes.body))
		# Only a walking type's legs fold dying, so only its lowest point moves.
		_hull_dead.append(_dead_extremes(meshes.body) if fall == Fall.FIGURE or fall == Fall.WALKER \
			else _hull[_hull.size() - 1])
		_charges.append(1 if _weapons[_weapons.size() - 1].kind == Weapons.Kind.CHARGE else 0)
		var melee := _weapons[_weapons.size() - 1].kind == Weapons.Kind.MELEE and muzzle != null
		_melee.append(1 if melee else 0)
		_reach.append(Rig.posed(muzzle.position, muzzle.rig, muzzle.rig2,
			Color(Rig.PUNCH_HOLD, -1.0, 0.0, 0.0)).z if melee else 0.0)
		_range.append(int(catalog.unit_level_stats(unit, level).get("range_units", 0)) / 1000.0)
		var charging := _charges[_charges.size() - 1] == 1
		_near_from.append((_range[_range.size() - 1] + STAND_RAMP if melee else CHARGE_RUN_IN) + widest * 0.7072
			if melee or charging else 0.0)
		_speed.append(catalog.unit_speed(unit) / 1000.0)
		var recoil: Vector4 = RECOIL.get(unit, Vector4.ZERO)
		_recoil.append(recoil)
		_rock.append(float(ROCK.get(unit, 0.0)))
		_lean.append(float(LEAN.get(unit, 0.0)))
		_attack_pitch.append(float(ATTACK_PITCH.get(unit, 0.0)))
		var weapon := Weapons.of(unit)
		_burst_for.append((weapon.burst - 1) * weapon.burst_gap + (weapon.burst_gap if weapon.burst > 1 else 0.0))
		_burst_gap.append(weapon.burst_gap)
		_kick_for.append(recoil.w + _burst_for[_burst_for.size() - 1])
		_pivot.append(box.get_center() if hovers or not ground else Vector3.ZERO)


## The world point a unit's enemies' shots are aimed at: its middle.
func aim_point(id: int) -> Vector3:
	var u := id - 1
	if u < 0 or u >= _count:
		return Vector3.ZERO
	var at := _cur[u] + _offset[u]
	return Vector3(at.x, _middle[_type[u]], at.y)


## Unit `id`'s middle as its model is built, without an air unit's flight lift (FLIGHT_MIDDLE): the
## height a death's effects are set at and sized by, since its fall brings it down from the flight.
func rest_point(id: int) -> Vector3:
	var u := id - 1
	if u < 0 or u >= _count:
		return Vector3.ZERO
	var at := _cur[u] + _offset[u]
	return Vector3(at.x, _middle[_type[u]] - _altitude[_type[u]], at.y)


## Unit `id`'s instance state as last drawn (INSTANCE_CUSTOM: Rig), zeros for an unknown id.
func drawn_state(id: int) -> Color:
	if id < 1 or id > _count:
		return Color(0, 0, 0, 0)
	return _state[id - 1]


## Harness hooks, read by no game code: unit `id`'s instance transform as last drawn (identity for
## an unknown id), and its step's length (world units walked a step; 0 for an unknown id).
func drawn_transform(id: int) -> Transform3D:
	if id < 1 or id > _count:
		return Transform3D.IDENTITY
	return _drawn_as[id - 1]


func stride(id: int) -> float:
	if id < 1 or id > _count:
		return 0.0
	return _stride[_type[id - 1]]


## Harness hook, read by no game code: whether unit `id` is getting back up from a dive it gave up.
func rising(id: int) -> bool:
	return id >= 1 and id <= _count and _rise_at[id - 1] >= 0.0


## Unit `id`'s socket `name` in the world as last drawn (Rig.posed, as the shaders pose the part it
## is on), or its middle where its model has no such socket.
func socket_point(id: int, name: String) -> Vector3:
	var u := id - 1
	if u < 0 or u >= _count:
		return Vector3.ZERO
	var socket: LowPolyMesh.Socket = _sockets[_type[u]].get(name)
	var drawn := _drawn_as[u]
	if socket == null:
		return Vector3(drawn.origin.x, _middle[_type[u]], drawn.origin.z)
	return drawn * Rig.posed(socket.position, socket.rig, socket.rig2, _state[u])


## Whether unit `id`'s model has the socket `name`.
func has_socket(id: int, name: String) -> bool:
	var u := id - 1
	return u >= 0 and u < _count and _sockets[_type[u]].has(name)


## Unit `id` fired at `to` (a hit on `building`) at `now`: its type's weapon from its next socket,
## making an impact of `impact` radius at least on arrival, with a muzzle flash where the model has
## the socket; a rigged unit holds it until its aim's share reaches AIM_READY. Fired on the next
## draw, unless the unit is dying by then: no shot is drawn, only its hit reported (`arrived`).
func shoot(id: int, to: Vector3, building: int, impact: float, now: float) -> void:
	var u := id - 1
	if u < 0 or u >= _count:
		return
	_held_at[u] = now
	_held_to[u] = to
	_held_building[u] = building
	_held_impact[u] = impact


## Reads the units after a sim step, at `now` on the view's clock: those deployed in it start where
## they stand, each with its class's deploy sound, the rest move their last tick's place to the one
## before; each unit that struck a blow in it is marked; a charging unit whose blow is due within
## CHARGE_DIVE (and before the next step's) begins its dive, dated to end on the step it is due.
func after_step(now: float) -> void:
	var events := _sim.events
	for i: int in events.count:
		if events.kind[i] == BattleEvents.UNIT_HIT and events.source[i] >= 1 and events.source[i] <= _count:
			_blow[events.source[i] - 1] = 1
	var total := _sim.unit_count()
	for u: int in _count:
		_prev[u] = _cur[u]
		_cur[u] = _world(_sim.unit_position(u + 1))
		if _near_from[_type[u]] > 0.0 and _death_at[u] < 0.0:
			_step_near(u, _type[u])
			if _charges[_type[u]] == 1:
				_time_dive(u, _type[u], now)
	while _count < total:
		var u := _count
		_count += 1
		var at := _world(_sim.unit_position(u + 1))
		_type[u] = _type_of_name.get(_sim.unit_type(u + 1), 0)
		_prev[u] = at
		_cur[u] = at
		_shown[u] = at
		_yaw[u] = DEPLOY_YAW
		_phase[u] = fmod((u + 1) * PHASE_SPREAD, 1.0) * 2.0
		_gait[u] = 0.0
		_flash_at[u] = -1.0
		_death_at[u] = -1.0
		_throw_at[u] = -1.0
		_bar[u] = 1.0
		_aim[u] = 0.0
		_bank[u] = 0.0
		_shots[u] = 0
		_fired_at[u] = -1.0
		_state[u] = Color(0, 0, 0, 0)
		_drawn_as[u] = Transform3D(Basis.IDENTITY, Vector3(at.x, 0.0, at.y))
		_held_at[u] = -1.0
		_blow[u] = 0
		_go[u] = 0.0
		_dive_at[u] = -1.0
		_offset[u] = Vector2.ZERO
		_stand_to[u] = Vector2.ZERO
		_gap_left[u] = INF
		_lean_k[u] = 0.0
		_dive_for[u] = 0
		_charged[u] = 0
		_rise_at[u] = -1.0
		_spent[u] = 0
		_lies[u] = 0
		var air := _air[_type[u]] == 1
		if air:
			_air_count += 1
		audio.play(&"deploy_air" if air else &"deploy_ground", DEPLOY_JITTER)


## Unit `id` was hit: it flashes from `now`.
func hit(id: int, now: float) -> void:
	if id >= 1 and id <= _count:
		_flash_at[id - 1] = now


## How long unit `id`'s death lasts, in seconds, until its body is gone (its class's: FIGURE_DEATH
## or MACHINE_DEATH; a charging unit's its dive, CHARGE_DIVE).
func death_seconds(id: int) -> float:
	if id < 1 or id > _count:
		return MACHINE_DEATH
	if _charged[id - 1] == 1:
		return CHARGE_DIVE
	return _death_seconds[_type[id - 1]]


## Unit `id` (a charging type) set off its charge at `now`: it is posed between CHARGE_LATE and
## CHARGE_LAST of the way through its dive (a dive timed from the steps, _time_dive, is near there
## already and one further on goes on as it was; one begun late, given up, or none, is put at
## CHARGE_LATE; one already over, run out between two frames at a low frame rate, is held at
## CHARGE_LAST, the same pose to the eye), and is gone under its blast over the rest of it (its
## death, which the sim brings on the same tick, runs from the dive), so the frame its blow is drawn
## in always shows it diving, at any frame rate, and never further back than it was.
func charge(id: int, now: float) -> void:
	if id >= 1 and id <= _count:
		var u := id - 1
		var late := now - CHARGE_DIVE * CHARGE_LATE
		_charged[u] = 1
		_dive_at[u] = late if _dive_at[u] < 0.0 else maxf(minf(_dive_at[u], late), now - CHARGE_DIVE * CHARGE_LAST)
		_rise_at[u] = -1.0


## Charging unit `u` of type `t`, after a step at `now`: while it walks with no dive running, the
## steps its speed takes to close its gap to its reach (_gap_left) date its blow; once that falls
## before the next step's end plus CHARGE_DIVE, its dive begins, dated CHARGE_DIVE before the blow
## and never before `now` (later when the blow is a step off), so it ends as the blow comes whatever
## the frames and never starts part-way. A target it gave a dive up on gets no second dive (its rise
## runs out, and if the blow comes after all charge() poses it): only a new target does, which may
## cut a rise short.
func _time_dive(u: int, t: int, now: float) -> void:
	if _dive_at[u] >= 0.0 or _charged[u] == 1 or _sim.unit_state(u + 1) != BattleArmy.WALKING \
			or _gap_left[u] == INF or _speed[t] <= 0.0:
		return
	var target := _sim.unit_target(u + 1)
	if _spent[u] == 1 and target == _dive_for[u]:
		return
	var steps := ceilf(maxf(_gap_left[u], 0.0) / (_speed[t] * BattleView.TICK_SECONDS))
	var blow := now + steps * BattleView.TICK_SECONDS
	if blow - CHARGE_DIVE <= now + BattleView.TICK_SECONDS:
		_dive_at[u] = maxf(blow - CHARGE_DIVE, now)
		_dive_for[u] = target
		_spent[u] = 0
		_rise_at[u] = -1.0


## Whether unit `id`'s charge went off (charge()): its death is its dive's end, under its blast.
func charging(id: int) -> bool:
	return id >= 1 and id <= _count and _charged[id - 1] == 1


## Unit `id`'s body's middle as last drawn (its model's middle through its drawn transform, its fall
## and its flight in it): where an effect that covers the body goes.
func body_point(id: int) -> Vector3:
	if id < 1 or id > _count:
		return Vector3.ZERO
	return _drawn_as[id - 1] * _box[_type[id - 1]].get_center()


## Unit `id` died: it falls and fades from `now`.
func die(id: int, now: float) -> void:
	if id >= 1 and id <= _count and _death_at[id - 1] < 0.0:
		# A diving unit's death runs from its dive, which its blow ends.
		_death_at[id - 1] = _dive_at[id - 1] if _charged[id - 1] == 1 else now
		if _air[_type[id - 1]] == 1:
			_air_count -= 1


## How many air units are deployed and alive (BattleView holds the engines' loop while any is).
func air_alive() -> int:
	return _air_count


## Unit `id` was thrown from the field point `from`: it flies from there to its new place from `now`.
func throw_unit(id: int, from: Vector2i, now: float) -> void:
	if id >= 1 and id <= _count:
		_throw_at[id - 1] = now
		_throw_from[id - 1] = _world(from)


## Draws every unit at `alpha` of the way from the last tick but one to the last, at `now`, the
## battle's clock, `delta` seconds of it after the last frame, in the far versions when `far`;
## damaged ones get a bar in `effects`.
func draw(alpha: float, now: float, delta: float, effects: BattleEffects, far: bool) -> void:
	if far != _far_shown:
		_far_shown = far
		for t: int in _types.size():
			var meshes := _far[t] if far else _near[t]
			_bodies[t].mesh = meshes.body
			_outlines[t].mesh = meshes.outline
	_drawn.fill(0)
	for t: int in _types.size():
		_turn[t] = 1.0 - exp(-_turn_rate[t] * delta)
	var ease_gait := minf(1.0, GAIT_EASE * delta)
	var ease_bar := minf(1.0, BAR_EASE * delta)
	var ease_aim := minf(1.0, AIM_EASE * delta)
	var ease_bank := 1.0 - exp(-BANK_EASE * delta)
	var ease_go := 1.0 - exp(-GO_EASE * delta)
	for u: int in _count:
		var t := _type[u]
		var dying := _death_at[u] >= 0.0
		var fade := 0.0
		if dying:
			fade = (now - _death_at[u]) / (CHARGE_DIVE if _charged[u] == 1 else _death_seconds[t])
			if fade >= 1.0:
				continue
			fade = maxf(fade, 0.0)
		var id := u + 1
		var at := _prev[u].lerp(_cur[u], alpha)
		var lift := 0.0
		if _throw_at[u] >= 0.0:
			var k := (now - _throw_at[u]) / THROW_SECONDS
			if k >= 1.0:
				_throw_at[u] = -1.0
			else:
				at = _throw_from[u].lerp(_cur[u], k)
				lift = THROW_HEIGHT * 4.0 * k * (1.0 - k)
		var state := _sim.unit_state(id)
		var target := _sim.unit_target(id)
		if _melee[t] == 1:
			# Held as it dies, so a body falling at the wall stays there.
			if not dying:
				_offset[u] = _offset[u].move_toward(_stand_to[u], STAND_EASE * delta)
			at += _offset[u]
		elif _charges[t] == 1 and not dying:
			if _dive_at[u] >= 0.0 and _charged[u] == 0 and state != BattleArmy.DEAD \
					and (now - _dive_at[u] > CHARGE_DIVE + CHARGE_WAIT or target != _dive_for[u]):
				_give_up_dive(u, now)
		var moved := at.distance_to(_shown[u])
		_shown[u] = at
		var facing := Vector2.ZERO
		if state == BattleArmy.ATTACKING and _centres.has(target):
			facing = _centres[target] - at
		else:
			var heading := _sim.unit_heading(id)
			facing = Vector2(heading.x, heading.y)
		var was := _yaw[u]
		if facing.length_squared() > 0.0001 and not dying:
			_yaw[u] = lerp_angle(_yaw[u], atan2(facing.x, facing.y), _turn[t])
		var stepping := false
		if _leg[t] > 0.0:
			var swung := absf(angle_difference(was, _yaw[u]))
			stepping = swung > TURN_STEPPING * delta and lift == 0.0 and not dying
			if stepping:
				moved += swung * _hip_out[t]
		var aiming := _aims[t] == 1 and state == BattleArmy.ATTACKING and not dying
		var walking := (moved > WALKING and lift == 0.0 and not dying and not aiming) or stepping
		_gait[u] = move_toward(_gait[u], 1.0 if walking and _aim[u] == 0.0 else 0.0, ease_gait)
		var moving := 1.0 if walking else 0.0
		if _hovers[t] == 1 or _charges[t] == 1:
			_go[u] = lerpf(_go[u], moving, ease_go)
		if _aims[t] == 1 or _attack_pitch[t] > 0.0:
			var attacking := state == BattleArmy.ATTACKING and not dying
			_aim[u] = move_toward(_aim[u], 1.0 if attacking and _gait[u] == 0.0 and _bank[u] == 0.0 else 0.0, ease_aim)
		_phase[u] = fmod(_phase[u] + moved / _stride[t], 2.0)
		if _wheeled[t] == 1 and aiming and _gait[u] > 0.0:
			_phase[u] = move_toward(_phase[u], roundf(_phase[u]), ROLL_OUT * delta)
		if _hovers[t] == 1 and delta > 0.0:
			if aiming or _aim[u] > 0.0 or dying:
				_bank[u] = move_toward(_bank[u], 0.0, _bank_max[t] * ease_aim)
			else:
				var turned := -angle_difference(was, _yaw[u]) / delta
				var banking := clampf(turned * BANK_GAIN, -_bank_max[t], _bank_max[t])
				_bank[u] = lerpf(_bank[u], banking, ease_bank)
		var flash := 0.0
		if _flash_at[u] >= 0.0:
			var since := now - _flash_at[u]
			flash = 1.0 - since / HIT_SECONDS if since >= 0.0 and since < HIT_SECONDS else 0.0
		var placed := Transform3D(Basis(Vector3.UP, _yaw[u] + _aim_yaw[t] * _aim[u]),
			Vector3(at.x, lift + _altitude[t], at.y))
		if dying:
			placed = placed * _fallen(u, t, fade)
		elif _dive_at[u] >= 0.0 and now >= _dive_at[u]:
			placed = placed * _dive(t, minf((now - _dive_at[u]) / CHARGE_DIVE, 1.0))
		elif _rise_at[u] >= 0.0:
			var up := (now - _rise_at[u]) / CHARGE_RISE
			if up >= 1.0:
				_rise_at[u] = -1.0
			else:
				placed = placed * _dive(t, 1.0 - smoothstep(0.0, 1.0, up))
		elif now - _fired_at[u] < _kick_for[t] or now - _flash_at[u] < FLINCH_SECONDS \
				or (_leg[t] > 0.0 and _gait[u] > 0.0) or (_melee[t] == 1 and _aim[u] > 0.0 and (now - _fired_at[u] < Rig.PUNCH_BACK
					or now - _fired_at[u] > _fire_seconds[t] - Rig.WIND_SECONDS)) \
				or (_charges[t] == 1 and _lean_k[u] > 0.0 and _go[u] > 0.0) or (_attack_pitch[t] > 0.0 and _aim[u] > 0.0) \
				or (_hovers[t] == 1 and (absf(moving - _go[u]) > GO_STILL or (_lean[t] > 0.0 and _go[u] > GO_STILL))):
			placed = placed * _body(u, t, now, moving)
		var basis := placed.basis
		var origin := placed.origin
		var x := _phase[u]
		if _hovers[t] == 1:
			x = Rig.BANK_BASE + _bank[u]
		elif _fall[t] == Fall.WALKER:
			x += Rig.HEAVY_BASE
		var custom := Color(x, _gait[u] * _hop[t], flash, fade)
		if _aims[t] == 1 and _aim[u] > 0.0:
			# The fire phase (_fire_phase), inline: the seconds since the shot, else the wind-up.
			var fire := Rig.STRIKE_SECONDS
			if _fired_at[u] >= 0.0:
				var since := now - _fired_at[u]
				if since < _burst_for[t]:
					fire = fmod(since, _burst_gap[t])
				elif since < Rig.STRIKE_SECONDS:
					fire = since
				else:
					fire += Rig.WIND_SHARE * clampf(1.0 - (_fire_seconds[t] - since) / Rig.WIND_SECONDS, 0.0, 1.0)
			custom = Color(fire + 2.0 * ((_shots[u] + 1) % 2), -_aim[u], flash, fade)
		_state[u] = custom
		_drawn_as[u] = Transform3D(basis, origin)
		_buffers[t].put(_drawn[t], basis, origin, Color.WHITE, custom)
		if _blow[u] == 1:
			_blow[u] = 0
			if _held_at[u] < 0.0:
				_fired_at[u] = now
				_shots[u] += 1
		if _held_at[u] >= 0.0 and dying:
			# Held as it died (its blow and its death on one tick, or its aim still rising): no shot
			# leaves a dying unit, but the sim's hit stands, so the building is flashed and heard.
			_held_at[u] = -1.0
			if effects.arrived.is_valid() and _held_building[u] != 0:
				effects.arrived.call(_held_building[u], 0, false)
		elif _held_at[u] >= 0.0 and (_aims[t] == 0 or _aim[u] >= AIM_READY or not aiming):
			_held_at[u] = -1.0
			_fired_at[u] = now
			_shots[u] += 1
			var from := _muzzle_at(u, basis, origin)
			effects.fire(_weapons[t], from, _held_to[u], _held_building[u], 0, _held_impact[u], now,
				_socket_of(u) != null, 0.0, id)
		_drawn[t] += 1
		if not dying:
			var whole := float(_sim.unit_max_hp(id))
			var left := float(_sim.unit_hp(id)) / whole if whole > 0.0 else 1.0
			_bar[u] = lerpf(_bar[u], left, ease_bar)
			if left < 1.0:
				effects.bar(Vector3(at.x, _top[t] + BAR_OVER + lift, at.y), _bar[u], MaterialKit.ENERGY)
	var started := Time.get_ticks_usec() if Profile.enabled else 0
	for t: int in _types.size():
		if _drawn[t] == 0 and _drawn_last[t] == 0:
			continue
		_drawn_last[t] = _drawn[t]
		_bodies[t].buffer = _buffers[t].data
		_bodies[t].visible_instance_count = _drawn[t]
		_outlines[t].buffer = _buffers[t].data
		_outlines[t].visible_instance_count = _drawn[t]
	if Profile.enabled:
		Profile.since(&"units_upload", started)


## Unit `u` of type `t`'s body layer at `now`, `moving` 1 while it walks or flies, else 0: a
## transform in its model's space, under its fall, that moves every part and the outline together.
## Its last shot's kick (RECOIL: pitched back about its feet, or a hovering or flying one's middle,
## and shoved back, instantly, easing home; a burst's each round kicks again; a hovering type springs
## past its rest once; a lift rises and settles), a melee blow's lunge and its wind-up's rock back
## (LUNGE, WIND_PITCH), an air unit's dive at what it shoots (ATTACK_PITCH), a hit's flinch (FLINCH_SECONDS: a figure squashed
## and shoved, a machine shoved and pitched back, an aircraft dropped too), a hovering type's rock
## as it sets off and stops and its lean into its flight (ROCK, LEAN), and a charging type's lean as
## it runs in on its target (CHARGE_LEAN). The identity when none acts.
func _body(u: int, t: int, now: float, moving: float) -> Transform3D:
	var pitch := 0.0
	var shove := 0.0
	var rise := 0.0
	var squash := 0.0
	var recoil := _recoil[t]
	if recoil.w > 0.0 and _fired_at[u] >= 0.0:
		var since := now - _fired_at[u]
		if since < _burst_for[t]:
			since = fmod(since, _burst_gap[t])
		if since < recoil.w:
			var x := since / recoil.w
			var k := (1.0 - x) * (1.0 - x)
			if _hovers[t] == 1:
				k *= cos(2.5 * PI * x)
			pitch -= recoil.x * k
			shove -= recoil.y * k
			if _fall[t] == Fall.FIGURE:
				squash += KICK_SQUASH * k
			rise += recoil.z * smoothstep(0.0, 0.25, x) * (1.0 - smoothstep(0.25, 1.0, x))
	if _flash_at[u] >= 0.0:
		var since := now - _flash_at[u]
		if since >= 0.0 and since < FLINCH_SECONDS:
			var k := 1.0 - since / FLINCH_SECONDS
			k *= k
			shove -= FLINCH_SHOVE * k
			match _fall[t]:
				Fall.FIGURE:
					squash += FLINCH_SQUASH * k
				Fall.AIRCRAFT:
					rise -= FLINCH_DROP * k
					pitch -= FLINCH_PITCH * k
				_:
					pitch -= FLINCH_PITCH * k
	if _hovers[t] == 1:
		pitch += _lean[t] * _go[u] + _rock[t] * (moving - _go[u])
	if _attack_pitch[t] > 0.0 and _aim[u] > 0.0:
		var target := _sim.unit_target(u + 1)
		if _centres.has(target):
			var down := atan2(_middle[t] - BattleView.HIT_HEIGHT, maxf(_face_gap(_shown[u], target), 0.01))
			pitch += minf(down, _attack_pitch[t]) * _aim[u]
	if _leg[t] > 0.0 and _gait[u] > 0.0:
		# The planted leg's tilt lifts its foot off the ground: the body comes down by as much.
		var x := _phase[u]
		var planted := Rig.heavy_step(x) if fposmod(x - 0.5, 2.0) < 1.0 else Rig.heavy_step(x + 1.0)
		rise -= _leg[t] * (1.0 - cos(Rig.HEAVY_HIP * _gait[u] * _hop[t] * planted))
	if _melee[t] == 1 and _aim[u] > 0.0 and _fired_at[u] >= 0.0:
		var since := now - _fired_at[u]
		var strike := smoothstep(0.0, Rig.PUNCH_OUT, since) * (1.0 - smoothstep(Rig.PUNCH_HOLD, Rig.PUNCH_BACK, since))
		var wind := clampf((_fire_phase(u, t, now) - Rig.STRIKE_SECONDS) / Rig.WIND_SHARE, 0.0, 1.0)
		shove += LUNGE * strike * _aim[u]
		pitch += (LUNGE_PITCH * strike - WIND_PITCH * wind) * _aim[u]
	if _charges[t] == 1:
		pitch += CHARGE_LEAN * _go[u] * _lean_k[u]
	if pitch == 0.0 and shove == 0.0 and rise == 0.0 and squash == 0.0:
		return Transform3D.IDENTITY
	var basis := Basis(Vector3.RIGHT, pitch)
	if squash != 0.0:
		basis = basis * Basis.from_scale(Vector3(1.0 + squash * 0.5, 1.0 - squash, 1.0 + squash * 0.5))
	var pivot := _pivot[t]
	return Transform3D(basis, pivot - basis * pivot + Vector3(0.0, rise, shove))


## Unit `u` of type `t`'s fire phase at `now` (Rig): the seconds since its last shot (a burst's
## last round, so each round kicks), up to
## Rig.STRIKE_SECONDS, then over the Rig.WIND_SECONDS before its next is due (its type's seconds
## between shots after the last) Rig.STRIKE_SECONDS plus Rig.WIND_SHARE times the wind-up's share;
## Rig.STRIKE_SECONDS, at rest, before its first.
func _fire_phase(u: int, t: int, now: float) -> float:
	if _fired_at[u] < 0.0:
		return Rig.STRIKE_SECONDS
	var since := now - _fired_at[u]
	if since < _burst_for[t]:
		return fmod(since, _burst_gap[t])
	if since < Rig.STRIKE_SECONDS:
		return since
	var wind := clampf(1.0 - (_fire_seconds[t] - since) / Rig.WIND_SECONDS, 0.0, 1.0)
	return Rig.STRIKE_SECONDS + Rig.WIND_SHARE * wind


## How many units are drawn this frame, every type.
func drawn() -> int:
	var total := 0
	for n: int in _drawn:
		total += n
	return total


## Unit `u` of type `t` `fade` of the way through its death, in its model's space: fallen as its
## class falls (Fall) over FALL_SHARE of it (an aircraft over all of it), faster as it goes, a
## hovering or flying one brought down to the ground (from its flight's lift, _altitude, too), and
## lifted so the lowest of its extreme points is never below the ground: those as built and those
## posed dead, in the share the rig has posed it dead (Rig.DIE_SPAN). A charging unit dives (_dive).
func _fallen(u: int, t: int, fade: float) -> Transform3D:
	if _charged[u] == 1:
		return _dive(t, fade)
	var share := 1.0 if _fall[t] == Fall.AIRCRAFT else FALL_SHARE
	var landed := clampf((fade - share) / BOUNCE_SHARE, 0.0, 1.0) if fade > share else 0.0
	if _lies[u] == 1:
		return _landing(t, _lain[u], landed)
	var lin := minf(fade / share, 1.0)
	var fall := lin * lin
	var box := _box[t]
	var pivot := Vector3.ZERO
	var turn := Basis.IDENTITY
	var shift := Vector3.ZERO
	var drop := 0.0
	var side := 1.0 if u % 2 == 0 else -1.0
	match _fall[t]:
		Fall.FIGURE:
			var away := _fall_way(u, t)
			turn = Basis(Vector3(away.z, 0.0, -away.x), TOPPLE * fall)
			shift = away * KNOCK_BACK * lin
		Fall.WALKER:
			turn = Basis(Vector3.RIGHT, WALKER_PITCH * fall) * Basis(Vector3.BACK, side * WALKER_ROLL * fall)
			drop = box.size.y * fall
		Fall.MACHINE:
			var roll := fall
			drop = box.position.y * fall
			if _hovers[t] == 1:
				drop = box.position.y * smoothstep(0.0, HOVER_FAIL, lin)
				roll = clampf((lin - HOVER_FAIL) / (1.0 - HOVER_FAIL), 0.0, 1.0)
				roll *= roll
			pivot = Vector3(side * box.end.x, 0.0, 0.0)
			turn = Basis(Vector3.BACK, -side * _roll[t] * roll)
		Fall.AIRCRAFT:
			pivot = box.get_center()
			turn = Basis(Vector3.UP, TAU * SPIRAL_TURNS * fall) * Basis(Vector3.RIGHT, DIVE_PITCH * fall) \
				* Basis(Vector3.BACK, DIVE_ROLL * fall)
			drop = box.end.y * fall
	var fallen := Transform3D(turn, pivot - turn * pivot + shift)
	var dead := smoothstep(0.0, Rig.DIE_SPAN, fade)
	var lowest := _lowest(fallen, _hull_dead[t] if dead >= 0.5 else _hull[t])
	var altitude := _altitude[t]
	fallen.origin.y += maxf(-drop - altitude * fall, GROUND_MARGIN * fall - lowest - altitude)
	if lin >= 1.0 and dead >= 1.0:
		_lain[u] = fallen
		_lies[u] = 1
	return _landing(t, fallen, landed)


## A fall `fallen` of type `t`, `landed` of the way through its landing: a figure bounces, a walker
## is squashed about the ground.
func _landing(t: int, fallen: Transform3D, landed: float) -> Transform3D:
	if landed <= 0.0 or landed >= 1.0:
		return fallen
	var landing := sin(PI * landed)
	if _fall[t] == Fall.FIGURE:
		fallen.origin.y += BOUNCE * landing
	elif _fall[t] == Fall.WALKER:
		fallen = Transform3D.IDENTITY.scaled(Vector3(1.0, 1.0 - LAND_SQUASH * landing, 1.0)) * fallen
	return fallen


## The way figure `u` of type `t` falls, in its model's space: along the screen's width (the
## battle camera's fixed yaw, IsoCamera.YAW_DEG), so it lies across the screen and reads as fallen,
## on the side behind it rather than before it.
func _fall_way(u: int, t: int) -> Vector3:
	var across := Basis(Vector3.UP, deg_to_rad(IsoCamera.YAW_DEG)) * Vector3.RIGHT
	var facing := Basis(Vector3.UP, _yaw[u] + _aim_yaw[t] * _aim[u])
	var away := facing.inverse() * across
	return -away if away.z > 0.0 else away


## A charging unit of type `t` `k` of the way through its dive (CHARGE_DIVE): pitched forward about
## its feet onto its target, leaping forward and up on an arc.
func _dive(t: int, k: float) -> Transform3D:
	var turn := Basis(Vector3.RIGHT, CHARGE_PITCH * smoothstep(0.0, 1.0, k))
	var dived := Transform3D(turn, Vector3(0.0, CHARGE_HOP * sin(PI * k), CHARGE_REACH * k))
	dived.origin.y += maxf(0.0, GROUND_MARGIN - _lowest(dived, _hull[t]))
	return dived


## The lowest of `points` (a model's extreme points) moved by `by`.
static func _lowest(by: Transform3D, points: PackedVector3Array) -> float:
	var lowest := INF
	for point: Vector3 in points:
		lowest = minf(lowest, (by * point).y)
	return lowest


## The socket unit `u`'s last counted shot leaves (`_shots` is stepped before it is read): its
## weapon record's sockets in turn, the shot's index from 0 picking one; null where the model has
## none.
func _socket_of(u: int) -> LowPolyMesh.Socket:
	var names := _weapons[_type[u]].sockets
	if names.is_empty():
		return null
	return _sockets[_type[u]].get(names[(_shots[u] - 1) % names.size()])


## Unit `u`'s muzzle in the world, drawn with `basis` at `origin`: the socket of its last counted
## shot (_socket_of), posed by the state it was last drawn in, or its middle.
func _muzzle_at(u: int, basis: Basis, origin: Vector3) -> Vector3:
	var socket := _socket_of(u)
	if socket == null:
		return Vector3(origin.x, _middle[_type[u]], origin.z)
	return origin + basis * Rig.posed(socket.position, socket.rig, socket.rig2, _state[u])


## Where a melee unit of type `t`, at the ground point `at`, with `target` its target, is drawn
## standing off it (its offset):
## towards its target's face, as far as its fist's reach at a punch's full stretch leaves short of it
## and STAND_INSET in, at most STAND_OFF, stepped in over the last STAND_RAMP of its way to its reach;
## none while it has no building as its target.
func _stand_off(t: int, target: int, at: Vector2) -> Vector2:
	if not _centres.has(target):
		return Vector2.ZERO
	var gap := _face_gap(at, target)
	if gap <= 0.0:
		return Vector2.ZERO
	var centre := _centres[target]
	var half: float = _sizes.get(target, 1) * 0.5
	var face := at.clamp(centre - Vector2(half, half), centre + Vector2(half, half))
	var want := clampf(gap + STAND_INSET - _reach[t], 0.0, STAND_OFF) \
		* clampf(1.0 - (gap - _range[t]) / STAND_RAMP, 0.0, 1.0)
	return (face - at) / gap * want


## A melee or charging unit `u` of type `t`, once a sim step, from its place in the sim and its target:
## a melee one's stand-off to ease towards (_stand_off, none far from its target); a charging one's
## way still to go to its reach and its run-in lean's share (none far from it).
func _step_near(u: int, t: int) -> void:
	var target := _sim.unit_target(u + 1)
	var at := _cur[u]
	var near := _centres.has(target) and at.distance_squared_to(_centres[target]) < _near_from[t] * _near_from[t]
	if _melee[t] == 1:
		_stand_to[u] = _stand_off(t, target, at) if near else Vector2.ZERO
		return
	var gap := _face_gap(at, target) if near else INF
	_gap_left[u] = gap - _range[t]
	_lean_k[u] = clampf(1.0 - gap / CHARGE_RUN_IN, 0.0, 1.0)


## Unit `u` gives up the dive it began, its blow not come: it gets back up from `now`, and dives on
## that target no more (_time_dive).
func _give_up_dive(u: int, now: float) -> void:
	_dive_at[u] = -1.0
	_rise_at[u] = now
	_spent[u] = 1


## How far the ground point `at` is from building `building`'s footprint (world units, 0 inside it).
func _face_gap(at: Vector2, building: int) -> float:
	var centre := _centres[building]
	var half: float = _sizes.get(building, 1) * 0.5
	return at.distance_to(at.clamp(centre - Vector2(half, half), centre + Vector2(half, half)))


## The ground point (world x and z) of a field point.
func _world(at: Vector2i) -> Vector2:
	return Vector2(at.x / 1000.0 - _grid.x * 0.5, at.y / 1000.0 - _grid.y * 0.5)


func _resize(capacity: int) -> void:
	_type.resize(capacity)
	_prev.resize(capacity)
	_cur.resize(capacity)
	_shown.resize(capacity)
	_yaw.resize(capacity)
	_phase.resize(capacity)
	_gait.resize(capacity)
	_flash_at.resize(capacity)
	_death_at.resize(capacity)
	_throw_at.resize(capacity)
	_throw_from.resize(capacity)
	_bar.resize(capacity)
	_aim.resize(capacity)
	_bank.resize(capacity)
	_shots.resize(capacity)
	_drawn_as.resize(capacity)
	_fired_at.resize(capacity)
	_state.resize(capacity)
	_held_at.resize(capacity)
	_go.resize(capacity)
	_dive_at.resize(capacity)
	_lain.resize(capacity)
	_lies.resize(capacity)
	_offset.resize(capacity)
	_stand_to.resize(capacity)
	_gap_left.resize(capacity)
	_lean_k.resize(capacity)
	_dive_for.resize(capacity)
	_charged.resize(capacity)
	_rise_at.resize(capacity)
	_spent.resize(capacity)
	_blow.resize(capacity)
	_held_to.resize(capacity)
	_held_building.resize(capacity)
	_held_impact.resize(capacity)


## Whether any part of a mesh has the surface flag `flag`: Surf.BOB for a hovering or flying
## unit's.
static func _has_flag(mesh: Mesh, flag: int) -> bool:
	var arrays := mesh.surface_get_arrays(0)
	var uv2s: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	for uv2: Vector2 in uv2s:
		if (roundi(uv2.y) & flag) != 0:
			return true
	return false


## The yaw a type turns by at full aim so that its aimed `muzzle` (on Rig.AIM, posed aimed) points
## ahead: minus its level direction's angle off +Z, or 0 for none, or within AIM_YAW_VERTICAL of
## vertical.
static func _muzzle_yaw(muzzle: LowPolyMesh.Socket) -> float:
	if muzzle == null or (roundi(muzzle.rig.w) != Rig.AIM and roundi(muzzle.rig2.w) != Rig.AIM):
		return 0.0
	var ahead := Rig.posed_direction(muzzle.direction, muzzle.rig, muzzle.rig2, Color(1, -1, 0, 0)).normalized()
	if absf(ahead.y) > cos(AIM_YAW_VERTICAL):
		return 0.0
	return -atan2(ahead.x, ahead.z)


## A mesh's extreme points (_extremes) posed dead (the rig's death pose at its end, Rig), from every
## DEAD_SAMPLE-th vertex: worked out once a mesh and kept (_dead_hulls), since they depend on the
## mesh alone.
static func _dead_extremes(mesh: Mesh) -> PackedVector3Array:
	if _dead_hulls.has(mesh):
		return _dead_hulls[mesh]
	var arrays := mesh.surface_get_arrays(0)
	var all: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var vertices := PackedVector3Array()
	var inner: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM1]
	var outer: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM2]
	var dead := Color(0, 0, 0, 1)
	for i: int in range(0, all.size(), DEAD_SAMPLE):
		var rig := Vector4(inner[i * 4], inner[i * 4 + 1], inner[i * 4 + 2], inner[i * 4 + 3])
		var rig2 := Vector4(outer[i * 4], outer[i * 4 + 1], outer[i * 4 + 2], outer[i * 4 + 3])
		vertices.append(Rig.posed(all[i], rig, rig2, dead) if rig.w != 0.0 or rig2.w != 0.0 else all[i])
	var points := _extremes_of(vertices)
	_dead_hulls[mesh] = points
	return points


## The vertices of a mesh furthest along each of the 26 directions to a cube's faces, edges and
## corners: whichever way the model is turned, its lowest vertex is one of these or close to it.
static func _extremes(mesh: Mesh) -> PackedVector3Array:
	return _extremes_of(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])


## The points of `vertices` furthest along each of the 26 directions (_extremes).
static func _extremes_of(vertices: PackedVector3Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	for x: int in range(-1, 2):
		for y: int in range(-1, 2):
			for z: int in range(-1, 2):
				if x == 0 and y == 0 and z == 0:
					continue
				var along := Vector3(x, y, z)
				var best := vertices[0]
				for v: Vector3 in vertices:
					if v.dot(along) > best.dot(along):
						best = v
				points.append(best)
	return points


## The pivot of the first part of a mesh rigged on `channel` as its own joint (zero for none): a
## walker's left hip joint's on Rig.HIP_HEAVY_L.
static func _joint(mesh: Mesh, channel: int) -> Vector3:
	var arrays := mesh.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_CUSTOM1] == null:
		return Vector3.ZERO
	var joints: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM1]
	for i: int in range(3, joints.size(), 4):
		if roundi(joints[i]) == channel:
			return Vector3(joints[i - 3], joints[i - 2], joints[i - 1])
	return Vector3.ZERO


## Whether any part of a mesh is rigged on `channel`, as its own joint or its parent's.
static func _has_channel(mesh: Mesh, channel: int) -> bool:
	var arrays := mesh.surface_get_arrays(0)
	for slot: int in [Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2]:
		if arrays[slot] == null:
			return false
		var joints: PackedFloat32Array = arrays[slot]
		for i: int in range(3, joints.size(), 4):
			if roundi(joints[i]) == channel:
				return true
	return false


## Whether any part of a mesh is rigged on a channel that reads the aim (Rig.AIMING), as its own
## joint or its parent's.
static func _aiming(mesh: Mesh) -> bool:
	for channel: int in Rig.AIMING:
		if _has_channel(mesh, channel):
			return true
	return false


func _multimesh(mesh: Mesh, count: int, area: AABB, shadow: bool) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = count
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = area
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return multimesh
