shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,fog_disabled,depth_draw_never;
#include "rift_grade.gdshaderinc"
uniform sampler2D window : filter_linear,repeat_disable;
uniform float age;
uniform float amount;
uniform int design;
uniform int style;
uniform bool outgoing;
uniform bool quiet;

vec2 turn(vec2 p,float a) {
	float s=sin(a),c=cos(a);
	return vec2(c*p.x-s*p.y,c*p.y+s*p.x);
}
float hex(vec2 p) {
	p=abs(p);
	return max(p.y,dot(p,vec2(.8660254,.5)));
}
float ink(float d,float w,float aa){
	return 1.-smoothstep(w,w+aa,abs(d));
}
float rand1(float x){return fract(sin(mod(x,173.)*37.17)*4631.2);}

void fragment(){
	vec2 p=(UV-.5)*3.8;
	float t=age*(quiet?.13:1.);
	float r=length(p);
	float a=atan(p.y,p.x+.00001);
	float aa=max(fwidth(r),.002);
	bool wire=design==3||design==8||design==11;
	bool speed=design==2||design==6;
	bool prism=design==4||design==9;
	bool twist=design==5||design==10;
	bool shards=design==1||design==7;
	float angle=(design%2==0?.5236:0.)+.13*sin(t*.8)+.66*(1.-amount);
	vec2 q=turn(p,angle);
	float h=hex(q);
	if(design==9) {
		q=turn(q,.52);
		h=hex(q);

	}
	float side=fract((a+angle)*.95493+.5);
	vec3 fire=vec3(1.,.19,.014), hot=vec3(1.,.85,.14), gas=vec3(.93,.008,.25);
	if(design==1||design==6){fire=vec3(1.,.025,.08);hot=vec3(1.,.5,.065);gas=vec3(.29,.015,1.);}
	if(design==3||design==7){gas=vec3(.49,.009,.67);hot=vec3(1.,.43,.18);}
	if(prism){fire=mix(vec3(.01,.84,1.),vec3(1.,.014,.62),smoothstep(-.6,.6,q.x));gas=fire.bgr;hot=vec3(1.,.81,.91);}
	if(design==9){fire=vec3(1.,.04,.02);gas=vec3(.92,.03,.37);hot=vec3(1.,.55,.06);}
	if(design==5){gas=vec3(.99,.06,.86);fire=vec3(1.,.57,.01);hot=vec3(1.,1.,.67);}
	if(design==8){gas=vec3(.08,.46,1.);hot=vec3(1.,.68,1.);}
	if(design==10){fire=vec3(.64,.01,.93);hot=vec3(.99,.14,1.);gas=vec3(.07,.02,.67);}
	if(design==11){gas=vec3(.51,.046,.009);hot=vec3(1.,.66,.37);}
	float lane=floor((a+PI)*58.);
	float noise=rand1(lane);
	float tail=fract(r*.68-t*(speed?2.3:.72)+noise*13.);
	float rays=pow(tail,8.)*smoothstep(.81,1.16,r)*(1.-smoothstep(1.25,1.89,r));
	vec3 light=gas*exp(-6.*abs(h-1.12))*.79;
	light+=mix(gas,hot,step(.91,noise))*rays*(speed?2.7:.65)*noise;
	if(design==2) light+=mix(vec3(.03,.08,1.),gas,noise)*rays*3.4;
	if(design==6) light+=gas*ink(hex(turn(q,.52))-1.36,.04,aa);
	float width=wire?.068:(speed?.22:.158);
	float bevel=(h-1.)/width;
	float band=smoothstep(-aa,aa,h-1.)*(1.-smoothstep(width-aa,width+aa,h-1.));
	float tile=floor(side*18.)+floor(h*52.)*19.+floor(t*9.);
	float chip=rand1(tile);
	float phase=fract(side-t*.54);
	float shine=pow(1.-abs(phase-.5)*2.,6.);
	float ridge=ink(h-1.,.009,aa)+ink(h-1.-width,.006,aa)+ink(h-1.-width*.58,.003,aa);
	vec3 rim=mix(fire,hot,clamp(.57-.46*bevel+.39*shine+.27*chip,0.,1.));
	light+=rim*band*(.68+.34*step(.57,bevel))+hot*(ridge+.63*shine*band);
	light+=hot*ink(side-.5,.005,aa)*band;
	// Rotating slices at different depths, with six connecting seams.
	float depth=0.;
	for(int i=0;i<5;i++){
		float k=fract(float(i)*.2+t*(twist?.21:.102));
		float z=design==0?.49+k*.77:.62+k*.78;
		float spin=(twist?(design==5?1.8:3.6):(wire?.52:.16))*(k-.46);
		float d=hex(turn(q,spin))-z;
		if(design==7) d=hex(turn(q,.44*k)+vec2(.14,-.09)*(1.-k))-z;
		float fade=sin(PI*k);
		float mask=shards?step(.38,fract(side*3.+k*2.+floor(t*3.)*.15)):1.;
		float edge=ink(d,wire?.004:.009,aa);
		float strip=ink(d+.035,twist?.052:.03,aa);
		light+=(hot*edge*.66+mix(gas,fire,k)*strip*(twist?1.:.41))*fade*mask;
		depth+=strip*fade*.32;
	}
	if(wire){
		float spokes=abs(sin((a+angle)*3.+(h-1.)*(design==8?4.:.6)));
		float net=ink(spokes,.014,aa*3.)+ink(fract(h*9.-t*.4)-.5,.023,aa*9.);
		if(design==3) net+=ink(fract(side*4.+h*7.)-.5,.024,aa*6.);
		light+=hot*net*smoothstep(.59,.99,h)*(1.-smoothstep(1.12,1.53,h));
	}
	if(prism){
		vec2 grid=fract(turn(q,.36)*15.)-.5;
		light+=fire*ink(length(grid),.24,aa*9.)*ink(h-1.23,.17,aa);
	}
	float rail=hex(turn(q,-.21+t*.085));
	light+=mix(gas,hot,chip)*ink(rail-1.32,shards?.035:.006,aa)*step(.4,fract(side*5.-t));
	light+=hot*ink(fract(side*32.+t)-.5,.09,aa*9.)*ink(h-1.21,.023,aa);
	float spark=step(.95,noise)*pow(tail,18.)*smoothstep(.51,.95,r);
	light+=hot*3.*spark;
	light*=1.-smoothstep(1.68,1.89,r);
	float inside=outgoing?0.:1.-smoothstep(.998,1.02,h);
	vec2 uv=.5+p*(.405+.019*h*h);
	vec3 city=texture(window,uv).rgb;
	city*=1.-.42*smoothstep(.52,1.,h)-.25*depth;
	float alpha=max(inside,clamp(max(light.r,max(light.g,light.b))*1.6,0.,1.));
	ALBEDO=(city*inside+light)/max(alpha,.001);
	ALPHA=alpha*amount;
}
