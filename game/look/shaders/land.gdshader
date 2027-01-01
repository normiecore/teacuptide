shader_type spatial;
// The island: its colours come from one picture seen from above, and where it is steep from layers in the rock.
// The light is the same as for everything else (see paint.gdshader). At most three picture readings a pixel.
render_mode cull_back, specular_disabled, ambient_light_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_top;
global uniform vec3 g_sun;
global uniform vec3 g_horizon;
global uniform vec3 g_sea;
global uniform vec3 g_deep;
global uniform float g_night;
global uniform float g_wet;
global uniform float g_green;
global uniform vec2 g_fog;
uniform vec4 lamps[8];  // x, y, z and brightness of the nearest lamps.

uniform sampler2D brush : repeat_enable, filter_linear_mipmap;  // Slope in red and green, fine height in blue, broad patches in alpha.
uniform sampler2D picture : repeat_disable, filter_linear_mipmap;
uniform sampler2D speck : repeat_enable, filter_linear_mipmap;  // Small cells: how near the middle of one in red, a number of its own in green.
uniform sampler2D tree_shade : repeat_disable, filter_linear_mipmap;
uniform vec2 slant;  // How far along the ground a shadow falls for each metre of height.
uniform float half_size = 154.0;  // Metres each way the two pictures cover.
#define KEY (lin(g_light) * mix(1.12, 0.30, g_night))
#define sky_lo lin(g_horizon)
#define sky_hi lin(g_top)
#define sea_ lin(g_deep)

varying vec3 soft;  // Light from all round, times how open the point is to the sky.
varying float open_;
varying float lamp_;
varying vec3 stone;
varying vec3 world_pos;
varying vec3 world_normal;
varying float away;
varying float apart;  // Metres from the nearest landing.

vec3 richer(vec3 c) {  // The same small push every painted thing gets.
	return max(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.22), vec3(0.0)) * 0.80;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	open_ = COLOR.a;
	float up = world_normal.y * 0.5 + 0.5;
	float day = 1.0 - g_night;
	soft = all_round(sky_lo, sky_hi, lin(COLOR.rgb) * KEY * 0.5, KEY, up, open_ * open_, day);
	stone = richer(lin(COLOR.rgb));
	lamp_ = 0.0;
	if (g_night > 0.0) {
		for (int i = 0; i < 8; i++) {
			if (lamps[i].w <= 0.0) break;
			vec3 to = lamps[i].xyz - world_pos;
			float d2 = dot(to, to);
			if (d2 > 60.0) continue;
			lamp_ += lamps[i].w * exp(-d2 * 0.10) * (0.35 + 0.65 * max(dot(world_normal, to * inversesqrt(d2)), 0.0));
		}
	}
	float to_landing = (round(atan(world_pos.x, world_pos.z) / TAU * 5.0)) * TAU / 5.0;
	vec2 in_landing = mat2(vec2(cos(to_landing), sin(to_landing)), vec2(-sin(to_landing), cos(to_landing))) * world_pos.xz - vec2(0.0, 136.0);
	apart = length(max(abs(in_landing) - 8.0, vec2(0.0)));
	away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
}

vec3 around(vec3 r, float day, vec3 key_) {  // What the glaze reflects: sky above, sea below, one broad window of light.
	vec3 o = mix(sea_ * 0.6 + vec3(0.02, 0.01, 0.008) * day, mix(sky_lo, sky_hi, smoothstep(0.0, 0.7, r.y)), smoothstep(-0.14, 0.08, r.y));
	vec3 u = normalize(vec3(g_sun.z, 0.25, -g_sun.x));
	vec2 q = vec2(dot(r, u), r.y);
	return o + vec3(3.4, 3.3, 3.1) * key_ * smoothstep(0.36, 0.24, abs(q.x - 0.55)) * smoothstep(0.30, 0.18, abs(q.y - 0.58));
}

