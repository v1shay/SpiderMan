shader_type sky;
render_mode disable_fog;
uniform sampler2D paper: filter_linear_mipmap, repeat_enable;

uniform vec3 high;
uniform vec3 low;
uniform vec3 shade;
uniform vec3 pearl;
uniform vec3 flame;
global uniform vec3 atlas_sun;
uniform vec3 capture_sun;
uniform vec3 capture_side;
global uniform vec2 atlas_motion;
uniform float capture_clock;
uniform float capture_rotation;
uniform float dark;
uniform float cover;
uniform float stars;
uniform float beams;
uniform float ring;
uniform float comet;
uniform float aurora;
uniform float electric;
uniform float flash;
uniform float ink;
uniform float ash;
uniform float cloudsea;
uniform float storm;
uniform float print_strength;
float field(vec2 uv){return textureLod(paper,uv,0.6).r;}
vec2 spin(vec2 p,float angle){
	float c=cos(angle),s=sin(angle);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
float streak(vec2 p,float size,float width){
	float t=clamp(-p.x/size,0.,1.);
	return (1.-smoothstep(width*.34,width,abs(p.y)/(1.+t*4.)))*(1.-smoothstep(.0,1.,t))*step(p.x,.0);
}
float hash(vec2 p){vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));a+=dot(a,a.yzx+19.19);return fract((a.x+a.y)*a.z);}
float constellations(vec2 v,float k){
	vec2 cell=floor(v);
	vec2 u=fract(v)-.5;
	float seed=hash(cell);
	if(seed<.87)return 0.;
	float t=length(u+.6*vec2(hash(cell+83.),hash(cell-29.))-.3);
	return (1.-smoothstep(.0,.026+.068*pow(seed,36.),t))*(.75+.25*sin(atlas_motion.x*1.7+seed*213.))*k;
}
// Angular cloud sheets meet continuously overhead. The first noise pass
// bends the wind into curls, the second breaks their edges into wisps.
float billow(vec2 p){
	vec2 flow=vec2(field(p*.62),field(p*.69+5.43))-.5;
	p+=.044*spin(flow,2.6*flow.x);
	float n=field(p);
	return .56*n+.248*field(p*2.37+.046*flow)+.13*field(p*5.12)+.062*field(p*10.7);
}
void sky(){
	vec3 hazeColor=1.055*pow(max(vec3(.001),mix(low,high,.28)*(.54-.22*dark)),vec3(.416667))-.055;
	if(!AT_CUBEMAP_PASS && EYEDIR.y<=-.025){
		COLOR=max(hazeColor,vec3(.00001));
	}else{
	vec3 orb=AT_CUBEMAP_PASS?capture_sun:atlas_sun;
	vec3 side=AT_CUBEMAP_PASS?capture_side:normalize(cross(orb,vec3(0.,1.,0.)));
	float clock=AT_CUBEMAP_PASS?capture_clock:atlas_motion.x;
	float panorama_rotation=AT_CUBEMAP_PASS?capture_rotation:atlas_motion.y;
	vec3 d=normalize(EYEDIR);
	float h=max(0.,d.y);
	float facing=dot(d,orb);
	vec3 up=cross(side,orb);
	vec2 plane=vec2(dot(d,side),dot(d,up));
	float r=length(d-orb);
	
	vec3 color=mix(low,high,pow(smoothstep(-.065,.76,h),.48));
	color+=flame*(.075*pow(max(facing,0.),4.)+.54*exp(-6.8*r)+.63*exp(-21.*r));
	d.xz=spin(d.xz,panorama_rotation);
	vec2 dome=d.xz/(.84+h);
	vec2 wind=vec2(clock*.0017,clock*.00031);
	if(!AT_CUBEMAP_PASS && stars>0. && h>.012){
		color+=stars*smoothstep(.012,.27,h)*(constellations(dome*69.,.74)+constellations(dome*144.,.36))*vec3(.76,.88,1.);
	}
	if(aurora>.001){
		vec2 a=d.xz/(1.+h*.21);
		float curve=field(a*.16+wind*.63)+.065*sin(8.*a.x+clock*.12);
		float edge=h-.12-curve*.56;
		float curtain=exp(-abs(edge)*mix(48.,5.,step(0.,edge)))*(.22+field(a*2.5+wind));
		curtain+=.36*exp(-20.*abs(edge+.115));
		color+=aurora*curtain*mix(vec3(.01,.81,.38),vec3(.32,.08,.96),smoothstep(.12,.55,edge));
	}
	float radius=mix(.038,.051,dark)+.033*ring;
	float disc=1.-smoothstep(radius-.0015,radius+.0015,r);
	if(disc>0.){
	vec3 body=mix(flame*3.4,vec3(.52,.88,1.28)*(.49+1.12*field(plane*5.3)),dark);
	color=mix(color,mix(body,vec3(.009,.003,.016),ring),disc);
	}
	if(ring>0.)color+=ring*vec3(2.9,.76,.12)*exp(-abs(r-radius)*138.);
	if(comet>.001&&facing>.0){
		vec2 p=spin(plane-vec2(-.16,.04)+vec2(.18,.13)*sin(clock*.069),-.92);
		p.x=-p.x;
		vec2 q=p+vec2(-.066,.013-.064*p.x);
		vec3 a=vec3(.17,.62,1.3)*(streak(p,.82,.003)+.25*streak(p,.72,.012)+4.*exp(-length(p)*173.));
		a+=vec3(1.,.2,.47)*(streak(q,.62,.002)+2.*exp(-length(q)*185.));
		color+=comet*a;
	}
	// Both cloud masks vanish below the horizon. The cloud sea still needs haze.
	float altitude=smoothstep(-.03,.16,d.y);
	float haze=0.,clouds=0.;
	if(altitude>0. || cloudsea!=0.){
		vec2 p=d.xz/(.54+h);
		vec2 w=p*.134+wind;
		vec2 drift=vec2(field(w+.73),field(w+.24))-.5;
		haze=field(p*vec2(.14,.22)+wind*.57+drift*.08);
		float veils=smoothstep(.48,.78,haze)*altitude;
		if(altitude>0.){
			float cirrus=field(vec2(p.x+p.y*.23,p.y)*.28+wind*.48+drift*.071);
			float veil=smoothstep(.49,.71,cirrus*.51+haze*.49)*altitude;
			color=mix(color,pearl,.095*veils+.26*veil);
		}
		color+=vec3(.16,.31,.62)*dark*exp(-r*12.)*(1.-storm);
		if(d.y>-.023){
			w+=.068*spin(drift,4.1*drift.y);
			w.y+=.011*sin(w.x*39.+clock*.06);
			float blend=.47*(1.-smoothstep(.34,.80,h));
			vec2 ribbon=vec2(0.);
			float shelf=0.,shelfBase=0.;
			if(blend>0.){
				float lon=atan(d.z,d.x+.0000001)/6.2831853;
				ribbon=vec2(lon,h*.43+.21)+wind*.73;
				vec2 curl=vec2(field(ribbon+.37),field(ribbon+.72))-.5;
				ribbon+=.089*spin(curl,3.6*curl.x);
				shelfBase=field(ribbon);
				shelf=shelfBase*.56+.25*field(ribbon*2.+.03*curl)+.13*field(ribbon*5.)+.06*field(ribbon*11.);
			}
			float n=mix(billow(w),shelf,blend);
			float mask=n-.58+cover*.11+.041*veils-.052*h;
			mask-=.14*(1.-smoothstep(.04,.29,r))*(1.-storm);
			clouds=smoothstep(-.008,.007,mask)*smoothstep(-.023,.057,d.y);
			if(clouds>0.){
				float slope=field(w+.008*normalize(spin(orb.xz,panorama_rotation)-p*.37+vec2(.001)))-field(w);
				if(blend>0.)slope=mix(slope,field(ribbon+vec2(.002,-.008))-shelfBase,blend);
				float volume=clamp(.64-1.12*mask+slope*1.46-h*.17+.105*facing,0.,1.);
				float cel=.39*smoothstep(.29,.33,volume)+.38*smoothstep(.53,.55,volume)+.23*smoothstep(.74,.76,volume);
				vec3 cotton=mix(shade,pearl,mix(volume,cel,.64));
				float rim=(1.-smoothstep(.002,.017,mask))*smoothstep(-.05,.13,slope+.085*facing);
				cotton=mix(cotton,pearl*1.34,rim*.89);
				cotton*=1.-(.18+.49*ink)*smoothstep(.0,.003,mask)*(1.-smoothstep(.003,.006,mask))*(1.-rim);
				if(!AT_CUBEMAP_PASS){
					vec2 dotpos=fract(spin(dome,.61)*335.)-.5;
					float dots=1.-smoothstep(.14,.31,length(dotpos));
					cotton*=1.-dots*print_strength*(1.-volume);
				}
				color=mix(color,cotton,clouds*.974);
			}
		}
	} else {
		color+=vec3(.16,.31,.62)*dark*exp(-r*12.)*(1.-storm);
	}
	if(beams>0. && facing>=0. && plane.y<-.04){
	float rays=field(vec2(clamp(plane.x/max(.04,-plane.y),-2.,2.)*.08,clock*.0007));
	color+=beams*vec3(1.4,1.08,.57)*smoothstep(.46,.68,rays)*step(.0,facing)*smoothstep(.04,.24,-plane.y)*(1.-smoothstep(.3,1.55,abs(plane.x)/max(.04,-plane.y)))*exp(-3.8*r);
	}
	if(electric>.001 && facing>.0){
		vec2 bolt=plane-vec2(.21,.0);
		float v=bolt.y*28.;float displace=(mix(hash(vec2(floor(v),27.)),hash(vec2(floor(v)+1.,27.)),fract(v))-.5)*.065+(field(vec2(bolt.y*4.6,1.21))-.5)*.029;
		float line=abs(bolt.x+displace-.48*bolt.y);
		float fork=abs(bolt.x+.69*displace+.39*bolt.y);
		float strike=exp(-line*430.)+.32*exp(-line*33.)+.6*exp(-fork*680.)*(1.-smoothstep(-.012,.01,bolt.y));
		color+=electric*vec3(2.,1.36,3.4)*strike*(.62+flash)*smoothstep(.0,.11,h)*(1.-smoothstep(.12,.31,bolt.y));
	}
	color+=flash*vec3(.19,.14,.32)*(.36+clouds);
	color=mix(color,low,.58*(1.-smoothstep(-.05,.068,h)));
	color=mix(color,mix(shade,pearl,haze),cloudsea*(1.-smoothstep(.0,.13,d.y)));
	color=mix(color,vec3(dot(color,vec3(.27,.61,.12))),ash);
	if(!AT_CUBEMAP_PASS)color=mix(hazeColor,color,smoothstep(-.025,.085,EYEDIR.y));
	COLOR=max(color,vec3(.00001));
	}
}
