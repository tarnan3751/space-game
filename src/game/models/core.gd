extends RefCounted
## Models of the core: the Command Center, plus the scaffold shown while a building is first
## built and the hull block an unknown type gets (both by footprint size, not level).
##
## The Command Center has ten levels, each its own level's tier (BuildingModels.tier_of): Base to
## L4, Gold at L5, Chrome at L6 and 7, Obsidian at L8 and 9, Crown at L10. Its parts follow the
## level and their paint the tier; from L6 the drum gives way to a stack of floors, two wide and
## two mid by L9, under a tower of storeys that grows to the crown spire, within 7 units.
##
## BuildingModels calls one static build_<type>(p: Parts, level: int) per type.

## The Command Center's own surfaces: core glass and core gold are its accents, its glows are
## core glass, the L4 containment ring antimatter, the L5 beacon gold.
static var STEP := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.HULL_MID)
static var WINDOW := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CORE_GLASS, 1.0, Surf.UNLIT)
static var GLOW := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CORE_GLASS, 1.0, Surf.UNLIT, true)
static var GOLD_GLOW := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CORE_GOLD, 1.0, Surf.UNLIT, true)
## The containment ring's current runs round it: the crystal layer's inked facets, which vary
## along U (the glow layer's faint stripes do not), carried by FLOW_U. Its clamps' nodes pulse.
static var CONTAINMENT := Surf.make(MaterialKit.Layer.CRYSTAL, MaterialKit.ANTIMATTER, 2.0, Surf.UNLIT | Surf.FLOW_U, true, true, 0.75)
static var CONTAINMENT_NODE := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ANTIMATTER, 1.0, Surf.UNLIT | Surf.PULSE, true)
## The screens' rows scroll.
static var SCREENS := Surf.make(MaterialKit.Layer.SCREEN, MaterialKit.CORE_GLASS, 2.0, Surf.FLOW, true, true, 0.6)
## The sensor masts' bulbs blink, each on its own phase (and the landing lamps chase on it from
## the Chrome tier); the L5 beacon pulses.
static var MAST_LAMP := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CORE_GLASS, 1.0, Surf.UNLIT | Surf.BLINK, true)
static var GOLD_MAST_LAMP := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CORE_GOLD, 1.0, Surf.UNLIT | Surf.BLINK, true)
static var BEACON := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CORE_GOLD, 1.0, Surf.UNLIT | Surf.PULSE, true)
## The hangar door's warning lamps, which chase across its lintel.
static var DOOR_LAMP := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.HAZARD, 1.0, Surf.UNLIT | Surf.BLINK)
## The hologram of the base's own planet over the dome (L3+): the globe in a light violet round a
## solid violet core that bobs with it, so it stands off the cyan dome and reads at mid zoom, its
## ring and its projector in core glass. The globe is on the crystal layer, whose cells read as
## its continents, turning as they scroll round it (FLOW_U at HOLO_PHASE); every part of the
## hologram bobs on that phase, so they bob together.
const HOLO_PHASE := 0.6
static var HOLO_GLOBE := Surf.make(MaterialKit.Layer.CRYSTAL, Color("c9a2ff"), 1.0, Surf.HOLO | Surf.BOB | Surf.FLOW_U, true,
	true, HOLO_PHASE)
static var HOLO_CORE := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ANTIMATTER, 1.0, Surf.UNLIT | Surf.BOB, true, true,
	HOLO_PHASE)
static var HOLO_RING := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CORE_GLASS, 1.0, Surf.HOLO | Surf.BOB, true, true,
	HOLO_PHASE)
static var PROJECTOR := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CORE_GLASS, 1.0, Surf.UNLIT | Surf.PULSE)
static var DOOR := Surf.make(MaterialKit.Layer.VENT, MaterialKit.HULL_DARK, 2.0)
static var ROOF_VENT := Surf.make(MaterialKit.Layer.VENT, MaterialKit.HULL_MID, 2.0)
## The high levels' own: the L7 conduits' current flowing up the tower; the L8 crystal inlays on
## the wing tips, pulsing; the L8 ring hovering over the dome's gold ring, obsidian with veins
## across its top and a violet rim glowing round it, bobbing together (their one phase is also the
## veins' FLOW speed and the rim's PULSE offset); the L9 station orbiting the hologram, in core
## gold; the L9 arcs from the spire, in the core's violet; the L10 violet glass round the
## antimatter core and the beam over the crown, holograms.
static var CONDUIT := Parts.current(MaterialKit.ENERGY, 0.75)
static var INLAY := Surf.make(MaterialKit.Layer.CRYSTAL, MaterialKit.CRYSTAL, 1.0, Surf.UNLIT | Surf.PULSE)
static var HOVER_RING := Surf.make(MaterialKit.Layer.OBSIDIAN, Parts.OBSIDIAN_TINT, 1.0, Surf.GLOSSY | Surf.BOB, true, true, 0.7)
static var HOVER_VEINS := Surf.make(MaterialKit.Layer.VEINS, MaterialKit.ANTIMATTER, 1.0, Surf.UNLIT | Surf.FLOW | Surf.BOB, true, true,
	0.7)
static var HOVER_RIM := Surf.make(MaterialKit.Layer.GLOW, Parts.CORE_GLOW_TINT, 1.0, Surf.UNLIT | Surf.PULSE | Surf.BOB, true, true,
	0.7)
static var HOLO_STATION := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CORE_GOLD, 1.0, Surf.HOLO | Surf.BOB, true, true,
	HOLO_PHASE)
static var ARC := Parts.spark(Parts.CORE_GLOW_TINT)
static var CORE_GLASS_BAND := Surf.make(MaterialKit.Layer.GLASS, Parts.CORE_GLOW_TINT, 1.0, Surf.HOLO, true)
static var BEAM := Surf.make(MaterialKit.Layer.GLOW, Parts.CORE_GLOW_TINT, 1.0, Surf.HOLO, true)
## The L10 crown's core: the antimatter core's light violet, steady, the brightest thing on the
## spire.
static var CROWN_CORE := Surf.make(MaterialKit.Layer.GLOW, Color("c9a2ff"), 1.0, Surf.UNLIT, true)

