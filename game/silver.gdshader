shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;
#include "res://simplex.gdshaderinc"
uniform sampler2D frame:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D zmap:hint_depth_texture,filter_nearest,repeat_disable;
uniform int mode;
uniform bool print_grain=true;

float slash(float x){return 1.-smoothstep(.045,.19,abs(fract(x)-.5));}
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
vec3 read_at(vec2 uv,float lod){return sqrt(max(textureLod(frame,uv,lod).rgb,vec3(0.)));}
float lum(vec3 v){return dot(v,vec3(.28,.6,.12));}
float dots(vec2 p,float shade){
 vec2 t=fract(vec2(p.x+p.y,p.y-p.x))-.5;
 return 1.-smoothstep(.02+.4*shade,.13+.4*shade,length(t));
}
#include "res://trace29.gdshaderinc"
void fragment(){
 vec2 u=SCREEN_UV;
 float z=texture(zmap,u).r;
 if(z<.000001)discard;
 vec2 p=FRAGCOORD.xy;
 vec2 px=1./VIEWPORT_SIZE;
 float dry=snoise(p*.088);
 vec2 off=px*(1.1+.42*dry);
 vec2 dx=vec2(off.x,0.),dy=vec2(0.,off.y);
 vec3 c=read_at(u,0.);
 float l=lum(c);
 float edge=max(max(abs(z-texture(zmap,u+dx).r),abs(z-texture(zmap,u-dx).r)),
                max(abs(z-texture(zmap,u+dy).r),abs(z-texture(zmap,u-dy).r)))/z;
 float ink=smoothstep(.024,.09,edge);
 vec3 col=c;
  col=mix(vec3(l),c,.47)*vec3(.85,.86,1.)-.035;
  col+=vec3(.143,.097,.056)*smoothstep(.36,.76,l);
  col*=1.-ink*.35;
 col=max(col,vec3(0.));
 vec3 developed=col*col;
 float toe=1.-smoothstep(.0,.23,lum(developed));
 vec3 printColor=mix(developed,c*c,.21);
 ALBEDO=printColor+toe*(vec3(.035,.046,.067)+.17*c);
 ALBEDO=trace_surface(ALBEDO,u,z,INV_PROJECTION_MATRIX,PROJECTION_MATRIX,INV_VIEW_MATRIX,TIME);
}
