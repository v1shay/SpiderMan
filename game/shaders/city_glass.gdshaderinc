// Same mode for meshes in the startup scene and cells mounted during flight.
#ifdef PHONE_FLAT
const int web_quality_mode = 2;
#else
global uniform int web_quality_mode;
#endif
global uniform float city_sky_turn;
uniform sampler2D city_sky : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;

// Sample the existing sky panorama without a reflection camera or screen copy.
vec3 environment_at(vec3 ray, vec3 horizon, float longitude) {
	float az = longitude + .59 - city_sky_turn;
	vec3 sky = textureLod(city_sky, vec2(az, clamp(.57 - ray.y * 1.12, .035, .96)), 1.5).rgb;
	return mix(horizon * .36, mix(sky, horizon, smoothstep(.24,.58,ray.y)), smoothstep(-.23,.07,ray.y));
}

vec3 environment_light(vec3 ray, vec3 horizon) {
	return environment_at(ray, horizon, atan(ray.x,-ray.z)*.15915494);
}

vec3 glass_light(vec3 base, vec3 normal, vec3 eye, vec3 point, vec3 tint, vec3 sun, vec3 key) {
	vec3 n = faceforward(normal, -eye, normal);
	vec3 bounce = reflect(-eye, n);
	vec3 through = refract(-eye, n, .667);
	// Project onto a recessed backing plane behind the glazing. The view
	// shifts through the glass, while the reflection stays on the surface.
	vec3 inside = point + through * (.82 / max(.55, -dot(n,through)));
	vec2 pane = vec2(dot(inside.xz,vec2(n.z,-n.x)),inside.y) / vec2(3.8,3.25);
	vec2 edge = abs(fract(pane) - .5);
	float room = 1. - smoothstep(.41,.49,max(edge.x,edge.y));
	float grazing = 1. - clamp(dot(n,eye),0.,1.);
	float g2 = grazing * grazing;
	float fresnel = .28 + .61 * g2 * g2;
	vec3 reflection = environment_light(bounce, tint);
	float glint = smoothstep(.96,1.,dot(bounce,sun));
	return mix(base * (.43 + .38 * room) + tint * .095, reflection, fresnel)
		+ key * glint * glint * .48;
}

global uniform bool city_reflections;
global uniform vec4 city_mirror_plane;
global uniform float city_mirror_weight;
uniform sampler2D mirror_view : filter_linear, repeat_disable;
uniform sampler2D city_panorama : source_color, filter_linear_mipmap, repeat_enable;

vec3 surface_color(vec3 c) {
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
	#else
	return pow(max(c,vec3(0.)),vec3(1./2.2));
	#endif
}
vec3 render_color(vec3 c) {
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
	#else
	return pow(c,vec3(2.2));
	#endif
}

vec3 architectural_glass(vec3 eye, vec3 n, vec3 p, vec2 screen, vec3 tint, vec3 sun, vec3 key, float room, float distance_m) {
	vec3 base = mix(vec3(.065,.131,.205),surface_color(tint),.23) * (.78 + .41 * room);
	if (!city_reflections || web_quality_mode == 2) return render_color(base);
	vec3 ray = reflect(-eye,n);
	float grazing = 1.-clamp(dot(n,eye),0.,1.);
	float longitude = atan(ray.x,-ray.z)*.15915494;
	vec3 sky = surface_color(environment_at(ray,tint,longitude));
	// Panorama baked from the actual skyline, with transparent sky.
	vec2 uv = vec2(longitude,.5-.5*ray.y/max(length(ray.xz),.12));
	float level = clamp(log2(max(1.,distance_m*.047)),0.,4.);
	vec4 scene = textureLod(city_panorama,vec2(uv.x,clamp(uv.y,.008,.992)),level);
	float visible = smoothstep(-.04,.15,uv.y)*(1.-smoothstep(.87,1.14,uv.y));
	vec3 reflected = mix(sky, surface_color(scene.rgb)*(.58+.48*surface_color(tint)), visible*scene.a);
	bool ink = web_quality_mode == 0 || web_quality_mode >= 4;
	if (ink) {
		reflected = mix(reflected, floor(reflected*8.+.5)*.125,.33);
		reflected *= vec3(.87,.98,1.14);
		reflected += vec3(.054,.034,.086);
	}
	float glint = smoothstep(.965,1.,dot(ray,sun));
	float strength = (.52+.26*grazing+.18*room);
	if (web_quality_mode == 1) strength *= .81;
	vec3 coated = mix(base,reflected,strength);
	if (city_mirror_weight > .001) {
		float match_plane = abs(dot(p,city_mirror_plane.xyz)-city_mirror_plane.w);
		float align = smoothstep(.94,.998,dot(n,city_mirror_plane.xyz));
		float blend = align * (1.-smoothstep(.16,.72,match_plane))*city_mirror_weight;
		if (blend > .001) {
			vec4 live = textureLod(mirror_view,vec2(1.-screen.x,screen.y),0.);
			// The standard viewport texture is already display encoded.
			vec3 image = live.rgb;
			coated = mix(coated,mix(base,image,.92),live.a*blend);
		}
	}
	return render_color(coated + surface_color(key)*glint*glint*.43);
}
