shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

global uniform int web_quality_mode;
global uniform float city_detail_pressure;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 albedo : source_color = vec4(1.);
uniform vec2 uv_scale = vec2(1.);
uniform vec2 uv_offset;
uniform vec4 shadow_color : source_color;
uniform vec4 sun_color : source_color;
uniform vec3 sun_direction;
uniform int finish;

varying vec3 point;
varying vec3 plane;
void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	plane = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	UV = UV*uv_scale+uv_offset;
}

uniform bool snow_cover = false;
void fragment() {
	vec3 n = normalize(plane);
	vec3 sheet = albedo.rgb*texture(albedo_texture,UV).rgb;
	float sun = smoothstep(-.41,.65,dot(sun_direction,n));
	bool ink = web_quality_mode == 0 || web_quality_mode >= 4;
	vec3 base = sheet*mix(shadow_color.rgb,sun_color.rgb,.25+.75*sun);
	float distance_m = length(CAMERA_POSITION_WORLD-point);
	float fade = 1.-smoothstep(28.,100.,distance_m*(1.+city_detail_pressure));
	if (web_quality_mode != 2 && fade > .001) {
		bool top = abs(n.y)>.75;
		vec2 st = top ? point.xz : vec2(dot(point.xz,vec2(n.z,-n.x)),point.y);
		vec2 unit = finish == 1 ? vec2(.61,2.4) : vec2(1.32,4.48);
		if (finish == 2) unit = vec2(.55,.115);
		if (finish == 3) unit = vec2(.145,.54);
		vec2 tile = st/unit;
		vec2 footprint = max(fwidth(st),vec2(.001));
		vec2 seam = (.5-abs(fract(tile)-.5))*unit;
		vec2 line = 1.-smoothstep(vec2(.002),vec2(.017)+footprint,seam);
		float fold = 1.-smoothstep(.001,.008+footprint.x,abs(seam.x-.026));
		float rib = max(line.x,line.y);
		vec2 id = floor(tile);
		float variation = fract(52.982*fract(dot(id,vec2(.06711,.00584))));
		float contrast = 1.-smoothstep(.036,.18,max(footprint.x,footprint.y));
		if (finish == 2 && !top) {
			// Pressed ductwork with inset cooling louvres.
			rib = max(line.x,step(.025,seam.x)*line.y);
			fold += (1.-smoothstep(.0,.009+footprint.y,abs(seam.y-.021)))*.64;
		} else if (finish == 3 && !top) {
			// Steel hoops across the timber water tanks.
			rib = max(.54*line.x,line.y);
			fold = 1.-smoothstep(.0,.008+footprint.y,abs(seam.y-.018));
		}
		vec3 color = base*(.91+.16*variation);
		color *= 1.-rib*(ink ? .55 : .34);
		color += sun_color.rgb*fold*(ink ? .092 : .058);
		if (top && finish < 2) {
			// Cool, shallow pools in the low patches of worn roof felt.
			float wear = texture(albedo_texture,st*.078).r;
			float angle = 1.-abs(dot(normalize(CAMERA_POSITION_WORLD-point),n));
			color += vec3(.12,.21,.32)*angle*angle*(1.-smoothstep(.08,.32,wear));
		}
		base = mix(base,color,fade*contrast);
	}
	ALBEDO = base;
	if (snow_cover && n.y > .58) {
		float drift = .54+.12*sin(dot(point.xz,vec2(.56,.79)))+.06*sin(point.x*2.67);
		float amount = smoothstep(.58,.95,n.y)*drift;
		ALBEDO = mix(ALBEDO,vec3(.48,.63,.84),amount*mix(.38,1.,smoothstep(.2,5.,point.y)));
	}
}
