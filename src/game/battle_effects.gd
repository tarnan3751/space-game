class_name BattleEffects
extends Node3D
## The battle's effects (docs/reference/battle-view.md), each kind batched into one MultiMesh so a
## battle's worth of them costs a fixed handful of draws. A weapon's shot (fire(), by its Weapons
## record) flies as its own projectile: a glowing bolt of its size (lasers, rifle bolts, tracers,
## plasma, the orbital cannon's comet, shells; straight or on an arc, leaving smoke or glowing wisps
## behind), a missile on a lofted arc with its flame, a bomb falling from its bay, an EMP pulse ring
## travelling to its target, or a stretched glow between the ends (a railgun's instant streak, a
## held beam, the gravity well's vortex), or the arc tower's lightning with its branches. It
## leaves its muzzle with a flash (a comic star facing the camera, or a swelling ring) and lands
## by its record's impact (land()): sparks, a ring, a blast (a fireball, rings, smoke, a scorch,
## debris), a burst in the air, a plasma splash, a burn or EMP arcs, with a glow decal under it
## for its light (an additive disc on the ground: no light node). Under them: the impacts
## (expanding hologram discs that fade), the smoke puffs (trails, dust, smoke columns), the
## sparks, the debris (chunks thrown on arcs that settle and shrink away), the stun crackle on a
## stunned unit, the scorch marks, the strips fallen walls leave, the health bars, and the
## abilities' (a repair swarm's dome, an orbital strike's crosshair until it lands and its smoke
## after; each a Timed list). A shield generator's pool draws as a faint hologram dome of its own
## while it is up, flickering when it absorbs.
##
## BattleView and BattleUnits feed it from the sim's events and the view's clock (seconds of
## battle shown, which a faster speed runs faster); nothing here reads the sim. Each list is a
## fixed-size set of packed arrays with a live count, an ended entry swapped with the last, so a
## frame allocates nothing, and an entry may start later than it is added (a burst's later bolts,
## a death's blast), drawn at no size until then. A projectile that arrives calls `arrived` with
## the building and the unit it was aimed at (0 for none), for BattleView's hit flashes; an
## instant one (a streak, a beam, lightning) calls it at once. Its sounds and BattleView's go
## through sound(), dated on the battle's clock (docs/reference/audio.md, **Battle**).

