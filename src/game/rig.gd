class_name Rig
extends RefCounted
## The part rig (docs/reference/art-style.md, **Rig**): the channels a model's parts move with in
## the vertex shader, and their angles, mirrored here for the CPU, so a view can pose a point the
## way the shaders pose the part it is on (a muzzle socket on a rigged arm, posed()).
##
## A rigged part carries two joints per vertex (LowPolyMesh.rig and rig2): its own (pivot,
## channel) in CUSTOM1 and the one it hangs from in CUSTOM2, both in the model's space as built.
## The shaders move a vertex by its own joint first, then by the parent's, so a shin turns about
## the knee and then, with the thigh, about the hip. Each channel takes its amount from the battle
## instance's state (INSTANCE_CUSTOM, effects.gdshaderinc): x the gait's phase in steps (two a
## cycle) while y >= 0, or on a hovering model (which never hops) BANK_BASE plus its bank in
## radians, so a level flight is told from the zero state of a model drawn outside a battle; while
## y < 0, x is the fire phase f plus 2 for an odd shot (the parity p, so a twin weapon's two sides
## take turns): f is the seconds since the last shot, up to STRIKE_SECONDS (its strike: a kick, a
## punch, in seconds, so a gun recoils the same however fast it fires), then STRIKE_SECONDS plus
## WIND_SHARE times the wind-up (0 to 1 over the WIND_SECONDS before its next shot is due, so a
## strike can be anticipated: BattleUnits); y the gait's share while >= 0, minus the aim's share
## while < 0; w the death's fade, whose first DIE_SPAN poses the model dying (die = smoothstep(0,
## DIE_SPAN, w), 0 to 1, and live = 1 - die): the figures' hips and knees fold and their arms fling
## up, the aim, the arms' swing and the punch fading out under it; a walker's legs fold to a kneel;
## a flame goes out. Any instance outside a battle's MultiMeshes reads zeros: every channel at rest,
## the model as built.
##
## The channel table. Each row is the same in effects.gdshaderinc (rig_amount and its callers);
## change both together. walk = max(y, 0), s = sin(PI x), aim = max(-y, 0), p = 1 for x >= 2
## else 0, f = x - 2 p, shot = min(f, STRIKE_SECONDS) (seconds since the shot), wind = clamp((f -
## STRIKE_SECONDS) / WIND_SHARE, 0, 1), kick(span) = aim (1 - smoothstep(0, span, shot)), strike =
## smoothstep(0, PUNCH_OUT, shot), punch = aim strike (1 - smoothstep(PUNCH_HOLD, PUNCH_BACK, shot)) on
## the side whose turn it is (left on p 0, right on p 1), cock = aim (1 - strike) on that side (it starts
## cocked) and aim wind on the other (it winds up for the next blow),
## flying = 1 when BANK_BASE - 1 <= x < HEAVY_FROM and y >= 0 (a hovering model in battle) else 0,
## a walker's x being its phase plus HEAVY_BASE (the shaders' gait does not hop it), and
## battle = 1 when y < 0 or flying, else 0.
## Most channels turn about an axis through the pivot; SLIDE moves by the stamp's vector and
## THRUST scales about the pivot.
##
##   id  channel        kind   angle or amount
##   1   HIP_L          X      -HIP_SWING walk s - BRACE_HIP_L aim - DIE_HIP_L die: the left thigh
##                             forward while s > 0, and as it aims (a shooter's stagger)
##   2   HIP_R          X      +HIP_SWING walk s - DIE_HIP_R die
##   3   KNEE_L         X      KNEE_BEND walk max(-s, 0) + BRACE_KNEE aim + DIE_KNEE die: the left knee
##                             bends while its leg is behind, and as it aims
##   4   KNEE_R         X      KNEE_BEND walk max(s, 0) + DIE_KNEE die
##   5   AIM            X      -(AIM_RAISE aim + RECOIL_KICK kick(KICK_AIM) - SETTLE aim wind) live -
##                             DIE_AIM die: the arms and the gun raised to aim, settling as a shot
##                             comes, kicked up by each, flung up dying
##   6   SHOULDER_L     X      (ARM_SWING walk s (the arm's counter-swing) - PUNCH_SWING punch(left)
##                             + COCK_SWING cock(left)) live - DIE_SHOULDER_L die
##   7   SHOULDER_R     X      (-ARM_SWING walk s - PUNCH_SWING punch(right) + COCK_SWING cock(right))
##                             live - DIE_SHOULDER_R die
##   8   ELBOW_L        X      (-ELBOW_BEND walk max(-s, 0) + PUNCH_REACH punch(left) - COCK_BEND
##                             cock(left)) live + DIE_ELBOW die: bent further as the arm swings forward,
##                             straightened by a punch, bent further cocked
##   9   ELBOW_R        X      (-ELBOW_BEND walk max(s, 0) + PUNCH_REACH punch(right) - COCK_BEND
##                             cock(right)) live + DIE_ELBOW die
##   10  WHEEL          X      PI x while y >= 0, else 0: a turn every cycle, so the phase's wrap at 2
##                             never jumps; still while it aims (BattleUnits rolls it to a stop at a
##                             whole step first, where a wheel is turned as at 0)
##   12  BANK           Z      (x - BANK_BASE) flying (a hovering model's roll into a turn)
##   13  SLIDE          move   the stamp's vector times kick(KICK_SLIDE) - PREROLL aim wind: a barrel's
##                             recoil, eased forward into battery as a shot comes
##   14  BAY_L          Z      BAY_OPEN smoothstep(0, 1, aim): a bay door hinged on its left edge
##   15  BAY_R          Z      -BAY_OPEN smoothstep(0, 1, aim)
##   16  SLIDE_L        move   the stamp's vector times kick(KICK_PAIR) - PREROLL aim wind on p 0: the
##                             left gun of a pair
##   17  SLIDE_R        move   the stamp's vector times kick(KICK_PAIR) - PREROLL aim wind on p 1
##   18  HIP_HEAVY_L    X      -HEAVY_HIP walk heavy_step(x) - DIE_HEAVY_HIP die: a walker's hips at half
##                             the swing, the planted leg going back at an even pace (heavy_step)
##   19  HIP_HEAVY_R    X      -HEAVY_HIP walk heavy_step(x + 1) - DIE_HEAVY_HIP die
##   20  KNEE_HEAVY_L   X      HEAVY_KNEE walk max(cos(PI x), 0) + DIE_HEAVY_KNEE die: a walker's knee
##                             bends as its leg swings forward, most as it passes under the hip
##   21  KNEE_HEAVY_R   X      HEAVY_KNEE walk max(-cos(PI x), 0) + DIE_HEAVY_KNEE die
##   22  THRUST         scale  (1 + THRUST_FLUTTER battle sin(TAU (THRUST_RATE anim_time + 0.37 pivot.x))
##                             - THRUST_IDLE aim) live: a flame flickering in battle (still outside one,
##                             as every row is at a zero state), shorter while it hovers to fire, out
##                             as it dies
##   23  PORT           X      PORT_DROP aim live + DIE_PORT die: a gun carried at port arms, about its
##                             grip under the aim group, brought down level to aim, along the body dying
##
## A vertex carrying Surf.MARCH (a building's figure, LowPolyMesh.flags) reads the state
## (2 fract(MARCH_RATE anim_time), 1) in place of a zero one: it walks on the clock, the same as the
## shaders' march (effect_rig). Any other state it reads as it is. Nothing poses a point on a
## marching part on the CPU, so angle() and posed() take the state as given.
##
## Reserved: 11 YAW (Y). A model that needs a channel at another amplitude gets a variant row of
## its own with its own id and constant, never per-instance data: the instance's state is the same
## four numbers for every model.

