extends RefCounted
## The air units' models (docs/reference/art-style.md, **Units**): the skimmer, an autonomous hover
## drone, and the gunship and the bomber, each flown by a colonist seated behind a glass windscreen
## (UnitModels.pilot, UnitModels.canopy). Every one flies at its height over its origin and bobs,
## every part of it, its pilot and the gunship's rotors included, on the one phase (LowPolyMesh.flags
## set to Surf.BOB for the build), so nothing comes apart as it bobs, and banks into its turns, every
## part on Rig.BANK about its middle (the bomber's bay doors hang from it). Every rotor, wing, engine
## and canopy is a function of its own taking its pivot's transform. Each gun's muzzle is a socket,
## `muzzle` the left one and `muzzle_2` the right; the bomber's bomb bay is `bay`; the exhausts are
## `exhaust` and `exhaust_2`: the bomber's engines' tails, the gunship's nacelles' backs and the
## skimmer's under-ring's rear. The tier repaints the hull, the panels, the trim and the glows
## (UnitModels.hull, panel, trim, glow).

## How high each flies: its lowest point over the ground, at rest.
const SKIMMER_HOVER := 0.62
const GUNSHIP_HOVER := 1.24
const BOMBER_HOVER := 1.6

## The pilots' scale in the gunship and the bomber, a step over the old 0.4 and 0.44 so a helmet
## reads at camera size 10.
const GUNSHIP_PILOT := 0.46
const BOMBER_PILOT := 0.48

## The gunship's rotors: radians a second, counter-rotating, the blades' reach and the glow
## ring's width at their tips.
const ROTOR_RATE := 9.0
const ROTOR_RADIUS := 0.32
const ROTOR_RING := 0.08

static var ORANGE := Parts.surf("orange")
static var ORANGE_ROUND := Figures.ARMY_PLATE
## The rotor blades: dark hull, too thin for an outline.
static var BLADE := Surf.make(MaterialKit.Layer.HULL, MaterialKit.HULL_DARK, 1.0, Surf.LIT, false, false)


# --- The skimmer ----------------------------------------------------------------------

## The skimmer's lens: its radius to the rim's outside, and the radius of the trim ring round its
## crown.
const SKIMMER_RADIUS := 0.35
const SKIMMER_DECK := 0.21

## The skimmer: a hover drone that hunts defences, a lens-shaped saucer, its underside the tier's
## hull and its top veined (UnitModels.veined), a rim of the tier's trim and a second trim ring round
## its crown, the crown inside it army orange at every tier, four glow slots round a glass sensor
## dome whose eye is its weapon: a fat lens barrel standing out of the dome's front, a collar of the
## tier's trim round its mouth and the glowing pupil its bore, the `eye` socket, where its beam
## leaves; a tall orange heading fin behind and a glowing ring under it, whose rear holds its
## `exhaust` (right) and `exhaust_2` (left) sockets; hovering and bobbing.
static func build_skimmer(p: Parts) -> void:
	var m := p.body
	m.flags = Surf.BOB
	m.rig = Rig.part(Rig.BANK, Vector3(0, SKIMMER_HOVER + 0.13, 0))
	_saucer(m, UnitModels.pivot(Vector3(0, SKIMMER_HOVER + 0.05, 0)), p.tier)
	m.rig = Vector4.ZERO
	m.flags = 0