void light() {
	mat3 turn = mat3(INV_VIEW_MATRIX);
	vec3 v = turn * VIEW;
	vec3 sun = turn * LIGHT;
	vec3 n = normalize(world_normal);
	float day = 1.0 - g_night;
	vec3 key_ = KEY;
	vec4 h = texture(brush, (world_pos.xz + world_pos.y * vec2(0.55, 0.83)) * 0.14);
	// Close to a landing the ground is set with small flat dabs, which nobody can see further off. Trees only stand further
	// off, so a point needs one of the two pictures and never both.
	vec2 at = world_pos.xz * 0.17, along = dFdx(at), down = dFdy(at);
	vec2 cell = vec2(0.5);
	float leaves = 0.0;
	if (apart < 13.0) {
		cell = mix(vec2(0.5), textureGrad(speck, at, along, down).rg, smoothstep(13.0, 9.0, apart));
	} else {
		at = (world_pos.xz + slant * 4.6 + (h.rg - 0.502) * 1.4) / half_size * 0.5 + 0.5;
		leaves = textureGrad(tree_shade, at, along / 0.17 / half_size * 0.5, down / 0.17 / half_size * 0.5).r;
	}
	// The edges between colours are pushed about by the dabs and the brush, so they stay crisp close up.
	vec2 push = (h.rg - 0.502) * 0.7 + vec2(cell.g - 0.5, sin(cell.g * 40.0) * 0.5 * step(0.001, abs(cell.g - 0.5))) * 0.5;
	vec3 al = richer(lin(texture(picture, (world_pos.xz + push) / half_size * 0.5 + 0.5).rgb));
	al = in_season(quieter(al), g_green);
	al *= 1.0 + (cell.g - 0.5) * 0.13;
	al = mix(al, vec3(0.06, 0.03, 0.02), smoothstep(0.74, 0.82, cell.r) * step(0.80, cell.g) * 0.25);
	al = mix(al, stone * mix(vec3(0.62, 0.80, 0.38), vec3(0.85, 0.92, 0.55), step(0.5, h.b)), step(half_size, max(abs(world_pos.x), abs(world_pos.z))));  // On the far islets.
	float near = exp(-away / 40.0);
	float fine = smoothstep(0.40, 0.46, h.b) * 0.5 + smoothstep(0.56, 0.62, h.b) * 0.5;
	al *= 1.0 + (fine - 0.5) * (0.135 + 0.16 * near);
	// Rock lies in layers, each a little lighter or darker, with a dark line where one ends.
	float steep = smoothstep(0.80, 0.72, n.y + (h.b - 0.5) * 0.10);
	float warm = clamp((stone.r - stone.b * 2.2) * 5.0, 0.0, 1.0);
	float layer = world_pos.y * 0.95 + sin(world_pos.x * 0.11 + world_pos.z * 0.08) * 0.5 + (h.a - 0.5) * 0.9;
	float k = floor(layer), f = layer - k;
	float tint = fract(sin(k * 12.9898) * 43758.55);
	vec3 rock = stone * mix(0.80, 1.22, tint);
	rock = mix(rock, stone * mix(vec3(1.45, 1.55, 1.75), vec3(0.50, 0.42, 0.45), step(0.62, tint)), warm * step(0.34, abs(tint - 0.55)));
	rock *= (1.0 - 0.38 * smoothstep(0.10, 0.02, f)) * (0.86 + 0.28 * fine);
	al = mix(al, rock, steep);
	al *= 1.0 - 0.30 * g_wet;
	vec2 g = (h.rg - 0.502) * (0.13 + 0.39 * near);
	n = normalize(n - vec3(g.x, g.x * 0.55 + g.y * 0.83, g.y));
	float shadow = 1.0 - smoothstep(0.35, 0.60, leaves) * 0.8 * (1.0 - steep * 0.5);
	float coat = 0.10 + 0.13 * steep + 0.12 * g_wet;
	float nl = dot(n, sun), nv = max(dot(n, v), 0.0);
	nl = mix(max(nl, 0.0), clamp(nl * 0.92 + 0.20, 0.0, 1.12), 0.5);  // It wraps a little way round.
	vec3 col = al * (soft + key_ * nl * shadow);
	float e = 1.0 - nv;
	col = mix(col, around(reflect(-v, n), day, key_), (0.05 + 0.75 * e * e * e * e * e) * coat * mix(0.35, 1.0, open_));
	float q = max(dot(n, normalize(sun + v)), 0.0);
	col += key_ * pow(q, 90.0) * 0.35 * coat * shadow;
	col += al * lamp_ * vec3(1.0, 0.50, 0.18) * 1.7 * g_night;
	if (world_pos.y < 0.0) col = mix(col, sea_, clamp(-world_pos.y * 0.55, 0.0, 0.85));
	col = tone(col);
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y)) * 0.92);
	DIFFUSE_LIGHT = lin(clamp(col, 0.0, 1.0));  // The renderer encodes lit colours for the screen itself.
}
