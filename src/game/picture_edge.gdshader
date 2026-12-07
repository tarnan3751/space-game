shader_type canvas_item;
render_mode blend_disabled;

// A card's picture's sticker edge (ModelPreview, docs/reference/hud.md, **Pictures**), drawn once
// when the picture is made, never per frame: under the model's silhouette, a paper keyline `keyline`
// px past it, ink `ink` px past that, and the same ink shape again offset `shadow` px as the HUD's
// hard shadow. The second of two passes: the first (picture_reach.gdshader) wrote each texel's
// distance along its row to the nearest covered texel; down the column, the least of the distances
// across and down makes the distance to the nearest covered texel, here and at the shadow's offset,
// and each edge is antialiased on it over its last pixel. 2 * (2 * REACH + 1) + 1 taps a texel. Written
// with blending off, straight alpha, as the readback hands the picture on.

uniform float keyline = 4.0;
uniform float ink = 2.5;
uniform vec2 shadow = vec2(3.0, 3.5);
uniform vec4 ink_color : source_color = vec4(0.051, 0.039, 0.102, 1.0);
uniform vec4 paper_color : source_color = vec4(1.0, 0.992, 0.953, 1.0);
// The model's frame (the preview's 3D viewport), and the first pass's distances along the rows.
uniform sampler2D picture : filter_nearest;
uniform sampler2D across : filter_linear;

// The widest reach, keyline and ink, in whole texels: the first pass's too.
const int REACH = 7;

// The distance from `uv` to the nearest covered texel within REACH, or more.
float distance_at(vec2 uv, vec2 texel) {
	float nearest = float(REACH + 1);
	for (int y = -REACH; y <= REACH; y++) {
		float row = texture(across, uv + vec2(0.0, float(y)) * texel).r * float(REACH + 1);
		nearest = min(nearest, length(vec2(row, float(y))));
	}
	return nearest;
}

void fragment() {
	vec2 texel = 1.0 / vec2(textureSize(picture, 0));
	vec4 model = texture(picture, UV);
	float away = distance_at(UV, texel);
	float edge = clamp(keyline + ink + 0.5 - away, 0.0, 1.0);
	float paper = clamp(keyline + 0.5 - away, 0.0, 1.0);
	float cast = clamp(keyline + ink + 0.5 - distance_at(UV - shadow * texel, texel), 0.0, 1.0);
	// Laid bottom to top: the shadow, the ink, the paper, the model.
	vec4 out_color = vec4(ink_color.rgb, max(cast, edge));
	out_color = mix(out_color, vec4(paper_color.rgb, 1.0), paper);
	vec3 rgb = mix(out_color.rgb, model.rgb, model.a);
	float alpha = model.a + out_color.a * (1.0 - model.a);
	COLOR = vec4(rgb, alpha);
}
