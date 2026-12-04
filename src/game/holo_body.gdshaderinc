// The hologram surface of a kit mesh (MaterialKit.holo): every part whose Surf has the HOLO flag,
// which LowPolyMesh.to_mesh puts in a surface of its own, since it is transparent. Unlit: the
// kit layer times the tint at HOLO_ALPHA, scan bands drifting up through it, a rim where the
// view grazes the surface, and a "phase out" every HOLO_DIP_PERIOD seconds, when it fades to
// HOLO_DIP_ALPHA for HOLO_DIP_SECONDS, offset by the part's phase (surf_phase). A RISE part fades
// in just above its start and out over the top half of its climb, so it is gone when it restarts;
// smoke (RISE with SWELL) at SMOKE_ALPHA, fading in sooner and out over its top 40 %.
// The other effects (effects.gdshaderinc) apply as on any part, and a battle's MultiMesh instance
// (INSTANCE_CUSTOM) fades out by its w. Holograms are never outlined, so
// the rim is a fresnel term here, unlike the toon shader.

#include "res://src/game/effects.gdshaderinc"

const float HOLO_ALPHA = 0.45;
// Scan bands: a sawtooth BAND_LENGTH world units long, moving up at BAND_SPEED units a second,
// adding up to BAND_BRIGHTEN.
const float BAND_LENGTH = 0.5;
const float BAND_SPEED = 0.4;
const float BAND_BRIGHTEN = 0.4;
const float HOLO_DIP_PERIOD = 2.6;
const float HOLO_DIP_SECONDS = 0.1;
const float HOLO_DIP_ALPHA = 0.2;
const float RIM_BRIGHTEN = 0.3;
// Smoke (RISE with SWELL) is denser than a hologram and fades out later in its climb.
const float SMOKE_ALPHA = 0.65;

uniform sampler2DArray kit : source_color, filter_linear_mipmap, repeat_enable;

varying float world_y;
varying float fade;
// The clock this instance's effects run on (effect_clock), the same at every vertex.
varying flat float clock;

void vertex() {
	int flags = surf_flags(UV2);
	float phase = surf_phase(COLOR);
	clock = effect_clock(flags, MODEL_MATRIX);
	vec3 rigged = VERTEX;
	effect_move(flags, CUSTOM0, CUSTOM3, move_clock(MOVE_HOLD, clock), clock, phase, UV.y, rigged, NORMAL);
	vec3 normal = NORMAL;
	effect_rig(flags, CUSTOM1, CUSTOM2, INSTANCE_CUSTOM, clock, rigged, normal);
	vec3 spun = effect_gait(rigged, INSTANCE_CUSTOM, clock, MODEL_MATRIX[3].xyz);
	VERTEX = effect_vertex(spun, normal, UV.y, move_after_flags(flags), phase, MODEL_MATRIX, clock);
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	fade = INSTANCE_CUSTOM.w;
}

void fragment() {
#ifdef REVEAL
	if (reveal_hides(world_y)) {
		discard;
	}
#endif
	int flags = surf_flags(UV2);
	float phase = surf_phase(COLOR);
	vec4 texel = texture(kit, vec3(effect_uv(UV, flags, phase, clock), UV2.x));
	float band = fract((world_y - clock * BAND_SPEED) / BAND_LENGTH);
	float rim = smoothstep(0.5, 1.0, 1.0 - abs(dot(NORMAL, VIEW)));
	vec3 colour = effect_colour(texel.rgb * COLOR.rgb, flags, phase, clock);
	ALBEDO = colour * (1.0 + BAND_BRIGHTEN * band + RIM_BRIGHTEN * rim);
	bool dipped = fract(clock / HOLO_DIP_PERIOD + phase) < HOLO_DIP_SECONDS / HOLO_DIP_PERIOD;
	float alpha = dipped ? HOLO_DIP_ALPHA : HOLO_ALPHA;
	if (has_flag(flags, FLAG_RISE)) {
		float t = rise_progress(clock, phase);
		if (has_flag(flags, FLAG_SWELL)) {
			alpha = (dipped ? HOLO_DIP_ALPHA : SMOKE_ALPHA) * smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.6, 1.0, t));
		} else {
			alpha *= smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.5, 1.0, t));
		}
	}
	ALPHA = alpha * (1.0 - fade);
}
