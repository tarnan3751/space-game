shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// The hologram surface of a construction site's model (MaterialKit.site, BuildingView), as
// holo_body.gdshaderinc draws it, held (MOVE_HELD) and drawn only below reveal_y (REVEAL).

#define MOVE_HELD
#define REVEAL
#include "res://src/game/holo_body.gdshaderinc"
