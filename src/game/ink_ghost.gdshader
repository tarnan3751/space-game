shader_type spatial;
render_mode cull_front, unshaded;

// The ink outline of a placement ghost on a spot it cannot take (MaterialKit.ink_over), as
// ink_body.gdshaderinc draws it, lifted towards the camera with its body (GHOST_OVER).

#define GHOST_OVER
#include "res://src/game/ink_body.gdshaderinc"
