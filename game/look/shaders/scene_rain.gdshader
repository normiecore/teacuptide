shader_type spatial;
// Rain in a place made for a scene (world/scene_sets_late.gd): strokes that fall through a box of air, again and again.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float fast = 7.0;  // Metres a second.
uniform float high = 7.0;  // Of the box.
uniform float much = 0.55;
global uniform vec3 g_light;

void vertex() {
	VERTEX.y = mod(VERTEX.y - TIME * fast * UV2.x, high) + UV.x;
	VERTEX.x -= VERTEX.y * 0.10;
}

void fragment() {
	ALBEDO = mix(g_light, vec3(1.0), 0.6);
	ALPHA = much * COLOR.a * smoothstep(-1.6, -2.4, VERTEX.z);  // Not right in front of the view.
}
