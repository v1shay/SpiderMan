shader_type spatial;
render_mode shadows_disabled, specular_disabled;

#include "res://shaders/web_strand_pose.gdshaderinc"

uniform vec4 silk_color : source_color;
uniform vec4 glint : source_color;
uniform sampler2D fibers : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	int knot = int(UV2.x);
	vec3 across = cross_x[knot];
	vec3 around = cross_z[knot];
	VERTEX = knots[knot].xyz + (across * VERTEX.x + around * VERTEX.z) * (black_silk ? 2.05 : 1.0);
	NORMAL = across * NORMAL.x + around * NORMAL.z;
	TANGENT = across * TANGENT.x + around * TANGENT.z;
	BINORMAL = normalize(cross(TANGENT, NORMAL));
	UV.y = knots[knot].w * 8.38;
}

void fragment() {
	ALBEDO = silk_color.rgb;
	NORMAL_MAP = texture(fibers, UV).rgb;
	NORMAL_MAP_DEPTH = 1.12;
	ROUGHNESS = .48;
	EMISSION = glint.rgb * .12;
	if (black_silk) {
		float twist = UV.x * 9.92 + UV.y * .93 + sin(UV.y * .42);
		float ridge = sin(twist);
		float sheen = pow(max(0., ridge), 8.) * .28 + pow(1. - abs(dot(NORMAL, VIEW)), 3.);
		ALBEDO = carnage ? vec3(.24,.009,.006) + vec3(.58,.06,.034)*sheen : vec3(.011,.009,.024) + vec3(.12,.16,.23) * sheen;
		EMISSION = (carnage ? vec3(.34,.018,.009) : vec3(.07,.11,.19)) * sheen;
	}
}
