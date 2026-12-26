// Camera-local, one metre per texel. Outside the streamed field, use sky lighting.
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform bool rays;
uniform sampler2D actors30:filter_nearest,repeat_disable;
uniform vec2 actor_y31;
uniform vec2 actor_corner=vec2(-90000.);
// The narrow phase tests a ray against an ellipsoid, including rays
// starting above or below a vehicle. Samples in the origin body are ignored.
vec3 actor_return(vec3 p,vec3 dir,vec2 cell,float until){
 vec4 obj=texelFetch(actors30,ivec2(cell),0);
 float packed_type=round(obj.a*255.);
 float actor_type=mod(packed_type,16.);
 if(actor_type<1.)return vec3(-1.);
 vec2 center=actor_corner+2.*(mod(floor(cell),vec2(64.))+obj.rg);
 vec3 scale=actor_type<4.?vec3(2.9,1.08,2.9):vec3(.92,1.25,.92);
 if(actor_type>=10.)scale=vec3(actor_type>11.?.16:(actor_type>10.?.52:.8));
 float elevation=obj.b*127.5+floor(packed_type/16.)*128.-.15;
 vec3 rel=(p-vec3(center.x,elevation,center.y))*scale;
 vec3 v=dir*scale;
 float b=dot(rel,v),c=dot(rel,rel)-1.,a=dot(v,v);
 float disc=b*b-a*c;
 if(disc<=0.||c<=0.)return vec3(-1.);
 float t=(-b-sqrt(disc))/a;
 if(t<.3||t>until)return vec3(-1.);
 vec3 hit=rel+t*v;
 vec3 paint=actor_type==3.?vec3(.46,.027,.04):mix(vec3(.04,.074,.122),vec3(.53,.39,.24),fract(actor_type*.618));
 if(actor_type>=4.&&hit.y>.22)paint=mix(paint,horizon,.55);
 return paint*(.63+.27*hit.y)*(1.-.68*night);
}
uniform bool enable_city_bounce=true;
uniform vec2 field_origin;
uniform sampler2D triangles31:filter_nearest,repeat_disable;
uniform bool grid_ready=false;
vec4 triangle_word(int k){
 return texelFetch(triangles31,ivec2(k&255,k>>8),0);
}
// Test the surface plane first. Fetch barycentric equations only for
// candidates inside this segment and closer than the current hit.
vec3 mesh_hit(vec3 p,vec3 d,float lo,float hi){
 vec3 o=p-vec3(field_origin.x+128.,0.,field_origin.y+128.);
 vec2 bin=floor((o.xz+(.5*(lo+hi))*d.xz)*.25);
 if(!grid_ready||any(lessThan(bin,vec2(0.)))||any(greaterThanEqual(bin,vec2(64.))))return vec3(-1.);
 vec4 header=triangle_word(int(bin.x)+64*int(bin.y));
 if(header.y==0. || p.y+min(d.y*(lo-.8),d.y*(hi+.8))>header.w+.05)return vec3(-1.);
 if(p.y+min(d.y*lo,d.y*hi)>1.8)header.y=header.z;
 vec3 result=vec3(hi+.8,-1.,0.);
 int first=int(header.x);
 int end=first+int(header.y);
 vec4 ids=vec4(0.);
 for(int k=first;k<end;k++){
  if(k==first||(k&3)==0)ids=triangle_word(k>>2);
  int packed_id=int(ids[k&3]);
  int id=packed_id&65535;
  vec4 plane=triangle_word(id);
  float scale=dot(d,plane.xyz);
  if(abs(scale)<.00001)continue;
  float dist=-(dot(o,plane.xyz)+plane.w)/scale;
  if(dist<=max(.12,lo-.8)||dist>=result.x)continue;
  vec4 point=vec4(o+d*dist,1.);
  float u=dot(triangle_word(id+1),point);
  if(u<0.||u>1.)continue;
  float v=dot(triangle_word(id+2),point);
  if(v>=0.&&u+v<=1.)result=vec3(dist,float((packed_id>>16)&7),abs(plane.y));
 }
 return result;
}

