shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 fuel : source_color;
uniform float clock;
uniform float soot;
uniform bool carnage = false;
uniform float ripple;

float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.11369,.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}

float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

void fragment() {
	float x=UV.x;
	float life=UV.y;
	float heat=COLOR.a;
	vec3 color=fuel;
	float alpha=0.;
	if (UV2.x > 2.5) {
		// Cylindrical wet highlights on the twisting strands.
		float phase=life*9.0+UV2.y-clock*7.0;
		float ridge=x+.19*sin(phase)+.07*sin(phase*2.7);
		float gloss=exp(-86.*(ridge+.32)*(ridge+.32))*(.31+.25*cos(phase*1.6));
		float rim=smoothstep(.64,.96,abs(x))*(.12+.08*sin(phase));
		color=mix(vec3(.08,.105,.14),vec3(.012,.015,.023),smoothstep(-.2,1.2,life))+vec3(.65,.78,1.)*(gloss+rim);
		if (carnage) {
			color=mix(vec3(.49,.026,.012),vec3(.05,.002,.003),smoothstep(-.2,1.2,life))+vec3(1.,.21,.09)*(gloss+rim);
		}
		alpha=heat*(1.-smoothstep(.87,1.,abs(x)));
	} else if (UV2.x > 1.5) {
		// Sparks stretch along their own ballistic velocity.
		color=mix(fuel,vec3(1.,.96,.85),.72*life+.14)*1.9;
		alpha=heat*(1.-x*x)*smoothstep(0.,.34,life);
	} else if (UV2.x > .5) {
		float r=length(UV);
		float power=max(0.,1.-r);
		color=mix(fuel,vec3(1.),power*power)*1.8;
		alpha=heat*power*power;
	} else {
		// Longitudinal advection with shorter transverse eddies. UV.y is
		// distance behind the emitter in seconds, not screen coordinates.
		float z=life*58.-clock*19.+UV2.y;
		float swirl=noise(vec2(z*.62,clock*12.))-.5;
		vec2 p=vec2(x*5.5+swirl*1.6,z);
		float n=noise(p)*.58+noise(p*2.37)*.29+noise(p*5.3)*.13;
		float radius=abs(x+swirl*.27+(n-.5)*.24);
		float pulse=.5+.5*sin(z*ripple+n*5.);
		float plume=1.-smoothstep(.005,.2+n*.59+.09*pulse,radius);
		float tongues=smoothstep(.16,.76,n+.28*plume);
		float core=pow(max(0.,1.-radius*3.),3.)*(.25+.75*tongues);
		float halo=pow(max(0.,1.-abs(x)),2.);
		color=fuel*(.80+.44*tongues+.27*pulse);
		color=mix(color,vec3(1.,.94,1.),core*.43);
		color=mix(color,mix(vec3(.012,.004,.024),fuel*1.9,pulse*tongues),soot*.87);
		alpha=heat*min(1.,plume*(.24+.8*tongues)+halo*.39+core*.21);
	}
	ALBEDO=color;
	ALPHA=alpha;
}
