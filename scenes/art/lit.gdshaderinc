// Physically based light for a shader that writes its own light() to keep the sun off a
// face indoors and a lamp off one outdoors (ship.gdshaderinc): Lambert's diffuse, and a
// GGX lobe of the surface's roughness for the specular — Smith's visibility, Schlick's
// Fresnel off a dielectric's 4 % — as the engine's own lights a StandardMaterial3D. LIGHT_COLOR comes multiplied by PI, so the
// diffuse is divided by it and the specular, whose distribution carries its own, is not.

const float LIT_F0 = 0.04;

// The GGX specular a light along [l] lends a surface of [n] seen along [v], of
// [roughness], times the cosine of its incidence.
float lit_specular(vec3 n, vec3 l, vec3 v, float roughness) {
	float nl = max(dot(n, l), 0.0);
	if (nl <= 0.0) {
		return 0.0;
	}
	vec3 h = normalize(l + v);
	float nv = max(dot(n, v), 1e-4);
	float nh = max(dot(n, h), 0.0);
	float a = max(roughness * roughness, 0.002);
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float distribution = a2 / (PI * d * d);
	float k = a * 0.5;
	float visibility = 0.25 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	float lh = 1.0 - max(dot(l, h), 0.0);
	float lh2 = lh * lh;
	float fresnel = LIT_F0 + (1.0 - LIT_F0) * lh2 * lh2 * lh;
	return nl * distribution * visibility * fresnel;
}

// A colour given in sRGB — a vertex colour the mesh carries as its palette wrote it
// (ArtPalette), which no source_color hint converts — as the linear albedo light works in.
vec3 lit_linear(vec3 srgb) {
	return mix(
		pow((srgb + vec3(0.055)) / 1.055, vec3(2.4)), srgb / 12.92, lessThan(srgb, vec3(0.04045))
	);
}