## The Command Center's stepped foundation: the lower step's width and the height of its top, the
## upper step's width, and the deck (the upper step's top, a plinth 0.5 tall) with the tall drum on
## it. The steps stop well inside the pad, so the building, not a platform, fills the lot. From
## WIDE_LEVEL the tower and its floors widen and the steps with them (WIDE_LOWER_STEP and
## WIDE_UPPER_STEP), so the building, not its dome, is the broad thing on the base.
const LOWER_STEP := 3.0
const LOWER_TOP := 0.32
const UPPER_STEP := 2.6
const WIDE_LEVEL := 7
const WIDE_LOWER_STEP := 3.4
const WIDE_UPPER_STEP := 2.9
const DECK := 0.82
const DRUM_RADIUS := 1.05
const DRUM_HEIGHT := 1.17
## From TALL_LEVEL the drum stands TALL_DRUM tall, a lit band (LIT_BAND tall) round its new storey,
## and from BUTTRESS_LEVEL four buttresses (BUTTRESS wide) clad it at the pilasters, the
## containment ring through them.
const TALL_LEVEL := 3
const TALL_DRUM := 1.65
const LIT_BAND := 0.2
const BUTTRESS_LEVEL := 4
const BUTTRESS := Vector3(0.32, 0.0, 0.36)
## The wings (L2): their height, and the armoured caps' over their outer ends (L6).
const WING_HEIGHT := 1.0
const WING_CAP := 1.1
## The tower's broad band of light round its top storey (from L6) and the tier's band round the
## one under it (from L7): their heights.
const TOWER_BAND := 0.26
const DOME_RADIUS := 1.0
const DOME_HEIGHT := 0.73
## The dome's radius by level, a share of DOME_RADIUS, and its gold ring with it; its height grows
## by DOME_RISE of that share. It caps the tower: with its gold ring it never reaches past the lip
## of the storey it rides (dome_fit, checked by the model_gallery scenario).
const DOME_SCALES := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.05, 1.07, 1.09, 1.1]
## The gold ring round the dome's foot: how far out past the dome its tube's middle runs, and its
## tube's radius, both times the dome's share. The L8 obsidian ring hovers just outside it,
## HOVER_GAP clear of it and HOVER_WIDTH wide, inside the top storey's lip as the dome is.
const GOLD_RING_GAP := 0.02
const GOLD_RING_SECTION := 0.08
const HOVER_GAP := 0.04
const HOVER_WIDTH := 0.07
## The hovering ring's height at L8 and at L9, where it stands as a collar round the dome's foot.
const HOVER_TALL := [0.05, 0.24]
## The L10 coronet in the hovering ring's place: its band's outer radius (just inside the top
## storey's lip), its height, and its points, how many, their radius (each a four-sided spike set in
## from the band's edge by more than it, so no corner reaches past the lip whichever way it turns)
## and the tall ones' height.
const CORONET_OUTER := WIDE_STOREY_RADIUS + STOREY_LIP - 0.005
const CORONET_POINT := 0.06
const CORONET_BAND := 0.12
const CORONET_POINTS := 8
const CORONET_TALL := 0.55
const DOME_RISE := 0.6
## How far out on the lower step's ledge, along each axis, its lamps and (from L6) the masts stand
## (WIDE_LEDGE from WIDE_LEVEL).
const LEDGE := 1.4
const WIDE_LEDGE := 1.6
## The ring of rooms L3 adds round the drum's foot, out to this radius.
const ROOMS_RADIUS := 1.28
const ROOMS_HEIGHT := 0.55
## Where the hangar door faces (degrees around Y from +X towards +Z, as Parts.around): the
## corner nearest the camera. The L2 wings stand on the corners either side of it, the
## drum's pilasters between them.
const DOOR_FACING := 45.0
const WINGS := [135.0, 315.0]
const PILASTERS := [0.0, 90.0, 180.0, 270.0]
## The sensor masts stand on the deck behind the dome (L4 adds one on each wing), MAST_FOOT out,
## and the dish pylon on the lower step's ledge behind the dome's right, so the dish never hides the
## L5 spire and its sweep clears the dome.
const MASTS := [170.0, 280.0]
const MAST_FOOT := 1.18
const DISH_CORNER := 250.0
## The hologram's centre above the dome's apex, its globe's radius, and its ring's tilt.
const HOLO_LIFT := 0.5
const HOLO_RADIUS := 0.38
const HOLO_TILT := Vector3(20, 0, 0)
## The hologram's ring's turn, radians a second: brisk enough to read in a second of play.
const HOLO_RING_RATE := 1.0
## The L9 arcs leave the spire this far over the dome's apex and land on the top of its gold ring,
## so they clear the grown dome.
const ARC_FROM := 1.1
## The floors that replace the drum from L6, bottom up: A and B wide, C and D mid, each wider
## than the tower; the level each is added at, its radius and its height. A is the rooms grown,
## C the drum's successor, taller (C_ALONE, its top where the drum's was) until B lifts it at L8.
## From WIDE_LEVEL the floors widen and step in less (WIDE_FLOOR_RADII).
const FLOOR_LEVELS := [6, 8, 6, 9]
const FLOOR_RADII := [ROOMS_RADIUS, 1.22, 1.14, 1.06]
const WIDE_FLOOR_RADII := [1.44, 1.38, 1.33, 1.3]
const FLOOR_HEIGHTS := [ROOMS_HEIGHT, 0.45, 0.45, 0.4]
const C_ALONE := 0.62
## The tower the dome rides from L6, on the floors: its radius (WIDE_STOREY_RADIUS from WIDE_LEVEL),
## its storeys' gold lip's reach past it, its storeys' heights by level from L6, so each level keeps
## its height as the floors grow under it; at L10 the antimatter core's band between the floors and
## them.
const STOREY_RADIUS := 1.04
const WIDE_STOREY_RADIUS := 1.27
const STOREY_LIP := 0.06
const TOWER_STOREYS := [[0.7], [0.5, 0.7], [0.42, 0.5], [0.5, 0.52], [0.5, 0.52]]
const CORE_BAND := 0.32
## From L6 the floors would swallow the deck's sensor masts and the dish's pylon: the masts stand
## on the lower step's ledge (LEDGE) instead, and the pylon, a chrome column, on the pad past the
## steps, PYLON_RADIUS out; from WIDE_LEVEL on the wider lower step, squared to its edge and just
## outside the plinth's (its inner face WIDE_PYLON_CLEAR past it), WIDE_PYLON_RADIUS out, behind the
## L10 sentries' beats.
const PYLON_RADIUS := 1.75
const WIDE_PYLON_CLEAR := 0.005
## (0.93969262 is sin 70°: along DISH_CORNER the plinth's -Z edge is that share of the way out.)
const WIDE_PYLON_RADIUS := (WIDE_UPPER_STEP * 0.5 + Parts.STRUCTURAL_MIN * 0.5 + WIDE_PYLON_CLEAR) / 0.93969262
## The wing the second comms dish (L6) stands on, across the dome from the first dish's pylon,
## and at L10, where it stands still, the way it is aimed (degrees about Y): towards the camera.
const WING_DISH := 135.0
const WING_DISH_AIM := -135.0
## How far behind the wing's mast, along the wing's depth, the dish's post stands: its feed horn's
## round clears the mast.
const WING_DISH_BACK := 0.26
## The L10 sentries, the Command Center's own security bots, at SENTRY_SCALE of the guard's size so
## each reads at the play camera: each paces the tower's face to the camera, facing out, swinging
## about the tower's axis to either side of the camera's corner (SENTRY_FACING) and never round to
## the dish's column behind; [radius, height, swing either way in degrees, period, phase], one
## low over the wings' masts, one high under the dish, its back clear of the tower's conduits at
## the ends of its swing, out of step.
const SENTRY_SCALE := 1.8
const SENTRY_FACING := 45.0
const SENTRIES := [[1.8, 2.98, 70.0, 9.0, 0.0], [1.78, 3.78, 55.0, 7.0, 0.5]]
## Where the masts stop at L10 (the deck's second 0.06 higher), under the low sentry's beat, which
## passes over the wings' masts.
const MAST_TOP_CROWN := 2.5


