// Glazed pottery, shared by things, sea and sky.
vec3 lin(vec3 c){ return c*(c*(c*0.305306011+0.682171111)+0.012522878); }  // Screen colour to light, near enough and cheap.
// Minimal AgX by Benjamin Wrensch (Missing Deadlines), MIT, changed here. Its notice is in licences/shaders.txt.
vec3 tone(vec3 c){
	const mat3 A=mat3(vec3(0.842479,0.0423282,0.0423757),vec3(0.0784336,0.8784686,0.0784336),vec3(0.0792237,0.0791661,0.879143));
	const mat3 B=mat3(vec3(1.196879,-0.0528969,-0.0529716),vec3(-0.0980209,1.1519031,-0.0980435),vec3(-0.0990297,-0.0989612,1.1510737));
	c=clamp((log2(max(A*c,vec3(1e-6)))+12.47393)/16.5,0.0,1.0); vec3 x=c*c,y=x*x;
	c=15.5*y*x-40.14*y*c+31.96*y-6.868*x*c+0.4298*x+0.1191*c-0.00232;
	c=pow(max(c,vec3(0.0)),vec3(1.42)); float l=dot(c,vec3(0.2126,0.7152,0.0722)); return clamp(B*mix(vec3(l),c,1.42),0.0,1.0); }

// Light from all round. `up` is 1 for what faces the sky, which lights it blue, and 0 for what faces the ground, which
// throws the light that falls on it back up (`floor_`). `open` is how much of either gets there. Half of it is an even light
// that hides nothing, so that no hollow goes black.
vec3 all_round(vec3 low, vec3 high, vec3 floor_, vec3 key, float up, float open, float day) {
	float blue = mix(0.35, 1.0, day);
	vec3 even = mix(low * vec3(0.44, 0.40, 0.38), high * 0.35 + vec3(0.18, 0.24, 0.34) * blue, up) * open + key * 0.06;
	vec3 from = mix(floor_ + low * 0.1, high * 0.42 + vec3(0.10, 0.16, 0.28) * blue, smoothstep(0.0, 1.0, up)) * open + key * 0.02;
	return 0.5 * (even * mix(2.3, 1.0, day) + from * mix(2.3, 0.80, day));
}

// How much of the broad window of light and of the sun shows in a glaze. Full on what is really glazed, wet or metal, and
// half on the rest, or wood and skin would look like plastic.
vec2 shining(float coat) {
	return 0.5 + 0.5 * vec2(smoothstep(0.35, 1.0, coat), smoothstep(0.3, 0.9, coat));
}

// What people walk on and the hills behind it are a little quieter than everything that lives there. Sand keeps its
// warmth: grey driftwood lying on it is told apart by nothing else.
vec3 quieter(vec3 c) {
	float warm = (c.r - c.g) / max(c.r, 0.001);
	float loud = 1.0 - smoothstep(0.0, 0.1, warm) + smoothstep(0.4, 0.65, warm);
	return mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), 0.1 * loud);
}

// The wild leaves of the whole island lean towards one green, so that a tree from one place could stand in the next.
vec3 one_green(vec3 c) {
	float fresh = smoothstep(1.2, 1.9, c.g / max(c.r, 0.001)) * smoothstep(1.05, 1.6, c.g / max(c.b, 0.001));
	return mix(c, dot(c, vec3(0.3, 0.59, 0.11)) * vec3(0.57, 1.35, 0.29), fresh * 0.65);
}

// Wild grass through the year. Only grass changes: sand, earth and rock stay as they are. At 0 nothing does.
vec3 in_season(vec3 c, float green) {
	float over = c.g / max(c.r, 0.001), blue = c.g / max(c.b, 0.001);
	float grass = max(smoothstep(0.86, 1.08, over) * smoothstep(1.2, 1.8, blue), smoothstep(0.48, 0.60, over) * smoothstep(3.2, 5.5, blue));  // Fresh, or dry already.
	float light = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 to = green > 0.0 ? light * vec3(0.62, 1.16, 0.40) : light * vec3(1.62, 1.02, 0.34);
	return mix(c, to, grass * abs(green) * 0.65);
}
