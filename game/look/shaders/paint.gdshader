shader_type spatial;
// Glazed pottery on solid things. What a part is made of (wood, stone, cloth...) comes from one picture in `stuffs`:
// slope in red and green, height in blue, ink in alpha. The glaze gathers in hollows, where it is deeper and darker,
// and thins on edges and high places, where the warm clay shows. Then soft stored light, sun with shadows and a clear coat.
// Only glaze, wet things and metal shine like glaze (`coat` in stuffs.json). The rest has a wide, faint sheen.
// VARIANT HERE
render_mode cull_disabled, specular_disabled, ambient_light_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_top;
global uniform vec3 g_sun;
global uniform vec3 g_shade;
global uniform vec3 g_horizon;
global uniform vec3 g_sea;
global uniform vec3 g_deep;
global uniform float g_night;
global uniform vec4 g_whale;
global uniform vec2 g_fog;
global uniform float g_wind;  // How strong the breeze is: 1 is an ordinary day.
global uniform vec4 g_feet;  // Where the player's feet are, and 1 while there is anybody.
global uniform float g_wet;  // 1 in the rain: what faces up is darker and shinier.
global uniform float g_green;  // Wild grass: 1 is fresh after the winter's rain, -1 dry at the end of summer.
global uniform vec4 g_cut_a;  // Seen from inside a house, what stands outside it on the eye's side sinks away: which way that is (x and z)
global uniform vec4 g_cut_b;  // and how far along, for up to two sides. What has a sway of -1 stays.
global uniform vec4 g_tone;  // Shadow depth, colour strength in light, dark edges, colour strength in shade.
uniform float wet_below = 0.0;  // Where the water stands. Lower than the sea beside a pool that has been let down.
uniform vec4 lamps[8];  // x, y, z and brightness of the nearest lamps.

uniform sampler2DArray stuffs : repeat_enable, filter_linear_mipmap;
uniform vec4 stuff_how[96];  // How strong the relief is, how much glaze gathers, how shiny, and which picture.
uniform vec4 stuff_ink[96];  // Colour of the ink, and how strong.
uniform sampler2D round_here : repeat_disable, filter_linear_mipmap;  // The island from above. Blurred, it says what colour the ground throws back.
uniform float kind_light = 0.0;  // A faint light from where one looks, on people and animals only. The sun and its shadows stay.
#ifdef SKIN
uniform sampler2D skin : repeat_disable, filter_linear_mipmap;  // A picture of its own: colour, and stored light in alpha.
#endif
#define KEY (lin(g_light) * mix(1.12, 0.30, g_night))
#define sky_lo lin(g_horizon)
#define sky_hi lin(g_top)
#define sea_ lin(g_deep)
varying vec4 soft;  // Light from all round times how open the point is to the sky, and how open.
varying vec4 paint_;  // Colour, and how hollow the place is: above 0 glaze gathers, below 0 it thins.
varying vec4 lamp_;  // Which way lamplight mostly comes from times how near, and how much falls on this point.
#ifdef PRINTED
uniform sampler2D picture : filter_linear, repeat_disable;  // Painted on in blue. See-through where there is nothing.
uniform vec3 print_ink = vec3(0.035, 0.085, 0.33);
varying vec2 print_at;
#endif
varying vec3 world_pos;
varying vec3 world_normal;
varying vec2 extra;  // Sway and glow.
varying float across;  // Metres to the side of the middle of a landing, for its lawns and sand.
varying flat int made;  // What it is made of.
varying vec3 base;  // Set for each pixel, not carried from the points.
#ifdef GROUND
varying vec2 bump;  // How the brush leans the surface, the same.
#endif
uniform float bend = 0.0;  // Whale body motion.
instance uniform float flash = 0.0;  // Brightens a thing for a moment when it is touched.
instance uniform float ghost = 0.0;  // 1 shows a thing you are about to place, -1 one that does not fit.
#ifdef MELT
instance uniform float melt = 0.0;  // How much of it is gone already, grain by grain. See look/melt.gd.
instance uniform float front = 1.0;  // 0 for ground, which would cover what stands on it.
uniform float nearer = 0.0012;  // It lies in front of what takes its place by this part of its distance: as far as the two may be apart.
#endif
#ifdef CLEAR
uniform vec3 eye;
uniform vec4 person;  // Where the player is, and 1 when they are ashore.
uniform vec3 meant = vec3(0.0);  // The foot of the tree the player has touched, in the world (x and z), and 1 while it stands whatever is behind it.
instance uniform float stay = 0.0;  // From 1 up the player's place doesn't matter: 1 is there and 2 is gone, as a cave roof is.
#endif
#ifdef GROUND
// What people walk on. Near its edges it takes the hill's own colours, from the same picture and with the same brush as in
// land.gdshader, so that nobody sees where one ends and the other begins.
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform sampler2D hill_picture : repeat_disable, filter_linear_mipmap;
uniform float half_size = 154.0;
instance uniform vec4 hill = vec4(-999.0, -999.0, 999.0, 999.0);  // Where the hill begins on each side: least x and z, most x and z. Far off where it doesn't.
varying vec2 here;
varying float away;
uniform float turf = 0.0;  // How far the green has come in the dunes: 0 is bare sand, 3 is as far as it goes.
uniform vec3 turf_at = vec3(0.0, 9999.0, 1.0);  // The middle of it in the world (x and z), and how far it reaches.
uniform vec3 turf_low : source_color = vec3(0.42, 0.52, 0.27);
uniform vec3 turf_high : source_color = vec3(0.66, 0.70, 0.38);
#endif
#ifdef LAND
uniform sampler2D tree_shade : filter_linear_mipmap;  // Red is under the leaves, green is around the trunk.
uniform vec2 slant;  // How far along the ground a shadow falls for each metre of height.
uniform float shade_half;
#endif

