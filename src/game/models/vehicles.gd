extends RefCounted
## The ground machines' models (docs/reference/art-style.md, **Units**): the dune runner, the siege
## walker, the hover tank and the titan, each crewed by colonists seated at the controls
## (UnitModels.pilot, the figures' thin ink) in an open seat or behind a windscreen
## (UnitModels.canopy), the machine on the full ink line. Every wheel, leg, gun arm, turret and
## canopy is a function of its own taking its pivot's transform, and what moves in battle is
## rigged (Rig, LowPolyMesh.rig): the runner's wheels roll, the walkers' legs step and their guns
## recoil in turn, the hover tank banks and its barrel recoils. Each gun's muzzle is a socket:
## `muzzle` the left (or only) one, `muzzle_2` the right. The tier repaints the hull, the panels,
## the trim and the glows (UnitModels.hull, panel, trim, glow).

## The army-orange plates: flat and smooth.
static var ORANGE := Parts.surf("orange")
static var ORANGE_ROUND := Figures.ARMY_PLATE
## The army orange on the flat layer, for the small plates (under 0.4 across): the plate layer's
## seams fall on a part's middle at any repeat, since a part's UVs start from its centre. The
## titan's leg plates take the plate layer at two repeats a unit, so their seams read as panels.
static var ORANGE_FINE := Surf.make(MaterialKit.Layer.FLAT, MaterialKit.ARMY)
static var ORANGE_LEG := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.ARMY, 2.0)
## The dune runner's tyres: dark hull, smooth, so they read as rubber.
static var TYRE := Parts.HULL_DARK_ROUND
## The dune runner's headlamps: a warm white glow, unlit, at every tier, so they read as lamps and
## not as more muzzles.
static var HEADLAMP := Surf.make(MaterialKit.Layer.GLOW, Color("fff1c4"), 1.0, Surf.UNLIT, true)


# --- The dune runner -------------------------------------------------------------------

## The dune runner's wheels' radius (BattleUnits steps it at half their circumference), and how
## far its twin gun's barrels kick back on a shot (Rig.SLIDE).
const RUNNER_WHEEL := 0.15
const RUNNER_RECOIL := 0.12

## The dune runner: an open four-wheel buggy, a tier-hull chamfered hull on four big dark tyres with
## broad hub caps, its deck plates (UnitModels.deck) where the camera sees them: a long fender along
## each side over the wheels, beside the seat, and a rear deck round the engine block. An orange
## bonnet and roll cage, an engine block of the tier's panels with two glowing exhausts behind, a
## colonist driver at the wheel behind the dash, a pintle twin gun on the cage, and two warm white
## headlamps on the bumper. The wheels roll on Rig.WHEEL; the gun's barrels recoil (Rig.SLIDE).
static func build_dune_runner(p: Parts) -> void:
	var m := p.body
	var tier := p.tier
	m.box_chamfered(Vector3(0.4, 0.15, 0.78), 0.05, Vector3(0, 0.1, 0), UnitModels.hull(tier))
	for side: float in [1.0, -1.0]:
		UnitModels.deck(m, Vector3(0.13, 0.018, 0.84), Vector3(side * 0.24, 0.305, 0.0), tier)
	UnitModels.deck(m, Vector3(0.3, 0.012, 0.18), Vector3(0, 0.25, -0.29), tier)
	m.box_chamfered(Vector3(0.34, 0.07, 0.2), 0.03, Vector3(0, 0.255, 0.27), ORANGE_FINE)
	m.box_chamfered(Vector3(0.32, 0.06, 0.06), 0.025, Vector3(0, 0.12, 0.41), UnitModels.trim(tier))
	for side: float in [1.0, -1.0]:
		m.orb(0.035, 8, 3, Vector3(side * 0.11, 0.13, 0.445), HEADLAMP)
	_engine_block(m, UnitModels.pivot(Vector3(0, 0.255, -0.3)), tier)
	for z: float in [0.27, -0.27]:
		for side: float in [1.0, -1.0]:
			m.rig = Rig.part(Rig.WHEEL, Vector3(side * 0.245, RUNNER_WHEEL, z))
			_wheel(m, UnitModels.pivot(Vector3(side * 0.245, RUNNER_WHEEL, z), Vector3(0, 0, -side * 90.0)), RUNNER_WHEEL, 0.11,
				tier)
			m.rig = Vector4.ZERO
	m.box(Vector3(0.22, 0.2, 0.05), Vector3(0, 0.255, -0.19), UnitModels.panel(tier))
	m.box_chamfered(Vector3(0.3, 0.1, 0.1), 0.03, Vector3(0, 0.255, 0.13), UnitModels.panel(tier))
	var driver := UnitModels.pilot(m, Vector3(0, 0.27, -0.05), 0.0, 0.6)
	_steering_wheel(m, (driver.wrists[0].origin + driver.wrists[1].origin) * 0.5 + Vector3(0, -0.01, 0.025))
	_roll_cage(m, tier)