## A two-tier stepped foundation, a grey lower step under a cream plinth 0.5 tall (its top gold
## from the Gold tier), well inside the pad, carrying a tall hull-light drum with pilasters and two
## rows of windows, crowned by a core glass dome ringed in gold; a hangar door with hazard stripes
## and a chase of warning lamps facing the camera, two tapered sensor masts with blinking bulbs
## and a spinning comms dish behind. Each level adds one big change the play camera shows: L2 two
## wing modules flanking the drum, a broad lit window band along each and a glass skylight for a
## roof, their screens scrolling; L3 the drum a storey taller (TALL_DRUM) with a broad lit band round
## the new storey, a ring of rooms with scrolling screens round its foot and the hologram of the
## base's planet floating over the dome, a light violet globe round a solid core, its ring turning;
## L4 four chunky buttresses cladding the drum, glowing caps on their tops, the glowing antimatter
## containment ring running through them, its current flowing, and two more masts; L5 gold on the
## deck's top, the drum's band and the wings' roofs, and a beacon spire, the tallest building on the
## base, its beacon pulsing.
##
## From L6 the drum gives way to floors, stepping in from the base to the tower the dome rides
## (_storey), the dome capping it within its top storey's lip (dome_fit), the masts moved out to
## the lower step's ledge and the dish's pylon to a chrome column on the pad, carrying the dish up
## beside the dome. The floors are the tower's podium, chrome-white under its armour, one gold rim
## at the podium's top; the tower carries no more than two bold bands, a broad band of light round
## its top storey under the dome's gold lip and the tier's band round the one under it (_tower_band):
## L6 the rooms grown into floor A and the drum widened into floor C, the containment ring on A's
## roof round it, a chrome storey, chrome caps on the wings, a second dish on a wing (a third moving
## part) and the landing lamps chasing in two rings; L7 the tower, its floors and the steps widened
## (WIDE_LEVEL), a second storey with a row of windows, cyan conduits up the tower to the dome,
## three hologram moons turning with the ring and a chrome collar on the spire; L8 a second wide
## floor, B, lifting C, an obsidian tower and wing caps, a broad violet vein band, crystal inlays on
## the wing tips, an obsidian ring hovering over the dome's gold ring and the spire grown on an
## obsidian shaft; L9 a second mid floor, D, a second containment ring round it, its current running
## the other way, the hovering ring grown into a collar framing the dome's foot, its rim a broad
## band of violet light, violet arcs from the spire to the dome's gold ring and a station orbiting
## the hologram; L10 gold filigree in the vein band's place and on the wing caps' tops, filigree
## banners on the wings, the antimatter core glowing in a glass band at the tower's foot, a gold
## coronet of eight points round the dome's foot in the collar's place (_coronet), a crown spire
## holding a big light-violet core with a hologram beam over it, the wing dish standing still, aimed
## at the camera, and two sentries of its own (_sentry) pacing the tower's face to the camera, one
## low and one high, out of step. Each level keeps its height as the floors grow under the tower:
## its storeys are squeezed (TOWER_STOREYS).
static func build_command_center(p: Parts, level: int) -> void:
	var m := p.body
	var gold := p.tier >= Parts.Tier.GOLD
	var chrome := p.tier >= Parts.Tier.CHROME
	var wide := level >= WIDE_LEVEL
	var lower_step := WIDE_LOWER_STEP if wide else LOWER_STEP
	var upper_step := WIDE_UPPER_STEP if wide else UPPER_STEP
	var ledge := WIDE_LEDGE if wide else LEDGE
	var storey_radius := _storey_radius(level)
	var floor_radii: Array = WIDE_FLOOR_RADII if wide else FLOOR_RADII
	Parts.foundation(m, 4)
	m.box_chamfered(Vector3(lower_step, LOWER_TOP - Parts.PAD_HEIGHT, lower_step), 0.08, Vector3(0, Parts.PAD_HEIGHT, 0), STEP)
	m.box_chamfered(Vector3(upper_step, DECK - LOWER_TOP, upper_step), 0.08, Vector3(0, LOWER_TOP, 0), Parts.HULL_LIGHT)
	if gold:
		# The deck's top in core gold from the Gold tier: gold on a part, lapping over its edge.
		m.box_chamfered(Vector3(upper_step + 0.02, 0.06, upper_step + 0.02), 0.03, Vector3(0, DECK - 0.05, 0), Parts.GOLD_TRIM)
	for k: int in 4:
		# Landing lights on the lower step's corners, chasing round it from the Chrome tier.
		Parts.landing_light(m, Parts.around(ledge * sqrt(2.0), 45 + 90 * k, LOWER_TOP), 0.09,
			MAST_LAMP.phased(Parts.chase(k, 4)) if chrome else GLOW)
	if level >= 6:
		# A second ring of lamps on the lower step, chasing the other way.
		for k: int in 8:
			var degrees := 22.5 + 45.0 * k
			var out := ledge / maxf(absf(cos(deg_to_rad(degrees))), absf(sin(deg_to_rad(degrees))))
			m.prism(0.06, 0.05, 0.05, 8, Parts.around(out, degrees, LOWER_TOP), MAST_LAMP.phased(Parts.chase(7 - k, 8)),
				Parts.OCTAGON)

	# The drum to L5 (taller from TALL_LEVEL); from L6 the floors in its place, each roofed up to the
	# next, and on them the tower the dome rides: the core's band at L10, then the storeys. The
	# containment rings ride the drum, or from L6 the floors C and D. From L6 the floors are the
	# tower's podium, bright under its armour (_podium).
	var drum_height := TALL_DRUM if level >= TALL_LEVEL else DRUM_HEIGHT
	var dome_base := DECK + drum_height
	var ring_core := DRUM_RADIUS
	var ring_y := DECK + drum_height - 0.17
	var upper_core := DRUM_RADIUS
	var upper_y := DECK + 1.1
	var podium := _podium(p.tier)
	if level < 6:
		_drum(m, DRUM_RADIUS, DECK, drum_height, 0.0, gold, Parts.HULL_LIGHT_ROUND, level < BUTTRESS_LEVEL)
		if level >= BUTTRESS_LEVEL:
			_buttresses(m, drum_height)
	else:
		var floors: Array[int] = []
		for i: int in FLOOR_LEVELS.size():
			var from_level: int = FLOOR_LEVELS[i]
			if level >= from_level:
				floors.append(i)
		var y := DECK
		for k: int in floors.size():
			var i := floors[k]
			var radius: float = floor_radii[i]
			var height: float = C_ALONE if i == 2 and level < 8 else FLOOR_HEIGHTS[i]
			var inner: float = floor_radii[floors[k + 1]] if k + 1 < floors.size() else storey_radius
			match i:
				0:
					_rooms(m, gold, radius, inner, podium, false)
				2:
					# The floor under the tower's foot carries the podium's one gold rim.
					_drum(m, radius, y, height, inner, gold and k == floors.size() - 1, podium, true)
					ring_core = radius
					ring_y = y + 0.08
				_:
					_storey(m, y, height, radius, inner, podium, Parts.GOLD_ROUND if gold and k == floors.size() - 1 else podium, null)
					if i == 3:
						upper_core = radius
						upper_y = y
			y += height
		dome_base = y
		if level >= 10:
			_core_band(m, dome_base, storey_radius)
			dome_base += CORE_BAND
		# The tower: its top storey ringed in the broad band of light under the dome's gold lip, the
		# one under it in the tier's band (_tower_band) between plain lips of its armour.
		var storeys: Array = TOWER_STOREYS[level - 6]
		var armour := _armour(p.tier, true)
		for k: int in storeys.size():
			var height: float = storeys[k]
			var top := k == storeys.size() - 1
			# Each storey's roof runs in to the wall of the one on it (under the dome, a little further).
			_storey(m, dome_base, height, storey_radius, storey_radius - (0.08 if top else 0.0), armour,
				Parts.GOLD_ROUND if top else armour, GLOW if top else _tower_band(p.tier))
			dome_base += height
		if level >= 7:
			# Cyan conduits up the tower from the top floor's roof to its top storey's lip.
			var conduit := storey_radius + 0.11
			for degrees: float in PILASTERS:
				Parts.pipe(m, Parts.around(conduit, degrees, y - 0.04), Parts.around(conduit, degrees, dome_base - 0.02),
					0.04, CONDUIT, 8, false)
	var scale: float = DOME_SCALES[level - 1]
	var dome_radius := DOME_RADIUS * scale
	var dome_height := DOME_HEIGHT * (1.0 + DOME_RISE * (scale - 1.0))
	Parts.torus(m, dome_radius + GOLD_RING_GAP, GOLD_RING_SECTION * scale, 24, 10, Vector3(0, dome_base - 0.06 * scale, 0),
		Parts.GOLD_ROUND)
	m.dome(dome_radius, dome_height, 16, 7, Vector3(0, dome_base, 0), Parts.GLASS)
	var apex := dome_base + dome_height
	m.prism(0.2, 0.16, 0.08, 16, Vector3(0, apex - 0.03, 0), Parts.GOLD_ROUND if gold else Parts.HULL_MID_ROUND)

	_hangar_door(m, gold, wide)
	if level >= 2:
		for degrees: float in WINGS:
			_wing(m, degrees, level, p.tier)
	if level >= 3 and level < 6:
		_rooms(m, gold, ROOMS_RADIUS, DRUM_RADIUS, Parts.HULL_LIGHT_ROUND)
	if level >= 4:
		# The antimatter containment ring round the drum's upper half (from L6 round floor C, on the
		# roof below it), clamped to the pilasters, a glowing node on each clamp.
		var ring_radius := ring_core + (0.2 if level < 6 else (0.1 if wide else 0.12))
		var ring_section := 0.08 if wide else 0.1
		Parts.torus(m, ring_radius, ring_section, 24, 6, Vector3(0, ring_y - ring_section, 0), CONTAINMENT)
		for degrees: float in PILASTERS:
			var yaw := Vector3(0, 90.0 - degrees, 0)
			if level >= 6:
				m.box_chamfered(Vector3(0.16, 0.24, 0.3), 0.03, Parts.around(ring_radius - 0.04, degrees, ring_y - 0.12), Parts.HULL_DARK, yaw)
				m.box_chamfered(Vector3(0.12, 0.08, 0.12), 0.03, Parts.around(ring_radius, degrees, ring_y + 0.1),
					CONTAINMENT_NODE.phased(degrees / 360.0), yaw)
			else:
				# On the buttress's outer face, over the ring.
				m.box(Vector3(0.18, 0.14, 0.04), Parts.around(DRUM_RADIUS + BUTTRESS.z - 0.05, degrees, ring_y + 0.12),
					CONTAINMENT_NODE.phased(degrees / 360.0), yaw)
	if level >= 9:
		# A second containment ring over the first, round floor D, its current running the other
		# way, clamped between the first's clamps.
		var upper_radius := upper_core + 0.1
		Parts.torus(m, upper_radius, 0.08, 24, 6, Vector3(0, upper_y, 0), CONTAINMENT.phased(0.25))
		for k: int in 4:
			var degrees := 45.0 + 90.0 * k
			var yaw := Vector3(0, 90.0 - degrees, 0)
			m.box_chamfered(Vector3(0.16, 0.22, 0.3), 0.03, Parts.around(upper_radius - 0.04, degrees, upper_y - 0.04), Parts.HULL_DARK, yaw)
			m.box_chamfered(Vector3(0.12, 0.08, 0.12), 0.03, Parts.around(upper_radius, degrees, upper_y + 0.18),
				CONTAINMENT_NODE.phased(degrees / 360.0), yaw)
	if level >= 5:
		_spire(m, apex, level, p.tier)
	if level >= 3:
		_hologram(p, m, apex, level)

	# Two sensor masts (tapered, Parts.tapered_mast) on the deck and the dish's pylon, behind the
	# dome. The masts keep their height as the tower grows, from L6 standing on the lower step's
	# ledge; from L6 the pylon is a single chrome column standing on the pad past the steps,
	# carrying the dish up beside the lifted dome.
	var base_apex := DECK + DRUM_HEIGHT + DOME_HEIGHT
	for k: int in MASTS.size():
		var degrees: float = MASTS[k]
		var lamp := (GOLD_MAST_LAMP if gold else MAST_LAMP).phased(0.5 * k)
		var top := base_apex + 0.1 + 0.12 * k
		if level >= 10:
			top = MAST_TOP_CROWN + 0.06 * k
		var foot := Parts.around(MAST_FOOT, degrees, DECK)
		if level >= 6:
			# On the ledge, LEDGE out along the axis the mast stands nearest.
			var out := ledge / maxf(absf(cos(deg_to_rad(degrees))), absf(sin(deg_to_rad(degrees))))
			foot = Parts.around(out, degrees, LOWER_TOP)
		Parts.tapered_mast(m, foot, top - foot.y, Parts.HULL_LIGHT_ROUND, 0.08, lamp)
	var pylon_height := DRUM_HEIGHT + 0.2
	var lift := dome_base - (DECK + DRUM_HEIGHT)
	var pylon := Parts.around(LEDGE / sin(deg_to_rad(DISH_CORNER - 180.0)), DISH_CORNER, DECK)
	if level < 6:
		# On the ledge, its foot on the lower step, its top where the deck's pylon's was, lifted with
		# the taller drum's dome.
		var foot := Vector3(pylon.x, LOWER_TOP, pylon.z)
		m.box_chamfered(Vector3(0.2, 0.16, 0.2), 0.05, foot, Parts.HULL_DARK, Vector3(0, 90.0 - DISH_CORNER, 0))
		m.prism(0.1, 0.08, DECK + pylon_height + lift - foot.y, 16, foot + Vector3(0, 0.16, 0), Parts.HULL_MID_ROUND)
	else:
		# A single chamfered chrome column from the pad (from WIDE_LEVEL the lower step) up to the dish.
		var out := WIDE_PYLON_RADIUS if wide else PYLON_RADIUS
		var column := Parts.around(out, DISH_CORNER, LOWER_TOP if wide else Parts.PAD_HEIGHT)
		pylon = Parts.around(out, DISH_CORNER, DECK)
		var width := Parts.STRUCTURAL_MIN if wide else 0.2
		m.box_chamfered(Vector3(width, DECK + 0.16 + pylon_height + lift - column.y, width), 0.05, column, Parts.CHROME,
			Vector3.ZERO if wide else Vector3(0, 90.0 - DISH_CORNER, 0))
	_comms_dish(p.moving(pylon + Vector3(0, 0.16 + pylon_height + lift, 0), Motion.spin(Vector3.UP, Parts.DISH_RATE)), gold)
	if level >= 6:
		_wing_dish(p, gold, wide)
	if level >= 10:
		_coronet(m, dome_base)
	elif level >= 8:
		# An obsidian ring hovering over the dome's gold ring, bobbing, veins running across its top
		# and a violet rim glowing round it; at L9 a tall collar framing the dome's foot, its rim a
		# broad band of light.
		var hover := Vector3(0, dome_base + 0.14, 0)
		var inner := _gold_ring_outer(level) + HOVER_GAP
		var outer := inner + HOVER_WIDTH
		var tall: float = HOVER_TALL[level - 8]
		# The rim is the middle of the ring's outer wall, which runs below and above it, so the two
		# never share a face.
		m.lathe(PackedVector2Array([Vector2(outer, 0), Vector2(outer, 0.008)]), 24, hover, HOVER_RING)
		m.lathe(PackedVector2Array([
			Vector2(outer, tall - 0.008), Vector2(outer, tall), Vector2(inner, tall), Vector2(inner, 0),
		]), 24, hover, HOVER_RING)
		m.lathe(PackedVector2Array([Vector2(outer - 0.015, tall + 0.002), Vector2(inner + 0.015, tall + 0.002)]), 24, hover,
			HOVER_VEINS)
		m.lathe(PackedVector2Array([Vector2(outer, 0.008), Vector2(outer, tall - 0.008)]), 24, hover, HOVER_RIM)
	if level >= 9:
		# Violet arcs crackling from the spire down to the dome's gold ring, which stays still
		# under the bobbing hovering ring.
		for k: int in 4:
			var degrees := 90.0 * k
			Parts.arc(m, Parts.around(0.08, degrees, apex + ARC_FROM), Parts.around(dome_radius + 0.06, degrees, dome_base + 0.18),
				6, 0.06, ARC.phased(k / 4.0))
	if level >= 10:
		for sentry: Array in SENTRIES:
			_sentry(p, sentry[0], sentry[1], sentry[2], sentry[3], sentry[4])


