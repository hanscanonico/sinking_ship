// A figure's surface (#878, Figure): its map under its slot's tint, as the Unity port
// draws them (FigureLook.tint), lit physically; the seat's effects over it — the hands'
// flash and a coming shove's heat, as brawler.gdshader drew them on the sailor — and, on a
// seat's own arms, the squash toward the eye and the cut to the arms alone.

uniform sampler2D albedo_map : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_normal = false;
// The colour the map is woven about grey for (FigureLook.over), or the colour itself.
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness = 0.8;
// A woven map is laid in metres on a cap or a waistcoat: this many repeats to the UV.
uniform float uv_scale = 1.0;
// Where the hands are, on the skin's UV (the port's HandsGlow.png): black elsewhere.
uniform sampler2D hands : hint_default_black, filter_linear;
uniform vec3 flash_colour : source_color = vec3(1.0);
uniform float flash = 0.0;
uniform vec3 heat_colour : source_color = vec3(1.0, 0.42, 0.08);
uniform vec3 heat_core : source_color = vec3(1.0, 0.94, 0.76);
uniform float heat = 0.0;
// On a seat's own arms (FirstPersonArms), as brawler.gdshader: squashed toward the eye past
// its near plane, and only what the export marked the arms' (UV2.x, export_figure.py).
uniform float eye_squash = 1.0;
uniform float eye_near = 0.05;
uniform bool arms_only = false;

// The heat's rim and its beat, as brawler.gdshader's.
const float RIM_POWER = 2.5;
const float RIM_GLOW = 2.2;
const float BEAT_SLOW = 9.0;
const float BEAT_FAST = 17.0;

varying float arm;

void vertex() {
	arm = UV2.x;
	if (eye_squash < 1.0) {
		vec4 eye = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		float far = -eye.z;
		if (far > eye_near) {
			eye.xyz *= (eye_near + (far - eye_near) * eye_squash) / far;
		}
		VERTEX = (inverse(MODELVIEW_MATRIX) * eye).xyz;
	}
}

void fragment() {
	if (arms_only && arm < 0.5) {
		discard;
	}
	vec2 uv = UV * uv_scale;
	vec4 base = texture(albedo_map, uv);
	float hand = texture(hands, UV).r;
	float glow = hand * flash;
	// The glow tints the hand as well as lighting it, so it reads from across a deck
	// without washing the hand out to a blank shape up close.
	ALBEDO = mix(base.rgb * tint, flash_colour, glow * 0.5);
	if (has_normal) {
		NORMAL_MAP = texture(normal_map, uv).rgb;
	}
	ROUGHNESS = roughness;
	EMISSION = flash_colour * glow * 0.8;
	if (heat > 0.0) {
		float beat = 0.8 + 0.2 * sin(TIME * mix(BEAT_SLOW, BEAT_FAST, heat));
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), RIM_POWER);
		vec3 burn = mix(heat_colour, heat_core, heat * heat * max(edge, hand));
		EMISSION += burn * (edge * RIM_GLOW + hand) * heat * beat;
	}
#ifdef CARDS
	ALPHA = base.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
#endif
}
