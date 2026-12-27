shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 horizon;
uniform vec3 zenith;
uniform vec3 key_tint;
uniform vec3 key_dir;
uniform float night;
#include "res://field.gdshaderinc"
#include "res://tide.gdshaderinc"
uniform sampler2D dry:filter_nearest,repeat_disable;
uniform sampler2D inland:filter_nearest,repeat_disable;
uniform vec3 offshore : source_color = vec3(0.07, 0.19, 0.34);
uniform vec3 inshore : source_color = vec3(0.10, 0.37, 0.44);
uniform vec3 foam : source_color = vec3(0.42, 0.79, 0.82);
uniform vec2 city_origin = vec2(198.0, 271.2);
varying vec3 world_point;
uniform vec4 skim_origin = vec4(0.0);

void vertex() {
	// Each camera, including the portal preview, sees a local ocean grid.
	vec2 center=floor(CAMERA_POSITION_WORLD.xz/40.);
	ivec2 slot=ivec2(round(UV)+center)+ivec2(819);
	if(all(greaterThanEqual(slot,ivec2(0))) && all(lessThan(slot,ivec2(1638))) && texelFetch(dry,slot,0).r>.5){
		VERTEX.xz=round(UV)*40.;
	}
	VERTEX.xz+=center*40.;
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float ripple_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 phase = fract(p);
	phase = phase * phase * (3.0 - 2.0 * phase);
	vec4 dots = vec4(dot(cell, vec2(31.17, 83.79))) + vec4(0.0, 31.17, 83.79, 114.96);
	vec4 samples = fract(sin(dots) * 4173.219);
	return mix(mix(samples.x, samples.y, phase.x), mix(samples.z, samples.w, phase.x), phase.y);
}

void fragment() {
	vec2 q = world_point.xz;
	ivec2 cell=ivec2(floor(q/8.))+ivec2(4096);
	if(all(greaterThanEqual(cell,ivec2(0))) && all(lessThan(cell,ivec2(8192)))){
		int packed_x=(cell.x>>3)+1024*(cell.y&1);
		int bits=int(round(texelFetch(inland,ivec2(packed_x,cell.y>>1),0).r*255.));
		if((bits & (1<<(cell.x&7)))!=0)discard;
	}
	vec2 source = vec2(dot(q, vec2(.508, .862)), dot(q, vec2(.862, -.508))) - city_origin;
	float edge = max(abs(source.x), abs(source.y));
	float swell = ripple_noise(q * .022);
	float shore = (1.0 - smoothstep(904.0, 937.0, edge + swell * 9.0))
			* smoothstep(895.0, 906.0, edge + swell * 4.0);
	float wake = sin(q.x * .039 + q.y * .21 + TIME * 1.20 + swell * 5.0);
	float chop = sin(q.x * .093 - q.y * .36 - TIME * 1.74 + swell * 3.5);
	float crest = wake * .69 + chop * .31;
	float brush = ripple_noise(q * vec2(.045, .119));
	float strokes = smoothstep(.68, .96, crest) * smoothstep(.35, .80, brush);
	float distance_fade = 1.0 - smoothstep(230.0, 970.0, length(VERTEX));
	vec3 bay = mix(offshore, inshore, .24 + crest * .075 + swell * .28 + shore * .22);
	ALBEDO = mix(bay, foam, (strokes * .13 + strokes * shore * .65) * distance_fade);
	vec2 fwd=skim_origin.zw;
	vec2 rel=q-skim_origin.xy;
	float behind=-dot(rel,fwd);
	float across=abs(dot(rel,vec2(-fwd.y,fwd.x)));
	float trail=0.;
	if (dot(fwd,fwd)>.5 && behind>-.5 && behind<12.0 && across<4.0){
		float spray=ripple_noise(vec2(across*12.,behind*6.-TIME*14.));
		float wing=abs(across-.16-max(0.,behind)*.20+.13*(spray-.5));
		float edgefoam=1.-smoothstep(.01,.24+behind*.022,wing);
		trail=smoothstep(-.5,.1,behind)*(1.-smoothstep(2.,12.,behind))*edgefoam*spray;
		ALBEDO=mix(ALBEDO,vec3(.81,.97,1.),trail);
	}
	float eye_distance=length(VERTEX);
	if(eye_distance<65.){
		float detail=sin(q.x*4.5+TIME*2.+sin(q.y*8.))*sin(q.y*13.+TIME*2.5);
		wake+=detail*(1.-smoothstep(10.,65.,eye_distance))*1.2;
	}
	vec3 ray=normalize(world_point-CAMERA_POSITION_WORLD);
	vec3 reflection=reflect(ray,normalize(vec3(wake*.021,1.,chop*.019)));
	float streak=pow(max(dot(reflection,key_dir),0.),180.)*(.3+strokes);
	float fres=pow(1.-clamp(-ray.y,0.,1.),3.);
	vec3 returned=sky_bounce(reflection);
	float near_ray=1.-smoothstep(280.,680.,eye_distance);
	if(near_ray>0.&&reflection.y>0.){
		returned=mix(returned,water_bounce(world_point,reflection,returned),near_ray);
	}
	ALBEDO*=1.-.74*fres;
	EMISSION=(returned*(.17+.76*fres)+key_tint*streak*.72)*(1.-trail);
	ROUGHNESS = .235+trail*.4;
	SPECULAR = .49;
	METALLIC = .10;
	NORMAL_MAP = vec3(.5 + wake * .042, .5 + chop * .032, 1.0);
}
