extends RefCounted
## What a building leaves when it falls in battle (BattleView), in the comic style
## (docs/reference/art-style.md): a heap per footprint size, 1 to 5, in two variants, carrying the
## fallen building's accent, and the low strip a wall leaves. A heap is an irregular burn on the
## ground, a scorch in warm dark violet with no straight edge, so it sits on the violet field as a
## burn and never tiles into a grid of squares; on it a few big broken slabs tilted at angles, one
## in a toned hull-light so the heap has a light value, and lying on top of the pile in the middle,
## where the camera sees it at any turn, the biggest in the accent of what stood there (ACCENTS:
## red for a defence, the resource's colour for a collector or a store, orange for the army's,
## gold for the Command Center), a couple of gunmetal girders and two to four embers big enough
## to glow at the play camera; its smoke is the battle's (BattleEffects.smoke_column), not the
## model's. Every part's place comes from a SeededRng on the size and the variant, so a heap is the
## same every time; BattleView turns each heap a quarter turn by its own draw, so neighbours differ.
##
## BuildingModels calls build_rubble(p, size, accent, variant) and build_wall_rubble(p) and caches
## the meshes.

## The burn on the ground: a warm dark violet, darker than the field, never black, and soft-edged
## (no ink), so it reads as scorched ground and not as a tile.
static var SCORCHED := Surf.make(MaterialKit.Layer.CONCRETE, Color("4b3457"), 1.0, Surf.LIT, false, false)
## A paler ring of ash inside the burn, so it has a value step and no flat dark disc.
static var ASH := Surf.make(MaterialKit.Layer.CONCRETE, Color("6a5578"), 1.0, Surf.LIT, false, false)
## The slabs: a toned hull-light a step down (the heap's light value, under its accent's) and the
## hull's mid and dark, never gunmetal-black.
static var SLAB_LIGHT := Surf.make(MaterialKit.Layer.PLATE, Color("b9b0a0"))
static var SLAB_MID := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.HULL_MID)
static var SLAB_DARK := Surf.make(MaterialKit.Layer.HULL, MaterialKit.HULL_DARK)
static var GIRDER := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.GUNMETAL, 1.0, Surf.LIT, true)
static var EMBER := Surf.make(MaterialKit.Layer.GLOW, MaterialKit.ARMY, 1.0, Surf.UNLIT | Surf.PULSE, true)
## A wall's strip: its stones in the walls' colour and dark hull.
static var WALL_STONE := Surf.make(MaterialKit.Layer.PLATE, MaterialKit.WALL)
const SEED := 4111
## How many variants of each size's heap there are.
const VARIANTS := 2
## The accent a heap carries, by name (accent_of): the slab in it is plated in its colour.
static var ACCENTS: Dictionary[String, Surf] = {
	"defense": Surf.make(MaterialKit.Layer.PLATE, MaterialKit.DEFENCE),
	"army": Surf.make(MaterialKit.Layer.PLATE, MaterialKit.ARMY),
	"metal": Surf.make(MaterialKit.Layer.PLATE, MaterialKit.METAL),
	"crystal": Surf.make(MaterialKit.Layer.PLATE, MaterialKit.CRYSTAL),
	"antimatter": Surf.make(MaterialKit.Layer.PLATE, MaterialKit.ANTIMATTER),
	"core": Surf.make(MaterialKit.Layer.FLAT, MaterialKit.CORE_GOLD),
}


## The accent of the heap a building of `type` in `category` leaves (ACCENTS): a collector's or a
## store's resource, by its type's name, or its category's.
static func accent_of(type: String, category: String) -> String:
	if category == "resources":
		for resource: String in ["metal", "crystal", "antimatter"]:
			if type.begins_with(resource):
				return resource
		return "army"
	return category if ACCENTS.has(category) else "defense"


