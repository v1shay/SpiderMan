// Lightweight print approximation for the one-shot view and native preview.
vec3 rift_grade(vec3 c, int kind) {
	float l = dot(c,vec3(.27,.62,.11));
	vec3 dots = floor(c*6.+.5)/6.;
	if(kind==4) return vec3(.89,.95,1.)*smoothstep(.09,.85,l);
	if(kind==5) return mix(c,dots,.5)*vec3(1.32,.91,1.12)+vec3(.08,0.,.13);
	if(kind==6) return dots*vec3(.83,1.17,1.25);
	if(kind==7) return mix(vec3(.09,.03,.17),vec3(1.,.84,.58),l)+.28*(c-l);
	if(kind==8) return mix(c,vec3(.83,.94,1.),.22);
	if(kind==9) return mix(mix(vec3(.04,.01,.13),vec3(1.,.01,.35),smoothstep(.08,.48,l)),vec3(.46,1.,1.),smoothstep(.43,.81,l));
	return c;
}
