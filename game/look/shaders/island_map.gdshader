shader_type canvas_item;
// The picture of the island on the map, seen only where the player has been. The rest is left clear, so that the tray it lies
// on shows, one even dark with nothing in it to say how much there is still to find. `lit` holds a line for each place, from
// one end to the other in points of this picture, and `reach` how far the light goes on either side of it.
uniform vec4 lit[32];
uniform float reach[32];
uniform int many = 0;
uniform vec2 points;  // How large the picture is drawn.

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, p - i);
	return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0)), f.x), f.y);
}

varying vec2 where_at;

void vertex() {
	where_at = VERTEX;
}

void fragment() {
	vec2 p = where_at + 9.0 * (vec2(cloud(where_at / 19.0), cloud(where_at / 19.0 + 40.0)) - 0.5) + 4.0 * (cloud(where_at / 7.0) - 0.5);
	float shown = 0.0;
	for (int i = 0; i < many; i++) {
		vec2 a = lit[i].xy;
		vec2 along = lit[i].zw - a;
		float gap = length(p - a - along * clamp(dot(p - a, along) / max(dot(along, along), 0.01), 0.0, 1.0));
		shown = max(shown, smoothstep(reach[i] + 7.0, reach[i] - 7.0, gap) * step(0.5, reach[i]));
	}
	vec2 rim = min(where_at, points - where_at);  // Nor does the picture end in a straight edge.
	COLOR.a *= shown * smoothstep(0.0, 14.0, min(rim.x, rim.y));
}
