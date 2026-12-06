extends RefCounted
## Models of the army buildings, in the comic style (docs/reference/art-style.md): hull-light
## halls and towers on concrete pads, army orange on one or two surfaces and in one glow,
## gunmetal machinery, gold trim from the Gold tier (Parts.tier). They move (docs/reference/art-style.md,
## **Animation**): surface effects on the lamps, glows, screens, goo, sparks and smoke, and moving
## parts (Parts.moving) for the hangar door, the cranes, the press arms, the dishes, the telescope,
## the stirrer, the hologram cadet, the simulator's gimbal rings, the searchlight and, from the
## Obsidian tier, the rings hovering round the lab's hologram, over the foundry's big vat and round
## the beacon's tower.
##
## The Hangar, the Cadet Academy, the Fabricator and the Research Lab have ten levels, the Heavy
## Fabricator and the Nanite Foundry eight, the Drydock and the Alliance Beacon seven, through the
## higher tiers (docs/reference/art-style.md, **Tiers**): chrome with cyan strips, then obsidian
## veined violet with crystal inlays and a hovering ring, then gold filigree over the obsidian and
## the antimatter core glowing; at the top levels the hangar's marshaller bot and the drydock's
## welder bots, robots of their own, are among the moving parts. The army's orange stays its
## accent through them, and the foundry's goo stays green. The surfaces follow the tier
## (_plating, _strip, _glow, _trim), the parts the level.
##
## BuildingModels calls one static build_<type>(p: Parts, level: int) per type. Each builds
## its level as a run of additions (`if level >= 3:` adds the second bay), so the levels of a
## type read as one building growing.

## The army's surfaces: its orange accent and glow, the round and armoured hulls.
static var ORANGE := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.ARMY)
static var ORANGE_ROUND := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.ARMY, 1.0, Surf.LIT, true)
static var GLOW := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ARMY, 1.0, Surf.UNLIT, true)
static var HULL_ROUND := Surf.make(MaterialKit.Layer.HULL, MaterialKit.HULL_LIGHT, 1.0, Surf.LIT, true)
static var MID_ROUND := Surf.make(MaterialKit.Layer.HULL, MaterialKit.HULL_MID, 1.0, Surf.LIT, true)
static var ARMOUR := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.HULL_MID)
static var ARMOUR_ROUND := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.HULL_MID, 1.0, Surf.LIT, true)
static var PLATE_LIGHT := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.HULL_LIGHT)
static var DARK_PLATE := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.HULL_DARK)
static var GOLD_ROUND := Surf.make(MaterialKit.Layer.FLAT, MaterialKit.CORE_GOLD, 1.0, Surf.GLOSSY, true)
static var PIPE := Surf.make(MaterialKit.Layer.PIPE, MaterialKit.GUNMETAL, 2.0, Surf.LIT, true)
static var VENT := Surf.make(MaterialKit.Layer.VENT, MaterialKit.HULL_MID)
static var ROLLER := Surf.make(MaterialKit.Layer.VENT, MaterialKit.ARMY, 2.0)
static var BELT := Surf.make(MaterialKit.Layer.VENT, MaterialKit.HULL_DARK, 3.0)
## A screen showing nanite goo, its rows scrolling.
static var GOO_SCREEN := Surf.make(MaterialKit.Layer.SCREEN, MaterialKit.NANITE_GREEN, 1.0, Surf.FLOW, false,
	true, 0.7)

## The animated surfaces (docs/reference/art-style.md, **Animation**). Lamps that chase, sparks
## that flicker apart and puffs that bob out of step take their phases through phased().
## The army glow pulsing (furnace mouths, reactors, engines) and blinking (lamps).
static var GLOW_PULSE := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ARMY, 1.0, Surf.UNLIT | Surf.PULSE,
	true)
static var LAMP := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ARMY, 1.0, Surf.UNLIT | Surf.BLINK, true)
static var HOT_PULSE := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.HAZARD, 1.0, Surf.UNLIT | Surf.PULSE)
## Molten metal running out along V, at two speeds.
static var POUR := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ARMY, 1.0, Surf.UNLIT | Surf.FLOW, false, true,
	0.7)
static var HOT_POUR := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.HAZARD, 1.0, Surf.UNLIT | Surf.FLOW, false,
	true, 0.8)
## Sparks: flickering, and flickering and shaking off a welder.
static var SPARK := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.HAZARD, 1.0, Surf.UNLIT | Surf.FLICKER)
static var SPARK_ARC := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.HAZARD, 1.0,
	Surf.UNLIT | Surf.FLICKER | Surf.JITTER)
static var WELD_BLINK := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ENERGY, 1.0, Surf.UNLIT | Surf.BLINK,
	true)
## A screen whose rows scroll; phased() sets its speed.
static var SCREEN_FLOW := Surf.make(MaterialKit.Layer.SCREEN, MaterialKit.CORE_GLASS, 1.0, Surf.FLOW)
## The lit hangar inside an opening door: an orange glow, its stripes rising.
static var INTERIOR := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ARMY, 2.0, Surf.UNLIT | Surf.FLOW, false,
	false, 0.35)
## Goo lapping round behind glass (phased() sets its speed), goo swirling and pulsing in an open
## vat, its bubbles, the bright meniscus at its surface, and the pipes carrying it along.
static var GOO_FLOW := Surf.make(MaterialKit.Layer.GLASS, MaterialKit.NANITE_GREEN, 1.0,
	Surf.UNLIT | Surf.FLOW_U, true, true, 0.55)
static var GOO_SWIRL := Surf.make(MaterialKit.Layer.GLASS, MaterialKit.NANITE_GREEN, 1.0,
	Surf.UNLIT | Surf.FLOW_U | Surf.PULSE, false, true, 0.65)
## A bubble is nearly white with a hint of the goo's green, so it shows against the goo: a
## hologram rising through it and fading; too small for an outline.
static var BUBBLE := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.NANITE_GREEN.lerp(Color.WHITE, 0.85), 1.0,
	Surf.HOLO | Surf.RISE, true, false)
## RISE's sideways drift over a whole climb, in world units: RISE_DRIFT in effects.gdshaderinc.
const RISE_DRIFT := Vector3(0.12, 0.0, 0.08)
## The meniscus is the goo's green half way to white, steady: too thin for an outline.
static var MENISCUS := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.NANITE_GREEN.lerp(Color.WHITE, 0.5), 1.0,
	Surf.UNLIT, true, false)
static var PIPE_FLOW := Surf.make(MaterialKit.Layer.PIPE, MaterialKit.HULL_MID, 2.0, Surf.FLOW, true, true,
	0.3)
## Glass glowing on a pulse: the hangar's control cab, the fabricator's roof windows.
static var CAB_GLASS := Surf.make(MaterialKit.Layer.GLASS, MaterialKit.CORE_GLASS, 1.0,
	Surf.GLOSSY | Surf.PULSE, true)
static var WINDOW_GLOW := Surf.make(MaterialKit.Layer.GLASS, MaterialKit.ARMY, 1.0, Surf.UNLIT | Surf.PULSE)
## Holograms, and the beacon's floating emitter and spike.
static var HOLOGRAM := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ENERGY, 1.0, Surf.HOLO | Surf.BOB, true)
static var HOLO_HULL := Surf.make(MaterialKit.Layer.HULL, MaterialKit.ENERGY, 1.0, Surf.HOLO, true)
static var ORB_BOB := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ARMY, 1.0,
	Surf.UNLIT | Surf.PULSE | Surf.BOB, true)
static var GOLD_BOB := Surf.make(MaterialKit.Layer.FLAT, MaterialKit.CORE_GOLD, 1.0, Surf.GLOSSY | Surf.BOB,
	true)
static var GUNMETAL_BOB := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.GUNMETAL, 1.0, Surf.BOB, true)
## The academy's searchlight's lens and beam.
static var SEARCH_LENS := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.HAZARD, 1.0, Surf.UNLIT | Surf.PULSE, true)
static var SEARCH_BEAM := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.HAZARD, 1.0, Surf.HOLO, true)
## The high tiers' own (docs/reference/art-style.md, **Tiers**), beside the shared ones on Parts.
## The hangar's, shared by the others: a cyan lamp blinking in a chase; the violet glow of an
## obsidian level, a rib pulsing; crystal inlays and shards pulsing; gold filigree smooth shaded,
## for rings; a violet hologram; an obsidian ring hovering on BOB with its violet rim, on one phase
## so they bob together.
static var CYAN_LAMP := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ENERGY, 1.0, Surf.UNLIT | Surf.BLINK, true)
static var VIOLET_RIB := Surf.make(MaterialKit.Layer.GLOW, Parts.CORE_GLOW_TINT, 1.0, Surf.UNLIT | Surf.PULSE, true)
static var INLAY := Surf.make(MaterialKit.Layer.CRYSTAL, MaterialKit.CRYSTAL, 1.0, Surf.UNLIT | Surf.PULSE)
static var FILIGREE_ROUND := Surf.make(MaterialKit.Layer.BANDS, MaterialKit.CORE_GOLD, 2.0, Surf.GLOSSY, true)
static var HOLO_VIOLET := Surf.make(MaterialKit.Layer.GLOW, Parts.CORE_GLOW_TINT, 1.0, Surf.HOLO | Surf.BOB, true)
static var HOVER := Surf.make(MaterialKit.Layer.OBSIDIAN, Parts.OBSIDIAN_TINT, 1.0, Surf.GLOSSY | Surf.BOB, true, true, 0.6)
static var HOVER_RIM := Surf.make(MaterialKit.Layer.GLOW, Parts.CORE_GLOW_TINT, 1.0, Surf.UNLIT | Surf.PULSE | Surf.BOB, true,
	true, 0.6)
## The antimatter core where it must read from across the base (the Hangar's crests, the
## Academy's band and halo, the Fabricator's furnace): a light violet, unlit and steady, so it is
## the brightest thing on the model where CORE_GLOW's pulse would dim it (as the collectors'
## BRIGHT_CORE in resources.gd).
static var BRIGHT_CORE := Surf.make(MaterialKit.Layer.GLOW, Color("c9a2ff"), 1.0, Surf.UNLIT, true)
## The academy's: a violet panel whose coarse stripes rise as the walls' fields do; the
## searchlight's lens and beam in cyan; the glazed lecture hall's light-violet glass.
static var VIOLET_PANEL := Surf.make(MaterialKit.Layer.GLOW, Parts.CORE_GLOW_TINT, 1.0 / 3.0, Surf.UNLIT | Surf.FLOW, false,
	true, 0.45)
static var CYAN_LENS := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ENERGY, 1.0, Surf.UNLIT | Surf.PULSE, true)
static var CYAN_BEAM := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ENERGY, 1.0, Surf.HOLO, true)
static var GLAZING := Surf.make(MaterialKit.Layer.GLASS, Color("c9a2ff"), 1.0, Surf.UNLIT)
## The Crown cadet's halo: BRIGHT_CORE's light violet, solid, bobbing out of step with the cadet.
static var BRIGHT_HALO := Surf.make(MaterialKit.Layer.GLOW, Color("c9a2ff"), 1.0, Surf.UNLIT | Surf.BOB, true, true, 0.5)
## The fabricators' crystal-lit smoke, rising as Parts.SMOKE does (from the Obsidian tier).
static var CRYSTAL_SMOKE := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CRYSTAL, 1.0, Surf.HOLO | Surf.RISE, true)
## The heavy fabricator's: the pour and its hot core in crystal pink; the violet sparks.
static var CRYSTAL_POUR := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CRYSTAL, 1.0, Surf.UNLIT | Surf.FLOW, false, true,
	0.7)
static var HOT_CRYSTAL_POUR := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.CRYSTAL.lerp(Color.WHITE, 0.5), 1.0,
	Surf.UNLIT | Surf.FLOW, false, true, 0.8)
static var VIOLET_SPARK := Surf.make(MaterialKit.Layer.GLOW, Parts.CORE_GLOW_TINT, 1.0, Surf.UNLIT | Surf.FLICKER)
## The research lab's: screens glowing cyan, their rows scrolling (phased() sets the speed); the
## glowing cores in its hologram, cyan, then violet, pulsing and bobbing with it.
static var CYAN_SCREEN := Surf.make(MaterialKit.Layer.SCREEN, MaterialKit.ENERGY, 1.0, Surf.UNLIT | Surf.FLOW)
static var HOLO_CORE := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ENERGY, 1.0, Surf.UNLIT | Surf.PULSE | Surf.BOB, true)
static var CORE_BOB := Surf.make(MaterialKit.Layer.GLOW, Parts.CORE_GLOW_TINT, 1.0, Surf.UNLIT | Surf.PULSE | Surf.BOB, true)
## The nanite foundry's: cyan pipes, their bands flowing; the goo brighter, lapping and swirling;
## the hovering stirrer ring's crystal vanes, bobbing with it (HOVER's phase).
static var CYAN_PIPE := Surf.make(MaterialKit.Layer.PIPE, MaterialKit.ENERGY, 2.0, Surf.UNLIT | Surf.FLOW, true, true, 0.3)
static var GOO_BRIGHT := Surf.make(MaterialKit.Layer.GLASS, MaterialKit.NANITE_GREEN.lerp(Color.WHITE, 0.3), 1.0,
	Surf.UNLIT | Surf.FLOW_U, true, true, 0.55)
static var GOO_BRIGHT_SWIRL := Surf.make(MaterialKit.Layer.GLASS, MaterialKit.NANITE_GREEN.lerp(Color.WHITE, 0.3), 1.0,
	Surf.UNLIT | Surf.FLOW_U | Surf.PULSE, false, true, 0.65)
static var HOVER_CRYSTAL := Surf.make(MaterialKit.Layer.CRYSTAL, MaterialKit.CRYSTAL, 1.0, Surf.UNLIT | Surf.PULSE | Surf.BOB,
	false, true, 0.6)
## The drydock's: the welders' sparks cyan, then crystal (and the crystal arcs off them); the
## welder bots' weld beam, too thin for an outline.
static var CYAN_SPARK_ARC := Parts.spark(MaterialKit.ENERGY)
static var CRYSTAL_SPARK_ARC := Parts.spark(MaterialKit.CRYSTAL)
static var WELD_BEAM := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ENERGY, 1.0, Surf.UNLIT, true, false)
## Filigree for thin parts at Crown (the beacon's legs): Parts.FILIGREE's
## bands at about a third the repeats, so a thin part reads as banded gold, not as dashes.
static var FILIGREE_LEG := Surf.make(MaterialKit.Layer.BANDS, MaterialKit.CORE_GOLD, 0.7, Surf.GLOSSY)
## The alliance beacon's: the rings' lights violet, blinking; the emitter orb crystal, then the
## antimatter core's bright violet, bobbing with its spike (phase 0, as ORB_BOB).
static var VIOLET_LAMP := Surf.make(MaterialKit.Layer.GLOW, Parts.CORE_GLOW_TINT, 1.0, Surf.UNLIT | Surf.BLINK, true)
static var CRYSTAL_ORB := Surf.make(MaterialKit.Layer.CRYSTAL, MaterialKit.CRYSTAL, 1.0, Surf.UNLIT | Surf.PULSE | Surf.BOB, true)
static var BRIGHT_ORB := Surf.make(MaterialKit.Layer.GLOW, Color("c9a2ff"), 1.0, Surf.UNLIT | Surf.BOB, true)
## The hangar's marshaller bot, every part bobbing together: its hull, hazard shoulders,
## gunmetal arms and thruster, orange cap, its visor glowing cyan, its wands a hot orange light
## with no ink, so they glow rather than read as sticks.
static var MARSHAL_HULL := Surf.make(MaterialKit.Layer.HULL, MaterialKit.HULL_LIGHT, 2.0, Surf.BOB, false, true, 0.2)
static var MARSHAL_HAZARD := Surf.make(MaterialKit.Layer.HAZARD, Color.WHITE, 2.0, Surf.BOB, false, true, 0.2)
static var MARSHAL_METAL := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.GUNMETAL, 1.0, Surf.BOB, true, true, 0.2)
static var MARSHAL_VISOR := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ENERGY, 1.0, Surf.UNLIT | Surf.BOB, true, true, 0.2)
static var MARSHAL_CAP := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.ARMY, 1.0, Surf.BOB, true, true, 0.2)
static var MARSHAL_WAND := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ARMY.lerp(Color.WHITE, 0.25), 1.0,
	Surf.UNLIT | Surf.BOB, true, false, 0.2)

## Where the L10 marshaller hovers: on the apron before the main door, over the lamps.
const MARSHAL_AT := Vector3(-1.0, 0.65, 1.85)

## The idle motions' rates, bold enough to read in a second of play (docs/reference/art-style.md,
## **Animation**): the hangar's main door's period and its big roof dish's sweep (degrees) and
## period; the cadet hologram's turn; the fabricator's crane cab's travel either way and its
## period; the heavy fabricator's press stroke either way and its period, a strike in every second
## and a half; the lab's telescope's nod (degrees) and its period, the L9 ring of rings' turn (the
## other way), and the phase its hologram turns and bobs on (_hologram); the foundry's stirrer's
## turn (the L7 stirrer ring at half of it, the other way); the drydock's first gantry's period;
## the alliance beacon's dish's turn round the tower (the L6 hovering ring's the other way).
## Radians a second for a turn.
const DOOR_PERIOD := 3.5
## The trooper patrolling the landing pad to L2 (_patrol): its size (Figures.COLONIST_HEIGHT
## times it), the share of its round parts' sides it is built with (LowPolyMesh.detail: a half, as
## it is small and the hangar keeps a quarter of its budget free), the radius of its round and its
## turn round the pad (radians a second). The turn is its stride's ground speed over the radius, so
## its feet do not slide: a step is the sole's sweep about the hip at the rig's full swing, 2 legs
## sin(Rig.HIP_SWING), the legs (hip to sole) 0.3 of its height (Figures._body), two steps a march
## cycle at Rig.MARCH_RATE.
const PATROL_SCALE := 0.8
const PATROL_DETAIL := 0.5
const PATROL_RADIUS := 0.4
const PATROL_RATE := 4.0 * 0.3 * Figures.COLONIST_HEIGHT * PATROL_SCALE * sin(Rig.HIP_SWING) * Rig.MARCH_RATE \
		/ PATROL_RADIUS
const ROOF_DISH_SWEEP := 35.0
const ROOF_DISH_PERIOD := 4.0
const CADET_RATE := 1.6
const TROLLEY_TRAVEL := 0.6
const TROLLEY_PERIOD := 4.0
## The fabricator's tank under construction, times the first one's size: at about 2.5 times the
## first model's, each Base level's part reads at the play camera.
const TANK_BAY_SCALE := 1.25
const PRESS_STROKE := 0.22
## The anvils' x, out past the hall's top band (its corner 0.584 out), so the heads clear it.
const ANVIL_X := 0.92
const PRESS_PERIOD := 1.5
## The heavy fabricator's sparks: how far they rise out of the anvils either way, and the phase on
## from the heads' at which they kick, where HAMMER's fall ends (0.8 into its cycle); the forge
## rings' height over the anvils (over the heads' stroke and the Chrome hall's top) and their turn;
## the Crown ingot's thickness.
const SPARK_LIFT := 0.24
const SPARK_PHASE := 0.2
const RING_HEIGHT := 1.48
const FORGE_RING_RATE := 1.0
const INGOT := 0.06
const TELESCOPE_NOD := 16.0
const TELESCOPE_PERIOD := 4.0
## The lab's slit, across its dome: the axis its telescope nods about; and the telescope's aim, out
## of the slit to the right of the view, 45 degrees up (37 at 10, nodding 10 degrees, under the
## core beacon).
const SLIT_ACROSS := Vector3(0.7071, 0, 0.7071)
const TELESCOPE_AIM := Vector3(0.5, 0.7071, -0.5)
const TELESCOPE_AIM_LOW := Vector3(0.5647, 0.6018, -0.5647)
const TELESCOPE_NOD_LOW := 10.0
const HOLOGRAM_RATE := 1.2
const HOLOGRAM_PHASE := 0.6
const STIRRER_RATE := 2.4
const GANTRY_PERIOD := 4.0
## The drydock's welder bots' size, times their first model's, so a bot is about 0.6 across.
const WELDER_SCALE := 1.9
## The drydock's hull: its stern's x and its profile, [radius, distance from the stern] from the
## stern to the nose, the radius before the level's girth (read only: a packed array is shared).
const HULL_STERN := -1.8
static var HULL_PROFILE := PackedVector2Array([
	Vector2(0.38, 0), Vector2(0.52, 0.38), Vector2(0.56, 1.1), Vector2(0.54, 1.87),
	Vector2(0.44, 2.7), Vector2(0.24, 3.36), Vector2(0, 3.63),
])
const BEACON_DISH_RATE := 1.0


