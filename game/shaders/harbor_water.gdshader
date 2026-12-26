shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 offshore : source_color = vec3(0.07, 0.19, 0.34);
uniform vec3 inshore : source_color = vec3(0.10, 0.37, 0.44);
uniform vec3 foam : source_color = vec3(0.42, 0.79, 0.82);
uniform vec2 city_origin = vec2(198.0, 271.2);
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float ripple_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 phase = fract(p);
	phase = phase * phase * (3.0 - 2.0 * phase);
	vec4 dots = vec4(dot(cell, vec2(31.17, 83.79))) + vec4(0.0, 31.17, 83.79, 114.96);
	vec4 samples = fract(sin(dots) * 4173.219);
	return mix(mix(samples.x, samples.y, phase.x), mix(samples.z, samples.w, phase.x), phase.y);
}

void fragment() {
	vec2 q = world_point.xz;
	vec2 source = vec2(dot(q, vec2(.508, .862)), dot(q, vec2(.862, -.508))) - city_origin;
	float edge = max(abs(source.x), abs(source.y));
	float swell = ripple_noise(q * .022);
	float shore = (1.0 - smoothstep(904.0, 937.0, edge + swell * 9.0))
			* smoothstep(895.0, 906.0, edge + swell * 4.0);
	float wake = sin(q.x * .039 + q.y * .21 + TIME * 1.20 + swell * 5.0);
	float chop = sin(q.x * .093 - q.y * .36 - TIME * 1.74 + swell * 3.5);
	float crest = wake * .69 + chop * .31;
	float brush = ripple_noise(q * vec2(.045, .119));
	float strokes = smoothstep(.68, .96, crest) * smoothstep(.35, .80, brush);
	float distance_fade = 1.0 - smoothstep(230.0, 970.0, length(VERTEX));
	vec3 bay = mix(offshore, inshore, .24 + crest * .075 + swell * .28 + shore * .22);
	ALBEDO = mix(bay, foam, (strokes * .13 + strokes * shore * .65) * distance_fade);
	ROUGHNESS = .29;
	SPECULAR = .49;
	METALLIC = .10;
	NORMAL_MAP = vec3(.5 + wake * .042, .5 + chop * .032, 1.0);
}