## The saucer on the pivot `xf` (the lens's underside), facing its +Z.
static func _saucer(m: LowPolyMesh, xf: Transform3D, tier: int) -> void:
	const R := SKIMMER_RADIUS - 0.005
	var rot := UnitModels.euler(xf)
	m.lathe(PackedVector2Array([
		Vector2(0, 0), Vector2(0.18, 0.016), Vector2(0.29, 0.05), Vector2(R, 0.085),
	]), 24, xf.origin, UnitModels.hull(tier, true), rot)
	m.lathe(PackedVector2Array([
		Vector2(R, 0.085), Vector2(0.3, 0.12), Vector2(SKIMMER_DECK, 0.15),
	]), 24, xf.origin, UnitModels.veined(tier, true), rot)
	m.lathe(PackedVector2Array([
		Vector2(SKIMMER_DECK, 0.15), Vector2(0.12, 0.165), Vector2(0, 0.168),
	]), 24, xf.origin, ORANGE_ROUND, rot)
	m.lathe(PackedVector2Array([Vector2(SKIMMER_RADIUS, 0.068), Vector2(SKIMMER_RADIUS, 0.102)]), 24, xf.origin,
		UnitModels.trim(tier, true), rot)
	m.ring(SKIMMER_DECK - 0.012, SKIMMER_DECK + 0.02, 0.022, 24, xf * Vector3(0, 0.138, 0), UnitModels.trim(tier, true), rot)
	for k: int in 4:
		var degrees := 45.0 + 90.0 * k
		m.box(Vector3(0.1, 0.03, 0.03), xf * Parts.around(0.27, degrees, 0.118), UnitModels.glow(tier, Surf.PULSE, false),
			UnitModels.euler(xf, Vector3(0, -degrees - 90.0, 0)))
	Parts.torus(m, 0.24, 0.03, 20, 4, xf * Vector3(0, -0.05, 0), UnitModels.glow(tier, Surf.PULSE), rot)
	for side: float in [1.0, -1.0]:
		m.socket("exhaust" if side > 0.0 else "exhaust_2", xf * Vector3(side * 0.12, -0.05, -0.208),
			xf.basis * Vector3(0, -1, -1))
	m.box_chamfered(Vector3(0.045, 0.2, 0.26), 0.015, xf * Vector3(0, 0.1, -0.18), ORANGE, UnitModels.euler(xf, Vector3(-18, 0, 0)))
	_dome_eye(m, xf * UnitModels.pivot(Vector3(0, 0.162, -0.01)), tier)


## The sensor dome on the pivot `xf` (its foot), looking along its +Z: a glass dome and its eye, the
## weapon: a fat gunmetal lens barrel out of the dome's front past the crown's edge, a dark iris
## ring and a collar of the tier's trim round its mouth, and the pupil glowing in the tier's glow in
## the bore, the socket `eye` just in front of it.
static func _dome_eye(m: LowPolyMesh, xf: Transform3D, tier: int) -> void:
	m.dome(0.14, 0.1, 16, 3, xf.origin, Parts.GLASS, UnitModels.euler(xf))
	var bore := xf * Vector3(0, 0.05, 0.05)
	var mouth := xf * Vector3(0, 0.05, 0.24)
	var ahead := UnitModels.euler(xf, Vector3(90, 0, 0))
	Parts.pipe(m, bore, mouth, 0.07, Parts.GUNMETAL, 12, false)
	m.tube(0.05, 0.085, 0.05, 12, mouth - xf.basis.z * 0.045, UnitModels.trim(tier, true), ahead)
	m.disc(0.05, 12, mouth + xf.basis.z * 0.004, Figures.VISOR, ahead)
	m.disc(0.034, 10, mouth + xf.basis.z * 0.008, UnitModels.glow(tier, Surf.PULSE, false), ahead)
	m.socket("eye", mouth + xf.basis.z * 0.02, xf.basis.z)


# --- The gunship ----------------------------------------------------------------------

