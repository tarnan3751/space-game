extends RefCounted
## The infantry's models (docs/reference/art-style.md, **Units**): the ranger, the breacher and the
## jet trooper, colonists (Figures.colonist), and the brawler, an automaton (Figures.automaton),
## each with what it wears and carries built on the figure's joints (Figures.joints), each piece a
## function of its own taking its joint's transform. What a figure wears and carries is drawn in the
## figures' thinner ink (Figures.FIGURE_INK), like the figure's limbs, but for the packs on their
## backs, in the figures' heavier line for their masses (Figures.FIGURE_INK_MASS), as the backpack.
## The tier repaints the trim, the glows and the brawler's armour (UnitModels.trim, UnitModels.glow,
## UnitModels.hull), and each unit carries one tier piece the play camera sees: a colonist's helmet,
## its stripe and its shoulder pads (UnitModels.crew_look), the breacher's pauldrons, the jet
## trooper's wings and the brawler's shoulder plates (_plate); the suits keep the colonist's paint.

## The ranger's blaster, held across the chest: how far it reaches behind the grip hand and past
## it to the muzzle, the way it points (forward and 30 degrees down, raised level when it aims:
## Rig.AIM, and carried 15 degrees across the body to its left; BattleUnits turns the ranger by as
## much while it aims) and how far along it the fore hand holds it from the grip.
const STOCK_LENGTH := 0.1
const BARREL_LENGTH := 0.32
const LOW_READY := Vector3(0.2241, -0.5, 0.8365)
const FORE_SPAN := 0.05

## The breacher's colonist scale (0.85 tall) and the brawler's automaton scale (about 1.0 tall to
## its antenna, crouched).
const BREACHER_SCALE := 0.85 / Figures.COLONIST_HEIGHT
const BRAWLER_SCALE := 1.08

## How high the jet trooper's lower sole hovers.
const JET_HOVER := 0.5

## The breacher's fuse lamp: blinking red, at every tier, since it says the pack is live. Its off
## phase is BLINK's shared floor (0.35, effects.gdshaderinc), a dark red; brighter off phases wait on
## that floor, not on the lamp's colour.
static var FUSE := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.DEFENCE, 1.0, Surf.UNLIT | Surf.BLINK, true, false)
## The breacher's hazard paint: a solid hazard yellow on the flat layer and one ink-black band
## across each painted part, so its secondary colour reads yellow at the battle zoom (the hazard
## layer's fine stripes blended to khaki there) and the band still reads as a stripe close up.
static var HAZARD_YELLOW := Surf.make(MaterialKit.Layer.FLAT, MaterialKit.HAZARD)
static var HAZARD_BAND := Surf.make(MaterialKit.Layer.FLAT, MaterialKit.INK)
## The jet trooper's flames, fire rather than the tier's glow, the same at every tier (the tier's
## near-white glows above Chrome washed them out): a white-hot band at the nozzle's mouth and an
## ENERGY cyan cone, unlit, pulsing, not inked.
static var FLAME_CORE := Surf.make(MaterialKit.Layer.GLOW, Color.WHITE, 1.0, Surf.UNLIT | Surf.PULSE, true, false)
static var FLAME := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ENERGY, 1.0, Surf.UNLIT | Surf.PULSE, true, false)
## The army orange on the flat layer, for the infantry's small orange gear (none over 0.25 across),
## where the plate layer's panel seams would cut a part into quarters.
static var ORANGE_SMALL := Surf.make(MaterialKit.Layer.FLAT, MaterialKit.ARMY)


## The ranger: the colonist with a fat comic blaster held across its chest, pointing forward and
## down, and a pack over its backpack, rigged (Figures.walk_rig): its legs walk, and its arms and
## the blaster are one group on Rig.AIM, raised to aim and kicked by each shot; the blaster's muzzle
## is its `muzzle` socket.
static func build_ranger(p: Parts) -> void:
	var m := p.body
	var pose := _low_ready()
	var j := Figures.joints(Vector3.ZERO, 0.0, pose)
	var rigging := Figures.walk_rig(j, Rig.AIM)
	Figures.colonist(m, Vector3.ZERO, 0.0, pose, Figures.PRIMARY_HEADS, 1.0, true, rigging, UnitModels.crew_look(p.tier))
	var ink := m.ink
	m.ink = Figures.FIGURE_INK
	var grip := _hand(j, 1, 1.0)
	m.rig = rigging.shoulders[1]
	_rifle(m, grip, grip + LOW_READY.normalized() * FORE_SPAN, p.tier)
	m.rig = Vector4.ZERO
	_ranger_pack(m, j.waist, _torso_top(j, 1.0), p.tier)
	m.ink = ink


