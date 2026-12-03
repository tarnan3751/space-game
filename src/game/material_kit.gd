class_name MaterialKit
extends RefCounted
## The comic style's shared look (docs/reference/art-style.md): the material kit, the colour
## roles every model is tinted from, and the few shared materials every mesh is drawn with.
##
## The kit is one Texture2DArray of the twenty layers tools/gen_textures.gd draws into
## assets/textures/kit/, imported as Images and given their mipmaps here (the Compatibility
## renderer generates none for a layered texture). A mesh picks a layer per vertex in UV2.x
## and its surface flags in UV2.y (LowPolyMesh does this from a Surf), and carries its tint in
## the vertex colour, so every building, the scaffold and the rocks share the toon material.
## Per-view states swap in another shared material through set_surface_override_material,
## never a new one.

## The kit's layers, in array order (the PNGs' index prefixes).
enum Layer {
	FLAT, HULL, HULL_DENSE, PLATE, VENT, PIPE, GRATING, CONCRETE,
	HAZARD, SOLAR, GLASS, GLOW, SCREEN, CRYSTAL, ROCK, REGOLITH, BANDS,
	CHROME, OBSIDIAN, VEINS,
}
const LAYERS := [
	"flat", "hull", "hull_dense", "plate", "vent", "pipe", "grating", "concrete",
	"hazard", "solar", "glass", "glow", "screen", "crystal", "rock", "regolith", "bands",
	"chrome", "obsidian", "veins",
]
const TEXTURE_DIR := "res://assets/textures/kit"

## Colour roles, sRGB. A tint multiplies a near-white layer.
const INK := Color("1b1a2e")
const HULL_LIGHT := Color("e8e4da")
const HULL_MID := Color("9aa3b8")
const HULL_DARK := Color("4a5168")
const GUNMETAL := Color("353b4d")
const CONCRETE := Color("8e8a95")
const CORE_GOLD := Color("f2b134")
const CORE_GLASS := Color("7fe7ff")
const METAL := Color("3fc9c0")
const CRYSTAL := Color("e2a4ff")
const ANTIMATTER := Color("b48cff")
const ARMY := Color("ff7f11")
const DEFENCE := Color("e63946")
const HAZARD := Color("ffd60a")
const WALL := Color("6b7fa3")
const ENERGY := Color("58e8ff")
const NANITE_GREEN := Color("8cff5a")
const ARC_BLUE := Color("5b8cff")
## The buildable field: its dust, the light and dark sides of its marks (crater walls, pebbles,
## shards) and its light and dark tones, and the levelled ground under the dust. The ground's and
## the terrain's roles are picked so that, under the warm key light and over their textures, they
## render at the art style's colours (docs/reference/art-style.md, **Colour**): bluer and more
## saturated than they show. FIELD covers the ground at 60 percent, so it is the most saturated.
const FIELD := Color("4733c9")
const FIELD_LIGHT := Color("746cdb")
const FIELD_DARK := Color("443ba2")
const FIELD_PLATE := Color("6d6cc0")
## The terrain around the field, rendering in the field's shade: its dust, its lit slopes and the
## light sides of its marks and ripples, and its crater floors, shadow sides and the dark sides of
## its marks, ripples and strata; and rock, its faces, and its lit faces and strata.
const TERRAIN := Color("564ac5")
const TERRAIN_LIGHT := Color("7a73e3")
const TERRAIN_DARK := Color("3e388c")
const ROCK := Color("50619b")
const ROCK_LIT := Color("768bc9")
## The scene: the sky's base colour (deep space), the environment's ambient light and the key light.
const SPACE := Color("0d0b1a")
const AMBIENT := Color("8c8cff")
const SUN := Color("fff4e0")

## The invalid placement ghost's tile colour (BuildingView.Footprint.INVALID).
const FOOTPRINT_INVALID := Color(0.95, 0.3, 0.3, 0.65)
## How much of its tint a placement ghost's body takes.
const GHOST_MIX := 0.65
## How much white a building's body takes for the moment it is hit in battle (hit_flash).
const HIT_FLASH_MIX := 0.6
## How much white it takes for a light hit (hit_glint): a glint, not a white-out.
const HIT_GLINT_MIX := 0.22
## The grey a building's body takes while an EMP burst has it disabled in battle (disabled), and
## how much of it.
const DISABLED_GREY := Color("6e6c80")
const DISABLED_MIX := 0.5
## A cloaked defence fading in as it is revealed in battle (reveal): the shimmer's tint its body
## takes at each step of the fade, thinning out.
const REVEAL_TINT := Color("b4f4ff")
const REVEAL_MIXES: Array[float] = [0.8, 0.55, 0.3]

