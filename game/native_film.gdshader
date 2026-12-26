shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;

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
 vec3 c=read_at(u,0.);
 vec3 neighbors=(textureLod(frame,u+vec2(.7,.7)/VIEWPORT_SIZE,0.).rgb+textureLod(frame,u-vec2(.7,.7)/VIEWPORT_SIZE,0.).rgb)*.5;
 vec3 soft=sqrt(max(neighbors,vec3(0.)));

 float l=lum(c);
 vec3 col;
  col=max(vec3(.01),c*1.02+(c-soft)*.14);
  col+=smoothstep(.32,.78,l)*vec3(.076,.046,.019)+vec3(.0,.01,.037)*(1.-smoothstep(.1,.4,l));
 col=max(col,vec3(0.));
 vec3 developed=col*col;
 float toe=1.-smoothstep(.0,.23,lum(developed));
 vec3 printColor=mix(developed,c*c,.12);
 ALBEDO=printColor+toe*(vec3(.035,.046,.067)+.17*c);
 ALBEDO=trace_surface(ALBEDO,u,z,INV_PROJECTION_MATRIX,PROJECTION_MATRIX,INV_VIEW_MATRIX,TIME);
}
