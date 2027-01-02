shader_type spatial;
render_mode unshaded;
global uniform vec3 atlas_sun;
uniform vec3 key_tint;
uniform vec3 horizon;
uniform float night;
uniform float snow;
varying vec3 shade;
void vertex(){
 vec3 n=normalize(mat3(MODEL_MATRIX)*NORMAL);
 float top=max(n.y,0.);
 float sun=max(0.,dot(n,atlas_sun));
 vec3 wall=INSTANCE_CUSTOM.rgb;
 vec3 base=mix(wall,mix(wall*.56,vec3(.79,.85,.92),snow),top);
 vec3 daylight=base*(vec3(.40)+horizon*.49+key_tint*sun*1.68)+vec3(.067,.078,.09);
 vec3 moon=vec3(.031,.048,.094)*(.74+.46*n.x+.25*n.z+.47*top);
 vec3 evening=moon*(.55+base*1.7)+base*vec3(.16,.21,.35)*sun+base*vec3(.22,.20,.18);
 shade=mix(daylight,evening,night)*(.90+.20*VERTEX.y);
}
void fragment(){ALBEDO=shade;}
