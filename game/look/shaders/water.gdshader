shader_type spatial;
// The sea: cobalt glaze, deep and quiet offshore, thin and pale over sand, with marks trailed on it in white slip.
// It is painted in rings round the island, so the crests always run along the shore, whichever landing the crab is at.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform vec3 g_sea;
global uniform vec3 g_top;
global uniform vec3 g_deep;
global uniform vec3 g_sun;
global uniform float g_night;
global uniform float g_wind;
global uniform vec4 g_whale;
global uniform vec2 g_fog;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;  // From tools/make_waves.py: slope, crest strokes, net of light.
uniform sampler2D coast : repeat_disable, filter_linear_mipmap;  // From tools/bake_coast.gd: floor, distance to the edge, bottom.
uniform float world_half = 256.0;
uniform vec2 coast_mid = vec2(0.0);
uniform vec4 lamps[8];  // x, y, z and brightness of the nearest lamps.
uniform vec4 feet[6];  // x, z, seconds since it last touched, in the water.
uniform vec2 crab;
uniform vec3 glow_at;  // Where the river glows blue: x, z and strength.
varying vec3 world_pos;
// Colours that are the same all over, worked out once and not for every pixel.
varying flat vec3 near_col;
varying flat vec3 deep_col;
varying flat vec3 light_col;
varying flat vec3 sky_col;
varying flat vec3 haze_col;
varying flat vec3 slip_col;
varying flat vec3 glint_col;

