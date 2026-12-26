shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/city_glass.gdshaderinc"
uniform sampler2D facade_pages : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 atlas_grid = vec2(8.0, 8.0);
uniform float border = .0151515;
uniform vec4 shade_ink : source_color = vec4(.43,.40,.56,1);
uniform vec4 sun_ink : source_color = vec4(1.0,.91,.83,1);
uniform vec4 window_ink : source_color = vec4(.18,.38,.63,1);
uniform vec3 sun_direction = vec3(.32,.63,.61);
uniform float lamps = 0.0;
varying float page;
varying vec3 world_sample;
varying vec3 world_normal;
varying vec4 baked_color;

void vertex() {
	page = UV2.x;
	world_sample = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	baked_color = COLOR;
}

uniform bool snow_cover = false;
void fragment() {
	float layer = round(page);
	vec2 tile = vec2(mod(layer, atlas_grid.x), floor(layer / atlas_grid.x));
	vec2 padded = fract(UV) * (1.0 - 2.0 * border) + border;
	vec2 atlas_uv = (tile + padded) / atlas_grid;
	vec2 gradient = (1.0 - 2.0 * border) / atlas_grid;
	vec4 texture_color = textureGrad(facade_pages, atlas_uv, dFdx(UV) * gradient, dFdy(UV) * gradient);
	vec3 color = texture_color.rgb * baked_color.rgb;
	float lighting = smoothstep(-.36, .65, dot(normalize(world_normal), sun_direction));
	vec3 tone = mix(shade_ink.rgb, sun_ink.rgb, lighting);
#ifndef PHONE_FLAT
	if (web_quality_mode == 1 || web_quality_mode == 3) {
		tone = mix(mix(shade_ink.rgb,vec3(.62,.68,.76),.38),sun_ink.rgb,lighting);
	} else if (web_quality_mode != 2) {
		vec2 dot_cell = fract((FRAGCOORD.xy + vec2(FRAGCOORD.y, -FRAGCOORD.x)) / 7.2) - .5;
		float print_dot = 1.0 - smoothstep(.24, .33, length(dot_cell));
		tone *= 1.0 - print_dot * (1.0 - lighting) * .20;
	}
	if (web_quality_mode != 2 && baked_color.a < .48) {
		vec3 eye = normalize(CAMERA_POSITION_WORLD - world_sample);
		vec3 normal = faceforward(normalize(world_normal),-eye,normalize(world_normal));
		float lit = fract(dot(floor(world_sample / 4.),vec3(.362,.471,.147)));
		color = architectural_glass(eye,normal,world_sample,SCREEN_UV,window_ink.rgb,sun_direction,sun_ink.rgb,lit,distance(CAMERA_POSITION_WORLD,world_sample));
		color += smoothstep(.63,.95,lit)*lamps*vec3(.57,.34,.16);
		tone = vec3(1.);
	}
#endif
	if (web_quality_mode == 2) {
		color = floor(color * 6. + .5) / 6.;
	}
	ALBEDO = color * tone;
	if (snow_cover && world_normal.y > .58) {
		float drift = .54+.12*sin(dot(world_sample.xz,vec2(.56,.79)))+.06*sin(world_sample.x*2.67);
		float amount = smoothstep(.58,.95,world_normal.y)*drift;
		ALBEDO = mix(ALBEDO,vec3(.48,.63,.84),amount*mix(.38,1.,smoothstep(.2,5.,world_sample.y)));
	}
}