## A long vaulted hangar: the main bay with its striped door, the control tower in the back
## corner, its cream column banded orange under the cab, landing lights along the apron, an orange
## deck ringed in hazard stripes across the front, a big roof dish sweeping on the main bay. Wider
## door at 2 and 3, a second bay at 3 (an orange landing pad in its place before, a trooper
## patrolling round it), a small roof dish and a radar turning on the cab's roof at 4. The main
## bay's door rises over its lit inside and drops again, the lights chase along the apron, the
## cab's glass pulses.
##
## From 6 the tower grows taller at each level and the apron's lights stand in two rows before
## the main door, chasing apart: L6 chrome roofs with cyan ribs, a chrome tower with cyan strips
## and a bigger radar dish, chrome lamps, a skiff parked on a pad on the apron; L7 a third, small
## bay on the apron's right and a chrome gallery round the tower; L8 obsidian walls, roofs and
## tower, a violet vein along each roof's crest,
## violet-veined doors, the ribs orange as at the Base tier, crystal beacons in the second row,
## crystal inlays on the tower; L9 a broad landing ring hovering over the skiff, obsidian rimmed in
## violet, and a second gallery; L10 an obsidian roof under gold filigree ribs with the antimatter core glowing in
## broad bands along its crests, filigree banners on the bays' gables and bands up the tower, a
## violet core beacon on a gold spire atop it, and a marshaller bot hovering on the apron before
## the main door, rocking as it waves its glowing wands, as its escort.
static func build_hangar(p: Parts, level: int) -> void:
	var m := p.body
	var g := Parts.PAD_HEIGHT
	var chrome := p.tier >= Parts.Tier.CHROME
	var obsidian := p.tier >= Parts.Tier.OBSIDIAN
	Parts.foundation(m, 5)
	var doors: Array[float] = [1.3, 1.6, 1.9]
	_vault(p, Vector3(-1.0, g, -2.25), 2.6, 3.6, 0.75, doors[mini(level, 3) - 1], true, level)
	if level >= 3:
		_vault(p, Vector3(1.35, g, -0.9), 1.8, 2.25, 0.55, 1.2, false, level)
	else:
		m.disc(0.75, 24, Vector3(1.35, g + 0.002, 0.2), Parts.HAZARD)
		m.disc(0.6, 24, Vector3(1.35, g + 0.004, 0.2), ORANGE)
		_patrol(p, Vector3(1.35, g + 0.004, 0.2))
	# The apron: an orange deck across the front, ringed in hazard stripes, the lamps on it.
	m.box_chamfered(Vector3(4.7, 0.05, 0.88), 0.02, Vector3(0, g, 1.94), Parts.HAZARD)
	m.box_chamfered(Vector3(4.5, 0.08, 0.72), 0.02, Vector3(0, g, 1.94), ORANGE)
	var deck := g + 0.08
	if level < 6:
		var lights := 4 + level
		for i: int in lights:
			var x := -1.85 + 3.9 * i / (lights - 1)
			Parts.landing_light(m, Vector3(x, deck, 2.05), 0.11, LAMP.phased(float(i) / lights))
	else:
		_apron(p, level, deck)
	# The control tower, taller from 6: a cream column banded orange under the cab.
	var tower := Vector3(1.45, g, -1.65)
	m.box_chamfered(Vector3(0.95, 0.3, 0.95), 0.06, tower, _plating(p.tier, ARMOUR))
	var extra: Array[float] = [0.0, 0.45, 0.75, 1.05, 1.3, 1.4]
	var shaft := 1.0 + 0.06 * level + extra[clampi(level - 5, 0, 5)]
	m.prism(0.3, 0.25, shaft, 16, tower + Vector3(0, 0.3, 0), _plating(p.tier, HULL_ROUND, true))
	if level >= 6:
		_tower_dress(m, tower + Vector3(0, 0.3, 0), shaft, level, p.tier)
	m.prism(0.31, 0.3, 0.32, 16, tower + Vector3(0, shaft - 0.2, 0), ORANGE_ROUND)
	var cab := tower + Vector3(0, 0.3 + shaft, 0)
	m.prism(0.42, 0.42, 0.1, 16, cab, HULL_ROUND)
	# The cab's base fills the ring: no camera sees its inner wall (LowPolyMesh.inner_unseen).
	m.inner_unseen = true
	m.ring(0.41, 0.44, 0.05, 16, cab + Vector3(0, 0.03, 0), GLOW)
	m.inner_unseen = false
	m.prism(0.42, 0.5, 0.34, 16, cab + Vector3(0, 0.1, 0), CAB_GLASS)
	m.lathe(PackedVector2Array([
		Vector2(0.56, 0), Vector2(0.56, 0.06), Vector2(0.4, 0.16), Vector2(0, 0.16),
	]), 16, cab + Vector3(0, 0.44, 0), GOLD_ROUND if p.tier >= Parts.Tier.GOLD else HULL_ROUND)
	if level >= 10:
		_crown_beacon(m, cab + Vector3(0.12, 0.6, -0.1), 0.62)
	else:
		# From 6 the bigger radar's sweep would reach the mast: it stands further back on the cab.
		_mast(m, cab + (Vector3(0.2, 0.6, -0.18) if level >= 6 else Vector3(0.12, 0.6, -0.1)), 0.3 + 0.03 * level, GLOW)
	if level >= 4:
		# From 4 the radar turning on the cab's roof, clear of the mast, bigger from 6 (to 3 the
		# big roof dish is the hangar's sweep, in its place).
		var big := 1.45 if level >= 6 else 1.0
		var stub := cab + Vector3(-0.14, 0.6, 0.12)
		m.box_chamfered(Vector3(0.16, 0.12, 0.16), 0.03, stub, Parts.GUNMETAL)
		var radar := p.moving(stub + Vector3(0, 0.12, 0), Motion.spin(Vector3.UP, Parts.DISH_RATE))
		radar.box_chamfered(Vector3(0.08, 0.08, 0.08), 0.02, Vector3.ZERO, Parts.GUNMETAL)
		var tilt := Vector3(60, 90, 0)
		var hub := Vector3(0, 0.08, 0)
		Parts.dish(radar, 0.18 * big, 0.07 * big, hub, GOLD_ROUND if p.tier >= Parts.Tier.GOLD else HULL_ROUND, tilt)
		var axis := LowPolyMesh.turn(Vector3.UP, tilt)
		Parts.pipe(radar, hub + axis * 0.03, hub + axis * 0.15 * big, 0.015, Parts.ROD)
		radar.orb(0.03 * big, 10, 4, hub + axis * 0.15 * big, CYAN_LAMP if chrome else GLOW)
	if level >= 2:
		# Fuel tanks on the apron, beside the main door.
		for z: float in [1.75, 1.99]:
			Parts.tank(m, 0.1, 0.32, Vector3(-2.15, deck, z), ORANGE_ROUND, 0.03)
	# The big roof dish sweeps at every level, so the hangar's idle reads from L1, where the
	# door's travel under its low hood is short; from 4 a small one on the second bay and the
	# radar on the cab.
	_roof_dish(p, Vector3(-1.0, g + 1.98, -1.5), 0.5, true)
	if level >= 4:
		_roof_dish(p, Vector3(1.35, g + 1.38, -0.4), 0.32, false)
	if level >= 7:
		_vault(p, Vector3(1.75, g, 1.58), 1.0, 0.85, 0.4, 0.5, false, level)
	if obsidian:
		# Crystal inlays on the tower's base, facing the camera.
		for face: Vector3 in [Vector3(0, 0, 1), Vector3(1, 0, 0)]:
			m.prism(0.14, 0.14, 0.04, 4, tower + face * 0.475 + Vector3(0, 0.15, 0), INLAY,
				Vector3(90, 90.0 * face.x, 0))
	if level >= 10:
		_marshaller(p, MARSHAL_AT + Vector3(0, g, 0))


## The trooper patrolling the landing pad to L2, round its middle `pad`: the colonist
## (Figures.colonist) on the walking rig (Figures.walk_rig, its arms swinging), marching on the
## clock (Surf.MARCH), PATROL_RADIUS out, facing along its round. A moving part, it turns about the
## vertical through `pad` at PATROL_RATE, so it walks its round as its legs step.
static func _patrol(p: Parts, pad: Vector3) -> void:
	var m := p.moving(pad, Motion.spin(Vector3.UP, PATROL_RATE))
	m.detail = PATROL_DETAIL
	m.flags = Surf.MARCH
	# At -X a turn about +Y carries it towards +Z, the way it faces.
	var foot := Vector3(-PATROL_RADIUS, 0, 0)
	var pose := Figures.neutral()
	var j := Figures.joints(foot, 0.0, pose, Figures.PRIMARY_HEADS, PATROL_SCALE)
	var rigging := Figures.walk_rig(j)
	Figures.swing_arms(rigging, j)
	Figures.colonist(m, foot, 0.0, pose, Figures.PRIMARY_HEADS, PATROL_SCALE, true, rigging)
	m.flags = 0


## The hangar's marshaller from 10, hovering at `at` before the main door, facing the apron (+Z):
## a stubby hover-bot, its hull striped hazard over the shoulders, a cyan visor across its face
## under an orange cap, a thruster under it, holding two glowing orange wands angled up and out,
## drawn at 1.8 times its size so it reads at the gameplay zoom. A moving part, it rocks
## 20 degrees either way about the vertical through its middle as it waves ships in; every part
## bobs together.
static func _marshaller(p: Parts, at: Vector3) -> void:
	const K := 1.8
	var bot := p.moving(at, Motion.swing(Vector3.UP, 20.0, 2.5))
	bot.box_chamfered(Vector3(0.32, 0.28, 0.24) * K, 0.06 * K, Vector3(0, -0.14, 0) * K, MARSHAL_HULL)
	bot.box(Vector3(0.24, 0.07, 0.02) * K, Vector3(0, 0.02, 0.12) * K, MARSHAL_VISOR)
	bot.dome(0.1 * K, 0.07 * K, 10, 2, Vector3(0, 0.14, 0) * K, MARSHAL_CAP)
	bot.prism(0.08 * K, 0.06 * K, 0.07 * K, 10, Vector3(0, -0.21, 0) * K, MARSHAL_METAL)
	for side: float in [-1.0, 1.0]:
		bot.box_chamfered(Vector3(0.1, 0.1, 0.2) * K, 0.03 * K, Vector3(side * 0.19, 0.0, 0) * K, MARSHAL_HAZARD)
		var hand := Vector3(side * 0.34, 0.16, 0.06) * K
		Parts.beam(bot, Vector3(side * 0.22, 0.05, 0.02) * K, hand, 0.05 * K, MARSHAL_METAL, 0.015 * K)
		var up := Vector3(side * 0.45, 1.0, 0.15).normalized()
		bot.prism(0.05 * K, 0.04 * K, 0.34 * K, 8, hand, MARSHAL_WAND, Parts.facing(up))


## The apron from 6 (_hangar's), on its deck at `g`: two rows of lamps before the main door
## chasing apart, chrome housings, the front row orange, the back row cyan (crystal beacons from
## the Obsidian tier); a hazard pad left of the second bay's door with a skiff parked on it; from 9
## a landing ring hovering over the skiff, obsidian with a violet rim, a violet hologram ring over it.
static func _apron(p: Parts, level: int, g: float) -> void:
	var m := p.body
	var housing := _plating(p.tier, Parts.GUNMETAL, true)
	var lights := level - 1
	for i: int in lights:
		var x := -1.85 + 1.9 * i / (lights - 1)
		Parts.landing_light(m, Vector3(x, g, 1.98), 0.11, LAMP.phased(Parts.chase(i, lights)), housing)
		var back := Vector3(x + 0.95 / (lights - 1), g, 2.24)
		if i == lights - 1:
			continue
		if p.tier >= Parts.Tier.OBSIDIAN:
			m.prism(0.07, 0.06, 0.05, 8, back, Parts.OBSIDIAN, Parts.OCTAGON)
			m.cone(0.045, 0.2, 8, back + Vector3(0, 0.05, 0), INLAY.phased(Parts.chase(lights - 2 - i, lights - 1)))
		else:
			Parts.landing_light(m, back, 0.075, CYAN_LAMP.phased(Parts.chase(lights - 2 - i, lights - 1)), housing)
	var pad := Vector3(0.62, g, 1.94)
	m.disc(0.42, 24, pad + Vector3(0, 0.002, 0), Parts.HAZARD)
	m.disc(0.34, 24, pad + Vector3(0, 0.004, 0), _plating(p.tier, ARMOUR))
	_parked_skiff(m, pad + Vector3(0, 0.004, 0), p.tier)
	if level >= 9:
		# Broad, so the level's step shows at the play camera.
		var ring := pad + Vector3(0, 0.85, 0)
		m.ring(0.38, 0.58, 0.1, 24, ring, HOVER)
		m.lathe(PackedVector2Array([Vector2(0.585, 0.015), Vector2(0.585, 0.085)]), 24, ring, HOVER_RIM)
		m.lathe(PackedVector2Array([Vector2(0.56, 0.102), Vector2(0.4, 0.102)]), 24, ring, HOVER_RIM)
		m.ring(0.2, 0.26, 0.04, 24, ring + Vector3(0, 0.2, 0), HOLO_VIOLET)


## A skiff parked on `foot`, nose to +X: a chamfered hull on landing skids, a glass canopy, two
## engine pods with glowing nozzles, an orange nose and a light strip down its back (_strip), its
## hull chrome at the Chrome tier, obsidian from Obsidian.
static func _parked_skiff(m: LowPolyMesh, foot: Vector3, tier: int) -> void:
	for side: float in [-1.0, 1.0]:
		m.box_chamfered(Vector3(0.44, 0.04, 0.05), 0.015, foot + Vector3(0, 0, side * 0.12), Parts.GUNMETAL)
	var hull := foot + Vector3(0, 0.08, 0)
	m.box_chamfered(Vector3(0.56, 0.12, 0.3), 0.04, hull, _plating(tier, Parts.HULL_LIGHT))
	m.box_chamfered(Vector3(0.2, 0.06, 0.16), 0.03, hull + Vector3(0.22, 0.02, 0), ORANGE)
	m.dome(0.1, 0.08, 12, 3, hull + Vector3(0.08, 0.12, 0), Parts.GLASS)
	m.box(Vector3(0.3, 0.015, 0.05), hull + Vector3(-0.12, 0.12, 0), _strip(tier))
	for side: float in [-1.0, 1.0]:
		var pod := hull + Vector3(-0.22, 0.03, side * 0.19)
		m.prism(0.055, 0.05, 0.22, 12, pod, Parts.GUNMETAL, Vector3(0, 0, 90))
		m.disc(0.04, 12, pod + Vector3(-0.221, 0, 0), GLOW_PULSE, Vector3(0, 0, 90))


## The tower's dress from 6, on its shaft from `foot` up `shaft`: four light strips up it
## (cyan, violet veins from the Obsidian tier); from 7 a gallery round it half way up, a second
## from 9; at 10 gold filigree bands round it.
static func _tower_dress(m: LowPolyMesh, foot: Vector3, shaft: float, level: int, tier: int) -> void:
	for k: int in 4:
		var degrees := 45.0 + 90.0 * k
		m.box(Vector3(0.07, shaft - 0.2, 0.03), foot + Parts.around(0.265, degrees, 0.1), _strip(tier),
			Vector3(0, 90.0 - degrees, 0))
	var galleries: Array[float] = []
	if level >= 7:
		galleries.append(0.45)
	if level >= 9:
		galleries.append(0.75)
	for share: float in galleries:
		var at := foot + Vector3(0, shaft * share, 0)
		m.lathe(PackedVector2Array([
			Vector2(0.28, 0), Vector2(0.48, 0.04), Vector2(0.48, 0.1), Vector2(0.27, 0.1),
		]), 16, at, _plating(tier, ARMOUR_ROUND, true))
		m.lathe(PackedVector2Array([Vector2(0.485, 0.03), Vector2(0.485, 0.08)]), 16, at, _glow(tier))
	if level >= 10:
		for y: float in [0.25, shaft - 0.15]:
			m.lathe(PackedVector2Array([Vector2(0.31, 0), Vector2(0.31, 0.1)]), 16, foot + Vector3(0, y, 0), FILIGREE_ROUND)


## The Crown tier's beacon: a gold spire `height` tall on `foot`, 0.14 across at its foot and
## tapered, under a gold crown of four prongs round a violet antimatter core, pulsing.
static func _crown_beacon(m: LowPolyMesh, foot: Vector3, height: float) -> void:
	m.prism(0.07, 0.04, height, 12, foot, GOLD_ROUND)
	var top := foot + Vector3(0, height, 0)
	m.ring(0.05, 0.12, 0.05, 12, top - Vector3(0, 0.03, 0), GOLD_ROUND)
	for k: int in 4:
		var degrees := 45.0 + 90.0 * k
		m.cone(0.03, 0.18, 8, top + Parts.around(0.1, degrees, 0.0), GOLD_ROUND,
			Parts.facing(Parts.around(0.35, degrees, 1.0)))
	m.orb(0.1, 12, 6, top + Vector3(0, 0.12, 0), Parts.CORE_GLOW)


## A surface in the tier's plating: obsidian from the Obsidian tier, chrome at the Chrome tier,
## `base` below it. `smooth` picks the round versions.
static func _plating(tier: int, base: Surf, smooth: bool = false) -> Surf:
	if tier >= Parts.Tier.OBSIDIAN:
		return Parts.OBSIDIAN_ROUND if smooth else Parts.OBSIDIAN
	if tier >= Parts.Tier.CHROME:
		return Parts.CHROME_ROUND if smooth else Parts.CHROME
	return base


## A light strip by tier: violet veins from the Obsidian tier, cyan below it.
static func _strip(tier: int) -> Surf:
	return Parts.VEINS if tier >= Parts.Tier.OBSIDIAN else Parts.CYAN_STRIP


## A band of light by tier: violet from the Obsidian tier, cyan below it.
static func _glow(tier: int) -> Surf:
	return VIOLET_RIB if tier >= Parts.Tier.OBSIDIAN else Parts.CYAN_STRIP


## A trim by tier: gold filigree at Crown, gold trim from the Gold tier, `base` below it.
static func _trim(tier: int, base: Surf) -> Surf:
	if tier >= Parts.Tier.CROWN:
		return Parts.FILIGREE
	return Parts.GOLD_TRIM if tier >= Parts.Tier.GOLD else base


## A dish on a chamfered post at `foot`, its face turned to the camera so the cream (gold from the
## Gold tier) shows, with a glowing feed; the post stands on an orange pedestal sunk into the roof.
## One that `sweeps` stands on a taller post, clear of the roof, and swings to and fro about it.
static func _roof_dish(p: Parts, foot: Vector3, radius: float, sweeps: bool) -> void:
	var aim := Vector3(55, 45, 0)
	var stub := 0.42 if sweeps else 0.22
	p.body.box_chamfered(Vector3(0.3, 0.16, 0.3), 0.04, foot - Vector3(0, 0.06, 0), ORANGE)
	p.body.box_chamfered(Vector3(0.16, stub, 0.16), 0.04, foot, Parts.GUNMETAL)
	var m := p.body
	var centre := foot + Vector3(0, stub - 0.02, 0)
	if sweeps:
		m = p.moving(centre, Motion.swing(Vector3.UP, ROOF_DISH_SWEEP, ROOF_DISH_PERIOD))
		centre = Vector3.ZERO
	Parts.dish(m, radius, radius * 0.38, centre, GOLD_ROUND if p.tier >= Parts.Tier.GOLD else HULL_ROUND, aim)
	var axis := LowPolyMesh.turn(Vector3.UP, aim)
	var focus := centre + axis * radius * 0.85
	Parts.pipe(m, centre + axis * radius * 0.1, focus, 0.025, Parts.ROD)
	m.orb(0.05, 16, 6, focus, GLOW)