float cover_at(vec2 uv, float y){
 return smoothstep(.28,6.,textureLod(heights,uv,0.).r-y);
}
float canyon_shade(vec3 pos, vec3 normal){
 vec2 uv=(pos.xz-field_origin+.5)/512.;
 if(!rays||max(abs(uv.x-.5),abs(uv.y-.5))>.47)return 1.;
 // Sample a hemisphere facing away from the surface to avoid self-occlusion.
 uv+=normal.xz*(4./512.);
 vec2 t=abs(normal.y)>.82?vec2(1.,0.):vec2(normal.z,-normal.x);
 vec2 b=vec2(-t.y,t.x);
 float y=pos.y+.18;
 float weight=cover_at(uv+t*.006,y)+cover_at(uv-t*.006,y)
             +cover_at(uv+b*.005,y)+cover_at(uv-b*.005,y);
 return 1.-weight*.071;
}
vec3 sky_bounce(vec3 dir){
 vec3 air=mix(horizon,zenith,smoothstep(-.06,.72,dir.y));
 return mix(vec3(.052,.067,.09)+horizon*.1,air,smoothstep(-.46,.08,dir.y));
}
// Project the reflected world ray through the local building-height envelope.
// A hit's position and height drive the simplified reflected facade and night lights.
vec3 city_bounce(vec3 p,vec3 dir,vec3 fallback){
 vec2 origin=(p.xz-field_origin+.5)/512.;
 if(!enable_city_bounce||!rays||max(abs(origin.x-.5),abs(origin.y-.5))>.48)return fallback;
 vec2 step_uv=dir.xz*(1./512.);
 float prev=0.,t=1.8,h=0.;
 float safe40=(.498-max(abs(origin.x-.5),abs(origin.y-.5)))*512.;
 float end_y=p.y+dir.y*50.;
 bool near_actor=min(end_y,p.y)<=actor_y31.y && max(end_y,p.y)>=actor_y31.x;
 for(int i=0;i<14;i++){
  vec2 uv=origin+step_uv*t;
  float y=p.y+dir.y*t;
  if(t>=safe40 && max(abs(uv.x-.5),abs(uv.y-.5))>.499)return fallback;
  if(y<-.6){
   float ground_t=-p.y/min(-.0001,dir.y);
   vec3 road=mesh_hit(p,dir,max(0.,ground_t-1.),ground_t+1.);
   vec3 color=vec3(.029,.04,.061);
   if(road.y==2.||road.y==3.)color=vec3(.17,.16,.15);
   if(road.y==4.)color=vec3(.045,.104,.038);
   return mix(color,horizon,.055);
  }
  h=textureLod(heights,uv,0.).r;
  if(h>max(1.,y))break;
  if(h<0.){
    vec2 span=vec2(floor(-h/256.),mod(-h,256.));
    if(span.y>0. && y>=span.x-.8 && y<=span.y+.6)
      {
       vec3 deck=mesh_hit(p,dir,prev,t);
       float light=deck.y==5.?.12+.14*deck.z:.17;
       return mix(vec3(.096,.134,.18),horizon,light)*(1.-.6*night);
      }
  }
  if(near_actor && t<48. && y<2048.){
    vec2 cell=(p.xz+dir.xz*t-actor_corner)*.5;
    if(max(abs(cell.x-32.),abs(cell.y-32.))<32.){
      if(y>=32.)cell.y+=64.;
      vec3 obj=actor_return(p,dir,cell,t+1.6);
      if(obj.r>=0.)return obj;
    }
  }
  if(i==13)return fallback;
  prev=t;
  t=t*1.23+1.93;
 }
   float lo=prev,hi=t;
   for(int j=0;j<3;j++){
    float m=(lo+hi)*.5;
    float ht=textureLod(heights,origin+step_uv*m,0.).r;
    if(ht>max(1.,p.y+dir.y*m)){hi=m;h=ht;}else{lo=m;}
   }
   vec3 face=mesh_hit(p,dir,lo,hi);
   if(face.y>=0.)hi=face.x;
   else{
    for(int j=0;j<2;j++){
     float m=(lo+hi)*.5;
     float ht=textureLod(heights,origin+step_uv*m,0.).r;
     if(ht>max(1.,p.y+dir.y*m)){hi=m;h=ht;}else{lo=m;}
    }
   }
   vec3 hit=p+dir*hi;
   float horizontal=abs(dir.x)>abs(dir.z)?hit.z:hit.x;
   vec2 cell=vec2(horizontal*.35714,hit.y*.29762);
   vec2 frame=abs(fract(cell)-.5);
   float glass=1.-smoothstep(.215,.345,max(frame.x,frame.y));
   float shade=clamp(.35+.65*hit.y/h,.26,1.);
   vec3 wall_color=mix(vec3(.38,.28,.22),vec3(.26,.32,.41),fract(h*.166));
   vec3 reflected=mix(wall_color*(1.24+.39*horizon),horizon*.12+vec3(.026,.044,.071),glass);
   reflected+=vec3(.105,.096,.081)*smoothstep(.90,.96,fract(cell.y));
   reflected*=.78+.22*smoothstep(.02,.17,fract(cell.y));
   reflected*=shade*mix(vec3(1.),vec3(.44,.51,.68),night);
   if(night>0.){
   float light=fract(dot(floor(cell),vec2(.41853,.13819))+h*.197);
   reflected+=vec3(.57,.39,.21)*night*glass*smoothstep(.715,.79,light);
   }
   return mix(reflected,fallback,.19+.33*smoothstep(35.,133.,hi));
}