## The engine block on the pivot `xf` (its foot on the hull, at the tail): a block of the tier's
## panels and two exhausts glowing in the tier's glow, facing back.
static func _engine_block(m: LowPolyMesh, xf: Transform3D, tier: int) -> void:
	m.box_chamfered(Vector3(0.2, 0.1, 0.13), 0.035, xf.origin, UnitModels.panel(tier), UnitModels.euler(xf))
	for side: float in [1.0, -1.0]:
		m.disc(0.03, 6, xf * Vector3(side * 0.055, 0.05, -0.067), UnitModels.glow(tier, Surf.PULSE, false),
			UnitModels.euler(xf, Vector3(-90, 0, 0)))


## A wheel on the hub pivot `xf`, its axle along the pivot's +Y (outwards): a chunky dark tyre of
## `radius` and `width`, rounded at its shoulders and open on its inner face, which the hull hides,
## a broad flat hub cap of the tier's trim on its outer face and an orange bar across the cap, so
## the wheel shows it turning.
static func _wheel(m: LowPolyMesh, xf: Transform3D, radius: float, width: float, tier: int) -> void:
	var half := width * 0.5
	m.lathe(PackedVector2Array([
		Vector2(radius * 0.9, -half), Vector2(radius, -half + width * 0.15),
		Vector2(radius, half - width * 0.15), Vector2(radius * 0.9, half), Vector2(radius * 0.45, half),
	]), 10, xf.origin, TYRE, UnitModels.euler(xf))
	m.dome(radius * 0.7, width * 0.14, 10, 2, xf * Vector3(0, half - 0.004, 0), UnitModels.trim(tier, true),
		UnitModels.euler(xf))
	m.box(Vector3(radius * 1.3, width * 0.16, radius * 0.26), xf * Vector3(0, half + width * 0.02, 0), ORANGE_FINE,
		UnitModels.euler(xf))


## The steering wheel at `centre`, between the driver's hands: a gunmetal hoop tilted towards it.
static func _steering_wheel(m: LowPolyMesh, centre: Vector3) -> void:
	Parts.torus(m, 0.045, 0.012, 8, 3, centre + Vector3(0, -0.01, 0), Parts.GUNMETAL, Vector3(-62, 0, 0))


## The roll cage: an orange hoop over the seat braced back to the tail and the pintle twin gun
## (_twin_gun) on its top bar.
static func _roll_cage(m: LowPolyMesh, tier: int) -> void:
	const R := 0.028
	var top := 0.68
	Parts.pipe_run(m, PackedVector3Array([
		Vector3(0.17, 0.25, -0.2), Vector3(0.15, top, -0.15), Vector3(-0.15, top, -0.15), Vector3(-0.17, 0.25, -0.2),
	]), R, ORANGE_ROUND, 8)
	for side: float in [1.0, -1.0]:
		Parts.pipe(m, Vector3(side * 0.15, top, -0.15), Vector3(side * 0.15, 0.3, -0.36), R, ORANGE_ROUND, 8, false)
	_twin_gun(m, UnitModels.pivot(Vector3(0, top + 0.02, -0.15)), tier)


