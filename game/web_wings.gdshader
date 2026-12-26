shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
#include "res://shaders/rift_grade.gdshaderinc"
global uniform int web_quality_mode;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 shoulder;
uniform vec3 elbow;
uniform vec3 cuff;
const vec3 rib=vec3(0.);
uniform vec3 up;
uniform vec3 aft;
uniform vec3 tip_lag;
uniform vec3 edge : source_color;
uniform vec3 cloth : source_color;
uniform int cut;
uniform float load_factor;
uniform float unfold;
uniform float wind;
varying float hem;
varying vec2 drift;
void vertex(){
	float v=UV.y;
	float u=UV.x*1.5;
	float span=clamp(unfold*1.18-v*.18,0.,1.);
	float sweep=span*min(u,1.);
	vec3 sleeve=mix(shoulder,elbow,min(sweep*1.75,1.))+max(0.,sweep*1.75-1.)*(cuff-elbow)/.75;
	vec3 torso=mix(rib,shoulder,v);
	float flutes=cut==2?8.:5.;
	float scallop=pow(abs(sin(3.141593*flutes*v)),1.4);
	hem=1.-(.055+(cut==3?.13:.05)*scallop)*sin(3.141593*v);
	
	
	// Pin the entire sleeve and side seam. The outside edge trails into the wake.
	vec3 web=torso+v*(sleeve-shoulder)*hem;
	float pressure=sin(3.141593*v)*sin(3.141593*min(u,1.))*span;
	// Pleats flatten under tension, with zero displacement on the seams.
	float pleats=sin(25.13274*u+v*2.)*(1.-span)*.145;
	web+=up*pressure*(pleats+.046+.075*load_factor+.009*sin(wind*2.+u*9.+v*6.));
	web+=up*sin(3.141593*v)*span*(.009*sin(v*31.+wind*2.-u*5.)+.009*cos(v*flutes*6.283));
	// Last eight columns are a small screen-facing wake at the outer cuff.
	// Leave one degenerate transition strip between fabric and wake.
	float d=clamp((u-1.0625)/.4375,0.,1.);
	vec3 trail=mix(aft,tip_lag,d*.76);
	vec3 view=normalize(INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz);
	vec3 across=cross(view,trail);
	across/=max(length(across),.08);
	if(u>1.03){
		float width=(.055+.103*sin(d*3.14159))*(.5+.5*load_factor);
		web=cuff+span*(trail*d*(.85+load_factor*2.45)+across*(v*2.-1.)*width);
	}
	vec4 a=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(web,1.);
	vec4 b=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(web+(aft-up*.25)*.18,1.);
	drift=b.xy/max(b.w,.01)-a.xy/max(a.w,.01);
	VERTEX=web;
}
void fragment(){
	float v=UV.y;
	float u=UV.x*1.5;
	float fade=smoothstep(.03,.36,unfold);
	if(u>1.){
		if(u<=1.0625 || load_factor<.01 || unfold<.80) discard;
		float d=(u-1.0625)/.4375;
		float x=v*2.-1.;
		float core=1.-smoothstep(.02,.98,abs(x));
		float mask=core*smoothstep(.80,1.,unfold)*smoothstep(0.,.065,d)*(1.-smoothstep(.18,1.,d))*load_factor;
		vec2 dir=drift/max(length(drift),.0001);
		vec2 lateral=vec2(-dir.y,dir.x);
		vec2 shift=lateral*(x+.13*sin(12.*d-wind))*.013*mask;
		vec2 uv=SCREEN_UV+shift;
		vec3 blur=vec3(0.);
		for(int j=-3;j<=3;j++){
			float f=float(j);
			blur+=texture(scene,uv+dir*f*.0045*mask).rgb*(4.-abs(f));
		}
		blur/=16.;
		vec3 refracted=vec3(texture(scene,uv+shift*.48).r,blur.g,texture(scene,uv-shift*.48).b);
		ALBEDO=mix(blur,refracted,.32);
		ALPHA=fade*mask;
	}else{
		float ripple=sin(31.*v+wind-9.*u)+.38*sin(77.*v+wind*2.);
		float rays=cut==2?8.:5.;
		float spoke=v*rays+(cut==3?.15*ripple*u:0.);
		float arc=u*7.+.24*sin(3.14159*fract(spoke));
		vec2 grid=abs(fract(vec2(spoke,arc)+.5)-.5);
		vec2 line=1.-smoothstep(vec2(.009),vec2(.028)+fwidth(vec2(spoke,arc)),grid);
		float seam=max(smoothstep(.93,.96,u),smoothstep(.945,.982,v));
		float lace=max(line.x,line.y*.71);
		float thread=pow(.5+.5*sin(122.*v-31.*u+wind*.45),6.);
		float band=smoothstep(.27,.68,u-.43*v);
		if(cut==2)band=step(.53,fract(arc*.5+floor(spoke)*.5))*.62;
		if(cut==3)band=.18+.28*thread;
		if(cut==4)band=step(.48,fract(spoke*.5))*.62;
		if(cut==3)lace*=.54;
		float glint=pow(max(0.,1.-abs(u-unfold*1.65+.26)*8.),3.);
		vec3 fabric=mix(cloth,edge,band)*(.65+.25*sin(v*6.)+.24*thread);
		fabric=mix(fabric,edge,seam);
		fabric+=vec3(.85,.95,1.)*(lace*(cut==3?.08:.44)+glint*.86+thread*.09);
		if(cut==1)fabric+=edge*1.65*pow(max(0.,cos(spoke*6.283+wind*.8+u*5.)),9.);
		ALBEDO=fabric;
		ALPHA=fade*clamp((cut==0?.38:.75)+.49*lace+seam,0.,1.);
	}
	if(web_quality_mode>=4) ALBEDO=rift_grade(ALBEDO,web_quality_mode);
}
