shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D wardrobe : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D motion : filter_linear,repeat_disable;
uniform sampler2D influence : filter_nearest,repeat_disable;
varying flat float tone;
vec4 bone_row(int x,float frame){
	int y=int(floor(frame));
	return mix(texelFetch(motion,ivec2(x,y),0),texelFetch(motion,ivec2(x,y+1),0),fract(frame));
}
void vertex(){
	// One horizontal row per sampled skeletal pose. The last row of each
	// cycle is a copy of the first, so bilinear sampling wraps without a jump.
	vec2 size = vec2(textureSize(motion, 0));
	vec2 dx = vec2(1.0 / size.x, 0.);
	ivec2 at=ivec2(round(UV2));
	vec4 joints=round(texelFetch(influence,at,0)*255.);
	vec4 raw=texelFetch(influence,at+ivec2(1,0),0);
	vec4 weights=raw/max(.001,dot(raw,vec4(1.)));
	vec4 ax=vec4(0.), ay=vec4(0.), az=vec4(0.);
	for(int j=0;j<4;j++){
		if(weights[j] > 0.001) {
			int joint=3*int(joints[j]);
			ax += bone_row(joint,INSTANCE_CUSTOM.r)*weights[j];
			ay += bone_row(joint+1,INSTANCE_CUSTOM.r)*weights[j];
			az += bone_row(joint+2,INSTANCE_CUSTOM.r)*weights[j];
		}
	}
	vec4 p=vec4(VERTEX,1.);
	VERTEX=vec3(dot(p,ax),dot(p,ay),dot(p,az));
	NORMAL=normalize(vec3(dot(NORMAL,ax.xyz),dot(NORMAL,ay.xyz),dot(NORMAL,az.xyz)));
	float duck=INSTANCE_CUSTOM.b;
	float knee=1.-smoothstep(.0,.49,abs(VERTEX.y-.49));
	float k=smoothstep(.22,1.1,VERTEX.y);
	VERTEX.z+=duck*(.29*knee-.24*k+.35*smoothstep(.88,1.64,VERTEX.y));
	VERTEX.x+=sign(VERTEX.x)*duck*.09*knee;
	float tilt=INSTANCE_CUSTOM.a*smoothstep(1.28,1.61,VERTEX.y);
	VERTEX.yz=vec2(1.42,0.)+mat2(vec2(cos(tilt),-sin(tilt)),vec2(sin(tilt),cos(tilt)))*(VERTEX.yz-vec2(1.42,0.));
	VERTEX.y-=duck*k*.32;
	tone=INSTANCE_CUSTOM.g;
}
void fragment(){
	vec4 cloth=texture(wardrobe,UV);
	if(cloth.a<.44){discard;}
	// Soft passage through a crowd without see-through material sorting.
	float meters=length(VERTEX);
	if(meters<1.35 || meters>97.){
		float noise=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
		float visibility=smoothstep(.5,1.35,meters)*(1.-smoothstep(97.,107.,meters));
		if(noise>=visibility){discard;}
	}
	ALBEDO=cloth.rgb*mix(vec3(.78,.88,.97),vec3(1.08,.97,.86),tone);
	EMISSION=ALBEDO*.095;
	ROUGHNESS=.81;
}
