// A figure's hair, brows and moustache (Figure): cards cut out by their map's alpha, seen
// from both sides. See figure.gdshaderinc.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

#define CARDS
#include "res://scenes/art/figure.gdshaderinc"
