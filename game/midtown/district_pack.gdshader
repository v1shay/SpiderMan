shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
// One snapshot, two planes. A double-width camera keeps the same vertical
// FOV. Its middle half contains the district plus the camera guard band.
// Leave color in place. Store depth in the two unused outer quarters.
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
void fragment(){
 if(abs(SCREEN_UV.x-.5)<.25)discard;
 vec2 uv=vec2(fract(SCREEN_UV.x+.5),SCREEN_UV.y);
 float z=textureLod(depth_map,uv,0.).r;
 vec4 eye=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,z*2.-1.,1.);
 float d=clamp(-eye.z/eye.w,0.,2047.);
 ALBEDO=z>0.?vec3(floor(d/8.)/255.,fract(d/8.),1.):vec3(0.);
}