## The gunship: a rotor-pod aircraft. A tier-hull chamfered fuselage with a dark belly band and its
## deck plate across the whole roof (UnitModels.deck), army orange at every tier under the tier's
## strip, a nose with a colonist pilot sunk behind the glass windscreen, a twin chin gun, orange stub
## wings at every tier carrying a nacelle at each tip with a
## band of the tier's glow and a cap of the tier's trim, the two rotors spinning on them (parts of
## the body moving with LowPolyMesh.set_motion, which the shaders turn), and a tail boom (the hull, the
## trim from Obsidian) with orange fins; hovering and bobbing. The nacelles' backs are its `exhaust`
## (right) and `exhaust_2` (left) sockets.
static func build_gunship(p: Parts) -> void:
	var m := p.body
	var tier := p.tier
	var bottom := GUNSHIP_HOVER + 0.06
	m.flags = Surf.BOB
	m.rig = Rig.part(Rig.BANK, Vector3(0, bottom + 0.16, 0))
	m.box_chamfered(Vector3(0.38, 0.32, 0.72), 0.08, Vector3(0, bottom, -0.02), UnitModels.veined(tier))
	UnitModels.belt(m, Vector3(0.38, 0.32, 0.72), 0.08, Vector3(0, bottom, -0.02), tier)
	m.box_chamfered(Vector3(0.39, 0.08, 0.73), 0.02, Vector3(0, bottom - 0.002, -0.02), Parts.HULL_DARK)
	UnitModels.deck(m, Vector3(0.32, 0.016, 0.62), Vector3(0, bottom + 0.32, -0.04), tier, Vector3.ZERO, ORANGE)
	m.box_chamfered(Vector3(0.3, 0.24, 0.3), 0.07, Vector3(0, bottom, 0.4), UnitModels.hull(tier))
	var boom := UnitModels.trim(tier) if tier >= Parts.Tier.OBSIDIAN else UnitModels.hull(tier)
	Parts.beam(m, Vector3(0, bottom + 0.18, -0.34), Vector3(0, bottom + 0.22, -0.6), 0.12, boom, 0.035)
	m.box_chamfered(Vector3(0.04, 0.22, 0.16), 0.015, Vector3(0, bottom + 0.22, -0.54), ORANGE, Vector3(-12, 0, 0))
	m.box_chamfered(Vector3(0.36, 0.035, 0.12), 0.012, Vector3(0, bottom + 0.2, -0.54), ORANGE)
	m.box_chamfered(Vector3(0.86, 0.06, 0.2), 0.025, Vector3(0, bottom + 0.16, -0.02), ORANGE)
	var cockpit := UnitModels.pivot(Vector3(0, bottom + 0.24, 0.37))
	var seat := UnitModels.seat_under(bottom + 0.24 + UnitModels.canopy_top(0.16, 42.0), GUNSHIP_PILOT)
	UnitModels.pilot(m, Vector3(0, seat, 0.36), 0.0, GUNSHIP_PILOT)
	UnitModels.canopy(m, cockpit, 0.16, 0.018, 42.0, 25.0, 155.0, tier, 16, 1.8)
	UnitModels.headrest(m, cockpit, 0.11, 0.12, tier)
	_chin_gun(m, UnitModels.pivot(Vector3(0, bottom, 0.45)), tier)
	for side: float in [1.0, -1.0]:
		var hub := Vector3(side * 0.48, bottom + 0.06, -0.02)
		_nacelle(m, UnitModels.pivot(hub), tier, "exhaust" if side > 0.0 else "exhaust_2")
		var pivot := hub + Vector3(0, 0.34, 0)
		m.set_motion(pivot, Motion.spin(Vector3.UP, side * ROTOR_RATE))
		_rotor(m, UnitModels.pivot(pivot), tier)
		m.set_motion(Vector3.ZERO, null)
	m.rig = Vector4.ZERO
	m.flags = 0


## The chin gun on the pivot `xf` under the nose: a gunmetal ball turret and two fat barrels
## forward side by side, glowing at their muzzles, the left's the socket `muzzle`, the right's
## `muzzle_2`.
static func _chin_gun(m: LowPolyMesh, xf: Transform3D, tier: int) -> void:
	m.orb(0.075, 12, 4, xf.origin, Parts.GUNMETAL)
	for k: float in [-1.0, 1.0]:
		var muzzle := xf * Vector3(k * 0.044, -0.015, 0.29)
		Parts.pipe(m, xf * Vector3(k * 0.044, -0.015, 0.03), muzzle, 0.04, Parts.GUNMETAL, 10)
		m.disc(0.028, 8, muzzle + xf.basis * Vector3(0, 0, 0.002), UnitModels.glow(tier, Surf.PULSE, false),
			UnitModels.euler(xf, Vector3(90, 0, 0)))
		m.socket("muzzle" if k > 0.0 else "muzzle_2", muzzle, xf.basis.z)