## The pintle twin gun on the pivot `xf` (its receiver's foot on the cage's top bar), firing along
## the pivot's +Z, one gun mass: a gunmetal receiver, an ammo drum of the tier's trim on its left, a
## gun shield before it, cream at Base and the tier's trim above (the gun's light part, so it is not
## all dark), and both barrels in one long gunmetal shroud through it, their short ends and dark
## bores just past its mouth. The bores do not glow, so the pair never reads as two eyes or two
## lamps from the front; the muzzle flash shows the shot. The shroud and the barrels recoil
## RUNNER_RECOIL on each round (Rig.SLIDE), the muzzles' sockets with them.
static func _twin_gun(m: LowPolyMesh, xf: Transform3D, tier: int) -> void:
	var rot := UnitModels.euler(xf)
	m.box_chamfered(Vector3(0.11, 0.07, 0.12), 0.02, xf.origin, Parts.GUNMETAL, rot)
	Parts.drum(m, 0.05, 0.05, 0.012, 10, xf * Vector3(0.08, 0.035, -0.01), UnitModels.trim(tier, true),
		UnitModels.euler(xf, Vector3(0, 0, -90)))
	m.box_chamfered(Vector3(0.2, 0.1, 0.025), 0.01, xf * Vector3(0, 0.0, 0.09),
		Parts.HULL_LIGHT if tier == Parts.Tier.BASE else UnitModels.trim(tier), rot)
	var was := m.rig
	m.rig = Rig.part(Rig.SLIDE, xf.basis * Vector3(0, 0, -RUNNER_RECOIL))
	m.box_chamfered(Vector3(0.14, 0.075, 0.26), 0.025, xf * Vector3(0, 0.003, 0.18), Parts.GUNMETAL, rot)
	for k: float in [1.0, -1.0]:
		var to := xf * Vector3(k * 0.036, 0.04, 0.34)
		Parts.pipe(m, xf * Vector3(k * 0.036, 0.04, 0.3), to, 0.03, Parts.GUNMETAL, 8, false)
		m.disc(0.022, 8, to, Parts.HULL_DARK, UnitModels.euler(xf, Vector3(90, 0, 0)))
		m.socket("muzzle" if k > 0.0 else "muzzle_2", to, xf.basis.z)
	m.rig = was


# --- The siege walker -----------------------------------------------------------------

## How far a walker's gun pod and a titan's cannon kick back on a shot (Rig.SLIDE_L, SLIDE_R).
const WALKER_RECOIL := 0.15
const TITAN_RECOIL := 0.25

## The siege walker: an armoured biped, a tier-hull chamfered hull with an orange chest band at
## every tier, on two thick
## digitigrade legs with orange hip caps and thigh plates, knee joints and broad feet; a big gun arm
## on each side with twin barrels in a shroud; a colonist pilot sunk in the top behind a glass
## windscreen and a dark dashboard, a raised orange block behind it carrying its deck plate
## (UnitModels.deck, orange under the tier's strip), and a short mast with a lamp of the tier's glow. Its legs step on the heavy
## hip and knee channels (Rig.HIP_HEAVY_L, KNEE_HEAVY_L and the right's), and its gun arms recoil in
## turn (Rig.SLIDE_L, SLIDE_R).
static func build_siege_walker(p: Parts) -> void:
	var m := p.body
	var tier := p.tier
	m.box_chamfered(Vector3(0.54, 0.36, 0.56), 0.07, Vector3(0, 0.78, 0), UnitModels.veined(tier))
	UnitModels.belt(m, Vector3(0.54, 0.36, 0.56), 0.07, Vector3(0, 0.78, 0), tier)
	var band := ORANGE_FINE
	m.box_chamfered(Vector3(0.44, 0.13, 0.05), 0.02, Vector3(0, 0.84, 0.27), band)
	m.box_chamfered(Vector3(0.44, 0.12, 0.18), 0.04, Vector3(0, 1.14, -0.17), ORANGE)
	UnitModels.deck(m, Vector3(0.36, 0.012, 0.1), Vector3(0, 1.26, -0.17), tier, Vector3.ZERO, ORANGE)
	for side: float in [1.0, -1.0]:
		_walker_leg(m, UnitModels.pivot(Vector3(side * 0.31, 0.86, -0.02)), side, tier)
		_gun_arm(m, UnitModels.pivot(Vector3(side * 0.25, 1.04, 0.04)), side, tier)
	var canopy := UnitModels.pivot(Vector3(0, 1.14, 0.04))
	m.box_chamfered(Vector3(0.26, 0.08, 0.07), 0.02, Vector3(0, 1.14, 0.13), Parts.GUNMETAL)
	UnitModels.pilot(m, Vector3(0, UnitModels.seat_under(1.14 + UnitModels.canopy_top(0.22, 60.0), 0.55), 0.03), 0.0, 0.55)
	UnitModels.canopy(m, canopy, 0.22, 0.02, 60.0, 20.0, 160.0, tier, 6, 1.8)
	UnitModels.headrest(m, canopy, 0.17, 0.2, tier, 6)
	Parts.mast(m, Vector3(-0.16, 1.26, -0.2), 0.2, 0.035, UnitModels.glow(tier, Surf.BLINK))


