shader_type spatial;
// The river the kayaks go down (world/river.gd): dark and clear where it lies still, long white strands where it runs.
// UV is in metres, across and down it. Vertex colour: red is how near the bank, green how fast it runs, blue the white
// water behind a stone.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform vec3 g_top;
global uniform vec3 g_sun;
global uniform vec2 g_fog;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;  // Slope, crest strokes and a net of light, as on the sea.
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = COLOR.r;
	float fast = COLOR.g;
	float behind = COLOR.b;
	vec3 v = CAMERA_POSITION_WORLD - world_pos;
	float away = length(v);
	v /= away;
	vec3 lit = lin(g_light);
	vec3 slip = vec3(0.80, 0.90, 0.86) * (lit * 0.92 + 0.04);
	float px = fwidth(UV.x) + fwidth(UV.y);
	// Two sheets of waves that go down it at their own pace, drawn out long where it runs.
	vec4 a = texture(waves, vec2(UV.x * 0.115, (UV.y - TIME * mix(0.8, 4.4, fast)) * mix(0.060, 0.030, fast)));
	vec4 b = texture(waves, vec2(UV.x * 0.19 + 0.4, (UV.y - TIME * mix(0.5, 6.0, fast)) * mix(0.085, 0.045, fast)));
	vec2 g = (a.rg - 0.502) * 0.22 + (b.gr - 0.502) * 0.18;
	float net = min(a.a, b.a) + 0.35 * a.a * b.a;
	float down = clamp(1.0 - pow(edge, 2.2) * 1.05 + g.x * 0.4, 0.0, 1.0);
	vec3 bed = mix(vec3(0.26, 0.25, 0.12), vec3(0.12, 0.17, 0.08), smoothstep(0.46, 0.50, a.a * 0.4 + b.b * 0.3 + b.g * 0.5));
	bed *= 0.8 + 1.4 * smoothstep(0.42, 0.85, net) * (1.0 - 0.5 * down);
	vec3 deep = mix(vec3(0.004, 0.11, 0.115), vec3(0.025, 0.27, 0.25), fast * 0.6 + 0.4 * smoothstep(0.4, 0.6, a.g));
	vec3 col = mix(deep, bed, smoothstep(0.75, 0.15, down));
	col *= (1.0 + 2.4 * g.y) * (lit * 0.9 + lin(g_horizon) * 0.2);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	float low = 1.0 - max(dot(n, v), 0.0);
	col = mix(col, mix(lin(g_horizon), lin(g_top), 0.4), 0.04 + 0.30 * low * low * low);
	col = mix(col, vec3(0.40, 0.72, 0.66) * (lit * 0.9 + 0.05), 0.55 * smoothstep(0.52, 0.56 + px * 0.2, a.b + 0.35 * fast * b.b) * (0.3 + fast));
	// White: strands where it runs, behind stones, and a thin line along the banks.
	float strand = max(a.b, b.b * 0.92) + 0.30 * (a.g - 0.5) + 0.24 * (b.a - 0.4);
	float white = smoothstep(0.0, 0.05 + px * 0.3, strand - mix(0.80, 0.20, sqrt(fast)));
	// Where it runs, long tufts of white, more and closer together the faster it goes.
	float rush = texture(waves, vec2(UV.x * 0.31 + 0.2, (UV.y - TIME * mix(1.5, 6.5, fast)) * 0.034)).a;
	float more = texture(waves, vec2(UV.x * 0.53 - 0.1, (UV.y - TIME * mix(1.2, 5.0, fast)) * 0.061)).a;
	float torn = rush * 0.62 + more * 0.38 + 0.16 * (b.a - 0.5);
	white = max(white, smoothstep(0.0, 0.05 + px * 0.25, torn - mix(1.02, 0.44, smoothstep(0.10, 0.85, fast))));
	white = max(white, smoothstep(0.0, 0.05 + px * 0.3, behind - 0.50 - 0.5 * (a.a - 0.25)));
	white = max(white, smoothstep(0.0, 0.04 + px * 0.3, edge - 0.90 - 0.14 * b.a + 0.10 * fast));
	col = mix(col, slip, white * 0.96);
	col += lit * smoothstep(0.35, 0.6, pow(max(dot(n, normalize(normalize(g_sun) + v)), 0.0), 150.0)) * 0.6;
	col = mix(col, lin(g_horizon), (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y * 1.3)) * 0.92);
	col = clamp(col, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) {
		col = mix(12.92 * col, 1.055 * pow(max(col, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, col));
	}
	ALBEDO = col;
}