## The breacher: the colonist in a bulkier suit, 0.85 tall: plated shoulders and belly, heavy boots,
## a hazard-banded charge held in both hands in front and a big charge pack on its back, its top
## hazard-striped, its fuse blinking. Rigged (Figures.walk_rig): its legs walk, its arms and the
## charge stay as they are.
static func build_breacher(p: Parts) -> void:
	var m := p.body
	var pose := _carry()
	var k := BREACHER_SCALE
	var j := Figures.joints(Vector3.ZERO, 0.0, pose, Figures.PRIMARY_HEADS, k)
	var rigging := Figures.walk_rig(j)
	Figures.colonist(m, Vector3.ZERO, 0.0, pose, Figures.PRIMARY_HEADS, k, true, rigging, UnitModels.crew_look(p.tier))
	var ink := m.ink
	m.ink = Figures.FIGURE_INK
	var top := _torso_top(j, k)
	_belly_plate(m, j.waist, top, k, p.tier)
	for s: int in 2:
		_pauldron(m, j.waist, j.shoulders[s].origin, k, Figures.SIDES[s], p.tier)
		Figures.stamp(m, [rigging.knees[s], rigging.hips[s]])
		_heavy_boot(m, j.ankles[s], k)
		Figures.stamp(m, [])
	_charge(m, _hand(j, 1, k), _hand(j, 0, k), j.waist, k)
	_charge_pack(m, j.waist, top, k)
	m.ink = ink


## The jet trooper: the colonist flying, legs trailing, 0.5 over the ground, a carbine in its right
## hand, a jetpack on its back with two nozzles blowing flame cones and stub wings; every part bobs
## together. Rigged: the whole figure banks (Rig.BANK, about its waist), the right arm and the
## carbine are raised to aim (Rig.AIM, about the right shoulder) from a low carry, and the flames
## flicker and shorten as it hovers to fire (Rig.THRUST); the carbine's muzzle is its `muzzle`
## socket, the nozzles' mouths `exhaust` and `exhaust_2`.
static func build_jet_trooper(p: Parts) -> void:
	var m := p.body
	var pose := _flying()
	var foot := Vector3(0, JET_HOVER, 0)
	m.flags = Surf.BOB
	var j := Figures.joints(foot, 0.0, pose)
	var rigging := Figures.Rigging.new()
	rigging.body = Rig.part(Rig.BANK, j.waist.origin)
	rigging.shoulders[1] = Rig.part(Rig.AIM, j.shoulders[1].origin)
	Figures.colonist(m, foot, 0.0, pose, Figures.PRIMARY_HEADS, 1.0, true, rigging, UnitModels.crew_look(p.tier))
	var ink := m.ink
	m.ink = Figures.FIGURE_INK
	Figures.stamp(m, [rigging.body])
	_jetpack(m, j.waist, _torso_top(j, 1.0), p.tier, rigging.body)
	Figures.stamp(m, [rigging.shoulders[1], rigging.body])
	_carbine(m, j.wrists[1], p.tier)
	Figures.stamp(m, [])
	m.ink = ink
	m.flags = 0


