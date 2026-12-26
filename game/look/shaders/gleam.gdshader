shader_type spatial;
// A band of light that goes over something once: water running off it, or a mend that has taken. Drawn over what is there.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform float at = 2.0;  // Where the band is: 0 at one end of the thing, 1 at the other.
uniform vec3 way = vec3(0.0, -1.0, 0.0);  // Which way it goes, one over how long the thing is that way.
uniform vec3 from = vec3(0.0);
uniform vec3 tint = vec3(0.7, 0.9, 1.0);
uniform float broad = 0.22;
varying vec3 here;

void vertex() {
	here = VERTEX;
	VERTEX += NORMAL * 0.0012;
}

void fragment() {
	float along = dot(here - from, way) + 0.03 * sin(here.x * 40.0);
	float band = smoothstep(broad, 0.0, abs(along - at));
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = tint * band * band * (0.30 + 0.6 * edge);
}