## One bay of the hangar: walls, a barrel roof with orange ribs, and the striped door on its
## +Z end. `back` is the middle of its back wall on the pad. A door that `opens` is a moving
## part: it rises behind its lintel and a hood over it, as far as the roof leaves room, and the
## lit bay shows under it. The tier paints it (_hangar's levels): from Chrome a chrome roof
## with cyan ribs and a cyan strip along its +X wall; from Obsidian obsidian walls and roof, a
## violet vein along its crest, veined door leaves, the ribs staying orange; at Crown filigree ribs
## over the obsidian roof, and from 10 the
## antimatter core glowing in a broad band along its crest and a filigree banner with a violet
## emblem on a gable wide enough for it.
static func _vault(p: Parts, back: Vector3, width: float, length: float, wall: float,
		door: float, opens: bool, level: int) -> void:
	var m := p.body
	var chrome := p.tier >= Parts.Tier.CHROME
	var obsidian := p.tier >= Parts.Tier.OBSIDIAN
	var crown := p.tier >= Parts.Tier.CROWN
	var radius := width * 0.5 - 0.005
	var front := back.z + length
	m.box_chamfered(Vector3(width, wall, length + 0.02), 0.06, back + Vector3(0, 0, length * 0.5 + 0.01),
		Parts.OBSIDIAN if obsidian else ARMOUR)
	var axis := back + Vector3(0, wall, 0)
	# The barrel roof: the half of a cylinder lying along +Z that stands above the walls,
	# which, turned so, is 180 to 360 degrees round its own axis.
	var roof := Parts.OBSIDIAN_ROUND if obsidian else (Parts.CHROME_ROUND if chrome else HULL_ROUND)
	m.prism(radius, radius, length, 24, axis, roof, Vector3(90, 0, 0), 180.0, 360.0)
	var gable := PackedVector3Array()
	for k: int in 13:
		var angle := PI * k / 12
		gable.append(axis + Vector3(radius * cos(angle), radius * sin(angle), length + 0.012))
	m.polygon(gable, Parts.OBSIDIAN if obsidian else (Parts.CHROME if chrome else Parts.HULL_LIGHT))
	var rib := ORANGE_ROUND
	if crown:
		rib = FILIGREE_ROUND
	elif chrome and not obsidian:
		rib = Parts.CYAN_STRIP
	# The ribs run down the walls to the pad and stop there: their arc reaches past the half the roof
	# takes by the angle at which their inner edge meets the pad, the wall's height below the axis.
	var reach := rad_to_deg(asin(minf(1.0, wall / (radius - 0.02))))
	# On the dark obsidian roof below Crown the orange ribs are broader, so the vault keeps a bright
	# share on the violet ground.
	var rib_width := 0.24 if obsidian and not crown else 0.14
	for k: int in 3:
		var rib_z := back.z + length * (0.18 + 0.32 * k)
		# The rib's inner wall runs under the roof, inside the closed bay: no camera sees its inner wall (LowPolyMesh.inner_unseen).
		m.inner_unseen = true
		m.ring(radius - 0.02, radius + 0.07, rib_width, 24, Vector3(back.x, axis.y, rib_z), rib, Vector3(90, 0, 0),
			180.0 - reach, 360.0 + reach)
		m.inner_unseen = false
	if chrome:
		m.box(Vector3(0.02, 0.07, length - 0.1), Vector3(back.x + width * 0.5 + 0.005, back.y + wall - 0.17, back.z + length * 0.5),
			_glow(p.tier))
	# The door: leaves with a hazard band, hazard posts, a lintel and a glow strip.
	var post := door * 0.5 + 0.08
	var height := wall + sqrt(radius * radius - (post + 0.08) * (post + 0.08)) - 0.2
	var z := front + 0.02
	var leaves := m
	var at := Vector3(back.x, back.y, z)
	var strip := back.y + height + 0.22
	var above := strip + 0.03
	if opens:
		# The hood over the lintel reaches as high as the roof allows over the door's corners;
		# the door stands a little proud of the lit inside, and rises to the hood's top.
		var corner := door * 0.5 + 0.04
		var hood := back.y + wall + sqrt(radius * radius - corner * corner) - 0.03
		var rise := hood - back.y - height - 0.04
		m.box_chamfered(Vector3(door + 0.04, hood - back.y - height - 0.14, 0.16), 0.03,
			Vector3(back.x, back.y + height + 0.14, z + 0.08), ARMOUR)
		m.box(Vector3(door, rise + 0.06, 0.008), Vector3(back.x, back.y, z + 0.006), INTERIOR)
		strip = (back.y + height + 0.14 + hood) * 0.5 - 0.03
		above = hood
		leaves = p.moving(at + Vector3(0, rise * 0.5, 0), Motion.slide(Vector3.UP, rise * 0.5, DOOR_PERIOD))
		at = Vector3(0, 0, 0.015)
	var leaf := door / 4.0
	for i: int in 4:
		var x := -door * 0.5 + leaf * (i + 0.5)
		leaves.box_chamfered(Vector3(leaf - 0.03, height, 0.08), 0.02, at + Vector3(x, 0, 0.04), Parts.VEINS if obsidian else DARK_PLATE)
	leaves.box_chamfered(Vector3(door, 0.26, 0.1), 0.03, at + Vector3(0, 0, 0.05), Parts.HAZARD)
	# The posts stop under the lintel, so their faces never share its planes.
	for side: float in [-1.0, 1.0]:
		m.box_chamfered(Vector3(0.16, height, 0.16), 0.04, Vector3(back.x + side * post, back.y, z + 0.08),
			Parts.HAZARD)
	m.box_chamfered(Vector3(door + 0.32, 0.14, 0.18), 0.04, Vector3(back.x, back.y + height, z + 0.09),
		Parts.GOLD_TRIM if p.tier >= Parts.Tier.GOLD else ORANGE)
	m.box(Vector3(door * 0.6, 0.06, 0.04), Vector3(back.x, strip, z + (0.15 if opens else 0.0)), GLOW)
	var crest := axis.y + radius
	if obsidian and not crown:
		# A violet vein along the obsidian roof's crest, under the ribs.
		m.prism(radius + 0.012, radius + 0.012, length - 0.1, 24, axis + Vector3(0, 0, 0.05), Parts.VEINS,
			Vector3(90, 0, 0), 264.0, 276.0)
	if level >= 10:
		# The antimatter core's glow along the roof's crest: a band of the barrel 16 degrees wide,
		# just proud of it, under the ribs.
		m.prism(radius + 0.012, radius + 0.012, length - 0.1, 24, axis + Vector3(0, 0, 0.05), BRIGHT_CORE,
			Vector3(90, 0, 0), 262.0, 278.0)
	if level >= 10 and crest - above >= 0.3:
		# A filigree banner on the gable over the door, a violet emblem glowing on it.
		var tall := crest - above - 0.12
		var wide := minf(0.5, 2.0 * sqrt(radius * radius - (above + 0.04 - axis.y) * (above + 0.04 - axis.y)) - 0.2)
		var banner := Vector3(back.x, above + 0.04, z)
		m.box(Vector3(wide, tall, 0.025), banner, Parts.FILIGREE)
		m.prism(0.08, 0.08, 0.02, 12, banner + Vector3(0, tall * 0.5, 0.0125), Parts.CORE_GLOW, Vector3(90, 0, 0))


## A training ground for human cadets: a barracks hall across the back of the footprint, 1.28 deep
## and 1.4 tall, under a broad orange roof band, a big orange chevron on its front over the door,
## and a raised cream courtyard deck before it with an orange edge and hazard stripes along its
## front, holding a parade plinth with a hologram cadet standing over its cyan lens and a
## flagpole flying a stiff orange pennant. A second row of windows and a gimballed
## flight-simulator pod in the courtyard at 2, a lecture room with an armour skirt on the hall's
## roof at 3, a stocky watchtower rising from the hall's front right corner and corner armour at 4,
## an armour plate on the lecture room's end and gold at 5: a gold course under the roof band, the
## plinth's rim, the flag's finial and the tower's crown. The bunk windows pulse on their own
## phases, the cadet bobs and turns slowly over the plinth's pulsing lens and the flag's lamp
## blinks; from 2 the pod's gimbal rings spin, from 3 the lecture room's board scrolls, from 4 the
## tower's searchlight sweeps the courtyard. At 5 a halo floats over the cadet and the pennant's
## crest glows.
##
## From 6 the watchtower grows taller at each level and its searchlight is cyan: L6 a chrome hall
## with a cyan band between its window rows, a chrome plinth, lecture room and tower with cyan
## strips up it, and a second simulator pod beside the first (its rings still); L7 the hall a
## storey taller, a cyan window band across it; L8 an obsidian hall and tower, violet vein strips
## down the hall's front, the window band glowing violet and crystal shards on the tower; L9 the
## lecture room raised into a glazed lecture hall, its front a wall of light-violet glass; L10 gold
## filigree on the course and round the plinth, the band glowing the antimatter core's light
## violet, a gold ring round the cadet's feet and a solid light-violet halo over it, and a violet
## core beacon on the tower. The roof band and the chevron stay orange at every tier.
static func build_cadet_academy(p: Parts, level: int) -> void:
	var m := p.body
	var g := Parts.PAD_HEIGHT
	var gold := p.tier >= Parts.Tier.GOLD
	var chrome := p.tier >= Parts.Tier.CHROME
	var obsidian := p.tier >= Parts.Tier.OBSIDIAN
	Parts.foundation(m, 3)
	# The hall across the back, its front face at z = front, a storey taller from 7, under the
	# orange roof band.
	var walls := 1.15 if level < 7 else 1.55
	var front := -0.04
	m.box_chamfered(Vector3(2.6, walls, 1.28), 0.06, Vector3(0, g, front - 0.64), _plating(p.tier, Parts.HULL_LIGHT))
	if gold:
		m.box_chamfered(Vector3(2.66, 0.1, 1.34), 0.03, Vector3(0, g + walls - 0.1, front - 0.64), _trim(p.tier, Parts.GOLD_TRIM))
	m.box_chamfered(Vector3(2.68, 0.25, 1.36), 0.06, Vector3(0, g + walls, front - 0.64), ORANGE)
	var roof := g + walls + 0.25
	# The courtyard: a raised cream deck (at every tier) on an orange skirt, hazard stripes along
	# its front.
	m.box_chamfered(Vector3(2.56, 0.12, 1.4), 0.03, Vector3(0, g, front + 0.7), ORANGE)
	m.box_chamfered(Vector3(2.4, 0.03, 1.28), 0.01, Vector3(0, g + 0.12, front + 0.66), Parts.HULL_LIGHT)
	m.box(Vector3(2.48, 0.07, 0.02), Vector3(0, g + 0.025, front + 1.401), Parts.HAZARD)
	var yard := g + 0.15
	# The orange roller door between hazard posts, a glow strip over it, the chevron over them.
	var door := -0.2
	m.box_chamfered(Vector3(0.5, 0.5, 0.06), 0.02, Vector3(door, yard, front), ROLLER)
	m.box(Vector3(0.5, 0.05, 0.04), Vector3(door, yard + 0.53, front + 0.01), GLOW)
	for side: float in [-1.0, 1.0]:
		m.box_chamfered(Vector3(0.08, 0.6, 0.08), 0.02, Vector3(door + side * 0.3, yard, front + 0.02), Parts.HAZARD)
		m.box_chamfered(Vector3(0.22, 0.72, 0.06), 0.03, Vector3(door + side * 0.44, g + 0.66, front), ORANGE,
			Vector3(0, 0, side * 42.0))
	# The bunk windows, a row more at 2, clear of the chevron; the corner's pair until the tower
	# stands there at 4.
	var rows: Array[float] = [0.3]
	if level >= 2:
		rows.append(0.68)
	var k := 0
	for y: float in rows:
		var columns: Array[float] = [-1.16, 0.72]
		if y < 0.5:
			columns.append_array([-0.92, 0.5])
		if level < 4:
			columns.append_array([0.98, 1.18])
		for x: float in columns:
			m.box(Vector3(0.2, 0.16, 0.02), Vector3(x, g + y, front + 0.005),
				WINDOW_GLOW.phased(fposmod(0.37 * k, 1.0)))
			k += 1
		# Two more down the side the camera sees, behind the tower's corner.
		for z: float in [-1.1, -0.8]:
			m.box(Vector3(0.02, 0.16, 0.2), Vector3(1.305, g + y, z), WINDOW_GLOW.phased(fposmod(0.37 * k, 1.0)))
			k += 1
	if level >= 4:
		# Armour plates round the hall's front left corner (the tower takes the right).
		m.box_chamfered(Vector3(0.1, walls - 0.12, 0.4), 0.03, Vector3(-1.3, g, front - 0.16), ARMOUR)
	if level >= 6:
		# A band of light between the window rows, over the door's posts; from the Obsidian tier
		# vein strips down the front between the windows.
		# A step proud of the windows it crosses, so their faces never share a plane.
		m.box(Vector3(2.4, 0.05, 0.04), Vector3(0, yard + 0.6, front + 0.005), _glow(p.tier))
		m.box(Vector3(0.04, 0.05, 0.76), Vector3(1.305, yard + 0.6, -0.92), _glow(p.tier))
		if obsidian:
			for x: float in [-1.04, -0.78, 0.61]:
				m.box(Vector3(0.04, walls - 0.12, 0.02), Vector3(x, g + 0.03, front + 0.006), Parts.VEINS)
			for z: float in [-1.25, -0.95, -0.65]:
				m.box(Vector3(0.02, walls - 0.12, 0.06), Vector3(1.306, g + 0.03, z), Parts.VEINS)
	if level >= 7:
		# The storey added, a broad window band across its front.
		var band := Parts.CYAN_STRIP
		if p.tier >= Parts.Tier.CROWN:
			band = BRIGHT_CORE
		elif obsidian:
			band = VIOLET_PANEL
		m.box(Vector3(2.2, 0.18, 0.02), Vector3(0, g + 1.15, front + 0.005), band)
		m.box(Vector3(0.02, 0.18, 0.66), Vector3(1.305, g + 1.15, -0.92), band)
	# The roof: a vent (on the lecture room from 3) and the loudspeaker horn facing the courtyard.
	var horn := Vector3(-1.0, roof, front - 0.3)
	m.prism(0.07, 0.06, 0.22, 10, horn, Parts.GUNMETAL)
	var blare := Vector3(0, -0.25, 1).normalized()
	m.prism(0.04, 0.1, 0.16, 12, horn + Vector3(0, 0.2, 0), Parts.GUNMETAL, Parts.facing(blare))
	m.disc(0.09, 12, horn + Vector3(0, 0.2, 0) + blare * 0.162, DARK_PLATE, Parts.facing(blare))
	if level >= 3:
		_lecture_room(m, Vector3(-0.4, roof, -0.8), level, p.tier)
	else:
		m.box_chamfered(Vector3(0.36, 0.12, 0.26), 0.04, Vector3(-0.6, roof, -0.9), VENT)
	# The parade plinth: an armoured octagon with a rim and a projector lens, the cadet over it.
	var plinth := Vector3(-0.55, yard, 0.85)
	Parts.drum(m, 0.32, 0.26, 0.05, 8, plinth, Parts.CHROME if chrome else ARMOUR, Parts.OCTAGON)
	var top := plinth + Vector3(0, 0.26, 0)
	Parts.drum(m, 0.34, 0.06, 0.02, 8, top - Vector3(0, 0.05, 0), Parts.GOLD_TRIM if gold else ORANGE,
		Parts.OCTAGON)
	m.disc(0.2, 16, top + Vector3(0, 0.012, 0), CYAN_LENS)
	if level >= 10:
		# Filigree round the plinth, a gold ring round the cadet's feet.
		m.lathe(PackedVector2Array([Vector2(0.33, 0), Vector2(0.33, 0.1)]), 8, plinth + Vector3(0, 0.06, 0), Parts.FILIGREE,
			Parts.OCTAGON)
		Parts.torus(m, 0.22, 0.03, 16, 6, top + Vector3(0, 0.01, 0), GOLD_ROUND)
	_cadet(p, top + Vector3(0, 0.11, 0), level)
	# The flagpole at the courtyard's left, its finial lamp blinking, the pennant flying over it.
	var pole := Vector3(-1.15, yard, 1.12)
	m.box_chamfered(Vector3(0.22, 0.1, 0.22), 0.03, pole, ARMOUR)
	var rise := 1.25 + 0.07 * level
	m.prism(0.05, 0.05, rise, 10, pole + Vector3(0, 0.1, 0), Parts.GUNMETAL)
	var head := pole + Vector3(0, 0.1 + rise, 0)
	m.prism(0.07, 0.05, 0.06, 10, head, GOLD_ROUND if gold else Parts.GUNMETAL)
	m.orb(0.07, 12, 4, head + Vector3(0, 0.12, 0), LAMP)
	_pennant(m, head + Vector3(0.04, -0.04, 0), 0.5, 0.3, level)
	# The simulator pods side by side at the courtyard's back right, their rings over the porch.
	if level >= 2:
		_simulator(p, Vector3(0.98, yard, 0.42))
	if level >= 6:
		_simulator(p, Vector3(0.33, yard, 0.42), false)
	if level >= 4:
		_watchtower(p, Vector3(1.08, yard, front - 0.2), roof, level)


## The lecture room on the hall's roof from 3, `room` the middle of its base: a glass band and a
## scrolling screen board on its front, a vent and two masts on top, an armour skirt along
## its front, chrome from the Chrome tier; at 5 an armour plate over its end. At 9 it rises into
## the glazed lecture hall, its front a wall of light-violet glass between mullions in the tier's
## trim.
static func _lecture_room(m: LowPolyMesh, room: Vector3, level: int, tier: int) -> void:
	var tall := 0.45 if level < 9 else 0.68
	m.box_chamfered(Vector3(1.5, tall, 0.52), 0.05, room, Parts.CHROME if tier >= Parts.Tier.CHROME else Parts.HULL_LIGHT)
	if level >= 9:
		m.box_chamfered(Vector3(0.9, tall - 0.18, 0.03), 0.01, room + Vector3(-0.28, 0.08, 0.26), GLAZING)
		for x: float in [-0.72, -0.43, -0.13, 0.16]:
			m.box(Vector3(0.04, tall - 0.18, 0.03), room + Vector3(x, 0.08, 0.275), _trim(tier, DARK_PLATE))
	else:
		m.box_chamfered(Vector3(0.8, 0.12, 0.03), 0.01, room + Vector3(-0.28, 0.24, 0.26), Parts.GLASS)
	m.box_chamfered(Vector3(0.42, 0.26, 0.04), 0.015, room + Vector3(0.42, 0.1, 0.27), SCREEN_FLOW.phased(0.7))
	m.box_chamfered(Vector3(0.36, 0.12, 0.26), 0.04, room + Vector3(-0.4, tall, -0.03), VENT)
	m.box_chamfered(Vector3(1.54, 0.09, 0.06), 0.02, room + Vector3(0, 0, 0.27), ARMOUR)
	if level >= 5:
		m.box_chamfered(Vector3(0.06, tall - 0.09, 0.42), 0.02, room + Vector3(0.77, 0, 0), ARMOUR)
	_mast(m, room + Vector3(0.45, tall, -0.08), 0.5, GLOW)
	_mast(m, room + Vector3(-0.05, tall, 0.06), 0.35, GLOW)


## The hologram cadet marching in place, its feet on `foot`: the colonist (Figures.colonist) on the
## walking rig (Figures.walk_rig, its arms swinging), 0.8 tall, every part a cyan hologram
## (LowPolyMesh.tint) bobbing together and marching on the clock (Surf.MARCH), with no outline,
## over the plinth's cyan lens. A moving part, it turns about the vertical through its feet at
## CADET_RATE, a hologram's showcase turn. From 5 a halo floats over it out of step, at Crown a
## solid one in the core's light violet.
static func _cadet(p: Parts, foot: Vector3, level: int) -> void:
	var m := p.moving(foot, Motion.spin(Vector3.UP, CADET_RATE))
	m.detail = 0.5
	m.flags = Surf.HOLO | Surf.BOB | Surf.MARCH
	m.tint = MaterialKit.ENERGY
	var pose := Figures.neutral()
	var j := Figures.joints(Vector3.ZERO, 0.0, pose)
	var rigging := Figures.walk_rig(j)
	Figures.swing_arms(rigging, j)
	Figures.colonist(m, Vector3.ZERO, 0.0, pose, Figures.PRIMARY_HEADS, 1.0, true, rigging)
	m.flags = 0
	m.tint = Color(0, 0, 0, 0)
	m.detail = 1.0
	if level >= 5:
		if p.tier >= Parts.Tier.CROWN:
			m.ring(0.12, 0.18, 0.04, 12, Vector3(0, 0.92, 0), BRIGHT_HALO)
		else:
			m.ring(0.12, 0.17, 0.03, 12, Vector3(0, 0.92, 0), HOLOGRAM.phased(0.5))


## A stiff pennant flying from `root` on its pole towards +X: a triangle `length` long, its
## top edge level with the root and `depth` deep at the pole, its tip drooping a little. Its
## crest glows on both faces at the top level.
static func _pennant(m: LowPolyMesh, root: Vector3, length: float, depth: float, level: int) -> void:
	var t := Vector3(0, 0, 0.012)
	var a := root
	var b := root - Vector3(0, depth, 0)
	var c := root + Vector3(length, -depth * 0.4, 0)
	m.polygon(PackedVector3Array([a + t, b + t, c + t]), ORANGE)
	m.polygon(PackedVector3Array([a - t, c - t, b - t]), ORANGE)
	m.polygon(PackedVector3Array([a + t, c + t, c - t, a - t]), ORANGE)
	m.polygon(PackedVector3Array([b - t, c - t, c + t, b + t]), ORANGE)
	if level >= 5:
		var crest := root + Vector3(length * 0.3, -depth * 0.45, 0)
		m.disc(0.05, 12, crest + Vector3(0, 0, 0.015), GLOW_PULSE, Vector3(90, 0, 0))
		m.disc(0.05, 12, crest - Vector3(0, 0, 0.015), GLOW_PULSE, Vector3(-90, 0, 0))


## A mast standing on `foot`, `height` tall: a fat foot under a tapered gunmetal shaft (0.14
## across at its foot, 0.1 at its top), thick enough to carry its own outline, ending in a lamp of
## `bulb`.
static func _mast(m: LowPolyMesh, foot: Vector3, height: float, bulb: Surf) -> void:
	m.lathe(PackedVector2Array([
		Vector2(0.1, 0), Vector2(0.1, 0.06), Vector2(0.07, 0.1), Vector2(0.05, height), Vector2(0, height),
	]), 10, foot, Parts.GUNMETAL)
	m.orb(0.075, 12, 4, foot + Vector3(0, height + 0.04, 0), bulb)


