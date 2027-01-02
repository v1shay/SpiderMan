shader_type spatial;
render_mode unshaded,cull_disabled;
global uniform vec3 atlas_sun;
uniform sampler2DArray brick : source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 key_tint;
uniform vec3 horizon;
uniform float night;
uniform float snow;
varying vec2 grid;
varying flat vec4 style;
varying vec3 p;
float h(float t){return fract(sin(mod(t,3127.)*17.53)*1347.1);}
void vertex(){
 p=VERTEX;
 float b=floor(UV2.x*.25);
 float r=h(b);
 float seed=h(b+17.);
 float spacing=mix(2.25+seed*1.22,1.86,step(.71,r));
 grid=vec2(UV.x/max(UV.y,.1)*max(1.,floor(UV.y/spacing+.5)),p.y/(3.07+seed*.63));
 style=vec4(r,mod(UV2.x,4.),float(int(UV2.y)&255),float((int(UV2.y)>>8)&255));
}

vec3 rooms(vec2 cell,float seed){
 vec3 rnd=fract(vec3(cell.x,cell.y,seed*211.)*vec3(.1031,.1030,.0973));
 rnd+=dot(rnd,rnd.yzx+33.33);
 vec2 rand=fract((rnd.xx+rnd.yz)*rnd.zy);
 vec3 hue=mix(vec3(1.,.63,.32),vec3(.47,.74,1.),smoothstep(.38,.78,rand.y));
 return hue*step(.79-.24*seed,rand.x)*(.16+.62*rand.y);
}
void fragment(){
 vec3 n=normalize(cross(dFdx(p),dFdy(p)));
 if(dot(n,CAMERA_POSITION_WORLD-p)<0.)n=-n;
 float lit=max(0.,dot(n,atlas_sun));
 float wall=float(style.y==2.&&abs(n.y)<.82);
 vec2 st=mix(p.xz,vec2(UV.x,p.y),wall)/(3.45+style.x*.74);
 vec3 c=texture(brick,vec3(st,mix(style.w,style.z,wall))).rgb;
 vec2 aa=max(fwidth(grid)*.55,vec2(.001));
 vec2 e=mix(vec2(.29,.32),vec2(.461,.394),step(.71,style.x));
 vec2 q=1.-smoothstep(e-aa,e+aa,abs(fract(grid)-.5));
 float panes=q.x*q.y*wall;
 c=mix(c*mix(.49,1.,wall),mix(vec3(.068,.1,.14),vec3(.23,.34,.46),.18+.64*abs(n.z)),panes);
 c=mix(c,vec3(.79,.85,.92),snow*max(n.y,0.));
 vec3 light=vec3(.4)+horizon*.49+key_tint*lit*1.68;
 ALBEDO=c*light+vec3(.067,.078,.09);
 if(night>0.){
 vec3 moonlight=vec3(.031,.048,.094)*(.74+.46*n.x+.25*n.z+.47*max(n.y,0.));
 vec3 blue=moonlight*(.55+c*1.7)+c*vec3(.16,.21,.35)*lit;
 if(panes>0.)blue+=panes*rooms(floor(grid),style.x);
 ALBEDO=mix(ALBEDO,blue,night);
 }
}
