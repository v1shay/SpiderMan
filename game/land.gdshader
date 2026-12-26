shader_type spatial;
render_mode cull_disabled;
uniform vec3 horizon;
uniform vec3 zenith;
uniform float night;
#include "res://field.gdshaderinc"
#include "res://tide.gdshaderinc"
uniform sampler2D soil:filter_linear,repeat_disable;
uniform sampler2D park_lakes:filter_linear,repeat_disable;
uniform sampler2D walk_index:filter_nearest,repeat_disable;
uniform sampler2D walk_tiles:filter_linear,repeat_disable;
uniform sampler2D concrete:source_color,filter_linear_mipmap,repeat_enable;
uniform bool park=false;
varying vec2 q;
void vertex(){q=VERTEX.xz;}
uniform vec2 surface_weather;
void fragment(){
 vec2 uv=(q+vec2(26734.99724,22438.90275))/vec2(47372.720407,47916.789496);
 vec2 cover=texture(soil,uv).rg;
 vec3 grit=texture(concrete,q/5.7).rgb;
 float fleck=dot(grit,vec3(.28,.6,.12));
 vec3 lawn=vec3(.04,.108,.038)*(.63+fleck*2.);
 vec3 base=mix(vec3(.058,.06,.064)+grit*.26,lawn,park?1.:smoothstep(.23,.84,cover.x));
 base=mix(base,vec3(.104,.075,.046)*(.76+fleck),smoothstep(.29,.88,cover.y));
 float lake=0.;
 float rough=.89;
 if(park){
  vec2 cell=uv*vec2(38855.,39301.)/128.;
  vec3 tile=texelFetch(walk_index,ivec2(floor(cell)),0).rgb;
  if(tile.b>.5){
   vec2 coord=(round(tile.rg*255.)*33.+fract(cell)*32.+.5)/vec2(textureSize(walk_tiles,0));
   base=mix(base,vec3(.19,.158,.12)+grit*.26,smoothstep(.12,.62,texture(walk_tiles,coord).r));
  }
  lake=smoothstep(.31,.64,texture(park_lakes,uv).r);
  base=mix(base,vec3(.016,.06,.086)+.01*sin(.4*q.x+2.1*q.y+TIME),lake);
  rough=mix(rough,.18,lake);
  if(lake>.03){
   vec3 viewray=normalize(mat3(INV_VIEW_MATRIX)*VERTEX);
   vec3 ray=reflect(viewray,normalize(vec3(.025*sin(q.x*.71+TIME),1.,.021*cos(q.y*1.3-TIME))));
   float f=pow(1.-clamp(-viewray.y,0.,1.),3.);
   EMISSION=lake*(.16+.72*f)*water_bounce(vec3(q.x,0.,q.y),ray,sky_bounce(ray));
  }
 }
 float wet=surface_weather.x*(1.-lake);
 vec2 joint=abs(fract(q/1.52)-.5);
 float edge=max(joint.x,joint.y);
 float aa=clamp(fwidth(edge),.002,.15);
 float line=smoothstep(.488-aa,.498+aa,edge)*(1.-smoothstep(.03,.15,aa));
 float stone=park?0.:1.-smoothstep(.1,.58,max(cover.x,cover.y));
 float drift=surface_weather.y>.001?texture(concrete,q/13.4+vec2(.28,.71)).g:0.;
 float frost=surface_weather.y*(1.-lake)*(.69+.28*smoothstep(.12,.54,drift+.32*fleck));
 vec3 powder=vec3(.61,.69,.74)*(.78+.27*clamp(fleck,0.,1.));
 base=mix(base*(1.-wet*.24),powder,frost)*(1.-.38*line*stone);
 rough=mix(rough,.26,wet);
 ALBEDO=base;
 NORMAL=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
 SPECULAR=.24+.23*wet;
 ROUGHNESS=rough;
}