void vertex() {
	near_col = lin(g_sea) * vec3(0.25, 1.0, 0.95);
	deep_col = lin(g_deep) * vec3(0.20, 0.72, 1.0);
	light_col = mix(vec3(1.0), lin(g_light), 0.75) * mix(1.0, 0.17, g_night);
	haze_col = lin(g_horizon);
	sky_col = mix(haze_col, lin(g_top), 0.7);
	slip_col = lin(mix(vec3(0.95, 0.97, 0.94) * mix(vec3(1.0), g_light, 0.6), g_light * 0.55, g_night));
	vec3 gold = mix(vec3(1.0, 0.72, 0.36), vec3(1.0), smoothstep(0.35, 0.6, normalize(g_sun).y));
	glint_col = lin(g_light) * mix(gold, vec3(0.75, 0.85, 1.0), smoothstep(0.6, 0.9, g_night));
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float whale(vec2 p) {
	vec2 q = p - g_whale.xy;
	float a = g_whale.z;
	q = vec2(cos(a) * q.x - sin(a) * q.y, sin(a) * q.x + cos(a) * q.y);
	float body = length(q / vec2(4.6, 15.0)) - 1.0;
	float fin = length(vec2(abs(q.x) - 7.5, q.y - 5.0 + abs(q.x) * 0.55) / vec2(6.0, 1.7)) - 1.0;
	float tail = length(vec2(abs(q.x) - 3.0, q.y + 17.0 + abs(q.x) * 0.35) / vec2(4.0, 1.5)) - 1.0;
	return smoothstep(0.20, 0.0, min(body, min(fin, tail))) * g_whale.w;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 v = CAMERA_POSITION_WORLD - world_pos;
	float away = length(v);
	v /= away;
	float px = fwidth(p.x) + fwidth(p.y);  // Metres in a pixel.

	// Two readings of the same picture, at different sizes, drifting past each other.
	// So far out the circles round the island would be straight lines. The sets of the cutscenes are there, and get circles of their own.
	vec2 q = p.x > 700.0 && p.y > 700.0 ? p - vec2(780.0, 960.0) : p;
	float r = length(q);
	vec2 out_ = q / r;
	float turn = atan(q.x, q.y) / 6.2831853;
	turn = fwidth(turn) < 0.5 ? turn : fract(turn);  // No seam where the angle starts again.
	vec4 a = texture(waves, vec2(turn * 13.0 + r * 0.003 + TIME * 0.0012, r / 52.0 + TIME * 0.0060), -0.6);
	vec4 b = texture(waves, vec2(turn * 29.0 - r * 0.006 - TIME * 0.0026, r / 23.0 + turn * 9.0 + TIME * 0.0110), -0.6);
	vec2 g = (a.rg - 0.502) * 0.7 + (b.rg - 0.502) * 0.5;
	float calm = 0.5 + 0.25 * (sin(p.x * 0.071 + p.y * 0.043 + TIME * 0.021) + sin(p.y * 0.097 - p.x * 0.052 + 1.7 - TIME * 0.017));
	g *= 0.55 + 0.6 * calm;
	vec3 n = normalize(vec3(g.x * out_.y + g.y * out_.x, 5.0, -g.x * out_.x + g.y * out_.y));

	// The bottom, and the glaze over it.
	vec4 bed = texture(coast, (p - coast_mid + g * 0.256) / (2.0 * world_half) + 0.5);
	float edge = bed.g * 16.0 - 4.0;
	float down = max(4.0 - bed.r * 5.0, 0.0);
	float net = min(a.a, b.a) + 0.35 * a.a * b.a;
	vec3 col = mix(near_col, deep_col, smoothstep(1.6, 3.9, down + (a.a - 0.5) * 0.2));
	col *= 1.0 + 1.5 * g.y + 0.22 * (calm - 0.5);
	vec2 fine = p * 0.085 + g * 0.05 + vec2(TIME * 0.004, -TIME * 0.003);
	vec2 fine_x = dFdx(fine);
	vec2 fine_y = dFdy(fine);
	if (down < 3.4) {
		// Where it is shallow the net is read once more, finer and closer: this is what a player at the edge looks at.
		float close = textureGrad(waves, fine, fine_x, fine_y).a;
		net = mix(net, close * (0.72 + 0.55 * b.a), smoothstep(0.20, 0.06, px) * 0.85);
		vec3 sand = vec3(0.56, 0.44, 0.235) * (1.0 - 0.13 * smoothstep(-0.2, 0.5, sin(edge * 15.0 + (a.a + b.r) * 5.0)) * smoothstep(0.12, 0.04, px));
		float lies = bed.b + (b.a - 0.5) * 0.16;
		sand = mix(sand, vec3(0.055, 0.13, 0.06), smoothstep(0.22, 0.27, lies));
		sand = mix(sand, vec3(0.30, 0.12, 0.10), smoothstep(0.66, 0.71, lies));
		// Light gathers in places, and is thin or missing between them.
		float gather = smoothstep(0.30, 0.72, a.r * 0.5 + b.r * 0.35 + b.a * 0.25);
		sand *= 0.80 + 1.25 * smoothstep(0.92 - 0.42 * gather, 1.02, net) * smoothstep(0.05, 0.5, down);
		vec3 thin = exp(-(down + 0.45) * vec3(2.1, 0.40, 0.62));  // Red goes first.
		vec3 clear = sand * light_col * thin + vec3(0.008, 0.170, 0.205) * light_col * (1.0 - thin.g);
		col = mix(clear, col, smoothstep(1.0, 3.4, down));
	}

	// Shadows of the crab and of the whale.
	vec3 sun = normalize(g_sun);
	vec2 from_crab = p - crab;
	float shade = smoothstep(8.6, 7.4, length(from_crab + g_sun.xz / max(g_sun.y, 0.35) * 6.0) + g.y * 2.0) * (1.0 - 0.5 * g_night);
	if (g_whale.w > 0.0) shade = max(shade, whale(p + g * 1.5));
	col *= mix(vec3(1.0), vec3(0.42, 0.46, 0.58), shade * 0.8);

	// The sky in it. Held back at low angles, or the far sea would be as pale as the sky.
	float low = 1.0 - max(dot(n, v), 0.0);
	col = mix(col, sky_col, 0.01 + 0.09 * low * low * low * low);

	// Glints: small and hard, on the waves that lean the right way. A low sun lays them in a ladder towards itself.
	vec3 half_way = normalize(sun + v);
	vec2 lean = half_way.xz / half_way.y;
	vec2 ahead = normalize(v.xz);
	float along = dot(lean, ahead);
	float side = lean.x * ahead.y - lean.y * ahead.x;
	float chance = exp(-side * side * 55.0 - along * along * 5.0) * smoothstep(12.0, 30.0, away);  // Close by they would be blots.
	float bright = smoothstep(0.0, 0.05, b.g * 0.6 + a.g * 0.4 - mix(0.95, 0.608 - 0.0005 * min(away, 220.0), chance)) * (1.0 - shade) * smoothstep(0.5, 5.0, edge);
	col = mix(col, glint_col, bright * 0.95);

	if (g_night > 0.0) {
		for (int i = 0; i < 4; i++) {
			if (lamps[i].w <= 0.0) break;
			vec3 to = lamps[i].xyz - world_pos;
			float d = dot(to, to);
			if (d > 250.0) continue;
			col += vec3(1.0, 0.45, 0.14) * lamps[i].w * g_night * exp(-d * 0.02) * (0.03 + 2.5 * pow(max(dot(n, normalize(normalize(to) + v)), 0.0), 90.0));
		}
		// What glows in the river: a few points that come and go, and thin threads of light between them.
		float d_glow = distance(p, glow_at.xy);
		float near_glow = glow_at.z * g_night * exp(-d_glow * d_glow * 0.006);
		if (near_glow > 0.02) {
			vec2 cell = floor(p * 0.9);
			vec2 seat = p * 0.9 - cell - 0.25 - 0.5 * vec2(rnd(cell + 3.1), rnd(cell + 5.7)) + g * 0.2;
			float point = smoothstep(0.055 + px, 0.03, length(seat)) * step(0.72, rnd(cell)) * smoothstep(-0.2, 0.7, sin(TIME * 0.5 + rnd(cell + 9.3) * 6.28));
			float thread = smoothstep(0.98, 1.10, net) * smoothstep(0.50, 0.62, a.r * 0.5 + b.g * 0.5);
			col += vec3(0.05, 0.42, 0.50) * near_glow * (0.012 + 0.30 * thread + 1.1 * point);
		}
	}

	// White slip. Crests come in groups with calm water between them, and swell and fade as they go.
	float need = 1.0 - 0.70 * smoothstep(0.46, 0.86, calm) * (1.0 + 0.22 * (g_wind - 1.0)) + 0.45 * smoothstep(0.25, 0.8, px);  // Too thin to draw far off, where they would break into dots.
	float soft = 0.05 + px * 0.5;
	float slip = max(smoothstep(need, need + soft, a.b - 0.30 * smoothstep(70.0, 20.0, away)), smoothstep(need + 0.20, need + 0.20 + soft, b.b) * smoothstep(75.0, 45.0, away)) * smoothstep(4.0, 6.5, edge);

	// The edge of the land: a scalloped line that breathes, and a thinner, broken one coming in behind it.
	if (edge < 4.5) {
		float line = max(px * 0.7, 0.02);
		float lobes = (1.0 - b.a) * 0.26;
		float breath = 0.07 * sin(TIME * 0.55 + turn * 90.0);
		float rim = edge - 0.12 - breath - lobes;
		float at_edge = smoothstep(line, -line, rim) * smoothstep(-0.17 - line, -0.17 + line, rim + 0.07 * b.a);
		at_edge = max(at_edge, smoothstep(0.70, 0.76 + px, net) * step(rim, -0.1) * smoothstep(-1.5, -0.7, rim));  // Behind it, lace over wet sand.
		float t = fract(TIME * 0.075 + 0.35 * sin(turn * 60.0));
		float in_ = abs(edge - mix(2.7, 0.70, t) - lobes * 1.3);
		float behind = smoothstep(line, -line, in_ - 0.085 * sin(t * 3.1416)) * step(0.30, a.a * 0.6 + b.g * 0.5);
		slip = max(slip, max(at_edge, behind));
	}
	if (dot(from_crab, from_crab) < 676.0) {
		for (int i = 0; i < 6; i++) {
			vec4 f = feet[i];
			float d = length(p - f.xy) + g.y * 0.25;
			float w = 0.075 + px * 0.5;
			slip = max(slip, smoothstep(w, w * 0.6, abs(d - 1.0 - f.z * 1.9)) * clamp(1.0 - f.z * 0.45, 0.0, 1.0) * f.w);
			slip = max(slip, smoothstep(w, w * 0.6, abs(d - 0.95)) * f.w);
		}
	}
	col = mix(col, slip_col, clamp(slip, 0.0, 1.0) * mix(0.72, 0.95, smoothstep(9.0, 3.0, edge)));
	col = mix(col, haze_col, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y * 0.5)) * 0.05);
	col = clamp(col, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = mix(12.92 * col, 1.055 * pow(max(col, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, col));
	ALBEDO = col;
}
