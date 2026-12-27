shader_type spatial;
// The water of a clay fountain: threads that fall from the small bowl, and rings that run out where they land. Vertex colour:
// red is how far a point has fallen, or how far out on a pool it is, green how far round, blue 1 for a pool.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform float g_night;
varying vec3 how;

void vertex() {
	how = COLOR.rgb;
	if (how.b < 0.5) VERTEX += NORMAL * 0.006 * sin(how.r * 21.0 - TIME * 13.0 + how.g * 6.3);
}

void fragment() {
	vec3 lit = lin(g_light) * mix(1.0, 0.36, g_night);
	vec3 slip = vec3(0.80, 0.92, 0.90) * (lit * 0.92 + 0.04);
	vec3 deep = vec3(0.13, 0.42, 0.50) * (lit * 0.9 + 0.05);
	float white;
	if (how.b > 0.5) {
		float ring = sin(how.r * 24.0 - TIME * 3.4 + 0.5 * sin(how.g * 25.1 + TIME * 0.7));
		white = 0.16 + 0.42 * smoothstep(0.55, 1.0, ring) * smoothstep(0.15, 0.5, how.r) * smoothstep(1.02, 0.7, how.r);
	} else {
		white = 0.42 + 0.58 * smoothstep(-0.3, 0.5, sin(how.r * 19.0 - TIME * 15.0 + how.g * 12.0) + 0.5 * sin(how.g * 30.0));
	}
	vec3 col = clamp(mix(deep, slip, white), 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = mix(12.92 * col, 1.055 * pow(max(col, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, col));
	ALBEDO = col;
}
