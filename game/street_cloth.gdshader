shader_type spatial;
render_mode cull_back;

uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : hint_normal, filter_linear_mipmap_anisotropic;
// UV2.x runs from one lapel around the back to the other. UV2.y is
// distance down the garment, with the top row pinned to the animated skin.
uniform vec3 offsets[45];
uniform float response = 1.0;

void vertex() {
	vec2 grid = clamp(UV2, vec2(0.0), vec2(1.0)) * vec2(8.0,4.0);
	ivec2 cell = min(ivec2(grid), ivec2(7,3));
	vec2 t = grid - vec2(cell);
	int i = cell.x + 9 * cell.y;
	vec3 top = mix(offsets[i], offsets[i+1], t.x);
	vec3 bottom = mix(offsets[i+9], offsets[i+10], t.x);
	VERTEX += response * mix(top,bottom,t.y);
}

void fragment() {
	// Keep the woven detail while following the moving panel's geometric normal.
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	vec3 n = NORMAL;
	if (dot(face,n) < 0.0) { face = -face; }
	NORMAL = normalize(mix(n,face,0.56));
	ALBEDO = texture(fabric,UV).rgb;
	ROUGHNESS = 0.64;
	NORMAL_MAP = texture(weave,UV).rgb;
	NORMAL_MAP_DEPTH = 0.65;
}