void vertex() {
	extra = UV2;
	made = int(CUSTOM0.x + 0.5);
#ifdef PRINTED
	print_at = CUSTOM1.xy;
#endif
#ifdef CLEAR
	// A tree or house between the camera and the player sinks out of the way. It is always solid or gone, never see-through.
	vec3 foot = (MODEL_MATRIX * vec4(CUSTOM1.x, 0.0, CUSTOM1.y, 1.0)).xyz;
	vec3 ray = person.xyz - eye;
	float along = dot(foot.xz - eye.xz, ray.xz) / max(dot(ray.xz, ray.xz), 0.01);
	vec3 over = eye + ray * along;
	float hides = person.w * smoothstep(3.6, 2.4, distance(foot.xz, over.xz)) * smoothstep(0.98, 0.90, along) * smoothstep(12.0, 9.0, over.y) * step(-0.3, along);
	hides *= 1.0 - meant.z * step(distance(foot.xz, meant.xy), 0.8);
	if (stay > 0.5) {
		hides = stay - 1.0;
	}
	VERTEX = mix(VERTEX, vec3(CUSTOM1.x, 0.0, CUSTOM1.y), hides);
#endif
	if (bend > 0.0) {
		float k = VERTEX.z * 0.07;
		VERTEX.y += sin(TIME * 0.7 + k) * bend * (0.3 + k * k * 1.4) + UV2.x * sin(TIME * 0.7 - 0.9) * 3.0;
	} else if (UV2.x > 0.0) {
		// Worked out in the world, so a thing sways the same whether it is drawn alone or joined to others.
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wind = vec3(sin(TIME * 1.3 + w.x * 0.9 + w.z * 1.1) + 0.5 * sin(TIME * 2.9 + w.x * 2.3 + w.z),
				0.25 * sin(TIME * 2.1 + w.z * 2.0), cos(TIME * 1.1 + w.z * 0.8 + w.x));
		// Back from the world into the thing's own space, whatever its size, or a small one alone would sway less than one that is joined.
		mat3 turned = mat3(MODEL_MATRIX);
		vec3 undo = 1.0 / max(vec3(dot(turned[0], turned[0]), dot(turned[1], turned[1]), dot(turned[2], turned[2])), vec3(0.0001));
		VERTEX += UV2.x * g_wind * wind * turned * undo;
		if (g_feet.w > 0.0) {  // Leaves lean out of the way of whoever walks among them. The foot of a plant stays where it is.
			vec2 off = w.xz - g_feet.xz;
			float high = w.y - g_feet.y;
			float gap = length(off);
			float lean = g_feet.w * max(0.52 - gap, 0.0) * smoothstep(0.0, 0.35, high) * smoothstep(1.9, 1.3, high);
			VERTEX += vec3(off.x, -0.35 * gap, off.y) / max(gap, 0.05) * lean * turned * undo;
		}
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bank = (made == 21 || made == 20) && UV2.y < -1.5 && UV2.y > -2.0 ? 0.16 : 0.0;  // Lawn and soil: a higher step of the garden comes right up to the wall.
	if ((dot(world_pos.xz, g_cut_a.xy) > g_cut_a.z - bank || dot(world_pos.xz, g_cut_b.xy) > g_cut_b.z - bank) && UV2.x > -0.5) {  // It sinks away.
		VERTEX -= vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y) / max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 0.0001) * 40.0;
		world_pos.y -= 40.0;
	}
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
#ifdef GROUND
	here = VERTEX.xz;
	away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