const HIP_L := 1
const HIP_R := 2
const KNEE_L := 3
const KNEE_R := 4
const AIM := 5
const SHOULDER_L := 6
const SHOULDER_R := 7
const ELBOW_L := 8
const ELBOW_R := 9
const WHEEL := 10
const BANK := 12
const SLIDE := 13
const BAY_L := 14
const BAY_R := 15
const SLIDE_L := 16
const SLIDE_R := 17
const HIP_HEAVY_L := 18
const HIP_HEAVY_R := 19
const KNEE_HEAVY_L := 20
const KNEE_HEAVY_R := 21
const THRUST := 22
const PORT := 23

## The channels that read the aim's share or the fire phase: a model with any of them aims while
## it attacks (BattleUnits).
const AIMING: Array[int] = [AIM, SHOULDER_L, SHOULDER_R, ELBOW_L, ELBOW_R, SLIDE, BAY_L, BAY_R, SLIDE_L,
	SLIDE_R, THRUST, PORT]

## Radians, as effects.gdshaderinc has them: the hips' swing either way (44 degrees), the knee's
## bend (70), the aim's raise (30, the arms brought up to aim) and a shot's kick (24); an arm's
## counter-swing (35) and its elbow's bend (30); a punch's swing forward at the shoulder (50) and
## its reach at the elbow (80); a bay door's opening (80); a walker's hips (22) and knees (40).
const HIP_SWING := 0.7679
const KNEE_BEND := 1.2217
const AIM_RAISE := 0.5236
const RECOIL_KICK := 0.4189
const ARM_SWING := 0.6109
const ELBOW_BEND := 0.5236
const PUNCH_SWING := 0.8727
const PUNCH_REACH := 1.3963
const BAY_OPEN := 1.3963
const HEAVY_HIP := 0.384
const HEAVY_KNEE := 0.6981
## The fire phase: how long a shot's strike runs (seconds), the share of the phase after it the
## wind-up takes, and how long before the next shot is due the wind-up starts (BattleUnits). The
## seconds a shot's kick takes to ease back: the aim group's (a rifle), a barrel's, a pair's; and a
## punch's to go out and back.
const STRIKE_SECONDS := 0.5
const WIND_SHARE := 0.49
const WIND_SECONDS := 0.25
const KICK_AIM := 0.12
const KICK_SLIDE := 0.35
const KICK_PAIR := 0.3
## The wind-up's pre-roll before a shot: a barrel eases forward this share of its kick, an aimed
## group settles this much (radians, down).
const PREROLL := 0.15
const SETTLE := 0.05
## A gun carried at port arms (PORT, about its grip, under the aim group) is brought down this far
## as it aims, so it ends level (the ranger's blaster: 61 degrees up as carried, plus AIM_RAISE);
## and a figure braces as it aims: its left thigh forward and its left knee bent, the right leg
## straight under it (one swung back would dig its toe into the ground).
const PORT_DROP := 1.582
## A carried gun's turn on its grip as its figure dies, so with the arms flung it ends along the
## fallen body, past its head, not propping it up.
const DIE_PORT := 1.8
const BRACE_HIP_L := 0.3
const BRACE_KNEE := 0.35
## A punch (seconds from its blow): out to its full reach by PUNCH_OUT, held to PUNCH_HOLD, back by
## PUNCH_BACK, fast out and slower back; the cock, the arm pulled back COCK_SWING at the shoulder and
## COCK_BEND more at the elbow.
const PUNCH_OUT := 0.06
const PUNCH_HOLD := 0.125
const PUNCH_BACK := 0.33
const COCK_SWING := 0.44
const COCK_BEND := 0.52
## THRUST: the flicker's reach and rate (a second), and how much shorter a flame is at full aim.
const THRUST_FLUTTER := 0.2
const THRUST_RATE := 9.0
const THRUST_IDLE := 0.35
## What a hovering model's x carries besides its bank (BattleUnits): a zero state is not a flight;
## what a walker's carries besides its gait's phase (effects.gdshaderinc's GAIT_HEAVY_BASE), and
## from where an x is a walker's.
const BANK_BASE := 4.0
const HEAVY_BASE := 8.0
const HEAVY_FROM := 6.0
## MARCH: walk cycles a second on the clock (two steps each).
const MARCH_RATE := 0.6
## The death's pose: its share of the fade, and radians at its end: the figures' hips (left, right;
## forward) and knees, the aim group's fling (up), each arm's fling at the shoulder and the elbows'
## straightening; a walker's hips (forward) and knees.
const DIE_SPAN := 0.4
const DIE_HIP_L := 0.5
const DIE_HIP_R := 0.85
const DIE_KNEE := 1.25
const DIE_AIM := 2.3
const DIE_SHOULDER_L := 2.4
const DIE_SHOULDER_R := 1.7
const DIE_ELBOW := 0.7
const DIE_HEAVY_HIP := 0.6
const DIE_HEAVY_KNEE := 1.1


