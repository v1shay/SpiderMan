shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

uniform float opening_mix = 1.0;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
#include "res://shaders/travel_blur.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 line_color : source_color = vec4(.13, .075, .22, 1.0);
uniform float saturation = 1.16;
uniform float contrast = 1.08;
uniform float rain_ink = 0.0;
uniform float sunset = 0.0;
uniform float paper_amount = .07;

global uniform int web_quality_mode;
uniform bool reflections_enabled = true;
uniform bool paper_enabled = true;
uniform int reflection_steps = 10;

// Compatibility uses -1..1 NDC and reverse Z. March in view space, test
// against the real opaque depth buffer and preserve the environment fallback
// where the reflection leaves the viewport or crosses a silhouette.
vec3 unproject_point(vec2 uv, float z, mat4 inv_projection) {
	vec4 p = inv_projection * vec4(vec3(uv,z) * 2. - 1.,1.);
	return p.xyz / p.w;
}

vec3 reflected_scene(vec2 uv, float z, vec3 source, float sharpness, mat4 projection, mat4 inverse_projection, mat4 inverse_view) {
	vec3 p = unproject_point(uv, z, inverse_projection);
	vec3 normal = normalize(cross(dFdx(p),dFdy(p)));
	vec3 incident = normalize(p);
	normal = faceforward(normal,incident,normal);
	vec3 world_n = mat3(inverse_view) * normal;
	float ground = smoothstep(.94,.995,world_n.y);
	// Only wet ground needs screen-space rays. Glass already has a reflected view.
	float mask = ground * sharpness * .34 * (1.-smoothstep(45.,93.,-p.z));
	if (mask < .012 || z < .00001 || -p.z < 1.1) return source;
	vec3 ray = reflect(incident,normal);
	// Projection is linear in homogeneous coordinates. Transform the
	// origin and direction once instead of multiplying at each step.
	vec3 origin = p + normal*.085;
	vec4 clip_origin = projection * vec4(origin,1.);
	vec4 clip_step = projection * vec4(ray,0.);
	float stride = 35. / float(reflection_steps * reflection_steps);
	for (int i=1; i<=10; i++) {
		if (i > reflection_steps) break;
		float dist = float(i*i)*stride;
		vec3 q = origin + ray * dist;
		if (q.z > -.2) break;
		vec4 clip = clip_origin + clip_step * dist;
		vec2 pos = clip.xy / clip.w * .5 + .5;
		vec2 edge = min(pos,1.-pos);
		if (min(edge.x,edge.y) <= 0.) break;
		float hit_depth = textureLod(depth_tex,pos,0.).r;
		// The depth sample and q share the same camera ray. Only
		// reconstruct view Z until a depth crossing is plausible.
		vec2 zw = inverse_projection[2].zw * (2.*hit_depth-1.) + inverse_projection[3].zw;
		float hit_z = zw.x / zw.y;
		float gap = hit_z-q.z;
		if (gap > .035 && gap < .45 + stride * float(i) * 1.85 && dot(q*(hit_z/q.z)-p,normal) > .08) {
			float fade = smoothstep(.0,.095,min(edge.x,edge.y)) * (1.-smoothstep(16.,35.,dist));
			float grazing = 1. - clamp(-dot(incident,normal),0.,1.);
			float amount = mask * fade * (.34 + .66 * grazing * grazing);
			return mix(source,textureLod(screen_tex,pos,0.).rgb,amount);
		}
	}
	return source;
}

#include "res://shaders/printed_city.gdshaderinc"

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec3 scene_rgb = textureLod(screen_tex, SCREEN_UV, 0.).rgb;
	vec2 pixel = 1.2 / VIEWPORT_SIZE;
	float blur = shutter(SCREEN_UV);
	vec3 color = travel_sample(screen_tex, scene_rgb, SCREEN_UV, blur, VIEWPORT_SIZE);
	if (web_quality_mode == 1 || web_quality_mode == 2 || (web_quality_mode == 3 && !reflections_enabled)) {
		ALBEDO = color;
	} else if (web_quality_mode == 3) {
		float depth = textureLod(depth_tex, SCREEN_UV, 0.).r;
		vec3 lit = reflected_scene(SCREEN_UV, depth, color, 1.-blur, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
		float luma = dot(lit,vec3(.2126,.7152,.0722));
		vec3 neutral = mix(vec3(luma),lit,.84);
		ALBEDO = max(vec3(0.), (neutral - .34) * 1.065 + .33) * vec3(.99,1.025,1.);
	} else {
		float depth = textureLod(depth_tex, SCREEN_UV, 0.).r;
		float line = 0.;
		// Ink is fully faded in the outer shutter. Avoid both neighbor reads there.
		if (blur < .57) {
			float right = textureLod(depth_tex, SCREEN_UV + vec2(pixel.x, 0.0), 0.).r;
			float up = textureLod(depth_tex, SCREEN_UV + vec2(0.0, pixel.y), 0.).r;
			float edge = abs(depth - right) + abs(depth - up);
			line = smoothstep(.016, .075, edge / max(depth, .00005)) * smoothstep(.0002, .0011, depth);
		}
		color = mix(vec3(dot(color, vec3(.299, .587, .114))), color, saturation);
		color = (color - .5) * contrast + .5;
		// Reuse reverse-Z and the existing ink pass. Shade the middle
		// distance in violet and catch warm light on distant façades.
		float veil = sunset * (1.0 - smoothstep(.00032, .0017, depth)) * smoothstep(0., .0002, depth);
		float light = smoothstep(.32, .94, color.r);
		color = mix(color, mix(vec3(.43,.41,.64),vec3(1.,.75,.65),light), .23 * veil);
		line *= (1.0 - .55 * veil) * (1. - smoothstep(.01, .57, blur));
		vec2 position = FRAGCOORD.xy;
		if (paper_enabled) {
			float grain = fract(dot(floor(position), vec2(.75487766, .5698403))) - .5;
			color *= 1.0 + paper_amount * grain * .45;
		}
		if (rain_ink > 0.0) {
			vec2 streak = (position + vec2(position.y * .29, -TIME * 920.0)) / vec2(23.0, 123.0);
			float mark = (1.0 - smoothstep(.02, .045, abs(fract(streak.x) - .5))) * smoothstep(.06, .20, fract(streak.y));
			color += rain_ink * vec3(.065, .11, .12) * mark * step(.78, fract(dot(floor(streak), vec2(.37, .63))));
		}
		ALBEDO = press(color, position, SCREEN_UV, line, blur, depth);
	}
	ALBEDO = mix(scene_rgb, ALBEDO, opening_mix);
}