## The flight simulator standing on `foot`: a pod with a pulsing canopy on a stub, held in
## two gimbal rings that spin about a tilted axis, unless it `spins` not (the second pod's are
## part of the body). Tilted 45 degrees, the rings never come within 0.14 of the stub. A cream
## pod, its base and rings orange, chrome from the Chrome tier.
static func _simulator(p: Parts, foot: Vector3, spins: bool = true) -> void:
	var m := p.body
	var plated := Parts.CHROME_ROUND if p.tier >= Parts.Tier.CHROME else ORANGE_ROUND
	Parts.drum(m, 0.17, 0.09, 0.03, 16, foot, plated)
	m.prism(0.07, 0.07, 0.22, 10, foot + Vector3(0, 0.09, 0), Parts.GUNMETAL)
	var centre := foot + Vector3(0, 0.46, 0)
	m.orb(0.19, 16, 6, centre, HULL_ROUND)
	var view := Vector3(0.5, 0.25, 0.85).normalized()
	m.dome(0.1, 0.045, 16, 3, centre + view * 0.175, CAB_GLASS, Parts.facing(view))
	var rings := p.moving(centre, Motion.spin(Vector3(0.2, 1, 0.1), 0.9)) if spins else m
	var at := Vector3.ZERO if spins else centre
	for spec: Array in [[0.31, Vector3(45, 0, 0)], [0.26, Vector3(0, 0, -45)]]:
		var radius: float = spec[0]
		var tilt: Vector3 = spec[1]
		rings.tube(radius - 0.03, radius, 0.035, 16, at - LowPolyMesh.turn(Vector3(0, 0.0175, 0), tilt),
			plated, tilt)


## The watchtower from 4, a stocky square tower standing on `foot` at the hall's front right
## corner and rising over the roof at `roof`: an armoured course at its foot, a cab with pulsing
## glass on its faces to the camera under a crown slab (gold from the Gold tier), and the
## searchlight on the crown sweeping the courtyard, its lens pulsing and a hologram beam out of it,
## aimed high enough to pass over the simulators and the cadet. From 6 the tower grows 0.15 a level
## with light strips up its faces to the camera, its beam longer and both cyan; the tier plates it;
## from 8 crystal shards on its crown, at 10 a core beacon.
static func _watchtower(p: Parts, foot: Vector3, roof: float, level: int) -> void:
	var m := p.body
	var grown := 0.15 * maxi(level - 5, 0)
	var shaft := roof - foot.y + 0.32 + grown
	m.box_chamfered(Vector3(0.52, shaft, 0.52), 0.05, foot, _plating(p.tier, Parts.HULL_LIGHT))
	m.box_chamfered(Vector3(0.56, 0.16, 0.56), 0.04, foot, _plating(p.tier, ARMOUR))
	if level >= 6:
		m.box(Vector3(0.06, shaft - 0.42, 0.02), foot + Vector3(0, 0.22, 0.261), _strip(p.tier))
		m.box(Vector3(0.02, shaft - 0.42, 0.06), foot + Vector3(0.261, 0.22, 0), _strip(p.tier))
	var cab := foot + Vector3(0, shaft, 0)
	m.box_chamfered(Vector3(0.58, 0.24, 0.58), 0.04, cab, _plating(p.tier, ARMOUR))
	m.box_chamfered(Vector3(0.44, 0.1, 0.02), 0.01, cab + Vector3(0, 0.08, 0.29), CAB_GLASS)
	m.box_chamfered(Vector3(0.02, 0.1, 0.44), 0.01, cab + Vector3(0.29, 0.08, 0), CAB_GLASS)
	m.box_chamfered(Vector3(0.64, 0.05, 0.64), 0.02, cab + Vector3(0, 0.24, 0),
		Parts.GOLD_TRIM if p.tier >= Parts.Tier.GOLD else DARK_PLATE)
	if level >= 8:
		for corner: Vector2 in [Vector2(0.2, -0.2), Vector2(-0.2, 0.2)]:
			m.cone(0.05, 0.2, 8, cab + Vector3(corner.x, 0.29, corner.y), INLAY.phased(0.5 + corner.x),
				Parts.facing(Vector3(corner.x, 1, corner.y)))
	if level >= 10:
		_crown_beacon(m, cab + Vector3(-0.2, 0.29, -0.2), 0.4)
	var light := p.moving(cab + Vector3(0, 0.29, 0), Motion.swing(Vector3.UP, 25.0, 6.0))
	light.prism(0.05, 0.05, 0.06, 8, Vector3.ZERO, Parts.GUNMETAL)
	var beam := Vector3(-1.3, -1.0, 1.0).normalized()
	var lamp := Vector3(0, 0.12, 0)
	var cyan := p.tier >= Parts.Tier.CHROME
	Parts.drum(light, 0.08, 0.14, 0.02, 12, lamp - beam * 0.06, Parts.GUNMETAL, Parts.facing(beam))
	light.disc(0.065, 16, lamp + beam * 0.085, CYAN_LENS if cyan else SEARCH_LENS, Parts.facing(beam))
	var reach := 1.25 if level < 6 else 1.4 + grown * 0.4
	light.prism(0.06, 0.16, reach, 12, lamp + beam * 0.09, CYAN_BEAM if cyan else SEARCH_BEAM, Parts.facing(beam))


## A factory hall under an orange sawtooth roof, two fat smokestacks on a furnace box beside it, a
## conveyor out of its side, and across the front an assembly apron where the factory's product,
## a hover tank, is built under an orange gantry crane on four chamfered legs: its bridge spans the
## apron from the jig to the loading dock, and its dark cab rides it with a crate on its hook. The
## tank is the Base band's progress: an empty jig at 1, the chassis on it at 2, its skirts and
## turret ring at 3, the hull at 4 and the turret and gun at 5 (gold on the turret's ring and the
## sawtooth's ridges from the Gold tier). The roof windows pulse orange, a lamp over the door
## pulses, the cab runs to and fro over the apron with its crate, the dock's lamp blinks and smoke
## rises from the stacks, fading.
##
## From 6 the hall stands a storey taller with a cyan clerestory under the sawtooth: L6 chrome walls
## and furnace, the roller door orange at every tier, the stacks taller with chrome collars, cyan
## lamps chasing along the conveyor and the tank's turret chrome; L7 the furnace box raised into a
## tall furnace house the stacks rise out of; L8 the hall in obsidian plate under its orange roof
## and door, an obsidian parapet over a violet band, the furnace veined violet, the stacks taller
## again, the smoke crystal-lit and the tank's turret obsidian; L9 a control storey on the roof
## behind the sawtooth, a violet window band across its front; L10 the sawtooth in gold, the
## roller door raised on the antimatter core glowing inside, the tank's turret gold and the core a
## bright orb between gold prongs on the storey's roof.
static func build_fabricator(p: Parts, level: int) -> void:
	var m := p.body
	var g := Parts.PAD_HEIGHT
	var gold := p.tier >= Parts.Tier.GOLD
	var chrome := p.tier >= Parts.Tier.CHROME
	var obsidian := p.tier >= Parts.Tier.OBSIDIAN
	var crown := p.tier >= Parts.Tier.CROWN
	Parts.foundation(m, 3)
	# The hall, a storey taller from the Chrome tier, its front face at z = 0.15.
	var walls := 1.38 if chrome else 1.0
	var roof := g + walls
	m.box_chamfered(Vector3(1.5, walls, 1.4), 0.06, Vector3(-0.5, g, -0.55), _plating(p.tier, Parts.HULL_LIGHT))
	if chrome:
		# The clerestory: a band of light round the faces the camera sees, under the sawtooth (and
		# from the Obsidian tier under the parapet, clear of it), cyan, violet from the Obsidian.
		m.box(Vector3(1.38, 0.1, 0.02), Vector3(-0.5, roof - 0.27, 0.155), _glow(p.tier))
		m.box(Vector3(0.02, 0.1, 1.28), Vector3(0.255, roof - 0.27, -0.55), _glow(p.tier))
	# The sawtooth's slopes orange below Crown, the accent kept through the tiers; gold at Crown,
	# the trim's gold on a slab this size (filigree's stripes read as lemon on it).
	var saw := Parts.GOLD_TRIM if crown else ORANGE
	var teeth := 2 if level >= 9 else 3
	for k: int in teeth:
		var z := -0.25 - 0.4 * k
		m.wedge(Vector3(1.4, 0.26, 0.4), Vector3(-0.5, roof, z + 0.2), saw, Vector3(0, 180, 0))
		m.box(Vector3(1.25, 0.17, 0.03), Vector3(-0.5, roof + 0.035, z + 0.415), WINDOW_GLOW.phased(0.33 * k))
		if gold and not crown:
			m.box_chamfered(Vector3(1.44, 0.06, 0.08), 0.02, Vector3(-0.5, roof + 0.25, z + 0.4), Parts.GOLD_TRIM)
	# The front: the roller door, orange at every tier, a pulsing lamp over it, and two rows of
	# windows. At Crown the door is raised on the antimatter core glowing inside.
	var door := Vector3(-0.85, g, 0.17)
	var door_tall := 0.62 if level < 6 else 0.86
	if crown:
		m.box(Vector3(0.52, door_tall - 0.06, 0.02), door + Vector3(0, 0, -0.012), BRIGHT_CORE)
		m.box_chamfered(Vector3(0.56, 0.16, 0.08), 0.02, door + Vector3(0, door_tall - 0.16, 0), ROLLER)
	else:
		m.box_chamfered(Vector3(0.56, door_tall, 0.06), 0.02, door, ROLLER)
	m.box(Vector3(0.62, 0.05, 0.04), door + Vector3(0, door_tall + 0.06, 0), GLOW)
	m.box_chamfered(Vector3(0.16, 0.1, 0.08), 0.02, door + Vector3(0, door_tall + 0.12, 0.02), GLOW_PULSE)
	for x: float in [-0.3, 0.0]:
		for y: float in [0.28, 0.62]:
			m.box_chamfered(Vector3(0.24, 0.22, 0.04), 0.02, Vector3(x, g + y, 0.16), Parts.GLASS)
	if level >= 2:
		for x: float in [-1.21, 0.21]:
			m.box_chamfered(Vector3(0.1, walls - 0.1, 0.1), 0.03, Vector3(x, g, 0.15), _plating(p.tier, ARMOUR))
	if obsidian:
		# An obsidian parapet along the front's top over the violet clerestory band.
		m.box_chamfered(Vector3(1.54, 0.1, 0.08), 0.02, Vector3(-0.5, roof - 0.1, 0.17), Parts.OBSIDIAN)
	if level >= 9:
		# The control storey on the roof behind the sawtooth, a violet window band across its front.
		var storey := Vector3(-0.5, roof, -1.0)
		m.box_chamfered(Vector3(1.4, 0.55, 0.5), 0.06, storey, Parts.OBSIDIAN)
		m.box(Vector3(1.2, 0.16, 0.03), storey + Vector3(0, 0.25, 0.26), VIOLET_PANEL)
		m.box(Vector3(0.03, 0.16, 0.36), storey + Vector3(0.71, 0.25, 0), VIOLET_PANEL)
		m.box_chamfered(Vector3(1.46, 0.08, 0.56), 0.02, storey + Vector3(0, 0.55, 0), Parts.GOLD_TRIM)
		if crown:
			# The core on the storey's roof: a bright orb on a gold mount between four gold prongs, a
			# violet ring pulsing round its middle.
			var core := storey + Vector3(0.3, 0.63, 0)
			m.prism(0.22, 0.19, 0.07, 16, core, GOLD_ROUND)
			m.orb(0.18, 16, 6, core + Vector3(0, 0.25, 0), BRIGHT_CORE)
			Parts.torus(m, 0.22, 0.03, 24, 6, core + Vector3(0, 0.22, 0), Parts.CORE_GLOW)
			for k: int in 4:
				var degrees := 45.0 + 90.0 * k
				m.cone(0.03, 0.3, 8, core + Parts.around(0.2, degrees, 0.05), GOLD_ROUND,
					Parts.facing(Parts.around(0.25, degrees, 1.0)))
		else:
			m.box_chamfered(Vector3(0.36, 0.12, 0.28), 0.04, storey + Vector3(-0.3, 0.63, 0), VENT)
	# The conveyor from a hatch in the side wall out past the furnace.
	m.box_chamfered(Vector3(0.06, 0.3, 0.36), 0.02, Vector3(0.27, g + 0.1, -0.2), DARK_PLATE)
	m.box_chamfered(Vector3(0.85, 0.08, 0.26), 0.02, Vector3(0.7, g + 0.28, -0.2), BELT)
	for x: float in [0.5, 0.95]:
		m.box_chamfered(Vector3(0.08, 0.28, 0.18), 0.02, Vector3(x, g, -0.2), Parts.GUNMETAL)
	if level >= 6:
		# Cyan lamps chasing out along the belt's side.
		for i: int in 5:
			m.box_chamfered(Vector3(0.08, 0.05, 0.03), 0.01, Vector3(0.4 + 0.16 * i, g + 0.3, -0.06),
				CYAN_LAMP.phased(Parts.chase(i, 5)))
	# The apron across the front: a cream deck, hazard stripes along its front, the tank on its jig
	# at the left and the loading dock with its crates at the right.
	m.box_chamfered(Vector3(2.7, 0.05, 1.12), 0.02, Vector3(0, g, 0.79), Parts.HULL_LIGHT)
	m.box(Vector3(2.6, 0.04, 0.02), Vector3(0, g + 0.005, 1.351), Parts.HAZARD)
	_tank_bay(m, Vector3(-0.45, g + 0.05, 0.82), level, p.tier)
	var dock := Vector3(0.85, g + 0.05, 0.8)
	m.box_chamfered(Vector3(0.62, 0.16, 0.7), 0.04, dock, ARMOUR)
	var crates: Array[Vector3] = [Vector3(-0.12, 0, -0.14), Vector3(0.14, 0, -0.1), Vector3(-0.08, 0, 0.16)]
	for i: int in mini(level, 3):
		m.box_chamfered(Vector3(0.2, 0.18, 0.2), 0.03, dock + crates[i] + Vector3(0, 0.16, 0), ORANGE)
	Parts.landing_light(m, dock + Vector3(0.18, 0.16, 0.24), 0.06, LAMP)
	# The gantry crane over the apron: two pairs of chamfered orange legs at its ends, beams along
	# their tops and the bridge across them, from the jig to the dock.
	var top := g + (1.55 if chrome else 1.4)
	for x: float in [-1.27, 1.27]:
		for z: float in [0.36, 1.2]:
			m.box_chamfered(Vector3(0.18, top - g - 0.05, 0.18), 0.05, Vector3(x, g + 0.05, z), ORANGE)
		Parts.beam(m, Vector3(x, top, 0.27), Vector3(x, top, 1.29), 0.18, ORANGE, 0.05)
	var bridge := 0.8
	Parts.beam(m, Vector3(-1.36, top + 0.16, bridge), Vector3(1.36, top + 0.16, bridge), 0.18,
		Parts.GOLD_TRIM if gold else ORANGE, 0.04)
	# The crane's cab rides the bridge from over the jig to over the dock, a crate on its hook.
	var trolley := p.moving(Vector3(0.2, top, bridge), Motion.slide(Vector3.RIGHT, TROLLEY_TRAVEL, TROLLEY_PERIOD))
	trolley.box_chamfered(Vector3(0.3, 0.22, 0.32), 0.05, Vector3(0, 0.25, 0), Parts.HULL_DARK)
	trolley.box(Vector3(0.22, 0.08, 0.02), Vector3(0, 0.35, 0.16), CAB_GLASS)
	# The cab's warning lamp, blinking as it rides.
	trolley.prism(0.05, 0.04, 0.04, 10, Vector3(0, 0.47, 0), Parts.GUNMETAL)
	trolley.dome(0.045, 0.05, 10, 3, Vector3(0, 0.51, 0), LAMP)
	trolley.prism(0.015, 0.015, 0.34, 8, Vector3(0, -0.1, 0), Parts.ROD)
	trolley.box_chamfered(Vector3(0.14, 0.08, 0.14), 0.02, Vector3(0, -0.18, 0), Parts.HAZARD)
	trolley.box_chamfered(Vector3(0.24, 0.18, 0.24), 0.03, Vector3(0, -0.355, 0), ORANGE)
	# Smokestacks on the furnace box, which rises into a furnace house at 7.
	var furnace := Vector3(0.85, g, -0.85)
	var tall := 0.9 if level >= 7 else 0.32
	m.box_chamfered(Vector3(0.8, tall, 0.8), 0.05, furnace, _plating(p.tier, DARK_PLATE))
	if obsidian:
		# Violet veins on the faces the camera sees, a violet band round the top.
		m.box(Vector3(0.65, tall - 0.1, 0.02), furnace + Vector3(0, 0.05, 0.401), Parts.VEINS)
		m.box(Vector3(0.02, tall - 0.1, 0.65), furnace + Vector3(0.401, 0.05, 0), Parts.VEINS)
		# A step proud of the vein panels, so their faces never share a plane.
		m.lathe(PackedVector2Array([Vector2(0.6, 0), Vector2(0.6, 0.05)]), 4, furnace + Vector3(0, tall - 0.08, 0), VIOLET_RIB,
			Vector3(0, 45, 0))
	elif level >= 7:
		m.box(Vector3(0.6, 0.14, 0.02), furnace + Vector3(0, tall - 0.26, 0.401), Parts.CYAN_STRIP)
		m.box(Vector3(0.02, 0.14, 0.6), furnace + Vector3(0.401, tall - 0.26, 0), Parts.CYAN_STRIP)
	# Two fat stacks side by side, their mouths higher by band: to 1.37 at the Base and Gold tiers,
	# 1.67 at the Chrome and 2.17 from the Obsidian.
	var stacks: Array[Vector3] = [Vector3(0.65, 0, -1.06), Vector3(1.05, 0, -0.64)]
	var raise := 0.0
	if obsidian:
		raise = 0.8
	elif chrome:
		raise = 0.3
	for i: int in stacks.size():
		var mouth := 1.22 - 0.15 * i + 0.03 * mini(level, 5) + raise
		var foot := stacks[i] + Vector3(0, g + tall, 0)
		var height := mouth - tall
		_stack(m, foot, 0.2, height, gold, Parts.CHROME_ROUND if chrome else null)
		Parts.puffs(m, foot + Vector3(0, height, 0), 0.29 * i, 4, 8, 3, CRYSTAL_SMOKE if obsidian else Parts.SMOKE)


## The fabricator's assembly bay (_fabricator's) on `foot`, the hover tank it builds lying nose to
## +X so its flank faces the camera, TANK_BAY_SCALE times the bay first built, each Base level a part
## of it in a colour of its own: a hazard-edged jig with two orange rails at every level; the cream
## chassis on it from 2; its orange skirts, glowing along their flanks, and the turret ring from 3;
## the hull from 4, cream, chrome from the Chrome tier; the orange turret on a ring of the tier's
## trim and its gun from 5, a light strip down the hull's flank from the Chrome tier, the turret
## gold at Crown.
static func _tank_bay(m: LowPolyMesh, foot: Vector3, level: int, tier: int) -> void:
	const K := TANK_BAY_SCALE
	m.box(Vector3(1.0, 0.02, 0.76) * K, foot, Parts.HAZARD)
	m.box_chamfered(Vector3(0.9, 0.04, 0.66) * K, 0.01, foot + Vector3(0, 0.005, 0), DARK_PLATE)
	for z: float in [-0.24, 0.24]:
		m.box_chamfered(Vector3(0.88, 0.1, 0.12) * K, 0.02, foot + Vector3(0, 0.04, z) * K, ORANGE)
	if level < 2:
		return
	var deck := foot + Vector3(0, 0.12, 0) * K
	m.box_chamfered(Vector3(0.84, 0.1, 0.52) * K, 0.03, deck, Parts.HULL_LIGHT)
	if level < 3:
		return
	for side: float in [-1.0, 1.0]:
		m.box_chamfered(Vector3(0.86, 0.15, 0.09) * K, 0.03, deck + Vector3(0, 0.02, side * 0.29) * K, ORANGE)
		m.box(Vector3(0.6, 0.045, 0.012) * K, deck + Vector3(0, 0.08, side * 0.341) * K, _glow(tier).phased(0.5))
	var ring_at := deck + Vector3(-0.05, 0.1, 0) * K
	if level < 4:
		Parts.torus(m, 0.2 * K, 0.04 * K, 16, 6, ring_at, _trim(tier, ORANGE_ROUND))
		return
	m.box_chamfered(Vector3(0.76, 0.24, 0.5) * K, 0.07, deck + Vector3(0, 0.1, 0) * K, Parts.CHROME if tier >= Parts.Tier.CHROME else Parts.HULL_LIGHT)
	if tier >= Parts.Tier.CHROME:
		m.box(Vector3(0.54, 0.05, 0.012) * K, deck + Vector3(-0.02, 0.22, 0.251) * K, _strip(tier))
	if level < 5:
		return
	var turret := deck + Vector3(-0.05, 0.34, 0) * K
	var ring := GOLD_ROUND if tier >= Parts.Tier.GOLD else Parts.GUNMETAL
	Parts.drum(m, 0.24 * K, 0.05 * K, 0.015, 16, turret, ring)
	Parts.drum(m, 0.2 * K, 0.2 * K, 0.05, 16, turret + Vector3(0, 0.05, 0) * K, GOLD_ROUND if tier >= Parts.Tier.CROWN else ORANGE_ROUND)
	if tier >= Parts.Tier.CROWN:
		m.ring(0.195 * K, 0.21 * K, 0.06 * K, 16, turret + Vector3(0, 0.12, 0) * K, BRIGHT_CORE)
	Parts.pipe(m, turret + Vector3(0.14, 0.15, 0) * K, turret + Vector3(0.66, 0.17, 0) * K, 0.045 * K, Parts.GUNMETAL, 10)
	m.ring(0.045 * K, 0.07 * K, 0.07 * K, 10, turret + Vector3(0.58, 0.17, 0) * K, ring, Vector3(0, 0, -90))


