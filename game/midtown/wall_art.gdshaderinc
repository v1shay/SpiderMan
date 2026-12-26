// Recovered Midtown, with Citywide's UV and material IDs supplied at the call site.
uniform int art_id=3;
uniform int gate_art=3;
uniform sampler2D news:filter_linear_mipmap_anisotropic,repeat_enable;
float stock_hash(vec2 v){return fract(sin(dot(v,vec2(17.1,91.7)))*4321.14);}
void architecture(int printed_mode,vec3 pos,vec3 wn,vec3 n,vec2 grid,float k,float s,float pane,float rough,float distance_eye,inout vec3 base,inout vec3 normal_out,inout float rough_out,inout float metal_out,inout vec3 emission_out){
 float wall_area=k==8.?0.:1.-pane;
 float nib=0.;
 if(printed_mode==1 && k==7.){
  vec2 q=abs(fract(grid)-.5);
  vec2 dist=q-vec2(.21+.152*fract(s*13.),.27+.105*fract(s*23.));
  float edge=max(dist.x,dist.y);
  float width=max(.008,fwidth(edge)*.67);
  nib=1.-smoothstep(.018,.018+width,abs(edge-.012));
  nib+=.64*(1.-smoothstep(.006,.012+width,abs(dist.y-.068)))*step(dist.x,.025);
 }
 if(printed_mode==1){
  vec3 painted=mix(vec3(.44,.36,.30),vec3(.245,.255,.27),s);
  if(k==7.&&s<.41)painted=vec3(.36,.146,.103);
  if(k==8.)painted=vec3(.11,.104,.112);
  if(k==7.)painted=mix(vec3(.39,.117,.064),vec3(.55,.344,.196),s);
  base=mix(painted,base,.14);
  normal_out=n;
  if(pane>.4)base=mix(vec3(.053,.109,.143),vec3(.11,.191,.232),s);
  else if(k<8.&&rough<.25)base*=.49;
  if(k==2.){
   vec2 bars=abs(fract(grid)-.5);
   nib=1.-smoothstep(.008,.074,.5-max(bars.y,bars.x));
   float stripe=fract((grid.x+.46*grid.y)*.098);
   base=mix(vec3(.047,.098,.11),vec3(.132,.241,.26),step(.48,fract(grid.y)));
   base+=vec3(.085,.109,.108)*step(.78,stripe);
  }
  if(k!=8.){
   float shadow=step(.84,fract(grid.y))*step(.18,fract(grid.x));
   base*=1.-.24*shadow;
   base=mix(base,vec3(.009,.007,.018),clamp(nib,0.,1.)*.88*(1.-smoothstep(90.,295.,distance_eye)));
  }
  rough_out=.89;metal_out=0.;emission_out*=.1;
 }
 if(printed_mode==4){
  base*=mix(vec3(.83,.87,1.09),vec3(1.08,.9,.83),smoothstep(.32,.77,s));
  emission_out*=vec3(.94,.96,1.);
 }
 if(printed_mode==6 && k!=8.){
  float l=dot(base,vec3(.3,.6,.1));
  vec3 paint=printed_mode==6?mix(vec3(1.55,.57,.37),vec3(.13,1.16,1.29),step(.48,s)):mix(vec3(1.4,.12,.08),vec3(.86),step(.29,s));
  base=mix(base,paint*(.08+floor(4.*sqrt(l))*.095),.54);
  if(printed_mode==6&&s>.59)base=mix(base,vec3(1.08,.815,.385)*(.11+l),.55);
  if(pane>.5)base*=.36;
 }
 if(printed_mode==5){
  // Building-scale ink stocks. Retain the underlying glazing and sun/shade division.
  vec3 dye=mix(vec3(.32,.22,.46),vec3(.58,.34,.398),s);
  if(s<.14)dye=mix(vec3(.066,.41,.43),vec3(.204,.39,.60),s/.14);
  if(s>.28&&s<.44)dye=vec3(.63,.322,.121);
  if(s>.49&&s<.56)dye=vec3(.845,.418,.538);
  if(s>.56&&s<.72)dye=vec3(.294,.157,.399);
  if(s>.73&&s<.79)dye=vec3(1.05,.765,.144);
  if(s>.79)dye=vec3(.39,.256,.436);
  if(k==8.)dye*=.42;
  vec2 a=vec2(dot(pos.xz,normalize(vec2(wn.z+.00001,-wn.x))),-pos.y);
  a.y+=a.x*(fract(s*15.)-.5)*.23;
  a/=vec2(22.,11.)*(.85+.65*s);
  a+=vec2(17.,33.)*s;
  vec2 cell=floor(a);
  float id=floor(16.*stock_hash(cell+floor(s*100.)));
  vec2 q=fract(a);
  vec2 sheet=(clamp(q,vec2(.01),vec2(.99))+vec2(mod(id,4.),floor(id*.25)))/vec2(4.,4.);
  float letters=textureGrad(news,sheet,dFdx(a)/vec2(4.,4.),dFdy(a)/vec2(4.,4.)).r;
  float wear=smoothstep(.05,.48,sin(a.y*2.7+a.x)*.36+cos(a.x*3.4)*.25+.22);
  // Paper on masonry, a quieter printed backing behind glass, then specular reflection.
  float interior=smoothstep(.15,.65,pane);
  if(k==2.)interior=smoothstep(.042,.07,min(fract(grid.x),1.-fract(grid.x)))*step(.19,fract(grid.y));
  float backing=max(wall_area,interior*(k==2.?.55:.24));
  if(k!=7.&&k!=8.&&k!=2.&&k!=9.)backing=max(backing,.72);
  float printmask=backing*(.85+.15*wear)*(1.-.63*smoothstep(245.,640.,distance_eye));
  float press=smoothstep(.27,.75,letters);
  float paper=mix(.042,1.58,press);
  float value=dot(base,vec3(.29,.59,.12));
  vec3 pigment=dye*dye*(.19+value*1.8);
  pigment*=mix(1.,.12+.32*value,pane);
  base=mix(base*.36,pigment,.86);
  vec3 stock=mix(base,dye*dye*.46+.034,.63);
  float torn=step(q.y+.16*q.x+.012*sin(q.x*81.),.27);
  vec3 accent=id<8.?vec3(.92,.39,.52):vec3(.98,.65,.12);
  stock=mix(stock,accent*accent*.61,torn*step(.54,fract(id*.37))*.49);
  stock*=1.-.63*interior;
  base=mix(base,stock*paper,printmask);
  base+=dye*.042*press*printmask;
  emission_out=emission_out*dye*.28+base*.15;
  metal_out*=.36;
  rough_out=max(.49,rough_out);
 }
 if(printed_mode==7){base=mix(base,vec3(.45,.22,.47),.12);rough_out=.82;}
}
