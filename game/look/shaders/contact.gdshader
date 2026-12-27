shader_type spatial;
// The soft dark patch where a thing meets the ground. Vertex alpha is how dark it is. Plain see-through paint, not a
// multiplying one, because the iPhone renderer stores light at half strength and multiplying then shows square edges.
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

void fragment() {
	float d = length(pow(abs(UV - 0.5) * 2.0, vec2(1.6)));
	vec3 c = vec3(0.006, 0.018, 0.012);
	ALBEDO = OUTPUT_IS_SRGB ? pow(c, vec3(1.0 / 2.2)) : c;
	ALPHA = (1.0 - smoothstep(0.25, 1.0, d)) * COLOR.a * (OUTPUT_IS_SRGB ? 0.86 : 1.0);
}