## The L10 crown round the dome's foot, on the top storey's lip `dome_base` up, outside the dome's
## gold ring and inside the lip: a gold band CORONET_BAND tall and on it CORONET_POINTS points,
## tall and short in turn, standing straight up so none reaches past the lip.
static func _coronet(m: LowPolyMesh, dome_base: float) -> void:
	var inner := _gold_ring_outer(10) + 0.01
	m.lathe(PackedVector2Array([
		Vector2(CORONET_OUTER, 0), Vector2(CORONET_OUTER, CORONET_BAND), Vector2(inner, CORONET_BAND), Vector2(inner, 0),
	]), 24, Vector3(0, dome_base, 0), Parts.GOLD_ROUND)
	var middle := CORONET_OUTER - CORONET_POINT - 0.005
	for k: int in CORONET_POINTS:
		var degrees := 360.0 * (k + 0.5) / CORONET_POINTS
		var tall := CORONET_TALL if k % 2 == 0 else CORONET_TALL * 0.6
		m.prism(CORONET_POINT, 0.0, tall, 4, Parts.around(middle, degrees, dome_base + CORONET_BAND - 0.02),
			Parts.GOLD_TRIM, Vector3(0, 45.0 - degrees, 0))


## How far the L10 coronet reaches from the tower's axis: the farthest of its built vertices, every
## face kept, so a point leaning out past the lip is caught.
static func _coronet_reach() -> float:
	var m := LowPolyMesh.new()
	m.upright = false
	_coronet(m, 0.0)
	var reach := 0.0
	var vertices: PackedVector3Array = m.to_arrays()[Mesh.ARRAY_VERTEX]
	for vertex: Vector3 in vertices:
		reach = maxf(reach, Vector2(vertex.x, vertex.z).length())
	return reach