#endif
	across = 0.0;
	if (UV2.y < -1.5 && UV2.y > -2.0 && dot(world_pos.xz, world_pos.xz) < 148.0 * 148.0) {  // Home is further out.
		float landing = round(atan(world_pos.x, world_pos.z) / TAU * 5.0) * TAU / 5.0;
		across = world_pos.x * cos(landing) - world_pos.z * sin(landing);
	}
	float up = world_normal.y * 0.5 + 0.5;
	float day = 1.0 - g_night;
	vec3 floor_ = vec3(0.15, 0.24, 0.06);  // The lawn at home.
	if (dot(world_pos.xz, world_pos.xz) < 148.0 * 148.0) {
		floor_ = lin(textureLod(round_here, world_pos.xz / 154.0 * 0.5 + 0.5, 4.0).rgb);
		floor_ *= 0.26 / max(dot(floor_, vec3(0.3, 0.59, 0.11)), 0.02);
	}
	soft = vec4(all_round(sky_lo, sky_hi, floor_ * KEY * 0.95, KEY, up, COLOR.a * COLOR.a, day), COLOR.a);
	vec3 c = lin(clamp(COLOR.rgb, 0.0, 1.0));
	paint_ = vec4(max(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.22), vec3(0.0)) * 0.80 + max(COLOR.rgb - 1.0, 0.0) * 4.0, CUSTOM0.y);
	if (UV2.y < -1.5 && UV2.y > -2.0) {
		float home_ = step(148.0 * 148.0, dot(world_pos.xz, world_pos.xz));  // Somebody lives there, so it never gets as dry.
		paint_.rgb = in_season(paint_.rgb, g_green < 0.0 ? g_green * mix(1.0, 0.35, home_) : g_green);
	}
#ifdef GROUND
	paint_.rgb = quieter(paint_.rgb);
#endif
	bool leafy = UV2.x > 0.0 && bend == 0.0 || made >= 21 && made <= 26;  // Grass to clumps of leaves in stuffs.json.
#ifdef CLEAR
	leafy = true;  // Trees, whose crowns are round under the leaves.
#endif
	if (leafy && dot(world_pos.xz, world_pos.xz) < 148.0 * 148.0) paint_.rgb = one_green(paint_.rgb);
	lamp_ = vec4(0.0);
	if (g_night > 0.0) {
		for (int i = 0; i < 8; i++) {
			if (lamps[i].w <= 0.0) break;
			vec3 to = lamps[i].xyz - world_pos;
			float d2 = dot(to, to);
			if (d2 > 60.0) continue;
			to *= inversesqrt(d2);
			float near = lamps[i].w * exp(-d2 * 0.10);
			float facing = dot(world_normal, to);
			lamp_ += near * vec4(to, 0.35 + 0.65 * abs(facing) * step(-0.12, facing));
		}
	}
#ifdef MELT
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * (1.0 - nearer * front), 1.0);
#endif
}

float whale(vec2 p) {
	vec2 q = p - g_whale.xy;
	float a = g_whale.z;
	q = vec2(cos(a) * q.x - sin(a) * q.y, sin(a) * q.x + cos(a) * q.y);
	float body = length(q / vec2(4.6, 15.0)) - 1.0;
	float fin = length(vec2(abs(q.x) - 7.5, q.y - 5.0 + abs(q.x) * 0.55) / vec2(6.0, 1.7)) - 1.0;
	float tail = length(vec2(abs(q.x) - 3.0, q.y + 17.0 + abs(q.x) * 0.35) / vec2(4.0, 1.5)) - 1.0;
	return smoothstep(0.35, -0.15, min(body, min(fin, tail))) * g_whale.w;
}

