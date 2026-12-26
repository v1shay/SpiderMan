shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
global uniform vec4 city_mirror_plane;
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sunlight;
uniform float night;
uniform vec3 sky_tint;
varying float side;
varying float exposure;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	side = dot(p, city_mirror_plane.xyz) - city_mirror_plane.w;
	exposure = smoothstep(-.35,.78,dot(MODEL_NORMAL_MATRIX * NORMAL, sunlight));
}
void fragment() {
	// Clip the back of the reflecting building in the virtual camera.
	if (side < .12) discard;
	ALBEDO = texture(paint, UV).rgb * mix(sky_tint,vec3(1.,.91,.8),exposure) * (1.-.57*night);
}