## A smokestack standing on `foot`: a ribbed pipe with an orange band and a glowing mouth, and
## with a `collar` surface two collars, at its foot and under its mouth.
static func _stack(m: LowPolyMesh, foot: Vector3, radius: float, height: float, gold: bool,
		collar: Surf = null) -> void:
	m.prism(radius, radius * 0.8, height, 16, foot, PIPE)
	# The stack fills its band: no camera sees its inner wall (LowPolyMesh.inner_unseen).
	m.inner_unseen = true
	m.ring(radius * 0.8, radius * 1.12, 0.07, 16, foot + Vector3(0, height * 0.55, 0), ORANGE_ROUND)
	m.inner_unseen = false
	if collar != null:
		# The stack fills its collar: no camera sees its inner wall (LowPolyMesh.inner_unseen).
		m.inner_unseen = true
		m.ring(radius * 0.95, radius * 1.3, 0.1, 16, foot, collar)
		m.inner_unseen = false
		# The stack fills its collar: no camera sees its inner wall (LowPolyMesh.inner_unseen).
		m.inner_unseen = true
		m.ring(radius * 0.8, radius * 1.15, 0.08, 16, foot + Vector3(0, height * 0.82, 0), collar)
		m.inner_unseen = false
	var mouth := foot + Vector3(0, height, 0)
	m.ring(radius * 0.55, radius * 0.95, 0.06, 16, mouth, GOLD_ROUND if gold else Parts.GUNMETAL)
	m.disc(radius * 0.56, 16, mouth + Vector3(0, 0.03, 0), GLOW)


## The bulky fabricator: a cream hall and roof block with a broad orange band round the hall's
## top, a furnace in its front, a fat orange press arm hammering a black anvil beside it. A second
## arm at 2, a chimney cluster at 3. The presses strike together, sparks bursting out round the
## anvils' heads at each strike and sinking back, the furnace mouth pulses and the molten pour runs
## out of it.
##
## From 4 the hall stands a storey taller and the stacks taller with chrome collars: L4 a chrome
## hall and roof block, cyan strips up the furnace mouth's posts, the press heads and the front
## slabs' caps chrome; L5 the furnace a forge standing out from the hall's front, its mouth twice
## as big, a fourth stack and a cyan band round the roof block; L6 the hall obsidian under chrome
## armour slabs, violet veins between the side slabs, a violet band under the orange one and the
## pour crystal pink; L7 a forge ring hovering over the front press's head, turning, obsidian
## rimmed in violet with crystal studs that show its turn; L8 a second over the back press,
## turning the other way, the roof block gold, filigree along the orange band, the antimatter core
## glowing in a crowned gold ring on the block, a glowing violet ingot on each anvil for the heads
## to strike and the sparks violet. Every stack smokes, the smoke rising and fading, crystal-lit
## from the Obsidian tier.
static func build_heavy_fabricator(p: Parts, level: int) -> void:
	var m := p.body
	var g := Parts.PAD_HEIGHT
	var chrome := p.tier >= Parts.Tier.CHROME
	var obsidian := p.tier >= Parts.Tier.OBSIDIAN
	var crown := p.tier >= Parts.Tier.CROWN
	Parts.foundation(m, 3)
	var tall := 1.4 if chrome else 1.0
	var hall := Vector3(-0.42, g, -0.42)
	m.box_chamfered(Vector3(1.76, tall, 1.76), 0.08, hall, _plating(p.tier, Parts.HULL_LIGHT))
	var block := hall + Vector3(-0.18, tall, -0.18)
	# The roof block: gold at Crown, the trim's gold on a slab this size (filigree's stripes read as
	# lemon on it).
	var roof_surf := Parts.HULL_LIGHT
	if crown:
		roof_surf = Parts.GOLD_TRIM
	elif chrome:
		roof_surf = Parts.CHROME
	m.box_chamfered(Vector3(1.2, 0.4, 1.2), 0.08, block, roof_surf)
	# Armour slabs down the sides, cream plate on the cream hall, chrome over the obsidian one.
	var slab := Parts.CHROME if obsidian else PLATE_LIGHT
	for z: float in [-1.0, -0.45, 0.1]:
		m.box_chamfered(Vector3(0.1, tall - 0.2, 0.45), 0.03, Vector3(0.5, g + 0.06, z), slab)
	for x: float in [-1.12, 0.22]:
		m.box_chamfered(Vector3(0.36, tall - 0.2, 0.1), 0.03, Vector3(x, g + 0.06, 0.5), slab)
	if level >= 2:
		for x: float in [-1.12, 0.22]:
			m.box_chamfered(Vector3(0.38, 0.12, 0.14), 0.03, Vector3(x, g + tall - 0.14, 0.5), Parts.CHROME if chrome else DARK_PLATE)
	if level >= 5:
		m.lathe(PackedVector2Array([Vector2(0.86, 0), Vector2(0.86, 0.1)]), 4, block + Vector3(0, 0.16, 0), _glow(p.tier),
			Vector3(0, 45, 0))
	# The orange band round the hall's top, proud of the slabs, across the faces the camera sees.
	m.lathe(PackedVector2Array([Vector2(1.42, 0), Vector2(1.42, 0.2), Vector2(1.3, 0.2)]), 4, hall + Vector3(0, tall - 0.2, 0),
		ORANGE, Vector3(0, 45, 0))
	if obsidian:
		# Violet veins between the side slabs, a violet band under the orange one.
		for z: float in [-0.725, -0.175]:
			m.box(Vector3(0.02, tall - 0.38, 0.08), Vector3(0.465, g + 0.08, z), VIOLET_PANEL)
		m.lathe(PackedVector2Array([Vector2(1.4, 0), Vector2(1.4, 0.06)]), 4, hall + Vector3(0, tall - 0.3, 0), VIOLET_RIB,
			Vector3(0, 45, 0))
	if crown:
		# Filigree along the orange band, and the core furnace on the block's top, the face the
		# camera sees: a violet core dome in a gold ring under a crown.
		m.lathe(PackedVector2Array([Vector2(1.44, 0), Vector2(1.44, 0.12)]), 4, hall + Vector3(0, tall - 0.16, 0), Parts.FILIGREE,
			Vector3(0, 45, 0))
		var core := block + Vector3(0.3, 0.4, 0.3)
		Parts.torus(m, 0.2, 0.04, 16, 6, core, GOLD_ROUND)
		m.dome(0.2, 0.22, 16, 6, core + Vector3(0, 0.02, 0), Parts.CORE_GLOW)
		for k: int in 4:
			var degrees := 45.0 + 90.0 * k
			m.cone(0.035, 0.2, 8, core + Parts.around(0.2, degrees, 0.06), GOLD_ROUND, Parts.facing(Parts.around(0.4, degrees, 1.0)))
	_furnace(m, Vector3(-0.45, g, 0.48), level, p.tier)
	# The press arms on the hall's roof over their anvils, which stand far enough out that the heads
	# clear the hall's top band at the top of their stroke.
	var anvils: Array[float] = [0.85]
	if level >= 2:
		anvils.append(-0.85)
	_press_arm(m, Vector3(-0.15, g + tall, 0.1), Vector3(ANVIL_X, g, 0.85), crown)
	if level >= 2:
		_press_arm(m, Vector3(-0.15, g + tall, -0.95), Vector3(ANVIL_X, g, -0.85), crown)
	_presses(p, Vector3(ANVIL_X, g, 0), anvils, level)
	# Exhausts on the roof block: one stack, a cluster of three at 3, taller and collared from 4,
	# four at 5, each smoking (crystal-lit from the Obsidian tier).
	var gold := p.tier >= Parts.Tier.GOLD
	var taller := 0.2 if level >= 4 else 0.0
	var collar: Surf = Parts.CHROME_ROUND if level >= 4 else null
	var roof := g + tall + 0.4
	# [foot, radius, height] of each stack, in the order the levels add them.
	var stacks: Array[Array] = [[Vector3(-0.95, roof, -0.95), 0.14, 0.55 + taller]]
	if level >= 3:
		stacks.append([Vector3(-0.55, roof, -1.05), 0.12, 0.75 + taller])
		stacks.append([Vector3(-1.02, roof, -0.55), 0.1, 0.4 + taller])
	if level >= 5:
		stacks.append([Vector3(-0.6, roof, -0.6), 0.11, 0.6])
	for i: int in stacks.size():
		var foot: Vector3 = stacks[i][0]
		var height: float = stacks[i][2]
		_stack(m, foot, stacks[i][1], height, gold, collar)
		Parts.puffs(m, foot + Vector3(0, height, 0), 0.29 * i, 4, 8, 3, CRYSTAL_SMOKE if obsidian else Parts.SMOKE)


## The heavy fabricator's furnace (_heavy_fabricator's), its mouth on the hall's front at `mouth`:
## the glowing mouth between dark posts under a lintel (in the tier's trim), cyan strips up the
## posts from the Chrome tier, and the glowing slag trough running out of it. From 5 a forge stands
## out from the hall's front, in the tier's plating, its mouth twice as big and the trough before
## it.
static func _furnace(m: LowPolyMesh, mouth: Vector3, level: int, tier: int) -> void:
	var size := Vector2(0.6, 0.55)
	var trough := 0.75
	if level >= 5:
		m.box_chamfered(Vector3(0.98, 1.08, 0.4), 0.05, mouth + Vector3(0, 0, 0.18), _plating(tier, Parts.HULL_LIGHT))
		# An orange hood over it, reaching out over the mouth, the forge's bold step.
		m.box_chamfered(Vector3(1.04, 0.18, 0.56), 0.05, mouth + Vector3(0, 1.08, 0.24), ORANGE)
		mouth += Vector3(0, 0, 0.4)
		size = Vector2(0.8, 0.8)
		trough = 0.45
	m.box(Vector3(size.x, size.y, 0.02), mouth, GLOW_PULSE)
	m.box(Vector3(size.x - 0.1, size.y - 0.13, 0.02), mouth + Vector3(0, 0, 0.01), HOT_PULSE.phased(0.5))
	var post := size.x * 0.5 + 0.07
	for side: float in [-1.0, 1.0]:
		m.box_chamfered(Vector3(0.14, size.y + 0.07, 0.16), 0.04, mouth + Vector3(side * post, 0, 0.02), DARK_PLATE)
		if tier >= Parts.Tier.CHROME:
			m.box(Vector3(0.05, size.y - 0.07, 0.02), mouth + Vector3(side * post, 0.06, 0.105), _glow(tier))
	m.box_chamfered(Vector3(size.x + 0.3, 0.16, 0.2), 0.04, mouth + Vector3(0, size.y + 0.05, 0.03), _trim(tier, DARK_PLATE))
	var obsidian := tier >= Parts.Tier.OBSIDIAN
	var run := Vector3(0, 0, trough * 0.5 + 0.05)
	m.box_chamfered(Vector3(0.36, 0.06, trough), 0.02, mouth + run, DARK_PLATE)
	m.box(Vector3(0.2, 0.02, trough - 0.03), mouth + run + Vector3(0, 0.06, 0), CRYSTAL_POUR if obsidian else POUR)
	m.box(Vector3(0.08, 0.02, trough - 0.03), mouth + run + Vector3(0, 0.07, 0), HOT_CRYSTAL_POUR if obsidian else HOT_POUR)


## A press arm's still parts: an orange turret on the hall's roof at `shoulder`, a fat orange boom
## up to an elbow over the anvil standing at `anvil`, an orange ram cylinder down from the elbow
## with the gunmetal rod out of it that the head's piston slides in, the joints small and gunmetal,
## so the arm reads orange from across the base; and the anvil, black, its hazard band trimmed to
## its outline, wider than the head so the sparks burst out round it (_presses). At Crown a
## glowing violet ingot lies on it for the head to strike.
static func _press_arm(m: LowPolyMesh, shoulder: Vector3, anvil: Vector3, crown: bool) -> void:
	m.prism(0.34, 0.3, 0.24, 16, shoulder, ORANGE_ROUND)
	m.prism(0.2, 0.18, 0.06, 16, shoulder + Vector3(0, 0.24, 0), Parts.GUNMETAL)
	var pivot := shoulder + Vector3(0, 0.4, 0)
	var elbow := Vector3(anvil.x, shoulder.y + 1.0, anvil.z)
	m.prism(0.19, 0.19, 0.44, 16, pivot + Vector3(0, 0, -0.22), Parts.GUNMETAL, Vector3(90, 0, 0))
	Parts.beam(m, pivot, elbow, 0.38, ORANGE, 0.07)
	m.prism(0.19, 0.19, 0.44, 16, elbow + Vector3(0, 0, -0.22), Parts.GUNMETAL, Vector3(90, 0, 0))
	# The ram: an orange cylinder hanging from the elbow, the hydraulic line into its wall, and the
	# gunmetal rod below it, the piston always inside it (from 1.2 up).
	var sleeve := elbow - Vector3(0, 0.56, 0)
	m.prism(0.2, 0.2, 0.4, 16, sleeve, ORANGE_ROUND)
	m.prism(0.22, 0.22, 0.06, 16, sleeve, Parts.GUNMETAL)
	Parts.pipe(m, shoulder + Vector3(0.2, 0.24, 0), sleeve + Vector3(-0.2, 0.2, 0), 0.07, HULL_ROUND)
	Parts.pipe(m, sleeve, anvil + Vector3(0, 1.2, 0), 0.13, Parts.GUNMETAL)
	m.box_chamfered(Vector3(0.86, 0.3, 0.86), 0.05, anvil, Parts.GUNMETAL)
	m.box_chamfered(Vector3(0.87, 0.06, 0.87), 0.05, anvil + Vector3(0, 0.2, 0), Parts.HAZARD)
	if crown:
		m.box_chamfered(Vector3(0.4, INGOT, 0.22), 0.02, anvil + Vector3(0, 0.3, 0), BRIGHT_CORE)


## The presses' moving parts (_heavy_fabricator's), the anvils at `anvil` moved to each z in `rows`,
## each press two moving parts on its own phase, half a cycle apart, so they strike in turn: its head
## and piston hammering down onto its anvil (HAMMER: a slow lift, a fast fall and a hold), and its
## sparks, sunk inside the anvil at rest, bursting up out of it round the head as it strikes and
## sinking back (RECOIL, SPARK_PHASE on from the head, so its kick starts as the head lands). From
## the Chrome tier the heads are chrome; at Crown they strike the ingots, the sparks violet. From 7 a
## forge ring hovers over the front press's head, from 8 over the back press's, each a moving part
## turning the other way from the last (_forge_ring). Every one of them folds into the body, so the
## presses and rings may go past Parts.max_moving (Parts.extra_moving, approved for this model).
static func _presses(p: Parts, anvil: Vector3, rows: Array[float], level: int) -> void:
	var crown := p.tier >= Parts.Tier.CROWN
	var face := 0.3 + (INGOT if crown else 0.0)
	p.extra_moving = maxi(0, 2 * rows.size() + (2 if level >= 8 else (1 if level >= 7 else 0)) - Parts.max_moving(p.tier))
	for k: int in rows.size():
		var at := Vector3(0, 0, rows[k])
		var phase := 0.5 * k
		var head := p.moving(anvil + at + Vector3(0, face + PRESS_STROKE, 0),
			Motion.slide(Vector3.UP, PRESS_STROKE, PRESS_PERIOD, phase, Motion.Ease.HAMMER))
		Parts.pipe(head, Vector3(0, 0.36, 0), Vector3(0, 1.0, 0), 0.09, HULL_ROUND, 16, false)
		head.box_chamfered(Vector3(0.6, 0.38, 0.6), 0.08, Vector3.ZERO, Parts.CHROME if p.tier >= Parts.Tier.CHROME else ORANGE)
		head.box(Vector3(0.62, 0.08, 0.62), Vector3(0, 0.04, 0), Parts.GOLD_TRIM if p.tier >= Parts.Tier.GOLD else Parts.HAZARD)
		var sparks := p.moving(anvil + at + Vector3(0, 0.3, 0),
			Motion.slide(Vector3.UP, SPARK_LIFT, PRESS_PERIOD, fposmod(phase + SPARK_PHASE, 1.0), Motion.Ease.RECOIL))
		# Fat sparks rooted in the band between the head's square edge and the anvil's, leaning out,
		# all flashing together; sunk SPARK_LIFT under the anvil's top at rest, the whole spark inside
		# the anvil.
		for j: int in 8:
			var degrees := 22.5 + 45.0 * j
			var out := Parts.around(0.25, degrees, 1.0).normalized()
			var edge := 0.36 / maxf(absf(cos(deg_to_rad(degrees))), absf(sin(deg_to_rad(degrees))))
			sparks.cone(0.055, 0.26, 8, Parts.around(edge, degrees, -0.06),
				(VIOLET_SPARK if crown else SPARK).phased(fposmod(0.37 * k, 1.0)), Parts.facing(out))
	if level >= 7:
		_forge_ring(p, anvil + Vector3(0, RING_HEIGHT, rows[0]), 1.0)
	if level >= 8:
		_forge_ring(p, anvil + Vector3(0, RING_HEIGHT, rows[1]), -1.0)


## A forge ring hovering at `centre`, round a press's ram over its head: a moving part turning about
## the vertical at FORGE_RING_RATE, the way `turn` says, obsidian rimmed in violet, bobbing, three
## crystal studs on its top unevenly round it (Parts.spin_marks), so its turn shows.
static func _forge_ring(p: Parts, centre: Vector3, turn: float) -> void:
	var ring := p.moving(centre, Motion.spin(Vector3.UP, FORGE_RING_RATE * turn))
	ring.ring(0.46, 0.55, 0.06, 24, Vector3.ZERO, HOVER)
	ring.lathe(PackedVector2Array([Vector2(0.555, 0.01), Vector2(0.555, 0.05)]), 24, Vector3.ZERO, HOVER_RIM)
	ring.lathe(PackedVector2Array([Vector2(0.53, 0.062), Vector2(0.48, 0.062)]), 24, Vector3.ZERO, HOVER_RIM)
	Parts.spin_marks(ring, Vector3(0, 0.062, 0), 0.505, 0.1, HOVER_CRYSTAL)


