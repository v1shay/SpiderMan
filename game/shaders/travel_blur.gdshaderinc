// Single-frame shutter along the projected direction of travel. No motion
// history, so a turn, respawn or cut cannot leave a ghost of the last shot.
uniform vec2 travel_focus = vec2(.5);
uniform float travel_blur = 0.;
uniform int travel_samples = 10;

float shutter(vec2 uv) {
	vec2 edge = (uv - .5) * vec2(2.04, 1.86);
	// Open from the corners inwards. Protect the central aiming area even
	// at full extension, independently of where the vanishing point moves.
	return travel_blur * smoothstep(.14, .93, dot(edge, edge));
}

vec3 travel_sample(sampler2D scene, vec3 source, vec2 uv, float amount, vec2 size) {
	if (amount < .018) return source;
	// Stratify the taps with a fixed subpixel phase instead of drawing
	// repeated copies of each window frame or flickering between frames.
	float phase = fract(52.982 * fract(dot(floor(uv * size), vec2(.06711056, .00583715))));
	vec2 trail = (travel_focus - uv) * (.128 * amount);
	int taps = min(travel_samples, 3 + int(10. * amount));
	vec3 sum = vec3(0.);
	for (int i = 0; i < 10; i++) {
		if (i >= taps) break;
		float t = (float(i) + phase) / float(taps);
		sum += textureLod(scene, uv + trail * t, 0.).rgb;
	}
	return mix(source, sum / float(taps), .96 * smoothstep(.0, .47, amount));
}
