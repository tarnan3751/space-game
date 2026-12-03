class_name Motion
extends RefCounted
## How a moving part of a model moves about its pivot (Parts.moving,
## docs/reference/art-style.md, **Animation**): it spins, swings or slides, eased. A Motion is
## built with spin(), swing() or slide(), shared by every view of the model, and never changed;
## BuildingView asks it for the part's transform at clock() each frame.
##
## clock() is the game's one animation clock: seconds from a monotonic clock, wrapping every
## WRAP_SECONDS as the shaders' time did, so a period that divides it never jumps. main.gd sets it
## once a frame (tick) and hands the same value to the shaders as the anim_time global, so a
## moving part and its surface effects keep step. The harness may fix it (fix_clock), so two runs
## draw the same poses at the same clock values.
##
## Identical buildings do not move in lockstep: a building's parts run on the clock plus its offset
## (offset_at), its share of spread() seconds from the cell it stands over, which the shaders work
## out the same way for its folded parts and surface effects (effects.gdshaderinc, spread_share),
## so BuildingView poses its nodes at clock() + offset_at(its position). The share is one of
## SPREAD_BUCKETS, the building's bucket (spread_bucket); a moving part's node, whose own origin may
## stand over another cell as it turns, carries its building's bucket in its transform instead
## (mark: its local x stretched by a hair), which the shaders read back first, so every node of a
## building runs on the building's clock. While the clock is fixed the spread is 0, so a fixed
## clock draws every building at that very moment.
##
## SWING and SLIDE move between -amplitude and +amplitude on a wave s(u) of the cycle's share u,
## from -1 to 1. At s = -1 the part is at its rest turned or moved by -amplitude: a HAMMER rests
## (and strikes) there and is lifted at +amplitude, a RECOIL kicks out to +amplitude and eases
## back to rest at -amplitude.

enum Kind { SPIN, SWING, SLIDE }
## LINEAR: a triangle wave. SMOOTH: a sine. HAMMER: a slow rise over 70 % of the cycle, a fast
## fall over 10 %, a hold at rest for 20 %: press arms, pile drivers. RECOIL: its mirror, a fast
## rise over 10 %, a slow fall over 70 %, a hold for 20 %: a gun barrel's kick.
enum Ease { LINEAR, SMOOTH, HAMMER, RECOIL }

var kind: Kind = Kind.SPIN
var easing: Ease = Ease.SMOOTH
## Unit length.
var axis := Vector3.UP
## SPIN: radians a second.
var rate := 0.0
## SWING: degrees; SLIDE: world units.
var amplitude := 0.0
## SWING and SLIDE: seconds a cycle.
var period := 1.0
## SWING and SLIDE: 0 to 1, where in its cycle the part is at time 0.
var phase := 0.0

const WRAP_SECONDS := 3600
## How far apart, in seconds, the buildings' clocks run: more than the longest period of any
## building's motion, so their phases spread over whole cycles.
const SPREAD_SECONDS := 32.0
## How many shares of the spread there are: a building runs bucket / SPREAD_BUCKETS of it ahead.
const SPREAD_BUCKETS := 128
## A node's mark: its local x stretched by (bucket + 1) times this (at most 0.8 %, under a pixel on
## any part at the closest zoom), so the shaders find the bucket as the ratio of its basis's first two
## columns' lengths, whatever it turns about, with 0 (no stretch) for an unmarked instance.
const MARK_STEP := 1.0 / 16384.0
static var _clock: float = 0.0
## The clock fix_clock set, negative while the clock runs.
static var _fixed: float = -1.0


## The animation clock now, in seconds, as of this frame's tick().
static func clock() -> float:
	return _clock


## Reads the monotonic clock into clock() and returns it; main.gd calls it once a frame, before
## the views animate.
static func tick() -> float:
	if _fixed >= 0.0:
		_clock = _fixed
	else:
		_clock = (Time.get_ticks_usec() % (WRAP_SECONDS * 1000000)) / 1000000.0
	return _clock


