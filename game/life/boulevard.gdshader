shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float city_clock;
uniform vec3 near_limits=vec3(101.,188.,165.);
uniform float night_weight;
uniform vec3 sky_tint;
uniform vec2 conditions;
const vec3 colors[32]=vec3[32](vec3(0.94902,0.93333,0.91373),vec3(0.90588,0.94510,0.98039),vec3(0.86275,0.87059,0.85490),vec3(0.78431,0.86667,0.89804),vec3(0.79216,0.90196,0.94902),vec3(0.80000,0.79608,0.77647),vec3(0.65490,0.75686,0.83137),vec3(0.70980,0.67451,0.63529),vec3(0.58431,0.67843,0.74510),vec3(0.41176,0.53725,0.62353),vec3(0.36078,0.40784,0.45490),vec3(0.31373,0.34118,0.39608),vec3(0.19216,0.23922,0.29412),vec3(0.15294,0.16863,0.20000),vec3(0.19216,0.19216,0.18824),vec3(0.14118,0.20392,0.28627),vec3(0.21961,0.41176,0.61569),vec3(0.12549,0.33725,0.62745),vec3(0.22353,0.43529,0.74118),vec3(0.21569,0.33333,0.47451),vec3(0.12157,0.47059,0.52157),vec3(0.30196,0.55294,0.47451),vec3(0.30588,0.46275,0.38039),vec3(0.57255,0.61176,0.40784),vec3(0.79608,0.72157,0.58824),vec3(0.82353,0.67451,0.50980),vec3(0.66667,0.44314,0.34118),vec3(0.59216,0.23922,0.23922),vec3(0.73725,0.22353,0.20000),vec3(0.91373,0.32549,0.25098),vec3(0.78824,0.46667,0.20000),vec3(0.45098,0.30588,0.50980));
const vec3 sizes[13]=vec3[13](vec3(1.7451,1.4847,4.8470),vec3(1.9780,2.3312,4.7289),vec3(1.9780,2.1936,4.8470),vec3(1.9048,2.2563,4.8470),vec3(1.9780,1.4642,4.6959),vec3(1.9780,1.4942,4.8470),vec3(1.8397,1.2764,4.8470),vec3(1.9780,1.7948,4.8470),vec3(1.9780,1.5368,4.8470),vec3(1.9780,1.4522,4.6758),vec3(1.9780,1.3854,4.1798),vec3(1.8638,1.2902,4.6248),vec3(1.9780,1.6951,4.2357));
varying vec3 paint;
varying flat float person;
varying vec3 shape;
void vertex(){
 vec4 data=INSTANCE_CUSTOM;
 bool human=data.w<0.;
 person=human?1.:0.;
 shape=VERTEX;
 vec3 unit=VERTEX;
 float span=data.x;
 int code=int(round(abs(data.w)));
 float meters=length(MODEL_MATRIX[3].xyz-CAMERA_POSITION_WORLD);
 if(meters>1080.+span || meters+span<(min(near_limits.x,min(near_limits.y,near_limits.z))-10.)){
   VERTEX=vec3(0.);paint=vec3(0.);
 }else{
 float travel=0.;
 if(human){
    float step_at=fract(data.z+city_clock*data.y/max(1.,span*2.));
    travel=.35+abs(2.*step_at-1.)*(span-.7);
    unit.x=unit.x*.338+(step_at<.5?-.25:.25);
    unit.z*=.196;
    unit.y*=1.92+.05*sin(city_clock*10.+data.z*30.);
    paint=colors[code%32];
 }else{
    int car=clamp((code%512)/32,0,12);
    vec3 dims=sizes[car];
    if(data.y>0.){
       int group=code/512-1;
       float phase=float(group/2)*9.+float(group%2)*20.;
       float signal=mod(city_clock+phase,40.);
       float clock=group<0?city_clock:floor((city_clock+phase)/40.)*16.+min(signal,16.);
       travel=3.+fract(data.z+clock*data.y/span)*(span-6.);
    }
    if((car==1 || car==2 || car==3 || car==7) && unit.y>.8)unit.z=unit.z*1.38+.16;
    unit*=dims*vec3(.5,1.,.5);
    paint=car<2?vec3(.96,.61,.045):colors[code%32];
 }
 unit.z-=travel;
 vec3 point=(MODEL_MATRIX*vec4(unit,1.)).xyz;
 float dist=length(point-CAMERA_POSITION_WORLD);
 float start=(human?near_limits.x:(span>0.?near_limits.y:near_limits.z))-5.;
 float scale=smoothstep(start-5.,start+5.,dist)*(1.-smoothstep(910.,1040.,dist));
 VERTEX=(unit+vec3(0.,0.,travel))*scale-vec3(0.,0.,travel);
 }
}
void fragment(){
 vec3 c=paint;
 if(person>.5){
   if(shape.y<.5)c*=.28;
   if(shape.y>.845)c=vec3(.71,.47,.32);
 }else{
   if(shape.y<.14)c*=.21;
   if(shape.y>.55 && shape.y<.96)c=mix(vec3(.14,.23,.32),sky_tint,.42);
   if(shape.y>=.96)c=mix(mix(c,sky_tint,conditions.x*.28),vec3(.76,.83,.92),conditions.y*.8);
   if(abs(shape.z)>.86 && abs(shape.x)>.55 && shape.y>.23 && shape.y<.45)c=mix(c,shape.z>0.?vec3(1.,.09,.035):vec3(1.,.91,.65),night_weight);
 }
 ALBEDO=c*mix(vec3(.77,.79,.83),vec3(.48,.56,.73),night_weight)+sky_tint*c*.105;
}
