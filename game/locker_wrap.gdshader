shader_type canvas_item;
render_mode unshaded;
uniform float amount = 0.0;

void fragment() {
	// Three monochrome planes baked from the same animated stroke paths.
	vec2 at = vec2(UV.x, UV.y / 3.0);
	float arrival = texture(TEXTURE, at).r;
	float wet = texture(TEXTURE, at + vec2(0.0, 1.0/3.0)).r;
	float alpha = texture(TEXTURE, at + vec2(0.0, 2.0/3.0)).r;
	float age = amount - clamp(arrival, .04, .95);
	float coverage = smoothstep(-.035,.035,age);
	float ridge = .14 * exp(-abs(age-.025)*45.) * (1.-smoothstep(.9,1.,amount));
	vec3 ink = vec3(.62,.74,1.) * (wet+ridge);
	COLOR = vec4(ink, alpha*coverage);
}