## An observatory: a lab ring with screens round a central drum and dome, the dome cut by a
## glowing slit across it to the camera, a fat telescope out of the slit nodding along it, and a
## radar dish turning on a post on the ring's rim. A second ring storey at 2, a hologram of the
## lab's subject, an orb in two rings, floating over the dome at 3, the telescope at full size, a fat
## barrel with an orange collar and a cyan lens, at 4, gold at 5 (the collar, the dish and the orb on
## the dome's crown). The screens scroll, each at its own speed, the slit pulses, the telescope nods
## along it.
##
## From 6 the observatory rises as a tower, a wider chrome storey on its drum taller each level
## under a bigger dome, its telescope fatter and longer: L6 a chrome tower and dome, cyan screens all
## round the ring and a band of light round its lip, the radar's post taller; L7 to L10
## the tower a storey taller each level; L8 the rings obsidian, violet vein panels between the
## screens, a crystal lens in the telescope and the hologram violet; L9 a ring of rings hovering
## round the hologram, raised clear of the telescope's nod, turning; L10 gold filigree bands on the
## rings and the dome's seams, a violet core beacon on the dome's crown and the hologram's rings
## gold.
static func build_research_lab(p: Parts, level: int) -> void:
	var m := p.body
	var g := Parts.PAD_HEIGHT
	var chrome := p.tier >= Parts.Tier.CHROME
	var obsidian := p.tier >= Parts.Tier.OBSIDIAN
	var crown := p.tier >= Parts.Tier.CROWN
	var screen := CYAN_SCREEN if chrome else SCREEN_FLOW
	Parts.foundation(m, 3)
	# The lab's ring wall fills the orange ring: no camera sees its inner wall (LowPolyMesh.inner_unseen).
	m.inner_unseen = true
	m.ring(1.08, 1.13, 0.1, 24, Vector3(0, g, 0), ORANGE_ROUND)
	m.inner_unseen = false
	# From L6 the second ring and the tower hide the inner walls of both rings
	# (LowPolyMesh.inner_unseen); below it a sliver of them shows past the dome.
	m.inner_unseen = level >= 6
	m.lathe(PackedVector2Array([
		Vector2(1.08, 0), Vector2(1.08, 0.42), Vector2(1.0, 0.5), Vector2(0.66, 0.5), Vector2(0.66, 0),
	]), 24, Vector3(0, g, 0), _plating(p.tier, HULL_ROUND, true))
	m.inner_unseen = false
	_screen(m, 1.085, 5.0, g + 0.15, 0.36, 0.22, 0.6, screen)
	_screen(m, 1.085, 45.0, g + 0.15, 0.36, 0.22, 0.7, screen)
	m.box_chamfered(Vector3(0.28, 0.34, 0.08), 0.03, Parts.around(1.07, 92, g), DARK_PLATE, Vector3(0, -2, 0))
	m.box(Vector3(0.34, 0.05, 0.04), Parts.around(1.1, 92, g + 0.38), GLOW, Vector3(0, -2, 0))
	if level >= 6:
		# Screens all round the ring, violet vein panels in their place from the Obsidian tier,
		# and a band of light round the ring's lip.
		var slots: Array[float] = [-75.0, -35.0, 25.0, 130.0, 170.0, 210.0]
		for k: int in slots.size():
			if obsidian:
				m.box(Vector3(0.3, 0.26, 0.03), Parts.around(1.09, slots[k], g + 0.13), VIOLET_PANEL,
					Vector3(0, 90 - slots[k], 0))
			else:
				_screen(m, 1.085, slots[k], g + 0.15, 0.3, 0.22, 0.55 + 0.05 * k, screen)
		m.lathe(PackedVector2Array([Vector2(1.084, 0), Vector2(1.084, 0.05)]), 24, Vector3(0, g + 0.36, 0),
			_lab_band(p.tier))
	var drum := 0.75
	if level >= 2:
		m.inner_unseen = level >= 6
		m.lathe(PackedVector2Array([
			Vector2(0.95, 0), Vector2(0.95, 0.24), Vector2(0.88, 0.3), Vector2(0.66, 0.3), Vector2(0.66, 0),
		]), 24, Vector3(0, g + 0.5, 0), _plating(p.tier, MID_ROUND, true))
		m.inner_unseen = false
		_screen(m, 0.955, 25.0, g + 0.56, 0.3, 0.16, 0.65, screen)
		_screen(m, 0.955, 65.0, g + 0.56, 0.3, 0.16, 0.8, screen)
		drum = 1.05
	if level >= 6:
		var upper: Array[float] = [-15.0, 105.0, 145.0]
		for k: int in upper.size():
			_screen(m, 0.955, upper[k], g + 0.56, 0.26, 0.16, 0.6 + 0.1 * k, screen)
		if crown:
			m.lathe(PackedVector2Array([Vector2(0.955, 0), Vector2(0.955, 0.04)]), 24, Vector3(0, g + 0.5, 0),
				FILIGREE_ROUND)
	# The observatory: a drum, a dome with a glowing slit and the telescope out of it.
	m.prism(0.63, 0.63, drum, 24, Vector3(0, g, 0), Parts.CHROME_ROUND if chrome else MID_ROUND)
	_lab_radar(p, level)
	var centre := Vector3(0, g + drum, 0)
	if level >= 6:
		_lab_tower(p, centre, level)
		return
	m.ring(0.62, 0.69, 0.05, 24, centre, GLOW)
	if level >= 5:
		m.ring(0.62, 0.68, 0.05, 24, centre - Vector3(0, 0.08, 0), GOLD_ROUND)
	m.dome(0.62, 0.62, 16, 7, centre, HULL_ROUND)
	m.ring(0.6, 0.65, 0.18, 24, centre - SLIT_ACROSS * 0.09, GLOW_PULSE, Parts.facing(SLIT_ACROSS))
	_telescope(p, centre, 0.62, 0.14 if level < 4 else 0.22, 0.85 if level < 4 else 1.1)
	if level >= 5:
		m.orb(0.07, 16, 6, centre + Vector3(0, 0.66, 0), GOLD_ROUND)
	if level >= 3:
		# The hologram over the dome: an orb round a glowing core in two tilted rings, floating.
		var subject := centre + Vector3(0, 1.1, 0)
		_hologram(m, subject, HOLOGRAM, HOLOGRAM, HOLO_CORE)


## The research lab's telescope (_research_lab's and _lab_tower's), out of the slit of the dome of
## `dome` radius centred at `centre`: a fat barrel of `radius` from `start` of the way out of the
## dome to `reach` along `aim`, to the right of the view, so its length shows from the camera, an
## orange collar (gold from the Gold tier) near its mouth and a lens (a crystal one from the
## Obsidian tier). A moving part, it nods along the slit about the dome's centre.
static func _telescope(p: Parts, centre: Vector3, dome: float, radius: float, reach: float,
		aim: Vector3 = TELESCOPE_AIM, start: float = 0.85, nod: float = TELESCOPE_NOD) -> void:
	var telescope := p.moving(centre, Motion.swing(SLIT_ACROSS, nod, TELESCOPE_PERIOD))
	# The barrel cream, all gold at the Gold tier (the step L5 makes), chrome from the Chrome.
	var barrel := HULL_ROUND
	if p.tier >= Parts.Tier.CHROME:
		barrel = Parts.CHROME_ROUND
	elif p.tier >= Parts.Tier.GOLD:
		barrel = GOLD_ROUND
	Parts.pipe(telescope, aim * dome * start, aim * reach, radius, barrel)
	telescope.ring(radius - 0.02, radius + 0.06, radius * 0.6, 16, aim * (reach - radius * 0.9),
		GOLD_ROUND if p.tier >= Parts.Tier.GOLD else ORANGE_ROUND, Parts.facing(aim))
	if p.tier >= Parts.Tier.OBSIDIAN:
		telescope.dome(radius * 0.85, radius * 0.55, 16, 3, aim * reach, INLAY, Parts.facing(aim))
	else:
		telescope.disc(radius * 0.85, 16, aim * (reach + 0.005), CYAN_LENS, Parts.facing(aim))


## The research lab's radar (_research_lab's): a dish post on the ring's rim to the front left of
## the view, taller from 6, clear of the dome and from 6 of the tower as the dish turns, and the
## dish spinning on it at Parts.DISH_RATE, gold from the Gold tier, its feed glowing (a cyan lamp
## from the Chrome tier).
static func _lab_radar(p: Parts, level: int) -> void:
	var m := p.body
	var g := Parts.PAD_HEIGHT
	var big := level >= 6
	var foot := Parts.around(1.03, 135.0, g + 0.42)
	var top := Parts.dish_post(m, foot, 0.63 if big else 0.48, _plating(p.tier, Parts.GUNMETAL), 45.0)
	var radar := p.moving(top, Motion.spin(Vector3.UP, Parts.DISH_RATE))
	radar.box_chamfered(Vector3(0.14, 0.12, 0.14), 0.03, Vector3.ZERO, Parts.GUNMETAL)
	var tilt := Vector3(60, 90, 0)
	var hub := Vector3(0, 0.1, 0)
	var size := 0.28
	Parts.dish(radar, size, size * 0.37, hub, GOLD_ROUND if p.tier >= Parts.Tier.GOLD else HULL_ROUND, tilt)
	var axis := LowPolyMesh.turn(Vector3.UP, tilt)
	Parts.pipe(radar, hub + axis * 0.04, hub + axis * size * 0.8, 0.02, Parts.ROD)
	radar.orb(0.045, 16, 6, hub + axis * size * 0.8, CYAN_LAMP if p.tier >= Parts.Tier.CHROME else GLOW)


## The research lab's observatory tower from 6 (_research_lab's), on its drum's top at `foot`: a
## wider chrome storey, taller each level, with a band of light at its foot and window slits
## round it, under a bigger dome (chrome, with filigree seams at Crown) cut by the glowing slit;
## the fatter, longer telescope nodding along it, a crystal lens in it from the Obsidian tier; the
## hologram over the dome, violet from the Obsidian tier; from 9 a ring of rings hovering round
## it, turning, gold at Crown; at 10 a violet core beacon on the dome's crown under the hologram.
static func _lab_tower(p: Parts, foot: Vector3, level: int) -> void:
	var m := p.body
	var obsidian := p.tier >= Parts.Tier.OBSIDIAN
	var crown := p.tier >= Parts.Tier.CROWN
	var storeys: Array[float] = [0.45, 0.8, 1.05, 1.3, 1.5]
	var tall := storeys[mini(level, 10) - 6]
	m.lathe(PackedVector2Array([
		Vector2(0.63, 0), Vector2(0.7, 0.06), Vector2(0.7, tall), Vector2(0, tall),
	]), 24, foot, Parts.CHROME_ROUND)
	m.lathe(PackedVector2Array([Vector2(0.705, 0.08), Vector2(0.705, 0.14)]), 24, foot, _lab_band(p.tier))
	# Window slits round the storey's front, lit in the tier's light.
	for k: int in 5:
		var degrees := -35.0 + 40.0 * k
		m.box(Vector3(0.1, tall - 0.3, 0.03), Parts.around(0.7, degrees, foot.y + 0.2), _glow(p.tier).phased(k / 5.0),
			Vector3(0, 90 - degrees, 0))
	var centre := foot + Vector3(0, tall, 0)
	const R := 0.74
	m.ring(R - 0.02, R + 0.06, 0.06, 24, centre, GLOW)
	m.ring(R - 0.02, R + 0.05, 0.06, 24, centre - Vector3(0, 0.09, 0), GOLD_ROUND)
	m.dome(R, R, 16, 7, centre, Parts.CHROME_ROUND)
	if crown:
		# Seams round the dome but where the telescope nods out of the slit.
		for k: int in 8:
			if k != 6 and k != 7:
				Parts.dome_seam(m, R, R, centre, 22.5 + 45.0 * k, Parts.FILIGREE)
		m.lathe(PackedVector2Array([Vector2(R + 0.065, 0), Vector2(R + 0.065, 0.06)]), 24, centre, FILIGREE_ROUND)
	m.ring(R - 0.02, R + 0.04, 0.22, 24, centre - SLIT_ACROSS * 0.11, GLOW_PULSE, Parts.facing(SLIT_ACROSS))
	# At 10 leaning lower, 37 degrees up, nodding TELESCOPE_NOD_LOW, so it clears the core beacon on
	# the dome's crown at the top of its nod and the dome's rings at the bottom.
	if level >= 10:
		_telescope(p, centre, R, 0.27, 1.4, TELESCOPE_AIM_LOW, 0.95, TELESCOPE_NOD_LOW)
	else:
		_telescope(p, centre, R, 0.27, 1.4)
	# The hologram over the dome, higher from 9 so its ring of rings clears the telescope's nod,
	# and at 10 over the core beacon.
	var lifts: Array[float] = [0.45, 0.45, 0.45, 0.95, 1.05]
	var subject := centre + Vector3(0, R + lifts[mini(level, 10) - 6], 0)
	if level >= 10:
		# The core beacon on the dome's crown: a bright orb on a gold mount between gold prongs,
		# a violet ring round it; filigree bands round the storey.
		var core := centre + Vector3(0, R - 0.02, 0)
		m.prism(0.24, 0.2, 0.08, 16, core, GOLD_ROUND)
		m.orb(0.23, 16, 6, core + Vector3(0, 0.3, 0), BRIGHT_CORE)
		Parts.torus(m, 0.25, 0.035, 16, 6, core + Vector3(0, 0.25, 0), Parts.CORE_GLOW)
		for k: int in 4:
			var degrees := 45.0 + 90.0 * k
			m.cone(0.035, 0.38, 8, core + Parts.around(0.22, degrees, 0.05), GOLD_ROUND,
				Parts.facing(Parts.around(0.3, degrees, 1.0)))
		for y: float in [0.3, tall - 0.12]:
			m.lathe(PackedVector2Array([Vector2(0.71, 0), Vector2(0.71, 0.07)]), 24, foot + Vector3(0, y, 0), FILIGREE_ROUND)
	else:
		m.orb(0.08, 16, 6, centre + Vector3(0, R + 0.04, 0), GOLD_ROUND)
	var holo := HOLO_VIOLET if obsidian else HOLOGRAM
	_hologram(m, subject, holo, GOLD_BOB if crown else holo, CORE_BOB if obsidian else HOLO_CORE)
	if level >= 9:
		# The ring of rings hovering round the hologram, turning: a ring with six upright rings
		# standing round it, obsidian rimmed in violet, gold at Crown.
		var gyro := p.moving(subject - Vector3(0, 0.05, 0), Motion.spin(Vector3.UP, -HOLOGRAM_RATE))
		gyro.ring(0.6, 0.68, 0.05, 24, Vector3.ZERO, GOLD_BOB.phased(0.6) if crown else HOVER)
		for k: int in 6:
			var degrees := 60.0 * k
			Parts.torus(gyro, 0.075, 0.022, 8, 6, Parts.around(0.64, degrees, -0.045), HOVER_RIM,
				Vector3(90, 90 - degrees, 0))
		# Crystal studs unevenly round its top between the upright rings (Parts.SPIN_MARKS), so its
		# turn shows: six even rings alone look still as they turn.
		for degrees: float in Parts.SPIN_MARKS:
			gyro.box(Vector3(0.1, 0.07, 0.1), Parts.around(0.64, degrees + 30.0, 0.05), HOVER_CRYSTAL, Vector3(0, -degrees - 30.0, 0))


## The lab's hologram floating at `subject`: an orb 0.3 in radius on `shell`'s tint and flags round
## a core glowing on `core`, so it reads brighter than a hologram alone, in two tilted rings on
## `rings`. The orb is on the crystal layer, its cells turning round it (FLOW_U at
## HOLOGRAM_PHASE), so it spins; all of it bobs on that phase, with the L9 ring of rings.
static func _hologram(m: LowPolyMesh, subject: Vector3, shell: Surf, rings: Surf, core: Surf) -> void:
	m.orb(0.14, 12, 4, subject, core.phased(HOLOGRAM_PHASE))
	m.orb(0.3, 16, 6, subject, Surf.make(MaterialKit.Layer.CRYSTAL, shell.tint, 1.0, shell.flags | Surf.FLOW_U, true, true,
		HOLOGRAM_PHASE))
	for tilt: Vector3 in [Vector3(35, 0, 0), Vector3(0, 0, -35)]:
		m.lathe(PackedVector2Array([Vector2(0.44, 0), Vector2(0.44, 0.03), Vector2(0.39, 0.03)]), 16,
			subject, rings.phased(HOLOGRAM_PHASE), tilt)


## The lab's band of light round a ring's lip: cyan at the Chrome tier, violet veins from the
## Obsidian tier, gold filigree at Crown.
static func _lab_band(tier: int) -> Surf:
	return FILIGREE_ROUND if tier >= Parts.Tier.CROWN else _strip(tier)


## A flat screen on a round wall of `radius`, at `degrees` around it, its bottom at `y`, its
## rows scrolling at the FLOW speed `speed`, on `surface` (SCREEN_FLOW unless given).
static func _screen(m: LowPolyMesh, radius: float, degrees: float, y: float, width: float,
		height: float, speed: float, surface: Surf = SCREEN_FLOW) -> void:
	m.box_chamfered(Vector3(width, height, 0.04), 0.015, Parts.around(radius, degrees, y),
		surface.phased(speed), Vector3(0, 90 - degrees, 0))


## Vats of glowing green nanite goo seen through glass bands, round a pump block, with pipes
## and their elbows running between them. A vat more at each level; gold rims at 4. The goo
## laps round every vat under its bright meniscus, bubbles rise through it, the pipes and the
## pump's screens flow, and a stirrer turns in the big vat's open top. That vat, 0.62 in radius
## with its open top 0.5 in radius, is the main mass the others stand round.
##
## From 5 the vats stand taller at each level and the pump block rises to a tower: L5 chrome vats
## with cyan rims, a chrome pump tower and cyan pipes; L6 a sixth vat, a tall column on the right;
## L7 obsidian
## vats veined violet, their rims glowing violet, crystal elbows on the pipes, the goo brighter
## in taller glass, and a stirrer ring hovering over the big vat, turning against the stirrer;
## L8 gold filigree rims and gold caps and the antimatter core glowing on the pump tower in a gold
## crown.
static func build_nanite_foundry(p: Parts, level: int) -> void:
	var m := p.body
	var g := Parts.PAD_HEIGHT
	var chrome := p.tier >= Parts.Tier.CHROME
	var obsidian := p.tier >= Parts.Tier.OBSIDIAN
	Parts.foundation(m, 3)
	# The pump block in the middle, with goo screens and a vent; a chrome tower from 5.
	var pump := Vector3(0.1, g, 0.1)
	var tower := 0.45
	if level >= 5:
		var towers: Array[float] = [0.75, 0.85, 1.0, 1.15]
		tower = towers[mini(level, 8) - 5]
		_pump_tower(p, pump, tower, level)
	else:
		m.box_chamfered(Vector3(0.5, 0.45, 0.5), 0.05, pump, Parts.HULL_LIGHT)
		m.box_chamfered(Vector3(0.3, 0.18, 0.03), 0.01, pump + Vector3(0, 0.16, 0.25), GOO_SCREEN)
		m.box_chamfered(Vector3(0.03, 0.18, 0.3), 0.01, pump + Vector3(0.25, 0.16, 0), GOO_SCREEN)
		m.box_chamfered(Vector3(0.3, 0.1, 0.3), 0.03, pump + Vector3(0, 0.45, 0), VENT)
	# [position, radius, height] of each vat, in the order the levels add them.
	var vats: Array[Array] = [
		[Vector3(-0.62, g, -0.62), 0.62, 1.35],
		[Vector3(0.68, g, -0.72), 0.38, 1.0],
		[Vector3(-0.72, g, 0.66), 0.38, 0.9],
		[Vector3(0.78, g, 0.62), 0.32, 0.75],
		[Vector3(0.02, g, 1.0), 0.26, 0.6],
	]
	if level >= 6:
		vats.append([Vector3(0.98, g, -0.02), 0.27, 1.25])
	# Taller vats from 5, the arch, the stirrer and the lids raised with the first two.
	var grows: Array[float] = [1.0, 1.25, 1.35, 1.55, 1.65]
	var grow := grows[clampi(level - 4, 0, 4)]
	var lids := Vector2(1.33, 0.98)
	var stir := 1.3
	if level >= 5:
		lids = Vector2(1.35 * grow - 0.02, 1.0 * grow - 0.02)
		stir = 1.35 * grow - 0.05
	var pipe := PIPE_FLOW
	if chrome:
		pipe = CYAN_PIPE
	# An arch of pipe over from the big vat's lid into the next one's.
	var big: Vector3 = vats[0][0] + Vector3(0.56, lids.x, -0.02)
	var second: Vector3 = vats[1][0] + Vector3(-0.16, lids.y, 0.01)
	_goo_pipe(m, PackedVector3Array([
		big, big + Vector3(0, 0.2, 0), Vector3(second.x, big.y + 0.2, second.z), second,
	]), pipe, obsidian)
	# The stirrer: a hub with two crossed paddles turning in the big vat's goo.
	var stirrer := p.moving(vats[0][0] + Vector3(0, stir, 0), Motion.spin(Vector3.UP, STIRRER_RATE))
	stirrer.prism(0.1, 0.08, 0.14, 12, Vector3(0, -0.02, 0), ORANGE_ROUND)
	for yaw: float in [0.0, 90.0]:
		stirrer.box_chamfered(Vector3(0.76, 0.08, 0.07), 0.02, Vector3(0, -0.04, 0), ORANGE, Vector3(0, yaw, 0))
	for i: int in mini(level + 1, vats.size()):
		var spot: Vector3 = vats[i][0]
		var radius: float = vats[i][1]
		var height: float = vats[i][2]
		height *= grow
		_vat(m, spot, radius, height, p.tier, i, 0.36 if level >= 7 else 0.28)
		if i < 3 or i == 5:
			# Out of the vat's upper shell, down to the pad and along it into the pump.
			var toward := Vector3(pump.x - spot.x, 0, pump.z - spot.z).normalized()
			var high := spot + toward * (radius + 0.16) + Vector3(0, height * 0.8, 0)
			var low := Vector3(high.x, g + 0.1, high.z)
			_goo_pipe(m, PackedVector3Array([
				spot + toward * (radius - 0.04) + Vector3(0, height * 0.8, 0), high, low,
				pump + Vector3(0, 0.1, 0) - toward * 0.2,
			]), pipe, obsidian)
		else:
			# A short pipe across to the vat it stands next to.
			var next: Vector3 = vats[i - 2][0]
			var toward := Vector3(next.x - spot.x, 0, next.z - spot.z).normalized()
			var y := Vector3(0, height * 0.82, 0)
			Parts.pipe(m, spot + toward * (radius - 0.04) + y, next - toward * 0.2 + y, 0.05, pipe,
				10, false)
	if level >= 7:
		# The stirrer ring hovering over the big vat, turning against the stirrer: obsidian rimmed
		# in violet, four crystal vanes pointing in.
		var hover := p.moving(vats[0][0] + Vector3(0, stir + 0.42, 0), Motion.spin(Vector3.UP, -STIRRER_RATE * 0.5))
		hover.ring(0.44, 0.56, 0.06, 24, Vector3.ZERO, HOVER)
		hover.lathe(PackedVector2Array([Vector2(0.565, 0.01), Vector2(0.565, 0.05)]), 24, Vector3.ZERO, HOVER_RIM)
		hover.lathe(PackedVector2Array([Vector2(0.54, 0.062), Vector2(0.46, 0.062)]), 24, Vector3.ZERO, HOVER_RIM)
		for k: int in 4:
			var degrees := 45.0 + 90.0 * k
			hover.cone(0.04, 0.16, 8, Parts.around(0.45, degrees, 0.03), HOVER_CRYSTAL,
				Parts.facing(Parts.around(-1.0, degrees, 0.0)))


