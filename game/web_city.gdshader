shader_type spatial;
render_mode cull_disabled;
#include "res://midtown/wall_art.gdshaderinc"
uniform vec3 horizon;
uniform vec3 rider_center;
uniform sampler2D city_panorama:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D mirror_view:filter_linear,repeat_disable;
global uniform vec4 city_mirror_plane;
global uniform float city_mirror_weight;

uniform float night;
uniform float distance_tier=0.;
// The panorama has transparent sky. Keep the animated atmosphere behind it.
vec3 skyline_return(vec3 ray,vec3 sky,float dist){
 float longitude=atan(ray.x,-ray.z+.000001)*.15915494;
 float y=.5-.5*ray.y/max(length(ray.xz),.12);
 vec4 scene=textureLod(city_panorama,vec2(longitude,clamp(y,.008,.992)),clamp(log2(max(1.,dist*.047)),0.,4.));
 float weight=smoothstep(-.04,.15,y)*(1.-smoothstep(.87,1.14,y))*scene.a;
 return mix(sky,scene.rgb*(.54+.44*horizon)*mix(1.,.46,night),weight);
}
uniform vec3 zenith;
uniform vec3 key_tint;
uniform vec3 key_dir;
uniform vec2 weather_mix;
uniform sampler2D winter_grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D cloud_atlas:filter_linear_mipmap,repeat_enable;
uniform vec2 cloud_motion;
#include "res://field.gdshaderinc"
// Nearby facade silhouettes come from the local height texture.
// The separate mirrored rig supplies the moving foreground.
vec3 local_return(vec3 start,vec3 dir,vec3 fallback){
 vec2 uv=(start.xz-field_origin+.5)/512.;
 float t=2.;
 for(int i=0;i<6;i++){
   vec2 sample_uv=uv+dir.xz*(t/512.);
   if(max(abs(sample_uv.x-.5),abs(sample_uv.y-.5))>.499)break;
   float y=start.y+dir.y*t;
   if(y<0.)return mix(vec3(.038,.045,.057),horizon,.07);
   float h=textureLod(heights,sample_uv,0.).r;
   if(h>max(1.,y)){
     vec3 wall=mix(vec3(.34,.24,.17),vec3(.21,.29,.4),fract(h*.166));
     return mix(fallback,wall*(.37+.54*y/h)*(.44+.5*horizon)*(1.-.64*night),.62);
   }
   t=t*1.65+2.;
 }
 return fallback;
}
uniform sampler2D styles : filter_nearest,repeat_disable;
uniform sampler2DArray brick : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2DArray detail_tex : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D page_table : filter_nearest,repeat_disable;
varying flat vec4 selection;
varying flat vec2 pageSlots;
vec3 surface(vec2 uv,float layer,float dist){
 // Reuse original mip chains. Keep the hero's surroundings at full detail.
 float bias=distance_tier*smoothstep(24.,130.,dist)*1.35;
 float slot=layer==selection.x?pageSlots.x:pageSlots.y;
 if(slot>.5){
   // Both texture sets derive from the same facade. Use the smaller mip chain beyond the transition.
   vec2 dx=dFdx(uv)*exp2(bias),dy=dFdy(uv)*exp2(bias);
   float farMix=smoothstep(44.,66.,dist);
   if(farMix>=1.)return textureGrad(brick,vec3(uv,layer),dx,dy).rgb;
   vec3 hi=textureGrad(detail_tex,vec3(uv,slot-1.),dx,dy).rgb;
   if(farMix==0.)return hi;
   return mix(hi,textureGrad(brick,vec3(uv,layer),dx,dy).rgb,farMix);
 }
 return texture(brick,vec3(uv,layer),bias).rgb;
}
varying vec3 p;
varying flat float building;
varying flat vec2 facade_seed;
varying flat float wall;
varying flat vec3 finish40;
varying vec2 bay_grid;
float h(float t){return fract(sin(mod(t,3127.)*17.53)*1347.1);}
void vertex(){
 p=VERTEX; building=floor(UV2.x*.25); facade_seed=vec2(h(building),h(building+17.)); wall=mod(UV2.x,4.);
 float tower40=step(.71,facade_seed.x);
 finish40=vec3(2.+floor(facade_seed.y*3.),mix(2.25+facade_seed.y*1.22,1.86,tower40),3.07+facade_seed.y*.63);
 // The bay count is constant across a wall. Perspective interpolation
 // supplies the same coordinates and derivatives to every fragment.
 float bays=max(1.,floor(UV.y/finish40.y+.5));
 bay_grid=vec2(UV.x/max(UV.y,.1)*bays,p.y/finish40.z);
 int finish=int(UV2.y); selection=vec4(float(finish&255),float((finish>>8)&255),0.,float(finish>>16));
 pageSlots=round(vec2(texelFetch(page_table,ivec2(int(selection.x),0),0).r,texelFetch(page_table,ivec2(int(selection.y),0),0).r)*255.);
}
void fragment(){
 vec3 n=normalize(cross(dFdx(p),dFdy(p)));
 if(dot(n,CAMERA_POSITION_WORLD-p)<0.)n=-n;
 float r=facade_seed.x;
 vec3 c;
 float distance39=length(VERTEX);
 float near_weight=1.-smoothstep(39.-distance_tier*12.,97.-distance_tier*31.,distance39);
 // Wet roofs and windows never overlap. Share one compiled reflection
 // traversal, retaining the original per-surface origin and response.
 vec3 bounce=vec3(0.);
 vec3 ray=vec3(0.),sky=vec3(0.),tint=vec3(0.),glint=vec3(0.);
 float gain=0.,open_blinds=0.,roof_gain=0.;
 bool trace=false;
 vec3 interiorGlow=vec3(0.);
 float deposit=0.;float pane=0.;vec2 grid=vec2(0.);
 if(wall==2.&&abs(n.y)<.82){
   c=surface(vec2(UV.x,p.y)/(3.45+r*.74),selection.x,distance39);
   float tower=step(.71,r);
   float rhythm=facade_seed.y;
   vec2 uv=bay_grid;
   vec2 q=fract(uv);
   vec2 cell=abs(q-.5);
   vec2 edge=mix(vec2(.21+.16*rhythm,.275+.056*r),vec2(.461,.394),tower);
   vec2 aa=max(fwidth(uv)*.55,vec2(.001));
   float pilaster=step(mod(floor(uv.x),finish40.x),.1)*(1.-tower);
   edge.x-=.054*pilaster;
   c*=1.-pilaster*.115;
   vec2 coverage=1.-smoothstep(edge-aa,edge+aa,cell);
   float glass=coverage.x*coverage.y;grid=uv;
   if(weather_mix.y>.001){
     // Project each ledge from the same bay and trim as its glass.
     float sill=abs(q.y-.5+edge.y+.048);
     float band=1.-smoothstep(max(.0,.02-aa.y),.045+aa.y,sill);
     float width=1.-smoothstep(edge.x+.029,edge.x+.05+aa.x,cell.x);
     deposit=weather_mix.y*.83*band*width*(1.-glass)*(1.-smoothstep(.035,.15,aa.y));
   }
   // Once the trim fades completely the glass still reflects the sky,
   // moving clouds and nearby objects, and retains occupied rooms at night.
   float detail=(1.-smoothstep(.04,.32,max(aa.x,aa.y)))*
       (1.-smoothstep(64.-distance_tier*23.,142.-distance_tier*45.,distance39));
   pane=glass;
   c*=mix(vec3(1.06,.92,.86),vec3(.84,.98,1.08),r);
   if(detail>0.){
     vec2 trim=1.-smoothstep(edge+.042-aa,edge+.042+aa,cell);
     float bars=max((1.-smoothstep(.008,.023,cell.x))*step(.45,rhythm),1.-smoothstep(.008,.024,abs(q.y-.64)));
     pane*=1.-bars*detail*.82;
     c*=1.-.37*detail*(trim.x*trim.y-glass);
     c*=1.-.25*detail*smoothstep(.444,.48,cell.y)*step(.36,r);
   }
   if(glass>0.){
   ray=reflect(normalize(p-CAMERA_POSITION_WORLD),n);
   float room=h(dot(floor(uv),vec2(1.,17.))+building);

   float grazing=1.-clamp(dot(ray,n),0.,1.);
   sky=sky_bounce(ray);
   sky=mix(sky,vec3(dot(sky,vec3(.25,.6,.15))),.18);
   if(pane>.03 && near_weight>0. && ray.y>0.){
     float lon=atan(ray.z,ray.x+.000001)/6.2831853+cloud_motion.y/6.2831853;
     vec2 ribbon=vec2(lon,ray.y*.43+.21)+cloud_motion.x*vec2(.0017,.00031)*.73;
     float cloud=textureLod(cloud_atlas,ribbon,1.).r;
     sky=mix(sky,horizon*.78+key_tint*.24,smoothstep(.47,.62,cloud)*.62*near_weight);
   }
   trace=pane>.03 && near_weight>0. && rays && enable_city_bounce;
   tint=mix(vec3(.71,.87,1.),vec3(.99,.91,.79),rhythm);

   float mullion=0.;
   float shades=0.;
   if(detail>0.){
     float bar=1.-smoothstep(.012,.018+aa.x,cell.x);
     float transom=1.-smoothstep(.009,.014+aa.y,abs(q.y-.67));
     mullion=detail*glass*max(bar*step(.41,rhythm),transom*step(.53,r));
     pane*=1.-.85*mullion;
     shades=smoothstep(room*.55+.39,room*.55+.42,q.y)*detail;
   }
   c=mix(c,vec3(.064,.099,.139)*tint*(.88+.51*room+.64*shades),glass);
   c=mix(c,vec3(.047,.055,.068),mullion);
   gain=.66+.15*tower+.19*grazing*grazing;
   open_blinds=1.-.4*shades;
   glint=key_tint*pow(max(0.,dot(ray,key_dir)),145.)*.32;
   if(night>0. && pane>0.){
   float floorseed=h(floor(uv.y)+building);
   float occupied=smoothstep(.75,.81,room+.19*(floorseed-.5));
   vec3 lamp=mix(vec3(.98,.56,.28),vec3(.66,.8,.94),smoothstep(.42,.9,floorseed));
   interiorGlow=pane*night*occupied*lamp*(.17+.28*h(building+room*41.))*(1.+detail*(q.y-.56-.34*shades));
   }
   }
 }else{
   vec3 roof=surface(p.xz/(3.8+r*2.3),selection.y,distance39);
   float lightness=dot(roof,vec3(.299,.587,.114));
   vec3 mineral=mix(roof,vec3(lightness),.33);
   float sheet=h(floor(p.x/3.)+71.*floor(p.z/6.));
   c=mineral*(.32+r*.27)*(.92+sheet*.12);
   // Low horizontal lots can also arrive as part of the building
   // shell. Keep their sampled material visible without roof scoring.
   if(p.y<1. && n.y>.85)c=mix(c,roof*.8+vec3(.11,.105,.098),1.-smoothstep(.3,1.,p.y));
 }
 vec3 view_normal=mat3(VIEW_MATRIX)*n;
 NORMAL=view_normal;
 ROUGHNESS=mix(.79,.15,pane);
 METALLIC=pane*.25;
 EMISSION=interiorGlow;
 if(near_weight>0.)c*=mix(1.,canyon_shade(p,n),near_weight);
 int style=(CAMERA_VISIBLE_LAYERS & 65536u)!=0u ? gate_art:art_id;
 float kind=wall==2.&&abs(n.y)<.82?(selection.w==2.?2.:7.):8.;
 if(style!=3 && style!=8 && style!=9)architecture(style,p,n,view_normal,grid,kind,r,pane,.7,distance39,c,NORMAL,ROUGHNESS,METALLIC,EMISSION);
 if(deposit>0.)c=mix(c,vec3(.71,.78,.84),deposit);
 if(kind==8.){
   float rain=weather_mix.x*smoothstep(.2,.83,n.y);
   float ridge=0.;
   if(p.y>.3 && distance39<145.){
   vec2 seam=abs(fract(p.xz/vec2(2.5,5.))-.5);
   vec2 width=clamp(fwidth(p.xz)/vec2(2.5,5.),vec2(.001),vec2(.16));
   vec2 joint=smoothstep(vec2(.488)-width,vec2(.499)+width,seam)*(1.-smoothstep(vec2(.025),vec2(.13),width));
   ridge=max(joint.x,joint.y)*smoothstep(.3,1.,p.y)*(1.-smoothstep(95.,145.,distance39));
   }
   float grain=dot(c,vec3(.29,.56,.15));
   c*=1.-.24*rain;
   if(weather_mix.y>.001 && n.y>.42){
     float drift=texture(winter_grain,p.xz*.082).r;
     float relief=clamp(grain*3.8+.24,0.,1.);
     float patch=drift*.4+relief*.35+weather_mix.y*.64;
     deposit=smoothstep(.63,1.,patch)*weather_mix.y*smoothstep(.42,.8,n.y);
     c=mix(c,vec3(.65,.72,.81)*(.59+.28*drift+.12*relief),deposit);
   }
   c*=1.-ridge*mix(.39,.11,deposit);
   ROUGHNESS=mix(ROUGHNESS,.25,rain);
   if(rain>.05 && near_weight>0. && rays && enable_city_bounce){
     ray=reflect(normalize(mat3(INV_VIEW_MATRIX)*VERTEX),n);
     sky=sky_bounce(ray);
     roof_gain=rain*near_weight*.21;
     trace=true;
   }
 }
 vec3 reflected=sky;
 vec4 portrait=vec4(0.);
 if(trace){
   vec3 origin=kind==8.?p+n:p+n*1.55;
   vec3 local=(p-rider_center)*vec3(1.,.8,1.);
   float live=1.-smoothstep(3.,8.,length(local));
   reflected=skyline_return(ray,sky,distance39);
   if(live>0.)reflected=mix(reflected,local_return(origin,ray,reflected),live);
   if(kind!=8.){
     reflected=mix(sky,reflected,near_weight);
     if(live>0. && city_mirror_weight>.001 && (CAMERA_VISIBLE_LAYERS & 65536u)==0u){
       vec3 plane=city_mirror_plane.xyz;
       float offset=abs(dot(p,plane)-city_mirror_plane.w);
       float aligned=smoothstep(.97,.999,dot(n,plane))*(1.-smoothstep(.09,.38,offset));
       if(aligned>0.){
         portrait=textureLod(mirror_view,vec2(1.-SCREEN_UV.x,SCREEN_UV.y),0.);
         portrait.a*=aligned*city_mirror_weight*live*pane;
       }
     }
   }
 }
 bounce=kind==8.?roof_gain*reflected:pane*(reflected*tint*gain*open_blinds+glint);
 ROUGHNESS=mix(ROUGHNESS,.92,deposit);
 EMISSION+=vec3(.081,.089,.097)*(1.-pane)*(.5+c)+bounce+mix(horizon,zenith,.42)*c*.14;
 float moon=night*smoothstep(.12,.83,night);
 ALBEDO=c*.78*(1.-moon*mix(.13,.04,pane));
 EMISSION+=interiorGlow*.16+moon*vec3(.032,.046,.074)*(.6+c)*(1.-pane*.66);
 ALBEDO*=1.-portrait.a*.78;
 EMISSION=mix(EMISSION,portrait.rgb*.86,portrait.a);
}
