// The afternoon sky (sea_and_sky.tscn): the sky's gradient (dusk.gdshaderinc), the sun's
// disc where the scene's light comes from, and fair-weather cumulus: soft-edged billows,
// white where the sun lights their tops, blue-grey underneath, thinning toward the horizon
// as the haze swallows them. Below the horizon it darkens to the deep sea. The radiance —
// what the sky lends the scene's ambient light and its reflections — is this same sky, its
// clouds and its glow round the sun, without the disc, which the sun's own light stands
// for. No TIME: the radiance is drawn again only when the sky dims.
shader_type sky;

#include "res://scenes/art/dusk.gdshaderinc"

uniform vec4 sun_colour : source_color = vec4(1.0, 0.97, 0.9, 1.0);
// The disc's radius, as 1 - cos of its angle, and how bright it is over the sky.
uniform float sun_size = 0.0008;
uniform float sun_bright = 12.0;
uniform vec4 cloud_lit_colour : source_color = vec4(1.0, 0.99, 0.96, 1.0);
uniform vec4 cloud_shade_colour : source_color = vec4(0.58, 0.64, 0.74, 1.0);
// How bright a cloud's lit top is over the sky's own brightness.
uniform float cloud_bright = 1.35;
uniform vec4 deep_colour : source_color = vec4(0.04, 0.12, 0.2, 1.0);
// Whether the eye is under the sea (Underwater), and the water's colour that then
// stands in for every sky it sees: past the fog's reach all is one water, as the sea
// over it is fogged to that colour (water.gdshader). The sky is not fogged, so it is
// painted so. The radiance stays the open air's.
uniform bool under = false;
uniform vec4 under_colour : source_color = vec4(0.04, 0.2, 0.28, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), u.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

// Five octaves of value noise, each turned off the last so no grid shows.
float billows(vec2 p) {
	const mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float sum = 0.0;
	float weight = 0.52;
	for (int octave = 0; octave < 5; octave++) {
		sum += value_noise(p) * weight;
		p = turn * p * 2.03 + vec2(3.7, 9.1);
		weight *= 0.5;
	}
	return sum;
}

// How dense (0…1) the cumulus is at [p] on its ceiling, where more than [cover] of the
// billows build: soft at the edge, firming toward the middle.
float cumulus(vec2 p, float cover) {
	return smoothstep(cover, cover + 0.2, billows(p));
}

// The sky along [dir], with the sun toward [sun], its clouds in and its disc only when
// [disc]: what the eye sees, and what the scene is lit by.
vec3 afternoon_sky(vec3 dir, vec3 sun, bool disc) {
	vec3 colour = dusk_sky(dir, sun);
	if (dir.y > 0.0) {
		// The ceiling seen along dir, flattened toward the horizon, where the haze thins
		// the clouds out.
		float fade = smoothstep(0.0, 0.06, dir.y);
		vec2 plane = dir.xz / (dir.y + 0.06);
		vec2 at = plane * 0.26 + vec2(4.1, 1.3);
		float cover = mix(0.52, 0.42, gloom);
		float dense = cumulus(at, cover) * fade;
		// The side toward the sun is lit: less cloud a step sunward means a lit top.
		vec2 sunward = normalize(sun.xz + vec2(1e-5)) * 0.12;
		float shade = clamp((billows(at + sunward) - billows(at)) * 6.0 + 0.5, 0.0, 1.0);
		float inner = smoothstep(0.0, 1.0, dense);
		vec3 lit = cloud_lit_colour.rgb * cloud_bright;
		vec3 dark = mix(cloud_shade_colour.rgb, colour, 0.2);
		vec3 cloud = mix(lit, dark, mix(0.25, 0.85, inner) * shade);
		float halo = pow(max(dot(dir, sun), 0.0), 12.0);
		cloud += glow_colour.rgb * halo * (1.0 - inner) * 0.6;
		colour = mix(colour, dusk_dim(cloud), dense);
	} else {
		colour = mix(colour, dusk_dim(deep_colour.rgb), smoothstep(0.06, 0.35, -dir.y));
	}
	if (disc) {
		float shown = smoothstep(1.0 - sun_size * 1.3, 1.0 - sun_size, dot(dir, sun));
		colour = mix(colour, dusk_dim(sun_colour.rgb) * sun_bright, shown);
	}
	return colour;
}

void sky() {
	vec3 sun = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(0.4, 0.75, 0.53));
	if (AT_CUBEMAP_PASS) {
		COLOR = afternoon_sky(EYEDIR, sun, false);
	} else if (under) {
		COLOR = under_colour.rgb;
	} else {
		COLOR = afternoon_sky(EYEDIR, sun, true);
	}
}