## A walker leg from the hip pivot `xf` on side `side`: an orange-capped gunmetal hip joint, a
## thigh of the tier's panels down and forward to the knee's joint with an orange plate on its
## front, the knee cap of the tier's trim, a shin down and back to the ankle, and a broad foot with
## a toe cap of the tier's trim flat on the ground.
static func _walker_leg(m: LowPolyMesh, xf: Transform3D, side: float, tier: int) -> void:
	var knee := Vector3(side * 0.02, -0.36, 0.2)
	var ankle := Vector3(side * 0.03, -0.72, -0.04)
	m.orb(0.1, 12, 4, xf.origin, Parts.GUNMETAL)
	Parts.drum(m, 0.1, 0.05, 0.02, 12, xf * Vector3(side * 0.05, 0, 0), ORANGE_ROUND,
		UnitModels.euler(xf, Vector3(0, 0, -side * 90.0)))
	var rig_before := _leg_rig(m, xf, knee, side, true)
	Parts.beam(m, xf.origin, xf * knee, 0.15, UnitModels.panel(tier), 0.04)
	_leg_plate(m, xf * Vector3(0, -0.06, 0.02), xf * (knee + Vector3(0, 0.06, 0)), 0.17, 0.1, ORANGE_FINE)
	_leg_rig(m, xf, knee, side, false)
	m.orb(0.085, 12, 4, xf * knee, Parts.GUNMETAL)
	m.dome(0.07, 0.05, 12, 2, xf * (knee + Vector3(0, 0, 0.05)), UnitModels.trim(tier, true), UnitModels.euler(xf, Vector3(90, 0, 0)))
	Parts.beam(m, xf * knee, xf * ankle, 0.12, UnitModels.hull(tier), 0.035)
	m.orb(0.06, 10, 3, xf * ankle, Parts.GUNMETAL)
	var foot := Vector3(side * 0.03, -xf.origin.y, 0.02)
	m.box_chamfered(Vector3(0.22, 0.08, 0.36), 0.035, xf * foot, Parts.HULL_MID, UnitModels.euler(xf))
	m.box_chamfered(Vector3(0.2, 0.06, 0.1), 0.025, xf * (foot + Vector3(0, 0.05, 0.14)), UnitModels.trim(tier),
		UnitModels.euler(xf, Vector3(-14, 0, 0)))
	m.rig = rig_before
	m.rig2 = Vector4.ZERO


## Stamps a walker's leg parts from the hip pivot `xf` on side `side` (1 the left), its knee at
## `knee` in the pivot's space, on the heavy channels: with `thigh` the thigh's (Rig.HIP_HEAVY_L or
## _R about the hip), else the shin's and the foot's (KNEE_HEAVY_L or _R about the knee, then the
## hip). Returns the rig set before, to put back after the leg.
static func _leg_rig(m: LowPolyMesh, xf: Transform3D, knee: Vector3, side: float, thigh: bool) -> Vector4:
	var was := m.rig
	var s := 0 if side > 0.0 else 1
	var hip := Rig.part(Rig.HIP_HEAVY_L + s, xf.origin)
	if thigh:
		m.rig = hip
		m.rig2 = Vector4.ZERO
	else:
		m.rig = Rig.part(Rig.KNEE_HEAVY_L + s, xf * knee)
		m.rig2 = hip
	return was


