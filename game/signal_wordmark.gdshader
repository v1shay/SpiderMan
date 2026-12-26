shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform float age = 0.;

void fragment() {
	vec4 print_color = texture(TEXTURE,UV);
	// A moving reflection travels over the enamel and catches the foil lip.
	float sweep = smoothstep(.38,1.45,age)*1.44-.22;
	float x = UV.x+.082*(UV.y-.5)-sweep;
	float highlight = .28*exp(-abs(x)*37.) + .62*exp(-abs(x+.038)*175.);
	float foil = smoothstep(.16,.75,print_color.g);
	vec3 ink = print_color.rgb + highlight * mix(vec3(.88,.4,.28),vec3(1.1,1.3,1.6),foil);
	float silhouette = texture(TEXTURE, UV-vec2(.002,.017)).a;
	float shadow = silhouette*.58*(1.-print_color.a);
	float fade = smoothstep(.02,.31,age)*(1.-smoothstep(2.18,2.65,age));
	COLOR = vec4(ink*print_color.a + vec3(.014,.025,.065)*shadow,print_color.a+shadow)*fade;
}
