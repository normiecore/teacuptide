shader_type spatial;
// Painted porcelain: thick clear glaze over a picture, with gold where it has been mended. The light is that of paint.gdshader.
// Red of the vertex colour says what a point is: 0 glazed, 0.5 bare where it broke, 1 gold.
render_mode cull_disabled, specular_disabled, ambient_light_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_top;
global uniform vec3 g_sun;
global uniform vec3 g_horizon;
global uniform vec3 g_deep;
global uniform float g_night;
global uniform vec2 g_fog;
uniform vec4 lamps[8];
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform float matt = 0.0;  // 1 for the wood they lie on.
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
instance uniform float run = 1.0;  // How far the gold has run along its seams.
instance uniform float shine = 0.0;  // A little more light on a piece in the hand, or a plate just finished.

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 here;
varying float kind;
varying float along;
varying float under;
varying vec3 col_;
varying vec2 lamp_;
varying vec3 lamp_way;
varying float away;

void vertex() {
	kind = COLOR.r;
	along = UV2.x;
	if (kind > 0.75) {  // It swells up out of the seam behind its rounded tip.
		VERTEX -= NORMAL * UV2.y * (1.0 - smoothstep(0.0, 0.05, run * 1.06 - along));
	}
	here = VERTEX;
	under = step(NORMAL.y, -0.2);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	lamp_ = vec2(0.0);
	lamp_way = vec3(0.0, 1.0, 0.0);
	if (g_night > 0.0) {
		vec3 way = vec3(0.0, 0.001, 0.0);
		for (int i = 0; i < 8; i++) {
			if (lamps[i].w <= 0.0) break;
			vec3 to = lamps[i].xyz - world_pos;
			float d2 = dot(to, to);
			if (d2 > 60.0) continue;
			to *= inversesqrt(d2);
			float near = lamps[i].w * exp(-d2 * 0.10) * mix(0.34, 1.0, 1.0 / (1.0 + 7.0 * d2));  // A candle close by makes a pool of light.
			lamp_.x += near * (0.35 + 0.65 * max(dot(world_normal, to), 0.0));
			lamp_.y += near;
			way += near * to;
		}
		lamp_way = way;
	}
	away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	if (kind > 0.75 && along > run * 1.06) discard;
	vec3 c = texture(picture, UV).rgb;
	c *= mix(vec3(1.10, 1.03, 0.92), vec3(1.0), matt);  // Under so much sky cream would go grey.
	c = mix(c, vec3(0.74, 0.66, 0.52), under);
	c = mix(c, vec3(0.60, 0.50, 0.37), smoothstep(0.2, 0.3, kind));
	c = mix(c, vec3(0.93, 0.56, 0.10), smoothstep(0.7, 0.8, kind));
	col_ = c;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
}

vec3 around(vec3 r, float day, vec3 key_) {
	vec3 o = mix(lin(g_deep) * 0.6 + vec3(0.02, 0.01, 0.008) * day, mix(lin(g_horizon), lin(g_top), smoothstep(0.0, 0.7, r.y)), smoothstep(-0.14, 0.08, r.y));
	vec3 u = normalize(vec3(g_sun.z, 0.25, -g_sun.x));
	vec2 q = vec2(dot(r, u), r.y);
	return o + vec3(3.4, 3.3, 3.1) * key_ * smoothstep(0.36, 0.24, abs(q.x - 0.55)) * smoothstep(0.30, 0.18, abs(q.y - 0.58));
}

void light() {
	mat3 turn = mat3(INV_VIEW_MATRIX);
	vec3 v = turn * VIEW;
	vec3 sun = turn * LIGHT;
	vec3 n = normalize(world_normal);
	if (dot(n, v) < -0.12) n = -n;
	float day = 1.0 - g_night;
	vec3 key_ = lin(g_light) * mix(1.12, 0.30, g_night);
	float gold = step(0.75, kind);
	float bare = step(0.25, kind) * (1.0 - gold);
	vec4 h = texture(brush, here.xz * 3.1);
	vec2 g = (h.rg - 0.502) * mix(0.035, 0.16, gold);
	n = normalize(n - vec3(g.x, 0.0, g.y));
	vec3 al = col_ * (0.95 + 0.10 * h.b);
	float up = n.y * 0.5 + 0.5;
	vec3 soft = (mix(lin(g_horizon) * vec3(0.44, 0.40, 0.38), lin(g_top) * 0.35 + vec3(0.18, 0.24, 0.34) * mix(0.35, 1.0, day), up) + key_ * 0.06) * mix(2.3, 1.0, day);
	float dif = clamp(dot(n, sun) * 0.85 + 0.15, 0.0, 1.0);
	vec3 col = al * (soft + key_ * dif * ATTENUATION) * (1.0 + 0.10 * shine);
	float k = 1.0 - max(dot(n, v), 0.0);
	vec3 back = around(reflect(-v, n), day, key_);
	float coat = (1.0 - bare) * (1.0 - 0.80 * matt);
	col = mix(col, back, (0.05 + 0.75 * k * k * k * k * k) * coat * (1.0 - gold));
	col = mix(col, back * vec3(1.0, 0.70, 0.24) + al * 0.42 * (soft + key_), gold * 0.70);
	float q = max(dot(n, normalize(sun + v)), 0.0);
	vec3 tint = mix(vec3(1.0), vec3(1.0, 0.78, 0.36), gold);
	col += key_ * tint * (pow(q, 700.0) * 8.0 + pow(q, 70.0) * mix(0.35, 0.9, gold)) * coat * ATTENUATION;
	if (lamp_.y > 0.002) {
		float s = pow(max(dot(n, normalize(normalize(lamp_way) + v)), 0.0), 120.0);
		col += (al * lamp_.x + coat * 0.8 * lamp_.y * s) * vec3(1.0, 0.50, 0.18) * 1.7 * g_night;
	}
	col = tone(col);
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y)) * 0.92);
	DIFFUSE_LIGHT = lin(clamp(col, 0.0, 1.0));
}
