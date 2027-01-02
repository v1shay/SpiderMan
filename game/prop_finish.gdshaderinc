uniform sampler2D diffuse:source_color,hint_default_white,filter_linear_mipmap,repeat_enable;
uniform sampler2D weather_tex:filter_nearest,repeat_disable;
uniform vec4 paint:source_color;
uniform bool cut;
uniform bool textured=false;
varying vec3 wp;
varying flat float variation;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 variation=fract(dot(MODEL_MATRIX[3].xz,vec2(.1321,.1973)));
}
void fragment(){
#ifdef DISTRICT_SHELL
 // View-space derivatives avoid cancellation at large city coordinates.
 vec3 face=cross(dFdx(VERTEX),dFdy(VERTEX));
 NORMAL=face*inversesqrt(max(dot(face,face),1e-25));
 if(dot(NORMAL,VERTEX)>0.)NORMAL=-NORMAL;
 vec4 tex=vec4(1.);
#else
 vec4 tex=textured?texture(diffuse,UV):vec4(1.);
#endif
 
 vec4 params=texelFetch(weather_tex,ivec2(0),0);
 int mode=int(round(((CAMERA_VISIBLE_LAYERS&65536u)!=0u?params.g:params.r)*255.));
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 float top=max(0.,n.y);
 vec3 c=tex.rgb*paint.rgb;
 float l=dot(c,vec3(.299,.587,.114));
 float neutral=1.-smoothstep(.03,.21,max(c.r,max(c.g,c.b))-min(c.r,min(c.g,c.b)));
 float enamel=neutral*smoothstep(.31,.87,l);
 c=mix(c,c*mix(vec3(.39,.43,.47),vec3(.55,.52,.46),variation),enamel);
 float stain=0.;
 float range40=length(VERTEX);
 if(range40<58.){
 float streak=sin((wp.x+wp.z)*18.+wp.y*.63)*sin((wp.x-wp.z)*7.+variation);
 stain=smoothstep(.18,.94,streak)*(1.-smoothstep(14.,58.,range40));
 }
 c*=.79+.09*variation+.075*top-.17*stain;
 if(mode==1 || mode==4)c=mix(c,floor(c*7.+.5)/7.,.47);
 if(mode==6)c=mix(c,c*vec3(.58,1.1,1.17)+vec3(.05,.015,.04),.52);
 if(mode==5)c=mix(c,vec3(dot(c,vec3(.27,.62,.11))),.69);
 if(mode==7)c=mix(c,vec3(.45,.22,.47),.12);
 c*=1.-params.b*.24;
 float cap=0.;
 if(params.a>.001 && top>.31){
   float drift=.54+.12*sin(dot(wp.xz,vec2(.56,.79)))+.06*sin(wp.x*2.67);
   cap=params.a*smoothstep(.31,.87,top)*clamp(.44+drift*.82,0.,1.);
   c=mix(c,vec3(.58,.68,.81)*(.88+.17*variation-.07*stain),cap);
 }
 ALBEDO=c;
 ROUGHNESS=mix(.77-.24*enamel,.21,params.b*(.43+.57*top));
 ROUGHNESS=mix(ROUGHNESS,.9,cap);
 METALLIC=.21*enamel*(1.-cap);
}