## A nacelle standing on the pivot `xf` at a wing's tip, facing its +Z: a tier-hull capsule with a
## band of the tier's glow round it and a cap of the tier's trim, the rotor's hub on its top, the
## middle of its back the socket `exhaust`.
static func _nacelle(m: LowPolyMesh, xf: Transform3D, tier: int, exhaust: String) -> void:
	var rot := UnitModels.euler(xf)
	m.lathe(PackedVector2Array([
		Vector2(0.05, 0.0), Vector2(0.085, 0.05), Vector2(0.085, 0.24), Vector2(0.07, 0.29), Vector2(0, 0.29),
	]), 12, xf.origin, UnitModels.hull(tier, true), rot)
	m.lathe(PackedVector2Array([Vector2(0.088, 0.1), Vector2(0.088, 0.15)]), 12, xf.origin, UnitModels.glow(tier), rot)
	m.ring(0.04, 0.074, 0.03, 12, xf * Vector3(0, 0.275, 0), UnitModels.trim(tier, true), rot)
	m.socket(exhaust, xf * Vector3(0, 0.145, -0.085), xf.basis * Vector3(0, 0, -1))


## A rotor on the pivot `xf` on its nacelle's top: a gunmetal hub sunk in the nacelle under a cap
## of the tier's trim, three dark blades and a thin ring glowing in the tier's glow (PULSE) round
## their tips, so the body shows through the turning rotor.
static func _rotor(m: LowPolyMesh, xf: Transform3D, tier: int) -> void:
	Parts.drum(m, 0.045, 0.07, 0.02, 12, xf * Vector3(0, -0.05, 0), Parts.GUNMETAL, UnitModels.euler(xf))
	m.dome(0.04, 0.03, 10, 2, xf * Vector3(0, 0.018, 0), UnitModels.trim(tier, true), UnitModels.euler(xf))
	m.ring(ROTOR_RADIUS - ROTOR_RING, ROTOR_RADIUS, 0.012, 24, xf * Vector3(0, 0.004, 0), UnitModels.glow(tier, Surf.PULSE),
		UnitModels.euler(xf))
	for k: int in 3:
		var degrees := 120.0 * k
		m.box(Vector3(ROTOR_RADIUS - 0.04, 0.012, 0.065), xf * Parts.around(ROTOR_RADIUS * 0.5 + 0.01, degrees, 0.008), BLADE,
			UnitModels.euler(xf, Vector3(0, -degrees, 0)))


# --- The bomber ---------------------------------------------------------------------

## The bomber's fuselage: its radius and the height of its axis over its lowest point.
const BOMBER_BODY := 0.19

## Its bombs' surfaces: an army-orange body, the colour its dropped bomb falls in (Weapons), and a
## hazard-yellow nose band, both on the flat layer (a bomb is under 0.12 across, where a layer's
## seams would cross it).
static var BOMB := Surf.make(MaterialKit.Layer.FLAT, MaterialKit.ARMY, 1.0, Surf.LIT, true)
static var BOMB_BAND := Surf.make(MaterialKit.Layer.FLAT, MaterialKit.HAZARD, 1.0, Surf.LIT, true)

