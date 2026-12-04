shader_type spatial;
render_mode ambient_light_disabled;

// The body of a placement ghost on a spot it cannot take (MaterialKit.ghost_invalid), as
// toon_body.gdshaderinc draws it, lifted towards the camera (GHOST_OVER, effects.gdshaderinc): it
// shows over the building that blocks it as one object, its faces depth-tested among themselves.

#define GHOST_OVER
#include "res://src/game/toon_body.gdshaderinc"
