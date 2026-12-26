shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform float age;
uniform float center_y;
varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX,1.)).y - center_y;
}

void fragment() {
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float jitter = fract(sin(floor(height*47.) * 98.21 + floor(age*32.) * 34.)*324.27);
	float dist = (age*2.85-1.4) + height + (jitter-.5)*.045;
	float trail = 1.-smoothstep(-.08,.25,dist);
	float scan = .5+.5*cos(height*385.+age*47.);
	float band = exp(-abs(dist)*14.);
	float wire = exp(-abs(dist)*85.);
	vec3 cyan = vec3(.035,.74,1.);
	ALBEDO = cyan*(.08+scan*.29+rim*.95)*trail*(.64+.36*jitter)
		+ cyan*band + vec3(.77,1.,1.)*wire;
	ALPHA = (1.-smoothstep(.76,1.,age));
}
