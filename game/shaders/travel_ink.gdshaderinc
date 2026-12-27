uniform float rush : hint_range(0.0, 1.0) = 0.0;
uniform float accent : hint_range(0.0, 1.0) = 0.0;
uniform float calm : hint_range(0.0, 1.0) = 0.0;
uniform float wind_phase = 0.0;


float random_lane(float id) {
	float p = fract(id * .1031);
	p *= p + 33.33;
	return fract(p * (p + p));
}

// Stagger the head, length and taper of the wisps. A whole number of
// periods per lane lets wind_phase wrap without popping or drifting.
float slipstream(vec2 p, float strength) {
	float r = length(p);
	if (r >= 1.52) return 0.;
	float lane = (atan(p.y, p.x) / TAU + .5) * 116.;
	float seed = random_lane(floor(lane) + 7.);
	float seed2 = random_lane(floor(lane) + 135.);
	float head = fract(wind_phase * (2. + floor(seed * 3.)) + seed2);
	float distance_back = (head * 1.28 + .24 - r) / (.14 + seed * .43);
	if (distance_back <= 0. || distance_back >= 1. || strength <= seed * .49) return 0.;
	float tape = smoothstep(0., .19, distance_back) * (1. - smoothstep(.24, 1., distance_back));
	float lateral = abs(fract(lane) - (.18 + .64 * seed));
	float width = (.022 + .054 * seed2) * tape;
	float core = 1. - smoothstep(0., width + .035, lateral);
	float mist = 1. - smoothstep(0., width * 3. + .06, lateral);
	return tape * (.74 * core + .26 * mist) * (.4 + .6 * seed2) * smoothstep(.0,.36,strength - seed * .49);
}

vec4 travel_ink(vec2 uv, vec2 pixel_size, float alpha) {
	vec2 p = uv - vec2(.5);
	float radius = length(p * vec2(1.03, .89));
	// All three masks are exactly zero inside their shared inner radius.
	if (radius <= .275 || (rush <= .01 && accent == 0. && radius <= .33)) {
		return vec4(0.);
	} else {
		float vignette = smoothstep(.33, .69, radius) * mix(.29, .16, calm);
		float lines = 0.;
		if (rush > .01 && radius > .275) {
			vec2 aspect = vec2(pixel_size.y / pixel_size.x, 1.);
			lines = slipstream((uv - travel_focus) * aspect, rush);
			lines *= smoothstep(.275, .55, radius) * rush * .63;
		}
		vec3 ink = mix(vec3(.061, .038, .14), vec3(.26, .16, .22), calm);
		float flash = accent * smoothstep(.29, .65, radius) * .13;
		vec3 air = mix(vec3(.72, .91, 1.), vec3(1., .87, .66), accent);
		float opacity = vignette + flash + lines;
		return vec4((ink * vignette + air * (lines + flash)) / max(.001, opacity), opacity * alpha);
	}
}
