shader_type canvas_item;
render_mode blend_disabled;

// The first of a card's picture's two edge passes (ModelPreview, picture_edge.gdshader the second):
// for each texel, how far along its row the nearest covered texel (alpha over a half) lies, up to
// REACH, written as a share of REACH + 1 in red (1 for none). 2 * REACH + 1 taps a texel.

uniform sampler2D picture : filter_nearest;

const int REACH = 7;

void fragment() {
	vec2 texel = 1.0 / vec2(textureSize(picture, 0));
	float nearest = float(REACH + 1);
	for (int x = -REACH; x <= REACH; x++) {
		if (texture(picture, UV + vec2(float(x), 0.0) * texel).a > 0.5) {
			nearest = min(nearest, abs(float(x)));
		}
	}
	COLOR = vec4(nearest / float(REACH + 1), 0.0, 0.0, 1.0);
}