## The brawler: the automaton made heavier, crouched low with its guard up: big orange fists, a
## boxer's yoke of broad shoulder plates (its tier piece) and an armoured girdle of the tier's hull
## round its middle. Rigged: its legs walk (Figures.walk_rig) and its arms counter-swing (Figures.swing_arms),
## and as it attacks its fists punch in turn, the left on even blows (Rig.SHOULDER, ELBOW); the
## fists' fronts are its `muzzle` (left) and `muzzle_2` (right) sockets, where its blows land.
static func build_brawler(p: Parts) -> void:
	var m := p.body
	var pose := _guard()
	var s := BRAWLER_SCALE
	var k := s * Figures.AUTOMATON_HEIGHT / Figures.COLONIST_HEIGHT
	var j := Figures.joints(Vector3.ZERO, 0.0, pose, Figures.PRIMARY_HEADS, s, true)
	var rigging := Figures.walk_rig(j)
	Figures.swing_arms(rigging, j)
	Figures.automaton(m, Vector3.ZERO, 0.0, pose, Figures.PRIMARY_HEADS, s, rigging)
	var ink := m.ink
	m.ink = Figures.FIGURE_INK
	Figures.stamp(m, [])
	_girdle(m, j.waist, _torso_top(j, k), k, p.tier)
	for side: int in 2:
		_shoulder_plate(m, j.waist, j.shoulders[side].origin, k, Figures.SIDES[side], p.tier)
		Figures.stamp(m, [rigging.elbows[side], rigging.shoulders[side]])
		_fist(m, j.wrists[side], k, p.tier)
		m.socket("muzzle" if side == 0 else "muzzle_2", j.wrists[side] * (Vector3(0, -0.12, 0) * k),
			-j.wrists[side].basis.y.normalized())
		Figures.stamp(m, [])
	m.ink = ink


# --- Poses ---------------------------------------------------------------------------

## The blaster's carry, on the neutral pose (Figures.neutral) the rig walks from: the right hand at
## the grip in front of the chest, its elbow bent hard, the left forearm across the chest to the
## fore end beside it, so the blaster lies against the cream torso, pointing forward and down
## (LOW_READY), and breaks the figure's outline from the front and the back.
static func _low_ready() -> Figures.Pose:
	var pose := Figures.neutral()
	pose.shoulder_swing = PackedFloat32Array([58.0, 15.0])
	pose.shoulder_out = PackedFloat32Array([-40.0, -40.0])
	pose.elbow = PackedFloat32Array([20.0, 95.0])
	return pose


## Standing straight (Figures.neutral, the pose the rig walks from) with both hands forward at the
## belly, a little apart, holding the charge across.
static func _carry() -> Figures.Pose:
	var pose := Figures.neutral()
	pose.shoulder_swing = PackedFloat32Array([10.0, 0.0])
	pose.shoulder_out = PackedFloat32Array([-10.0, 4.0])
	pose.elbow = PackedFloat32Array([82.0, 92.0])
	return pose


## Flying: leaning into the flight, head up, the left arm a little back and out, the right reaching
## forward and in a little with the carbine carried low, pointing forward and down (Rig.AIM raises
## it level), the legs trailing with the knees bent and the toes pointed.
static func _flying() -> Figures.Pose:
	var pose := Figures.Pose.new()
	pose.torso = Vector3(16, 4, 0)
	pose.head = Vector3(-14, -6, 0)
	pose.shoulder_swing = PackedFloat32Array([-12.0, 45.0])
	pose.shoulder_out = PackedFloat32Array([26.0, -10.0])
	pose.elbow = PackedFloat32Array([24.0, 28.0])
	pose.hip_swing = PackedFloat32Array([-14.0, -4.0])
	pose.hip_out = PackedFloat32Array([5.0, 6.0])
	pose.knee = PackedFloat32Array([38.0, 24.0])
	pose.foot_pitch = PackedFloat32Array([34.0, 28.0])
	return pose


## The brawler's guard: crouched, feet wide, leaning in, both fists up in front of the chest; the
## legs alike, so they walk alike.
static func _guard() -> Figures.Pose:
	var pose := Figures.Pose.new()
	pose.torso = Vector3(12, 8, 0)
	pose.head = Vector3(-8, -6, 0)
	pose.shoulder_swing = PackedFloat32Array([40.0, 30.0])
	pose.shoulder_out = PackedFloat32Array([30.0, 26.0])
	pose.elbow = PackedFloat32Array([82.0, 92.0])
	pose.hip_swing = PackedFloat32Array([11.0, 11.0])
	pose.hip_out = PackedFloat32Array([15.0, 15.0])
	pose.knee = PackedFloat32Array([29.0, 29.0])
	pose.foot_pitch = PackedFloat32Array([0.0, 0.0])
	return pose


# --- Shared ----------------------------------------------------------------------------