## Holds the clock at `time` seconds from the next tick() on, for the harness (HarnessScenario.fix_clock),
## the spread 0 meanwhile; a negative `time` lets it run on the monotonic clock again.
static func fix_clock(time: float) -> void:
	_fixed = time


## How far apart the buildings' clocks run now, in seconds: SPREAD_SECONDS, 0 while the clock is fixed.
## main.gd hands it to the shaders as the anim_spread global.
static func spread() -> float:
	return SPREAD_SECONDS if _fixed < 0.0 else 0.0


## The seconds a building standing at `origin` (its model's root, in the world) runs ahead of
## clock(): its share (spread_share) of spread().
static func offset_at(origin: Vector3) -> float:
	return spread_share(origin) * spread()


## A building's share of the spread, 0 to 1 in SPREAD_BUCKETS steps, from the cell under `origin`:
## exactly the shaders' spread_share (effects.gdshaderinc).
static func spread_share(origin: Vector3) -> float:
	return float(spread_bucket(origin)) / SPREAD_BUCKETS


## The scale that marks a moving part's node with `bucket` (mark the node's transform with it, last,
## on its own side): its local x stretched by (bucket + 1) MARK_STEP.
static func mark(bucket: int) -> Vector3:
	return Vector3(1.0 + (bucket + 1) * MARK_STEP, 1.0, 1.0)


## The bucket a marked basis carries (mark), -1 for an unmarked one: for the harness.
static func marked(basis: Basis) -> int:
	return roundi((basis.x.length() / basis.y.length() - 1.0) / MARK_STEP) - 1


## A building's bucket of the spread, 0 to SPREAD_BUCKETS - 1, from the cell under `origin`: the
## same integer hash on 32-bit words as the shaders' (effects.gdshaderinc, spread_bucket).
static func spread_bucket(origin: Vector3) -> int:
	const WORD := 0xFFFFFFFF
	var x := floori(origin.x + 0.25) + 1024
	var z := floori(origin.z + 0.25) + 1024
	var h := ((x * 73856093) & WORD) ^ ((z * 19349663) & WORD)
	h = h ^ (h >> 15)
	# 2246822519 in two halves, so no product leaves 63 bits.
	h = (h * (2246822519 & 0xFFFF) + (((h * (2246822519 >> 16)) & 0xFFFF) << 16)) & WORD
	h = h ^ (h >> 13)
	return (h & 0xFFFF) * SPREAD_BUCKETS >> 16


## Continuous rotation about `axis` through the pivot at `rate` radians a second.
static func spin(new_axis: Vector3, new_rate: float) -> Motion:
	var motion := Motion.new()
	motion.kind = Kind.SPIN
	motion.axis = new_axis.normalized()
	motion.rate = new_rate
	return motion


## Rotation about `axis` through the pivot, between -amplitude and +amplitude degrees.
static func swing(new_axis: Vector3, new_amplitude: float, new_period: float, new_phase: float = 0.0,
		new_ease: Ease = Ease.SMOOTH) -> Motion:
	return _wave(Kind.SWING, new_axis, new_amplitude, new_period, new_phase, new_ease)


## Translation along `axis`, between -amplitude and +amplitude units from the pivot.
static func slide(new_axis: Vector3, new_amplitude: float, new_period: float, new_phase: float = 0.0,
		new_ease: Ease = Ease.SMOOTH) -> Motion:
	return _wave(Kind.SLIDE, new_axis, new_amplitude, new_period, new_phase, new_ease)


## The part's transform at `time` seconds, its node resting at `rest` (the pivot). Allocates
## nothing.
func transform_at(time: float, rest: Vector3) -> Transform3D:
	match kind:
		Kind.SPIN, Kind.SWING:
			return Transform3D(Basis(axis, angle_at(time)), rest)
		_:
			return Transform3D(Basis.IDENTITY, rest + axis * amplitude * wave(time))


