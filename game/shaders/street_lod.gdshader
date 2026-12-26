shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;

uniform float sample_age = 0.0;

void vertex() {
	if (COLOR.a < 0.9) {
		float gait = sin(INSTANCE_CUSTOM.y + sample_age * 10.0);
		VERTEX.z += gait * (COLOR.a < 0.5 ? 0.16 : -0.16);
	}
	VERTEX.z -= INSTANCE_CUSTOM.x * sample_age;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
}
