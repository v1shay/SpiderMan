shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_opaque;
uniform sampler2D district : filter_nearest, repeat_disable;
uniform mat4 to_snapshot;
uniform vec2 slope;
vec2 project_uv(vec3 v){
 return .5+vec2(.5,-.5)*v.xy/(-v.z*slope);
}
vec3 read_range(vec2 uv){
 return textureLod(district,vec2(fract(.75+.5*uv.x),uv.y),0.).rgb;
}
void vertex(){POSITION=vec4(VERTEX.xy,0.,1.);}
void fragment(){
 vec4 local=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,1.,1.);
 vec3 ray=mat3(to_snapshot)*(local.xyz/-local.z);
 vec2 uv=project_uv(ray);
 vec3 packed=read_range(uv);
 float d=dot(packed.rg,vec2(2040.,8.));
 vec3 shift=to_snapshot[3].xyz;
 if(dot(shift,shift)>.000001){
  vec3 point=shift+ray*((max(d,260.)+shift.z)/-ray.z);
  uv=project_uv(point);
  packed=read_range(uv);
  d=dot(packed.rg,vec2(2040.,8.));
 }
 if(packed.b<.5||max(abs(uv.x-.5),abs(uv.y-.5))>=.5)discard;
 float range_now=(d+shift.z)/-ray.z;
 vec4 clip=PROJECTION_MATRIX*vec4(0.,0.,-range_now,1.);
 DEPTH=clip.z/clip.w*.5+.5;
 ALBEDO=textureLod(district,vec2(.25+.5*uv.x,uv.y),0.).rgb;
}
