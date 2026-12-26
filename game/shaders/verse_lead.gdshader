shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform bool ultimate = false;
uniform float energy = 0.;
uniform float clock_time = 0.;
varying vec3 suit_position;
void vertex(){
	suit_position = VERTEX;
	// Keep the shell just outside the fabric at contacts.
	VERTEX += NORMAL * (.004 / max(.001,length(MODEL_MATRIX[0].xyz)));
}
void fragment(){
	vec3 p = suit_position;
	float beat = floor(clock_time*13.);
	float row = floor(p.y*22.+beat*.61);
	float noise = fract(sin(row*31.14+beat)*427.53);
	vec2 tile = vec2(p.x*4.+p.y*2.3+p.z*2.,p.y*5.-p.x*1.7)+floor(beat*.5)*vec2(.13,.27);
	vec2 f = fract(tile);
	float diag = f.x+f.y-1.;
	float facet = dot(floor(tile),vec2(.23,.47))+.18*step(0.,diag);
	float hue = fract(.46*p.y+.19*p.x+clock_time*.44+facet+.32*step(.79,noise));
	vec3 rgb = clamp(1.6*cos(6.283185*(hue+vec3(0.,.667,.333)))+.48,0.,1.);
	float rim = pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.);
	float seam = 1.-smoothstep(0.,max(.01,fwidth(diag)*.77),abs(diag));
	float cut = step(.84,noise);
	if (ultimate) {
		rgb = mix(vec3(.01,.54,.62),vec3(.14,1.,.91),clamp(.35*noise+.7*rim+.4*cut,0.,1.));
	}
	ALBEDO = rgb*(.83+.38*rim)+vec3(.28,.25,.33)*seam;
	ALPHA = min(.9,(.20+.65*rim+.26*cut+.28*seam)*(.33+energy));
}