## A rig stamp (LowPolyMesh.rig, rig2): `channel` about `pivot` in the model's space (for SLIDE,
## SLIDE_L and SLIDE_R, `pivot` is the recoil's vector).
static func part(channel: int, pivot: Vector3) -> Vector4:
	return Vector4(pivot.x, pivot.y, pivot.z, channel)


## How far `channel` moves for the instance state `state` (INSTANCE_CUSTOM): radians for a turning
## channel, the share of the vector for a slide, the scale for THRUST (whose pivot's x is `pivot_x`).
static func angle(channel: int, state: Color, pivot_x: float = 0.0) -> float:
	var walk := maxf(state.g, 0.0)
	var s := sin(PI * state.r)
	var aim := maxf(-state.g, 0.0)
	var odd := 1.0 if state.r >= 2.0 else 0.0
	var fire := state.r - 2.0 * odd
	var shot := minf(fire, STRIKE_SECONDS)
	var wind := clampf((fire - STRIKE_SECONDS) / WIND_SHARE, 0.0, 1.0)
	var strike := smoothstep(0.0, PUNCH_OUT, shot)
	var punch := aim * strike * (1.0 - smoothstep(PUNCH_HOLD, PUNCH_BACK, shot))
	var cock_left := aim * lerpf(1.0 - strike, wind, odd)
	var cock_right := aim * lerpf(wind, 1.0 - strike, odd)
	var flying := 1.0 if state.g >= 0.0 and state.r >= BANK_BASE - 1.0 and state.r < HEAVY_FROM else 0.0
	var battle := 1.0 if state.g < 0.0 else flying
	var die := smoothstep(0.0, DIE_SPAN, state.a)
	var live := 1.0 - die
	match channel:
		HIP_L:
			return -HIP_SWING * walk * s - BRACE_HIP_L * aim - DIE_HIP_L * die
		HIP_R:
			return HIP_SWING * walk * s - DIE_HIP_R * die
		KNEE_L:
			return KNEE_BEND * walk * maxf(-s, 0.0) + BRACE_KNEE * aim + DIE_KNEE * die
		KNEE_R:
			return KNEE_BEND * walk * maxf(s, 0.0) + DIE_KNEE * die
		AIM:
			return -(AIM_RAISE * aim + RECOIL_KICK * _kick(aim, shot, KICK_AIM) - SETTLE * aim * wind) * live - DIE_AIM * die
		SHOULDER_L:
			return (ARM_SWING * walk * s - PUNCH_SWING * punch * (1.0 - odd) + COCK_SWING * cock_left) * live \
				- DIE_SHOULDER_L * die
		SHOULDER_R:
			return (-ARM_SWING * walk * s - PUNCH_SWING * punch * odd + COCK_SWING * cock_right) * live \
				- DIE_SHOULDER_R * die
		ELBOW_L:
			return (-ELBOW_BEND * walk * maxf(-s, 0.0) + PUNCH_REACH * punch * (1.0 - odd) - COCK_BEND * cock_left) \
				* live + DIE_ELBOW * die
		ELBOW_R:
			return (-ELBOW_BEND * walk * maxf(s, 0.0) + PUNCH_REACH * punch * odd - COCK_BEND * cock_right) * live \
				+ DIE_ELBOW * die
		WHEEL:
			return PI * state.r if state.g >= 0.0 else 0.0
		BANK:
			return (state.r - BANK_BASE) * flying
		SLIDE:
			return _kick(aim, shot, KICK_SLIDE) - PREROLL * aim * wind
		BAY_L:
			return BAY_OPEN * smoothstep(0.0, 1.0, aim)
		BAY_R:
			return -BAY_OPEN * smoothstep(0.0, 1.0, aim)
		SLIDE_L:
			return (_kick(aim, shot, KICK_PAIR) - PREROLL * aim * wind) * (1.0 - odd)
		SLIDE_R:
			return (_kick(aim, shot, KICK_PAIR) - PREROLL * aim * wind) * odd
		HIP_HEAVY_L:
			return -HEAVY_HIP * walk * heavy_step(state.r) - DIE_HEAVY_HIP * die
		HIP_HEAVY_R:
			return -HEAVY_HIP * walk * heavy_step(state.r + 1.0) - DIE_HEAVY_HIP * die
		KNEE_HEAVY_L:
			return HEAVY_KNEE * walk * maxf(cos(PI * state.r), 0.0) + DIE_HEAVY_KNEE * die
		KNEE_HEAVY_R:
			return HEAVY_KNEE * walk * maxf(-cos(PI * state.r), 0.0) + DIE_HEAVY_KNEE * die
		PORT:
			return PORT_DROP * aim * live + DIE_PORT * die
		THRUST:
			return (1.0 + THRUST_FLUTTER * battle * sin(TAU * (THRUST_RATE * Motion.clock() + 0.37 * pivot_x))
				- THRUST_IDLE * aim) * live
	return 0.0


