shader_type spatial;
render_mode specular_schlick_ggx;
varying vec4 coating;
varying float stripe;
varying float distance_along;
void vertex() {
	coating = INSTANCE_CUSTOM;
	distance_along = dot((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,vec3(.82,.16,.63));
	stripe = NORMAL.z;
}
void fragment() {
	float type = coating.a;
	vec3 base = coating.rgb;
	float crown = smoothstep(.36,.82,stripe);
	if (type > .9) {
		// Worn silver running surface over a colored enamel rib.
		ALBEDO = mix(base*(.26+.74*smoothstep(-.78,-.16,stripe)),vec3(.59,.69,.77),crown);
		METALLIC = .54;
		ROUGHNESS = .24;
		EMISSION = base * .14 + vec3(.12,.15,.18)*crown;
	} else if (type > .6) {
		float sweep = smoothstep(.78,1.,cos(distance_along*.54-TIME*3.8));
		EMISSION = base * (type > .82 ? 1.25+2.3*sweep : 1.7);
		ALBEDO = base;
		ROUGHNESS = .32;
	} else {
		ALBEDO = base;
		METALLIC = type;
		ROUGHNESS = .62 - .47*type;
	}
}