## The middle of side `s`'s hand, from the wrist down, of a figure `k` times the colonist's size.
static func _hand(j: Figures.Joints, s: int, k: float) -> Vector3:
	return j.wrists[s] * Vector3(0, -0.042 * k, 0)


## The paint of the packs the infantry wear over their suits: orange to
## Gold, so it stays bright, and the tier's hull from Chrome, so the tier shows on it.
static func _gear(tier: int, smooth: bool = false) -> Surf:
	if tier < Parts.Tier.CHROME:
		return Figures.ARMY_SMALL if smooth else ORANGE_SMALL
	return UnitModels.hull(tier, smooth)


## The torso's height from the waist to its collar (Figures' torso top), of a figure `k` times the
## colonist's size.
static func _torso_top(j: Figures.Joints, k: float) -> float:
	return (j.waist.affine_inverse() * j.neck.origin).y - 0.015 * k


# --- The ranger's ------------------------------------------------------------------------

## The blaster from the grip hand `grip` past the fore hand `fore` to its muzzle (BARREL_LENGTH from
## the grip): a comic blaster, not a scaled rifle. A fat gunmetal receiver between the hands, as
## wide as the gloves, a gunmetal stock behind the grip, a dark magazine under it, a chunky shroud
## over the fore end (cream at Base, against the orange gloves, the tier's trim above: _shroud) with
## a band of the tier's glow round it, so the gun is not all dark and reads apart from the hands, a
## short fat barrel (0.06) and a big muzzle bell glowing in the tier's glow, its mouth the `muzzle`
## socket.
static func _rifle(m: LowPolyMesh, grip: Vector3, fore: Vector3, tier: int) -> void:
	var along := (fore - grip).normalized()
	var under := (Vector3.DOWN - along * along.dot(Vector3.DOWN)).normalized()
	Parts.beam(m, grip - along * 0.03, fore + along * 0.03, 0.11, Parts.GUNMETAL, 0.025)
	Parts.beam(m, grip - along * STOCK_LENGTH, grip - along * 0.025, 0.075, Parts.GUNMETAL, 0.02)
	var mag := grip + along * 0.04
	Parts.beam(m, mag, mag + under * 0.09, 0.05, Parts.HULL_DARK, 0.014)
	var shroud := fore + along * 0.17
	Parts.beam(m, fore + along * 0.02, shroud, 0.14, _shroud(tier), 0.03)
	Parts.beam(m, fore + along * 0.1, fore + along * 0.13, 0.148, UnitModels.glow(tier), 0.01)
	var muzzle := grip + along * BARREL_LENGTH
	var mouth := muzzle - along * 0.06
	Parts.pipe(m, shroud, mouth, 0.06, Parts.GUNMETAL, 10, false)
	m.lathe(PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.095, 0.06), Vector2(0.0, 0.06)]), 10, mouth,
		UnitModels.glow(tier, Surf.PULSE), Parts.facing(along))
	m.socket("muzzle", muzzle, along)


## The paint of a weapon's light part (the ranger's shroud, the jet trooper's carbine's): cream at
## Base on the flat layer, apart from the orange gloves holding it, and the tier's trim from Gold,
## so every weapon has one part that is not dark and it carries the tier.
static func _shroud(tier: int) -> Surf:
	return Figures.SUIT_FLAT if tier == Parts.Tier.BASE else UnitModels.trim(tier)


## The ranger's pack on the waist `xf`'s back (the torso `top` high): a shell over the lower part
## of the suit's backpack, under its tank, orange to Gold, the tier's hull from Chrome.
static func _ranger_pack(m: LowPolyMesh, xf: Transform3D, top: float, tier: int) -> void:
	var ink := m.ink
	m.ink = Figures.FIGURE_INK_MASS
	m.box_chamfered(Vector3(0.18, 0.17, 0.1), 0.035, xf * Vector3(0, top * 0.36 - 0.005, -0.1), _gear(tier),
		UnitModels.euler(xf))
	m.ink = ink


# --- The breacher's ------------------------------------------------------------------------

