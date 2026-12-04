shader_type spatial;
render_mode cull_front, unshaded;

// The ink outline of a construction site's model (MaterialKit.site, BuildingView), as
// ink_body.gdshaderinc draws it, held (MOVE_HELD) and drawn only below reveal_y (REVEAL).

#define MOVE_HELD
#define REVEAL
#include "res://src/game/ink_body.gdshaderinc"
