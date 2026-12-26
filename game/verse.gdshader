shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;
uniform sampler2D frame:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D zmap:hint_depth_texture,filter_nearest,repeat_disable;
uniform bool print_grain=true;
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
float tone(vec3 c){return dot(c,vec3(.28,.60,.12));}
float slash(float t){return 1.-smoothstep(.045,.19,abs(fract(t)-.5));}
#include "res://trace29.gdshaderinc"
void fragment(){
 vec2 u=SCREEN_UV;
 float z=texture(zmap,u).r;
 vec3 raw=texture(frame,u).rgb;
 vec3 c=sqrt(max(raw,vec3(0.)));
 float l=tone(c);
 float dz42=fwidth(z);
 float dl42=fwidth(l);
 if(z<.000001){
  ALBEDO=raw;
 }else{
 vec2 p=FRAGCOORD.xy;
 float paper=fract(52.982*fract(dot(floor(p),vec2(.06711,.005837))))-.5;
 float focus=1.-smoothstep(.00058,.00264,z);
 vec2 dx=vec2(1.18+focus*2.6,0.)/VIEWPORT_SIZE;
 vec2 dy=vec2(0.,1.4)/VIEWPORT_SIZE;
 float a=tone(textureLod(frame,u+dx,0.).rgb);
 float b=tone(textureLod(frame,u-dx,0.).rgb);
 float split=(a-b)/max(.37,2.*l);
 float border=max(abs(textureLod(zmap,u+dx,0.).r-z),abs(textureLod(zmap,u-dy,0.).r-z));
 float contour=smoothstep(.025,.105,max(border,dz42)/max(z,.00001));
 float etch=smoothstep(.045,.20,max(dl42,abs(split)*.48));
 float shade=1.-smoothstep(.17,.52,l);
 float hatch=slash((p.x+.72*p.y)/6.8)*shade+slash((p.x-.84*p.y)/8.3)*shade*shade*.54;
 vec2 q=fract(vec2(p.x+p.y,p.y-p.x)/8.)-.5;
 float tint=(1.-smoothstep(.08,.18,length(q)-.33*shade))*smoothstep(.14,.42,l);
 // Retain the material's hue. Target ink shadows and highlights separately.
 vec3 cool=vec3(.19,.23,.42)+l*vec3(.17,.47,.58);
 vec3 warm=vec3(.35,.16,.26)+l*vec3(.82,.57,.35);
 vec3 accent=mix(cool,warm,smoothstep(-.16,.16,c.r-c.b));
 vec3 col=mix(c*vec3(1.07,1.08,1.13),accent,.32);
 col+=shade*vec3(.075,.092,.115);
 col=mix(col,vec3(.52,.55,.76),focus*.22);
 col+=mix(vec3(0.,.75,.97),vec3(1.,.018,.36),step(0.,split))*abs(split)*(.4+focus);
 col=mix(col,vec3(.065,.052,.13),clamp(.21*hatch+.23*tint+.8*contour+.48*etch,0.,.91)*(1.-focus*.48));
 if(print_grain)col+=.021*paper;
 vec3 color=mix(col*col,raw,.14);
 float value=tone(color);
 color=mix(color,vec3(value),.15)+vec3(.049,.074,.093)*(1.-smoothstep(.04,.4,value));
 ALBEDO=color;
 ALBEDO=trace_surface(ALBEDO,u,z,INV_PROJECTION_MATRIX,PROJECTION_MATRIX,INV_VIEW_MATRIX,TIME);
 }
}