## The belly plate on the waist `xf` (the torso `top` high): a curved armour sector (_plate) over
## the front of the suit between the belt and the chest plate.
static func _belly_plate(m: LowPolyMesh, xf: Transform3D, top: float, k: float, tier: int) -> void:
	m.lathe(PackedVector2Array([
		Vector2(0.1 * k, top * 0.22), Vector2(0.104 * k, top * 0.36), Vector2(0.1 * k, top * 0.46),
		Vector2(0.08 * k, top * 0.46), Vector2(0.084 * k, top * 0.36), Vector2(0.08 * k, top * 0.22),
	]), 16, xf.origin, _plate(tier), UnitModels.euler(xf), 50.0, 130.0)


## A pauldron over the shoulder joint `shoulder` on side `side`: a broad dome (_plate) over the
## suit's orange pad, tilted out.
static func _pauldron(m: LowPolyMesh, waist: Transform3D, shoulder: Vector3, k: float, side: float, tier: int) -> void:
	m.dome(0.084 * k, 0.07 * k, 12, 2, shoulder + waist.basis * Vector3(side * 0.012, 0.014, 0) * k,
		_plate(tier), UnitModels.euler(waist, Vector3(0, 0, -side * 30.0)))


## The infantry's tier piece beside their helmets (UnitModels.crew_look): the breacher's pauldrons and
## belly plate, the jet trooper's wings and the brawler's shoulder plates: orange at Base, the tier's
## trim from Gold (gold, the cyan strip, the violet strip, Crown's filigree), so they stay bright on
## the dark tiers.
static func _plate(tier: int) -> Surf:
	return Figures.ARMY_SMALL if tier == Parts.Tier.BASE else UnitModels.trim(tier, true)


## A heavy boot over the boot on the ankle joint `xf`: a fatter shell round its shaft, over the
## boot's dark sole.
static func _heavy_boot(m: LowPolyMesh, xf: Transform3D, k: float) -> void:
	var ankle := 0.055 * k
	m.lathe(PackedVector2Array([Vector2(0.076 * k, -ankle + 0.02 * k), Vector2(0.07 * k, -ankle + 0.072 * k)]), 10,
		xf.origin, Parts.HULL_MID_ROUND, UnitModels.euler(xf))


## The charge held across between the hands `right` and `left`, in front of the waist `xf`: a fat
## hazard-yellow cylinder with one black band round its middle and low gunmetal end cones under the
## gloves.
static func _charge(m: LowPolyMesh, right: Vector3, left: Vector3, xf: Transform3D, k: float) -> void:
	var across := (left - right).normalized()
	var centre := (left + right) * 0.5 + xf.basis * Vector3(0, 0, 0.012 * k)
	var radius := 0.07 * k
	var half := 0.1 * k
	var turn := Parts.facing(across)
	m.lathe(PackedVector2Array([Vector2(radius, 0), Vector2(radius, half * 2.0)]), 10, centre - across * half,
		HAZARD_YELLOW, turn)
	m.lathe(PackedVector2Array([Vector2(radius + 0.004 * k, 0), Vector2(radius + 0.004 * k, 0.04 * k)]), 10,
		centre - across * 0.02 * k, HAZARD_BAND, turn)
	for end: float in [-1.0, 1.0]:
		m.lathe(PackedVector2Array([Vector2(radius + 0.006 * k, 0), Vector2(0, 0.03 * k)]), 8,
			centre + across * end * (half - 0.004 * k), Parts.GUNMETAL, Parts.facing(across * end))