## The bomber: a heavy flying wing in two masses at two heights. A deep round fuselage of the
## tier's hull, twice the old slab's depth, with an orange nose cone; above it a thin shoulder wing
## swept back 30 degrees each side (`veined`), its outer third orange and its leading edge dark at
## Base, the tier's trim above; two round engine nacelles sitting proud on the wing roots, dark
## intakes in rings of the tier's trim facing forward and big glowing tail discs facing back, so it
## shows two bright circles from behind; two fat bombs along each wing's top, where the camera
## sees them, each orange with a hazard-yellow nose band and fins; an orange tail fin; the
## pilot sunk behind a small windscreen; under the belly the bay, its two doors of the tier's hull
## closed flat, which swing down to hang open as it aims (Rig.BAY_L, BAY_R), the `bay` socket
## between them; hovering and bobbing.
static func build_bomber(p: Parts) -> void:
	var m := p.body
	var tier := p.tier
	var axis := BOMBER_HOVER + BOMBER_BODY
	m.flags = Surf.BOB
	var body := Rig.part(Rig.BANK, Vector3(0, axis, 0))
	m.rig = body
	_fuselage(m, UnitModels.pivot(Vector3(0, axis, -0.5), Vector3(90, 0, 0)), tier)
	var wing := axis + 0.12
	for side: float in [1.0, -1.0]:
		var root := UnitModels.pivot(Vector3(side * 0.1, wing, 0.08), Vector3(0, side * 30.0, 0))
		_wing(m, root, side, tier)
		_engine(m, UnitModels.pivot(Vector3(side * 0.3, wing + 0.1, 0.18), Vector3(-90, 0, 0)), tier,
			"exhaust" if side > 0.0 else "exhaust_2")
		for out: float in [0.36, 0.5]:
			_bomb(m, root * Vector3(side * out, 0.0225, 0.02))
	m.box_chamfered(Vector3(0.045, 0.24, 0.24), 0.015, Vector3(0, axis + 0.12, -0.36), ORANGE, Vector3(-16, 0, 0))
	_bomb_bay(m, UnitModels.pivot(Vector3(0, axis - BOMBER_BODY, -0.08)), body, tier)
	var top := axis + BOMBER_BODY * 0.8
	var cockpit := UnitModels.pivot(Vector3(0, top, 0.24))
	var seat := UnitModels.seat_under(top + UnitModels.canopy_top(0.15, 42.0), BOMBER_PILOT)
	UnitModels.pilot(m, Vector3(0, seat, 0.23), 0.0, BOMBER_PILOT)
	UnitModels.canopy(m, cockpit, 0.15, 0.016, 42.0, 25.0, 155.0, tier, 16, 1.8)
	UnitModels.headrest(m, cockpit, 0.1, 0.11, tier)
	m.rig = Vector4.ZERO
	m.flags = 0


## The fuselage along the pivot `xf`'s +Y from its tail (the pivot turned so +Y is the bomber's
## +Z): a round body BOMBER_BODY in radius, of the tier's hull, tapering to the tail, and an orange
## nose cone at every tier.
static func _fuselage(m: LowPolyMesh, xf: Transform3D, tier: int) -> void:
	var rot := UnitModels.euler(xf)
	const R := BOMBER_BODY
	m.lathe(PackedVector2Array([
		Vector2(0, 0), Vector2(R * 0.45, 0.02), Vector2(R * 0.85, 0.2), Vector2(R, 0.42), Vector2(R, 0.72),
	]), 14, xf.origin, UnitModels.hull(tier, true), rot)
	m.lathe(PackedVector2Array([
		Vector2(R, 0.72), Vector2(R * 0.86, 0.86), Vector2(R * 0.5, 0.95), Vector2(0, 0.98),
	]), 14, xf.origin, ORANGE_ROUND, rot)


## A wing from the root pivot `xf` out along its X to side `side` (the pivot swept back): a thin
## panel (`veined`), its outer third orange at every tier, a leading edge dark at Base and the
## tier's trim above, so the wing reads apart from the cream body.
static func _wing(m: LowPolyMesh, xf: Transform3D, side: float, tier: int) -> void:
	var rot := UnitModels.euler(xf)
	m.box_chamfered(Vector3(0.5, 0.045, 0.34), 0.015, xf * Vector3(side * 0.25, 0, 0), UnitModels.veined(tier), rot)
	m.box_chamfered(Vector3(0.28, 0.05, 0.3), 0.015, xf * Vector3(side * 0.63, 0, -0.02), ORANGE, rot)
	var edge := Parts.HULL_DARK if tier == Parts.Tier.BASE else UnitModels.trim(tier)
	m.box_chamfered(Vector3(0.76, 0.05, 0.06), 0.015, xf * Vector3(side * 0.38, 0.003, 0.17), edge, rot)