const TOON_SHADER := preload("res://src/game/toon.gdshader")
const INK_SHADER := preload("res://src/game/ink.gdshader")
const HOLO_SHADER := preload("res://src/game/holo.gdshader")
## The same shaders with the move_hold uniform (effects.gdshaderinc, MOVE_HELD), for the copies a
## building wears while it holds its folded moving parts (moving()).
const TOON_MOVE_SHADER := preload("res://src/game/toon_move.gdshader")
const INK_MOVE_SHADER := preload("res://src/game/ink_move.gdshader")
const HOLO_MOVE_SHADER := preload("res://src/game/holo_move.gdshader")
## A construction site's model (site()): the same, held, drawn only below the height built so far;
## and the hologram drawn over it above that height (site_overlay()).
const TOON_SITE_SHADER := preload("res://src/game/toon_site.gdshader")
const INK_SITE_SHADER := preload("res://src/game/ink_site.gdshader")
const HOLO_SITE_SHADER := preload("res://src/game/holo_site.gdshader")
const SITE_OVERLAY_SHADER := preload("res://src/game/site_overlay.gdshader")
## An invalid placement ghost's body and outline, drawn over what blocks it (ghost_invalid(),
## ink_over()).
const TOON_GHOST_SHADER := preload("res://src/game/toon_ghost.gdshader")
const INK_GHOST_SHADER := preload("res://src/game/ink_ghost.gdshader")
const TERRAIN_SHADER := preload("res://src/game/terrain.gdshader")
## The rock texture the terrain's steep faces are drawn from, imported as an Image
## (tools/gen_textures.gd).
const TERRAIN_ROCK_TEXTURE := "res://assets/textures/terrain_rock.png"

static var _texture: Texture2DArray
static var _toon: ShaderMaterial
static var _ink: ShaderMaterial
static var _ink_selected: ShaderMaterial
static var _holo: ShaderMaterial
static var _ghost_valid: ShaderMaterial
static var _ghost_invalid: ShaderMaterial
static var _ink_over: ShaderMaterial
static var _footprint_over: StandardMaterial3D
static var _hit_flash: ShaderMaterial
static var _disabled: ShaderMaterial
static var _rival: ShaderMaterial
static var _hit_flash_rival: ShaderMaterial
static var _hit_glint: ShaderMaterial
static var _hit_glint_rival: ShaderMaterial
static var _disabled_rival: ShaderMaterial
## reveal()'s materials, the plain then the rival ones, made on first use.
static var _reveal: Array[ShaderMaterial] = []
static var _terrain: ShaderMaterial


## The kit: one layer per entry of LAYERS, mipmapped, built on first use.
static func texture() -> Texture2DArray:
	if _texture != null:
		return _texture
	var images: Array[Image] = []
	for index: int in LAYERS.size():
		var image: Image = load("%s/%02d_%s.png" % [TEXTURE_DIR, index, LAYERS[index]])
		image.generate_mipmaps()
		images.append(image)
	_texture = Texture2DArray.new()
	_texture.create_from_images(images)
	return _texture


## The body material of every kit mesh: toon shading of the layer and tint each vertex names.
static func toon() -> ShaderMaterial:
	if _toon == null:
		_toon = _toon_material(Color(1, 1, 1, 0))
	return _toon


## The outline material: the inverted hull in ink.
static func ink() -> ShaderMaterial:
	if _ink == null:
		_ink = _ink_material(INK)
	return _ink


## The outline of a selected or lifted building.
static func ink_selected() -> ShaderMaterial:
	if _ink_selected == null:
		_ink_selected = _ink_material(CORE_GOLD)
	return _ink_selected


## The hologram surface of a kit mesh: its HOLO parts, transparent and unlit.
static func holo() -> ShaderMaterial:
	if _holo == null:
		_holo = ShaderMaterial.new()
		_holo.shader = HOLO_SHADER
		_holo.set_shader_parameter("kit", texture())
	return _holo