## The charge pack on the waist `xf`'s back: a big dark chamfered pack over the suit's backpack,
## rising behind the helmet so it shapes the breacher's outline, its top third a hazard-yellow cap
## with a black band round it, a gunmetal detonator block on top and the fuse lamp on a short mast
## on that.
static func _charge_pack(m: LowPolyMesh, xf: Transform3D, top: float, k: float) -> void:
	var pack := Vector3(0, top * 0.1, -0.175 * k)
	var tall := 0.46 * k
	var cap := 0.16 * k
	var ink := m.ink
	m.ink = Figures.FIGURE_INK_MASS
	m.box_chamfered(Vector3(0.28 * k, tall - cap, 0.15 * k), 0.045 * k, xf * pack, Parts.HULL_DARK, UnitModels.euler(xf))
	m.box_chamfered(Vector3(0.29 * k, cap, 0.16 * k), 0.045 * k, xf * (pack + Vector3(0, tall - cap, 0)), HAZARD_YELLOW,
		UnitModels.euler(xf))
	m.box(Vector3(0.296, 0.035, 0.166) * k, xf * (pack + Vector3(0, tall - cap * 0.62, 0)), HAZARD_BAND, UnitModels.euler(xf))
	m.ink = ink
	m.box_chamfered(Vector3(0.16, 0.05, 0.09) * k, 0.018 * k, xf * (pack + Vector3(0, tall - 0.01 * k, 0)), Parts.GUNMETAL,
		UnitModels.euler(xf))
	var mast := pack + Vector3(0.045 * k, tall + 0.035 * k, 0)
	m.lathe(PackedVector2Array([Vector2(0.012 * k, 0), Vector2(0.01 * k, 0.05 * k)]), 6, xf * mast, Parts.ROD,
		UnitModels.euler(xf))
	m.orb(0.04 * k, 8, 3, xf * (mast + Vector3(0, 0.07 * k, 0)), FUSE)


# --- The jet trooper's ------------------------------------------------------------------------

## The carbine in the hand on the wrist joint `wrist`, pointing along the hand: one-handed, the
## ranger's blaster made shorter, held over the glove: a fat gunmetal receiver, a short gunmetal
## stock behind the hand, a chunky shroud (_shroud), a fat barrel (0.045) and a muzzle bell in the
## tier's glow, its mouth the `muzzle` socket.
static func _carbine(m: LowPolyMesh, wrist: Transform3D, tier: int) -> void:
	var along := -wrist.basis.y.normalized()
	var grip := wrist * Vector3(0, -0.042, 0.05)
	Parts.beam(m, grip - along * 0.04, grip + along * 0.06, 0.09, Parts.GUNMETAL, 0.022)
	Parts.beam(m, grip - along * 0.1, grip - along * 0.035, 0.06, Parts.GUNMETAL, 0.016)
	Parts.beam(m, grip + along * 0.05, grip + along * 0.13, 0.1, _shroud(tier), 0.025)
	var muzzle := grip + along * 0.22
	var mouth := muzzle - along * 0.04
	Parts.pipe(m, grip + along * 0.13, mouth, 0.045, Parts.GUNMETAL, 10, false)
	m.lathe(PackedVector2Array([Vector2(0.045, 0.0), Vector2(0.066, 0.04), Vector2(0.0, 0.04)]), 10, mouth,
		UnitModels.glow(tier, Surf.PULSE), Parts.facing(along))
	m.socket("muzzle", muzzle, along)


## The jetpack on the waist `xf`'s back: a pack over the suit's backpack (orange to Gold, the tier's
## hull from Chrome), two gunmetal nozzles under its outer corners blowing pulsing flames down past
## the legs, and two orange stub wings out of its sides, swept back.
static func _jetpack(m: LowPolyMesh, xf: Transform3D, top: float, tier: int, body: Vector4) -> void:
	var pack := Vector3(0, top * 0.22, -0.165)
	var ink := m.ink
	m.ink = Figures.FIGURE_INK_MASS
	m.box_chamfered(Vector3(0.24, 0.25, 0.11), 0.035, xf * pack, _gear(tier), UnitModels.euler(xf))
	m.ink = ink
	for side: float in Figures.SIDES:
		_nozzle(m, xf * Transform3D(Basis.from_euler(Vector3(deg_to_rad(-20), 0, deg_to_rad(side * 14))),
			pack + Vector3(side * 0.105, 0.01, -0.01)), body, "exhaust" if side > 0.0 else "exhaust_2")
		_stub_wing(m, xf * Transform3D(Basis.IDENTITY, pack + Vector3(side * 0.11, 0.17, 0)), side, tier)


