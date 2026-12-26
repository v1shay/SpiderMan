shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D art : source_color, filter_linear, repeat_disable;
uniform bool baked_set = false;
uniform bool quiet = false;
uniform float elapsed = 0.;

// The film plate contains the white masthead. Key only its bounds, leaving
// the foreground suit and the rest of the camera frame out of the scan.
float lettering(vec3 rgb, vec2 uv) {
	float white = min(rgb.r,min(rgb.g,rgb.b));
	return smoothstep(.38,.91,white)*step(.39,uv.x)*step(uv.x,.945)
		*step(.28,uv.y)*step(uv.y,.85);
}
vec4 signal_sample(sampler2D tex, vec2 uv) {
	if (baked_set) {
		vec2 q = vec2(.39,.28)+uv*vec2(.555,.57);
		return vec4(vec3(1.),lettering(texture(tex,q).rgb,q));
	}
	vec2 p=uv-.5;
	p.y *= 2.25-4.9*p.x*p.x;
	vec2 q=p+.5;
	return vec4(1.,.987,.95,texture(tex,q).a*step(abs(p.y),.5)*step(abs(p.x),.5));
}
#include "res://shaders/signal_scan.gdshaderinc"

void fragment() {
	vec2 coord = baked_set ? (UV-vec2(.39,.28))/vec2(.555,.57) : UV;
	vec4 original = texture(art,UV);
	vec4 text = signal_sample(art,coord);
	vec3 rgb = text.rgb;
	float opacity = text.a;
	if (baked_set) {
		rgb = original.rgb;
		opacity = 1.-smoothstep(.18,.69,elapsed);
	}
	if (elapsed>0. && all(greaterThanEqual(coord,vec2(0.))) && all(lessThanEqual(coord,vec2(1.)))) {
		float t = 1.18*(1.-smoothstep(.0,.46,elapsed));
		vec4 scan = vec4(0.);
		if (quiet) scan = vec4(text.rgb*text.a,text.a)*smoothstep(.0,1.18,t);
		else if (t>0.) {
			vec2 pixel = vec2(1./1100.,1./550.);
			ScanBand band = scan_band(coord,pixel,t,0);
			vec4 a = signal_sample(art,band.uv);
			a.rgb *= a.a;
			scan = scan_color(band,t,a,signal_sample(art,band.uv-band.offset),
				signal_sample(art,band.uv+band.offset),
				signal_sample(art,band.uv+vec2(2.,3.)*pixel).a);
		}
		if (baked_set) {
			// Replace the disappearing ink with dark skyline from the unlettered side.
			vec3 sky = texture(art,vec2(.035+coord.x*.33,UV.y)).rgb;
			// JPEG edge pixels are dimmer than the glyph core. Remove their
			// matte as well so no white letter outline survives the sweep.
			float matte = smoothstep(.18,.54,min(original.r,min(original.g,original.b)));
			vec3 clean = mix(original.rgb,sky,matte);
			rgb = mix(original.rgb,clean*(1.-clamp(scan.a,0.,1.))+scan.rgb,smoothstep(0.,.10,elapsed));
		} else {
			rgb = scan.rgb/max(.001,scan.a);
			opacity = scan.a;
		}
	}
	ALBEDO = rgb;
	ALPHA = opacity;
}
