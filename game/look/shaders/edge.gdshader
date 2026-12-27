shader_type spatial;
// A thin, faint, warm edge round what can be picked up. The same shape again, a little larger, seen from inside, so only
// what stands out past the thing itself shows. As wide on the screen near by as far off, and gone in the distance.
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;

global uniform float g_night;
global uniform float g_wind;
global uniform vec4 g_feet;
uniform vec3 colour : source_color = vec3(1.0, 0.95, 0.80);
uniform float strength = 0.30;
uniform float wide = 1.3;  // In points of the screen, of which a phone is about 390 across.
uniform vec2 fades = vec2(17.0, 24.0);  // How far from the eye it starts to go, and where it is gone.
varying float shown;

void vertex() {
	if (UV2.x > 0.0) {  // As in paint.gdshader, or grass would sway out of its edge.
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wind = vec3(sin(TIME * 1.3 + w.x * 0.9 + w.z * 1.1) + 0.5 * sin(TIME * 2.9 + w.x * 2.3 + w.z),
				0.25 * sin(TIME * 2.1 + w.z * 2.0), cos(TIME * 1.1 + w.z * 0.8 + w.x));
		mat3 own = mat3(MODEL_MATRIX);
		vec3 undo = 1.0 / max(vec3(dot(own[0], own[0]), dot(own[1], own[1]), dot(own[2], own[2])), vec3(0.0001));
		VERTEX += UV2.x * g_wind * wind * own * undo;
		if (g_feet.w > 0.0) {  // Leaves lean out of the way of whoever walks among them. The foot of a plant stays where it is.
			vec2 off = w.xz - g_feet.xz;
			float high = w.y - g_feet.y;
			float gap = length(off);
			float lean = g_feet.w * max(0.52 - gap, 0.0) * smoothstep(0.0, 0.35, high) * smoothstep(1.9, 1.3, high);
			VERTEX += vec3(off.x, -0.35 * gap, off.y) / max(gap, 0.05) * lean * own * undo;
		}
	}
	vec4 eye = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float away = -eye.z;
	shown = 1.0 - smoothstep(fades.x, fades.y, away);
	float point = 2.0 * away / (PROJECTION_MATRIX[0][0] * 390.0);
	VERTEX += normalize(NORMAL + vec3(0.0001)) * point * wide * step(0.001, shown);
}

void fragment() {
	ALBEDO = colour * mix(1.0, 0.6, g_night);
	ALPHA = strength * shown;
}
