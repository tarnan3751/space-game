shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// A construction site's hologram (MaterialKit.site_overlay, BuildingView): drawn over the site's
// model as its material_overlay, everything of it above reveal_y, the height built so far, as a
// cyan hologram: SITE_ALPHA, scan bands drifting up as a hologram's do, a rim where the view
// grazes it, and a bright scan line SCAN_WIDTH thick on the reveal line, where the building is
// being made. Below the line it draws nothing: the model's own site materials draw it solid
// (toon_site and the others, REVEAL). Its vertices move as the model's do, held at move_hold.

#define MOVE_HELD
#define REVEAL
#include "res://src/game/effects.gdshaderinc"

const vec3 SITE_TINT = vec3(0.42, 0.95, 1.0);
const float SITE_ALPHA = 0.32;
const float SCAN_WIDTH = 0.08;
const float BAND_LENGTH = 0.35;
const float BAND_SPEED = 0.5;
const float RIM_ALPHA = 0.35;

varying float world_y;
varying flat float clock;

void vertex() {
	int flags = surf_flags(UV2);
	float phase = surf_phase(COLOR);
	clock = effect_clock(flags, MODEL_MATRIX);
	vec3 moved = VERTEX;
	effect_move(flags, CUSTOM0, CUSTOM3, move_clock(MOVE_HOLD, clock), clock, phase, UV.y, moved, NORMAL);
	VERTEX = effect_vertex(moved, NORMAL, UV.y, move_after_flags(flags), phase, MODEL_MATRIX, clock);
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float above = world_y - reveal_y;
	if (above < 0.0) {
		discard;
	}
	float line = 1.0 - smoothstep(0.0, SCAN_WIDTH, above);
	float band = fract((world_y - clock * BAND_SPEED) / BAND_LENGTH);
	float rim = smoothstep(0.4, 1.0, 1.0 - abs(dot(NORMAL, VIEW)));
	ALBEDO = mix(SITE_TINT * (0.75 + 0.35 * band), vec3(1.0), max(line, 0.35 * rim));
	ALPHA = mix(SITE_ALPHA + RIM_ALPHA * rim + 0.12 * band, 1.0, line);
}
