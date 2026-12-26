// Francisco Cidade | fcidade.com | fcidade.itch.io
// Comic screen pass: a thick ink line drawn on the finished image wherever the depth jumps (silhouettes)
// or the surface bends (creases), then the print: poster levels, a colour grade, colour plates that miss
// their register, paper and grain. It reads only the depth texture and rebuilds the surface normals from it.
// Attached to the playtest camera by comic_look.gd.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

uniform float opening_mix = 1.0;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
#include "res://shaders/travel_blur.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define SCREEN_RGB(uv) texture(screen_tex, (uv)).rgb
#define OUT_RGB(c) (c)
#else
#define SCREEN_RGB(uv) pow(max(texture(screen_tex, (uv)).rgb, vec3(0.0)), vec3(1.0 / 2.2))
#define OUT_RGB(c) pow(max(c, vec3(0.0)), vec3(2.2))
#endif

group_uniforms ink;
// Colour of the ink line drawn on the finished image.
uniform vec4 line_color : source_color = vec4(0.04, 0.03, 0.05, 1.0);
// Line width in pixels of the rendered image.
uniform float line_width : hint_range(0.5, 8.0) = 2.0;
// How far apart two neighbouring depths must be (as a share of the depth) to draw a silhouette line.
uniform float depth_threshold : hint_range(0.001, 0.5) = 0.04;
// How sharply the surface must bend to draw a crease line. Lower draws more lines.
uniform float crease_threshold : hint_range(0.02, 1.0) = 0.3;
// 0 draws only silhouettes, 1 silhouettes and creases.
uniform float creases : hint_range(0.0, 1.0) = 1.0;
// Distance from the camera where the line starts to fade out. The fade is off while the end is not beyond the start.
uniform float fade_start = 0.0;
// Distance from the camera where the line is gone.
uniform float fade_end = 0.0;

group_uniforms print;
// 0 turns the image grey, 1 leaves its colours, above 1 makes them stronger.
uniform float saturation : hint_range(0.0, 2.0) = 1.2;
// Below 1 flattens the image towards grey, above 1 pushes light and dark apart.
uniform float contrast : hint_range(0.5, 1.8) = 1.1;
// Cuts the image into this many flat steps of colour, as limited inks do. 0 keeps it smooth.
uniform int poster_levels : hint_range(0, 12) = 0;
// How far the red and the blue plates slide off the picture, in pixels, as in a cheap print. 0 keeps them in register.
uniform float misregistration : hint_range(0.0, 8.0) = 0.0;
// Colour of the paper under the print. White leaves the image as it is.
uniform vec4 paper_color : source_color = vec4(1.0);
// How much of the paper colour and its fibres show through the print.
uniform float paper_amount : hint_range(0.0, 1.0) = 0.0;
// Speckle of the paper, in light and dark. 0 turns it off.
uniform float grain : hint_range(0.0, 0.5) = 0.0;
uniform float neon_bleed : hint_range(0.0, 0.5) = 0.0;
uniform float rain_ink : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 view_pos(vec2 uv, mat4 inv_proj) {
	float depth = texture(depth_tex, uv).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
	#endif
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return v.xyz / v.w;
}

// Choose the better of the two gradients in each direction at a silhouette.
vec3 view_normal(vec3 center, vec3 left, vec3 right, vec3 down, vec3 up) {
	vec3 h = abs(right.z - center.z) < abs(center.z - left.z) ? right - center : center - left;
	vec3 v = abs(up.z - center.z) < abs(center.z - down.z) ? up - center : center - down;
	return normalize(cross(h, v));
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Smooth value noise, 0 to 1.
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}