void fragment() {
#ifdef MELT
	// Each dot of the picture changes once and stays, so that nothing shimmers.
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < melt) discard;
#endif
	base = paint_.rgb;
#ifdef SKIN
	base = texture(skin, UV).rgb;
#endif
#ifdef GROUND
	vec4 dab = texture(brush, (world_pos.xz + world_pos.y * vec2(0.17, 0.25)) * 0.14);  // With as much of the height as on the hill it would smear on a slope that faces away.
	// It starts in patches round the damp middle and spreads up the slopes, thin and broken along its edge as grass is.
	vec2 g = world_pos.xz - turf_at.xy;
	if (turf > 0.0 && dot(g, g) < 200.0) {
		float uneven = sin(g.x * 1.7 + 0.9 * sin(g.y * 1.1)) * sin(g.y * 1.9 + 0.8 * sin(g.x * 0.9)) * 0.30 + sin(g.x * 4.3 + g.y * 3.1) * sin(g.y * 4.9 - g.x * 2.3) * 0.12;
		float way = smoothstep(0.55, 1.5, abs(g.x + 1.0 - 0.8 * sin(g.y * 0.55)) + step(g.y, 0.5) * 3.0);  // The way in stays sand.
		float reach = 1.0 - length(g / vec2(1.15, 1.0)) / turf_at.z + uneven;
		float cover = (reach + turf * 0.46 - 1.18) * way + (way - 1.0) * 0.4;
		cover -= 1.2 * max(max(smoothstep(5.4, 7.6, abs(g.x + 1.0) + uneven * 1.8), smoothstep(7.4, 9.3, -g.y + uneven * 1.8)), smoothstep(5.6, 8.0, g.y + uneven * 1.8));  // Never up to the edge, where the hill and the beach go on in sand.
		cover += (dab.b - 0.5) * 0.55 + (dab.a - 0.5) * 0.35;
		float grass = 0.45 * smoothstep(-0.13, -0.05, cover) + 0.55 * smoothstep(0.02, 0.10, cover);
		vec3 green = mix(turf_low, turf_high, clamp(0.45 + uneven * 0.8 + (dab.a - 0.5) * 0.9 + smoothstep(0.25, 0.05, cover) * 0.35 - turf * 0.07, 0.0, 1.0));
		base = mix(base, green * 0.86, grass * smoothstep(0.25, 0.6, world_normal.y) * 0.9);
	}
	vec2 in_ = min(here - hill.xy, hill.zw - here);
	float hilly = smoothstep(2.6, 0.5, min(in_.x, in_.y) + (dab.a - 0.5) * 2.2 + (dab.r - 0.5) * 1.2) * smoothstep(0.02, 0.25, world_pos.y);
	if (hilly > 0.0) {
		// Read from as far outside the edge as this is inside: the picture itself goes dark where the hill is cut away.
		vec2 out_ = smoothstep(vec2(2.6), vec2(1.2), in_) * in_ * 2.0 * mix(vec2(-1.0), vec2(1.0), step(hill.zw - here, here - hill.xy));
		vec2 at_hill = world_pos.xz + (MODEL_MATRIX * vec4(out_.x, 0.0, out_.y, 0.0)).xz * step(vec2(0.0), in_).x * step(vec2(0.0), in_).y;
		vec3 there = texture(hill_picture, (at_hill + (dab.rg - 0.502) * 0.7) / half_size * 0.5 + 0.5).rgb;
		there = lin(there);
		there = quieter(max(mix(vec3(dot(there, vec3(0.3, 0.59, 0.11))), there, 1.22), vec3(0.0)) * 0.80);
		base = mix(base, in_season(there, g_green), hilly);
	}
	float fine = smoothstep(0.40, 0.46, dab.b) * 0.5 + smoothstep(0.56, 0.62, dab.b) * 0.5;
	float close = exp(-away / 40.0);
	base *= 1.0 + (fine - 0.5) * (0.14 + 0.17 * close) * mix(0.6, 1.0, hilly);  // Every ground is painted with one brush.
	bump = (dab.rg - 0.502) * (0.15 + 0.45 * close) * mix(0.5, 1.0, hilly);