## The heap a building of `size` cells leaves, its `variant` (0 or 1) and its `accent` (ACCENTS):
## within the footprint, about a third of a cell high plus a tenth a cell of size.
static func build_rubble(p: Parts, size: int, accent: String, variant: int) -> void:
	var m := p.body
	var n := float(size)
	var half := 0.5 * n
	var rng := SeededRng.new(SEED + size * 16 + variant)
	# The burn: an uneven ring of corners round the middle, a fan of flat faces, and a paler ash
	# ring inside it, its own uneven ring.
	var sides := 9 + variant
	var spin := float(rng.range_int(0, 39))
	var rim := PackedVector3Array()
	var ash := PackedVector3Array()
	for k: int in sides:
		var angle := spin + 360.0 * k / sides
		rim.append(Parts.around(half * (0.6 + rng.range_int(0, 32) / 100.0), angle, 0.015))
		ash.append(Parts.around(half * (0.36 + rng.range_int(0, 14) / 100.0), angle + 12.0, 0.025))
	for k: int in sides:
		m.triangle(Vector3(0, 0.015, 0), rim[(k + 1) % sides], rim[k], SCORCHED)
		m.triangle(Vector3(0, 0.025, 0), ash[(k + 1) % sides], ash[k], ASH)
	# A few big broken blocks leaning in round the middle, tilted 20 to 35 degrees: a block of toned
	# hull-light, a block in the hull's mid and a wedge in its dark.
	var blocks := 3
	var turn := float(rng.range_int(0, 359))
	var surfs: Array[Surf] = [SLAB_LIGHT, SLAB_MID, SLAB_DARK]
	for k: int in blocks:
		var angle := turn + 360.0 * k / blocks + rng.range_int(-20, 20)
		var reach := half * (0.3 + rng.range_int(0, 16) / 100.0)
		var width := n * (0.28 + rng.range_int(0, 10) / 100.0)
		var depth := width * (0.6 + rng.range_int(0, 25) / 100.0)
		var thick := width * (0.3 + rng.range_int(0, 12) / 100.0)
		var lean := float(rng.range_int(20, 35))
		var at := Parts.around(reach, angle, 0.0)
		# Each leans in towards the middle, its outer edge on the ground.
		var rot := Vector3(lean, 90.0 - angle + rng.range_int(-30, 30), rng.range_int(-10, 10))
		if k < 2:
			m.box_chamfered(Vector3(width, thick, depth), 0.04, at, surfs[k], rot)
		else:
			m.wedge(Vector3(width, thick * 1.4, depth), at, surfs[k], rot)
	# The biggest piece, a broken wedge in the accent, lies on top of the pile in the middle, so the
	# camera sees it whichever way the heap is turned: the brightest thing on the heap.
	var accent_width := n * 0.34
	m.wedge(Vector3(accent_width, 0.12 * n + 0.08, accent_width * 0.75), Vector3(0, 0.12 * n + 0.04, 0),
		ACCENTS.get(accent, ACCENTS["defense"]), Vector3(rng.range_int(-12, -6), turn + 30.0, rng.range_int(-8, 8)))
	# A gunmetal girder thrust up out of the heap.
	var girder := turn + 180.0 / blocks + rng.range_int(-20, 20)
	Parts.beam(m, Parts.around(half * 0.1, girder, 0.0), Parts.around(half * 0.5, girder + rng.range_int(-20, 20),
		0.25 * sqrt(n) + 0.15), 0.08 * sqrt(n), GIRDER, 0.015)
	# Embers big enough to glow at the play camera, in the gaps between the blocks.
	var embers := clampi(size, 2, 4)
	for k: int in embers:
		var angle := turn + 360.0 * (k + 0.5) / embers + rng.range_int(-12, 12)
		m.orb(0.085 + 0.01 * n, 10, 4, Parts.around(half * (0.5 + rng.range_int(0, 12) / 100.0), angle, 0.06),
			EMBER.phased(k / 4.0))


## The low strip a fallen wall leaves on its cell: a few stones in the walls' colour on a small
## scorch, under 0.16 high.
static func build_wall_rubble(p: Parts) -> void:
	var m := p.body
	var rng := SeededRng.new(SEED)
	m.box_chamfered(Vector3(0.8, 0.04, 0.8), 0.02, Vector3.ZERO, SCORCHED)
	for k: int in 4:
		var at := Vector3(-0.27 + 0.18 * k, 0.03, (rng.range_int(-12, 12)) / 100.0)
		var size := Vector3(0.2 + rng.range_int(0, 6) / 100.0, 0.07 + rng.range_int(0, 6) / 100.0, 0.22)
		m.box_chamfered(size, 0.025, at, WALL_STONE if k % 2 == 0 else SLAB_DARK,
			Vector3(rng.range_int(-12, 12), rng.range_int(0, 359), rng.range_int(-12, 12)))
