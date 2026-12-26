// A window is one cell of the source facade. Work in pane coordinates
// so masonry and metalwork keep their proportions on different blocks.
global uniform float city_detail_pressure;

float panel(vec2 p, vec2 half_size, float aa) {
	vec2 d = abs(p)-half_size;
	return 1.-smoothstep(-aa,aa,max(d.x,d.y));
}

float opening(vec2 uv) {
	vec2 rim = min(uv,1.-uv);
	if (family == 1) {
		float x = uv.x*2.-1.;
		rim.y = min(rim.y,uv.y-.145*x*x);
	}
	return min(rim.x,rim.y);
}

vec3 trim_detail(vec3 wall, vec2 p, float seed, float light, float aa, bool comic) {
	float x = abs(p.x-.5);
	float y = p.y;
	float relief = 0.;
	float gold = 0.;
	float line = 0.;
	if (family == 1) {
		// Splayed soldier bricks and a keystone over a factory window.
		float crown = y-.58*x*x+.112;
		float band = stroke(crown,.056,aa)*step(x,.58);
		float joint = fract((p.x-.5)*(12.5+4.8*crown)+.5);
		line = band*stroke(joint-.5,.038,aa*10.) + stroke(crown+.056,.008,aa)*step(x,.58);
		relief = band*(.09+.14*step(.55,joint))+.19*stroke(crown+.043,.008,aa)*step(x,.58);
		gold = panel(vec2(x,crown),vec2(.041-.09*crown,.081),aa);
	} else if (family == 3) {
		// A dressed lintel and two stone corbels below the sill.
		float cap = y+.137-max(x-.08,0.)*.129*step(.36,seed);
		float bracket = panel(vec2(x-.418,y-1.135),vec2(.049,.065),aa);
		relief = bracket*.34+stroke(cap,.041,aa)*step(x,.646)*.22;
		line = stroke(cap-.049,.011,aa)*step(x,.646)+bracket*stroke(x-.438,.01,aa);
		gold = stroke(cap+.034,.01,aa)*step(x,.646);
	} else if (family == 4 || family == 6) {
		// Stepped crowns, a fluted pier and alternating brass inlay.
		float pier = stroke(x-.698,.081,aa);
		float steps = floor(min(x*8.,4.))*.033;
		float crown = y+.291-(family == 4 ? steps : x*.28);
		float cap = step(x,.58);
		line = cap*stroke(crown-.028,.018,aa)+pier*stroke(abs(x-.698)-.043,.012,aa);
		relief = .18*pier+cap*stroke(crown,.045,aa)*.21;
		gold = cap*max(stroke(crown,.012,aa),stroke(y+.213-x*.61,.011,aa)*step(x,.211));
	} else {
		// Raised spandrels and an offset extrusion on curtain walls.
		float rib = x-.549;
		line = stroke(rib,.016,aa) + stroke(y+.122,.016,aa);
		relief = .24*stroke(rib-.025,.011,aa)+.16*stroke(y+.142,.007,aa);
		gold = stroke(y+.204,.017,aa)*step(.58,seed)*step(x,.47);
	}
	vec3 edge = comic ? vec3(1.,.54,.14) : vec3(.86,.72,.49);
	wall *= 1.+relief-.49*min(line,1.);
	wall = mix(wall,edge*(.54+.46*light),gold*.85);
	if (comic) {
		// Ink breaks and a second ink plate only in the cast shadows.
		float shade = (1.-smoothstep(.01,.18,y-1.075))*step(1.075,y)*step(x,.59);
		float hatch = stroke(fract((p.x+.64*y)*34.)-.5,.12,aa*31.);
		wall *= 1.-shade*(.25+.49*hatch);
		wall += vec3(.015,.19,.23)*stroke(x-.574,.008,aa)*step(.15,fract(y*3.+seed));
	}
	return wall;
}

// The objects, back wall and blind sit on separate depth planes. Only
// nearby windows use this path. No scene objects or extra render pass.
vec3 room_view(vec2 uv, vec2 ray, float id, float aa, float lit, bool comic) {
	vec2 back = uv-ray*.48;
	vec2 desk = uv-ray*.25;
	vec2 front = uv-ray*.065;
	float side = smoothstep(.0,.022,abs(back.x-.5)-.48);
	float ceiling = 1.-smoothstep(-aa,aa,back.y);
	float floorboard = smoothstep(.90,.94,back.y);
	vec3 lamp = mix(vec3(1.,.62,.26),vec3(.46,.77,1.),step(.86,id));
	vec3 paper = mix(vec3(.16,.20,.26),vec3(.57,.49,.40),id);
	vec3 paint = mix(paper,lamp,lit);
	paint *= 1.-.42*side-.18*ceiling-.33*floorboard;
	float art = panel(back-vec2(.43,.36),vec2(.182,.148),aa);
	float print_area = panel(back-vec2(.43,.36),vec2(.156,.124),aa);
	paint *= 1.-.74*art+.46*print_area;
	float flip = step(.5,fract(id*7.1));
	desk.x = mix(desk.x,1.-desk.x,flip);
	float furniture = panel(desk-vec2(.36,.84),vec2(.35,.083),aa);
	furniture += panel(desk-vec2(.35,.62),vec2(.134,.083),aa);
	furniture += panel(desk-vec2(.35,.72),vec2(.016,.056),aa);
	furniture += panel(desk-vec2(.74,.741),vec2(.011,.258),aa);
	float shade = panel(desk-vec2(.74,.48),vec2(.095+(desk.y-.48)*.36,.066),aa);
	vec2 spread = desk-vec2(.74,.48);
	paint += lamp*lit*(.63/(1.+22.*dot(spread,spread)));
	paint *= 1.-.77*min(furniture,1.);
	paint = mix(paint,lamp*(.49+lit),shade);
	float drop = .02+.55*fract(id*13.);
	float blind = 1.-smoothstep(drop-aa,drop+aa,front.y);
	float slat = stroke(fract(front.y*19.)-.5,.18,aa*16.);
	float drape = smoothstep(.27+.21*fract(id*9.),.5,abs(front.x-.5));
	paint = mix(paint,vec3(.42,.44,.48)*(.74+.26*slat),blind*.8);
	paint *= 1.-.61*drape;
	if (comic) paint = mix(paint,floor(paint*6.+.5)/6.,.59);
	return paint;
}
