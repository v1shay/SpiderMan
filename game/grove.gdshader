shader_type spatial;
uniform float snow;
varying vec3 local;
varying float top;
void vertex(){
 local=VERTEX;
 top=NORMAL.y;
}
void fragment(){
 float fleck=fract(52.982*fract(dot(floor(local.xz*8.+local.y*5.),vec2(.06711,.005837))));
 float close=1.-smoothstep(32.,93.,length(VERTEX));
 vec3 pigment=COLOR.rgb*(.87+.13*sin(local.y*3.)+close*.27*fleck);
 ALBEDO=mix(pigment,vec3(.69,.77,.87),snow*smoothstep(.26,.9,top+.21*fleck));
 ROUGHNESS=.83;
}
