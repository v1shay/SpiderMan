shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 spill_color : source_color = vec4(1.0, 0.3, 0.2, 1.0);
uniform float power = 0.0;
varying vec3 world_point;

float random_cell(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 from_center = abs(UV * 2.0 - 1.0);
	float spread = (1.0 - smoothstep(.02, .96, from_center.x)) *
			(1.0 - smoothstep(.12, 1.0, from_center.y));
	vec2 cell = floor(world_point.xz * vec2(13.0, 6.0));
	float scuff = random_cell(cell);
	float glint = smoothstep(.53, .87, scuff);
	float tear = .36 + .64 * random_cell(floor(vec2(cell.x * .21, cell.y)));
	ALBEDO = spill_color.rgb;
	ALPHA = power * spread * tear * (.13 + glint * .87);
}
