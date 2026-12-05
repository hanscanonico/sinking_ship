// Wreckage on the sea (Flotsam), lit physically, its vertex colour its paint. Afloat, a piece rides the
// drawn sea's ripple (sea_ripple.gdshaderinc) at its middle, so it bobs with the
// water it sits in; falling through the air, it does not.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://scenes/art/sea_ripple.gdshaderinc"
#include "res://scenes/art/lit.gdshaderinc"

void vertex() {
	// Within a few centimetres of the sea plane a piece is afloat.
	float afloat = 1.0 - smoothstep(0.05, 0.3, abs(NODE_POSITION_WORLD.y));
	float ripple = sea_ripple(NODE_POSITION_WORLD.xz, TIME) * afloat;
	// The world's up in the piece's own frame: it is turned, never scaled.
	VERTEX += vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y) * ripple;
}

void fragment() {
	ALBEDO = lit_linear(COLOR.rgb);
	ROUGHNESS = 0.8;
}