## The pump tower from 5 (_nanite_foundry's), on `foot`, `tall` high: a chrome block with goo
## screens on its faces to the camera, a cyan band round its top and a vent on its roof; at 8 a
## filigree band and the antimatter core on the roof instead, a bright orb on a gold mount between
## gold prongs with a violet ring round it.
static func _pump_tower(p: Parts, foot: Vector3, tall: float, level: int) -> void:
	var m := p.body
	m.box_chamfered(Vector3(0.5, tall, 0.5), 0.05, foot, Parts.CHROME)
	for k: int in 2:
		var y := 0.16 + 0.3 * k
		m.box_chamfered(Vector3(0.3, 0.2, 0.03), 0.01, foot + Vector3(0, y, 0.25), GOO_SCREEN)
		m.box_chamfered(Vector3(0.03, 0.2, 0.3), 0.01, foot + Vector3(0.25, y, 0), GOO_SCREEN)
	var band := Parts.FILIGREE if level >= 8 else _glow(p.tier)
	m.lathe(PackedVector2Array([Vector2(0.37, 0), Vector2(0.37, 0.06)]), 4, foot + Vector3(0, tall - 0.12, 0), band,
		Vector3(0, 45, 0))
	var roof := foot + Vector3(0, tall, 0)
	if level < 8:
		m.box_chamfered(Vector3(0.3, 0.1, 0.3), 0.03, roof, VENT)
		return
	m.prism(0.22, 0.18, 0.08, 16, roof, GOLD_ROUND)
	m.orb(0.2, 16, 6, roof + Vector3(0, 0.28, 0), BRIGHT_CORE)
	Parts.torus(m, 0.22, 0.03, 16, 6, roof + Vector3(0, 0.24, 0), Parts.CORE_GLOW)
	for k: int in 4:
		var degrees := 45.0 + 90.0 * k
		m.cone(0.03, 0.34, 8, roof + Parts.around(0.2, degrees, 0.05), GOLD_ROUND,
			Parts.facing(Parts.around(0.3, degrees, 1.0)))


## A pipe of goo through `points` with ball elbows (Parts.pipe_run), ten-sided, on `surface`; with
## `crystal` a crystal knuckle glowing round each elbow.
static func _goo_pipe(m: LowPolyMesh, points: PackedVector3Array, surface: Surf, crystal: bool) -> void:
	Parts.pipe_run(m, points, 0.05, surface, 10)
	if crystal:
		for i: int in range(1, points.size() - 1):
			m.orb(0.085, 12, 4, points[i], INLAY.phased(0.3 * i))


## A vat standing on `foot`, the `index`th of the foundry's: an armoured lower shell, a band of
## glowing goo lapping round behind glass framed by rims, a bright meniscus at its surface and
## bubbles rising up it, and an upper shell with a chamfered lid and an orange cap. The first vat
## is open at the top instead, over a swirl of goo for the stirrer to turn in. `glass` is the goo
## band's share of the height. The tier paints it: gold rims from the Gold tier; chrome shells and
## cyan rims at the Chrome tier; obsidian shells veined violet, violet rims and the goo brighter
## from the Obsidian tier; at Crown filigree rims and gold caps.
static func _vat(m: LowPolyMesh, foot: Vector3, radius: float, height: float, tier: int, index: int,
		glass: float = 0.28) -> void:
	var band := height * 0.4
	var lit := height * glass
	var rim := radius + 0.035
	var gold := tier >= Parts.Tier.GOLD
	var bright := tier >= Parts.Tier.OBSIDIAN
	var lower := _plating(tier, ARMOUR_ROUND, true)
	var upper_shell := _plating(tier, HULL_ROUND, true)
	var rims := GOLD_ROUND if gold else ARMOUR_ROUND
	var upper_rim := GOLD_ROUND if gold else HULL_ROUND
	if tier >= Parts.Tier.CROWN:
		rims = FILIGREE_ROUND
		upper_rim = FILIGREE_ROUND
	elif tier >= Parts.Tier.CHROME:
		rims = _glow(tier)
		upper_rim = _glow(tier)
	m.lathe(PackedVector2Array([Vector2(radius, 0), Vector2(radius, band - 0.05)]), 16, foot, lower)
	# The rim's underside faces the ground, which the camera never sees, so it is left out.
	m.lathe(PackedVector2Array([
		Vector2(rim, band - 0.05), Vector2(rim, band), Vector2(radius - 0.03, band),
	]), 16, foot, rims)
	# The goo laps slowly round the vat, each a little faster than the one before (0.16 to 0.36
	# repeats a second), under a bright meniscus standing just proud of it at its surface.
	m.lathe(PackedVector2Array([Vector2(radius - 0.03, 0), Vector2(radius - 0.03, lit - 0.045)]), 16,
		foot + Vector3(0, band, 0), (GOO_BRIGHT if bright else GOO_FLOW).phased(0.54 + 0.01 * index))
	m.lathe(PackedVector2Array([Vector2(radius - 0.008, lit - 0.045), Vector2(radius - 0.008, lit)]), 16,
		foot + Vector3(0, band, 0), MENISCUS)
	# Two bubbles a vat, half a climb apart, rising up the goo's face. RISE drifts a part
	# RISE_DRIFT sideways in world space as it climbs, so in plan a bubble rides a straight chord of
	# the vat: it is placed so that chord runs at right angles to the vat's radius at its middle
	# (123.7 degrees round, on the side the camera sees), the middle standing just proud of the goo
	# and both ends, its start and 0.9 of its climb (where its fade leaves it under 0.1 alpha), just
	# inside the shell. So it shows on the goo's face through the band and stays inside the opaque
	# shell above it. A vat too short to keep the climb under its lid's chamfer starts them lower,
	# in the lower shell, or, under 0.78 tall, has none.
	const BUBBLE_SIZE := 0.035
	var start := minf(band + 0.03, height - 0.75)
	if start >= 0.03:
		var drift := RISE_DRIFT * 0.9
		var across := Vector3(-drift.z, 0, drift.x).normalized()
		var ends := radius - BUBBLE_SIZE - 0.005
		var middle := across * sqrt(ends * ends - drift.length_squared() * 0.25)
		# The second a size smaller: half a cycle apart, they would otherwise be one shape twice.
		for k: int in 2:
			m.orb(BUBBLE_SIZE * (1.0 - 0.15 * k), 8, 2, foot + middle - drift * 0.5 + Vector3(0, start, 0),
				BUBBLE.phased(fposmod(0.37 * index + 0.5 * k, 1.0)))
	var upper := band + lit
	var top := height - upper
	# The upper rim stands flush with the shell, so it never hides the meniscus under it.
	m.lathe(PackedVector2Array([Vector2(radius + 0.005, 0), Vector2(radius + 0.005, 0.05), Vector2(radius, 0.05)]), 16,
		foot + Vector3(0, upper, 0), upper_rim)
	if bright:
		# Violet veins round the lower and the upper shell.
		m.lathe(PackedVector2Array([Vector2(radius + 0.005, 0), Vector2(radius + 0.005, 0.1)]), 16,
			foot + Vector3(0, band * 0.4, 0), Parts.VEINS)
		m.lathe(PackedVector2Array([Vector2(radius + 0.005, 0), Vector2(radius + 0.005, 0.1)]), 16,
			foot + Vector3(0, upper + 0.05 + (top - 0.13) * 0.45, 0), Parts.VEINS)
	if index == 0:
		m.lathe(PackedVector2Array([
			Vector2(radius, 0.05), Vector2(radius, top - 0.08), Vector2(radius - 0.08, top),
			Vector2(radius - 0.12, top), Vector2(radius - 0.12, top - 0.05),
		]), 16, foot + Vector3(0, upper, 0), upper_shell)
		m.disc(radius - 0.12, 16, foot + Vector3(0, height - 0.05, 0), GOO_BRIGHT_SWIRL if bright else GOO_SWIRL)
		return
	m.lathe(PackedVector2Array([
		Vector2(radius, 0.05), Vector2(radius, top - 0.08), Vector2(radius - 0.08, top), Vector2(0, top),
	]), 16, foot + Vector3(0, upper, 0), upper_shell)
	m.prism(radius * 0.42, radius * 0.34, 0.1, 16, foot + Vector3(0, height, 0),
		GOLD_ROUND if tier >= Parts.Tier.CROWN else ORANGE_ROUND)


## A drydock: orange gantry cranes over a cradle holding a ship under construction, the ship the
## building's progress bar: at 1 its keel and three ribs, the hull to come a cyan hologram round
## them, the reactor glowing inside; at 2 its lower half plated under the hologram's upper half,
## engine bells on its stern; the gantries slim orange cantilevers on braced posts 0.22 across at
## the back, their beams gold, an orange crane cab on the first, chunky welding arms
## reaching down from them to the hull, each weld a flashing glow and a fat spark; two chunky
## orange cradle arms holding the hull's flank on the camera's side. The first gantry rides its
## rails along the dock, the welds flash and spark, and the reactor pulses (the engines too).
##
## From 3 the gantries stand taller at each level and the chocks lift the ship higher: L3 the hull
## complete, chrome, the reactor glowing through a port on the near flank, the gantries' posts
## chrome with cyan strips up them, the chrome rails and booth, the welds' sparks cyan; L4 the engine bank on
## the stern, its bells ringed in cyan, and a fourth gantry; L5 the hull's top in obsidian plates
## with glowing violet seams, a violet band along the chrome flank the camera sees, the gantries'
## posts obsidian under gold beams, crystal arcs crackling from the welds onto the hull; L6 a
## bridge pod on the hull's near flank and a welder bot working low along it, sliding to and
## fro; L7 the ship crowned: gold rings round its prow and stern, gold fins, the antimatter
## reactor's light violet in its port, along the near flank, in a band round the stern and under a
## gold-ringed blister, gold caps on the gantries, and a second welder bot working high along the
## flank, sliding the other way.
static func build_drydock(p: Parts, level: int) -> void:
	var m := p.body
	var g := Parts.PAD_HEIGHT
	var chrome := p.tier >= Parts.Tier.CHROME
	var obsidian := p.tier >= Parts.Tier.OBSIDIAN
	var crown := p.tier >= Parts.Tier.CROWN
	Parts.foundation(m, 4)
	# The cradle: rails along the dock and orange chocks under the hull; chrome from the Chrome
	# tier, obsidian from the Obsidian, banded in the tier's light.
	for z: float in [-0.45, 0.45]:
		m.box_chamfered(Vector3(3.7, 0.08, 0.16), 0.03, Vector3(0, g, z), _plating(p.tier, Parts.GUNMETAL))
	# From 3 the chocks stand taller each level, lifting the ship higher in the cradle.
	var lifts: Array[float] = [0.0, 0.0, 0.1, 0.15, 0.2, 0.25, 0.3]
	var lift := lifts[clampi(level, 1, 7) - 1]
	for x: float in [-1.25, -0.4, 0.45, 1.3]:
		m.box_chamfered(Vector3(0.26, 0.36 + lift, 0.9), 0.04, Vector3(x, g, 0), ORANGE)
		if chrome:
			m.box(Vector3(0.28, 0.06, 0.92), Vector3(x, g + 0.22 + lift, 0), _strip(p.tier))
	# The hull lies along X, nose to +X. [radius, distance from the stern] down its profile, its
	# girth growing with the level.
	var scales: Array[float] = [1.35, 1.4, 1.45, 1.45, 1.5, 1.5, 1.55]
	var scale := scales[clampi(level, 1, 7) - 1]
	var stern := HULL_STERN
	var axis_y := g + 0.36 + lift + 0.55 * scale
	var profile := HULL_PROFILE
	var hull_at := Vector3(stern, axis_y, 0)
	# Round parts lie along +X: their axis, +Y, turned onto +X.
	var lie := Vector3(0, 0, -90)
	var scaled := PackedVector2Array()
	for point: Vector2 in profile:
		scaled.append(Vector2(point.x * scale, point.y))
	var hull_surf := Parts.CHROME_ROUND if chrome else HULL_ROUND
	if level >= 3:
		m.lathe(scaled, 24, hull_at, hull_surf, lie)
		m.ring(0.46 * scale, 0.56 * scale, 0.12, 24, Vector3(stern + 2.5, axis_y, 0), ORANGE_ROUND, lie)
		var canopy := Vector3(stern + 2.8, axis_y + 0.36 * scale, 0)
		m.dome(0.2, 0.14, 16, 4, canopy, Parts.GLASS, Vector3(0, 0, -20))
	else:
		# The keel along the hull's underside and three ribs; at 2 the lower half plated.
		m.box_chamfered(Vector3(3.2, 0.14, 0.18), 0.04, Vector3(stern + 1.7, axis_y - 0.55 * scale, 0), ARMOUR)
		for along: float in [0.7, 1.6, 2.5]:
			var radius := _hull_radius(profile, along) * scale + 0.02
			m.ring(radius - 0.09, radius, 0.12, 24, Vector3(stern + along, axis_y, 0), ARMOUR_ROUND, lie)
		if level >= 2:
			m.lathe(scaled, 24, hull_at, hull_surf, lie, -90.0, 90.0)
		# The hull to come, a hologram round them: all of it at 1, its upper half over the plating at 2,
		# so the plating shows clear of it.
		var plan := PackedVector2Array([Vector2(0, 0)])
		for point: Vector2 in scaled:
			plan.append(point + Vector2(0.01, 0))
		if level >= 2:
			m.lathe(plan, 24, hull_at, HOLO_HULL, lie, 90.0, 270.0)
		else:
			m.lathe(plan, 24, hull_at, HOLO_HULL, lie)
		m.orb(0.22, 16, 6, Vector3(stern + 0.9, axis_y, 0), GLOW_PULSE)
	if level >= 3:
		# Plated over, the reactor glows through a port on the near flank, aft, where the camera
		# sees it; the antimatter core's light violet at Crown.
		var port := Vector3(stern + 0.8, axis_y - 0.06, _hull_radius(profile, 0.8) * scale - 0.02)
		m.ring(0.13, 0.19, 0.05, 16, port, _plating(p.tier, Parts.GUNMETAL, true), Vector3(90, 0, 0))
		m.disc(0.135, 16, port + Vector3(0, 0, 0.045), BRIGHT_CORE if crown else GLOW_PULSE, Vector3(90, 0, 0))
	if level >= 4:
		_engine_bank(m, hull_at, scale, p.tier, level)
	elif level >= 2:
		for z: float in [-0.22, 0.22]:
			m.prism(0.11, 0.18, 0.22, 16, Vector3(stern + 0.1, axis_y - 0.1, z), Parts.GUNMETAL, -lie)
			m.disc(0.15, 16, Vector3(stern - 0.125, axis_y - 0.1, z), GLOW_PULSE.phased(0.25), -lie)
	if level >= 5:
		_hull_plates(m, profile, hull_at, scale, crown)
	if level >= 6:
		# The bridge on the hull's near flank forward of the welder bots, aft of the orange ring, where
		# the camera sees it under the gantries' beams: an obsidian pod under an orange cap, its window
		# band to the camera.
		var r := _hull_radius(profile, 2.32) * scale
		var bridge := Vector3(stern + 2.32, axis_y + 0.34 * r - 0.18, 0.94 * r - 0.1)
		m.box_chamfered(Vector3(0.36, 0.52, 0.3), 0.06, bridge, Parts.OBSIDIAN)
		m.box_chamfered(Vector3(0.4, 0.1, 0.34), 0.03, bridge + Vector3(0, 0.52, 0), _trim(p.tier, ORANGE))
		m.box(Vector3(0.26, 0.16, 0.02), bridge + Vector3(0, 0.26, 0.151), BRIGHT_CORE if crown else VIOLET_PANEL)
	if crown:
		# Gold rings round the prow and the stern.
		for along: float in [0.25, 2.9]:
			var radius := _hull_radius(profile, along) * scale
			m.ring(radius - 0.02, radius + 0.05, 0.14, 24, Vector3(stern + along, axis_y, 0), GOLD_ROUND, lie)
	# The cradle arms on the near side, holding the hull's flank from orange feet on the pad.
	for along: float in [0.3, 2.85]:
		var radius := _hull_radius(profile, along) * scale
		var x := stern + along
		var hold := Vector3(x, axis_y - radius * 0.34, radius * 0.94 + 0.06)
		var foot := Vector3(x, g, 1.4)
		m.box_chamfered(Vector3(0.34, 0.16, 0.34), 0.04, foot, _plating(p.tier, ARMOUR))
		Parts.beam(m, foot + Vector3(0, 0.12, 0), hold, 0.2, ORANGE, 0.05)
		m.box_chamfered(Vector3(0.26, 0.24, 0.16), 0.04, hold - Vector3(0, 0.12, 0), Parts.HAZARD)
	# The gantries, each with a welding arm reaching down to the hull. The first rides rails along
	# the dock, where the hull's radius hardly changes, so its weld stays on the hull.
	var tops: Array[float] = [2.25, 2.25, 2.45, 2.65, 2.85, 3.0, 3.15]
	var top := g + tops[clampi(level, 1, 7) - 1]
	m.box_chamfered(Vector3(0.84, 0.03, 0.12), 0.01, Vector3(-0.75, g, -1.6), Parts.GUNMETAL)
	var gantries: Array[float] = [-0.75, 0.55]
	if level >= 4:
		gantries = [-0.75, 0.15, 0.8, 1.45]
	elif level >= 2:
		gantries.append(1.45)
	var post := ORANGE
	var span := Parts.GOLD_TRIM if p.tier >= Parts.Tier.GOLD else ORANGE
	if obsidian:
		post = Parts.OBSIDIAN
	elif chrome:
		post = Parts.CHROME
	for k: int in gantries.size():
		var gx := gantries[k]
		var crane := m
		var at := Vector3(gx, 0, 0)
		if k == 0:
			crane = p.moving(at, Motion.slide(Vector3.RIGHT, 0.3, GANTRY_PERIOD))
			at = Vector3.ZERO
		# A slim cantilever on a post at the back, braced, its beam reaching out over the hull, so the
		# camera sees the ship under it; from the Chrome tier strips up the post's faces to the camera,
		# cyan, violet from the Obsidian tier; at Crown gold caps on the post and the beam's end.
		crane.box_chamfered(Vector3(0.32, 0.12, 0.32), 0.03, at + Vector3(0, g, -1.6), ORANGE)
		crane.box_chamfered(Vector3(0.22, top - g - 0.12, 0.22), 0.05, at + Vector3(0, g + 0.12, -1.6), post)
		if chrome:
			crane.box(Vector3(0.02, top - g - 0.3, 0.1), at + Vector3(0.111, g + 0.2, -1.6), _strip(p.tier))
			crane.box(Vector3(0.1, top - g - 0.3, 0.02), at + Vector3(0, g + 0.2, -1.489), _strip(p.tier))
		Parts.beam(crane, at + Vector3(0, top, -1.68), at + Vector3(0, top, 0.55), 0.16, span, 0.04)
		Parts.beam(crane, at + Vector3(0, top - 0.75, -1.5), at + Vector3(0, top - 0.02, -0.75), 0.14, post, 0.03)
		if crown:
			crane.box_chamfered(Vector3(0.24, 0.1, 0.24), 0.03, at + Vector3(0, top - 0.12, -1.6), Parts.GOLD_TRIM)
			crane.box_chamfered(Vector3(0.2, 0.2, 0.12), 0.03, at + Vector3(0, top - 0.1, 0.55), Parts.GOLD_TRIM)
		var trolley := at + Vector3(0, top - 0.16, 0.25)
		if k == 0:
			# The first gantry's crane cab, orange, its window to the camera.
			crane.box_chamfered(Vector3(0.36, 0.28, 0.34), 0.05, trolley + Vector3(0, -0.12, 0), ORANGE)
			crane.box(Vector3(0.26, 0.1, 0.02), trolley + Vector3(0, -0.02, 0.171), CAB_GLASS)
		else:
			crane.box_chamfered(Vector3(0.22, 0.14, 0.26), 0.03, trolley, ORANGE if chrome else Parts.GUNMETAL)
		# The welding arm: a chunky orange beam down to a gunmetal welding head over the hull.
		var surface := axis_y + _hull_radius(profile, gx - stern) * scale
		var tip := at + Vector3(0, surface + 0.16, 0.25)
		var arm_top := trolley.y - (0.12 if k == 0 else 0.0)
		crane.box_chamfered(Vector3(0.14, arm_top - tip.y - 0.1, 0.14), 0.03, tip + Vector3(0, 0.1, 0), ORANGE)
		crane.box_chamfered(Vector3(0.2, 0.12, 0.2), 0.03, tip, Parts.GUNMETAL)
		var spot := at + Vector3(0, surface + 0.04, 0.25)
		var phase := float(k) / gantries.size()
		if obsidian:
			_weld(crane, spot, phase, CRYSTAL_SPARK_ARC)
			# Crystal arcs crackling from the welding head onto the hull either side of the weld.
			for side: float in [-1.0, 1.0]:
				var hit := at + Vector3(side * 0.2, axis_y + _hull_radius(profile, gx + side * 0.2 - stern) * scale * 0.97, 0.22)
				Parts.arc(crane, tip + Vector3(side * 0.06, 0, 0), hit, 3, 0.03,
					CRYSTAL_SPARK_ARC.phased(fposmod(phase + 0.25 + 0.5 * side, 1.0)))
		else:
			_weld(crane, spot, phase, CYAN_SPARK_ARC if chrome else SPARK_ARC)
	# The control booth in the back corner, its mast on its outer end.
	var booth := Vector3(-1.5, g, -1.35)
	m.box_chamfered(Vector3(0.5, 0.45, 0.4), 0.05, booth, _plating(p.tier, Parts.HULL_LIGHT))
	m.box_chamfered(Vector3(0.4, 0.16, 0.03), 0.01, booth + Vector3(0, 0.24, 0.2), Parts.GLASS)
	_mast(m, booth + Vector3(-0.12, 0.45, -0.08), 0.35, GLOW)
	if level >= 6:
		# Welder bots working along the hull's flank to the camera (+Z), clear of the gantries'
		# arms and the cradle arms, sliding along it over its fat middle: from 6 one low, its torch
		# up at the lower hull; at 7 a second, high, its torch down at the upper, running the other
		# way. Their sparks land on a radius set between the middle's and the slide's ends', so they
		# stay on the hull.
		var middle := -0.3
		var hull := _hull_radius(profile, middle - stern) * scale - 0.03
		var welders: Array[Vector3] = [Vector3(axis_y - hull * 0.45, -25.0, 0.0)]
		if level >= 7:
			welders.append(Vector3(axis_y + hull * 0.55, 30.0, 0.5))
		for spec: Vector3 in welders:
			var at := Vector3(middle, spec.x, hull + 0.5)
			var angle := deg_to_rad(spec.y)
			var hit := Vector3(middle, axis_y + hull * sin(angle), hull * cos(angle))
			_welder(p, at, hit - at, spec.z)


