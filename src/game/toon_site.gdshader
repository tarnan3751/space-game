shader_type spatial;
render_mode ambient_light_disabled;

// The body of a construction site's model (MaterialKit.site, BuildingView), as toon_body.gdshaderinc
// draws it, held (MOVE_HELD) and drawn only below reveal_y (REVEAL): what is built so far.

#define MOVE_HELD
#define REVEAL
#include "res://src/game/toon_body.gdshaderinc"
