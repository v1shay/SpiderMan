shader_type canvas_item;
render_mode unshaded;
uniform sampler2D blocks : filter_nearest, repeat_disable;
uniform vec2 center;
uniform vec2 field_origin;
uniform vec2 ahead;
uniform vec2 skew;
uniform vec2 half_extent;

void fragment() {
	// Perspective skew is undone before the camera-relative world lookup.
	vec2 xy = (UV-.5)*vec2(248.,164.);
	xy = (xy-skew.yx*xy.yx)/(1.-skew.x*skew.y);
	vec2 p = xy/(2.*half_extent);
	vec2 metres = xy*1.45;
	vec2 world = center + vec2(-ahead.y,ahead.x)*metres.x - ahead*metres.y;
	vec2 uv = (world-field_origin+.5)/512.;
	float h = texture(blocks,uv).r;
	float shadow = texture(blocks,uv-vec2(1.4,1.7)/512.).r;
	h=step(1.,h)*(.56+.44*smoothstep(6.,155.,h)); shadow=step(1.,shadow)*(.56+.44*smoothstep(6.,155.,shadow));
 float ridge = max(h-shadow,0.);
	float grid = step(.974, max(fract(world.x/35.),fract(world.y/35.)));
	vec3 road = vec3(.04,.06,.15)+grid*vec3(.016,.029,.058);
	vec3 roof = mix(vec3(.37,.48,.79),vec3(.68,.75,1.),smoothstep(.54,1.,h));
	vec3 color = mix(road,roof,smoothstep(.15,.54,h))+ridge*vec3(.30,.33,.51);
	color *= (.98+.02*cos(UV.y*490.))*(1.09-.53*dot(p,p));
	float edge = max(abs(p.x),abs(p.y))*2.;
	COLOR = vec4(color, (1.-smoothstep(.986,1.,edge))*.93);
}