## A sentry (L10), the Command Center's own security bot, at SENTRY_SCALE of the guard's size
## (Parts.escort_guard, whose surfaces it wears): pacing the tower's face `radius` out and
## `height` up (its middle), facing out, swinging `swing` degrees either way of SENTRY_FACING about
## the tower's axis over `period` seconds on `phase`. A chunky cream hull body wider than tall
## under a gold lip, one wide red visor over a dark chest plate, two gunmetal pods on its
## shoulders with cyan tips and a cyan thruster skirt under it, every part bobbing together.
static func _sentry(p: Parts, radius: float, height: float, swing: float, period: float, phase: float) -> void:
	var s := p.moving(Vector3(0, height, 0), Motion.swing(Vector3.UP, swing, period, phase))
	var z := SENTRY_SCALE
	var at := Parts.around(radius, SENTRY_FACING, 0.0)
	var heading := Vector3(0, rad_to_deg(atan2(at.x, at.z)), 0)
	var front := func(offset: Vector3) -> Vector3: return at + LowPolyMesh.turn(offset * z, heading)
	s.box_chamfered(Vector3(0.36, 0.18, 0.26) * z, 0.05 * z, front.call(Vector3(0, -0.09, 0)), Parts.GUARD_ARMOUR, heading)
	s.box_chamfered(Vector3(0.38, 0.035, 0.28) * z, 0.012 * z, front.call(Vector3(0, -0.09, 0)), Parts.GUARD_LIP, heading)
	s.box_chamfered(Vector3(0.22, 0.075, 0.03) * z, 0.012 * z, front.call(Vector3(0, -0.05, 0.13)), Parts.GUARD_CHEST, heading)
	s.box_chamfered(Vector3(0.3, 0.05, 0.03) * z, 0.01 * z, front.call(Vector3(0, 0.03, 0.13)), Parts.GUARD_VISOR, heading)
	for side: float in [-1.0, 1.0]:
		s.box_chamfered(Vector3(0.08, 0.08, 0.2) * z, 0.02 * z, front.call(Vector3(side * 0.21, 0, 0.05)), Parts.GUARD_GUNMETAL,
			heading)
		s.disc(0.026 * z, 8, front.call(Vector3(side * 0.21, 0.04, 0.151)), Parts.GUARD_GLOW, heading + Vector3(90, 0, 0))
	s.box_chamfered(Vector3(0.39, 0.035, 0.29) * z, 0.01 * z, front.call(Vector3(0, -0.125, 0)), Parts.GUARD_GLOW, heading)


## The radius of the tower's storeys at `level` (from L6; WIDE_STOREY_RADIUS from WIDE_LEVEL).
static func _storey_radius(level: int) -> float:
	return WIDE_STOREY_RADIUS if level >= WIDE_LEVEL else STOREY_RADIUS


## The outer radius of the dome's gold ring at `level`.
static func _gold_ring_outer(level: int) -> float:
	var scale: float = DOME_SCALES[level - 1]
	return DOME_RADIUS * scale + GOLD_RING_GAP + GOLD_RING_SECTION * scale


## How the dome sits on what it rides at `level`: x the dome's outer radius with its gold ring, y
## the L8 hovering ring's outer radius (at L10 the coronet's in its place, measured from its built
## vertices, _coronet_reach; 0 below L8), z the outer radius of the storey under them (to L5 the
## drum's lip, from L6 the top storey's gold lip). The dome caps the tower: neither x nor y passes z
## (the model_gallery scenario checks it).
static func dome_fit(level: int) -> Vector3:
	var hover := 0.0
	if level >= 10:
		hover = _coronet_reach()
	elif level >= 8:
		hover = _gold_ring_outer(level) + HOVER_GAP + HOVER_WIDTH
	var under := DRUM_RADIUS + 0.05 if level < 6 else _storey_radius(level) + STOREY_LIP
	return Vector3(_gold_ring_outer(level), hover, under)


## The hangar door facing the camera: a block off the drum with a roll-up door framed in
## hazard stripes, and a hazard-striped apron in the deck's corner before it.
static func _hangar_door(m: LowPolyMesh, gold: bool, wide: bool) -> void:
	var yaw := Vector3(0, 90.0 - DOOR_FACING, 0)
	var block := Parts.around(1.3 if wide else 1.1, DOOR_FACING, DECK)
	m.box_chamfered(Vector3(0.8, 0.75, 0.7), 0.06, block, Parts.HULL_LIGHT, yaw)
	m.box_chamfered(Vector3(0.86, 0.06, 0.76), 0.03, block + Vector3(0, 0.75, 0), Parts.GOLD_TRIM if gold else Parts.HULL_MID, yaw)
	var front := block + LowPolyMesh.turn(Vector3(0, 0, 0.35), yaw)
	m.box(Vector3(0.52, 0.5, 0.04), front, DOOR, yaw)
	# The posts stop under the lintel, so their faces never share its plane.
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(0.1, 0.52, 0.06), front + LowPolyMesh.turn(Vector3(side * 0.31, 0, 0), yaw), Parts.HAZARD, yaw)
	m.box(Vector3(0.72, 0.08, 0.06), front + Vector3(0, 0.52, 0), Parts.HAZARD, yaw)
	# Four warning lamps over the lintel, chasing across it.
	for k: int in 4:
		m.box(Vector3(0.09, 0.06, 0.05), front + LowPolyMesh.turn(Vector3(-0.24 + 0.16 * k, 0.62, 0.0), yaw),
			DOOR_LAMP.phased(k / 4.0), yaw)
	var corner := (WIDE_UPPER_STEP if wide else UPPER_STEP) * 0.5
	m.box(Vector3(0.3, 0.012, 0.3), Vector3(corner - 0.15, DECK + 0.01, corner - 0.15), Parts.HAZARD)