## The engine bank on the drydock's stern from 4 (_drydock's), `stern` the hull's aft end on its
## axis: a block in the tier's plating, three engine bells out of it ringed in light (cyan, violet
## from the Obsidian tier) with their nozzles glowing; at 7 gold fins, the antimatter reactor
## glowing in a band round the stern and under a gold-ringed blister on its top, where the camera
## sees it.
static func _engine_bank(m: LowPolyMesh, stern: Vector3, scale: float, tier: int, level: int) -> void:
	var out := Vector3(0, 0, 90)
	m.box_chamfered(Vector3(0.3, 0.5 * scale, 0.7 * scale), 0.05, stern + Vector3(0.12, -0.25 * scale, 0),
		_plating(tier, Parts.GUNMETAL))
	for spec: Vector3 in [Vector3(0, 0.1, -0.2), Vector3(0, 0.1, 0.2), Vector3(0, -0.14, 0)]:
		var bell := stern + spec * scale
		m.prism(0.11, 0.16, 0.24, 16, bell + Vector3(-0.02, 0, 0), _plating(tier, Parts.GUNMETAL, true), out)
		m.ring(0.16, 0.185, 0.06, 16, bell + Vector3(-0.2, 0, 0), _glow(tier), out)
		# The glow a step inside the bell's mouth, clear of its rim's plane.
		m.disc(0.13, 16, bell + Vector3(-0.25, 0, 0), GLOW_PULSE.phased(0.25), out)
	if level < 7:
		return
	# Gold fins: two up and out over the stern, two out to the sides and down.
	for fin: Vector3 in [Vector3(0, 0.71, 0.71), Vector3(0, 0.71, -0.71), Vector3(0, -0.5, 0.87), Vector3(0, -0.5, -0.87)]:
		var root := stern + Vector3(0.45, 0, 0) + fin * 0.42 * scale
		var tip := root + fin * 0.34 + Vector3(-0.3, 0, 0)
		var back := root + Vector3(-0.42, 0, 0)
		var front := root + Vector3(0.35, 0, 0)
		var t := Vector3(0, -fin.z, fin.y) * 0.02
		m.polygon(PackedVector3Array([front + t, back + t, tip + t]), Parts.GOLD_TRIM)
		m.polygon(PackedVector3Array([front - t, tip - t, back - t]), Parts.GOLD_TRIM)
		m.polygon(PackedVector3Array([front + t, tip + t, tip - t, front - t]), Parts.GOLD_TRIM)
		m.polygon(PackedVector3Array([back - t, tip - t, tip + t, back + t]), Parts.GOLD_TRIM)
	# The reactor: a broad band of the core round the stern, a blister of it on top in a gold ring,
	# aft of the first gantry's reach.
	m.lathe(PackedVector2Array([Vector2(0.45 * scale, 0), Vector2(0.5 * scale, 0.26)]), 24, stern + Vector3(0.06, 0, 0),
		BRIGHT_CORE, Vector3(0, 0, -90))
	var blister := stern + Vector3(0.36, 0.5 * scale - 0.05, 0)
	Parts.torus(m, 0.22, 0.04, 16, 6, blister, GOLD_ROUND)
	m.dome(0.22, 0.2, 16, 4, blister + Vector3(0, 0.03, 0), BRIGHT_CORE)


## Obsidian plates over the hull's top from 5 (_drydock's), `stern` the hull's aft end on its axis:
## three plates from the near flank over the back, violet veins glowing in the seams between and
## round them, and a violet band glowing along the chrome flank below them, where the camera sees
## it, the antimatter reactor's light violet at Crown.
static func _hull_plates(m: LowPolyMesh, profile: PackedVector2Array, stern: Vector3, scale: float, crown: bool) -> void:
	for plate: Vector2 in [Vector2(0.42, 1.06), Vector2(1.14, 1.83), Vector2(1.91, 2.66)]:
		_hull_strip(m, profile, stern, scale, plate, 0.012, Vector2(128, 232), Parts.OBSIDIAN_ROUND)
		_hull_strip(m, profile, stern, scale, Vector2(plate.y, plate.y + 0.08), 0.016, Vector2(128, 232), Parts.VEINS)
	_hull_strip(m, profile, stern, scale, Vector2(0.34, 0.42), 0.016, Vector2(128, 232), Parts.VEINS)
	_hull_strip(m, profile, stern, scale, Vector2(0.34, 2.74), 0.018, Vector2(124, 128), Parts.VEINS)
	_hull_strip(m, profile, stern, scale, Vector2(0.4, 2.8), 0.014, Vector2(102, 116), BRIGHT_CORE if crown else VIOLET_PANEL)


## A strip over the hull from `along.x` to `along.y` from the stern (on its axis at `stern`),
## `proud` off it, swept round the hull between `degrees.x` and `degrees.y` (0 underneath, 90 to
## the camera's side, 180 on top). Its section follows the profile through every point of it in
## between, so it stands evenly proud of the hull along its whole length.
static func _hull_strip(m: LowPolyMesh, profile: PackedVector2Array, stern: Vector3, scale: float, along: Vector2,
		proud: float, degrees: Vector2, surface: Surf) -> void:
	var stops := PackedFloat32Array([along.x])
	for point: Vector2 in profile:
		if point.y > along.x and point.y < along.y:
			stops.append(point.y)
	stops.append(along.y)
	var section := PackedVector2Array()
	for at: float in stops:
		section.append(Vector2(_hull_radius(profile, at) * scale + proud, at - along.x))
	m.lathe(section, 24, stern + Vector3(along.x, 0, 0), surface, Vector3(0, 0, -90), degrees.x, degrees.y)


## A welder bot of the drydock's from 6, hovering at `at` on the hull's near flank, drawn at
## WELDER_SCALE times its size so it reads at the gameplay zoom: a compact cream body banded hazard
## with orange shoulders, so it pops against the chrome hull, one big cyan lens eye on the face to
## the camera, two gunmetal arms reaching from its back to nozzles aimed at `hit` (on the hull,
## relative to `at`), and a short cyan weld beam from between them to a fat flickering spark there
## (_spark_star). A moving part, it slides 0.6 either way along the hull every 6 seconds from
## `phase`.
static func _welder(p: Parts, at: Vector3, hit: Vector3, phase: float) -> void:
	const K := WELDER_SCALE
	var bot := p.moving(at, Motion.slide(Vector3.RIGHT, 0.6, 6.0, phase))
	bot.box_chamfered(Vector3(0.3, 0.2, 0.24) * K, 0.05 * K, Vector3(0, -0.1, 0) * K, Parts.HULL_LIGHT)
	bot.box(Vector3(0.32, 0.05, 0.2) * K, Vector3(0, 0.02, -0.01) * K, Parts.HAZARD)
	for side: float in [-1.0, 1.0]:
		bot.box_chamfered(Vector3(0.07, 0.09, 0.2) * K, 0.02 * K, Vector3(side * 0.18, -0.06, 0) * K, ORANGE)
	bot.prism(0.085 * K, 0.085 * K, 0.03 * K, 16, Vector3(0, 0, 0.115) * K, Parts.GUNMETAL, Vector3(90, 0, 0))
	bot.disc(0.065 * K, 16, Vector3(0, 0, 0.146) * K, CYAN_LENS, Vector3(90, 0, 0))
	var aim := hit.normalized()
	var root := aim * 0.2 * K
	for side: float in [-1.0, 1.0]:
		var tip := root + Vector3(side * 0.04, 0, 0) * K
		Parts.pipe(bot, Vector3(side * 0.1, -0.03, -0.1) * K, tip, 0.025 * K, Parts.GUNMETAL, 8, false)
		bot.cone(0.035 * K, 0.06 * K, 8, tip, Parts.GUNMETAL, Parts.facing(aim))
	Parts.pipe(bot, root + aim * 0.05 * K, hit, 0.025, WELD_BEAM, 6, false)
	_spark_star(bot, hit, SPARK.phased(phase))


## A welding point on the hull: a glowing arc flashing, `phase` into its blink, under a fat spark
## (_spark_star, hazard yellow unless `sparks_surf`) flickering and shaking off it.
static func _weld(m: LowPolyMesh, spot: Vector3, phase: float, sparks_surf: Surf = SPARK_ARC) -> void:
	m.orb(0.09, 16, 6, spot, WELD_BLINK.phased(phase))
	_spark_star(m, spot + Vector3(0, 0.04, 0), sparks_surf.phased(fposmod(phase + 0.05, 1.0)))


## A fat weld spark at `spot`: four short cones flaring up and out from it on `surface`, one
## phase, so the star flickers as one, about 0.2 across.
static func _spark_star(m: LowPolyMesh, spot: Vector3, surface: Surf) -> void:
	for out: Vector3 in [Vector3(1, 0.7, 0.2), Vector3(-1, 0.7, -0.2), Vector3(0.2, 0.7, 1), Vector3(-0.2, 0.7, -1)]:
		m.cone(0.045, 0.14, 8, spot, surface, Parts.facing(out))


## The radius of the hull's `profile` at `along` from the stern, between its points.
static func _hull_radius(profile: PackedVector2Array, along: float) -> float:
	for i: int in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		if along <= b.y:
			return lerpf(a.x, b.x, clampf((along - a.y) / (b.y - a.y), 0.0, 1.0))
	return 0.0


## A transmitter tower on a cream base block banded orange: four legs 0.16 across tapering to a
## big emitter orb, ringed with lights in cream housings, a big dish on its flank. Taller with a
## ring of lights more at each level. The rings blink in a chase up the tower, the dish circles it
## slowly on a collar, and the orb pulses and floats under a hologram halo sized to it.
##
## From 4 the tower climbs faster and the dish's collar sits between two rings: L4 chrome legs,
## base and ring housings, the rings' lights cyan; L5 a bigger dish and a broad band of light
## under each ring; L6 obsidian legs with violet veins down their faces, the rings' lights violet,
## a crystal emitter orb and an obsidian ring hovering round the tower's upper reach, turning,
## rimmed in violet; L7 gold filigree legs, the orb the antimatter core's bright violet
## under a gold halo and a violet hologram beam rising from it.
static func build_alliance_beacon(p: Parts, level: int) -> void:
	var m := p.body
	var g := Parts.PAD_HEIGHT
	var gold := p.tier >= Parts.Tier.GOLD
	var chrome := p.tier >= Parts.Tier.CHROME
	var obsidian := p.tier >= Parts.Tier.OBSIDIAN
	var crown := p.tier >= Parts.Tier.CROWN
	Parts.foundation(m, 3)
	# The base: a solid cream block banded orange (violet glowing over the band from the Obsidian
	# tier, on the faces the camera sees).
	m.box_chamfered(Vector3(1.9, 0.22, 1.9), 0.06, Vector3(0, g, 0), _plating(p.tier, Parts.HULL_LIGHT))
	m.box_chamfered(Vector3(1.94, 0.1, 1.94), 0.03, Vector3(0, g + 0.04, 0), ORANGE)
	if obsidian:
		m.box(Vector3(1.7, 0.04, 0.02), Vector3(0, g + 0.07, 0.971), VIOLET_PANEL)
		m.box(Vector3(0.02, 0.04, 1.7), Vector3(0.971, g + 0.07, 0), VIOLET_PANEL)
	var foot := g + 0.22
	m.box_chamfered(Vector3(1.3, 0.14, 1.3), 0.05, Vector3(0, foot, 0), Parts.HULL_DARK)
	foot += 0.14
	var height := 1.0 + 0.21 * level
	if level >= 4:
		var heights: Array[float] = [2.2, 2.5, 2.85, 3.0]
		height = heights[mini(level, 7) - 4]
	var top := foot + height
	var base := 0.5
	var crown_width := 0.13
	# The dish's collar, at 0.4 of the height; from 4 half way between the two rings round it.
	var seat := 0.4
	if level >= 4:
		seat = (floorf(0.4 * (level + 1)) + 0.5) / (level + 1)
	var mount := foot + height * seat
	var leg := Parts.HULL_LIGHT
	if crown:
		leg = FILIGREE_LEG
	elif obsidian:
		leg = Parts.OBSIDIAN
	elif chrome:
		leg = Parts.CHROME
	var corners: Array[Vector2] = [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]
	for c: Vector2 in corners:
		Parts.beam(m, Vector3(c.x * base, foot, c.y * base), Vector3(c.x * crown_width, top, c.y * crown_width), 0.16,
			leg)
		if obsidian and not crown:
			# A violet vein down the leg's outer edge, standing proud of it, in two runs that stop
			# short of the turning dish collar's band.
			var out := Vector3(c.x, 0, c.y) * 0.08
			var low := Vector3(c.x * base, foot, c.y * base)
			var high := Vector3(c.x * crown_width, top, c.y * crown_width)
			for run: Vector2 in [Vector2(0.1, mount - 0.14 - foot), Vector2(mount + 0.14 - foot, height - 0.1)]:
				Parts.beam(m, low.lerp(high, run.x / height) + out, low.lerp(high, run.y / height) + out, 0.08,
					VIOLET_PANEL, 0.01)
	# The stages between the rings, no braces across them, so the legs and rings read as a tower.
	var stops := PackedFloat32Array([0.0])
	for i: int in level:
		stops.append(float(i + 1) / (level + 1))
	stops.append(1.0)
	# The rings of lights, blinking in turn from the bottom up.
	var rings := stops.size() - 2
	var lamp := LAMP
	if obsidian:
		lamp = VIOLET_LAMP
	elif chrome:
		lamp = CYAN_LAMP
	for k: int in range(1, stops.size() - 1):
		var y := foot + height * stops[k]
		var radius := lerpf(base, crown_width, stops[k]) * 1.42 + 0.1
		m.ring(radius - 0.12, radius, 0.12, 24, Vector3(0, y - 0.06, 0), Parts.CHROME_ROUND if chrome else HULL_ROUND)
		# The housing fills the ring of lights: no camera sees its inner wall (LowPolyMesh.inner_unseen).
		m.inner_unseen = true
		m.ring(radius, radius + 0.035, 0.05, 24, Vector3(0, y - 0.025, 0),
			lamp.phased(fposmod(-float(k - 1) / rings, 1.0)))
		m.inner_unseen = false
		if level >= 5:
			# From 5 a broad band of light under each ring, cyan, violet from the Obsidian tier.
			# The housing and the legs hide the band's inside: no camera sees its inner wall (LowPolyMesh.inner_unseen).
			m.inner_unseen = true
			m.ring(radius - 0.01, radius + 0.06, 0.07, 24, Vector3(0, y - 0.13, 0), _glow(p.tier).phased(k / 8.0))
			m.inner_unseen = false
	# The big dish facing out from the tower on a collar that turns about it, between the rings
	# of lights at every level, so the dish circles the tower slowly; bigger from 5.
	# The collar a little wider than the rings of lights, so the dish's arm, rooted in it, clears the
	# legs' outer edges as it turns.
	var collar := lerpf(base, crown_width, seat) * 1.42 + 0.14
	var dish := p.moving(Vector3(0, mount, 0), Motion.spin(Vector3.UP, BEACON_DISH_RATE))
	dish.ring(collar - 0.12, collar, 0.12, 24, Vector3(0, -0.06, 0), Parts.CHROME_ROUND if chrome else HULL_ROUND)
	Parts.beam(dish, Vector3(collar - 0.02, 0, 0), Vector3(collar + 0.2, 0, 0), 0.16, Parts.CHROME if chrome else Parts.GUNMETAL)
	var tilt := Vector3(55, 90, 0)
	var dish_centre := Vector3(collar + 0.2, 0, 0)
	var size := 0.62 if level < 5 else 0.76
	Parts.dish(dish, size, 0.24 if level < 5 else 0.3, dish_centre, GOLD_ROUND if gold else HULL_ROUND, tilt)
	var axis := LowPolyMesh.turn(Vector3.UP, tilt)
	Parts.pipe(dish, dish_centre + axis * 0.1, dish_centre + axis * (0.55 if level < 5 else 0.66), 0.025, Parts.ROD)
	dish.orb(0.06, 16, 6, dish_centre + axis * (0.55 if level < 5 else 0.66), CYAN_LAMP if chrome else GLOW)
	# The emitter at the top: a collar, the orb and its spike floating over it, and a hologram
	# halo floating over them out of step.
	m.prism(0.2, 0.16, 0.12, 16, Vector3(0, top, 0), GOLD_ROUND if gold else Parts.GUNMETAL)
	m.ring(0.2, 0.3, 0.06, 24, Vector3(0, top + 0.12, 0), ORANGE_ROUND)
	# The orb rests a bob's height over the collar, so it never sinks into it.
	var orb := 1.4 * (0.17 + 0.02 * level)
	var lift := top + 0.12 + 0.08
	var glow := ORB_BOB
	if crown:
		glow = BRIGHT_ORB
	elif obsidian:
		glow = CRYSTAL_ORB
	m.orb(orb, 16, 8, Vector3(0, lift + orb, 0), glow)
	m.cone(0.05, 0.22, 16, Vector3(0, lift - 0.02 + orb * 2, 0), GOLD_BOB if gold else GUNMETAL_BOB)
	var halo := Vector3(0, lift + 0.12 + orb * 2, 0)
	if crown:
		# The gold halo over the core, and the hologram beam rising out of it.
		Parts.torus(m, 0.42, 0.035, 24, 8, halo, GOLD_BOB.phased(0.5))
		m.prism(0.1, 0.26, 0.24, 16, halo + Vector3(0, 0.06, 0), HOLO_VIOLET)
	else:
		m.ring(0.28, 0.36, 0.03, 24, halo, HOLOGRAM.phased(0.5))
	if level >= 6:
		# The obsidian ring hovering round the tower's upper reach, between two rings of lights,
		# turning slowly, rimmed in violet.
		var share := (level - 0.5) / (level + 1)
		var hover := p.moving(Vector3(0, foot + height * share - 0.03, 0), Motion.spin(Vector3.UP, -BEACON_DISH_RATE))
		hover.ring(0.5, 0.64, 0.06, 24, Vector3.ZERO, HOVER)
		hover.lathe(PackedVector2Array([Vector2(0.645, 0.01), Vector2(0.645, 0.05)]), 24, Vector3.ZERO, HOVER_RIM)
		hover.lathe(PackedVector2Array([Vector2(0.62, 0.062), Vector2(0.52, 0.062)]), 24, Vector3.ZERO, HOVER_RIM)
		for k: int in 4:
			hover.cone(0.04, 0.16, 8, Parts.around(0.57, 90.0 * k, 0.06), HOVER_CRYSTAL)