#endif
	if (ghost > 0.5) base = mix(base, vec3(0.80, 0.76, 0.56), 0.45);
	if (ghost < -0.5) base = mix(base, vec3(0.70, 0.05, 0.03), 0.6);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
}

vec3 around(vec3 r, float day, vec3 key_, float window) {  // What the glaze reflects: sky above, sea below, one broad window of light.
	vec3 o = mix(sea_ * 0.6 + vec3(0.02, 0.01, 0.008) * day, mix(sky_lo, sky_hi, smoothstep(0.0, 0.7, r.y)), smoothstep(-0.14, 0.08, r.y));
	vec3 u = normalize(vec3(g_sun.z, 0.25, -g_sun.x));
	vec2 q = vec2(dot(r, u), r.y);
	return o + vec3(3.4, 3.3, 3.1) * window * key_ * smoothstep(0.36, 0.24, abs(q.x - 0.55)) * smoothstep(0.30, 0.18, abs(q.y - 0.58));
}

void light() {
	mat3 turn = mat3(INV_VIEW_MATRIX);
	vec3 v = turn * VIEW;
	vec3 sun = turn * LIGHT;
	vec3 n = normalize(world_normal);
	if (dot(n, v) < -0.12) n = -n;
	float leaf = step(0.0001, extra.x) * (1.0 - step(0.5, bend));
	float day = 1.0 - g_night;
	vec3 key_ = KEY;
	float fill = clamp(-extra.y - 2.0, 0.0, 1.0);  // Keeps faces readable in shade.
	float over = bend > 0.0 || g_whale.w <= 0.0 ? 1.0 : 1.0 - whale(world_pos.xz) * 0.85;
	vec4 how = stuff_how[made];
	vec4 ink = stuff_ink[made];
	vec3 al = base;
#ifdef PRINTED
	if (print_at.x > 0.0 && print_at.x < 1.0 && print_at.y > 0.0 && print_at.y < 1.0) {
		vec2 px = vec2(0.006, 0.0);
		vec4 here = texture(picture, print_at);
		float line = abs(texture(picture, print_at + px.xy).a - texture(picture, print_at - px.xy).a) + abs(texture(picture, print_at + px.yx).a - texture(picture, print_at - px.yx).a);
		float wash = here.a * (0.22 + 0.78 * smoothstep(0.85, 0.15, dot(here.rgb, vec3(0.30, 0.59, 0.11))));
		al = mix(al, print_ink, clamp(wash + line * 0.5, 0.0, 0.92));
	}
#endif
	float coat = how.z * (1.0 - 0.5 * leaf) * (1.0 - fill * 0.8);
	if (extra.y < -1.5 && extra.y > -2.0) coat = min(coat, 0.12);  // Lawns and sand are left matt.
	float wet = g_wet * smoothstep(0.35, 0.85, n.y) * (1.0 - fill);
	coat = mix(coat, max(coat, 0.22), wet);  // More than this turns grass white with sky.
	al *= 1.0 - 0.24 * wet;
	float shadow = ATTENUATION;
	shadow = mix(shadow, 1.0, smoothstep(5.8, 7.9, abs(across)));  // No shadow falls on the hill next to a landing, so none may end at its edge.
	vec2 at = UV;
#ifdef GROUND
	n = normalize(n - vec3(bump.x, bump.x * 0.55 + bump.y * 0.83, bump.y));
#else
	vec4 h = texture(stuffs, vec3(at, how.w));
	// The slope is in the picture's own directions. How those lie on the thing is worked out from how both change
	// from one pixel to the next.
	vec3 px = dFdx(world_pos), py = dFdy(world_pos);
	vec2 ux = dFdx(at), uy = dFdy(at);
	vec3 a = cross(py, n), b = cross(n, px);
	vec3 t1 = a * ux.x + b * uy.x, t2 = a * ux.y + b * uy.y;
	vec2 slope = (h.rg - 0.502) * 3.1 * how.x * (1.0 - fill);
	n = normalize(n - (t1 * slope.x + t2 * slope.y) * inversesqrt(max(max(dot(t1, t1), dot(t2, t2)), 1e-12)));
	// Below 0 the glaze is thin and the warm clay shows through, above 0 it is deep: darker and richer.
	float glaze = clamp(((0.5 - h.b) * 2.0 * how.y + paint_.a * min(how.y * 2.5, 1.0)) * 1.25 * (1.0 - fill), -1.0, 1.0);
	al = mix(al, glaze > 0.0 ? al * (al * 0.6 + 0.4) : al * 1.35 + vec3(0.050, 0.040, 0.028), abs(glaze));
	al = mix(al, ink.rgb, h.a * ink.a * (1.0 - fill));
#endif
#ifdef LAND
	vec2 leaves = texture(tree_shade, (world_pos.xz + slant * 6.0 + (h.b - 0.5) * 1.6) / shade_half * 0.5 + 0.5).rg;
	float trunk = texture(tree_shade, world_pos.xz / shade_half * 0.5 + 0.5).g;
	shadow = 1.0 - max(smoothstep(0.25, 0.6, leaves.r) * 0.75, trunk * 0.8);
#endif
	shadow *= over;
	float nl = dot(n, sun), nv = max(dot(n, v), 0.0);
	float dif = mix(max(nl, 0.0), clamp(nl * 0.65 + 0.35, 0.0, 1.0), max(leaf, fill));
	dif = mix(dif, max(dif, nl * 0.86 + 0.14) * 1.06, 0.5);  // It wraps a little way round.
	vec3 col = al * (soft.rgb + key_ * (dif * max(shadow, fill * 0.6) + kind_light * nv));
	col += al * al * vec3(1.7, 1.6, 0.5) * key_ * max(-nl, 0.0) * shadow * 0.8 * leaf;
	float q = max(dot(n, normalize(sun + v)), 0.0);
	if (coat > 0.15) {
		float k = 1.0 - nv;
		vec2 much = shining(coat);
		col = mix(col, around(reflect(-v, n), day, key_, much.x), (0.05 + 0.75 * k * k * k * k * k) * coat * mix(0.35, 1.0, soft.a));
		col += key_ * (pow(q, 900.0) * 9.0 + pow(q, 90.0) * 0.35) * coat * shadow * much.y;
	}
	if (coat < 0.6) {
		float wide = q * q;
		wide *= wide;
		wide *= wide;
		float rim = 1.0 - nv;
		col += al * soft.rgb * rim * rim * 0.45 + mix(al, vec3(dot(al, vec3(0.33))), 0.3) * key_ * wide * 0.17 * shadow;
	}
	if (lamp_.w > 0.002) {
		float near = length(lamp_.xyz);
		float shine = pow(max(dot(n, normalize(lamp_.xyz / max(near, 1e-4) + v)), 0.0), 120.0);
		col += (al * lamp_.w + coat * 0.8 * near * shine) * vec3(1.0, 0.50, 0.18) * 1.7 * g_night;
	}
	float dark = smoothstep(0.1, 0.7, g_night);
	if (extra.y > 1.0) col = mix(col, al * vec3(3.4, 2.7, 2.1), (extra.y - 1.0) * dark);  // Lit from behind: the light has the colour of the paper it comes through.
	else if (extra.y > 0.0) col = mix(col, vec3(1.6, 0.85, 0.24), extra.y * dark);
	if (extra.y < 0.0 && extra.y > -1.5) col = mix(col, vec3(0.16, 0.75, 1.0), -extra.y * dark);
	if (world_pos.y < wet_below) col = mix(col, sea_, clamp((wet_below - world_pos.y) * 0.55, 0.0, 0.85));
	col = tone(col);
	col = mix(col, vec3(1.0, 0.97, 0.88), flash * 0.6);
	col = mix(col, g_horizon, (1.0 - exp(-max(length(world_pos - INV_VIEW_MATRIX[3].xyz) - g_fog.x, 0.0) * g_fog.y)) * 0.92);
	DIFFUSE_LIGHT = lin(clamp(col, 0.0, 1.0));  // The renderer encodes lit colours for the screen itself.
}