## A gun arm from the shoulder pivot `xf` on side `side`: a gunmetal shoulder drum out of the hull,
## a big tier-hull pod with an orange top plate, twin fat gunmetal barrels forward out of a shared
## shroud, and their muzzles glowing in the tier's glow. The pod recoils (Rig.SLIDE_L on the left,
## SLIDE_R on the right) by WALKER_RECOIL; the socket between its muzzles is `muzzle` on the left,
## `muzzle_2` on the right.
static func _gun_arm(m: LowPolyMesh, xf: Transform3D, side: float, tier: int) -> void:
	Parts.drum(m, 0.075, 0.08, 0.02, 12, xf.origin, Parts.GUNMETAL, UnitModels.euler(xf, Vector3(0, 0, -side * 90.0)))
	m.rig = Rig.part(Rig.SLIDE_L if side > 0.0 else Rig.SLIDE_R, xf.basis * Vector3(0, 0, -WALKER_RECOIL))
	var pod := Vector3(side * 0.145, -0.09, 0.02)
	m.box_chamfered(Vector3(0.17, 0.18, 0.42), 0.045, xf * pod, UnitModels.hull(tier), UnitModels.euler(xf))
	m.box_chamfered(Vector3(0.13, 0.03, 0.32), 0.012, xf * (pod + Vector3(0, 0.18, -0.01)), ORANGE_FINE, UnitModels.euler(xf))
	m.box_chamfered(Vector3(0.19, 0.11, 0.12), 0.03, xf * (pod + Vector3(0, 0.035, 0.24)), Parts.GUNMETAL,
		UnitModels.euler(xf))
	for k: float in [-1.0, 1.0]:
		var to := xf * (pod + Vector3(k * 0.045, 0.09, 0.46))
		Parts.pipe(m, xf * (pod + Vector3(k * 0.045, 0.09, 0.3)), to, 0.042, Parts.GUNMETAL, 12)
		m.disc(0.03, 8, to + xf.basis * Vector3(0, 0, 0.002), UnitModels.glow(tier, Surf.PULSE, false),
			UnitModels.euler(xf, Vector3(90, 0, 0)))
	m.socket("muzzle" if side > 0.0 else "muzzle_2", xf * (pod + Vector3(0, 0.09, 0.46)), xf.basis.z)
	m.rig = Vector4.ZERO


# --- The hover tank -----------------------------------------------------------------

## How high the hover tank's hull floats: its underside over the ground, at rest; how far its
## barrel and mantlet kick back on a shot (Rig.SLIDE).
const TANK_HOVER := 0.22
const TANK_RECOIL := 0.25

## The hover tank: a tier-hull hull floating TANK_HOVER up over a glowing underside, its deck plate
## on top (UnitModels.deck), army orange at every tier under the tier's strip, on orange skirts
## flared out along its sides with three glowing vents in each, two thrusters on its rear corners
## angled out; a tall orange turret at every tier on a ring of the tier's trim, with an orange mantlet and one fat barrel with collars of
## the tier's trim and a glowing bore, and the pilot sunk in a hatch behind a small windscreen; it
## bobs as it hovers, banks into its turns (Rig.BANK) and its barrel recoils (Rig.SLIDE), its bore
## the `muzzle` socket, the thrusters' mouths `exhaust` and `exhaust_2`.
static func build_hover_tank(p: Parts) -> void:
	var m := p.body
	var tier := p.tier
	var glow := UnitModels.glow(tier, Surf.PULSE)
	m.flags = Surf.BOB
	m.rig = Rig.part(Rig.BANK, Vector3(0, TANK_HOVER + 0.14, -0.05))
	m.box(Vector3(0.7, 0.03, 1.1), Vector3(0, TANK_HOVER - 0.025, -0.05), glow)
	m.box_chamfered(Vector3(0.8, 0.28, 1.2), 0.08, Vector3(0, TANK_HOVER, -0.05), UnitModels.hull(tier))
	UnitModels.belt(m, Vector3(0.8, 0.28, 1.2), 0.08, Vector3(0, TANK_HOVER, -0.05), tier)
	UnitModels.deck(m, Vector3(0.62, 0.012, 1.02), Vector3(0, TANK_HOVER + 0.28, -0.05), tier, Vector3.ZERO, ORANGE)
	for side: float in [1.0, -1.0]:
		_skirt(m, UnitModels.pivot(Vector3(side * 0.45, TANK_HOVER - 0.025, -0.05), Vector3(0, 0, side * 20.0)), side, tier)
		_thruster(m, UnitModels.pivot(Vector3(side * 0.3, TANK_HOVER + 0.16, -0.6), Vector3(-90, -side * 25.0, 0)), tier,
			"exhaust" if side > 0.0 else "exhaust_2")
	_turret(m, UnitModels.pivot(Vector3(0, TANK_HOVER + 0.28, -0.04)), tier)
	m.rig = Vector4.ZERO
	m.flags = 0


