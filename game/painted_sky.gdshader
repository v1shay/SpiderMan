shader_type sky;

uniform sampler2D painted_sunset : source_color, filter_linear_mipmap, repeat_enable;

uniform vec4 horizon_color : source_color = vec4(0.80, 0.43, 0.32, 1.0);
uniform vec4 zenith_color : source_color = vec4(0.26, 0.23, 0.49, 1.0);
uniform vec4 sun_color : source_color = vec4(0.26, 0.13, 0.05, 1.0);
uniform float painting_strength = 0.66;
uniform float sun_strength = 1.0;
global uniform float city_sky_turn;
uniform float afterglow = 0.0;
uniform float sky_exposure = 1.0;

void sky() {
	vec3 ray = normalize(EYEDIR);
	float longitude = atan(ray.x, -ray.z) / 6.2831853 + 0.59 - city_sky_turn;
	float altitude = ray.y;
	vec3 painting = texture(painted_sunset, vec2(longitude, clamp(0.57 - altitude * 1.12, 0.035, 0.96))).rgb;
	vec3 backdrop = mix(horizon_color.rgb, zenith_color.rgb, smoothstep(-0.03, 0.68, altitude));
	float texture_mix = smoothstep(-0.17, 0.06, altitude) * (1.0 - smoothstep(0.30, 0.63, altitude));
	float sun = pow(max(dot(ray, normalize(vec3(-0.49, 0.11, -0.83))), 0.0), 14.0);
	// Soft-edged low sun and a thinner horizontal scattering band.
	float facing = max(0., dot(ray, normalize(vec3(-.49,.11,-.83))));
	float glow = smoothstep(.82,1.,facing);
	float core = smoothstep(.997,1.,facing) + 1.5 * smoothstep(.99977,.99982,facing);
	vec3 ember = vec3(1.,.54,.24) * (glow * glow * .25 + core * .49);
	ember += vec3(.17,.063,.025) * (1.-smoothstep(.0,.21,abs(ray.y-.045)));
	COLOR = afterglow * ember + (mix(backdrop, painting, texture_mix * painting_strength) + sun_color.rgb * sun * sun_strength) * sky_exposure;
}