#include "rift_grade.gdshaderinc"
uniform int rift_style = 0;
void fragment() {
	vec3 scene_rgb = textureLod(screen_tex, SCREEN_UV, 0.).rgb;
	vec2 px = line_width / VIEWPORT_SIZE;
	mat4 ip = INV_PROJECTION_MATRIX;
	vec3 p0 = view_pos(SCREEN_UV, ip);
	float d0 = -p0.z;
	vec2 x = vec2(px.x, 0.0);
	vec2 y = vec2(0.0, px.y);
	vec3 right = view_pos(SCREEN_UV + x, ip);
	vec3 up = view_pos(SCREEN_UV + y, ip);
	float dx = -right.z;
	float dy = -up.z;
	float silhouette = step(depth_threshold * d0, abs(dx - d0) + abs(dy - d0));
	// Reciprocal depth is linear across a plane, even at grazing angles.
	if (silhouette > 0.0) {
		float left_depth = -view_pos(SCREEN_UV - x, ip).z;
		float down_depth = -view_pos(SCREEN_UV - y, ip).z;
		float jump = abs(d0 / dx + d0 / left_depth - 2.0)
				+ abs(d0 / dy + d0 / down_depth - 2.0);
		silhouette *= step(depth_threshold * 0.75, jump);
	}
	float crease = 0.0;
	if (creases > 0.0 && silhouette == 0.0 && (fade_end <= fade_start || d0 < fade_end)) {
		vec3 corner = view_pos(SCREEN_UV + x + y, ip);
		vec3 n0 = view_normal(p0, view_pos(SCREEN_UV - x, ip), right, view_pos(SCREEN_UV - y, ip), up);
		vec3 n1 = view_normal(right, p0, view_pos(SCREEN_UV + 2.0*x, ip), view_pos(SCREEN_UV + x - y, ip), corner);
		vec3 n2 = view_normal(up, view_pos(SCREEN_UV + y - x, ip), corner, p0, view_pos(SCREEN_UV + 2.0*y, ip));
		crease = step(crease_threshold, (1.0 - dot(n0, n1)) + (1.0 - dot(n0, n2))) * creases;
	}
	float fade = fade_end > fade_start ? 1.0 - smoothstep(fade_start, fade_end, d0) : 1.0;
	float line = max(silhouette, crease) * fade * line_color.a;

	float blur = shutter(SCREEN_UV);
	float detail = 1. - smoothstep(.01, .57, blur);
	line *= detail;
	vec3 c = travel_sample(screen_tex, scene_rgb, SCREEN_UV, blur, VIEWPORT_SIZE);
	#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	c = pow(max(c, vec3(0.)), vec3(1. / 2.2));
	#endif
	if (misregistration > 0.0 && detail > .0) {
		vec2 shift = misregistration / VIEWPORT_SIZE;
		c.r = mix(c.r, SCREEN_RGB(SCREEN_UV + shift).r, detail);
		c.b = mix(c.b, SCREEN_RGB(SCREEN_UV - shift).b, detail);
	}
	c = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	if (poster_levels > 0) {
		float n = float(poster_levels);
		c = floor(c * n + 0.5) / n;
	}
	vec2 frag = SCREEN_UV * VIEWPORT_SIZE;
	if (paper_amount > 0.0) {
		float fibre = 0.9 + 0.1 * value_noise(frag * 0.35) + 0.05 * value_noise(frag * 1.7);
		c = mix(c, c * paper_color.rgb * fibre, paper_amount);
	}
	if (grain > 0.0) {
		c += (hash12(floor(frag)) - 0.5) * grain;
	}
	if (neon_bleed > 0.0) {
		vec2 px = 1.0 / VIEWPORT_SIZE;
		vec3 glow = vec3(0.0);
		for (int k = 0; k < 8; k++) {
			float angle = float(k) * .785398;
			vec2 offset = vec2(cos(angle),sin(angle)) * px * (4.0 + 4.0 * float(k % 2));
			vec3 sample_color = SCREEN_RGB(clamp(SCREEN_UV + offset, vec2(0.0), vec2(1.0)));
			float peak = max(sample_color.r,max(sample_color.g,sample_color.b));
			float floor_color = min(sample_color.r,min(sample_color.g,sample_color.b));
			glow += sample_color * smoothstep(.62,1.0,peak) * smoothstep(.17,.48,peak-floor_color);
		}
		c += glow * (neon_bleed * .125);
	}
	if (rain_ink > 0.0) {
		vec2 streak = vec2(frag.x + frag.y * .29, frag.y - TIME * 920.0);
		vec2 cell = floor(streak / vec2(23,123));
		vec2 p = fract(streak / vec2(23,123));
		float mark = (1.0 - smoothstep(.018,.045,abs(p.x-hash12(cell)))) * smoothstep(.06,.20,p.y);
		mark *= (1.0 - smoothstep(.33,.61,p.y)) * step(.58, hash12(cell + 41.0));
		c += vec3(.25,.48,.46) * mark * rain_ink;
	}
	ALBEDO = mix(scene_rgb, OUT_RGB(mix(c, line_color.rgb, line)), opening_mix);
	if (rift_style != 0) ALBEDO = rift_grade(ALBEDO,rift_style);
	#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// Composite after the opaque scene has been copied to the screen texture.
	ALPHA = 1.0;
	#endif
}
