uniform sampler2D distant_height:filter_nearest,repeat_disable;
vec3 water_bounce(vec3 p,vec3 ray,vec3 sky){
 if(!enable_city_bounce)return sky;
 vec3 env=sky;
 if(ray.y<.46){
  bool local_map=textureSize(distant_height,0).x==512;
  float dist=126.;
  for(int i=0;i<20;i++){
   vec3 pt=p+ray*dist;
   vec2 coords=local_map?(pt.xz+vec2(7680.))/8192.:pt.xz/65536.+.5;
   if(local_map && (any(lessThan(coords,vec2(0.))) || any(greaterThanEqual(coords,vec2(1.)))))break;
   float height=textureLod(distant_height,coords,0.).r*255.;
   if(height>max(2.,pt.y)){
    vec2 bay=fract(vec2((pt.x+pt.z)*.29,pt.y*.30));
    float pane=smoothstep(.14,.24,min(bay.x,bay.y));
    vec3 stone=mix(vec3(.18,.103,.079),vec3(.12,.17,.23),fract(height*.146));
    env=mix(stone*(.65+.4*pt.y/height),sky*.32,pane);
    env=mix(env,vec3(.04,.04,.09)+pane*vec3(.16,.096,.04),night);
    env=mix(env,sky,.14+.48*smoothstep(250.,970.,dist));
    break;
   }
   dist+=14.+dist*.081;
  }
 }
 return city_bounce(p,ray,env);
}