## A skirt on the pivot `xf` (the middle of its lower edge, the pivot leaning its top in) on side
## `side`: a long orange plate with three vents glowing in the tier's glow along its outer face.
static func _skirt(m: LowPolyMesh, xf: Transform3D, side: float, tier: int) -> void:
	var rot := UnitModels.euler(xf)
	m.box_chamfered(Vector3(0.08, 0.14, 1.16), 0.03, xf.origin, ORANGE, rot)
	for z: float in [-0.3, 0.0, 0.3]:
		m.box(Vector3(0.012, 0.045, 0.12), xf * Vector3(side * 0.041, 0.045, z), UnitModels.glow(tier, Surf.PULSE, false), rot)


## A thruster on the pivot `xf`, blowing along its +Y: a gunmetal nozzle and its mouth glowing, the
## socket `exhaust`.
static func _thruster(m: LowPolyMesh, xf: Transform3D, tier: int, exhaust: String) -> void:
	var rot := UnitModels.euler(xf)
	m.lathe(PackedVector2Array([
		Vector2(0.05, -0.12), Vector2(0.08, -0.07), Vector2(0.08, 0.06), Vector2(0.07, 0.08),
	]), 10, xf.origin, Parts.GUNMETAL, rot)
	m.disc(0.06, 10, xf * Vector3(0, 0.081, 0), UnitModels.glow(tier, Surf.PULSE, false), rot)
	m.socket(exhaust, xf * Vector3(0, 0.081, 0), xf.basis.y)


## The turret on the pivot `xf` (its ring on the hull): a tall army-orange drum at every tier on a
## ring of the tier's trim, its cap the tier's trim, an orange mantlet, the fat gunmetal barrel with a collar
## of the tier's trim at its middle and at its muzzle and a glowing bore, and the hatch (_hatch).
static func _turret(m: LowPolyMesh, xf: Transform3D, tier: int) -> void:
	const TALL := 0.25
	var rot := UnitModels.euler(xf)
	m.ring(0.19, 0.3, 0.04, 16, xf.origin, UnitModels.trim(tier, true), rot)
	Parts.drum(m, 0.2, TALL, 0.05, 16, xf.origin, ORANGE_ROUND, rot)
	m.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.15, 0.02), Vector2(0, 0.02)]), 16, xf * Vector3(0, TALL - 0.004, 0),
		UnitModels.trim(tier, true), rot)
	var body := m.rig
	m.rig = Rig.part(Rig.SLIDE, xf.basis * Vector3(0, 0, -TANK_RECOIL))
	m.rig2 = body
	m.box_chamfered(Vector3(0.26, 0.18, 0.14), 0.04, xf * Vector3(0, 0.035, 0.17), ORANGE_FINE, rot)
	var bore := Vector3(0, 0.125, 0.0)
	var along := UnitModels.euler(xf, Vector3(90, 0, 0))
	Parts.pipe(m, xf * (bore + Vector3(0, 0, 0.22)), xf * (bore + Vector3(0, 0, 0.72)), 0.09, Parts.GUNMETAL, 16, false)
	m.tube(0.085, 0.11, 0.07, 12, xf * (bore + Vector3(0, 0, 0.42)), UnitModels.trim(tier, true), along)
	m.tube(0.07, 0.14, 0.1, 12, xf * (bore + Vector3(0, 0, 0.66)), UnitModels.trim(tier, true), along)
	m.disc(0.07, 12, xf * (bore + Vector3(0, 0, 0.74)), UnitModels.glow(tier, Surf.PULSE, false), along)
	m.socket("muzzle", xf * (bore + Vector3(0, 0, 0.74)), xf.basis.z)
	m.rig = body
	m.rig2 = Vector4.ZERO
	_hatch(m, xf * UnitModels.pivot(Vector3(0.05, TALL + 0.016, -0.05)), tier)


