shader_type canvas_item;

// A meter's stripes (Hud._build_meter, Hud.Fill; docs/reference/hud.md, **Top bar**): diagonal
// stripes of the fill's colour and a lighter tint of it, drifting along the bar, cut to the slanted
// trough's inside and to the amount, the fill ending in an ink line; a glint sweeping across the
// filled part now and then; a flash of the whole fill when the amount changes; and, at the cap, a
// gold line inside the trough. Drawn on the stripes' TextureRect, which spans the whole track and
// `pad` px more either side for the slant, so nothing here reaches the trough's border, its shadow
// or the icon. Everything runs from anim_time (docs/reference/art-style.md, **Animation**, "One
// clock"); the HUD sets only fill_width, flash_time and full, and only on a refresh that changes
// them. Sizes are in the HUD's pixels (720p).

global uniform float anim_time;

// The stripes' two colours: the fill's, where the stripe tile is dark, and its lighter tint.
uniform vec4 tint = vec4(1.0);
uniform vec4 light = vec4(1.0);
// 0 to 1: where in the glint's period this meter is at time 0, so the meters glint in turn.
uniform float phase = 0.0;
// The track's size, measured across at its mid-height; how far its sides lean right per px up (the
// trough's slant); how far the stripes' rect reaches past its left end; and the filled part's
// width, which the glint sweeps across.
uniform float track_height = 30.0;
uniform float track_width = 206.0;
uniform float slant = 0.0;
uniform float pad = 0.0;
uniform float fill_width = 0.0;
// anim_time when the amount last changed; the flash runs from it.
uniform float flash_time = -100.0;
// The amount is at its cap: a line FULL_LINE px wide in full_color just inside the trough.
uniform bool full = false;
uniform vec4 full_color : source_color = vec4(1.0, 0.882, 0.208, 1.0);

// The stripe tile's side (Hud.STRIPE_TILE); the stripes drift one tile along the bar in DRIFT_SECONDS.
const float TILE = 18.0;
const float DRIFT_SECONDS = 4.0;
// The glint: a band WIDTH wide, leaning SLANT px right per px up, near-white at GLINT_ALPHA with a
// CORE px core at CORE_ALPHA, each with a 1 px soft edge; it crosses the fill in SWEEP_SECONDS, once
// every PERIOD_SECONDS, which divides the clock's hour.
const float PERIOD_SECONDS = 8.0;
const float SWEEP_SECONDS = 0.6;
const float WIDTH = 26.0;
const float CORE = 6.0;
const float SLANT = 0.5;
const float GLINT_ALPHA = 0.35;
const float CORE_ALPHA = 0.5;
const vec3 GLINT = vec3(1.0, 0.992, 0.953);
// The flash: the fill brightens towards white by FLASH at once, then back over FLASH_SECONDS.
const float FLASH = 0.45;
const float FLASH_SECONDS = 0.25;
const float FULL_LINE = 2.0;
// The ink line the fill ends in (Hud.INK).
const float END_LINE = 4.0;
const vec3 INK = vec3(0.051, 0.039, 0.102);

varying vec2 local;
// The vertex colour, the item's modulate in it; the fragment's COLOR has the texture at the item's
// own UV in it too, which the drifted stripes replace.
varying vec4 modulate;

void vertex() {
	local = VERTEX;
	modulate = COLOR;
}

void fragment() {
	// How far along the track this pixel lies, measured square to the trough's slanted sides.
	float along = local.x - pad - slant * (track_height * 0.5 - local.y);
	vec2 at = local - vec2(anim_time * TILE / DRIFT_SECONDS, 0.0);
	vec3 color = mix(tint.rgb, light.rgb, texture(TEXTURE, at / TILE).r);

	float since = mod(anim_time - phase * PERIOD_SECONDS, PERIOD_SECONDS);
	if (since < SWEEP_SECONDS) {
		// The band's centre line at mid-height runs from wholly left of the fill to wholly right.
		float reach = WIDTH * 0.5 + SLANT * track_height * 0.5;
		float centre = mix(-reach, fill_width + reach, since / SWEEP_SECONDS);
		float off = abs(along - centre + SLANT * (local.y - track_height * 0.5));
		float glint = max(GLINT_ALPHA * clamp(WIDTH * 0.5 + 0.5 - off, 0.0, 1.0),
				CORE_ALPHA * clamp(CORE * 0.5 + 0.5 - off, 0.0, 1.0));
		color = mix(color, GLINT, glint);
	}

	float flash = anim_time - flash_time;
	if (flash >= 0.0 && flash < FLASH_SECONDS) {
		color = mix(color, vec3(1.0), FLASH * (1.0 - flash / FLASH_SECONDS));
	}

	// Short of the track's end the fill ends in an ink line; at the cap, a gold line runs inside the
	// trough's border instead.
	if (fill_width < track_width - 0.5) {
		color = mix(color, INK, clamp(along - (fill_width - END_LINE) + 0.5, 0.0, 1.0));
	}
	if (full) {
		float inside = min(min(local.y, track_height - local.y), min(along, track_width - along));
		color = mix(color, full_color.rgb, clamp(FULL_LINE + 0.5 - inside, 0.0, 1.0));
	}
	// The slanted ends cut the fill: its start at the track's left side, its end at the amount.
	float cover = fill_width > 0.0 ? clamp(min(along, min(fill_width, track_width) - along) + 0.5, 0.0, 1.0) : 0.0;
	COLOR = modulate * vec4(color, cover);
}
