shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/rift_grade.gdshaderinc"
global uniform int web_quality_mode;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float wind;
uniform float fade;

void fragment(){
	float y=1.-UV.y;
	float t=TIME*(1.45+wind);
	float x=(UV.x-.5-.045*y*sin(t+y*4.))/mix(.18,1.,smoothstep(.0,.4,y));
	float env=fade*smoothstep(.0,.055,y)*(1.-smoothstep(.46,1.,y))*(1.-smoothstep(.08,.46,abs(x)));
	if(env<.006) discard;
	float wave=sin(y*19.-t*3.+x*4.);
	vec2 bend=vec2(sin(x*12.+wave*1.8+t),wave);
	vec2 uv=SCREEN_UV+bend*env*vec2(.008,.012);
	vec2 step_uv=vec2(.0018,.0045)*(.4+.6*env);
	vec3 sum=vec3(0.);
	for(int j=-3;j<=3;j++){
		float f=float(j);
		vec2 at=uv+vec2(.22*f*wave,f)*step_uv;
		sum+=(texture(scene,at).rgb*2.+texture(scene,at+vec2(step_uv.x,0.)).rgb+texture(scene,at-vec2(step_uv.x,0.)).rgb)*(4.-abs(f));
	}
	ALBEDO=sum/64.;
	ALPHA=env;
	if(web_quality_mode>=4) ALBEDO=rift_grade(ALBEDO,web_quality_mode);
}