## The hologram over the dome from L3: a projector lens on the apex cap, a globe of the base's
## own planet floating over it, and a ring round the globe, tilted, turning as a moving part,
## both bobbing together. At L5 the beacon spire runs up through the globe as its axis. L7 puts
## three moons on the ring's plane and L9 a station further out, in core gold, turning with it.
static func _hologram(p: Parts, m: LowPolyMesh, apex: float, level: int) -> void:
	m.disc(0.15, 16, Vector3(0, apex + 0.051, 0), PROJECTOR)
	var centre := Vector3(0, apex + HOLO_LIFT, 0)
	m.orb(HOLO_RADIUS, 16, 5, centre, HOLO_GLOBE)
	m.orb(HOLO_RADIUS * 0.45, 12, 5, centre, HOLO_CORE)
	var ring := p.moving(centre, Motion.spin(Vector3.UP, HOLO_RING_RATE))
	ring.lathe(PackedVector2Array([Vector2(HOLO_RADIUS + 0.16, 0), Vector2(HOLO_RADIUS + 0.08, 0)]), 24, Vector3.ZERO,
		HOLO_RING, HOLO_TILT)
	if level >= 7:
		for k: int in 3:
			ring.orb(0.075, 10, 4, LowPolyMesh.turn(Parts.around(HOLO_RADIUS + 0.3, 120.0 * k, 0.0), HOLO_TILT), HOLO_RING)
	if level >= 9:
		# The station: a core in a flat ring with a solar panel either side.
		var at := LowPolyMesh.turn(Parts.around(HOLO_RADIUS + 0.46, 60.0, 0.0), HOLO_TILT)
		ring.orb(0.05, 8, 4, at, HOLO_STATION)
		ring.ring(0.07, 0.11, 0.02, 12, at - LowPolyMesh.turn(Vector3(0, 0.01, 0), HOLO_TILT), HOLO_STATION, HOLO_TILT)
		for side: float in [-1.0, 1.0]:
			ring.box(Vector3(0.12, 0.012, 0.06), at + LowPolyMesh.turn(Vector3(side * 0.18, -0.006, 0), HOLO_TILT), HOLO_STATION,
				HOLO_TILT)


## The beacon spire from L5: a tapered mast 1.0 above the dome's apex, gold from the Gold tier, a
## collar at its foot (a chunkier chrome one from L7), a pulsing orb clear of the hologram's globe;
## it runs up through the globe as its axis. From L8 it grows on an obsidian shaft whose upper
## half is veins, a gold ring at the joint, its beacon at 5.53 (L8) and 6.34 (L9); at L10 it ends in
## a gold crown of six prongs round a glowing antimatter orb, a hologram beam rising from it.
static func _spire(m: LowPolyMesh, apex: float, level: int, tier: int) -> void:
	var spire := Parts.GOLD_ROUND if tier >= Parts.Tier.GOLD else Parts.HULL_MID_ROUND
	var collar := Parts.CHROME_ROUND if tier >= Parts.Tier.CHROME else spire
	if level < 8:
		m.prism(0.075, 0.03, 0.9, 16, Vector3(0, apex + 0.05, 0), spire)
		if level >= 7:
			Parts.torus(m, 0.1, 0.045, 12, 6, Vector3(0, apex + 0.06, 0), collar)
		else:
			Parts.torus(m, 0.08, 0.03, 12, 6, Vector3(0, apex + 0.1, 0), spire)
		m.orb(0.09, 12, 6, Vector3(0, apex + 0.93, 0), BEACON)
		return
	var top := apex + (1.49 if level == 8 else (1.79 if level == 9 else 1.2))
	var joint := apex + 0.75
	m.prism(0.1, 0.075, joint - apex - 0.05, 16, Vector3(0, apex + 0.05, 0), _armour(tier, true))
	m.prism(0.075, 0.045, top - joint, 16, Vector3(0, joint, 0), _strip(tier))
	Parts.torus(m, 0.1, 0.045, 12, 6, Vector3(0, apex + 0.06, 0), collar)
	Parts.torus(m, 0.08, 0.03, 12, 6, Vector3(0, joint - 0.03, 0), spire)
	if level < 10:
		m.orb(0.09, 12, 6, Vector3(0, top, 0), BEACON)
		return
	# The crown's core twice the old bead's size, cupped in fatter prongs.
	m.ring(0.07, 0.2, 0.08, 16, Vector3(0, top - 0.04, 0), spire)
	for k: int in 6:
		var degrees := 60.0 * k
		m.cone(0.06, 0.36, 8, Parts.around(0.16, degrees, top), spire, Parts.facing(Parts.around(0.35, degrees, 1.0)))
	m.orb(0.22, 12, 6, Vector3(0, top + 0.24, 0), CROWN_CORE)
	m.prism(0.1, 0.16, 0.42, 16, Vector3(0, top + 0.44, 0), BEAM)


## The drum, `radius` round and `height` tall on `y` (to L5 on the deck; from L6 floor C): a
## flared skirt, a `wall` with a band (gold, or hull mid; on floor C only where `gold`, capping its
## lip) and rows of windows (two on the full drum, one on floor C) between pilasters (where
## `pilasters`: the buttresses take their place from BUTTRESS_LEVEL), a lip, its roof closed in to
## `inner` (what stands on it). The tall drum (from TALL_LEVEL) carries a broad lit band round its
## new storey, over the windows.
static func _drum(m: LowPolyMesh, radius: float, y: float, height: float, inner: float, gold: bool, wall: Surf,
		pilasters: bool) -> void:
	m.lathe(PackedVector2Array([
		Vector2(radius + 0.12, 0), Vector2(radius + 0.05, 0.14), Vector2(radius, 0.17),
		Vector2(radius, height - 0.06), Vector2(radius + 0.05, height - 0.04),
		Vector2(radius + 0.05, height), Vector2(inner, height),
	]), 24, Vector3(0, y, 0), wall)
	# The full drum's band runs between its rows of windows, 0.12 tall: gold on a part, not a line;
	# floor C's caps its lip.
	var full := height > DRUM_HEIGHT - 0.01
	var band := 0.03 if full else 0.06
	if full or gold:
		m.lathe(PackedVector2Array([Vector2(radius + band, 0), Vector2(radius + band, 0.12 if full else 0.07)]), 24,
			Vector3(0, y + (0.62 if full else height - 0.05), 0), Parts.GOLD_ROUND if gold else Parts.HULL_MID_ROUND)
	if height > TALL_DRUM - 0.01:
		m.lathe(PackedVector2Array([Vector2(radius + 0.015, 0), Vector2(radius + 0.015, LIT_BAND)]), 24,
			Vector3(0, y + DRUM_HEIGHT + 0.04, 0), GLOW)
	if pilasters:
		for degrees: float in PILASTERS:
			m.box_chamfered(Vector3(0.2, height - 0.12, 0.16), 0.04, Parts.around(radius + 0.02, degrees, y + 0.06),
				Parts.HULL_MID, Vector3(0, 90.0 - degrees, 0))
	var rows := [0.36, 0.82] if full else [height - 0.27]
	for row: float in rows:
		for k: int in 8:
			var degrees := 22.5 + 45.0 * k
			m.box(Vector3(0.2, 0.16, 0.04), Parts.around(radius - 0.01, degrees, y + row), WINDOW, Vector3(0, 90.0 - degrees, 0))