## An engine on the pivot `xf`, its thrust along the pivot's +Y (backwards), on the wing's root: a
## round nacelle of the tier's hull with a dark intake in a ring of the tier's trim facing forward
## and a big glowing tail disc with a short flame cone facing back, its centre the socket `exhaust`.
static func _engine(m: LowPolyMesh, xf: Transform3D, tier: int, exhaust: String) -> void:
	var rot := UnitModels.euler(xf)
	m.lathe(PackedVector2Array([
		Vector2(0.075, 0.0), Vector2(0.1, 0.06), Vector2(0.1, 0.34), Vector2(0.088, 0.4),
	]), 14, xf.origin, UnitModels.hull(tier, true), rot)
	m.tube(0.066, 0.104, 0.05, 14, xf * Vector3(0, -0.02, 0), UnitModels.trim(tier, true), rot)
	m.disc(0.07, 14, xf * Vector3(0, 0.004, 0), Parts.HULL_DARK, UnitModels.euler(xf, Vector3(180, 0, 0)))
	var glow := UnitModels.glow(tier, Surf.PULSE)
	m.disc(0.088, 14, xf * Vector3(0, 0.401, 0), glow, rot)
	m.cone(0.06, 0.12, 10, xf * Vector3(0, 0.401, 0), UnitModels.glow(tier, Surf.PULSE, false), rot)
	m.socket(exhaust, xf * Vector3(0, 0.401, 0), xf.basis.y)


## The bomb bay on the pivot `xf` (the middle of the belly's underside): the socket `bay` under it,
## and two doors of the tier's hull closed flat under the belly, hinged at their outer edges, which
## swing down to hang open as the bomber aims (Rig.BAY_L, BAY_R, hanging from the `body` joint).
static func _bomb_bay(m: LowPolyMesh, xf: Transform3D, body: Vector4, tier: int) -> void:
	m.socket("bay", xf * Vector3(0, -0.05, 0), xf.basis * Vector3.DOWN)
	for side: float in [1.0, -1.0]:
		var hinge := xf * Vector3(side * 0.1, -0.01, 0)
		m.rig = Rig.part(Rig.BAY_L if side > 0.0 else Rig.BAY_R, hinge)
		m.rig2 = body
		m.box_chamfered(Vector3(0.1, 0.024, 0.34), 0.008, hinge + xf.basis * Vector3(-side * 0.05, -0.012, 0),
			UnitModels.hull(tier), UnitModels.euler(xf))
	m.rig = body
	m.rig2 = Vector4.ZERO


## A fat bomb lying on the wing at `rest` (the middle of its underside), nose forward (+Z), sunk a
## little into the wing: an orange body, a hazard-yellow band behind its nose and two crossed fins at
## its tail.
static func _bomb(m: LowPolyMesh, rest: Vector3) -> void:
	const R := 0.05
	var tail := rest + Vector3(0, R * 0.9, -0.13)
	m.lathe(PackedVector2Array([
		Vector2(R * 0.4, 0), Vector2(R, 0.07), Vector2(R, 0.17),
	]), 8, tail, BOMB, Vector3(90, 0, 0))
	m.lathe(PackedVector2Array([Vector2(R, 0.17), Vector2(R * 0.9, 0.21)]), 8, tail, BOMB_BAND, Vector3(90, 0, 0))
	m.lathe(PackedVector2Array([Vector2(R * 0.9, 0.21), Vector2(R * 0.5, 0.245), Vector2(0, 0.255)]), 8, tail, BOMB,
		Vector3(90, 0, 0))
	m.box(Vector3(0.15, 0.012, 0.06), tail + Vector3(0, 0, 0.03), BOMB)
	m.box(Vector3(0.012, 0.15, 0.06), tail + Vector3(0, 0, 0.03), BOMB)
