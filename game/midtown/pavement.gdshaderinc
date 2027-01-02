render_mode cull_disabled;
#ifndef SURFACE_KIND
uniform int kind;
#define SURFACE_KIND 0
#else
const int kind=SURFACE_KIND;
#endif
uniform sampler2D grain_map:filter_linear_mipmap,repeat_enable;
float grain_at(vec2 p){return texture(grain_map,p/96.).r*2.-1.;}
#if SURFACE_KIND == 0
uniform sampler2D lane_map:filter_nearest,repeat_disable;
uniform vec2 lane_origin=vec2(100000.);
#endif
uniform float balance=1.;
uniform float distance_tier=0.;
uniform sampler2D street_light_cache:filter_linear,repeat_disable;
float snoise(vec2 v){
 return clamp(1.08*grain_at(v*1.76+vec2(22.,37.))+.57*grain_at(v*.83),-1.,1.);
}
uniform sampler2D Diffuse:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D Rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D nor_gl:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float wet;
uniform int art_id=3;
uniform int gate_art=3;
varying vec2 ground;
// The tile bearing is constant across each pavement triangle.
varying flat vec2 bearing;
void vertex(){
 ground=VERTEX.xz;
 float rot=mod(UV.y,4.)-1.1;
 bearing=vec2(cos(rot),sin(rot));
}
float stripe(float d,float radius){float w=max(.001,fwidth(d)*.6);return 1.-smoothstep(radius-w,radius+w,abs(d));}
uniform vec3 horizon;
uniform vec3 zenith;
uniform vec3 key_dir;
uniform vec3 key_tint;
uniform float night;
uniform float snow;
#include "res://field.gdshaderinc"
// The sidewalk has a base sheen even in clear weather. Match its original
// concrete pigment and slab pattern when the material maps become subpixel.
vec3 slab_color(vec2 p,vec3 diffuse,float joint,float flaw){
 float block=fract(sin(dot(floor(p/1.52),vec2(43.,72.)))*823.54);
 vec3 slab=(diffuse*.28+vec3(.085,.084,.08))*(.86+.23*block);
 if(kind==2)slab=vec3(.31,.29,.26)+.22*diffuse;
 return slab*(1.-.51*joint)*(1.-.38*flaw);
}
void fragment(){
 NORMAL=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
 float range40=length(VERTEX);
 int mode=(CAMERA_VISIBLE_LAYERS & 65536u)!=0u ? gate_art:art_id;
 float cs=bearing.x,sn=bearing.y;
 vec2 p=mat2(vec2(cs,-sn),vec2(sn,cs))*ground;
 vec2 uv=p/4.8;
 vec3 diffuse=texture(Diffuse,uv,distance_tier*smoothstep(18.,85.,range40)).rgb*balance;
 // Preserve nearby cracks, seams, lane paint, wetness and snow. In the
 // distance keep the road tint and lighting, fading back to the full material.
 float distant=smoothstep(39.-12.*distance_tier,63.-20.*distance_tier,range40);
 // At street distance use the cached skyline to estimate blocked sun and
 // indirect light. Fade before the rolling field edge and avoid bridges.
 vec2 cache_uv=(ground-field_origin)/512.;
 float shade_mix=smoothstep(62.,91.,range40)*(1.-smoothstep(.33,.48,max(abs(cache_uv.x-.5),abs(cache_uv.y-.5))));
 float sunlight=1.;
 if(rays && shade_mix>0. && abs((INV_VIEW_MATRIX*vec4(VERTEX,1.)).y)<1.5){
   vec4 slope=textureLod(street_light_cache,cache_uv,0.)*4.;
   vec4 az=max(vec4(key_dir.x,-key_dir.x,key_dir.z,-key_dir.z),vec4(0.));
   float shadow=smoothstep(key_dir.y+.03,key_dir.y+.36,dot(az,slope));
   float occlusion=dot(min(slope,vec4(1.)),vec4(.25));
   sunlight-=shade_mix*(.12*occlusion+.23*shadow*(1.-night));
 }
 bool clear_day=mode==3 && snow<.001 && wet<=(kind>0?.09001:.00099);
 // Retain the lane atlas until the last marking fades out. Other weather
 // and ink styles used to run the puddle and crack shader to the horizon.
 if(!clear_day)distant=smoothstep(110.,215.,range40);
 float slab_joint=0.;
 if(kind>0){
   vec2 slab=fract(p/1.52);
   float seam=min(min(slab.x,1.-slab.x),min(slab.y,1.-slab.y));
   slab_joint=1.-smoothstep(.002,.009,seam);
 }
 vec3 far_tint=vec3(0.);
 if(distant>0. && kind>=0){
  if(kind>0)far_tint=slab_color(p,diffuse,slab_joint,0.)*(1.-.34*wet);
  else{
   float l=dot(diffuse,vec3(.28,.61,.11));
   vec3 asphalt=mix(vec3(clamp(.032+l*.58,.035,.23))*vec3(.87,.936,1.02),diffuse,.24)*.78;
   far_tint=asphalt*(1.-.34*wet);
  }
  if(!clear_day){
   if(kind==0 && (mode==1||mode==4||mode==5||mode==6||mode==7)){
     float grit=clamp(.032+dot(diffuse,vec3(.28,.61,.11))*.58,.035,.23);
     far_tint=mix(far_tint,vec3(floor(grit*14.)/14.+.029)*vec3(.84,.88,1.)*(1.-.34*wet),.49);
   }
   if(mode==4)far_tint*=vec3(.89,.95,1.07);
   if(mode==5)far_tint*=vec3(1.01,.535,.615);
   if(mode==6)far_tint*=vec3(.55,.8,.84);
   if(mode==7)far_tint*=vec3(1.17,.81,1.12);
   if(snow>.001){
     float snow_cover=smoothstep(.28,.68,snow*(kind==0?.39:.81)+.23*grain_at(p*.98));
     if(kind>0)snow_cover*=1.-.39*slab_joint;
     far_tint=mix(far_tint,vec3(.67,.72,.8)*.79*(1.-.34*wet),snow_cover);
   }
  }
 }
 if(kind>=0 && distant>=1.){
   ALBEDO=far_tint*1.19*sunlight;
   ROUGHNESS=.78;
   EMISSION=vec3(.028,.032,.045)*night+vec3(.026,.029,.032);
 }else{
 vec3 n=texture(nor_gl,uv).rgb;
 float rough=texture(Rough,uv).r;
 float l=dot(diffuse,vec3(.28,.61,.11));
 float fade=1.-smoothstep(8.,23.,range40);
 float chips=0.;
 if(fade>0.)chips=grain_at(p*48.)*.46+grain_at(p*16.)*.29+grain_at(p*5.)*.18;
 chips*=fade;
 float cracked=0.;
 if(fade>0. || kind==0 || mode==5) cracked=snoise(p*.54)+.29*grain_at(p*2.8)+.08*chips;
 float flaw=fade>0.?fade*stripe(cracked,.018)*smoothstep(.03,.38,snoise(p*.93)):0.;
 float yellow=kind==-2?1.:0.;
 float mark=kind<0?smoothstep(-.46,-.06,chips+min(l,.23)-flaw*.6):0.;
 float grit=clamp(.032+l*.58,.035,.23);
 // Slabs and curbs replace the road finish completely. Only wet slabs
 // use the manhole mask, which still controls puddles and the tide line.
 vec3 base=vec3(0.);
 float iron=0.;
 if(kind<=0 || wet>0.){
   vec2 m=p-vec2(6.91,7.45);
   float d=length(m);
   iron=stripe(d,.431);
#if SURFACE_KIND == 0
   if(kind<=0){
     base=mix(vec3(grit)*vec3(.87,.936,1.02),diffuse,.24)*.78;
     base*=1.-flaw*.78;
     vec3 paint=mix(vec3(.78,.74,.66),vec3(1.,.51,.021),yellow);
     base=mix(base,paint*(.8+chips*.22),mark*.91);
     float rim=stripe(d-.405,.018)+stripe(d-.345,.012);
     float stud=stripe(fract((m.x+m.y)*14.)-.5,.13)*stripe(fract((m.y-m.x)*14.)-.5,.29);
     base=mix(base,vec3(.061,.05,.044)*(.61+stud*.7+rim*1.7+chips*.31),iron);
   }
#endif
 }
 // Wheel paths, darker tar repairs and faded mineral patches.
 float track=min(abs(fract((p.x-.5)/3.12)-.5),abs(fract((p.y-.7)/3.12)-.5));
 float tire=kind==0?(1.-smoothstep(.024,.085,abs(track-.19)))*smoothstep(.04,.42,snoise(p*.122)):0.;
 float patch=(kind==0||snow>.001)?smoothstep(.41,.49,snoise(p*.215)+.115*grain_at(p*2.4)):0.;
 float repair=1.-smoothstep(.008,.026,abs(cracked-.41));
#if SURFACE_KIND == 0
 if(kind==0){
  base*=1.-.22*patch-.155*tire-.37*repair*patch;
  rough=clamp(rough-.23*tire-.26*patch,.05,1.);
 }
 if(kind==0 && range40<215.){
  vec2 q=ground;
  float near=1.-smoothstep(85.,215.,range40);
  float aa=clamp(length(fwidth(q))*.45,.009,.17);
  ivec2 cell=ivec2(floor((q-lane_origin)/32.));
  if(all(greaterThanEqual(cell,ivec2(0))) && all(lessThan(cell,ivec2(20)))){
   ivec2 head=ivec2(0,int(texelFetch(lane_map,ivec2(cell.x*25,cell.y),0).x));
   float white=0.;float amber=0.;
   for(int j=0;j<head.y;j++){
    int k=cell.x*25+1+2*j;
    vec4 ends=texelFetch(lane_map,ivec2(k,cell.y),0);
    vec2 axis=ends.zw;
    vec2 stripe_data=texelFetch(lane_map,ivec2(k+1,cell.y),0).xy;
    float len=stripe_data.y;
    if(len<=0.)continue;
    vec2 rel=q-ends.xy;
    float along=dot(rel,axis);
    if(along<0.||along>len)continue;
    float x=abs(dot(rel,vec2(-axis.y,axis.x)));
    float count=stripe_data.x;
    if(count>90.){
     if(x>1.805+aa)continue;
     float stripe=abs(fract(along/.93)-.5);
     float bar=1.-smoothstep(.26-aa,.26+aa,stripe);
     float boundary=1.-smoothstep(.075-aa,.075+aa,abs(x-1.73));
     white=max(white,max(boundary,bar*(1.-smoothstep(1.4-aa,1.4+aa,x))));
     continue;
    }
    if(count<0.)amber=max(amber,1.-smoothstep(.077-aa,.077+aa,abs(x-.145)));
    float side=abs(count)*.5;
    if(x>=3.14*side)continue;
    float band=round(x/3.14+side)-side;
    if(band>=side||(band==0.&&count<0.)||mod(along,7.)>3.)continue;
    white=max(white,1.-smoothstep(.078-aa,.078+aa,abs(x-3.14*band)));
   }
   float wear=clamp(.73+.19*(n.y*2.-1.)+.14*patch,.18,.92)*near;
   base=mix(base,vec3(.73,.71,.61),white*wear);
   base=mix(base,vec3(.96,.58,.053),amber*wear);
  }

 }
#endif
 float basin=0.,water=0.,film=0.,tide=0.;
 if(wet>0.){
 if(wet>.001&&kind!=2)basin=snoise(p*vec2(.64,.98)+vec2(12.,4.))*.51+.21*grain_at(p*2.35)+.06*grain_at(p*6.)+.038*chips;
 water=smoothstep(.76-wet*.96-.22*(1.-fade),.84-wet*.96+.22*(1.-fade),basin)*smoothstep(0.,.25,wet)*(1.-iron);
 water*=.36+.64*fade;
 if(kind==0)water*=1.-.31*tire;
 film=smoothstep(.08,.96,wet);
 tide=(1.-smoothstep(.01,.08,abs(basin-(.79-wet*.96))))*wet;
 
 if(wet>.08){
 float pool=max(1.-smoothstep(.14,1.,length((p-vec2(11.83,8.24))*vec2(.55,1.7))),1.-smoothstep(.12,1.,length((p-vec2(-7.72,11.51))*vec2(1.65,.57))));
 water=max(water,pool*smoothstep(.08,.68,wet));
 }
 }
 if(kind>0){
  base=slab_color(p,diffuse,slab_joint,flaw);
  water*=kind==1?.51:0.;
  iron=0.;mark=1.;
 }
 float graphic=mode==1?.42:mode==5?.52:mode==6?.59:mode==4?.76:mode==7?.53:1.;
 if(mode==1||mode==4||mode==5||mode==6||mode==7){
  base=mix(base,vec3(floor(grit*14.)/14.+.029)*vec3(.84,.88,1.),.49*(1.-mark)*(1.-iron));
  if(mode==5)base*=mix(vec3(.62,.39,.79),vec3(1.4,.68,.44),smoothstep(-.25,.36,cracked));
  if(mode==4)base*=vec3(.89,.95,1.07);
  if(mode==6)base*=vec3(.55,.8,.84);
  if(mode==7)base*=vec3(1.17,.81,1.12);
  base*=1.-.45*stripe(basin-(.80-wet*.96),.019)*wet;
 }

 float shade_weight=1.-smoothstep(40.,86.,range40);
 if(shade_weight>0.)base*=mix(1.,canyon_shade(vec3(ground.x,.06,ground.y),vec3(0.,1.,0.)),shade_weight);
 float dust=0.;
 if(snow>.001){
   dust=smoothstep(.28,.68,snow*(kind==0?.39:.81)+.23*patch+.23*snoise(p*.56)+(n.x-.5)*.18);
   dust*=kind>0?(1.-.39*slab_joint):(1.-.78*tire)*(1.-mark);
   base=mix(base,vec3(.67,.72,.8)*(.68+.21*rough+.09*chips),dust);
 }
 ALBEDO=base*1.19*(1.-.34*wet-.36*water-.085*tide);
 ROUGHNESS=mix(clamp(.5+.43*rough-.38*wet,.21,.97),.044+.19*(1.-graphic),water);
 ROUGHNESS=mix(ROUGHNESS,.92,dust);
 METALLIC=iron*.64;
 SPECULAR=.41+.36*graphic*water+.055*film;
 if(water>.001)n.xy+=vec2(grain_at(p*vec2(3.,7.)),grain_at(p*vec2(6.,3.)))*.024*water;
 EMISSION=vec3(.028,.032,.045)*night+vec3(.026,.029,.032);
#if SURFACE_KIND != 2
 if(rays && enable_city_bounce && water>.07 && range40<40. && kind<=1){
  vec3 origin=vec3(ground.x,.06,ground.y);
  vec3 reflected=reflect(normalize(origin-CAMERA_POSITION_WORLD),normalize(vec3((n.x-.5)*.038,1.,(n.y-.5)*.038)));
  vec3 city=city_bounce(origin,reflected,sky_bounce(reflected));
  city+=key_tint*pow(max(0.,dot(reflected,key_dir)),150.)*.85;
  float fresnel=.23+.53*pow(1.-clamp(reflected.y,0.,1.),3.);
  EMISSION+=city*fresnel*water*mix(.56,1.,graphic)*(1.-smoothstep(16.,40.,range40));
 }
#endif
 // The street mesh has no vertex tangents. Derive its frame from the tile bearing.
 vec3 grain=vec3(n.x-.5,0.,n.y-.5);
 grain.xz=mat2(vec2(cs,sn),vec2(-sn,cs))*grain.xz;
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*grain*
 mix((kind>0?.43:.78)*graphic,.017,water)*(.18+.82*fade));
 if(distant>0. && kind>=0){
   ALBEDO=mix(ALBEDO,far_tint*1.19,distant);
   ROUGHNESS=mix(ROUGHNESS,.78,distant);
   METALLIC*=1.-distant;
   SPECULAR=mix(SPECULAR,.5,distant);
 }
 ALBEDO*=sunlight;
 }
}
