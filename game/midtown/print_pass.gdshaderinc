#include "res://simplex.gdshaderinc"
#ifdef INK_PAPER
uniform sampler2D frame:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D ink_tile:filter_nearest,repeat_enable;
#else
uniform sampler2D frame:hint_screen_texture,filter_linear_mipmap,repeat_disable;
#endif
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
#ifdef INK_PAPER
 vec3 stock_noise=texture(ink_tile,p/1024.).rgb*2.-1.;
 float paper=print_grain?stock_noise.r:0.;
 float dry=stock_noise.g;
#else
 float paper=!print_grain?0.:mode==3?0.:snoise(p*.38);
 float dry=mode==3?0.:snoise(p*.088);
#endif
 vec2 off=px*(1.1+.42*dry);
 vec2 dx=vec2(off.x,0.),dy=vec2(0.,off.y);
 float edge=0.;
 float stroke=0.;
 vec3 surround=vec3(0.);
 vec3 c=read_at(u,0.);
 float l=lum(c);
 if(mode!=3)for(int i=0;i<4;i++){
  vec2 v=u+(i==0?dx:(i==1?-dx:(i==2?dy:-dy)));
  edge=max(edge,abs(z-texture(zmap,v).r)/z);
  vec3 adjacent=read_at(v,0.);
  surround+=adjacent;
  stroke=max(stroke,abs(lum(adjacent)-l));
 }
 float ink=smoothstep(.024,.09,edge);
 float line=smoothstep(.14,.34,stroke);
 float radius=length(u-.5);
#ifdef INK_PAPER
 // The hatch mask only needs local brightness, already sampled for the outline.
 vec3 soft=surround*.25;
#else
 vec3 soft=read_at(u,2.3);
