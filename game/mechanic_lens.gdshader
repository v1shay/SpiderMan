shader_type spatial;
render_mode cull_disabled;
// Two vec4 uniforms share CPU traffic decisions between both LODs and all
// intersections. Per-instance route groups preserve the original draw count.
uniform int lens;
uniform vec3 tint : source_color;
uniform vec4 phases_a;
uniform vec4 phases_b;
varying flat float lit;
void vertex(){
	int group = int(round(INSTANCE_CUSTOM.r * 8.0));
	vec4 aspects = group < 4 ? phases_a : phases_b;
	lit = abs(aspects[group % 4] - float(lens)) < .5 ? 1.0 : 0.0;
}
void fragment(){
	ALBEDO = mix(vec3(.021,.023,.025),tint,lit);
	EMISSION = tint * (lit * 1.95);
	ROUGHNESS = .31;
}
