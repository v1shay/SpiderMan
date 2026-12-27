shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/web_strand_pose.gdshaderinc"

uniform sampler2D wraps : filter_linear_mipmap, repeat_enable;

varying float profile_plane;

void vertex() {
	int knot = int(UV2.x);
	profile_plane = UV2.y;
	float meters = knots[knot].w;
	float taper = .78 + .22 * smoothstep(0.0, .97, min(meters, knots[24].w - meters));
	vec3 lateral = profile_plane < .5 ? cross_x[knot] : cross_z[knot];
	VERTEX = knots[knot].xyz + lateral * (VERTEX.x * taper);
	UV.x = meters / 8.8;
}

void fragment() {
	if (black_silk) {
		float t = UV.x * 26. + profile_plane * 1.57;
		float y = UV.y * 2. - 1.;
		float spread = .49 + .15 * sin(t * .37);
		float a = abs(y - spread * sin(t));
		float b = abs(y - .53 * sin(t * 1.31 + 2.1));
		float c = abs(y - .42 * sin(t * .69 + 4.2));
		float d = min(a, min(b + .045, c + .075));
		float width = .175;
		if (d >= width) {
			discard;
		}
		float glint = pow(max(0., 1. - abs(d - width * .56) * 23.), 3.);
		ALBEDO = carnage ? vec3(.12,.004,.005) + vec3(.67,.035,.016)*glint : vec3(.009,.007,.018) + vec3(.18,.24,.35) * glint;
	} else {
		vec2 masks = texture(wraps, UV).rg;
		float fiber = mix(masks.r, masks.g, profile_plane);
		if (fiber < .25) {
			discard;
		}
		ALBEDO = mix(vec3(.30, .39, .53), vec3(.74, .81, .91), smoothstep(.25, .93, fiber));
	}
}