## SPIN and SWING: the part's angle about `axis` at `time`, in radians; 0 for a slide.
func angle_at(time: float) -> float:
	match kind:
		Kind.SPIN:
			return fmod(rate * time, TAU)
		Kind.SWING:
			return deg_to_rad(amplitude) * wave(time)
	return 0.0


## The part's motion about `pivot` as the shaders read it per vertex (Surf.MOVE,
## effects.gdshaderinc's effect_move): CUSTOM0, the pivot and a code, (kind * 4 + easing) * 2 plus
## the phase (0 to 1, exclusive); CUSTOM3 (channel3) the axis times the magnitude, and the period.
func channel0(pivot: Vector3) -> Vector4:
	return Vector4(pivot.x, pivot.y, pivot.z, (kind * 4 + easing) * 2.0 + fposmod(phase, 1.0))


## CUSTOM3: the axis times the rate (SPIN, radians a second), the amplitude in radians (SWING) or
## in units (SLIDE); and the period (SWING and SLIDE, seconds).
func channel3() -> Vector4:
	var magnitude := rate
	if kind == Kind.SWING:
		magnitude = deg_to_rad(amplitude)
	elif kind == Kind.SLIDE:
		magnitude = amplitude
	var along := axis * magnitude
	return Vector4(along.x, along.y, along.z, period)


## The Motion two vertex channels carry (channel0, channel3), its pivot left out: for a tool that
## reads a mesh back (the clash check). A negative rate or amplitude comes back as a positive one
## about the opposite axis, the same motion.
static func from_channels(c0: Vector4, c3: Vector4) -> Motion:
	var code := floori(c0.w * 0.5)
	var motion := Motion.new()
	motion.kind = (code / 4) as Kind
	motion.easing = (code % 4) as Ease
	motion.phase = c0.w - code * 2.0
	var along := Vector3(c3.x, c3.y, c3.z)
	var magnitude := along.length()
	motion.axis = along / magnitude if magnitude > 0.0 else Vector3.UP
	match motion.kind:
		Kind.SPIN:
			motion.rate = magnitude
		Kind.SWING:
			motion.amplitude = rad_to_deg(magnitude)
		_:
			motion.amplitude = magnitude
	motion.period = c3.w
	return motion


## SWING and SLIDE: where in its swing the part is at `time`, from -1 to 1.
func wave(time: float) -> float:
	var u := fposmod(time / period + phase, 1.0)
	match easing:
		Ease.LINEAR:
			return 1.0 - 4.0 * absf(u - 0.5)
		Ease.SMOOTH:
			return sin(TAU * u)
		Ease.HAMMER:
			if u < 0.7:
				return -1.0 + 2.0 * smoothstep(0.0, 0.7, u)
			if u < 0.8:
				var fall := (u - 0.7) / 0.1
				return 1.0 - 2.0 * fall * fall
			return -1.0
		_:
			return recoil(u)


## The RECOIL wave at the cycle's share `u` (0 to 1), from -1 to 1: a fast rise over 10 %, a slow
## fall over 70 %, a hold at -1 for 20 %. BuildingView.fired() kicks an aiming part on it once.
static func recoil(u: float) -> float:
	if u < 0.1:
		var kick := u / 0.1
		return -1.0 + 2.0 * (1.0 - (1.0 - kick) * (1.0 - kick))
	if u < 0.8:
		return 1.0 - 2.0 * smoothstep(0.1, 0.8, u)
	return -1.0


static func _wave(new_kind: Kind, new_axis: Vector3, new_amplitude: float, new_period: float,
		new_phase: float, new_ease: Ease) -> Motion:
	var motion := Motion.new()
	motion.kind = new_kind
	motion.axis = new_axis.normalized()
	motion.amplitude = new_amplitude
	motion.period = new_period
	motion.phase = new_phase
	motion.easing = new_ease
	return motion