## The body of a placement ghost on a free spot.
static func ghost_valid() -> ShaderMaterial:
	if _ghost_valid == null:
		_ghost_valid = _toon_material(Color(ENERGY, GHOST_MIX))
	return _ghost_valid


## The body of a placement ghost on a spot it cannot take: drawn GHOST_LIFT nearer the camera
## (toon_ghost.gdshader), depth-tested as one object, so it shows over the building that blocks it.
static func ghost_invalid() -> ShaderMaterial:
	if _ghost_invalid == null:
		_ghost_invalid = _toon_material(Color(DEFENCE, GHOST_MIX))
		_ghost_invalid.shader = TOON_GHOST_SHADER
	return _ghost_invalid


## The outline of a placement ghost on a spot it cannot take: plain ink drawn as its body is, nearer
## the camera (ink_ghost.gdshader).
static func ink_over() -> ShaderMaterial:
	if _ink_over == null:
		_ink_over = _ink_material(INK)
		_ink_over.shader = INK_GHOST_SHADER
	return _ink_over


## The red tile under a placement ghost on a spot it cannot take: drawn over whatever stands there
## (no depth test). Shared, made once; BaseView.setup makes it at boot, so its shader is ready
## before the first invalid spot.
static func footprint_over() -> StandardMaterial3D:
	if _footprint_over == null:
		_footprint_over = StandardMaterial3D.new()
		_footprint_over.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_footprint_over.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_footprint_over.no_depth_test = true
		_footprint_over.albedo_color = FOOTPRINT_INVALID
	return _footprint_over


## The body of a building in battle for the moment a heavy hit lands: whitened (BuildingView.set_flash).
static func hit_flash() -> ShaderMaterial:
	if _hit_flash == null:
		_hit_flash = _toon_material(Color(Color.WHITE, HIT_FLASH_MIX))
	return _hit_flash


## The body of a building in battle for the moment a light hit lands: a glint of white, the rival
## version for a rival colony's (BuildingView.set_flash).
static func hit_glint(rival_tint: bool) -> ShaderMaterial:
	if _hit_glint == null:
		_hit_glint = _toon_material(Color(Color.WHITE, HIT_GLINT_MIX))
		_hit_glint_rival = _toon_material(Color(Color.WHITE, HIT_GLINT_MIX))
		_hit_glint_rival.set_shader_parameter("rival", 1.0)
	return _hit_glint_rival if rival_tint else _hit_glint


## The body of a building disabled in battle (an EMP burst): dimmed grey
## (BuildingView.set_disabled).
static func disabled() -> ShaderMaterial:
	if _disabled == null:
		_disabled = _toon_material(Color(DISABLED_GREY, DISABLED_MIX))
	return _disabled


## The body of a rival colony's building or wall in an expedition battle: the faction tint, a green
## faction (its orange teal, its gold verdigris, its violet emerald, its cream hull cooler;
## toon.gdshader's `rival`).
static func rival() -> ShaderMaterial:
	if _rival == null:
		_rival = _toon_material(Color(1, 1, 1, 0))
		_rival.set_shader_parameter("rival", 1.0)
	return _rival


## A rival colony's building for the moment it is hit: the faction tint, whitened.
static func hit_flash_rival() -> ShaderMaterial:
	if _hit_flash_rival == null:
		_hit_flash_rival = _toon_material(Color(Color.WHITE, HIT_FLASH_MIX))
		_hit_flash_rival.set_shader_parameter("rival", 1.0)
	return _hit_flash_rival


## The body of a cloaked defence at `step` (0 to REVEAL_MIXES' size - 1) of its fade in as it is
## revealed in battle, `rival_tint` for a rival colony's (BuildingView.set_reveal): REVEAL_TINT
## mixed in by the step's share.
static func reveal(step: int, rival_tint: bool) -> ShaderMaterial:
	if _reveal.is_empty():
		for rival_one: bool in [false, true]:
			for mix: float in REVEAL_MIXES:
				var material := _toon_material(Color(REVEAL_TINT, mix))
				if rival_one:
					material.set_shader_parameter("rival", 1.0)
				_reveal.append(material)
	return _reveal[step + (REVEAL_MIXES.size() if rival_tint else 0)]