## A storey `height` tall on `y`, `radius` round: from L6 each of the tower's under the dome, and
## floors B and D under the tower. A drum of `armour` with a flared foot and a `lip` 0.12 tall, and
## round its middle one bold `band` (TOWER_BAND tall, or as tall as the storey leaves) or, where
## `band` is WINDOW, a row of windows; none where it is null. Its roof runs in from the lip to
## `inner`, under the dome or what stands on it.
static func _storey(m: LowPolyMesh, y: float, height: float, radius: float, inner: float, armour: Surf, lip: Surf,
		band: Surf) -> void:
	var r := radius
	m.lathe(PackedVector2Array([Vector2(r + 0.04, 0), Vector2(r, 0.06), Vector2(r, height - 0.14)]), 24, Vector3(0, y, 0), armour)
	m.lathe(PackedVector2Array([
		Vector2(r, height - 0.14), Vector2(r + STOREY_LIP, height - 0.12), Vector2(r + STOREY_LIP, height), Vector2(inner, height),
	]), 24, Vector3(0, y, 0), lip)
	if band == null:
		return
	var middle := y + (height - 0.08) * 0.5
	if band == WINDOW:
		for k: int in 8:
			var degrees := 22.5 + 45.0 * k
			m.box(Vector3(0.24, 0.2, 0.04), Parts.around(r - 0.01, degrees, middle - 0.1), WINDOW, Vector3(0, 90.0 - degrees, 0))
		return
	var tall := minf(TOWER_BAND, height - 0.22)
	m.lathe(PackedVector2Array([Vector2(r + 0.015, 0), Vector2(r + 0.015, tall)]), 24, Vector3(0, middle - tall * 0.5, 0), band)


## The antimatter core's band at the tower's foot (L10), CORE_BAND tall on `y`: the core glowing
## violet and pulsing behind a hologram glass band, between gold rims, with eight gold mullions.
static func _core_band(m: LowPolyMesh, y: float, r: float) -> void:
	var at := Vector3(0, y, 0)
	# The core's wall only: the storeys above and below bury its caps.
	m.lathe(PackedVector2Array([Vector2(r - 0.06, 0), Vector2(r - 0.06, CORE_BAND)]), 24, at, Parts.CORE_GLOW)
	m.lathe(PackedVector2Array([Vector2(r + 0.01, 0.04), Vector2(r + 0.01, CORE_BAND - 0.04)]), 24, at, CORE_GLASS_BAND)
	for rim: float in [0.0, CORE_BAND - 0.05]:
		m.lathe(PackedVector2Array([Vector2(r + 0.04, 0), Vector2(r + 0.04, 0.05), Vector2(r - 0.06, 0.05)]), 24, at + Vector3(0, rim, 0),
			Parts.GOLD_ROUND)
	# The mullions run between the rims, their tops inside the top rim.
	for k: int in 8:
		var degrees := 45.0 * k
		m.box(Vector3(0.07, CORE_BAND - 0.03, 0.07), Parts.around(r + 0.01, degrees, y), Parts.GOLD_TRIM,
			Vector3(0, 90.0 - degrees, 0))


## The tower's and the wing caps' armour by tier: obsidian from the Obsidian tier, chrome at the
## Chrome tier, hull below it (no level that adds it is below Chrome).
static func _armour(tier: int, smooth: bool) -> Surf:
	if tier >= Parts.Tier.OBSIDIAN:
		return Parts.OBSIDIAN_ROUND if smooth else Parts.OBSIDIAN
	if tier >= Parts.Tier.CHROME:
		return Parts.CHROME_ROUND if smooth else Parts.CHROME
	return Parts.HULL_MID_ROUND if smooth else Parts.HULL_MID


## The light strips up the armour by tier: violet veins from the Obsidian tier, cyan below it.
static func _strip(tier: int) -> Surf:
	return Parts.VEINS if tier >= Parts.Tier.OBSIDIAN else Parts.CYAN_STRIP


## The band round the tower's lower storey by tier: windows at Chrome, a broad violet vein band at
## Obsidian, gold filigree at the Crown.
static func _tower_band(tier: int) -> Surf:
	if tier >= Parts.Tier.CROWN:
		return Parts.FILIGREE
	if tier >= Parts.Tier.OBSIDIAN:
		return Parts.VEINS
	return WINDOW


## The podium the tower stands on from L6 (floors A to D): bright under the tower's armour, chrome
## from the Chrome tier.
static func _podium(tier: int) -> Surf:
	return Parts.CHROME_ROUND if tier >= Parts.Tier.CHROME else Parts.HULL_LIGHT_ROUND


## The four buttresses cladding the drum at its pilasters from BUTTRESS_LEVEL, the containment
## ring running through them: chamfered hull-light columns from the deck to just over the drum's
## lip (`height` tall), each capped in a glowing block.
static func _buttresses(m: LowPolyMesh, height: float) -> void:
	for degrees: float in PILASTERS:
		var yaw := Vector3(0, 90.0 - degrees, 0)
		var foot := Parts.around(DRUM_RADIUS + BUTTRESS.z * 0.5 - 0.06, degrees, DECK)
		m.box_chamfered(Vector3(BUTTRESS.x, height + 0.06, BUTTRESS.z), 0.05, foot, Parts.HULL_LIGHT, yaw)
		m.box_chamfered(Vector3(BUTTRESS.x + 0.04, 0.1, BUTTRESS.z + 0.04), 0.03, foot + Vector3(0, height + 0.06, 0), GLOW, yaw)


## A wing module flanking the drum: a chamfered block 0.96 long reaching out to the deck's
## corner, its long side to the camera with a row of windows and a vent on its roof; from the
## Gold tier a gold cap on its roof. From L4 a sensor mast (tapered) stands on its far end; from
## L6 an armoured cap clads that end (_wing_cap).
static func _wing(m: LowPolyMesh, degrees: float, level: int, tier: int) -> void:
	var gold := tier >= Parts.Tier.GOLD
	var yaw := Vector3(0, 90.0 - DOOR_FACING, 0)
	var wide := level >= WIDE_LEVEL
	var block := Parts.around(1.25 if wide else 1.1, degrees, DECK)
	m.box_chamfered(Vector3(0.96, WING_HEIGHT, 0.7), 0.07, block, Parts.HULL_LIGHT, yaw)
	# A broad lit window band along its face to the camera, the wing's mark at the play camera.
	m.box(Vector3(0.8, 0.22, 0.04), block + LowPolyMesh.turn(Vector3(0, 0.58, 0.35), yaw), WINDOW, yaw)
	if not wide:
		# From WIDE_LEVEL floor A covers it.
		m.box(Vector3(0.74, 0.06, 0.04), block + LowPolyMesh.turn(Vector3(0, 0.26, 0.35), yaw), SCREENS, yaw)
	var roof := block + Vector3(0, WING_HEIGHT, 0)
	# Its roof's slab: core glass, a skylight, to the Gold tier's gold.
	# At L10 its end stops inside the cap's filigree band, which would share its face.
	m.box_chamfered(Vector3(0.98 if level >= 10 else 1.0, 0.1, 0.74), 0.03, block + Vector3(0, WING_HEIGHT - 0.08, 0),
		Parts.GOLD_TRIM if gold else Parts.GLASS, yaw)
	m.box_chamfered(Vector3(0.44, 0.08, 0.36), 0.02, roof, ROOF_VENT, yaw)
	if level >= 4:
		var foot := Parts.around(1.6 if wide else 1.45, degrees, roof.y)
		var height := MAST_TOP_CROWN - foot.y if level >= 10 else 1.1
		Parts.tapered_mast(m, foot, height, Parts.HULL_LIGHT_ROUND, 0.07,
			(GOLD_MAST_LAMP if gold else MAST_LAMP).phased(fposmod(0.25 + degrees / 360.0, 1.0)))
	if level >= 6:
		_wing_cap(m, block, degrees, yaw, level, tier)