## A walker's left thigh's reach forward at the gait's phase `x` (1 forward, -1 back; the right's is at
## x + 1): planted from x 0.5 to 1.5, it goes back at an even pace, so the foot on the ground keeps
## its place as the body moves over it; then it swings forward on a curve that leaves and meets that
## pace, a little past either end.
static func heavy_step(x: float) -> float:
	var u := fposmod(x - 0.5, 2.0)
	if u < 1.0:
		return 1.0 - 2.0 * u
	var t := u - 1.0
	return -(((8.0 * t - 12.0) * t + 2.0) * t + 1.0)


## A shot's kick at `aim`'s share, `shot` seconds after it, easing back over `span` seconds.
static func _kick(aim: float, shot: float, span: float) -> float:
	return aim * (1.0 - smoothstep(0.0, span, shot))


## The axis a turning `channel` turns about, in the model's space.
static func axis(channel: int) -> Vector3:
	if channel == BANK or channel == BAY_L or channel == BAY_R:
		return Vector3.BACK
	return Vector3.RIGHT


## `point` (the model's space, as built) posed as the shaders pose a vertex rigged with `rig` and
## `rig2` for the instance state `state`.
static func posed(point: Vector3, rig: Vector4, rig2: Vector4, state: Color) -> Vector3:
	return _move(_move(point, rig, state, true), rig2, state, true)


## `direction` turned as posed() turns a point, its pivots left out.
static func posed_direction(direction: Vector3, rig: Vector4, rig2: Vector4, state: Color) -> Vector3:
	return _move(_move(direction, rig, state, false), rig2, state, false)


static func _move(v: Vector3, joint: Vector4, state: Color, point: bool) -> Vector3:
	var channel := roundi(joint.w)
	if channel == 0:
		return v
	var pivot := Vector3(joint.x, joint.y, joint.z)
	var a := angle(channel, state, joint.x)
	if channel == SLIDE or channel == SLIDE_L or channel == SLIDE_R:
		return v + pivot * a if point else v
	if channel == THRUST:
		return pivot + (v - pivot) * a if point else v
	if not point:
		pivot = Vector3.ZERO
	return pivot + Basis(axis(channel), a) * (v - pivot)
