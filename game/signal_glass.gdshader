shader_type canvas_item;
render_mode unshaded;

// One small back-buffer copy covers all four keys.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D labels : repeat_disable, filter_linear;
uniform float elapsed = -1.;
uniform vec4 travel = vec4(0.);
uniform vec2 skew;

// In the key's local space, -Y points outwards. A rounded shoulder flows
// into two diagonal cuts, with a much smaller fillet at the inside tip.
float key_shape(vec2 v, vec2 axis) {
	vec2 p = vec2(dot(v,vec2(-axis.y,axis.x)),-dot(v,axis));
	float side = abs(p.x) + .055*p.y;
	vec2 d = vec2(side-.96,-p.y-1.22)+.48;
	float shoulder = length(max(d,vec2(0.))) + min(max(d.x,d.y),0.)-.48;
	float cut = (sqrt(p.x*p.x+.028)+p.y-1.35)*.7071;
	float blend = max(.0,.23-abs(shoulder-cut));
	return max(shoulder,cut)+blend*blend/.92;
}

void fragment() {
	vec2 xy = (UV-.5)*164.;
	xy = (xy-skew.yx*xy.yx)/(1.-skew.x*skew.y);
	bool horizontal = abs(xy.x)>abs(xy.y);
	int key = horizontal ? (xy.x>0.?0:2) : (xy.y>0.?1:3);
	vec2 axis = horizontal ? vec2(sign(xy.x),0.) : vec2(0.,sign(xy.y));
	float press = travel[key];
	float t = elapsed - (key==3?0.:float(key+1)*.065);
	float on = smoothstep(0.,.18,t);
	float lock = smoothstep(.05,.43,t);
	float aa = max(fwidth(xy.x),.2)/23.;
	float band = fract(sin(floor(xy.y*.37)+floor(t*32.)*23.)*4271.);
	xy.x += (band-.5)*19.*(1.-lock);
	vec2 q = (xy-axis*(39.+(1.-on)*8.))/23.;
	float base = key_shape(q-vec2(0.,.065),axis);
	vec3 ice = vec3(.44,.89,1.);
	// Use the same ice-blue pigment for the glass, engraved key and socket.
	vec3 pigment = mix(vec3(.53,.74,.94),vec3(.14,.88,1.),press*.88);
	vec3 col = pigment*.49;
	float alpha = max(1.-smoothstep(.131,.131+aa,base),.55*(1.-smoothstep(.13,.29,base)));
	col += ice*.54*exp(-abs(base-.107)*42.);
	col += pigment*.47*clamp(q.y+.27,0.,1.)*exp(-abs(base)*13.);
	// The lettering and rounded face sink together into a tinted socket.
	vec2 p = (q+vec2(0.,.073-.128*press))/(1.-press*.055);
	float dist = key_shape(p,axis);
	vec2 step_x = vec2(.012,0.);
	vec2 bevel = vec2(key_shape(p+step_x,axis)-dist,key_shape(p+step_x.yx,axis)-dist)/.012;
	vec3 normal = normalize(vec3(.30*p+bevel*smoothstep(-.29,0.,dist)*1.35,1.));
	vec3 ray = refract(vec3(0.,0.,-1.),normal,.675);
	vec2 offset = ray.xy*SCREEN_PIXEL_SIZE*17./(23.*aa);
	vec2 ref = SCREEN_UV + offset;
	vec3 world = vec3(texture(scene,ref-offset*.08).r,texture(scene,ref).g,texture(scene,ref+offset*.08).b);
	float rim = smoothstep(-.29,-.025,dist);
	float shade = clamp(.49+.36*p.y+.15*p.x,0.,1.);
	vec3 cap = mix(vec3(.89,.967,1.),pigment,mix(shade,1.,press*.88));
	cap = mix(cap,world,.10+.32*rim);
	float shine = dot(normal,normalize(vec3(-.52,-.65,.55)));
	cap += vec3(.26,.34,.42)*pow(max(0.,shine),9.);
	cap -= vec3(.25,.19,.12)*rim*max(.0,dot(bevel,vec2(.6,.8)));
	cap += ice*.35*exp(-abs(dist+.145)*20.)*max(0.,bevel.y);
	// Curved softbox reflection, narrow dielectric edge and engraved binding.
	float stripe = p.y+.52-.21*p.x+.25*p.x*p.x;
	cap += vec3(.23,.22,.18)*(1.-smoothstep(-.55,.02,stripe))*(1.-rim);
	cap += vec3(.37)*exp(-abs(stripe)*26.)*(1.-rim);
	cap += vec3(.52,.64,.74)*exp(-abs(dist+.045)*38.);
	vec2 letter = clamp((p-axis*.118)*.56+.5,vec2(.015),vec2(.985));
	letter.x = (letter.x+float(key))*.25;
	float ink = texture(labels,letter).a;
	float lip = texture(labels,letter-vec2(.0,.025)).a;
	cap = mix(cap,vec3(.95,.99,1.),lip*.61);
	vec3 engraving = pigment * (.64 - .18*press - .07*p.y);
	cap = mix(cap,engraving,ink);
	float face = 1.-smoothstep(-aa*.55,aa*.55,dist);
	col = mix(col,cap,face);
	alpha = max(alpha,face);
	col += ice*press*exp(-abs(base-.115)*17.);
	col += vec3(.14,.79,1.)*(1.-lock)*(.25+band);
	COLOR = vec4(col,alpha*on);
}
