// One screen of ink, in display pixels. Keep the print grid stationary in pans.
uniform sampler2D newsprint : filter_linear_mipmap, repeat_enable;
uniform vec4 cutout = vec4(0.);
uniform vec4 rips;
uniform vec3 layout_id;
uniform vec2 tear = vec2(0.);
uniform float ink_clock = 0.;
uniform float print_hit = 0.;
uniform float warning_ink = 0.;
uniform float panel_energy = 0.;
vec3 press(vec3 c, vec2 p, vec2 uv, float line, float speed, float depth) {
	float l = clamp(dot(c,vec3(.26,.62,.12)),0.,1.);
	vec2 grid = vec2(p.x+p.y,p.y-p.x);
	float hatch = smoothstep(.27,.46,abs(fract(grid.x/8.)-.5));
	float crosshatch = smoothstep(.28,.45,abs(fract(grid.y/9.)-.5));
	float dot_size = length(fract(grid/9.)-.5);
	float tone = 1.-smoothstep(.36-.31*l,.47-.31*l,dot_size);
	float shadow = 1.-smoothstep(.19,.52,l);
	float paper = paper_enabled ? 1. : 0.;
	vec3 ink = line_color.rgb;
	if (web_quality_mode == 4) {
		float red = smoothstep(.16,.43,c.r-max(c.g,c.b));
		vec3 silver = mix(vec3(.019,.025,.055),vec3(.98,.97,.9),smoothstep(.16,.76,l));
		c = mix(silver*(1.-paper*shadow*.42*(hatch+crosshatch)),vec3(.89,.052,.09),red);
	} else if (web_quality_mode == 5) {
		c = mix(vec3(l),c,1.39)+vec3(.09,.015,.19)*shadow;
		c += vec3(.15,.09,-.04)*smoothstep(.66,.89,l);
		c *= 1.-paper*tone*.32*(1.-l);
		ink = mix(vec3(.055,.018,.17),vec3(.06,.94,1.),step(.5,uv.x)*.62);
		if(speed>.04) {
			vec3 offset = textureLod(screen_tex,uv+(uv-travel_focus)*speed*.048,0.).rgb;
			c.rb = mix(c.rb,offset.rb,speed*vec2(.61,.22));
		}
	} else if (web_quality_mode == 6) {
		c *= .64+.21*smoothstep(.26,.29,l)+.22*smoothstep(.56,.59,l);
		c += vec3(.12,.1,.065)*smoothstep(.78,.8,l);
		c *= 1.-paper*shadow*hatch*.34;
		line = min(1.,line*1.55);
		ink = vec3(.014,.01,.052);
	} else if (web_quality_mode == 7) {
		c = mix(vec3(.15,.125,.21),vec3(1.,.918,.71),clamp(c*1.18-.08,0.,1.));
		c *= 1.-paper*(1.-l)*tone*.55;
		ink = vec3(.135,.09,.15);
	} else if (web_quality_mode == 8) {
		vec3 pigment = mix(vec3(.19,.25,.48),vec3(1.,.85,.64),l);
		c = mix(c,pigment,.34);
		c = mix(c,vec3(.97,.955,.92),.15+.32*(1.-smoothstep(.0,.001,depth)));
		line *= .42;
		ink = c*vec3(.59,.64,.8);
	} else if (web_quality_mode == 9) {
		// The sky keeps its gradients. Midtones get a coarse photocopy screen.
		float speck = fract(dot(floor(p/2.),vec2(.1237,.7891)));
		float teeth = fract(dot(floor(p/vec2(12.,5.)),vec2(.177,.78)));
		float grey = l+paper*(.067*(teeth-.5)+.092*(speck-.5));
		vec3 carbon = vec3(.047,.026,.098);
		vec3 news = vec3(.985,.945,.805);
		vec3 hot = mix(vec3(.98,.018,.37),vec3(.02,.89,.95),print_hit);
		vec3 acid = vec3(.78,.99,.09);
		// Let the original stock choose the ink. Separating cool glass,
		// warm masonry and newsprint preserves depth in a dense street.
		float cool = smoothstep(.015,.18,c.b-c.r);
		float lemon = smoothstep(.14,.39,c.g-c.b);
		vec3 key_ink = mix(hot,vec3(.02,.76,.87),cool);
		key_ink = mix(key_ink,acid,lemon);
		vec3 print_rgb = mix(carbon,key_ink,smoothstep(.27,.40,grey));
		print_rgb = mix(print_rgb,news,smoothstep(.51,.665,grey));
		print_rgb *= 1.-paper*(hatch*.12+tone*.16*shadow);
		float dots = length(fract(grid/13.)-.5);
		float coverage = smoothstep(.34,.63,l);
		print_rgb = mix(print_rgb,carbon,.39*paper*(1.-smoothstep(.08,.22,dots))*coverage);
		c = mix(print_rgb+.42*(c-l),mix(c,news,.42)-vec3(hatch*.052*paper),1.-smoothstep(.00001,.0003,depth));
		// Keep the printed stock in the middle, pull the saturated plates
		// toward the gutters without filling the dark type with color.
		vec2 rim_uv = abs(uv-.5)*2.;
		float rim_dye = smoothstep(.46,1.03,max(rim_uv.x,rim_uv.y));
		vec3 copy = mix(carbon,news,smoothstep(.08,.86,grey));
		// Lift only chroma in the middle values, preserving the ink/paper contrast.
		vec3 dye = c - vec3(dot(c,vec3(.26,.62,.12)));
		float mid = smoothstep(.13,.37,grey)*(1.-smoothstep(.56,.81,grey));
		float tint = .19*mid*(1.-rim_dye)*smoothstep(.00002,.00024,depth);
		c = mix(copy,c,.16+.54*rim_dye) + tint*dye;
		ink = mix(carbon,acid,shadow*rim_dye);
		// Two independent torn exposures. Replace only the pixels in each
		// rip, keeping the live street geometry legible inside the newsprint.
		if (tear.x>.01 && paper>.5) {
			vec2 frame = layout_id.x<2. ? uv : uv.yx;
			if (mod(layout_id.x,2.)>.5) frame = 1.-frame;
			float right = step(.5,frame.x);
			vec2 roll = mix(rips.xy,rips.zw,right);
			float id = fract(tear.y + roll.y);
			float x = min(frame.x,1.-frame.x);
			float y = mix(.13,.87,roll.x);
			float slope = (.5-y)*1.25 + .68*(roll.y-.5);
			float reach = (.22+.26*fract(id*7.3))*tear.x;
			float u = x/max(reach,.01);
			float fold = .2+.45*fract(id*5.3);
			float kind = mod(layout_id.z+right*floor(roll.y*6.),6.);
			float sign_y = roll.y>.5 ? 1. : -1.;
			float zig = 0.;
			if (kind<1.) zig = .14*smoothstep(fold-.02,fold+.02,u)-.31*max(0.,u-fold);
			else if (kind<2.) zig = .075*abs(fract(u*3.)-.5)*2.;
			else if (kind<3.) zig = .09*floor(u*4.)-.32*u;
			else if (kind<4.) zig = .19*abs(u-fold);
			else if (kind<5.) zig = .14*max(0.,1.-abs(u-fold)*7.);
			else slope *= .12;
			float path = y+slope*(x-.12)+sign_y*zig;
			float width = (.045+.11*fract(id*9.7))*tear.x;
			float rag = .013*(teeth-.5)+.006*(speck-.5);
			float strip = abs(frame.y-path)-width*(1.-u);
			float bolt = abs(frame.y-path+sign_y*(.12+.17*id)*tear.x)-.04*tear.x*(.96-u);
			if (layout_id.y<2. && right>.5) u=2.;
			if (layout_id.y==2. && right<.5) u=2.;
			if (layout_id.y<4. || (layout_id.y==4. && right>.5)) bolt=2.;
			if (layout_id.y==5. && right<.5) strip=2.;
			float edge = min(strip,bolt)+rag;
			if (edge<.009 && u<1. && !(cutout.w>0. && depth>=cutout.w && distance(uv,cutout.xy)<cutout.z)) {
				vec2 slice = uv+vec2(.025*sign(slope),-.014)*tear.x;
				vec3 city = textureLod(screen_tex,clamp(slice,vec2(.001),vec2(.999)),0.).rgb;
				float light = smoothstep(.18,.74,dot(city,vec3(.24,.62,.14)));
				float angle = (roll.y-.5)*1.5;
				vec2 page = mat2(vec2(1.,-angle),vec2(angle,1.))*vec2(p.x,-p.y)/(930.+610.*roll.x)+vec2(id,fract(id*8.));
				float type = textureLod(newsprint,page,0.).r;
				vec3 stock = bolt<strip ? vec3(1.,.96,.94) : news*(.33+.67*light);
				vec3 dye = bolt<strip ? vec3(.81,.016,.51) : carbon;
				c = mix(stock,dye,clamp(type*.93+.09*tone,0.,1.));
				if (edge>-.004) c = edge>.004 ? hot : carbon;
				line = 0.;
			}
		}
		// Restrict the extra depth taps to a small box around the performer.
		vec2 rel = (uv-cutout.xy)/max(cutout.z,.001);
		if (cutout.w>0. && abs(rel.x)<.79 && abs(rel.y)<1.15) {
			float tick = floor(ink_clock*9.);
			float chip = fract(dot(floor(p/vec2(6.,4.)),vec2(.37,.63))+tick*.391);
			float here = step(cutout.w,depth);
			if (here>.5) {
				float patch = fract(dot(floor((rel+vec2(.0,floor(ink_clock*6.)*.031))*vec2(3.,9.)),vec2(.32,.81)));
				vec3 fabric = mix(carbon,news,smoothstep(.37,.46,grey));
				c = mix(c,fabric,.66*smoothstep(.59,.66,patch)*paper);
				c += .09*paper*(chip-.5);
			} else {
				vec2 delta = vec2(.003,.005)*(.76+chip);
				float a = max(textureLod(depth_tex,uv+delta,0.).r,textureLod(depth_tex,uv-delta,0.).r);
				float b = max(textureLod(depth_tex,uv+vec2(delta.x,-delta.y),0.).r,textureLod(depth_tex,uv+vec2(-delta.x,delta.y),0.).r);
				if (max(a,b)>=cutout.w) {
					c = mix(a>b?acid:hot,news,.4+.59*step(.3,chip));
					line=0.;
				}
			}
		}
	}
	if(speed>.08 && web_quality_mode!=8) {
		vec2 ray=uv-travel_focus;
		float sector=atan(ray.y,ray.x)*48.;
		float length_mask=fract(floor(sector)*.618034);
		float slash=smoothstep(.89,1.,fract(sector))*smoothstep(.5,.95,length_mask);
		c += speed*slash*vec3(.24,.21,.16);
	}
	if (warning_ink > .001 || panel_energy > .001) {
		vec2 rim = abs(uv-.5)*2.;
		float gutter = max(rim.x+.048*rim.y,rim.y+.024*rim.x);
		float border = smoothstep(.926,1.038,gutter);
		c=mix(c,vec3(.96,.038,.059),.62*warning_ink*border);
		c+=vec3(.18,.128,.062)*panel_energy*border*(1.-tone);
	}
	return mix(c,ink,line);
}