#endif
 vec3 col=c;
 float contour=0.,etch=0.,hatch=0.,grain=0.;
 vec3 world=vec3(0.);
 if(mode>=4&&mode<=7){
  vec4 vp=INV_PROJECTION_MATRIX*vec4(u*2.-1.,z*2.-1.,1.);
  world=(INV_VIEW_MATRIX*vec4(vp.xyz/vp.w,1.)).xyz;
#ifdef INK_PAPER
  grain=stock_noise.b;
#else
  grain=snoise(p*.019);
#endif
  vec2 jitter=px*vec2(dry+.43*paper,grain+.27*paper);
  float border=0.;
  for(int j=0;j<4;j++){
   vec2 dir=j==0?dx:j==1?-dx:j==2?dy:-dy;
   float sample_z=texture(zmap,u+jitter+dir*(1.95+.68*grain)).r;
   border=max(border,abs(sample_z-z)/z);
  }
  contour=max(ink*.85,smoothstep(.035,.125,border)*smoothstep(-.88,.28,dry+.35*paper));
  etch=smoothstep(.052,.218,stroke+.016*paper)*(.66+.3*grain);
  float shade=1.-smoothstep(.12,.45,lum(soft));
  vec2 q=p+vec2(.65*dry,.8*grain);
  hatch=slash((q.x+.72*q.y)/6.8)*shade+slash((q.x-.84*q.y)/8.3)*shade*shade*.67;
  hatch*=smoothstep(-.64,.3,grain+.22*dry)*(1.-smoothstep(210.,510.,.25/z));
 }
 if(mode==1){
  // Solid spot blacks and clean two-tone fills, with separate outer and interior pens.
  float farfade=smoothstep(115.,510.,.25/z);
  vec3 pen=vec3(.032,.024,.055);
  float silhouette=0.;
  for(int j=0;j<4;j++){
   vec2 dir=j==0?dx:j==1?-dx:j==2?dy:-dy;
   float dz=texture(zmap,u+dir*(2.35+.12*dry),0.).r;
   silhouette=max(silhouette,smoothstep(.03,.115,(z-dz)/z));
  }
  float value=lum(mix(c,soft,.12));
  float cel=.12+.125*smoothstep(.144,.178,value)+.13*smoothstep(.285,.325,value)+.17*smoothstep(.44,.47,value)+.16*smoothstep(.62,.65,value);
  col=c*mix(1.,cel/max(.085,value),.57);
  col=mix(vec3(lum(col)),col,1.04);
  col*=mix(vec3(.91,.93,.95),vec3(1.04,1.01,.92),smoothstep(.15,.46,value));
  float detail=smoothstep(.057,.19,stroke)*(1.-smoothstep(.36,.56,l-lum(soft)));
  float dark=1.-smoothstep(.065,.136,l);
  float outline=max(silhouette,max(ink*.78,max(detail*.59,dark*.68)));
  col=mix(col,pen,outline*(1.-farfade*.69));
  col=mix(col,vec3(.42,.525,.574),farfade*.42);
 }else if(mode==3){
  col=max(vec3(.01),c*1.02+(c-soft)*.14);
  col+=smoothstep(.32,.78,l)*vec3(.076,.046,.019)+vec3(.0,.01,.037)*(1.-smoothstep(.1,.4,l));
 }else if(mode==4){
  vec3 pen=vec3(.042,.026,.106);
  float focus=smoothstep(95.,430.,.25/z);
  vec3 shade=mix(vec3(.115,.082,.289),vec3(.12,.47,.655),smoothstep(.09,.42,l));
  vec3 light=mix(vec3(.75,.20,.344),vec3(1.16,.793,.538),smoothstep(.22,.67,l));
  vec3 fill=mix(shade,light,smoothstep(-.085,.095,c.r-c.b+.025));
  col=mix(c*vec3(1.15,1.16,1.33),fill,.48);
  col=mix(col,vec3(.477,.486,.769),focus*.36);
  float split=lum(read_at(u+dx*(1.+focus*3.),0.))-lum(read_at(u-dx*(1.+focus*3.),0.));
  col+=mix(vec3(.0,.75,.97),vec3(1.,.018,.36),step(0.,split))*abs(split)*(.47+focus);
  float tint=dots(p/8.,clamp(.86-l,0.,1.))*smoothstep(.16,.41,l);
  col=mix(col,pen,clamp(.41*hatch+.24*tint+.84*contour+etch*.68,0.,.96)*(1.-focus*.52));
  col+=.012*paper;
 }else if(mode==5){
  float focus=1.-smoothstep(145.,590.,.25/z);
  float v=clamp(l+.015*paper+.012*dry,0.,1.);
  vec3 black=vec3(.043,.023,.071);
  vec3 stock=vec3(1.05,.936,.775);
  vec3 dye=mix(vec3(l),c,1.36);
  col=mix(black,dye*1.32,smoothstep(.025,.29,v));
  col=mix(col,stock,smoothstep(.52,.95,l)*.49);
  float grainmask=dots((p+.3*dry)/7.,clamp(.81-v,0.,1.));
  col*=1.-.19*grainmask-.18*hatch+.073*paper+.046*dry;
  vec2 torn=px*vec2(2.6+dry*1.6+paper,-1.4+grain);
  float cut=abs(texture(zmap,u+torn).r-z)/z;
  vec3 rim=mix(vec3(.04,.84,.89),vec3(1.04,.058,.345),smoothstep(-.18,.12,snoise(world.xy*.031+world.z*.014)));
  if(cut>.10)col=mix(col,rim,.66*focus);
  col=mix(col,black,max(contour*.85,etch*.78)*(.42+.58*focus));
  col+=.019*paper;
 }else if(mode==6){
  vec3 indigo=vec3(.102,.079,.225);
  vec3 hue=c.r>c.b?vec3(.93,.378,.282):vec3(.093,.506,.546);
  if(c.r>c.b*1.4&&c.g>c.b*1.22)hue=vec3(.99,.683,.26);
  col=mix(indigo,hue,smoothstep(.08,.39,l));
  col=mix(col,vec3(1.12,.811,.459),smoothstep(.38,.71,l));
  col=mix(col,vec3(1.21,1.06,.815),smoothstep(.69,.94,l));
  col=mix(c,col,.59);
  col*=1.+.036*paper-.13*dots(p/5.,.54);
  col=mix(col,indigo*.68,min(.91,max(contour,etch*.74)+.33*hatch)*(1.-.55*smoothstep(155.,500.,.25/z)));
 }else if(mode==7){
  float wet=snoise(p*vec2(.024,.005))+.24*dry;
  vec2 drift=px*vec2(1.45*dry,wet*4.);
  vec3 wash=read_at(u+drift,2.12);
  float val=lum(mix(c,wash,.40))+.012*paper+.023*wet;
  float pool=abs(lum(wash)-lum(read_at(u-drift,3.55)));
  float bloom=snoise(p*.00265+wet*.047);
  vec3 pigment=mix(vec3(.295,.492,.68),vec3(.81,.411,.562),smoothstep(-.68,.64,bloom));
  col=mix(vec3(.201,.163,.334),pigment,smoothstep(.025,.438,val));
  col=mix(col,vec3(1.06,.963,.91),smoothstep(.36,.82,val+.087*bloom));
  col=mix(col,c*.92+.087,.28);
  col+=.023*paper+.015*wet;
  float charcoal=clamp(.76*contour+.72*etch+.25*hatch,0.,1.)*smoothstep(-.79,.27,dry+.65*paper);
  col=mix(col,vec3(.135,.092,.185),min(.84,charcoal+.43*pool));
  col+=clamp(l-lum(read_at(u,1.35)),-.17,.17)*.22;
 }else if(mode==8){
  col=mix(vec3(l),c,.47)*vec3(.85,.86,1.)-.035;
  col+=vec3(.143,.097,.056)*smoothstep(.36,.76,l);
  col*=1.-ink*.35;
 }else if(mode==9){
  col=max(vec3(.015),c*1.18-.073+(c-soft)*.33);
  col*=mix(vec3(.68,.8,.68),vec3(1.23,.91,.64),smoothstep(.15,.65,l));
  col+=vec3(.19,.083,.018)*line*smoothstep(.26,.69,l);
  col*=1.-radius*radius*.54;
 }
 col=max(col,vec3(0.));
 vec3 developed=col*col;
 float toe=1.-smoothstep(.0,.23,lum(developed));
 vec3 printColor=mix(developed,c*c,mode==3?.12:.21);
 ALBEDO=printColor+toe*(vec3(.035,.046,.067)+.17*c)+(mode==6?vec3(.036,.043,.065):vec3(0.));
 ALBEDO=trace_surface(ALBEDO,u,z,INV_PROJECTION_MATRIX,PROJECTION_MATRIX,INV_VIEW_MATRIX,TIME);
}
