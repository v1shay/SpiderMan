// Compatibility renderer, reversed depth in [-1,1] clip space.
// Reuse the print pass's opaque color and depth. Keep world rays on a miss.
uniform bool water_trace=true;
uniform sampler2D lake_mask:filter_linear,repeat_disable;
vec3 trace_surface(vec3 base,vec2 st,float depth,mat4 invp,mat4 projection,mat4 camera,float clock_time){
 if(!water_trace||depth<.000001)return base;
 vec4 eye=invp*vec4(st*2.-1.,depth*2.-1.,1.);
 vec3 origin=eye.xyz/eye.w;
 vec3 up=vec3(camera[0].y,camera[1].y,camera[2].y);
 float level=dot(up,origin)+camera[3].y;
 if(origin.z< -240.)return base;
 bool lake=abs(level+.45)>.025;
 if(lake && abs(level+.212)>.016)return base;
 vec2 pos=(camera*vec4(origin,1.)).xz;
 if(lake){
  vec2 lake_uv=(pos+vec2(26734.99724,22438.90275))/vec2(47372.720407,47916.789496);
  if(textureLod(lake_mask,lake_uv,0.).r<.6)return base;
 }

 vec3 wave=vec3(.014*sin(pos.x*1.8+clock_time),1.,.012*cos(pos.y*2.4-clock_time));
 vec3 incoming=normalize(origin);
 vec3 ray=reflect(incoming,normalize(wave*mat3(camera)));
 if(dot(up,ray)<=.01)return base;
 vec4 a=projection*vec4(origin,1.);
 vec4 b=projection*vec4(ray,0.);
 float lo=0.;
 float hi=.48;
 for(int i=0;i<18;i++){
  vec4 clip=a+b*hi;
  if(clip.w<=.01)break;
  vec3 q=clip.xyz/clip.w*.5+.5;
  if(max(abs(q.x-.5),abs(q.y-.5))>=.5)break;
  float d=textureLod(zmap,q.xy,0.).r;
  if(d>q.z){
   for(int j=0;j<5;j++){
    float mid=(lo+hi)*.5;
    vec4 probe=a+b*mid;
    vec3 at=probe.xyz/probe.w*.5+.5;
    float probe_depth=textureLod(zmap,at.xy,0.).r;
    if(probe_depth>at.z){hi=mid;d=probe_depth;}else lo=mid;
   }
   vec4 hit=a+b*hi;
   vec2 uv=hit.xy/hit.w*.5+.5;
   vec4 scene=invp*vec4(uv*2.-1.,d*2.-1.,1.);
   float error=abs(hit.w+scene.z/scene.w);
   float weight=(1.-smoothstep(.43,.5,max(abs(uv.x-.5),abs(uv.y-.5))))*
     (1.-smoothstep(.18,.55+hi*.017,error))*smoothstep(.12,.8,hi*dot(ray,up));
   if(weight<=0.)return base;
   return mix(base,textureLod(frame,uv,0.).rgb,weight*(.24+.51*pow(1.-clamp(-dot(incoming,up),0.,1.),3.)));
  }
  lo=hi;hi=hi*1.33+.37;
 }
 return base;
}