## A nozzle hanging from `xf` along its -Y, on the figure's `body` joint: a gunmetal bell and a fat
## flame out of its mouth, 0.075 across at its base and 0.3 long, the same at every tier: its first
## third white-hot (FLAME_CORE), the rest a cyan cone (FLAME), both on Rig.THRUST about the mouth,
## the socket `exhaust`.
static func _nozzle(m: LowPolyMesh, xf: Transform3D, body: Vector4, exhaust: String) -> void:
	var down := UnitModels.euler(xf, Vector3(180, 0, 0))
	m.lathe(PackedVector2Array([Vector2(0.036, 0.0), Vector2(0.07, 0.08)]), 10, xf.origin, Parts.GUNMETAL, down)
	var mouth := xf * Vector3(0, -0.075, 0)
	Figures.stamp(m, [Rig.part(Rig.THRUST, mouth), body])
	m.lathe(PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.062, 0.09)]), 10, mouth, FLAME_CORE, down)
	m.cone(0.062, 0.21, 10, xf * Vector3(0, -0.165, 0), FLAME, down)
	m.socket(exhaust, mouth, xf.basis * Vector3.DOWN)
	Figures.stamp(m, [body])


## A stub wing from `xf` out along its X to side `side`: a narrow plate of the tier piece (_plate)
## swept back 40 degrees and angled up 20, so the pair reads as swept wings from the camera, not one
## plank across the shoulders.
static func _stub_wing(m: LowPolyMesh, xf: Transform3D, side: float, tier: int) -> void:
	m.box_chamfered(Vector3(0.26, 0.03, 0.08), 0.012, xf * Vector3(side * 0.09, 0.02, -0.06), _plate(tier),
		UnitModels.euler(xf, Vector3(0, side * 40.0, side * 20.0)))


# --- The brawler's ------------------------------------------------------------------------

## The girdle on the waist `xf`: a thick armour band of the tier's hull round the belly, under
## the orange chest.
static func _girdle(m: LowPolyMesh, xf: Transform3D, top: float, k: float, tier: int) -> void:
	m.lathe(PackedVector2Array([
		Vector2(0.104 * k, top * 0.2), Vector2(0.118 * k, top * 0.32), Vector2(0.108 * k, top * 0.46),
	]), 12, xf.origin, UnitModels.hull(tier, true), UnitModels.euler(xf))


## A broad shoulder plate over the shoulder joint `shoulder` on side `side`, tilted out, a strip
## along its outer edge in orange. The plate is the tier's trim from Gold (the tier piece, _plate)
## and hull mid at Base, where an orange plate ran into the orange fists and thigh plates and the
## brawler read as one orange lump; the orange edge keeps its orange at every tier.
static func _shoulder_plate(m: LowPolyMesh, waist: Transform3D, shoulder: Vector3, k: float, side: float,
		tier: int) -> void:
	var xf := Transform3D(waist.basis * Basis.from_euler(Vector3(0, 0, deg_to_rad(-side * 24.0))),
		shoulder + waist.basis * Vector3(side * 0.04, 0.035, 0) * k)
	m.box_chamfered(Vector3(0.22, 0.06, 0.2) * k, 0.03 * k, xf.origin,
		Figures.JOINT_FLAT if tier == Parts.Tier.BASE else _plate(tier), UnitModels.euler(xf))
	m.box_chamfered(Vector3(0.03, 0.068, 0.202) * k, 0.012 * k, xf * (Vector3(side * 0.098, 0, 0) * k), ORANGE_SMALL,
		UnitModels.euler(xf))


## A big fist on the wrist joint `xf`, over the automaton's hand: an army-orange mitt nearly twice
## its size at every tier, so the brawler reads as two big fists on the dark field, a knuckle band
## of the tier's trim across it (cream at Base, where the trim is hull mid, so the fist shows its
## knuckles).
static func _fist(m: LowPolyMesh, xf: Transform3D, k: float, tier: int) -> void:
	var down := UnitModels.euler(xf, Vector3(180, 0, 0))
	m.lathe(PackedVector2Array([
		Vector2(0.056 * k, -0.014 * k), Vector2(0.088 * k, 0.036 * k), Vector2(0.078 * k, 0.106 * k), Vector2(0, 0.122 * k),
	]), 10, xf.origin, Figures.ARMY_SMALL, down)
	m.lathe(PackedVector2Array([Vector2(0.091 * k, 0.058 * k), Vector2(0.089 * k, 0.086 * k)]), 10,
		xf.origin, Figures.SUIT_FLAT if tier == Parts.Tier.BASE else UnitModels.trim(tier, true), down)
