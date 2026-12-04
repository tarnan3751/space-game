// The body of every kit mesh (MaterialKit.toon): the layer of the kit each vertex names in
// UV2.x, multiplied by its tint (the vertex colour, which vertex() and fragment() read as the
// stored sRGB value: no material of the kit converts it), lit by toon_common's light(). The texture's alpha is its emission
// mask; an unlit surface (UV2.y 1) is pure emission. A placement ghost's material mixes
// ghost_tint in by its alpha (MaterialKit.ghost_valid and ghost_invalid, and a building's hit
// flash, MaterialKit.hit_flash); the shared body material leaves it at 0. A rival colony's
// buildings take `rival` 1 (MaterialKit.rival and hit_flash_rival), which turns them a green
// faction: orange teal, gold verdigris, violet emerald, the cream hull cooler (toon_common's
// rival_tint). A battle's MultiMesh
// instance hops, leans and flashes by its INSTANCE_CUSTOM (effects.gdshaderinc, effect_gait); any
// other instance reads zeros there.
//
// The surface flags in UV2.y animate a part from anim_time, offset by its phase in COLOR.a
// (effects.gdshaderinc), on the instance's clock (a building's own, SPREAD): the vertex moves
// (MOVE, RIG, BOB, RISE, JITTER, FLICKER), the texture scrolls (FLOW, FLOW_U) and the colour,
// emission included, brightens and dims (PULSE, BLINK); a lightning arc whitens towards the middle
// of its ribbons (LIGHTNING with RIBBON).

#include "res://src/game/toon_common.gdshaderinc"

uniform sampler2DArray kit : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 ghost_tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
// 1 on a rival colony's buildings and walls in an expedition battle, 0 everywhere else.
uniform float rival = 0.0;

varying float hit_flash;
// The clock this instance's effects run on (effect_clock), the same at every vertex.
varying flat float clock;
#ifdef REVEAL
varying float site_y;
#endif

void vertex() {
	int flags = surf_flags(UV2);
	float phase = surf_phase(COLOR);
	clock = effect_clock(flags, MODEL_MATRIX);
	effect_move(flags, CUSTOM0, CUSTOM3, move_clock(MOVE_HOLD, clock), clock, phase, UV.y, VERTEX, NORMAL);
	effect_rig(flags, CUSTOM1, CUSTOM2, INSTANCE_CUSTOM, clock, VERTEX, NORMAL);
	VERTEX = effect_vertex(effect_gait(VERTEX, INSTANCE_CUSTOM, clock, MODEL_MATRIX[3].xyz), NORMAL, UV.y, move_after_flags(flags), phase,
		MODEL_MATRIX, clock);
	hit_flash = INSTANCE_CUSTOM.z;
#ifdef GHOST_OVER
	VERTEX = ghost_lifted(VERTEX, MODEL_MATRIX, INV_VIEW_MATRIX[2].xyz);
#endif
#ifdef REVEAL
	site_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
#endif
	if (rival > 0.5) {
		COLOR.rgb = rival_tint(COLOR.rgb, UV2);
	}
}

void fragment() {
#ifdef REVEAL
	if (reveal_hides(site_y)) {
		discard;
	}
#endif
	int flags = surf_flags(UV2);
	float phase = surf_phase(COLOR);
	vec4 texel = texture(kit, vec3(effect_uv(UV, flags, phase, clock), UV2.x));
	vec3 albedo = effect_colour(mix(texel.rgb * COLOR.rgb, ghost_tint.rgb, ghost_tint.a), flags, phase, clock);
	if (has_flag(flags, FLAG_LIGHTNING) && has_flag(flags, FLAG_RIBBON)) {
		float middle = 1.0 - abs(2.0 * UV.x - 1.0);
		albedo = mix(albedo, vec3(1.0), LIGHTNING_CORE * middle * middle);
	}
	albedo = mix(albedo, vec3(1.0), hit_flash * FLASH_WHITE);
	if (is_unlit(UV2)) {
		ALBEDO = vec3(0.0);
		EMISSION = albedo;
	} else {
		ALBEDO = albedo;
		EMISSION = albedo * texel.a;
	}
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}
