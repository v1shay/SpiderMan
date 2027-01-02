shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/travel_blur.gdshaderinc"

#include "res://shaders/travel_ink.gdshaderinc"
uniform float ink_opacity = 0.;

// The scene texture is already bound for the final display-sized blit.
// Simple and Poly can use the same shutter without copying color or depth.
uniform vec4 rail_flare = vec4(0.);
uniform bool film_grade=false;
uniform sampler2D back_city:filter_nearest,repeat_disable;
uniform bool portrait=false;
void fragment() {
	if(portrait){
		COLOR.rgb+=textureLod(back_city,UV,0.).rgb*(1.-COLOR.a);
		COLOR.a=1.;
	}
	// shutter never exceeds travel_blur. Skip the entire sampling
	// path when even the farthest corner cannot open the shutter.
	if (travel_blur >= .018) {
		float amount = shutter(UV);
		COLOR.rgb = travel_sample(TEXTURE, COLOR.rgb, UV, amount, 1. / TEXTURE_PIXEL_SIZE);
	}
	// Desktop Citywide presents an opaque world. Blend before the HUD and
	// avoid reading and writing the whole display again for the wind layer.
	
	if(film_grade){
		vec3 raw=max(COLOR.rgb,vec3(0.));
		vec3 c=sqrt(raw);
		float l=dot(c,vec3(.28,.6,.12));
		vec3 developed=max(vec3(.01),c*1.02);
		developed+=smoothstep(.32,.78,l)*vec3(.076,.046,.019)+vec3(.0,.01,.037)*(1.-smoothstep(.1,.4,l));
		developed*=developed;
		float toe=1.-smoothstep(.0,.23,dot(developed,vec3(.28,.6,.12)));
		COLOR.rgb=mix(developed,raw,.12)+toe*(vec3(.035,.046,.067)+.17*c);
	}
	if (ink_opacity > 0.) {
		vec4 ink = travel_ink(UV, SCREEN_PIXEL_SIZE, ink_opacity);
		COLOR.rgb = mix(COLOR.rgb, ink.rgb, ink.a);
	}
	if (rail_flare.w > 0.) {
		vec2 delta = (UV-rail_flare.xy-vec2(rail_flare.z,0.))*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
		float d = length(delta);
		vec3 c=COLOR.rgb;
		float luma=dot(c,vec3(.26,.63,.11));
		float glow=exp(-4.3*d);
		float air=1.-smoothstep(.18,.76,UV.y);
		vec3 dusk=mix(vec3(.08,.037,.054),vec3(1.29,1.05,.81),smoothstep(.16,.88,luma));
		vec3 warm=mix(c*vec3(1.08,.9,.77),dusk,.36+.23*air);
		float corona=.83*exp(-17.*d)+.4*glow;
		float shaft=exp(-55.*abs(delta.y+delta.x*.19)-6.*d);
		vec3 light=vec3(1.,.73,.46)*corona+vec3(1.,.89,.74)*(.17*shaft+.32*exp(-68.*d));
		COLOR.rgb=mix(c,warm+light,rail_flare.w);
	}
}