## A rival colony's building while an EMP burst has it disabled: the faction tint, dimmed grey
## over it, as disabled() dims the plain body (BuildingView.set_disabled).
static func disabled_rival() -> ShaderMaterial:
	if _disabled_rival == null:
		_disabled_rival = _toon_material(Color(DISABLED_GREY, DISABLED_MIX))
		_disabled_rival.set_shader_parameter("rival", 1.0)
	return _disabled_rival


## The terrain ring's body: its vertex tint drawn over with the field texture's marks and the rock
## texture's strata, in the terrain's roles. Built on first use, the rock texture set then;
## BaseView sets the field texture (the ground's), the field's size and the sun's direction on it.
static func terrain() -> ShaderMaterial:
	if _terrain == null:
		var rock: Image = load(TERRAIN_ROCK_TEXTURE)
		# Mipmapped here: the image importer keeps the PNG as it is.
		rock.generate_mipmaps()
		_terrain = ShaderMaterial.new()
		_terrain.shader = TERRAIN_SHADER
		_terrain.set_shader_parameter("rock", ImageTexture.create_from_image(rock))
		_terrain.set_shader_parameter("terrain_light", TERRAIN_LIGHT)
		_terrain.set_shader_parameter("terrain_dark", TERRAIN_DARK)
		_terrain.set_shader_parameter("rock_lit", ROCK_LIT)
		_terrain.set_shader_parameter("ink_color", INK)
	return _terrain


## A copy of `material` (one of the kit's toon, ink or hologram materials, its variants included)
## that holds a building's folded moving parts at the clock `hold` (seconds, not 0): the same
## parameters on the shader with the move_hold uniform (toon_move, ink_move, holo_move), move_hold
## set. A new copy each call, for one held building's surface (BuildingView makes them as it holds
## and as its state changes while it holds, never a frame, and drops them on release); any other
## material comes back as it is.
static func moving(material: Material, hold: float) -> Material:
	var shader_material := material as ShaderMaterial
	if shader_material == null:
		return material
	var shader: Shader = null
	match shader_material.shader:
		TOON_SHADER:
			shader = TOON_MOVE_SHADER
		INK_SHADER:
			shader = INK_MOVE_SHADER
		HOLO_SHADER:
			shader = HOLO_MOVE_SHADER
	if shader == null:
		return material
	var held := shader_material.duplicate() as ShaderMaterial
	held.shader = shader
	held.set_shader_parameter(&"move_hold", hold)
	return held


## A copy of `material` (the kit's toon, ink or hologram material, or the selected ink) for a
## construction site's model, on its site shader: held at `hold` (seconds, not 0) and drawn only
## below the world height `reveal_y` (BuildingView sets it as the building rises), or only above it
## with `above` (an upgrade's standing model, which the next level replaces from the ground up). A new copy each
## call, made as a site starts and as its state changes, never a frame; any other material comes back
## as it is.
static func site(material: Material, hold: float, reveal_y: float, above: bool = false) -> Material:
	var shader_material := material as ShaderMaterial
	if shader_material == null:
		return material
	var shader: Shader = null
	match shader_material.shader:
		TOON_SHADER:
			shader = TOON_SITE_SHADER
		INK_SHADER:
			shader = INK_SITE_SHADER
		HOLO_SHADER:
			shader = HOLO_SITE_SHADER
	if shader == null:
		return material
	var copy := shader_material.duplicate() as ShaderMaterial
	copy.shader = shader
	copy.set_shader_parameter(&"move_hold", hold)
	copy.set_shader_parameter(&"reveal_y", reveal_y)
	copy.set_shader_parameter(&"reveal_above", 1.0 if above else 0.0)
	return copy


## A construction site's hologram, the material_overlay of its model's bodies: everything above
## the world height `reveal_y` drawn as a cyan hologram with a bright scan line at it
## (site_overlay.gdshader), its moving parts held at `hold`. A new material for each site.
static func site_overlay(hold: float, reveal_y: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SITE_OVERLAY_SHADER
	material.set_shader_parameter(&"move_hold", hold)
	material.set_shader_parameter(&"reveal_y", reveal_y)
	return material


static func _toon_material(ghost_tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TOON_SHADER
	material.set_shader_parameter("kit", texture())
	material.set_shader_parameter("ghost_tint", ghost_tint)
	return material


static func _ink_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = INK_SHADER
	material.set_shader_parameter("ink_color", color)
	return material
