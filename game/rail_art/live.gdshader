shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D leaf : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray plate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray gloss : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 rim : source_color;
uniform vec3 sun : source_color;
uniform vec3 dusk : source_color;
uniform float power;
uniform sampler2D rail_paths : filter_nearest, repeat_disable;
varying flat float phase;

void vertex(){
	int row = int(INSTANCE_CUSTOM.x+.5) + 256 * int(INSTANCE_CUSTOM.w+.5);
	int last = int(INSTANCE_CUSTOM.y+.5);
	float t = clamp(VERTEX.z / 36.,0.,1.)*float(last);
	int i = min(int(t),last-1);
	float s = t-float(i);
	vec3 a = texelFetch(rail_paths,ivec2(i,row),0).xyz;
	vec3 b = texelFetch(rail_paths,ivec2(i+1,row),0).xyz;
	vec3 before = texelFetch(rail_paths,ivec2(max(i-1,0),row),0).xyz;
	vec3 after = texelFetch(rail_paths,ivec2(min(i+2,last),row),0).xyz;
	vec3 dir = normalize(mix(normalize(b-before),normalize(after-a),s));
	vec3 right = normalize(cross(vec3(0,1,0),dir));
	mat3 basis = mat3(right,cross(dir,right),dir);
	VERTEX = mix(a,b,s)+basis*vec3(VERTEX.xy,0.);
	NORMAL = basis*NORMAL;
	TANGENT = basis*TANGENT;
	BINORMAL = basis*BINORMAL;
	phase=INSTANCE_CUSTOM.z;
}

uniform vec3 head : source_color;
uniform vec3 tail : source_color;
uniform bool near_detail;

void fragment(){
	float kind = floor(UV2.x+.5);
	if(kind>=47.5){
		vec3 veins=texture(leaf,UV).rgb;
		float petal=step(48.5,kind);
		vec3 tint=mix(COLOR.rgb*(.36+3.2*veins.g),COLOR.rgb*(1.-UV.x*.31),petal);
		ALBEDO=tint;
		ROUGHNESS=.47;
		METALLIC=0.;
		if(!FRONT_FACING) NORMAL=-NORMAL;
		EMISSION=tint*(.056+.135*power+.43*petal)*COLOR.a;
	} else {
	float mat = mod(kind,12.);
	float iron = step(.5,abs(mat-9.));
	float signet = step(11.5,kind)*(1.-step(23.5,kind));
	float light = step(23.5,kind);
	float stripe = smoothstep(.12,.93,.5+.5*sin(UV.x*.88+phase+.13*TIME));
	vec3 accent = pow(mix(head,tail,stripe),vec3(1.18));
	float fiber = mat==9. ? .47 : 1.;
	vec2 uv = UV*vec2(.93*fiber,1.28);
	vec3 adr = vec3(uv, mat);
	vec3 stock = texture(plate,adr).rgb;
	float gloss_value = texture(gloss,adr).r;
	vec3 n = NORMAL;
	if(near_detail) {
		vec2 scratch = texture(grain,adr).xy*2.-1.;
		float strength = mat==7. || mat==9. ? .58 : .85;
		n=normalize(n+(TANGENT*scratch.x+BINORMAL*scratch.y)*strength);
	}
	float scar = texture(gloss,vec3(uv*.72+vec2(.07,.27),11.)).r;
	float wear = smoothstep(.37,.68,scar+.075*stock.r);
	vec3 paint = mix(COLOR.rgb,accent,signet);
	// Preserve the metal in damaged patches and the streaks in wood.
	if(mat==7. && COLOR.a>.81) {
		paint=COLOR.rgb;
		wear=max(wear*.48, .79*(1.-smoothstep(.018,.09,stock.r)));
	}
	float stain = clamp((.88-gloss_value)*1.4+.23, .18,1.18);
	vec3 bare = stock*mix(1.0,1.28,iron);
	vec3 coat = mix(bare,paint*stain, COLOR.a);
	coat*=mix(.71,1.08,stain)*(.97+.05*sin(78.*UV.y));
	coat=mix(coat,mat==7.? bare : vec3(.27,.24,.21),wear*.74*COLOR.a);
	if(mat==7.)coat*=.63+.62*stock.r;
	coat*=mix(.82,1.03,iron);
	float gap = abs(fract(UV.x*.33+phase)-.5);
	float panel = UV2.y*(1.-smoothstep(.001,.004+fwidth(gap),gap));
	float seam = UV2.y*(1.-smoothstep(.002,.006+fwidth(gap),abs(gap-.007)));
	coat=coat*(1.-.72*panel)+seam*.14;
	vec3 reflection = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float face = max(0.,dot(n,VIEW));
	float edge = pow(1.-clamp(face,0.,1.),3.);
	float rough = clamp(.06+gloss_value*.56+COLOR.a*.065,.14,.73);
	float band = reflection.y+reflection.x*.13+reflection.z*.086;
	float strip = exp(-abs(band-.43)*(14.-10.*rough))+.68*exp(-abs(band+.11)*34.);
	vec3 env = mix(dusk,rim,smoothstep(-.12,.46,band));
	float hot = smoothstep(.74,.95,dot(reflection,normalize(vec3(-.55,.33,-.78))));
	vec3 spec = env*(.033+.11*edge)+mix(rim,sun,hot)*strip*(.16+.44*hot+.44*edge);
	float up = (mat3(INV_VIEW_MATRIX)*n).y;
	if (UV2.y>.5 && abs(up)<.39 && near_detail){
		// Stamped side channels with inset rivets and twin hazard slashes.
		vec2 cell=vec2(fract(UV.x*.66+phase),fract(UV.y*7.));
		float chamfer=abs(cell.y-.5);
		float recess=smoothstep(.31,.34,chamfer)*(1.-smoothstep(.384,.41,chamfer));
		float r=length((cell-vec2(.50,.5))*vec2(1.52,.143));
		float screw=1.-smoothstep(.011,.014,r);
		float slash=abs(fract(cell.x*19.-cell.y*.72)-.5);
		float decal=(1.-smoothstep(.11,.14,slash))*step(.554,cell.x)*step(cell.x,.70)*(1.-smoothstep(.19,.22,chamfer));
		coat*=1.-.49*recess;
		coat=mix(coat,accent*.62,decal*.74);
		coat=mix(coat,mix(vec3(.47),vec3(.015),smoothstep(.007,.01,r)),screw);
	}
	ALBEDO=coat*.86;
	ROUGHNESS=mix(.78,rough,iron);
	METALLIC=iron*mix(.83,.37,COLOR.a);
	NORMAL=n;
	EMISSION=spec*iron*(1.-rough)*(.28+.54*stain)+coat*(.042+.07*power);
	EMISSION+=accent*signet*(.19+.12*power)*(1.-wear*.73);
	if(mat==7. && COLOR.a>.81)EMISSION+=paint*(.16+.11*power)*(1.-wear)*(.65+stock.r);
	if(light>.5) {
		float wave=.86+.14*cos(1.15*UV.x-TIME*2.5+phase);
		vec3 glow=kind>35.5 ? COLOR.rgb : accent;
		ALBEDO=glow;
		METALLIC=.02;
		EMISSION=(glow+.012)*power*wave*(1.+.36*edge)*max(.81,COLOR.a)*1.23;
	}
}
}