## The hatch on the pivot `xf` (the turret's top): a ring of the tier's trim, the pilot sunk in it
## (UnitModels.seat_under) so the helmet and shoulders show, a small windscreen arc before them and
## the hatch's lid of the tier's trim stood open behind.
static func _hatch(m: LowPolyMesh, xf: Transform3D, tier: int) -> void:
	const RADIUS := 0.13
	m.ring(0.1, RADIUS, 0.03, 12, xf.origin, UnitModels.trim(tier, true), UnitModels.euler(xf))
	var seat := UnitModels.seat_under(UnitModels.canopy_top(RADIUS, 60.0), 0.5)
	UnitModels.pilot(m, xf * Vector3(0, seat, 0), 0.0, 0.5)
	UnitModels.canopy(m, xf, RADIUS, 0.015, 60.0, 20.0, 160.0, tier, 16, 1.8)
	# The hatch's lid, stood open behind the pilot's head.
	m.lathe(PackedVector2Array([Vector2(RADIUS, 0.0), Vector2(RADIUS, 0.025), Vector2(0.0, 0.025)]), 12,
		xf * Vector3(0, 0.02, -RADIUS - 0.02), UnitModels.trim(tier, true), UnitModels.euler(xf, Vector3(-75, 0, 0)))


# --- The titan ---------------------------------------------------------------------

## The titan: a giant biped walker, the loudest unit. Massive legs with orange plates, knee joints
## and big feet under a crewed bridge: a tier-hull hull with an orange rear block, two colonists seated
## on seats (UnitModels.seat_under) behind a wide glass windscreen and a dark dashboard, two huge
## cannon arms glowing at their muzzles and an antenna mast with a blinking lamp. The rear block's
## cap is cream at Base (the trim there, hull mid, was the one dull plate) and the tier's trim above. Its legs step on
## the heavy channels and its cannons recoil in turn, as the siege walker's.
static func build_titan(p: Parts) -> void:
	var m := p.body
	var tier := p.tier
	Parts.drum(m, 0.3, 0.22, 0.05, 16, Vector3(0, 1.1, 0), Parts.GUNMETAL)
	for side: float in [1.0, -1.0]:
		_titan_leg(m, UnitModels.pivot(Vector3(side * 0.42, 1.2, 0)), side, tier)
	m.box_chamfered(Vector3(1.04, 0.42, 0.86), 0.09, Vector3(0, 1.3, 0), UnitModels.veined(tier))
	UnitModels.belt(m, Vector3(1.04, 0.42, 0.86), 0.09, Vector3(0, 1.3, 0), tier)
	m.box_chamfered(Vector3(1.04, 0.32, 0.36), 0.08, Vector3(0, 1.72, -0.25), ORANGE)
	m.box_chamfered(Vector3(0.9, 0.05, 0.3), 0.02, Vector3(0, 2.04, -0.25),
		Parts.HULL_LIGHT if tier == Parts.Tier.BASE else UnitModels.trim(tier))
	var seat := UnitModels.seat_under(1.72 + UnitModels.canopy_top(0.54, 34.0), 0.42)
	for side: float in [1.0, -1.0]:
		m.box_chamfered(Vector3(0.16, seat - 1.72, 0.16), 0.025, Vector3(side * 0.2, 1.72, 0.04), Parts.HULL_DARK)
		UnitModels.pilot(m, Vector3(side * 0.2, seat, 0.06), 0.0, 0.42)
		_cannon_arm(m, UnitModels.pivot(Vector3(side * 0.5, 1.62, 0.0)), side, tier)
	m.box_chamfered(Vector3(0.64, 0.08, 0.1), 0.025, Vector3(0, 1.72, 0.2), Parts.GUNMETAL)
	UnitModels.canopy(m, UnitModels.pivot(Vector3(0, 1.72, -0.14)), 0.54, 0.03, 34.0, 28.0, 152.0, tier)
	Parts.mast(m, Vector3(0.32, 2.09, -0.33), 0.32, 0.05, UnitModels.glow(tier, Surf.BLINK))


