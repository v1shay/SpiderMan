shader_type canvas_item;
render_mode unshaded,blend_disabled;
#include "res://simplex.gdshaderinc"
void fragment(){
 // Fold at the edges so all three frequencies tile continuously.
 vec2 p=512.-abs(FRAGCOORD.xy-512.);
 COLOR=vec4(.5+.5*vec3(snoise(p*.38),snoise(p*.088),snoise(p*.019)),1.);
}
