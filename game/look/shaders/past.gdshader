shader_type canvas_item;
// The past, over a whole scene that moves: its own colours, a little faded, on paper that is left white round the edges, so that it
// is plain who is who and that it was long ago. Like china.gdshader, which paints one still picture, but made to hold still while
// things move in it: the brush never shifts what is seen.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float much = 1.0;
uniform float lift = 1.0;  // Above 1, what is dark is painted thinner, for a place that is nearly all dark.
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;

float dark(vec2 at) {
	return 1.0 - dot(textureLod(screen, at, 0.0).rgb, vec3(0.30, 0.59, 0.11));
}

void fragment() {
	vec2 wide = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec4 rough = texture(brush, SCREEN_UV * wide * 1.7);
	vec2 px = vec2(0.0011) / wide;
	float a = dark(SCREEN_UV + px), b = dark(SCREEN_UV - px), c = dark(SCREEN_UV + vec2(px.x, -px.y)), d = dark(SCREEN_UV + vec2(-px.x, px.y));
	float line = smoothstep(0.07, 0.30, abs(a - b) + abs(c - d));
	vec3 white = vec3(0.965, 0.955, 0.925) - 0.030 * rough.a;
	vec3 own = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float light = dot(own, vec3(0.30, 0.59, 0.11));
	vec3 soft = own * (1.0 - pow(1.0 - min(light, 1.0), lift)) / max(light, 0.004);
	soft = mix(vec3(dot(soft, vec3(0.30, 0.59, 0.11))), soft, 0.78) * vec3(1.04, 1.0, 0.93);
	soft = mix(mix(soft, white, 0.10), vec3(0.20, 0.22, 0.36), line * 0.35);
	vec2 off = abs(SCREEN_UV - 0.5) * 2.0;
	soft = mix(soft, white, smoothstep(0.72, 1.02, max(off.x, off.y) + 0.10 * (rough.b - 0.5)));
	COLOR = vec4(mix(own, soft, much), 1.0);
}