## A titan leg from the hip pivot `xf` on side `side`: a gunmetal hip joint, a thigh down to the
## knee with an orange plate on its front, the knee's joint and its cap of the tier's trim, a shin
## with an orange guard, the ankle, and a big dark foot with a toe cap of the tier's trim.
static func _titan_leg(m: LowPolyMesh, xf: Transform3D, side: float, tier: int) -> void:
	var knee := Vector3(side * 0.04, -0.52, 0.14)
	var ankle := Vector3(side * 0.05, -1.02, -0.02)
	m.orb(0.16, 16, 4, xf.origin, Parts.GUNMETAL)
	var rig_before := _leg_rig(m, xf, knee, side, true)
	Parts.beam(m, xf.origin, xf * knee, 0.26, UnitModels.panel(tier), 0.06)
	_leg_plate(m, xf * Vector3(0, -0.06, 0), xf * knee, 0.3, 0.13, ORANGE_LEG)
	_leg_rig(m, xf, knee, side, false)
	m.orb(0.15, 16, 4, xf * knee, Parts.GUNMETAL)
	m.dome(0.12, 0.08, 16, 2, xf * (knee + Vector3(0, 0, 0.1)), UnitModels.trim(tier, true), UnitModels.euler(xf, Vector3(90, 0, 0)))
	Parts.beam(m, xf * knee, xf * ankle, 0.24, UnitModels.hull(tier), 0.06)
	_leg_plate(m, xf * (knee + Vector3(0, -0.12, 0)), xf * (ankle + Vector3(0, 0.08, 0)), 0.27, 0.12, ORANGE_LEG)
	m.orb(0.1, 12, 4, xf * ankle, Parts.GUNMETAL)
	var foot := Vector3(side * 0.05, -xf.origin.y, 0.06)
	m.box_chamfered(Vector3(0.38, 0.13, 0.6), 0.06, xf * foot, Parts.HULL_DARK, UnitModels.euler(xf))
	m.box_chamfered(Vector3(0.34, 0.08, 0.14), 0.035, xf * (foot + Vector3(0, 0.07, 0.22)), UnitModels.trim(tier),
		UnitModels.euler(xf, Vector3(-14, 0, 0)))
	m.rig = rig_before
	m.rig2 = Vector4.ZERO


## An armour plate of `surface` (an orange) along a leg segment from `from` to `to`, `width` across
## and standing `out` in front of the segment's axis.
static func _leg_plate(m: LowPolyMesh, from: Vector3, to: Vector3, width: float, out: float, surface: Surf) -> void:
	var along := to - from
	var front := Vector3.RIGHT.cross(along).normalized()
	if front.z < 0.0:
		front = -front
	m.box_chamfered(Vector3(width, along.length(), 0.06), 0.025, from + front * (out - 0.03), surface, Parts.facing(along))


## A cannon arm from the shoulder pivot `xf` on side `side`: a gunmetal shoulder drum, a big tier-hull
## housing with an orange top plate, a fat gunmetal barrel, a muzzle collar of the tier's trim and a
## glowing bore. The housing recoils (Rig.SLIDE_L on the left, SLIDE_R on the right) by
## TITAN_RECOIL; its bore is `muzzle` on the left, `muzzle_2` on the right.
static func _cannon_arm(m: LowPolyMesh, xf: Transform3D, side: float, tier: int) -> void:
	Parts.drum(m, 0.14, 0.12, 0.03, 16, xf.origin, Parts.GUNMETAL, UnitModels.euler(xf, Vector3(0, 0, -side * 90.0)))
	m.rig = Rig.part(Rig.SLIDE_L if side > 0.0 else Rig.SLIDE_R, xf.basis * Vector3(0, 0, -TITAN_RECOIL))
	var housing := Vector3(side * 0.26, -0.15, 0.0)
	m.box_chamfered(Vector3(0.3, 0.3, 0.64), 0.07, xf * housing, UnitModels.veined(tier), UnitModels.euler(xf))
	m.box_chamfered(Vector3(0.22, 0.05, 0.5), 0.02, xf * (housing + Vector3(0, 0.3, -0.02)), ORANGE, UnitModels.euler(xf))
	var bore := housing + Vector3(0, 0.15, 0)
	Parts.pipe(m, xf * (bore + Vector3(0, 0, 0.3)), xf * (bore + Vector3(0, 0, 0.78)), 0.1, Parts.GUNMETAL, 16, false)
	m.tube(0.065, 0.13, 0.14, 16, xf * (bore + Vector3(0, 0, 0.72)), UnitModels.trim(tier, true),
		UnitModels.euler(xf, Vector3(90, 0, 0)))
	m.disc(0.068, 16, xf * (bore + Vector3(0, 0, 0.8)), UnitModels.glow(tier, Surf.PULSE, false),
		UnitModels.euler(xf, Vector3(90, 0, 0)))
	m.socket("muzzle" if side > 0.0 else "muzzle_2", xf * (bore + Vector3(0, 0, 0.8)), xf.basis.z)
	m.rig = Vector4.ZERO