## The armoured cap over a wing's outer end from L6 (`block` the wing's foot, `yaw` its turn): a
## block of the tier's armour, the mast rising through it, a light strip up its face; from L8 a
## crystal inlaid over the strip and three crystal shards on its top; at L10 gold filigree round
## its top and along the wing's front edge, and a filigree banner with a glowing antimatter emblem
## on a pole on the cap.
static func _wing_cap(m: LowPolyMesh, block: Vector3, degrees: float, yaw: Vector3, level: int, tier: int) -> void:
	# The wing's local +X runs outward on one wing and inward on the other.
	var out := signf(LowPolyMesh.turn(Vector3.RIGHT, yaw).dot(Parts.around(1.0, degrees, 0.0)))
	var cap := block + LowPolyMesh.turn(Vector3(out * 0.33, 0, 0), yaw)
	m.box_chamfered(Vector3(0.32, WING_CAP, 0.76), 0.06, cap, _armour(tier, false), yaw)
	var face := cap + LowPolyMesh.turn(Vector3(0, 0, 0.38), yaw)
	m.box(Vector3(0.08, 0.36, 0.04), face + Vector3(0, 0.08, 0), _strip(tier), yaw)
	if level >= 8:
		m.prism(0.13, 0.13, 0.04, 4, face + Vector3(0, 0.6, 0), INLAY, Vector3(90, yaw.y, 0))
		# Three crystal shards growing from the cap's top behind the mast, leaning outward.
		var lean := Parts.facing(LowPolyMesh.turn(Vector3(out * 0.3, 1, 0), yaw))
		for k: int in 3:
			var shard := cap + LowPolyMesh.turn(Vector3(out * (0.04 + 0.08 * k), WING_CAP, -0.28 + 0.1 * k), yaw)
			m.cone(0.05, 0.22 - 0.05 * absf(k - 1), 8, shard, INLAY.phased(k / 3.0), lean)
	if level >= 10:
		m.box(Vector3(0.34, 0.12, 0.78), cap + Vector3(0, WING_CAP - 0.2, 0), Parts.FILIGREE, yaw)
		var pole := cap + LowPolyMesh.turn(Vector3(out * 0.08, WING_CAP, 0.2), yaw)
		m.prism(Parts.LAMP_POLE_WIDTH * 0.5, Parts.LAMP_POLE_WIDTH * 0.5, 0.75, 8, pole, Parts.LAMP_POLE)
		m.orb(0.045, 8, 4, pole + Vector3(0, 0.77, 0), Parts.GOLD_ROUND)
		var flag := pole + LowPolyMesh.turn(Vector3(-out * 0.15, 0.3, 0), yaw)
		m.box(Vector3(0.26, 0.4, 0.025), flag, Parts.FILIGREE, yaw)
		m.prism(0.07, 0.07, 0.02, 12, flag + LowPolyMesh.turn(Vector3(0, 0.2, 0.0125), yaw), Parts.CORE_GLOW,
			Vector3(90, yaw.y, 0))


## The second comms dish from L6, two thirds the size, on a dish post on the WING_DISH wing's cap
## behind its mast, its turntable at 2.1, under the grown dome's gold ring, turning the other way;
## at L10, where the sentries take the moving parts, built into the body and aimed at the
## camera: its top (about 2.5) stays under the low sentry's skirt (about 2.7 at rest).
static func _wing_dish(p: Parts, gold: bool, wide: bool) -> void:
	var m := p.body
	var yaw := Vector3(0, 90.0 - DOOR_FACING, 0)
	var foot := Parts.around(1.65 if wide else 1.5, WING_DISH, DECK + WING_CAP) + LowPolyMesh.turn(Vector3(0, 0, -WING_DISH_BACK), yaw)
	var turntable := Parts.dish_post(m, foot, 2.1 - foot.y, Parts.CHROME, yaw.y)
	if p.tier >= Parts.Tier.CROWN:
		_comms_dish(m, gold, 0.65, turntable, WING_DISH_AIM)
	else:
		_comms_dish(p.moving(turntable, Motion.spin(Vector3.UP, -Parts.DISH_RATE)), gold, 0.65)


## The ring of rooms round the drum's foot, `radius` round (from L6 grown into floor A): a low
## round `wall` with a band of screens and a chamfered roof edge, its roof closed in to `inner`, the
## door and wings (and to L5 the masts and pylon) rising through it; a gold band (hull mid below the
## Gold tier) round its top where `rim` (not as floor A, whose podium has one gold rim, at its top).
static func _rooms(m: LowPolyMesh, gold: bool, radius: float, inner: float, wall: Surf, rim: bool = true) -> void:
	var profile := PackedVector2Array([
		Vector2(radius, 0), Vector2(radius, ROOMS_HEIGHT - 0.06), Vector2(radius - 0.06, ROOMS_HEIGHT),
	])
	# The roof runs in to `inner`, unless the floor above stands on its edge (WIDE_FLOOR_RADII's A and B).
	if not is_equal_approx(inner, radius - 0.06):
		profile.append(Vector2(inner, ROOMS_HEIGHT))
	m.lathe(profile, 24, Vector3(0, DECK, 0), wall)
	m.lathe(PackedVector2Array([Vector2(radius + 0.01, 0), Vector2(radius + 0.01, 0.18)]), 24,
		Vector3(0, DECK + 0.2, 0), SCREENS)
	if rim:
		m.lathe(PackedVector2Array([Vector2(radius + 0.03, 0), Vector2(radius + 0.03, 0.1)]), 24,
			Vector3(0, DECK + ROOMS_HEIGHT - 0.16, 0), Parts.GOLD_ROUND if gold else Parts.HULL_MID_ROUND)


## The comms dish on its turntable, tilted up, with a glowing feed horn; it turns round the pylon.
## `size` scales it (the L6 wing dish's); `at` and `yaw` (degrees) place and aim it when it is
## built into the body (the L10 wing dish's).
static func _comms_dish(s: LowPolyMesh, gold: bool, size: float = 1.0, at: Vector3 = Vector3.ZERO,
		yaw: float = 0.0) -> void:
	var turn := Vector3(0, yaw, 0)
	s.prism(0.16 * size, 0.14 * size, 0.08 * size, 16, at, Parts.HULL_DARK_ROUND)
	s.box_chamfered(Vector3(0.1, 0.22, 0.14) * size, 0.03 * size, at + Vector3(0, 0.06, 0) * size, Parts.HULL_DARK, turn)
	var tilt := Vector3(-35, yaw, 0)
	var bowl := at + LowPolyMesh.turn(Vector3(0, 0.22, 0.04) * size, turn)
	Parts.dish(s, 0.46 * size, 0.18 * size, bowl, Parts.GOLD_ROUND if gold else Parts.HULL_LIGHT_ROUND, tilt)
	var axis := LowPolyMesh.turn(Vector3.UP, tilt)
	s.strut(bowl + axis * 0.05 * size, bowl + axis * 0.38 * size, 0.04 * size, Parts.ROD)
	s.orb(0.06 * size, 12, 6, bowl + axis * 0.4 * size, GOLD_GLOW if gold else GLOW)


static func build_scaffold(p: Parts, size: int) -> void:
	var m := p.body
	var n := float(size)
	var half := 0.4 * n
	m.box(Vector3(0.9 * n, 0.12, 0.9 * n), Vector3.ZERO, Parts.surf("hull_dark"))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		m.box(Vector3(0.12, 1.0, 0.12), Vector3(corner.x * half, 0.12, corner.y * half), Parts.surf("hazard"))
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(0.9 * n, 0.1, 0.1), Vector3(0, 1.05, side * half), Parts.surf("hazard"))
		m.box(Vector3(0.1, 0.1, 0.9 * n), Vector3(side * half, 0.95, 0), Parts.surf("hazard"))
	m.strut(Vector3(-half, 0.12, half), Vector3(half, 1.05, half), 0.08, Parts.surf("hazard"))


## Unknown types: a hull block with a hazard stripe.
static func build_generic(p: Parts, size: int) -> void:
	var n := float(size)
	p.body.box(Vector3(0.8 * n, 0.8, 0.8 * n), Vector3.ZERO, Parts.surf("hull_light"))
	p.body.box(Vector3(0.82 * n, 0.14, 0.82 * n), Vector3(0, 0.45, 0), Parts.surf("hazard"))