## Floats per instance in a buffer: a 3D transform (three rows of four), a colour and custom data.
const FLOATS := 20
## How many of each can be on screen at once; more are dropped (the oldest stays).
const MAX_BOLTS := 384
const MAX_MISSILES := 64
const MAX_BOMBS := 32
const MAX_PULSES := 32
const MAX_BEAMS := 64
const MAX_RINGS := 64
## Gravity well vortices at once: one a held unit (a well reaching 12 cells holds every air unit
## in it; a full air raid is about a dozen in one well's reach), two instances each.
const MAX_VORTICES := 24
const MAX_SPARKS := 96
const MAX_DEBRIS := 192
const MAX_PUFFS := 384
const MAX_GLOWS := 128
## Stun crackles at once: two live a disabled building as its beats join (82 for 41) and the EMP
## towers' stunned units (about two a tower), so 128.
const MAX_STUNS := 128
const MAX_IMPACTS := 256
const MAX_ARCS := 96
const MAX_SCORCH := 64
const MAX_BARS := 768
## The abilities' effects at once: swarm domes, strike markers.
const MAX_ABILITY_EFFECTS := 32
## Rings on the ground at once (ground_ring), counted for the worst case at Command Center 10: a
## disabled building's beat, one live each, 41 at most (the 38 armed defences and the 3 shield
## generators); the ability stock of six, at most five strikes (eight each reserved at the cast:
## four countdown rings and four down the bolt) and an EMP (two), 42; the shields' hit rings, one a
## generator at a time, 3; the orbital cannon's warning, 1; the grav traps' tightening rings, three
## each, 18: 105, so 128. The anim_effects scenario's crowd checks none is dropped.
const MAX_GROUND_RINGS := 128
## Muzzle flashes at once, and how long one lasts.
const MAX_FLASHES := 128
const FLASH_SECONDS := 0.1
## A missile's backblast at its tube: puffs thrown back along its launch, their size and life.
const BACKBLAST_PUFFS := 2
const BACKBLAST_SIZE := 0.16
const BACKBLAST_SECONDS := 0.5
## A swarm dome's height for its radius; a strike's: how long its bolt falls from the sky before it
## lands (five ticks), its width, how far over the target's top its crosshair hovers and how big it
## is; its countdown, a ring closing on the marker every STRIKE_COUNT_STEP from STRIKE_COUNT_FROM
## times its radius; the rings sliding down its bolt as it falls; the white flash of the whole
## column as it lands, and how wide it is for the strike's radius.
const DOME_HEIGHT := 0.45
const SKY_BOLT_SECONDS := 0.25
const SKY_BOLT_WIDTH := 1.3
const HOVER_OVER := 0.9
const HOVER_SIZE := 0.8
const STRIKE_COUNT_STEP := 0.4
const STRIKE_COUNT_FROM := 0.6
const STRIKE_SLIDES := 4
const STRIKE_FLASH_SECONDS := 0.08
const STRIKE_FLASH_WIDTH := 0.5
## The fireball's radius as a share of the strike's, and its smoke: puffs over the ground, how long
## they rise, and the column after them.
const FIREBALL_SHARE := 1.0
const STRIKE_SMOKE_PUFFS := 6
const STRIKE_SMOKE_SECONDS := 1.8
const STRIKE_SMOKE_COLUMN := 1.5
## The orbital cannon's comet's warning on the ground: how long before it lands a ring starts
## closing on the spot, and from how much wider.
const BALL_WARNING := 0.25
const BALL_WARNING_FROM := 1.2
## A bolt's shortest flight.
const BOLT_MIN_SECONDS := 0.06
## A missile's shortest flight and least loft (world units); a bomb's fall (world units a second
## squared) and its shortest and longest drop.
const MISSILE_MIN_SECONDS := 0.25
const MISSILE_MIN_LOFT := 0.6
const BOMB_GRAVITY := 14.0
const BOMB_MIN_SECONDS := 0.3
const BOMB_MAX_SECONDS := 0.8
## How often a projectile with a trail leaves a puff (seconds of battle), and a sparkle trail's
## stars' size against the bolt's width as drawn.
const TRAIL_STEP := 0.04
const STAR_TRAIL := 0.6
## A streak's life, a ring flash's, a burst of sparks', a glow decal's, a blast's fireball's (per
## size, small to big), a debris chunk's, and how fast debris falls.
const STREAK_SECONDS := 0.12
## A beam's least width (world units) as it fades, and how often its slugs travel its length.
const BEAM_LEAST := 0.04
const BEAM_FLOW := 2.5
## A grav trap's pull (pull()): its beam's width against the trap's record's, how it thins (held,
## then gone, as a held beam's), and how many are drawn at once: as many as the vortices they core
## (MAX_VORTICES), so a trap catching a dense crowd leaves the beam pool's other places to the
## defences' shots (measured: 100 rangers on one trap by two ion beams and three railguns refused 4
## shots with pulls uncapped, none capped).
const PULL_WIDTH := 0.6
const PULL_THINNING := 6.0
const MAX_PULLS := MAX_VORTICES
## A railgun's streak: the rings it leaves along its path (STREAK_RING_SPACING apart from the
## muzzle, as many as fit short of the target, one STREAK_RING_GAP after the last), their size
## against its width, and their life.
const STREAK_RINGS := 3
const STREAK_RING_SPACING := 1.3
const STREAK_RING_GAP := 0.04
const STREAK_RING_SIZE := 2.2
const STREAK_RING_SECONDS := 0.16
const RING_SECONDS := 0.22
const SPARK_SECONDS := 0.22
const GLOW_SECONDS := 0.28
const BLAST_SECONDS: Array[float] = [0.3, 0.36, 0.48]
## A fireball's lobes round its dome, and how far its ink shell stands out (a share of its size).
const BURST_LOBES := 7
const BURST_INK := 0.07
const DEBRIS_SECONDS := 2.2
const DEBRIS_GRAVITY := 12.0
## How far short of the point it was aimed at a shot's impact lands at least (world units).
const SURFACE := 0.35
## How long a scorch mark lasts; its colour, a deep violet-brown, its alpha at its middle, falling
## to nothing at its rim; its lobes and how far they reach in and out.
const SCORCH_SECONDS := 12.0
const SCORCH_TINT := Color("3a2440")
const SCORCH_ALPHA := 0.55
const SCORCH_LOBES := 5
const SCORCH_LOBE_REACH := 0.2
## A vortex: its strands' turns along the beam, how fast they turn (radians a second: their bands
## scroll towards the well), its fade in and out, its sheath's pulse (a second) and how far it
## swells, and how often its ends emit: a ring tightening round the held unit (its life, its size
## there), a ring sliding down the beam to the well (how long it takes, its size against the beam's
## width, how much it narrows on the way); and the well's own while it holds anything: a glow round
## its plinth, pulsing, and a swirl ring at its mouth.
const VORTEX_TURNS := 3
const VORTEX_SPIN := 6.0
const VORTEX_FADE_IN := 0.15
const VORTEX_FADE_OUT := 0.3
const VORTEX_PULSE := 1.5
const VORTEX_SWELL := 0.15
## A well holding more than one unit draws each sheath this much narrower and fainter, and its
## strands this much narrower, so several beams do not pile into one mass.
const VORTEX_CROWD_WIDTH := 0.6
const VORTEX_CROWD_ALPHA := 0.6
const VORTEX_CROWD_STRANDS := 0.75
const VORTEX_RING_SECONDS := 0.5
const VORTEX_RING_SIZE := 0.55
const VORTEX_SLIDE_STEP := 0.3
const VORTEX_SLIDE_SECONDS := 0.7
const VORTEX_SLIDE_SIZE := 1.8
const VORTEX_SLIDE_NARROW := 0.55
const VORTEX_GLOW_STEP := 0.3
const VORTEX_SWIRL_STEP := 0.6
const VORTEX_SWIRL_SIZE := 0.75
const MAX_WELLS := 16
## A vortex's rings at once: the tightening one and the sliding ones (VORTEX_SLIDE_SECONDS over
## VORTEX_SLIDE_STEP, rounded up).
const VORTEX_RINGS := 4
## A strand's bands a turn (lilac and violet in turn).
const VORTEX_BANDS := 4
## The vortex's shader: unshaded, alpha-blended, both sides; it draws the mesh's part (UV.x) the
## instance's custom data x names and collapses the other to a point in vertex() (no fragments);
## the sheath's alpha falls from its colour's at the core's edge to nothing at its rim, by how
## square on its normal faces the view.
const VORTEX_SHADER := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
varying float sheath;
void vertex() {
	if (abs(UV.x - INSTANCE_CUSTOM.x) > 0.5) {
		VERTEX = vec3(0.0);
	}
	sheath = 1.0 - UV.x;
}
void fragment() {
	float edge = mix(1.0, pow(abs(dot(normalize(NORMAL), VIEW)), 1.6), sheath);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * edge;
}
"""
## The vortex's colours: its pale core, its strands' bands, its sheath (its alpha at the core's
## edge, falling to nothing at the rim), the sliding rings, the well's glow.
const VORTEX_CORE := Color("fff6ff")
const VORTEX_BAND := Color("e4b8ff")
const VORTEX_DEEP := Color("9b5cff")
const VORTEX_HAZE := Color(0.82, 0.55, 1.0, 0.5)
const VORTEX_GLOW := Color("f0d0ff")
## A smoke column's puffs: one this often, each lasting this long and rising this far.
const SMOKE_COLUMN_STEP := 0.25
const SMOKE_COLUMN_PUFF := 1.6
const SMOKE_COLUMN_RISE := 2.2
## An impact's life and how far it grows from its start.
const IMPACT_SECONDS := 0.32
const IMPACT_START := 0.25
## A lightning arc's life, its main strike's thickness and its branches', its re-jag (it rolls a
## quarter turn about its line every ARC_JAG, four poses of one mesh), its bright first moment, and
## its main strike's white core's thickness against it, drawn a little towards the camera.
const ARC_SECONDS := 0.2
const ARC_MAIN := 1.3
const ARC_FORK := 0.6
const ARC_JAG := 0.06
const ARC_BRIGHT := 0.06
const ARC_CORE := 0.6
## The arcs' tint over their pale surface: the arc tower's blue, deep enough that the white core
## stands out of it; and the core's, which cancels the surface's pale blue to a white.
const ARC_TINT := Color(0.38, 0.58, 1.0)
const ARC_WHITE := Color(1.25, 1.1, 1.0)
## A health bar's size in world units (the fill inside the ink back) and its ink border.
const BAR_SIZE := Vector2(0.7, 0.09)
const BAR_BORDER := 0.03
## A shield's dome is this tall for its radius, and flickers for this long, this often, when its
## pool absorbs, between full and SHIELD_FLICKER_FADE faded, brighter (SHIELD_FLICKER_BRIGHT) on its
## full beats; when the pool is gone it fades out over SHIELD_DROP_SECONDS, swelling a little, in a
## ring. The shield generators a battle can draw.
const SHIELD_HEIGHT := 0.55
const SHIELD_FLICKER_SECONDS := 0.3
const SHIELD_FLICKER_RATE := 20.0
const SHIELD_FLICKER_FADE := 0.55
const SHIELD_FLICKER_BRIGHT := 1.6
const SHIELD_DROP_SECONDS := 0.4
const SHIELD_DROP_SWELL := 0.08
## A shield dome's alpha at its skirt and its crown (DOME_SHADER), the inner edge of its ring on the
## ground (a share of its radius), and how far a ring swells to its edge when its pool absorbs.
const SHIELD_SKIRT := 0.5
const SHIELD_CROWN := 0.08
const SHIELD_RING := 0.95
const SHIELD_HIT_FROM := -0.12
const SHIELD_HIT_SECONDS := 0.3
const MAX_SHIELDS := 16
## A sound dated less than this far ahead (seconds of real time) plays at once rather than
## scheduled: under a frame.
const SOUND_LATE := 0.01
## The hot cores of the shots (a bolt's, a beam's, the strike's bolt): unlit, the instance colour
## washed `white` of the way to white, so a shot is white-hot whatever its tint and keeps its colour
## in the hologram sheath round it, and faded by the colour's alpha. A beam's (`flow` above 0)
## carries two bright slugs travelling from its start (z 0) to its end (z 1) `flow` times a second.
const CORE_SHADER := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;
global uniform float anim_time;
uniform float white = 0.75;
uniform float flow = 0.0;
varying float along;
void vertex() {
	along = VERTEX.z;
}
void fragment() {
	float slug = 0.0;
	if (flow > 0.0) {
		slug = smoothstep(0.7, 1.0, sin(6.2832 * (2.0 * along - anim_time * flow)));
	}
	ALBEDO = mix(COLOR.rgb, vec3(1.0), white) * (1.0 + 0.45 * slug);
	ALPHA = COLOR.a;
}
"""
## The energy domes (a repair swarm's, a shield's): unlit, alpha-blended, both sides, no depth
## written; clear at the crown (`crown`) and denser at the skirt (`skirt`), from the mesh's height
## over `top`, with a rim where the view grazes it, in the instance's colour, faded out by its custom
## data's w.
const DOME_SHADER := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float top = 1.0;
uniform float skirt = 0.45;
uniform float crown = 0.05;
varying float height;
varying float fade;
void vertex() {
	height = clamp(VERTEX.y / top, 0.0, 1.0);
	fade = INSTANCE_CUSTOM.w;
}
void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(mix(skirt, crown, pow(height, 0.6)) + 0.35 * rim, 0.0, 1.0) * (1.0 - fade);
}
"""
## A repair swarm: a ring on the ground at its radius every SWARM_PULSE_STEP, swelling to it from
## SWARM_PULSE_FROM less; nanite motes rising inside it, one every SWARM_MOTE_STEP, each
## SWARM_MOTE_SIZE across, rising SWARM_MOTE_RISE over SWARM_MOTE_SECONDS; the motes at once.
const SWARM_PULSE_STEP := 0.5
const SWARM_PULSE_FROM := -0.12
const SWARM_MOTE_STEP := 0.1
const SWARM_MOTE_SIZE := 0.16
const SWARM_MOTE_RISE := 1.1
const SWARM_MOTE_SECONDS := 0.8
## The swarms on at once (each a dome, a pulse ring and its motes): the ability's stock, six,
## with room to spare; their motes at once (SWARM_MOTE_SECONDS over SWARM_MOTE_STEP, eight a swarm).
const MAX_SWARMS := 8
const MAX_MOTES := 96
## An EMP burst: its two rings swelling out to its radius (the second EMP_SECOND_RING later), from
## EMP_RING_FROM less, over EMP_RING_SECONDS; and on a building it disables a ring swelling round its
## footprint every EMP_PULSE_STEP while it is down, from EMP_PULSE_FROM less.
const EMP_SECOND_RING := 0.08
const EMP_RING_FROM := -0.75
const EMP_RING_SECONDS := 0.35
const EMP_PULSE_STEP := 0.6
## A disabled building's crackle: its arcs' reach for its footprint, and how long each beat's arcs
## outlast the step, so beats join without a gap.
const EMP_CRACKLE := 0.6
const EMP_BEAT_JOIN := 0.05
const EMP_PULSE_FROM := -0.5
## A shot's width and length grow with the camera's size, so a shot holds a readable size on the
## screen as the camera pulls out: times 1 at the closest zoom (SHOT_ZOOM_FROM) and SHOT_GROWTH more
## a unit of camera size, at most SHOT_SCALE_MAX (about the play camera's 24 and out); a bolt's length
## grows by the square root of it.
const SHOT_ZOOM_FROM := 10.0
const SHOT_GROWTH := 0.08
const SHOT_SCALE_MAX := 2.1

## Called with (building id, unit id, whether it landed as a blast) when a bolt aimed at either
## arrives.
var arrived: Callable
## Plays the battle's sounds (sound()): a weapon's shot and its landing (Sounds.fire_key and
## land_key, by its type) in fire() and land(), a shield's in set_shield(), and BattleView's
## through it.
var audio: Audio
## The view's clock (seconds of battle) and speed, set each frame before anything is added, so a
## sound dated later on the clock is scheduled that far ahead in real time.
var clock: float = 0.0
var speed: int = 1
## Harness hooks, read by no game code: projectiles started so far, and where the last one started
## and its colour (the rig scenario's checks).
var bolts_fired: int = 0
## How much the shots grow for the camera's size now (set_zoom).
var shot_scale: float = 1.0
var last_bolt_from := Vector3.ZERO
var last_bolt_color := Color.WHITE


## Effects that each last from a start for some seconds at a point with a radius and a colour,
## drawn from one MultiMesh: a fixed-size set of packed arrays and a live count, an ended entry
## swapped with the last.
class Timed:
	## How an entry is placed: on the ground scaled by its radius (GROUND), the same turned to
	## face the camera (FACING: a flat mesh stood up in the view's plane), a column falling from
	## SKY onto its point over its life (FALLING: the mesh one unit tall, its radius the
	## column's width), or rising its `lift` and swelling from its point (RISING).
	## POP: swells to its radius and back to nothing over its life, `lift` times as tall (an opaque
	## flash, which cannot fade). FLASH: faces the camera as FACING does, at its radius at once, shrinking to
	## nothing over its life (a muzzle flash, which shows on the frame it is fired). SWELL: faces
	## the camera, growing to its radius (a ring flash). BURST: faces the camera, flying out past
	## its radius and gone by the end (sparks). GLOW: on the ground at its radius, its colour
	## fading to nothing (an additive glow decal, which fades by its colour). CLOUD: faces the camera,
	## rising its `lift` and swelling as RISING does, its colour's alpha fading out over the last
	## CLOUD_FADE of its life (a smoke puff, on a material that fades by its colour). MARK: on
	## the ground at its radius, shrinking away over the last MARK_SHRINK of its life (a scorch).
	## RIPPLE: level, from `lift` times its radius more than its radius (less for a negative lift) to
	## its radius over its life (a ring closing or swelling). MOTE: faces the camera, rising its
	## `lift` over its life, growing to its radius and shrinking away again (a nanite).
	enum Mode { GROUND, FACING, FALLING, RISING, POP, FLASH, SWELL, BURST, GLOW, CLOUD, MARK, RIPPLE, MOTE }
	var mode: Mode = Mode.GROUND
	## The camera's plane, for the modes facing it: its right, its up, towards it.
	var facing := Basis()
	var multimesh: MultiMesh
	var buffer: Instances
	var count := 0
	var at := PackedVector3Array()
	var radius := PackedFloat32Array()
	var start := PackedFloat32Array()
	var seconds := PackedFloat32Array()
	var color := PackedColorArray()
	var lift := PackedFloat32Array()
	## Whether the buffer was last handed over with nothing in it.
	var _empty := false
	## Harness hook, read by no game code: entries refused because the list was full.
	var dropped := 0
	## MARK only, whose entries stand still most of their life: whether an entry was added since the
	## last draw, and whether that draw wrote one still to start or shrinking.
	var _added := false
	var _moving := false

	func _init(mesh: MultiMesh, capacity: int, how: Mode = Mode.GROUND) -> void:
		mode = how
		multimesh = mesh
		buffer = Instances.new(capacity)
		at.resize(capacity)
		radius.resize(capacity)
		start.resize(capacity)
		seconds.resize(capacity)
		color.resize(capacity)
		lift.resize(capacity)

	func add(point: Vector3, size: float, now: float, length: float, tint: Color, rise: float = RISE) -> void:
		if size <= 0.0:
			return
		if count == at.size():
			dropped += 1
			return
		at[count] = point
		radius[count] = size
		start[count] = now
		seconds[count] = maxf(length, 0.001)
		color[count] = tint
		lift[count] = rise
		count += 1
		_added = true

	## Ends now every entry at `point`'s ground spot (x and z), so it is dropped on the next draw.
	func end_at(point: Vector3, now: float) -> void:
		for i: int in count:
			if absf(at[i].x - point.x) < 0.01 and absf(at[i].z - point.z) < 0.01:
				seconds[i] = maxf(0.001, now - start[i])

	func remove(i: int) -> void:
		count -= 1
		at[i] = at[count]
		radius[i] = radius[count]
		start[i] = start[count]
		seconds[i] = seconds[count]
		color[i] = color[count]
		lift[i] = lift[count]

	## Drops the entries ended by `now` and writes the rest by `mode` (scaled by their radius, its
	## height `height` times it on the ground, faded by their share of their life raised to
	## `fade_power`, 0 for none); an entry whose start is still to come is written at no size. Hands
	## the buffer to the MultiMesh, unless it was empty and still is, or (MARK) nothing in it changed:
	## none added, and none starting, shrinking or ending now or at the last draw.
	func draw(now: float, height: float, fade_power: float) -> void:
		if count == 0 and _empty:
			return
		if mode == Mode.MARK and not _added and not _moving and not _marks_moving(now):
			return
		_added = false
		_moving = false
		var i := 0
		while i < count:
			var t := (now - start[i]) / seconds[i]
			if t >= 1.0:
				remove(i)
				continue
			if t < 0.0 or t >= 1.0 - MARK_SHRINK:
				_moving = true
			var fade := pow(clampf(t, 0.0, 1.0), fade_power) if fade_power > 0.0 else 0.0
			var r := radius[i] if t >= 0.0 else 0.0
			var k := clampf(t, 0.0, 1.0)
			var basis := Basis.from_scale(Vector3(r, r * height, r))
			var origin := at[i]
			var tint := color[i]
			match mode:
				Mode.FACING:
					# The mesh's up to the view's towards, its z to the view's down: a turn, not a mirror,
					# so the faces keep their winding.
					basis = Basis(facing.x * r, facing.z * r, -facing.y * r)
				Mode.FLASH:
					var left := r * (1.0 - k)
					basis = Basis(facing.x * left, facing.z * left, -facing.y * left)
				Mode.SWELL:
					var grown := r * (0.35 + 0.65 * sqrt(k))
					basis = Basis(facing.x * grown, facing.z * grown, -facing.y * grown)
				Mode.BURST:
					var out := r * (0.6 + 0.6 * k) * (1.0 - k * k * k)
					basis = Basis(facing.x * out, facing.z * out, -facing.y * out)
				Mode.FALLING:
					var length := SKY * k
					basis = Basis.from_scale(Vector3(r, maxf(length, 0.001), r))
					origin = at[i] + Vector3.UP * (SKY - length)
				Mode.POP:
					var pop := r * sin(PI * pow(k, POP_EASE))
					basis = Basis.from_scale(Vector3(pop, pop * height * lift[i], pop))
				Mode.RISING:
					var grow := r * (0.6 + 0.8 * k)
					basis = Basis.from_scale(Vector3(grow, grow, grow))
					origin = at[i] + Vector3.UP * (lift[i] * k)
				Mode.GLOW:
					tint = tint * (1.0 - k)
				Mode.CLOUD:
					var swell := r * (0.6 + 0.8 * k)
					basis = Basis(facing.x * swell, facing.z * swell, -facing.y * swell)
					origin = at[i] + Vector3.UP * (lift[i] * k)
					tint.a *= clampf((1.0 - k) / CLOUD_FADE, 0.0, 1.0)
				Mode.MARK:
					var left := r * clampf((1.0 - k) / MARK_SHRINK, 0.0, 1.0)
					basis = Basis.from_scale(Vector3(left, 1.0, left))
				Mode.RIPPLE:
					var span := r * (1.0 + lift[i] * (1.0 - k))
					basis = Basis.from_scale(Vector3(span, 1.0, span))
				Mode.MOTE:
					var mote := r * sin(PI * k)
					basis = Basis(facing.x * mote, facing.z * mote, -facing.y * mote)
					origin = at[i] + Vector3.UP * (lift[i] * k)
			buffer.put(i, basis, origin, tint, Color(0, 0, 0, fade))
			i += 1
		multimesh.buffer = buffer.data
		multimesh.visible_instance_count = count
		_empty = count == 0

	## Whether a MARK entry is still to start, shrinking or ended at `now`.
	func _marks_moving(now: float) -> bool:
		for i: int in count:
			var t := (now - start[i]) / seconds[i]
			if t < 0.0 or t >= 1.0 - MARK_SHRINK:
				return true
		return false


## A POP entry's swell: its life's share raised to this, so it is near its full size a third of the
## way in and shrinks slowly after.
const POP_EASE := 0.55
## A smoke puff fades out only over the last CLOUD_FADE of its life, a solid cloud till then; its
## lobes are opaque to CLOUD_EDGE of their radius.
const CLOUD_FADE := 0.34
const CLOUD_EDGE := 0.9
## The share of a MARK's life over which it shrinks away.
const MARK_SHRINK := 0.25
## Where a falling column starts, and how far a rising entry climbs over its life by default
## (world units).
const SKY := 8.0
const RISE := 1.6


## A MultiMesh's buffer (TRANSFORM_3D, colours, custom data: FLOATS a instance), written in place,
## for BattleEffects and BattleUnits.
class Instances:
	var data := PackedFloat32Array()

	func _init(count: int) -> void:
		data.resize(count * FLOATS)

	## Instance `i`: its basis and origin, its colour and its custom data.
	func put(i: int, basis: Basis, origin: Vector3, color: Color, custom: Color) -> void:
		var k := i * FLOATS
		data[k] = basis.x.x
		data[k + 1] = basis.y.x
		data[k + 2] = basis.z.x
		data[k + 3] = origin.x
		data[k + 4] = basis.x.y
		data[k + 5] = basis.y.y
		data[k + 6] = basis.z.y
		data[k + 7] = origin.y
		data[k + 8] = basis.x.z
		data[k + 9] = basis.y.z
		data[k + 10] = basis.z.z
		data[k + 11] = origin.z
		data[k + 12] = color.r
		data[k + 13] = color.g
		data[k + 14] = color.b
		data[k + 15] = color.a
		data[k + 16] = custom.r
		data[k + 17] = custom.g
		data[k + 18] = custom.b
		data[k + 19] = custom.a

	## Whether instance `i` holds this basis, origin and colour now.
	func same(i: int, basis: Basis, origin: Vector3, color: Color) -> bool:
		var k := i * FLOATS
		return data[k] == basis.x.x and data[k + 1] == basis.y.x and data[k + 2] == basis.z.x \
			and data[k + 3] == origin.x and data[k + 4] == basis.x.y and data[k + 5] == basis.y.y \
			and data[k + 6] == basis.z.y and data[k + 7] == origin.y and data[k + 8] == basis.x.z \
			and data[k + 9] == basis.y.z and data[k + 10] == basis.z.z and data[k + 11] == origin.z \
			and data[k + 12] == color.r and data[k + 13] == color.g and data[k + 14] == color.b \
			and data[k + 15] == color.a


## Projectiles in flight from one MultiMesh, each from a start to an end over its seconds: on an
## arc `arc` high over the straight line (0 for straight), or falling (a bomb: carried along at
## its speed, dropping under gravity); its mesh along +Z, `width` across and `length` along (a
## pulse grows across as it flies). Each keeps what it was aimed at, its impact's size (0 for
## none) and its record, and when its trail leaves its next puff.
class Flights:
	var multimesh: MultiMesh
	var buffer: Instances
	var count := 0
	var grows := false
	var from := PackedVector3Array()
	var to := PackedVector3Array()
	var start := PackedFloat32Array()
	var seconds := PackedFloat32Array()
	var arc := PackedFloat32Array()
	var width := PackedFloat32Array()
	var length := PackedFloat32Array()
	var impact := PackedFloat32Array()
	var trail_at := PackedFloat32Array()
	var falls := PackedByteArray()
	var color := PackedColorArray()
	var building := PackedInt32Array()
	var unit := PackedInt32Array()
	var weapon: Array[Weapons.Weapon] = []
	var _empty := false

	func _init(mesh: MultiMesh, capacity: int, grow: bool = false) -> void:
		multimesh = mesh
		grows = grow
		buffer = Instances.new(capacity)
		from.resize(capacity)
		to.resize(capacity)
		start.resize(capacity)
		seconds.resize(capacity)
		arc.resize(capacity)
		width.resize(capacity)
		length.resize(capacity)
		impact.resize(capacity)
		trail_at.resize(capacity)
		falls.resize(capacity)
		color.resize(capacity)
		building.resize(capacity)
		unit.resize(capacity)
		weapon.resize(capacity)

	func add(a: Vector3, b: Vector3, now: float, flight: float, peak: float, across: float, along: float,
			tint: Color, size: float, record: Weapons.Weapon, aimed_building: int, aimed_unit: int,
			fall: bool = false) -> void:
		if count == from.size():
			return
		var i := count
		count += 1
		from[i] = a
		to[i] = b
		start[i] = now
		seconds[i] = maxf(flight, 0.001)
		arc[i] = peak
		width[i] = across
		length[i] = along
		color[i] = tint
		impact[i] = size
		weapon[i] = record
		building[i] = aimed_building
		unit[i] = aimed_unit
		falls[i] = 1 if fall else 0
		trail_at[i] = now

	func remove(i: int) -> void:
		count -= 1
		var last := count
		from[i] = from[last]
		to[i] = to[last]
		start[i] = start[last]
		seconds[i] = seconds[last]
		arc[i] = arc[last]
		width[i] = width[last]
		length[i] = length[last]
		impact[i] = impact[last]
		trail_at[i] = trail_at[last]
		falls[i] = falls[last]
		color[i] = color[last]
		building[i] = building[last]
		unit[i] = unit[last]
		weapon[i] = weapon[last]
		weapon[last] = null

	## Where entry `i` is at `t` of its flight.
	func point(i: int, t: float) -> Vector3:
		if falls[i] == 1:
			var along := from[i].lerp(to[i], t)
			return Vector3(along.x, lerpf(from[i].y, to[i].y, t * t), along.z)
		return from[i].lerp(to[i], t) + Vector3.UP * (arc[i] * 4.0 * t * (1.0 - t))

	## The way entry `i` is heading at `t` of its flight.
	func heading(i: int, t: float) -> Vector3:
		var line := to[i] - from[i]
		if falls[i] == 1:
			return Vector3(line.x, line.y * 2.0 * t, line.z)
		return line + Vector3.UP * (arc[i] * 4.0 * (1.0 - 2.0 * t))


## Stretched glows from one MultiMesh, each from a start to an end (a unit-long mesh along +Z,
## scaled to the distance: a white-hot core with slugs travelling along it in a hologram sheath of
## its colour), `width` across times the shots' growth for the camera (`scale`), fading out over
## its seconds by its share of its life raised to `power` (1: a streak fading at once; higher: a
## beam held, then gone), by its colour's alpha and its sheath's fade, narrowing to half its width
## as it goes and never under BEAM_LEAST, so it never thins into dots. Each keeps the unit at its
## start (0 for none: the unit that fired it, a grav trap's caught unit) and the unit and the building
## it is aimed at (0 for none), so it ends when any of them goes (end_beams), and whether its start
## follows that unit (a pull's: follow_beams). A full pool refuses the newest.
class Beams:
	var multimesh: MultiMesh
	var buffer: Instances
	var count := 0
	var from := PackedVector3Array()
	var to := PackedVector3Array()
	var start := PackedFloat32Array()
	var seconds := PackedFloat32Array()
	var width := PackedFloat32Array()
	var power := PackedFloat32Array()
	var color := PackedColorArray()
	var unit := PackedInt32Array()
	var target := PackedInt32Array()
	var building := PackedInt32Array()
	var follows := PackedByteArray()
	var _empty := false
	## Harness hooks, read by no game code: beams refused because the pool was full, and of them the
	## shots' (any but a pull).
	var dropped := 0
	var dropped_shots := 0

	func _init(mesh: MultiMesh, capacity: int) -> void:
		multimesh = mesh
		buffer = Instances.new(capacity)
		from.resize(capacity)
		to.resize(capacity)
		start.resize(capacity)
		seconds.resize(capacity)
		width.resize(capacity)
		power.resize(capacity)
		color.resize(capacity)
		unit.resize(capacity)
		target.resize(capacity)
		building.resize(capacity)
		follows.resize(capacity)

	func add(a: Vector3, b: Vector3, now: float, length: float, across: float, thinning: float, tint: Color,
			at_start: int = 0, aimed_unit: int = 0, aimed_building: int = 0, following: bool = false) -> void:
		if a.distance_squared_to(b) < 0.0001:
			return
		if count == from.size():
			dropped += 1
			if not following:
				dropped_shots += 1
			return
		from[count] = a
		to[count] = b
		start[count] = now
		seconds[count] = maxf(length, 0.001)
		width[count] = across
		power[count] = thinning
		color[count] = tint
		unit[count] = at_start
		target[count] = aimed_unit
		building[count] = aimed_building
		follows[count] = 1 if following else 0
		count += 1

	func remove(i: int) -> void:
		count -= 1
		from[i] = from[count]
		to[i] = to[count]
		start[i] = start[count]
		seconds[i] = seconds[count]
		width[i] = width[count]
		power[i] = power[count]
		color[i] = color[count]
		unit[i] = unit[count]
		target[i] = target[count]
		building[i] = building[count]
		follows[i] = follows[count]

	func draw(now: float, scale: float) -> void:
		if count == 0 and _empty:
			return
		var i := 0
		while i < count:
			var t := (now - start[i]) / seconds[i]
			if t >= 1.0:
				remove(i)
				continue
			var fade := pow(clampf(t, 0.0, 1.0), power[i])
			var across := maxf(width[i] * scale * (1.0 - 0.5 * fade), BEAM_LEAST) if t >= 0.0 else 0.0
			var line := to[i] - from[i]
			var tint := color[i]
			tint.a *= 1.0 - fade
			buffer.put(i, BattleEffects.along(line.normalized(), across, line.length()), from[i], tint,
				Color(0, 0, 0, fade))
			i += 1
		multimesh.buffer = buffer.data
		multimesh.visible_instance_count = count
		_empty = count == 0


## Gravity well vortices from one MultiMesh, each from a well's core (`from`) to the unit it holds
## (`to`), from its start for its seconds or until it is ended (end_vortices): two instances of one
## mesh (_vortex_mesh), its sheath (a soft violet tube, its alpha falling from the core's edge to
## its rim, pulsing) and its strands (a double helix of two strands the same way round a pale
## core, VORTEX_TURNS turns along the beam, banded lilac and violet, the bands wider than their
## gaps, turning so the bands scroll from the unit to the well), the instance's custom data x
## picking which part it draws (0 the sheath, 1 the strands). Every sheath is drawn before every
## strand: the sheaths take the low instances, the strands the ones after. Each keeps the well and
## the unit it is for. Its rings (a ring tightening round the unit, rings sliding down the beam)
## are worked out from its own clock each frame into _vortex_rings, so they end with it.
class Vortices:
	var multimesh: MultiMesh
	var buffer: Instances
	var count := 0
	var from := PackedVector3Array()
	var to := PackedVector3Array()
	var start := PackedFloat32Array()
	var seconds := PackedFloat32Array()
	var width := PackedFloat32Array()
	var well := PackedInt32Array()
	var unit := PackedInt32Array()
	var _empty := false

	func _init(mesh: MultiMesh, capacity: int) -> void:
		multimesh = mesh
		buffer = Instances.new(capacity * 2)
		from.resize(capacity)
		to.resize(capacity)
		start.resize(capacity)
		seconds.resize(capacity)
		width.resize(capacity)
		well.resize(capacity)
		unit.resize(capacity)

	func add(a: Vector3, b: Vector3, now: float, length: float, across: float, by: int, held: int) -> void:
		if count == from.size() or a.distance_squared_to(b) < 0.0001:
			return
		from[count] = a
		to[count] = b
		start[count] = now
		seconds[count] = maxf(length, 0.001)
		width[count] = across
		well[count] = by
		unit[count] = held
		count += 1

	func remove(i: int) -> void:
		count -= 1
		from[i] = from[count]
		to[i] = to[count]
		start[i] = start[count]
		seconds[i] = seconds[count]
		width[i] = width[count]
		well[i] = well[count]
		unit[i] = unit[count]


## Chunks thrown from a point, each with its velocity and spin: they fly under DEBRIS_GRAVITY, settle
## where they hit the ground and shrink away over the last quarter of their life.
class Debris:
	var multimesh: MultiMesh
	var buffer: Instances
	var count := 0
	var at := PackedVector3Array()
	var velocity := PackedVector3Array()
	var axis := PackedVector3Array()
	var start := PackedFloat32Array()
	var seconds := PackedFloat32Array()
	var size := PackedFloat32Array()
	var spin := PackedFloat32Array()
	var color := PackedColorArray()
	var _empty := false

	func _init(mesh: MultiMesh, capacity: int) -> void:
		multimesh = mesh
		buffer = Instances.new(capacity)
		at.resize(capacity)
		velocity.resize(capacity)
		axis.resize(capacity)
		start.resize(capacity)
		seconds.resize(capacity)
		size.resize(capacity)
		spin.resize(capacity)
		color.resize(capacity)

	func add(point: Vector3, speed: Vector3, turn: Vector3, rate: float, now: float, length: float, across: float,
			tint: Color) -> void:
		if count == at.size():
			return
		at[count] = point
		velocity[count] = speed
		axis[count] = turn
		spin[count] = rate
		start[count] = now
		seconds[count] = length
		size[count] = across
		color[count] = tint
		count += 1

	func remove(i: int) -> void:
		count -= 1
		at[i] = at[count]
		velocity[i] = velocity[count]
		axis[i] = axis[count]
		spin[i] = spin[count]
		start[i] = start[count]
		seconds[i] = seconds[count]
		size[i] = size[count]
		color[i] = color[count]

	func draw(now: float) -> void:
		if count == 0 and _empty:
			return
		var i := 0
		while i < count:
			var t := now - start[i]
			if t >= seconds[i]:
				remove(i)
				continue
			var s := size[i]
			if t < 0.0:
				buffer.put(i, Basis.from_scale(Vector3.ZERO), at[i], color[i], Color(0, 0, 0, 0))
				i += 1
				continue
			# Flying until it reaches the ground (its half size over it), then resting there.
			var rest := s * 0.35
			var v := velocity[i]
			var p := at[i]
			var g := DEBRIS_GRAVITY * 0.5
			var lands := (v.y + sqrt(maxf(0.0, v.y * v.y + 4.0 * g * (p.y - rest)))) / (2.0 * g)
			var flown := minf(t, lands)
			var where := p + v * flown + Vector3.DOWN * (g * flown * flown)
			where.y = maxf(where.y, rest)
			var shrink := clampf((seconds[i] - t) / (seconds[i] * 0.25), 0.0, 1.0)
			var basis := Basis(axis[i], spin[i] * flown).scaled(Vector3.ONE * s * shrink)
			buffer.put(i, basis, where, color[i], Color(0, 0, 0, 0))
			i += 1
		multimesh.buffer = buffer.data
		multimesh.visible_instance_count = count
		_empty = count == 0


static var BOLT := Surf.make(MaterialKit.Layer.GLOW, Color.WHITE, 1.0, Surf.UNLIT, true, false)
## A shot's white-hot core: drawn by CORE_SHADER (_core), its phase 1 so its vertex alpha is whole.
static var CORE := Surf.make(MaterialKit.Layer.GLOW, Color.WHITE, 1.0, Surf.UNLIT, true, false, 1.0)
## A bolt's soft edge: a hologram sheath round its bright core.
static var BOLT_SHEATH := Surf.make(MaterialKit.Layer.GLOW, Color.WHITE, 1.0, Surf.HOLO, true)
static var IMPACT := Surf.make(MaterialKit.Layer.GLOW, Color.WHITE, 1.0, Surf.HOLO, true)
static var ARC := Surf.make(MaterialKit.Layer.GLOW, Color("cfe9ff"), 1.0, Surf.UNLIT | Surf.JITTER | Surf.LIGHTNING)
static var SHIELD := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ENERGY, 1.0, Surf.UNLIT, true, false, 1.0)
## The strike's crosshair: an unlit glow the instance colour tints, pulsing.
static var MARKER := Surf.make(MaterialKit.Layer.GLOW, Color.WHITE, 1.0, Surf.UNLIT | Surf.PULSE, true, false)
## The fireball (a blast's, the strike's): an opaque unlit burst the instance colour tints, popping,
## on the kit's flat layer so no texture bands show across it.
static var FIREBALL := Surf.make(MaterialKit.Layer.FLAT, Color.WHITE, 1.0, Surf.UNLIT, true, false)
## A debris chunk: lit plate the instance colour tints.
static var CHUNK := Surf.make(MaterialKit.Layer.PLATE, Color.WHITE, 1.0, Surf.LIT, false, false)
## The missile's: its hull, nose, fins and flame; the bomb's casing and fins.
static var MISSILE_HULL := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.HULL_LIGHT, 1.0, Surf.LIT, true, false)
static var MISSILE_NOSE := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.DEFENCE, 1.0, Surf.LIT, true, false)
static var FINS := Surf.make(MaterialKit.Layer.HULL, MaterialKit.GUNMETAL, 1.0, Surf.LIT, false, false)
static var FLAME := Surf.make(MaterialKit.Layer.GLOW, Weapons.FLAME_ORANGE, 1.0, Surf.UNLIT, true, false)
static var FLAME_CORE := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.HAZARD, 1.0, Surf.UNLIT, true, false)
static var BOMB_CASING := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.ARMY, 1.0, Surf.LIT, true, false)
static var BOMB_BAND := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.HAZARD, 1.0, Surf.UNLIT, true, false)

var _bolts: Flights
var _missiles: Flights
var _bombs: Flights
var _pulses: Flights
var _beams: Beams
var _vortices: Vortices
## The vortices' rings, written each frame from the vortices (VORTEX_RINGS a vortex), and their
## buffer.
var _vortex_rings: MultiMesh
var _vortex_ring_buffer: Instances
## The wells holding anything: their ids, their core, their plinth's rim radius, until when they
## hold (the latest of their vortices' ends), and when they next glow and swirl.
var _wells := PackedInt32Array()
var _well_core := PackedVector3Array()
var _well_rim := PackedFloat32Array()
var _well_until := PackedFloat32Array()
var _well_glow := PackedFloat32Array()
var _well_swirl := PackedFloat32Array()
var _debris: Debris

var _impacts: MultiMesh
var _impact_buffer: Instances
var _impact_count := 0
var _impact_at := PackedVector3Array()
var _impact_start := PackedFloat32Array()
var _impact_radius := PackedFloat32Array()
var _impact_color := PackedColorArray()
var _impact_seconds := PackedFloat32Array()
## Whether the impacts' buffer was last handed over with nothing in it.
var _impacts_empty := true

var _arcs: MultiMesh
var _arc_buffer: Instances
var _arc_count := 0
var _arc_from := PackedVector3Array()
var _arc_to := PackedVector3Array()
var _arc_start := PackedFloat32Array()
var _arc_width := PackedFloat32Array()
## Whether an arc was added or dropped since the buffer was last handed over, and the re-jag step
## the last hand-over drew (an arc stands still between steps; its shader jitters it).
var _arcs_changed := false
var _arc_step := -1

## The scorch marks, each from its start for SCORCH_SECONDS (a Timed list, MARK).
var _scorches: Timed

var _wall_rubble: MultiMesh
var _wall_rubble_outline: MultiMesh
var _wall_rubble_buffer: Instances
var _wall_rubble_count := 0

var _bars: MultiMesh
var _bar_buffer: Instances
var _bar_count := 0
## How many bar instances were last handed over, and whether a bar written this frame differs from
## what its slot held.
var _bars_shown := 0
var _bars_changed := false
## The camera's right and up, which every bar faces along (the camera never turns).
var _across := Vector3.RIGHT
var _up := Vector3.UP

## The swarms' domes, the strikes' markers and their smoke, the muzzle flashes, the ring flashes,
## the sparks, the smoke puffs, the glow decals and the stun crackles: each a Timed list over its
## MultiMesh.
var _domes: Timed
## The repair swarms' motes: little nanite crosses rising (Timed's MOTE).
var _motes: Timed
## The swarms on now (swarm(), _draw_swarms): each its ground spot, radius, colour, until when, and
## when its next pulse ring and its next mote are due.
var _swarm_count := 0
var _swarm_at := PackedVector3Array()
var _swarm_radius := PackedFloat32Array()
var _swarm_color := PackedColorArray()
var _swarm_until := PackedFloat32Array()
var _swarm_pulse := PackedFloat32Array()
var _swarm_mote := PackedFloat32Array()
var _markers: Timed
var _hover_markers: Timed
var _sky_bolts: Timed
var _fireballs: Timed
var _flashes: Timed
## Flat rings on the ground (or level at any height), closing on or swelling to their radius
## (ground_ring; Timed's RIPPLE).
var _ground_rings: Timed
var _rings: Timed
var _sparks: Timed
var _puffs: Timed
var _glows: Timed
var _stuns: Timed
## A counter the scattering of debris and puffs is drawn from, so it is the same every run.
var _scatter := 0

## The shield domes, one MultiMesh: per generator its instance, centre, radius, pool, when it last
## absorbed (-1 never) and when it dropped (-1 while up).
var _shield_domes: MultiMesh
var _shield_buffer: Instances
var _shields: Dictionary[int, int] = {}
var _shield_at: Dictionary[int, Vector3] = {}
var _shield_radius: Dictionary[int, float] = {}
var _shield_pool: Dictionary[int, int] = {}
var _shield_flicker: Dictionary[int, float] = {}
var _shield_drop: Dictionary[int, float] = {}
## When each shield's hit ring last swelled: one a shield at a time, however fast it absorbs.
var _shield_rang: Dictionary[int, float] = {}
## Whether a shield was added or its pool moved since the domes were last handed over, and whether
## that draw wrote one flickering or fading.
var _shields_changed := false
var _shields_moving := false


## Call once, before adding to the tree. `walls` is how many walls could fall, `area` the field's
## AABB (every instance stays in it).
func setup(walls: int, area: AABB) -> void:
	# A bolt: a white-hot core in a soft sheath of its colour, a unit across, stretched along its
	# flight.
	var bolt_mesh := LowPolyMesh.new()
	bolt_mesh.orb(0.3, 8, 4, Vector3.ZERO, CORE)
	bolt_mesh.orb(0.5, 8, 4, Vector3.ZERO, BOLT_SHEATH)
	_bolts = Flights.new(_multimesh(_core(bolt_mesh.to_mesh()), MAX_BOLTS, area, false), MAX_BOLTS)

	# A missile along +Z, its nose forward: a white hull, a red nose, four gunmetal fins at the
	# tail and an orange flame behind with a hot core.
	var missile := LowPolyMesh.new()
	Parts.pipe(missile, Vector3(0, 0, -0.15), Vector3(0, 0, 0.1), 0.045, MISSILE_HULL, 8, false)
	missile.cone(0.045, 0.09, 8, Vector3(0, 0, 0.1), MISSILE_NOSE, Parts.facing(Vector3.BACK))
	for k: int in 4:
		var out := Basis(Vector3.BACK, PI * 0.5 * k) * Vector3(0.06, 0, 0)
		missile.box(Vector3(0.012, 0.07, 0.07), out + Vector3(0, 0, -0.12), FINS, Vector3(0, 0, 90.0 * k + 90.0))
	missile.cone(0.04, 0.2, 8, Vector3(0, 0, -0.15), FLAME, Parts.facing(Vector3.FORWARD))
	missile.cone(0.022, 0.12, 6, Vector3(0, 0, -0.15), FLAME_CORE, Parts.facing(Vector3.FORWARD))
	_missiles = Flights.new(_multimesh(missile.to_mesh(), MAX_MISSILES, area, false), MAX_MISSILES)

	# A bomb along +Z, its nose forward: an orange casing, a hazard band, gunmetal fins.
	var bomb := LowPolyMesh.new()
	Parts.pipe(bomb, Vector3(0, 0, -0.08), Vector3(0, 0, 0.06), 0.065, BOMB_CASING, 10, false)
	bomb.dome(0.065, 0.07, 10, 3, Vector3(0, 0, 0.06), BOMB_CASING, Parts.facing(Vector3.BACK))
	bomb.cone(0.065, 0.06, 10, Vector3(0, 0, -0.08), BOMB_CASING, Parts.facing(Vector3.FORWARD))
	Parts.pipe(bomb, Vector3(0, 0, 0.0), Vector3(0, 0, 0.025), 0.068, BOMB_BAND, 10, false)
	for k: int in 4:
		var out := Basis(Vector3.BACK, PI * 0.5 * k) * Vector3(0.06, 0, 0)
		bomb.box(Vector3(0.01, 0.06, 0.06), out + Vector3(0, 0, -0.13), FINS, Vector3(0, 0, 90.0 * k + 90.0))
	_bombs = Flights.new(_multimesh(bomb.to_mesh(), MAX_BOMBS, area, false), MAX_BOMBS)

	# An EMP pulse: a thick unit-wide ring standing across its flight (+Z), a white-hot inner edge
	# inside its colour, growing as it goes.
	var emp := LowPolyMesh.new()
	emp.ring(0.12, 0.26, 0.14, 24, Vector3(0, 0, -0.07), CORE, Vector3(90, 0, 0))
	emp.ring(0.26, 0.5, 0.12, 24, Vector3(0, 0, -0.06), BOLT_SHEATH, Vector3(90, 0, 0))
	_pulses = Flights.new(_multimesh(_core(emp.to_mesh()), MAX_PULSES, area, false), MAX_PULSES, true)
	# The vortices' rings: a unit-wide ring standing across +Z.
	var pulse := LowPolyMesh.new()
	pulse.ring(0.36, 0.5, 0.1, 20, Vector3(0, 0, -0.05), BOLT, Vector3(90, 0, 0))

	# A beam: a white-hot core rod in a sheath, a unit across and a unit long along +Z.
	var rod := LowPolyMesh.new()
	Parts.pipe(rod, Vector3.ZERO, Vector3(0, 0, 1), 0.2, CORE, 6, false)
	Parts.pipe(rod, Vector3.ZERO, Vector3(0, 0, 1), 0.5, BOLT_SHEATH, 8, false)
	_beams = Beams.new(_multimesh(_core(rod.to_mesh(), BEAM_FLOW), MAX_BEAMS, area, false), MAX_BEAMS)
	# A vortex: two banded strands twisting round a pale core, a unit across and long along +Z.
	_vortices = Vortices.new(_multimesh(_vortex_mesh(), MAX_VORTICES * 2, area, false), MAX_VORTICES)
	# The vortices' rings: a unit-wide ring standing across +Z, as the pulses' (its own list, so it
	# never takes the EMP's places).
	_vortex_rings = _multimesh(pulse.to_mesh(), MAX_VORTICES * VORTEX_RINGS, area, false)
	_vortex_ring_buffer = Instances.new(MAX_VORTICES * VORTEX_RINGS)
	_wells.resize(MAX_WELLS)
	_well_core.resize(MAX_WELLS)
	_well_rim.resize(MAX_WELLS)
	_well_until.resize(MAX_WELLS)
	_well_glow.resize(MAX_WELLS)
	_well_swirl.resize(MAX_WELLS)
	_wells.fill(0)

	# A debris chunk: a chamfered block a unit across, with a wedge broken off it.
	var chunk := LowPolyMesh.new()
	chunk.box_chamfered(Vector3(1.0, 0.7, 0.85), 0.12, Vector3(0, -0.35, 0), CHUNK)
	chunk.wedge(Vector3(0.6, 0.35, 0.5), Vector3(0.1, 0.35, 0), CHUNK)
	_debris = Debris.new(_multimesh(chunk.to_mesh(), MAX_DEBRIS, area, false), MAX_DEBRIS)

	var disc := LowPolyMesh.new()
	disc.ring(0.32, 0.5, 0.05, 40, Vector3.ZERO, IMPACT)
	disc.disc(0.32, 40, Vector3(0, 0.01, 0), IMPACT)
	_impacts = _multimesh(disc.to_mesh(), MAX_IMPACTS, area, false)
	_impact_buffer = Instances.new(MAX_IMPACTS)
	_impact_at.resize(MAX_IMPACTS)
	_impact_start.resize(MAX_IMPACTS)
	_impact_radius.resize(MAX_IMPACTS)
	_impact_color.resize(MAX_IMPACTS)
	_impact_seconds.resize(MAX_IMPACTS)

	# A kinked strip along +Z from 0 to 1, stretched to each arc's length.
	var arc := LowPolyMesh.new()
	var last := Vector3.ZERO
	for k: int in range(1, 7):
		var point := Vector3(0.0, 0.0, k / 6.0) + (Vector3(0.12 if k % 2 == 1 else -0.12, 0.05, 0) if k < 6 else Vector3.ZERO)
		Parts.pipe(arc, last, point, 0.045, ARC, 3, false)
		last = point
	_arcs = _multimesh(arc.to_mesh(), MAX_ARCS * 2, area, false)
	_arc_buffer = Instances.new(MAX_ARCS * 2)
	_arc_from.resize(MAX_ARCS)
	_arc_to.resize(MAX_ARCS)
	_arc_start.resize(MAX_ARCS)
	_arc_width.resize(MAX_ARCS)

	_scorches = Timed.new(_multimesh(_scorch_mesh(), MAX_SCORCH, area, false), MAX_SCORCH, Timed.Mode.MARK)

	var strip := BuildingModels.wall_rubble()
	_wall_rubble = _multimesh(strip.body, maxi(walls, 1), area, true)
	_wall_rubble_outline = _multimesh(strip.outline, maxi(walls, 1), area, false)
	_wall_rubble_buffer = Instances.new(maxi(walls, 1))

	var quad := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, -0.5, 0), Vector3(0.5, 0.5, 0), Vector3(0.5, -0.5, 0),
		Vector3(-0.5, -0.5, 0), Vector3(-0.5, 0.5, 0), Vector3(0.5, 0.5, 0)])
	var white := PackedColorArray()
	white.resize(6)
	white.fill(Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = white
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var bar_material := StandardMaterial3D.new()
	bar_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bar_material.vertex_color_use_as_albedo = true
	bar_material.no_depth_test = true
	bar_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	bar_material.render_priority = 1
	quad.surface_set_material(0, bar_material)
	_bars = _multimesh(quad, MAX_BARS, area, false)
	_bar_buffer = Instances.new(MAX_BARS)
	var view := Basis.from_euler(Vector3(deg_to_rad(IsoCamera.PITCH_DEG), deg_to_rad(IsoCamera.YAW_DEG), 0.0))
	_across = view.x
	_up = view.y

	# A unit dome, scaled to a swarm's radius and DOME_HEIGHT of it.
	var dome := LowPolyMesh.new()
	dome.dome(1.0, 1.0, 40, 6, Vector3.ZERO, CORE)
	_domes = Timed.new(_multimesh(_with_shader(dome.to_mesh(), DOME_SHADER, {"skirt": 0.3, "crown": 0.0}),
		MAX_ABILITY_EFFECTS, area, false), MAX_ABILITY_EFFECTS)
	# A nanite mote: a flat plus of unit reach, its face up (MOTE turns it to the camera).
	var mote := LowPolyMesh.new()
	for k: int in 2:
		var long := Vector3(1.0, 0.0, 0.3) if k == 0 else Vector3(0.3, 0.0, 1.0)
		_both_faces(mote, Vector3(-long.x, 0, -long.z), Vector3(long.x, 0, -long.z), Vector3(long.x, 0, long.z))
		_both_faces(mote, Vector3(-long.x, 0, -long.z), Vector3(long.x, 0, long.z), Vector3(-long.x, 0, long.z))
	_motes = Timed.new(_multimesh(mote.to_mesh(), MAX_MOTES, area, false), MAX_MOTES, Timed.Mode.MOTE)
	_swarm_at.resize(MAX_SWARMS)
	_swarm_radius.resize(MAX_SWARMS)
	_swarm_color.resize(MAX_SWARMS)
	_swarm_until.resize(MAX_SWARMS)
	_swarm_pulse.resize(MAX_SWARMS)
	_swarm_mote.resize(MAX_SWARMS)
	_motes.facing = view
	# A unit crosshair on the ground: a ring and four ticks pointing in, scaled to a strike's radius.
	var marker := LowPolyMesh.new()
	marker.ring(0.86, 1.0, 0.04, 24, Vector3.ZERO, MARKER)
	for k: int in 4:
		marker.box(Vector3(0.1, 0.04, 0.45), Parts.around(0.62, 90.0 * k, 0.0), MARKER, Vector3(0, 90.0 * k, 0))
	marker.disc(0.12, 12, Vector3(0, 0.01, 0), MARKER)
	var marker_mesh := marker.to_mesh()
	_markers = Timed.new(_multimesh(marker_mesh, MAX_ABILITY_EFFECTS, area, false), MAX_ABILITY_EFFECTS)
	# The same crosshair stood up facing the camera, hovering over the target's top.
	_hover_markers = Timed.new(_multimesh(marker_mesh, MAX_ABILITY_EFFECTS, area, false), MAX_ABILITY_EFFECTS,
		Timed.Mode.FACING)
	_hover_markers.facing = view
	# The bolt from the sky: a fat white-hot core in a sheath, a column one unit tall and wide,
	# stretched as it falls.
	var column := LowPolyMesh.new()
	column.prism(0.3, 0.3, 1.0, 8, Vector3.ZERO, CORE)
	column.prism(0.5, 0.5, 1.0, 12, Vector3.ZERO, BOLT_SHEATH)
	_sky_bolts = Timed.new(_multimesh(_core(column.to_mesh()), MAX_ABILITY_EFFECTS, area, false), MAX_ABILITY_EFFECTS,
		Timed.Mode.FALLING)
	# A flat ring of unit radius on the ground, its face up, both faces (RIPPLE).
	var level_ring := LowPolyMesh.new()
	for k: int in 40:
		var a_in := Parts.around(0.9, 9.0 * k, 0.0)
		var b_in := Parts.around(0.9, 9.0 * (k + 1), 0.0)
		var a_out := Parts.around(1.0, 9.0 * k, 0.0)
		var b_out := Parts.around(1.0, 9.0 * (k + 1), 0.0)
		_both_faces(level_ring, a_in, b_out, a_out)
		_both_faces(level_ring, a_in, b_in, b_out)
	_ground_rings = Timed.new(_multimesh(level_ring.to_mesh(), MAX_GROUND_RINGS, area, false), MAX_GROUND_RINGS,
		Timed.Mode.RIPPLE)
	# A fireball (a strike's, a blast's): a comic burst of unit radius, popping: a low dome with
	# blunt lobes of two reaches round it and one on top, in an ink shell.
	var fireball := LowPolyMesh.new()
	fireball.dome(0.82, 0.8, 14, 3, Vector3.ZERO, FIREBALL)
	for k: int in BURST_LOBES:
		var lean := 30.0 if k % 2 == 0 else 58.0
		var out := Vector3(sin(deg_to_rad(lean)) * cos(TAU * k / BURST_LOBES), cos(deg_to_rad(lean)),
			sin(deg_to_rad(lean)) * sin(TAU * k / BURST_LOBES))
		fireball.cone(0.3, 0.42 if k % 2 == 0 else 0.3, 6, out * 0.62, FIREBALL, Parts.facing(out))
	fireball.cone(0.3, 0.38, 6, Vector3(0, 0.7, 0), FIREBALL)
	_fireballs = Timed.new(_multimesh(_inked(fireball.to_mesh(), BURST_INK), MAX_ABILITY_EFFECTS * 2, area, false),
		MAX_ABILITY_EFFECTS * 2, Timed.Mode.POP)
	# A muzzle flash: an eight-pointed star of unit radius, flat, its face up (FLASH turns it to the
	# camera).
	var star := LowPolyMesh.new()
	for k: int in 8:
		var a := Parts.around(1.0 if k % 2 == 0 else 0.42, 45.0 * k, 0.0)
		var b := Parts.around(1.0 if k % 2 == 1 else 0.42, 45.0 * (k + 1), 0.0)
		star.triangle(Vector3.ZERO, b, a, BOLT)
	_flashes = Timed.new(_multimesh(star.to_mesh(), MAX_FLASHES, area, false), MAX_FLASHES, Timed.Mode.FLASH)
	_flashes.facing = view
	# A ring flash: a flat ring of unit radius, its face up, swelling towards the camera.
	var ring := LowPolyMesh.new()
	for k: int in 40:
		var a_in := Parts.around(0.78, 9.0 * k, 0.0)
		var b_in := Parts.around(0.78, 9.0 * (k + 1), 0.0)
		var a_out := Parts.around(1.0, 9.0 * k, 0.0)
		var b_out := Parts.around(1.0, 9.0 * (k + 1), 0.0)
		_both_faces(ring, a_in, b_out, a_out)
		_both_faces(ring, a_in, b_in, b_out)
	_rings = Timed.new(_multimesh(ring.to_mesh(), MAX_RINGS, area, false), MAX_RINGS, Timed.Mode.SWELL)
	_rings.facing = view
	# Sparks: ten thin rays of unit reach round a gap, flat, their face up (BURST turns them to the
	# camera).
	var rays := LowPolyMesh.new()
	for k: int in 10:
		var angle := 36.0 * k + (9.0 if k % 2 == 0 else -6.0)
		var reach := 1.0 if k % 2 == 0 else 0.7
		var tip := Parts.around(reach, angle, 0.0)
		var left := Parts.around(0.3, angle - 6.0, 0.0)
		var right := Parts.around(0.3, angle + 6.0, 0.0)
		_both_faces(rays, left, tip, right)
	_sparks = Timed.new(_multimesh(rays.to_mesh(), MAX_SPARKS, area, false), MAX_SPARKS, Timed.Mode.BURST)
	_sparks.facing = view
	# A smoke puff: a soft disc of unit radius facing the camera, rising, swelling and fading.
	_puffs = Timed.new(_multimesh(_cloud_mesh(), MAX_PUFFS, area, false), MAX_PUFFS, Timed.Mode.CLOUD)
	_puffs.facing = view
	# A glow decal: a unit-radius disc on the ground, an additive radial glow.
	_glows = Timed.new(_multimesh(_glow_mesh(), MAX_GLOWS, area, false), MAX_GLOWS, Timed.Mode.GLOW)
	# A stun crackle: three jittering zigzag arcs round a unit ring, a unit tall.
	var crackle := LowPolyMesh.new()
	for k: int in 3:
		var from := Parts.around(1.0, 120.0 * k, 0.0)
		for s: int in 4:
			var to := Parts.around(1.0 if s % 2 == 1 else 0.7, 120.0 * k + 25.0 * (s + 1), 0.25 * (s + 1))
			Parts.pipe(crackle, from, to, 0.05, ARC, 3, false)
			from = to
	_stuns = Timed.new(_multimesh(crackle.to_mesh(), MAX_STUNS, area, false), MAX_STUNS)
	# A shield's dome, unit radius, SHIELD_HEIGHT tall.
	# Drawn by DOME_SHADER, clear at its crown and denser at its skirt, with a bright energy ring on
	# the ground at its edge.
	var shield := LowPolyMesh.new()
	shield.dome(1.0, SHIELD_HEIGHT, 40, 6, Vector3.ZERO, SHIELD)
	var shield_mesh := _with_shader(shield.to_mesh(), DOME_SHADER, {"top": SHIELD_HEIGHT, "skirt": SHIELD_SKIRT,
		"crown": SHIELD_CROWN})
	_add_ground_ring(shield_mesh, SHIELD_RING, MaterialKit.ENERGY.lerp(Color.WHITE, 0.3))
	_shield_domes = _multimesh(shield_mesh, MAX_SHIELDS, area, false)
	_shield_buffer = Instances.new(MAX_SHIELDS)


# --- Adding ----------------------------------------------------------------------

## `weapon` (a Weapons record) fired from `from` at `to`, from `now`: its projectile by its kind,
## landing by its impact (land()) of `impact` radius at least (none at 0) and calling `arrived`
## with `building` and `unit`, with its muzzle flash at `from` when `flash_on`. `seconds` is a
## flight the sim timed (a shell's, landing then); 0 flies at the record's speed. A burst draws
## its later shots `burst_gap` apart, each with its flash and its sound; only the first calls
## `arrived`. `shooter` is the unit that fired it (0 for a building): a held beam ends when it dies
## (end_beams).
func fire(weapon: Weapons.Weapon, from: Vector3, to: Vector3, building: int, unit: int, impact: float, now: float,
		flash_on: bool = true, seconds: float = 0.0, shooter: int = 0) -> void:
	_count_shot(from, weapon.color)
	var key := Sounds.fire_key(weapon.type)
	for k: int in weapon.burst:
		sound(key, now + k * weapon.burst_gap)
	if Sounds.TWIN.has(weapon.type):
		sound(key, now + float(Sounds.TWIN[weapon.type]))
	var distance := from.distance_to(to)
	match weapon.kind:
		Weapons.Kind.BOLT, Weapons.Kind.LASER, Weapons.Kind.TRACER, Weapons.Kind.PLASMA, Weapons.Kind.BALL, Weapons.Kind.SHELL:
			var flight := seconds if seconds > 0.0 else maxf(BOLT_MIN_SECONDS, distance / weapon.speed)
			for k: int in weapon.burst:
				var at := now + k * weapon.burst_gap
				_bolts.add(from, to, at, flight, distance * weapon.arc, weapon.width, weapon.length, weapon.color,
					impact, weapon, building if k == 0 else 0, unit if k == 0 else 0)
				if flash_on:
					_muzzle(weapon, from, at)
			if weapon.kind == Weapons.Kind.BALL:
				# The orbital cannon's comet warns where it will land: a ring closing on the spot.
				var warns := minf(BALL_WARNING, flight)
				ground_ring(Vector3(to.x, 0.05, to.z), weapon.impact_size, weapon.color, now + flight - warns, warns,
					BALL_WARNING_FROM)
			return
		Weapons.Kind.MISSILE:
			var flight := seconds if seconds > 0.0 else maxf(MISSILE_MIN_SECONDS, distance / weapon.speed)
			_missiles.add(from, to, now, flight, maxf(MISSILE_MIN_LOFT, distance * weapon.arc), weapon.width,
				weapon.width, Color.WHITE, impact, weapon, building, unit)
			var back := (from - to).normalized()
			for k: int in BACKBLAST_PUFFS:
				puff(from + back * (0.15 + 0.2 * k), BACKBLAST_SIZE * (1.0 + 0.4 * k), Weapons.SMOKE, now + 0.03 * k,
					BACKBLAST_SECONDS, 0.2)
		Weapons.Kind.BOMB:
			var drop := maxf(from.y - to.y, 0.1)
			var flight := clampf(sqrt(2.0 * drop / BOMB_GRAVITY), BOMB_MIN_SECONDS, BOMB_MAX_SECONDS)
			_bombs.add(from, to, now, flight, 0.0, weapon.width, weapon.width, Color.WHITE, impact, weapon, building,
				unit, true)
		Weapons.Kind.PULSE:
			_pulses.add(from, to, now, maxf(BOLT_MIN_SECONDS, distance / weapon.speed), 0.0, weapon.width,
				weapon.width, weapon.color, impact, weapon, building, unit)
		Weapons.Kind.STREAK, Weapons.Kind.BEAM:
			var streak := weapon.kind == Weapons.Kind.STREAK
			var hold := STREAK_SECONDS if streak else (seconds if seconds > 0.0 else weapon.hold)
			_beams.add(from, to, now, hold, weapon.width, 1.0 if streak else 6.0, weapon.color, shooter, unit, building)
			if streak:
				# Rings left along its path, one after another from the muzzle.
				# Spaced by distance from the muzzle, so a close shot leaves fewer rather than bunched ones.
				for k: int in STREAK_RINGS:
					var out := STREAK_RING_SPACING * (k + 1)
					if out > distance - STREAK_RING_SPACING * 0.5:
						break
					ring_flash(from.lerp(to, out / distance), weapon.width * STREAK_RING_SIZE,
						weapon.color.lerp(Color.WHITE, 0.5), now + k * STREAK_RING_GAP, STREAK_RING_SECONDS)
			_arrive(weapon, from, to, impact, building, unit, now)
		Weapons.Kind.LIGHTNING:
			_strike(from, to, now)
			_arrive(weapon, from, to, impact, building, unit, now)
		_:
			_arrive(weapon, from, to, impact, building, unit, now)
	if flash_on:
		_muzzle(weapon, from, now)


## Where `weapon` lands at `at`, `size` across at least, from `now`: its record's impact and the
## glow decal of its light on the ground under it, and its sound (a landing dated later, a trap's,
## scheduled).
func land(weapon: Weapons.Weapon, at: Vector3, size: float, now: float) -> void:
	sound(Sounds.land_key(weapon.type), now)
	var r := maxf(size, weapon.impact_size)
	var c := weapon.color
	var ground := Vector3(at.x, 0.0, at.z)
	match weapon.impact:
		Weapons.Impact.SPARKS:
			sparks(at, r, c.lerp(Color.WHITE, 0.45), now)
			impact(at, r * 0.8, c, now, IMPACT_SECONDS * 0.7)
		Weapons.Impact.RING:
			impact(at, r, c, now)
			ring_flash(at, r * 0.9, c.lerp(Color.WHITE, 0.4), now)
			sparks(at, r, c.lerp(Color.WHITE, 0.5), now)
		Weapons.Impact.BLAST_S:
			blast(at, r, 0, now, false, weapon.blast, weapon.blast_height, weapon.debris)
		Weapons.Impact.BLAST_M:
			blast(at, r, 1, now, false, weapon.blast, weapon.blast_height, weapon.debris)
		Weapons.Impact.BLAST_L:
			blast(at, r, 2, now, false, weapon.blast, weapon.blast_height, weapon.debris)
		Weapons.Impact.AIR_BURST:
			air_burst(at, r, c, now)
		Weapons.Impact.SPLASH:
			impact(ground, r, c, now, IMPACT_SECONDS * 1.4)
			impact(ground + Vector3.UP * 0.1, r * 0.55, c.lerp(Color.WHITE, 0.4), now, IMPACT_SECONDS)
			sparks(at + Vector3.UP * 0.2, r * 0.7, c.lerp(Color.WHITE, 0.3), now)
			for k: int in 4:
				puff(ground + Parts.around(r * 0.5, 90.0 * k + 45.0, 0.15), r * 0.22, c, now + 0.03 * k, 0.6, 0.4)
		Weapons.Impact.BURN:
			impact(at, r, c, now, IMPACT_SECONDS * 1.2)
			sparks(at, r * 0.8, c.lerp(Color.WHITE, 0.5), now)
		Weapons.Impact.EMP:
			impact(at, r, c, now)
			stun(at, r, c, now, 0.3)
	if weapon.light > 0.0:
		glow(ground, weapon.light, c.lerp(Weapons.BLAST_CORE, 0.3), now)


## A blast at `at`, `radius` across, from `now`; `size` 0, 1 or 2 (small, medium, big): a star
## flash and a white-hot fireball popping, cooling to a smaller orange one as it shrinks (opaque
## domes, so the orange starts inside the white and shows as it goes), an orange ring on the ground
## and sparks; from medium smoke; a big one a second ring, debris and a scorch (any one when
## `scorched`: a mine's, a wreck's).
##
## The weapon's own blast (land(), its record's): `tint` the fireball it cools to, its rings' and
## its chunks' colour; `tall` how tall the fireballs stand for their width; `chunks` debris thrown
## in its tint and gunmetal (a big blast's four are dark hull and gunmetal).
func blast(at: Vector3, radius: float, size: int, now: float, scorched: bool = false,
		tint: Color = Weapons.BLAST_RIM, tall: float = 1.0, chunks: int = 0) -> void:
	var ground := Vector3(at.x, 0.0, at.z)
	var seconds: float = BLAST_SECONDS[size]
	var ball := blast_ball(radius, size)
	flash(at, ball * 1.6, Weapons.BLAST_CORE, now)
	_fireballs.add(at, ball, now, seconds, Weapons.BLAST_CORE, tall)
	_fireballs.add(at, ball * 0.85, now + seconds * 0.45, seconds * 0.8, tint, tall)
	impact(ground, radius * 1.1, tint, now, seconds * 1.3)
	sparks(at, radius * 0.9, Weapons.BLAST_CORE.lerp(tint, 0.3), now)
	if chunks > 0:
		debris(at, chunks, radius * 0.7, 0.08 + 0.02 * size, now, tint, MaterialKit.GUNMETAL)
	if size >= 2 or scorched:
		scorch(ground, radius * 0.45, now)
	if size >= 1:
		for k: int in 2 + size:
			puff(ground + Parts.around(radius * 0.3, 120.0 * k + 30.0 * size, 0.2), radius * 0.3, Weapons.SMOKE,
				now + 0.08 + 0.05 * k, 1.2 + 0.3 * size, 0.8)
	if size >= 2:
		impact(ground + Vector3.UP * 0.1, radius * 1.6, tint.lerp(Weapons.BLAST_CORE, 0.4), now + 0.05,
			seconds * 1.5)
		debris(ground + Vector3.UP * 0.2, 4, radius, 0.12, now, MaterialKit.HULL_DARK, MaterialKit.GUNMETAL)


## A blast of `radius` and `size`'s fireball's radius: how far its centre stands off what it hits.
static func blast_ball(radius: float, size: int) -> float:
	return radius * (0.45 + 0.06 * size)


## A burst in the air at `at`, `radius` across, in `color`, from `now`: a flash, sparks and dark
## puffs hanging where it went off.
func air_burst(at: Vector3, radius: float, color: Color, now: float) -> void:
	flash(at, radius, color.lerp(Color.WHITE, 0.4), now)
	_flashes.add(at, radius * 0.7, now + FLASH_SECONDS, FLASH_SECONDS, color)
	_fireballs.add(at, radius * 0.35, now, 0.22, color.lerp(Color.WHITE, 0.5), 1.0)
	sparks(at, radius, color, now)
	for k: int in 4:
		puff(at + Parts.around(radius * 0.3, 90.0 * k, 0.05 * k), radius * 0.5, Weapons.DARK_SMOKE,
			now + 0.02 * k, 1.0, 0.15)


## A muzzle flash at `at`, `radius` across, in `color`, from `now`, for FLASH_SECONDS.
func flash(at: Vector3, radius: float, color: Color, now: float) -> void:
	_flashes.add(at, radius, now, FLASH_SECONDS, color)


## A ring flash at `at` swelling to `radius`, in `color`, from `now`, for RING_SECONDS.
func ring_flash(at: Vector3, radius: float, color: Color, now: float, seconds: float = RING_SECONDS) -> void:
	_rings.add(at, radius, now, seconds, color)


## A burst of sparks at `at` flying out to about `radius`, in `color`, from `now`.
func sparks(at: Vector3, radius: float, color: Color, now: float) -> void:
	_sparks.add(at, radius, now, SPARK_SECONDS, color)


## A puff of smoke at `at`, `radius` across, in `color`, from `now` for `seconds`, rising `rise`
## (world units) as it swells and fades.
func puff(at: Vector3, radius: float, color: Color, now: float, seconds: float, rise: float) -> void:
	_puffs.add(at, radius, now, seconds, color, rise)


## A column of dark smoke rising from `at` for `seconds` from `now`, its puffs about `radius`
## across, one every SMOKE_COLUMN_STEP, each rising SMOKE_COLUMN_RISE as it swells and fades.
func smoke_column(at: Vector3, radius: float, now: float, seconds: float) -> void:
	var puffs := int(seconds / SMOKE_COLUMN_STEP)
	for k: int in puffs:
		var drift := Parts.around(radius * 0.4 * _noise(9), 360.0 * _noise(10), 0.15)
		puff(at + drift, radius * (0.8 + 0.4 * _noise(11)), Weapons.SMOKE.lerp(Weapons.DARK_SMOKE, 0.4),
			now + k * SMOKE_COLUMN_STEP, SMOKE_COLUMN_PUFF, SMOKE_COLUMN_RISE)


## A glow decal on the ground at `at`, `radius` across, in `color`, from `now`, fading over
## `seconds`: the fake light under a flash or a blast.
func glow(at: Vector3, radius: float, color: Color, now: float, seconds: float = GLOW_SECONDS) -> void:
	_glows.add(Vector3(at.x, 0.03, at.z), radius, now, seconds, color)


## The crackle of a stun round `at`, `radius` across, in `color`, from `now` for `seconds`.
func stun(at: Vector3, radius: float, color: Color, now: float, seconds: float) -> void:
	_stuns.add(Vector3(at.x, maxf(at.y - radius * 0.5, 0.0), at.z), radius, now, seconds, color)


## Gravity well `well` (its `weapon` record), its core at `from`, its plinth `rim` across, holds
## unit `unit` at `to` from `now` for `seconds`: a vortex the record's width across between them
## (Vortices), and the well's own glow and swirl while it holds anything, once a well however many
## it holds.
func vortex(weapon: Weapons.Weapon, well: int, unit: int, from: Vector3, to: Vector3, rim: float, now: float,
		seconds: float) -> void:
	_count_shot(from, weapon.color)
	_vortices.add(from, to, now, seconds, weapon.width, well, unit)
	var k := _wells.find(well)
	if k < 0:
		k = _wells.find(0)
		if k < 0:
			return
		_wells[k] = well
		_well_glow[k] = now
		_well_swirl[k] = now
		_well_until[k] = now
	_well_core[k] = from
	_well_rim[k] = rim
	_well_until[k] = maxf(_well_until[k], now + seconds)


## Every vortex of well `well` (a grav trap's) holding unit `unit` now ends at `to`: its pull follows
## the unit as it is thrown.
func follow_vortices(well: int, unit: int, to: Vector3) -> void:
	for i: int in _vortices.count:
		if _vortices.well[i] == well and _vortices.unit[i] == unit:
			_vortices.to[i] = to


## A grav trap (`weapon`, its record) pulls unit `unit` at `from` towards its mouth at `to`, from
## `now` for `seconds`: a beam in the trap's colour round a white-hot core, PULL_WIDTH of the
## record's width across and growing with the camera as the shots do, its slugs running from the unit
## into the trap, so the strands of its vortex read at the play camera; MAX_PULLS at once, the rest
## left to their vortices. follow_beams moves its start with the unit.
func pull(weapon: Weapons.Weapon, unit: int, from: Vector3, to: Vector3, now: float, seconds: float) -> void:
	var pulls := 0
	for i: int in _beams.count:
		pulls += _beams.follows[i]
	if pulls >= MAX_PULLS:
		return
	_beams.add(from, to, now, seconds, weapon.width * PULL_WIDTH, PULL_THINNING, weapon.color, unit, 0, 0, true)


## Ends now every beam fired by or aimed at unit `unit` (0 for none: it died) or aimed at building
## `building` (0 for none: it fell), so no held beam hangs on after either end has gone.
func end_beams(unit: int, building: int, now: float) -> void:
	for i: int in _beams.count:
		if (unit != 0 and (_beams.unit[i] == unit or _beams.target[i] == unit)) \
				or (building != 0 and _beams.building[i] == building):
			_beams.seconds[i] = maxf(now - _beams.start[i], 0.001)


## Every pull starting at unit `unit` (a grav trap's: no shot follows) now starts at `at`.
func follow_beams(unit: int, at: Vector3) -> void:
	for i: int in _beams.count:
		if _beams.unit[i] == unit and _beams.follows[i] == 1:
			_beams.from[i] = at


## Ends now (over VORTEX_FADE_OUT) every vortex of well `well` (0 for any) holding unit `unit` (0
## for any): a held unit died, or the well fell.
func end_vortices(well: int, unit: int, now: float) -> void:
	for i: int in _vortices.count:
		if (well == 0 or _vortices.well[i] == well) and (unit == 0 or _vortices.unit[i] == unit):
			var ends := now + VORTEX_FADE_OUT
			if _vortices.start[i] + _vortices.seconds[i] > ends:
				_vortices.seconds[i] = maxf(ends - _vortices.start[i], 0.001)
	for k: int in MAX_WELLS:
		if _wells[k] == 0:
			continue
		if well != 0:
			if _wells[k] == well:
				_well_until[k] = 0.0
			continue
		# A unit's end: the well holds on while any of its other vortices does.
		_well_until[k] = 0.0
		for i: int in _vortices.count:
			if _vortices.well[i] == _wells[k]:
				_well_until[k] = maxf(_well_until[k], _vortices.start[i] + _vortices.seconds[i])

## A flak mine's canister thrown up from `from` to the aircraft at `to` from `now`, by `weapon` (its
## record: a shell trailing smoke at its speed), bursting there by its impact (land()).
func canister(weapon: Weapons.Weapon, from: Vector3, to: Vector3, now: float) -> void:
	var flight := maxf(BOLT_MIN_SECONDS, from.distance_to(to) / weapon.speed)
	_bolts.add(from, to, now, flight, 0.0, weapon.width, weapon.length, weapon.color, weapon.impact_size, weapon, 0, 0)


## `count` debris chunks thrown from `at`, about `spread` far, each about `size` across, from
## `now`, in `color_a` and `color_b` by turns.
func debris(at: Vector3, count: int, spread: float, size: float, now: float, color_a: Color, color_b: Color) -> void:
	for k: int in count:
		var angle := TAU * (k + _noise(1)) / count
		var out := Vector3(cos(angle), 0.0, sin(angle)) * (spread * (1.2 + 1.4 * _noise(2)))
		var speed := out + Vector3.UP * (3.0 + 2.5 * _noise(3))
		var turn := Vector3(_noise(4) - 0.5, 1.0, _noise(5) - 0.5).normalized()
		_debris.add(at, speed, turn, 6.0 + 8.0 * _noise(6), now, DEBRIS_SECONDS * (0.8 + 0.4 * _noise(7)),
			size * (0.7 + 0.6 * _noise(8)), color_a if k % 2 == 0 else color_b)


## An impact at `at`, growing to `radius` and fading, in `color`, from `now`.
## `seconds` is its life, IMPACT_SECONDS by default.
func impact(at: Vector3, radius: float, color: Color, now: float, seconds: float = IMPACT_SECONDS) -> void:
	if _impact_count == MAX_IMPACTS or radius <= 0.0:
		return
	var i := _impact_count
	_impact_count += 1
	_impact_at[i] = at
	_impact_start[i] = now
	_impact_radius[i] = radius
	_impact_color[i] = color
	_impact_seconds[i] = seconds


## A lightning arc from `from` to `to`, from `now`, `width` times a branch's thickness.
func lightning(from: Vector3, to: Vector3, now: float, width: float = 1.0) -> void:
	if _arc_count == MAX_ARCS:
		return
	var i := _arc_count
	_arc_count += 1
	_arc_from[i] = from
	_arc_to[i] = to
	_arc_start[i] = now
	_arc_width[i] = width
	_arcs_changed = true


## A scorch mark on the ground at `at`, `radius` across, from `start` (seconds of battle; at once
## by default) for SCORCH_SECONDS, shrinking away at the end, so the field clears.
func scorch(at: Vector3, radius: float, start: float = 0.0) -> void:
	_scorches.add(Vector3(at.x, 0.012, at.z), radius * 2.0, start, SCORCH_SECONDS, Color.WHITE)


## The strip a fallen wall leaves, on the cell centred at `at`, for the rest of the battle.
func wall_rubble(at: Vector3) -> void:
	if _wall_rubble_count == _wall_rubble.instance_count:
		return
	_wall_rubble_buffer.put(_wall_rubble_count, Basis(), at, Color.WHITE, Color(0, 0, 0, 0))
	_wall_rubble_count += 1
	for multimesh: MultiMesh in [_wall_rubble, _wall_rubble_outline]:
		multimesh.buffer = _wall_rubble_buffer.data
		multimesh.visible_instance_count = _wall_rubble_count


## A repair swarm at `at`, `radius` across, from `now` for `seconds`, in `color`: a faint energy dome
## fading over its life, clear at its crown and brighter at its skirt; a ring on the ground at its
## radius pulsing every SWARM_PULSE_STEP; nanite motes rising inside it throughout.
func swarm(at: Vector3, radius: float, now: float, seconds: float, color: Color) -> void:
	var ground := Vector3(at.x, 0.0, at.z)
	_domes.add(ground, radius, now, seconds, color)
	if _swarm_count == MAX_SWARMS:
		return
	var k := _swarm_count
	_swarm_count += 1
	_swarm_at[k] = ground
	_swarm_radius[k] = radius
	_swarm_color[k] = color
	_swarm_until[k] = now + seconds
	_swarm_pulse[k] = now
	_swarm_mote[k] = now


## The swarms on at `now`: each its pulse ring and its next mote when they are due (emitted as it
## goes, never reserved ahead), dropped once its seconds are up.
func _draw_swarms(now: float) -> void:
	var k := 0
	while k < _swarm_count:
		if now >= _swarm_until[k]:
			_swarm_count -= 1
			_swarm_at[k] = _swarm_at[_swarm_count]
			_swarm_radius[k] = _swarm_radius[_swarm_count]
			_swarm_color[k] = _swarm_color[_swarm_count]
			_swarm_until[k] = _swarm_until[_swarm_count]
			_swarm_pulse[k] = _swarm_pulse[_swarm_count]
			_swarm_mote[k] = _swarm_mote[_swarm_count]
			continue
		var ground := _swarm_at[k]
		var color := _swarm_color[k]
		if now >= _swarm_pulse[k]:
			_swarm_pulse[k] = now + SWARM_PULSE_STEP
			ground_ring(ground + Vector3.UP * 0.04, _swarm_radius[k], color.lerp(Color.WHITE, 0.25), now, SWARM_PULSE_STEP,
				SWARM_PULSE_FROM)
		if now >= _swarm_mote[k] and now + SWARM_MOTE_SECONDS <= _swarm_until[k]:
			_swarm_mote[k] = now + SWARM_MOTE_STEP
			var spot := Parts.around(_swarm_radius[k] * 0.85 * sqrt(_noise(12)), 360.0 * _noise(13), 0.15 + 0.4 * _noise(14))
			_motes.add(ground + spot, SWARM_MOTE_SIZE, now, SWARM_MOTE_SECONDS, color.lerp(Color.WHITE, 0.35),
				SWARM_MOTE_RISE)
		k += 1


## A unit healed at `at` by a swarm of `color`, at `now`: a ring flash round it.
func healed(at: Vector3, color: Color, now: float) -> void:
	ring_flash(at, 0.45, color.lerp(Color.WHITE, 0.3), now, 0.3)


## An EMP burst at `at`, `radius` across, in `color`, at `now`: two rings swelling out to its radius
## one after the other, a disc and its light on the ground.
func emp_burst(at: Vector3, radius: float, color: Color, now: float) -> void:
	var ground := Vector3(at.x, 0.05, at.z)
	ground_ring(ground, radius, color.lerp(Color.WHITE, 0.5), now, EMP_RING_SECONDS, EMP_RING_FROM)
	ground_ring(ground, radius * 0.85, color, now + EMP_SECOND_RING, EMP_RING_SECONDS, EMP_RING_FROM)
	impact(ground, radius, color, now, EMP_RING_SECONDS * 1.5)
	glow(ground, radius, color, now, EMP_RING_SECONDS * 2.0)


## One beat of a building disabled by an EMP, at `at` (its centre on the ground), its footprint
## `size` across, in `color`, from `now`: arcs crawling over it, a ring swelling round its footprint
## and a light under it, for EMP_PULSE_STEP (the arcs a little longer, so beats join). BattleView
## calls it every EMP_PULSE_STEP for as long as the sim holds the building disabled, so nothing is
## reserved ahead and a second burst's extension crackles on; disabled_ended stops it at once.
func disabled_beat(at: Vector3, size: float, color: Color, now: float) -> void:
	var ground := Vector3(at.x, 0.0, at.z)
	stun(ground, size * EMP_CRACKLE, color.lerp(Color.WHITE, 0.2), now, EMP_PULSE_STEP + EMP_BEAT_JOIN)
	ground_ring(ground + Vector3.UP * 0.05, size * 0.75, color.lerp(Color.WHITE, 0.35), now, EMP_PULSE_STEP * 0.6,
		EMP_PULSE_FROM)
	glow(ground, size * 1.1, color.lerp(Color.WHITE, 0.25), now, EMP_PULSE_STEP)


## The building at `at` woke at `now` (or fell): its arcs, rings and light end.
func disabled_ended(at: Vector3, now: float) -> void:
	_stuns.end_at(at, now)
	_ground_rings.end_at(at, now)
	_glows.end_at(at, now)


## An orbital strike aimed at `at`, `radius` across, from `now` until it lands `seconds` later,
## over a target whose top stands `top` high: a pulsing ring of `color` on the ground at least
## `ground` across (wider than the footprint under it), the same crosshair hovering over the top
## facing the camera, a ring closing on the marker every STRIKE_COUNT_STEP as the countdown, and in
## the last SKY_BOLT_SECONDS a white-hot bolt falling from the sky onto the point, rings sliding
## down it.
func strike_marker(at: Vector3, radius: float, ground: float, top: float, now: float, seconds: float,
		color: Color) -> void:
	var r := maxf(radius, ground)
	_markers.add(Vector3(at.x, 0.03, at.z), r, now, seconds, color)
	_hover_markers.add(Vector3(at.x, top + HOVER_OVER, at.z), HOVER_SIZE, now, seconds, color)
	var falls := minf(SKY_BOLT_SECONDS, seconds)
	var lands := now + seconds
	var k := 0
	while now + k * STRIKE_COUNT_STEP < lands - falls:
		ground_ring(Vector3(at.x, 0.04, at.z), r, color, now + k * STRIKE_COUNT_STEP, STRIKE_COUNT_STEP,
			STRIKE_COUNT_FROM)
		k += 1
	var width := SKY_BOLT_WIDTH * shot_scale
	_sky_bolts.add(Vector3(at.x, 0.0, at.z), width, lands - falls, falls, color.lerp(Color.WHITE, 0.3))
	for slide: int in STRIKE_SLIDES:
		var share := (slide + 1.0) / STRIKE_SLIDES
		ground_ring(Vector3(at.x, maxf(top, SKY * (1.0 - share)), at.z), width * 1.4,
			color.lerp(Color.WHITE, 0.5), lands - falls * (1.0 - share), falls / STRIKE_SLIDES,
			-0.5)


## A strike landed at `at`, `radius` across, at `now`, on buildings whose top stands `top` high:
## its marker, crosshair, countdown and bolt end; the whole column flashes white from the sky; a
## white-hot fireball of `core` FIREBALL_SHARE of the radius pops on top of what it hits, cooling to
## one of `blast_color` inside it as it shrinks, over `seconds`, over a big blast there (its rings, sparks, debris and scorch), inside a wider ring of
## `blast_color` on the ground and its light; dark smoke billows from the landing and a column
## rises after it.
func strike_landed(at: Vector3, radius: float, top: float, now: float, seconds: float, core: Color,
		blast_color: Color) -> void:
	_markers.end_at(at, now)
	_hover_markers.end_at(at, now)
	_sky_bolts.end_at(at, now)
	_ground_rings.end_at(at, now)
	var ground := Vector3(at.x, 0.0, at.z)
	var roof := Vector3(at.x, top, at.z)
	_beams.add(Vector3(at.x, SKY, at.z), roof, now, STRIKE_FLASH_SECONDS, radius * STRIKE_FLASH_WIDTH, 2.0, core)
	_fireballs.add(roof, radius * FIREBALL_SHARE, now, seconds * 0.75, core, 1.0)
	_fireballs.add(roof, radius * FIREBALL_SHARE * 0.85, now + seconds * 0.3, seconds * 0.9, blast_color, 1.0)
	blast(roof, radius, 2, now, true)
	impact(ground, radius * 1.6, blast_color, now, seconds)
	impact(ground + Vector3.UP * 0.1, radius * 0.9, blast_color.lerp(core, 0.5), now, seconds * 0.7)
	glow(ground, radius * 2.0, blast_color.lerp(core, 0.3), now, seconds)
	for k: int in STRIKE_SMOKE_PUFFS:
		puff(ground + Parts.around(radius * 0.55, 360.0 * k / STRIKE_SMOKE_PUFFS, 0.3 + top * 0.6), radius * 0.6,
			Weapons.SMOKE.lerp(Weapons.DARK_SMOKE, 0.3), now + seconds * 0.45 + 0.05 * k, STRIKE_SMOKE_SECONDS, 2.0)
	smoke_column(ground, radius * 0.35, now + seconds * 0.5, STRIKE_SMOKE_COLUMN)


## A level ring at `at` (on the ground, or at its height) of `color`, from `now` for `seconds`, from
## `from_share` times `radius` more than its radius (less for a negative share) to its radius.
func ground_ring(at: Vector3, radius: float, color: Color, now: float, seconds: float, from_share: float) -> void:
	_ground_rings.add(at, radius, now, seconds, color, from_share)


## A shield generator `id`'s dome, centred on `at`, `radius` across the ground; MAX_SHIELDS at
## most.
func add_shield(id: int, at: Vector3, radius: float) -> void:
	if _shields.size() == MAX_SHIELDS:
		return
	_shields[id] = _shields.size()
	_shield_at[id] = at
	_shield_radius[id] = radius
	_shield_pool[id] = 0
	_shield_flicker[id] = -1.0
	_shield_drop[id] = -1.0
	_shield_domes.visible_instance_count = _shields.size()
	_shields_changed = true


## Shows generator `id`'s dome while its `pool` is up, flickering from `now` when it fell and
## fading out in a ring from `now` when it is gone.
func set_shield(id: int, pool: int, now: float) -> void:
	if not _shields.has(id) or pool == _shield_pool[id]:
		return
	_shields_changed = true
	if pool < _shield_pool[id]:
		_shield_flicker[id] = now
		if now - _shield_rang.get(id, -INF) >= SHIELD_HIT_SECONDS:
			_shield_rang[id] = now
			ground_ring(_shield_at[id] + Vector3.UP * 0.05, _shield_radius[id], MaterialKit.ENERGY.lerp(Color.WHITE, 0.5),
				now, SHIELD_HIT_SECONDS, SHIELD_HIT_FROM)
		if pool <= 0:
			_shield_drop[id] = now
			impact(_shield_at[id], _shield_radius[id], MaterialKit.ENERGY, now, SHIELD_DROP_SECONDS)
		sound(&"shield_down" if pool <= 0 else &"shield_hit", now)
	elif pool > 0:
		_shield_drop[id] = -1.0
		if _shield_pool[id] <= 0:
			sound(&"shield_up", now)
	_shield_pool[id] = pool


## Plays `key` (&"" plays nothing) at `at` on the battle's clock: now when that is now or past,
## else scheduled as far ahead as the view's speed makes it in real time (a burst's later shots, a
## trap going off after it pops up).
func sound(key: StringName, at: float, pitch_jitter: float = 0.06, volume_db: float = 0.0) -> void:
	if key == &"":
		return
	var delay := (at - clock) / maxi(speed, 1)
	if delay > SOUND_LATE:
		# Dated in real time at the speed now: a speed toggled before it plays leaves it as it was
		# (a leftover, accepted).
		audio.schedule(key, delay, pitch_jitter, volume_db)
	else:
		audio.play(key, pitch_jitter, volume_db)


# --- Drawing ---------------------------------------------------------------------

## The camera's size now (BattleView, each frame): the shots' growth for it (shot_scale).
func set_zoom(size: float) -> void:
	shot_scale = clampf(1.0 + (size - SHOT_ZOOM_FROM) * SHOT_GROWTH, 1.0, SHOT_SCALE_MAX)


## Draws everything at `now`, the battle's clock, and drops what has ended.
func draw(now: float) -> void:
	var profiled := Profile.enabled
	var started := Time.get_ticks_usec() if profiled else 0
	_draw_flights(_bolts, now)
	_draw_flights(_missiles, now)
	_draw_flights(_bombs, now)
	_draw_flights(_pulses, now)
	if profiled:
		started = Profile.since(&"fx_flights", started)
	_beams.draw(now, shot_scale)
	_draw_vortices(now)
	if profiled:
		started = Profile.since(&"fx_beams_vortices", started)
	_debris.draw(now)
	if profiled:
		started = Profile.since(&"fx_debris", started)
	_draw_impacts(now)
	_draw_arcs(now)
	if profiled:
		started = Profile.since(&"fx_impacts_arcs", started)
	_draw_swarms(now)
	_domes.draw(now, DOME_HEIGHT, 1.0)
	_motes.draw(now, 1.0, 0.0)
	_markers.draw(now, 1.0, 0.0)
	_hover_markers.draw(now, 1.0, 0.0)
	_sky_bolts.draw(now, 1.0, 0.0)
	_fireballs.draw(now, 1.0, 0.0)
	_flashes.draw(now, 1.0, 0.0)
	_rings.draw(now, 1.0, 0.0)
	_sparks.draw(now, 1.0, 0.0)
	_ground_rings.draw(now, 1.0, 0.0)
	_puffs.draw(now, 1.0, 1.5)
	_glows.draw(now, 1.0, 0.0)
	_stuns.draw(now, 1.0, 0.0)
	_draw_shields(now)
	_scorches.draw(now, 1.0, 0.0)
	if profiled:
		Profile.since(&"fx_timed", started)


## Starts a frame's health bars.
func begin_bars() -> void:
	_bar_count = 0


## A health bar `fraction` full in `color` over `at`.
func bar(at: Vector3, fraction: float, color: Color) -> void:
	if _bar_count + 2 > MAX_BARS:
		return
	var back := Basis(_across * (BAR_SIZE.x + 2.0 * BAR_BORDER), _up * (BAR_SIZE.y + 2.0 * BAR_BORDER), Vector3.BACK)
	var fill := clampf(fraction, 0.0, 1.0)
	var front := Basis(_across * (BAR_SIZE.x * fill), _up * BAR_SIZE.y, Vector3.BACK)
	var front_at := at - _across * (BAR_SIZE.x * (1.0 - fill) * 0.5)
	if not _bars_changed and not (_bar_buffer.same(_bar_count, back, at, MaterialKit.INK)
			and _bar_buffer.same(_bar_count + 1, front, front_at, color)):
		_bars_changed = true
	_bar_buffer.put(_bar_count, back, at, MaterialKit.INK, Color(0, 0, 0, 0))
	_bar_buffer.put(_bar_count + 1, front, front_at, color, Color(0, 0, 0, 0))
	_bar_count += 2


## Ends a frame's health bars and draws them, when any was added, dropped or moved.
func end_bars() -> void:
	if not _bars_changed and _bar_count == _bars_shown:
		return
	_bars_changed = false
	_bars_shown = _bar_count
	_bars.buffer = _bar_buffer.data
	_bars.visible_instance_count = _bar_count


## A basis turning a mesh built along +Z to `forward` (a unit vector), `width` across and `length`
## along, right-handed so its faces keep their winding.
static func along(forward: Vector3, width: float, length: float) -> Basis:
	var side := forward.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := forward.cross(side)
	return Basis(side * width, up * width, forward * length)


## Each shield's dome: up, flickering (never hidden) for SHIELD_FLICKER_SECONDS after it absorbs,
## fading out after it drops, gone at no size. Handed over only when a shield was added or its pool
## moved, or one flickers or fades now or did at the last draw.
func _draw_shields(now: float) -> void:
	if _shields.is_empty():
		return
	var moving := false
	for id: int in _shields:
		if (_shield_flicker[id] >= 0.0 and now - _shield_flicker[id] < SHIELD_FLICKER_SECONDS) \
				or (_shield_drop[id] >= 0.0 and now - _shield_drop[id] < SHIELD_DROP_SECONDS):
			moving = true
			break
	if not moving and not _shields_moving and not _shields_changed:
		return
	_shields_moving = moving
	_shields_changed = false
	for id: int in _shields:
		var r := _shield_radius[id]
		var fade := 0.0
		var tint := Color.WHITE
		var since := now - _shield_flicker[id]
		if _shield_flicker[id] >= 0.0 and since < SHIELD_FLICKER_SECONDS:
			var beat := int(since * SHIELD_FLICKER_RATE) % 2 == 0
			fade = 0.0 if beat else SHIELD_FLICKER_FADE
			tint = Color.WHITE * (SHIELD_FLICKER_BRIGHT if beat else 1.0)
		if _shield_pool[id] <= 0:
			var gone := (now - _shield_drop[id]) / SHIELD_DROP_SECONDS if _shield_drop[id] >= 0.0 else 1.0
			fade = clampf(gone, 0.0, 1.0)
			r *= 1.0 + SHIELD_DROP_SWELL * fade if gone < 1.0 else 0.0
		_shield_buffer.put(_shields[id], Basis.from_scale(Vector3.ONE * r), _shield_at[id], tint, Color(0, 0, 0, fade))
	_shield_domes.buffer = _shield_buffer.data


func _count_shot(from: Vector3, color: Color) -> void:
	bolts_fired += 1
	last_bolt_from = from
	last_bolt_color = color


## `weapon`'s muzzle flash at `from` at `now`, by its record's shape; none at size 0.
func _muzzle(weapon: Weapons.Weapon, from: Vector3, now: float) -> void:
	if weapon.flash <= 0.0:
		return
	match weapon.flash_shape:
		Weapons.Flash.RING:
			ring_flash(from, weapon.flash, weapon.color.lerp(Color.WHITE, 0.3), now)
			flash(from, weapon.flash * 0.6, weapon.color, now)
		_:
			flash(from, weapon.flash, weapon.color, now)


## An instant weapon from `from` reached `to` at `now`: it lands on the near side of its target (when `impact` is above 0) and its
## target is told.
func _arrive(weapon: Weapons.Weapon, from: Vector3, to: Vector3, impact: float, building: int, unit: int,
		now: float) -> void:
	if impact > 0.0:
		land(weapon, _surface(from, to, stand_off(weapon, impact)), impact, now)
	if arrived.is_valid() and (building != 0 or unit != 0):
		arrived.call(building, unit, false)


## Whether `weapon` lands as a blast (small, medium or big).
static func _is_blast(weapon: Weapons.Weapon) -> bool:
	return weapon.impact in [Weapons.Impact.BLAST_S, Weapons.Impact.BLAST_M, Weapons.Impact.BLAST_L]


## How far short of the point it was aimed at `weapon`'s impact of `size` lands: SURFACE, or a
## blast's fireball's radius when that is more, so the fireball stands clear of what it hits.
static func stand_off(weapon: Weapons.Weapon, size: float) -> float:
	var r := maxf(size, weapon.impact_size)
	match weapon.impact:
		Weapons.Impact.BLAST_S:
			return maxf(SURFACE, blast_ball(r, 0))
		Weapons.Impact.BLAST_M:
			return maxf(SURFACE, blast_ball(r, 1))
		Weapons.Impact.BLAST_L:
			return maxf(SURFACE, blast_ball(r, 2))
	return SURFACE


## Where a shot from `from` at `to` (a target's middle, a building's near face) lands: `back` short
## of it on the side it came from, and a little up, so its impact shows in front of what it hits
## rather than inside it.
func _surface(from: Vector3, to: Vector3, back: float) -> Vector3:
	var line := to - from
	line.y = 0.0
	if line.length_squared() < 0.0001:
		return to
	return to - line.normalized() * back + Vector3.UP * (SURFACE * 0.3)


## The arc tower's strike from `from` to `to` at `now`: a thick main arc and two branches forking
## off it towards the target.
func _strike(from: Vector3, to: Vector3, now: float) -> void:
	lightning(from, to, now, ARC_MAIN)
	var line := to - from
	var side := line.cross(Vector3.UP)
	side = side.normalized() if side.length_squared() > 0.0001 else Vector3.RIGHT
	for k: int in 2:
		var fork := from + line * (0.35 + 0.25 * k)
		var reach := line.length() * 0.3
		lightning(fork, fork + line.normalized() * reach * 0.6 + side * (reach * (0.6 if k == 0 else -0.6))
			+ Vector3.DOWN * reach * 0.2, now, ARC_FORK)


## The vortices at `now`: each one's sheath (the low instances) and strands (after), its sheath
## pulsing, its strands turning, faded in over VORTEX_FADE_IN and out over VORTEX_FADE_OUT; while
## it holds (not fading out), its rings from its own clock: a ring tightening round the unit, one
## every VORTEX_RING_SECONDS, and a ring sliding down the beam to the well, one every
## VORTEX_SLIDE_STEP, VORTEX_SLIDE_SECONDS on the way; they stop the moment it fades. Each
## well holding anything glows round its plinth (a pulsing decal every VORTEX_GLOW_STEP) and swirls
## at its mouth (a ring every VORTEX_SWIRL_STEP), once a well.
func _draw_vortices(now: float) -> void:
	var list := _vortices
	if list.count == 0 and list._empty:
		return
	var i := 0
	while i < list.count:
		if now - list.start[i] >= list.seconds[i]:
			list.remove(i)
			continue
		i += 1
	var n := list.count
	for v: int in n:
		var t := now - list.start[v]
		var left := list.seconds[v] - t
		var fade := clampf(t / VORTEX_FADE_IN, 0.0, 1.0) * clampf(left / VORTEX_FADE_OUT, 0.0, 1.0)
		var from := list.from[v]
		var to := list.to[v]
		var line := to - from
		var forward := line.normalized()
		var w := list.width[v]
		var tint := Color(1, 1, 1, fade)
		var sheath := w * (1.0 + VORTEX_SWELL * sin(TAU * VORTEX_PULSE * t))
		var crowd := Color(1, 1, 1, fade)
		var strands := w
		for other: int in n:
			if other != v and list.well[other] == list.well[v]:
				sheath *= VORTEX_CROWD_WIDTH
				crowd.a *= VORTEX_CROWD_ALPHA
				strands *= VORTEX_CROWD_STRANDS
				break
		list.buffer.put(v, along(forward, sheath, line.length()), from, crowd, Color(0, 0, 0, 0))
		list.buffer.put(n + v, Basis(forward, VORTEX_SPIN * t) * along(forward, strands, line.length()), from, tint,
			Color(1, 0, 0, 0))
		# Its rings, none once it fades: the tightening ring, then the sliding ones.
		var r := v * VORTEX_RINGS
		var holding := left > VORTEX_FADE_OUT
		var u := fmod(t, VORTEX_RING_SECONDS) / VORTEX_RING_SECONDS
		var across := 2.0 * VORTEX_RING_SIZE * (1.5 - 0.5 * u) if holding else 0.0
		_vortex_ring_buffer.put(r, _rings.facing.scaled(Vector3.ONE * across), to, VORTEX_BAND, Color(0, 0, 0, 0))
		var newest := floorf(t / VORTEX_SLIDE_STEP)
		for k: int in VORTEX_RINGS - 1:
			var slid := (t - (newest - k) * VORTEX_SLIDE_STEP) / VORTEX_SLIDE_SECONDS
			var size := w * VORTEX_SLIDE_SIZE * (1.0 - VORTEX_SLIDE_NARROW * slid)
			if not holding or newest - k < 0.0 or slid >= 1.0:
				size = 0.0
			_vortex_ring_buffer.put(r + 1 + k, along(-forward, size, size), to.lerp(from, minf(slid, 1.0)), VORTEX_DEEP,
				Color(0, 0, 0, 0))
	list.multimesh.buffer = list.buffer.data
	list.multimesh.visible_instance_count = n * 2
	_vortex_rings.buffer = _vortex_ring_buffer.data
	_vortex_rings.visible_instance_count = n * VORTEX_RINGS
	list._empty = n == 0
	for k: int in MAX_WELLS:
		if _wells[k] == 0:
			continue
		if now >= _well_until[k] - VORTEX_FADE_OUT:
			_wells[k] = 0
			continue
		var core := _well_core[k]
		if now >= _well_glow[k]:
			_well_glow[k] = now + VORTEX_GLOW_STEP
			glow(Vector3(core.x, 0.0, core.z), _well_rim[k], VORTEX_GLOW, now, VORTEX_GLOW_STEP * 1.5)
		if now >= _well_swirl[k]:
			_well_swirl[k] = now + VORTEX_SWIRL_STEP
			_rings.add(core, VORTEX_SWIRL_SIZE, now, VORTEX_SWIRL_STEP, VORTEX_BAND)


func _draw_flights(list: Flights, now: float) -> void:
	if list.count == 0 and list._empty:
		return
	var i := 0
	while i < list.count:
		var t := (now - list.start[i]) / list.seconds[i]
		if t >= 1.0:
			var weapon := list.weapon[i]
			var to := list.to[i]
			if list.impact[i] > 0.0:
				land(weapon, _surface(list.from[i], to, stand_off(weapon, list.impact[i])), list.impact[i], now)
			if arrived.is_valid() and (list.building[i] != 0 or list.unit[i] != 0):
				arrived.call(list.building[i], list.unit[i], _is_blast(weapon))
			list.remove(i)
			continue
		if t < 0.0:
			list.buffer.put(i, Basis.from_scale(Vector3.ZERO), list.from[i], list.color[i], Color(0, 0, 0, 0))
			i += 1
			continue
		var at := list.point(i, t)
		var heading := list.heading(i, t)
		var forward := heading.normalized() if heading.length_squared() > 0.000001 else Vector3.FORWARD
		var across := list.width[i] * ((0.4 + 1.4 * t) if list.grows else 1.0)
		var length := list.length[i] if not list.grows else across
		if list == _bolts:
			across *= shot_scale
			length *= sqrt(shot_scale)
		list.buffer.put(i, along(forward, across, length), at, list.color[i], Color(0, 0, 0, 0))
		var weapon := list.weapon[i]
		if weapon.trail != Weapons.Trail.NONE and now >= list.trail_at[i]:
			list.trail_at[i] = maxf(list.trail_at[i] + TRAIL_STEP, now)
			if weapon.trail == Weapons.Trail.SMOKE:
				puff(at - forward * 0.3 * list.width[i], 0.16, Weapons.SMOKE, now, 0.8, 0.25)
			elif weapon.trail == Weapons.Trail.STARS:
				flash(at - forward * length * 0.45, across * STAR_TRAIL, weapon.trail_color.lerp(Color.WHITE, 0.3), now)
			else:
				puff(at - forward * list.length[i] * 0.4, list.width[i] * 0.45, weapon.trail_color, now, 0.35, 0.05)
		i += 1
	list.multimesh.buffer = list.buffer.data
	list.multimesh.visible_instance_count = list.count
	list._empty = list.count == 0


func _draw_impacts(now: float) -> void:
	if _impact_count == 0 and _impacts_empty:
		return
	var i := 0
	while i < _impact_count:
		var t := (now - _impact_start[i]) / _impact_seconds[i]
		if t >= 1.0:
			_impact_count -= 1
			var last := _impact_count
			_impact_at[i] = _impact_at[last]
			_impact_start[i] = _impact_start[last]
			_impact_radius[i] = _impact_radius[last]
			_impact_color[i] = _impact_color[last]
			_impact_seconds[i] = _impact_seconds[last]
			continue
		var grow := lerpf(IMPACT_START, 1.0, 1.0 - (1.0 - t) * (1.0 - t)) * _impact_radius[i] * 2.0 if t >= 0.0 else 0.0
		var at := _impact_at[i]
		_impact_buffer.put(i, Basis.from_scale(Vector3(grow, grow, grow)), Vector3(at.x, at.y + 0.05, at.z),
			_impact_color[i], Color(0, 0, 0, maxf(t, 0.0) * maxf(t, 0.0)))
		i += 1
	_impacts.buffer = _impact_buffer.data
	_impacts.visible_instance_count = _impact_count
	_impacts_empty = _impact_count == 0


func _draw_arcs(now: float) -> void:
	var i := 0
	while i < _arc_count:
		if now - _arc_start[i] >= ARC_SECONDS:
			_arc_count -= 1
			var last := _arc_count
			_arc_from[i] = _arc_from[last]
			_arc_to[i] = _arc_to[last]
			_arc_start[i] = _arc_start[last]
			_arc_width[i] = _arc_width[last]
			_arcs_changed = true
			continue
		i += 1
	# Every arc re-jags on the same beat, so the buffer is handed over once a step, not a frame.
	var step := int(now / ARC_JAG)
	if not _arcs_changed and (_arc_count == 0 or step == _arc_step):
		return
	_arcs_changed = false
	_arc_step = step
	var toward := _rings.facing.z
	var cores := 0
	for k: int in _arc_count:
		var from := _arc_from[k]
		var along_arc := _arc_to[k] - from
		var forward := along_arc.normalized()
		var side := forward.cross(Vector3.UP)
		if side.length_squared() < 0.0001:
			side = Vector3.RIGHT
		side = side.normalized()
		var up := side.cross(forward)
		var roll := (step + k) % 4 * PI * 0.5
		var rolled := side * cos(roll) + up * sin(roll)
		var w := _arc_width[k]
		var tint := ARC_TINT.lerp(Color.WHITE, 0.5) if now - _arc_start[k] < ARC_BRIGHT else ARC_TINT
		_arc_buffer.put(k, Basis(rolled * w, rolled.cross(forward) * w, along_arc), from, tint, Color(0, 0, 0, 0))
		if w >= ARC_MAIN:
			var c := w * ARC_CORE
			_arc_buffer.put(_arc_count + cores, Basis(rolled * c, rolled.cross(forward) * c, along_arc),
				from + toward * (0.07 * w), ARC_WHITE, Color(0, 0, 0, 0))
			cores += 1
	_arcs.buffer = _arc_buffer.data
	_arcs.visible_instance_count = _arc_count + cores


## `mesh` (a LowPolyMesh's, its CORE parts its opaque surface) with that surface drawn by
## CORE_SHADER, its slugs travelling `flow` times a second (0 for none).
static func _core(mesh: ArrayMesh, flow: float = 0.0) -> ArrayMesh:
	return _with_shader(mesh, CORE_SHADER, {"flow": flow})


## The effects' own shaders, one each by its code, shared by every material made from it
## (_with_shader), so each compiles once.
static var _shaders: Dictionary[String, Shader] = {}


## `mesh` (a LowPolyMesh's) with its opaque surface drawn by a shader of `code` (one shared Shader a
## code), its uniforms set from `parameters` on a material of its own.
static func _with_shader(mesh: ArrayMesh, code: String, parameters: Dictionary) -> ArrayMesh:
	if not _shaders.has(code):
		var made := Shader.new()
		made.code = code
		_shaders[code] = made
	var shader: Shader = _shaders[code]
	var material := ShaderMaterial.new()
	material.shader = shader
	for name: String in parameters:
		material.set_shader_parameter(name, parameters[name])
	for surface: int in mesh.get_surface_count():
		if mesh.surface_get_material(surface) == MaterialKit.toon():
			mesh.surface_set_material(surface, material)
	return mesh


## `mesh` with a flat ring on the ground of its own, from `inner` to 1 of its unit radius, in
## `color`, unshaded and tinted by the instance colour.
static func _add_ground_ring(mesh: ArrayMesh, inner: float, color: Color) -> void:
	var vertices := PackedVector3Array()
	var sides := 40
	for k: int in sides:
		var a := Vector3(cos(TAU * k / sides), 0.0, sin(TAU * k / sides))
		var b := Vector3(cos(TAU * (k + 1) / sides), 0.0, sin(TAU * (k + 1) / sides))
		for corner: Vector3 in [a * inner, b, a, a * inner, b * inner, b]:
			vertices.append(corner + Vector3.UP * 0.03)
	var colors := PackedColorArray()
	colors.resize(vertices.size())
	colors.fill(color)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)


## `mesh` with an ink shell of its own: its first surface's triangles again, `out` larger about the
## mesh's origin and wound the other way, on an unshaded ink material that ignores the instance
## colour, so the back faces show round it as an outline (the inverted hull, as the models' ink).
static func _inked(mesh: ArrayMesh, out: float) -> ArrayMesh:
	var source := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = source[Mesh.ARRAY_INDEX] if source[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var shell := PackedVector3Array()
	var count := indices.size() if not indices.is_empty() else vertices.size()
	for i: int in range(0, count, 3):
		for corner: int in [0, 2, 1]:
			var at := vertices[indices[i + corner] if not indices.is_empty() else i + corner]
			shell.append(at * (1.0 + out) + Vector3.DOWN * (out * 0.5))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = shell
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = MaterialKit.INK
	mesh.surface_set_material(mesh.get_surface_count() - 1, ink)
	return mesh


## The triangle (a, b, c) of the unlit glow, facing both ways.
static func _both_faces(m: LowPolyMesh, a: Vector3, b: Vector3, c: Vector3) -> void:
	m.triangle(a, b, c, BOLT)
	m.triangle(a, c, b, BOLT)


## A number in [0, 1) from the scatter counter, a different one each call, the same every run.
func _noise(salt: int) -> float:
	_scatter += 1
	var x := sin(float(_scatter * 31 + salt * 977) * 12.9898) * 43758.5453
	return x - floorf(x)


## The scorch mark's mesh: a soft decal on the ground, half a unit across, its rim in SCORCH_LOBES
## irregular lobes, SCORCH_TINT at SCORCH_ALPHA in the middle fading to nothing at the rim by its
## vertex colours, on an unshaded alpha-blended material; it shrinks away at the end of its life
## (Timed's MARK).
static func _scorch_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var sides := 30
	var middle := Color(SCORCH_TINT, SCORCH_ALPHA)
	var halfway := Color(SCORCH_TINT, SCORCH_ALPHA * 0.75)
	var rim := Color(SCORCH_TINT, 0.0)
	for k: int in sides:
		var corners: Array[Vector3] = []
		for side: int in [k, k + 1]:
			var a := TAU * side / sides
			var lobe := 1.0 + SCORCH_LOBE_REACH * sin(SCORCH_LOBES * a + 0.7 * sin(3.0 * a))
			corners.append(Vector3(cos(a), 0.0, sin(a)) * 0.5 * lobe)
		var inner_a := corners[0] * 0.55
		var inner_b := corners[1] * 0.55
		for corner: Array in [[Vector3.ZERO, middle], [inner_b, halfway], [inner_a, halfway],
				[inner_a, halfway], [inner_b, halfway], [corners[1], rim],
				[inner_a, halfway], [corners[1], rim], [corners[0], rim]]:
			vertices.append(corner[0])
			colors.append(corner[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mesh.surface_set_material(0, material)
	return mesh


## The glow decal's mesh: a unit-radius disc on the ground, white in the middle fading to nothing
## at its rim by its vertex colours, on an additive unshaded material; the instance colour tints
## and fades it.
static func _glow_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var sides := 24
	for k: int in sides:
		var a := TAU * k / sides
		var b := TAU * (k + 1) / sides
		for corner: Vector3 in [Vector3.ZERO, Vector3(cos(b), 0.0, sin(b)), Vector3(cos(a), 0.0, sin(a))]:
			vertices.append(corner)
			colors.append(Color.WHITE if corner == Vector3.ZERO else Color(0, 0, 0, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	return mesh


## The vortex's mesh, a unit across and a unit long along +Z, in two parts its UV.x tells apart
## (VORTEX_SHADER draws the one the instance's custom data x names): the sheath (0), a sixteen-sided
## tube of radius 0.5 in VORTEX_HAZE, its normals out, so the shader fades it from the core's edge
## to its rim; and the strands (1): a pale core rod on the axis and a double helix of two strands
## (opposite each other, the same way round) winding VORTEX_TURNS turns round it, each band of a
## strand VORTEX_BANDS of a turn, lilac and violet in turn, two thirds of each band drawn and the
## rest a gap.
static func _vortex_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var sides := 16
	for k: int in sides:
		var a := Vector3(cos(TAU * k / sides), sin(TAU * k / sides), 0.0)
		var b := Vector3(cos(TAU * (k + 1) / sides), sin(TAU * (k + 1) / sides), 0.0)
		for corner: Vector3 in [a, b, b + Vector3.BACK * 2.0, a, b + Vector3.BACK * 2.0, a + Vector3.BACK * 2.0]:
			var ring := Vector3(corner.x, corner.y, 0.0)
			vertices.append(ring * 0.5 + Vector3(0, 0, corner.z * 0.5))
			normals.append(ring)
			colors.append(VORTEX_HAZE)
			uvs.append(Vector2(0, 0))
	var start := vertices.size()
	_vortex_tube(vertices, colors, Vector3(0, 0, 0), Vector3(0, 0, 1), 0.05, VORTEX_CORE)
	var steps_per_band := 4
	var bands := VORTEX_TURNS * VORTEX_BANDS
	for strand: int in 2:
		for band: int in bands:
			var tint := VORTEX_BAND if band % 2 == 0 else VORTEX_DEEP
			var last := Vector3.ZERO
			for k: int in steps_per_band + 1:
				# Two thirds of the band drawn, the rest its gap.
				var t := (band + (2.0 / 3.0) * k / steps_per_band) / bands
				var angle := TAU * VORTEX_TURNS * t + PI * strand
				var at := Vector3(cos(angle) * 0.34, sin(angle) * 0.34, t)
				if k > 0:
					_vortex_tube(vertices, colors, last, at, 0.085, tint)
				last = at
	for k: int in vertices.size() - start:
		normals.append(Vector3.UP)
		uvs.append(Vector2(1, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shader := Shader.new()
	shader.code = VORTEX_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	mesh.surface_set_material(0, material)
	return mesh


## A square tube `radius` across from `a` to `b` in `color` into the arrays, its four faces.
static func _vortex_tube(vertices: PackedVector3Array, colors: PackedColorArray, a: Vector3, b: Vector3,
		radius: float, color: Color) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized() * radius
	var up := axis.cross(side).normalized() * radius
	var ring: Array[Vector3] = [side, up, -side, -up]
	for k: int in 4:
		var p := ring[k]
		var q := ring[(k + 1) % 4]
		for corner: Vector3 in [a + p, b + p, b + q, a + p, b + q, a + q]:
			vertices.append(corner)
			colors.append(color)


## The smoke puff's mesh: a comic cloud of unit radius, flat, its face up (CLOUD turns it to the
## camera), three overlapping lobes in two flat tones, the top one lighter, each opaque to
## CLOUD_EDGE of its radius and gone at its rim in a thin ramp, so its outline is a cloud's, on an
## unshaded alpha-blended material; the instance colour tints it and its alpha fades it.
static func _cloud_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var sides := 10
	# [centre x, centre z (-z is up on the screen), radius, shade], the top lobe last, over the rest.
	var lobes: Array[Array] = [[-0.38, 0.15, 0.55, 0.82], [0.4, 0.12, 0.55, 0.82], [0.0, 0.05, 0.72, 0.88],
		[0.08, -0.38, 0.5, 1.0]]
	for lobe: Array in lobes:
		var centre := Vector3(float(lobe[0]), 0.0, float(lobe[1]))
		var r: float = lobe[2]
		var shade: float = lobe[3]
		var solid := Color(shade, shade, shade, 1.0)
		var gone := Color(shade, shade, shade, 0.0)
		for k: int in sides:
			var a := Vector3(cos(TAU * k / sides), 0.0, sin(TAU * k / sides)) * r
			var b := Vector3(cos(TAU * (k + 1) / sides), 0.0, sin(TAU * (k + 1) / sides)) * r
			for corner: Array in [[Vector3.ZERO, solid], [b * CLOUD_EDGE, solid], [a * CLOUD_EDGE, solid],
					[a * CLOUD_EDGE, solid], [b * CLOUD_EDGE, solid], [b, gone],
					[a * CLOUD_EDGE, solid], [b, gone], [a, gone]]:
				vertices.append(centre + corner[0])
				colors.append(corner[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	return mesh


## A MultiMesh of `mesh` for up to `count` instances with colours and custom data, none shown, its
## bounds the field's `area`, in an instance under this node casting a shadow when `shadow`.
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
