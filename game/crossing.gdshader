
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cutout : repeat_enable, filter_linear;
uniform vec3 tint;
varying float height;
void vertex(){ height=VERTEX.y; }
uniform vec2 surface_weather;
void fragment(){
 if(texture(cutout,UV).r<0.44)discard;
 vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 if(dot(n,VERTEX)>0.0)n=-n;
 NORMAL=n;
 float up=smoothstep(.32,.92,(mat3(INV_VIEW_MATRIX)*n).y);
 float wet=surface_weather.x*(.3+.7*up);
 ALBEDO=mix(tint*(.84-.17*wet),vec3(.63,.69,.74),surface_weather.y*up*.78);
 ROUGHNESS=mix(.78,.23,wet);
 ALBEDO=mix(vec3(0.08,0.115,0.15),ALBEDO,smoothstep(-0.2,3.0,height));
}