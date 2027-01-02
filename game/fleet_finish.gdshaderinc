render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float night;
uniform vec3 horizon;
uniform vec3 zenith;
#ifndef DISTANT_FLEET
#include "res://field.gdshaderinc"
#endif
uniform float headlight=0.;
uniform sampler2DArray panel : source_color,filter_linear_mipmap,repeat_enable;
varying flat vec4 finish;
varying vec3 local_point;
// Local rear lens centers and half-extents, measured on the fitted models.
const vec4 TAIL[13]=vec4[13](
	vec4(.634,.79,.094,.091),vec4(.776,.951,.042,.179),
	vec4(.706,.93,.044,.196),vec4(.72,.75,.054,.22),
	vec4(.537,.931,.173,.061),vec4(.591,.915,.143,.042),
	vec4(.568,.684,.126,.05),vec4(.638,1.045,.127,.078),
	vec4(.44,.934,.186,.043),vec4(.59,.861,.153,.053),
	vec4(.587,.822,.109,.061),vec4(.608,.675,.081,.058),
	vec4(.661,.896,.063,.112));
const vec4 HEAD[13]=vec4[13](
	vec4(.524,.678,.158,.043),vec4(.57,.92,.096,.033),
	vec4(.53,.71,.113,.041),vec4(.64,.726,.109,.061),
	vec4(.623,.75,.082,.039),vec4(.658,.709,.108,.038),
	vec4(.612,.575,.125,.041),vec4(.68,.938,.095,.06),
	vec4(.55,.728,.121,.036),vec4(.648,.685,.106,.044),
	vec4(.704,.739,.096,.035),vec4(.704,.75,.058,.058),
	vec4(.695,.843,.069,.084));
const float LENS_Z[13]=float[13](2.18,2.05,2.20,2.20,2.08,2.16,2.18,2.13,2.17,2.03,1.82,2.1,1.83);
void vertex(){
	finish=INSTANCE_CUSTOM;
	local_point=VERTEX;
}
uniform vec2 surface_weather;
void fragment(){
#ifndef DISTANT_FLEET
	float dist=length(VERTEX);
#ifndef OPAQUE_FLEET
	float hash=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
	if (dist<1.6 && hash>smoothstep(.4,1.6,dist))discard;
#endif
#endif
	int code=int(round(UV2.y));
	int mode=code%8;
	int model=clamp(code/8,0,12);
	vec3 detail=texture(panel,vec3(UV,round(UV2.x))).rgb*COLOR.rgb;
	float rear=step(1.60,local_point.z);
	float front=step(local_point.z,-1.60);
	float running=step(.25,finish.a);
	float brake=step(.75,finish.a);
	float side=abs(local_point.x);
	vec3 base=detail;
	float coat=0.0;
	float metal=COLOR.a*.48;
	float rough=mix(.65,.35,COLOR.a);
	vec3 lamp=vec3(0.);
	if (mode==1 || mode==5){
		float lightness=dot(detail,vec3(.3,.58,.12));
		base=mode==5 ? mix(base,finish.rgb,.5) : finish.rgb*(.58+.42*lightness);
		metal=.23;
		rough=.27;
		coat=.46;
	}else if(mode==2){
		float edge=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
		base=mix(vec3(.022,.035,.047),vec3(.106,.156,.186),edge);
		metal=.39;
		rough=.19;
		coat=.52;
	}else if(mode==3){
		rough=.26;
		metal=.4;
		base=vec3(.33,.37,.41);
		if(side>.33 && front>.5){
			base=vec3(.56,.61,.65);
			lamp=running*vec3(.46,.49,.51);
		}else if(side>.33 && rear>.5){
			base=vec3(.37,.012,.009);
			lamp=vec3(1.,.019,.003)*(.08+.16*running+2.3*brake);
		}
	}else{
		float red=step(.065,detail.r)*step(2.1*max(detail.g,detail.b),detail.r);
		lamp=vec3(1.,.018,.004)*rear*red*(.085*running+1.85*brake);
	}
	if (local_point.z < -LENS_Z[model] && mode!=3){
		vec4 front_lens=HEAD[model];
		vec2 q=abs(vec2(side,local_point.y)-front_lens.xy)/front_lens.zw;
		float bright=1.0-smoothstep(.67,1.12,length(q));
		base=mix(base,vec3(.46,.51,.54),bright);
		lamp=vec3(.89,.94,1.)*bright*running*.8;
	}
	vec4 lens=TAIL[model];
	if (local_point.z>LENS_Z[model]){
		vec2 delta=abs(vec2(side,local_point.y)-lens.xy)/lens.zw;
		float radial=length(max(vec2(0.),delta-vec2(.64)))/.36;
		float strip=1.0-smoothstep(.64,1.22,radial);
		base=mix(base,vec3(.33,.013,.011),strip);
		lamp+=vec3(1.,.016,.003)*strip*(.035+.18*running+3.6*brake);
	}
	vec3 mirror=vec3(0.);
#ifndef DISTANT_FLEET
	if(coat>.1 && rays && enable_city_bounce && dist<51.){
		vec3 origin=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		mirror=city_bounce(origin,ray,sky_bounce(ray))*(mode==2?.42:.13)*(1.-smoothstep(24.,51.,dist));
	}
#endif
	float up=smoothstep(.34,.92,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
 float film=surface_weather.x*(.32+.68*up);
 float frost=surface_weather.y*up*(mode==2?.12:.79);
 base=mix(base,vec3(.67,.74,.81),frost);
 metal*=1.-frost;
 rough=mix(mix(rough,rough*.66,film),.72,frost);
 mirror*=1.+.45*film-frost;
 ALBEDO=base;
	METALLIC=metal;
	ROUGHNESS=rough;
	CLEARCOAT=coat;
	CLEARCOAT_ROUGHNESS=.31;
	EMISSION=base*coat*.39+mirror+lamp*mix(.29,3.7,headlight)+lamp*brake*.64;
}
