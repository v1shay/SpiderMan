#include "res://shaders/city_glass.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_offset = vec2(0.0);
uniform bool use_vertex_color = false;
#ifdef COMIC_CUTOUT
uniform float alpha_cutoff = 0.42;
#endif
uniform vec4 shadow_color : source_color = vec4(.49, .34, .62, 1.0);
uniform vec4 sun_color : source_color = vec4(.99, .92, .86, 1.0);
uniform vec3 sun_direction = vec3(.32, .63, .61);
uniform float dot_size = 5.3;
uniform vec4 emission : source_color = vec4(0.0);
uniform sampler2D emission_texture : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool practical = false;
uniform bool facade_windows = false;
uniform float interior_light = 0.0;
uniform vec3 glass_reflection : source_color = vec3(.2, .36, .54);
uniform float powered_emission = 1.0;
uniform float baked_fill = 1.0;

varying float sunlight;
varying vec3 world_point;
varying vec3 world_normal;

void vertex() {
	UV = UV * uv_scale + uv_offset;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	world_point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	sunlight = dot(world_normal, sun_direction);
}

uniform bool snow_cover = false;
void fragment() {
	vec4 texel;
	#ifndef COMIC_CUTOUT
	if (web_quality_mode == 2) {
		// Snap UVs to the centroids of pairs of triangles. Keep the original
		// UV gradients for stable mip selection as the camera moves.
		vec2 grid = UV * 36.;
		float half_cell = step(1., dot(fract(grid),vec2(1.)));
		vec2 sample_uv = (floor(grid) + (1. + half_cell) / 3.) / 36.;
		texel = textureGrad(albedo_texture,sample_uv,dFdx(UV),dFdy(UV));
	} else
	#endif
	{
		texel = texture(albedo_texture, UV);
	}
	vec4 c = albedo * texel;
	if (use_vertex_color) {
		c *= COLOR;
	}
	#ifdef COMIC_CUTOUT
	if (c.a < alpha_cutoff) {
		discard;
	}
	#endif
	float tone = smoothstep(-.51, .76, sunlight);
	vec3 base = c.rgb * mix(shadow_color.rgb, sun_color.rgb, .25 + .75 * tone);
#ifndef PHONE_FLAT
	if (web_quality_mode == 1 || web_quality_mode == 3) {
		vec3 n = normalize(world_normal);
		if (facade_windows && city_reflections) {
			// Reflective panes replace the entire diffuse result.
			vec3 eye = normalize(CAMERA_POSITION_WORLD - world_point);
			base = glass_light(c.rgb,n,eye,world_point,glass_reflection,sun_direction,sun_color.rgb)
				+ interior_light * vec3(.18,.24,.36);
		} else {
			float sky = clamp(n.y * .5 + .5, 0., 1.);
			float openness = smoothstep(1., 41., world_point.y);
			vec3 ambient = mix(shadow_color.rgb,vec3(.68,.74,.83),.40 + .22 * sky);
			vec3 light = mix(ambient * (.73 + .27 * openness), sun_color.rgb, tone * .90);
			float luma = dot(c.rgb,vec3(.2126,.7152,.0722));
			if (web_quality_mode == 3) {
				// World-space masonry stays at a consistent scale across facade UV seams.
				vec3 daylight = mix(vec3(.54,.62,.74),vec3(1.,.97,.92),tone);
				vec3 bounce = mix(vec3(.49,.47,.46),daylight,.5 + .5 * openness);
				base = mix(vec3(luma),c.rgb,.75) * mix(light,bounce,.57);
			} else {
				base = mix(vec3(luma), c.rgb, .82) * light;
			}
			if (n.y > .91 && world_point.y < 8.) {
				vec3 eye = normalize(CAMERA_POSITION_WORLD - world_point);
				vec3 bounce = reflect(-eye,n);
				float grazing = 1. - clamp(dot(n,eye),0.,1.);
				float sheen = grazing * grazing * (.12 + .19 * smoothstep(.21,.53,luma));
				base = mix(base,environment_light(bounce,vec3(.42,.56,.71)),sheen);
			}
		}
	} else {
		if (web_quality_mode != 2) {
			vec2 ink_uv = vec2(FRAGCOORD.x + FRAGCOORD.y, FRAGCOORD.y - FRAGCOORD.x);
			vec2 cell = fract(ink_uv / (dot_size * 1.4)) - .5;
			float ink = (1.0 - smoothstep(.10, .19, dot(cell, cell))) * (1.0 - tone);
			base *= 1.0 - .27 * ink;
		}
		if (facade_windows && city_reflections && web_quality_mode != 2) {
			base = mix(base, glass_reflection * (.40 + .35 * VIEW.y), .63) + interior_light * vec3(.19, .30, .51);
		}
	}
#endif
	if (any(greaterThan(emission.rgb, vec3(0.0)))) {
		vec3 glow = emission.rgb * texture(emission_texture, UV).rgb * (practical ? powered_emission : baked_fill);
		base += (web_quality_mode == 1 || web_quality_mode == 3) ? glow / (1. + glow * .85) : glow;
	}
	if (web_quality_mode == 2) {
		// Flat, lit facets with a reduced palette and no print pass.
		vec3 face = normalize(world_normal);
		float sun = abs(dot(face, sun_direction));
		vec3 palette = floor(base * 6. + .5) / 6.;
		base = mix(palette,base,.32) * (.91 + .10 * floor(sun * 3.)) + vec3(.04,.05,.08);
	}
	ALBEDO = base;
	if (snow_cover && world_normal.y > .58) {
		float drift = .54+.12*sin(dot(world_point.xz,vec2(.56,.79)))+.06*sin(world_point.x*2.67);
		float amount = smoothstep(.58,.95,world_normal.y)*drift;
		ALBEDO = mix(ALBEDO,vec3(.48,.63,.84),amount*mix(.38,1.,smoothstep(.2,5.,world_point.y)));
	}
}
