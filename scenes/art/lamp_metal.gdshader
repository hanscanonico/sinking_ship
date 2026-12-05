// A lamp's brass among its fellows' (LampGlobes): toon-lit, no specular.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://scenes/art/lamp_globe.gdshaderinc"

void vertex() {
	fade_distance = length(VIEW_MATRIX * MODEL_MATRIX[3]);
}

void fragment() {
	ALBEDO = albedo.rgb;
	if (faded(FRAGCOORD.xy)) {
		discard;
	}
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.5;
}
