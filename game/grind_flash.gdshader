shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 tint : source_color = vec3(1.,.65,.1);
uniform float intensity = 1.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy *= sqrt(intensity);
}
void fragment() {
	vec2 p = UV*2.-1.;
	float r = length(p);
	float ray = max(exp(-abs(p.x)*37.),exp(-abs(p.y)*24.));
	float spark = exp(-r*5.0)*1.3 + ray*pow(max(0.,1.-r),2.);
	ALBEDO = mix(tint,mix(tint,vec3(1.),.55),exp(-r*7.))*2.*intensity;
	ALPHA = min(1.,spark);
}
