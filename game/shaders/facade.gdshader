shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/city_glass.gdshaderinc"

uniform sampler2D newsprint : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D masonry_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec4 shadow_color : source_color = vec4(.43,.34,.61,1.);
uniform vec4 sun_color : source_color = vec4(1.,.87,.64,1.);
uniform vec3 sun_direction;
uniform vec3 glass_reflection : source_color;
uniform vec4 window_inset;
uniform float interior_light;
uniform int family;
uniform vec2 uv_scale = vec2(1.);
uniform vec2 uv_offset;
uniform float night;
global uniform vec3 city_wall_contact;

varying vec3 position_ws;
varying vec3 normal_ws;

void vertex() {
	position_ws = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	normal_ws = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	UV = UV * uv_scale + uv_offset;
}

float noise_id(vec2 id) {
	vec3 p = fract(id.xyx * vec3(.1031,.103,.0973));
	p += dot(p,p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float stroke(float x, float width, float aa) {
	return 1. - smoothstep(max(0.,width-aa),width+aa,abs(x));
}

#include "res://shaders/window_details.gdshaderinc"
#include "res://shaders/pasteup.gdshaderinc"

// World-space courses keep the joints aligned across texture seams.
// Filter the mortar and bevels separately as they shrink below a pixel.
vec3 courses(vec3 paint, vec2 wall, bool brick, float light) {
	vec2 size = brick ? vec2(.345,.137) : vec2(1.24,.56);
	vec2 cell = wall / size;
	vec2 pixel = max(fwidth(cell),vec2(.0001));
	float fade = 1.-smoothstep(.06,.37,max(pixel.x,pixel.y));
	if (fade <= 0.) return paint;
	cell.x += .5 * mod(floor(cell.y),2.);
	vec2 joint = fract(cell);
	vec2 edge = min(joint,1.-joint) * size;
	float aa = max(.0004,.52 * max(pixel.x*size.x,pixel.y*size.y));
	float width = brick ? .005 : .006;
	float grout = stroke(min(edge.x,edge.y),width,aa);
	float lip = stroke(joint.y*size.y-width*1.55,width*.52,aa);
	float tone = noise_id(floor(cell))-.5;
	vec3 block = paint * (1.+tone*(brick ? .265 : .105));
	block *= 1.-grout*(brick ? .40 : .28);
	block += vec3(1.,.81,.67) * lip * (.045+.066*light);
	return mix(paint,block,fade);
}

void fragment() {
	vec3 n = normalize(normal_ws);
	vec3 to_eye = CAMERA_POSITION_WORLD - position_ws;
	float range_m = length(to_eye);
	vec3 eye = normalize(to_eye);
	n = faceforward(n,-eye,n);
	float daylight = smoothstep(-.42,.75,dot(n,sun_direction));
	float open = smoothstep(1.,44.,position_ws.y);
	bool print_style = web_quality_mode == 0 || web_quality_mode >= 4;
	bool realistic = web_quality_mode == 3;
	bool low = web_quality_mode == 2;
	vec3 key = mix(shadow_color.rgb, sun_color.rgb, .18 + .82 * daylight);
	float glass_area = family == 0 ? 1. : 0.;
	float paper_width = 0.;
	if (web_quality_mode==9) paper_width = max(length(dFdx(position_ws)),length(dFdy(position_ws)));
    float face = noise_id(vec2(floor(dot(position_ws,n)*.5+.5),float(family)));
	// Freestanding glass and flat wall styles replace the painted layer.
	// Keep gradients valid for mip selection across roof/wall boundaries.
	vec2 du = dFdx(UV);
	vec2 dv = dFdy(UV);
	bool painted = family == 0 ? low : (abs(n.y) >= .6 || realistic || print_style);
	vec3 paint = vec3(0.);
	if (painted) paint = surface_color(textureGrad(albedo_texture, UV, du, dv).rgb);
	vec3 result = paint * surface_color(key);
	if (family > 0 && abs(n.y) < .6) {
		// Keep the carved surrounds from the original art. The wall,
		// reveals, sashes and glass are independent material layers.
		vec2 tile = UV * 3.;
		vec2 q = fract(tile);
		vec2 span = window_inset.zw-window_inset.xy;
		vec2 uv = (q - window_inset.xy)/span;
		float aa = clamp(max(fwidth(tile.x),fwidth(tile.y))*.95,.001,.19);
		// Stable room lighting as the camera crosses a face.
		float room = noise_id(floor(tile) + floor(n.xz * 17.) + floor(dot(position_ws,n)*.5+.5));
		float near_weight = 1.-smoothstep(19.,65.,range_m*(1.+city_detail_pressure*1.8));
		near_weight *= 1.-smoothstep(.009,.046,aa);
		bool close_detail = near_weight > .001 && (realistic || print_style);
		float incidence = max(.24,dot(n,eye));
		vec2 ray = vec2(dot(eye.xz,vec2(n.z,-n.x)),-eye.y)/incidence;
		vec2 rim = min(uv,1.-uv);
		if (family == 1) rim.y = min(rim.y,uv.y - .145*pow(abs(uv.x*2.-1.),2.));
		float d = min(rim.x,rim.y);
		float pane = smoothstep(-aa,aa,d);
		float reveal = smoothstep(-.085,-.026,d) * (1.-smoothstep(-.023,.0,d));
		float apron = smoothstep(-.104,-.085,rim.x);
		float sill = stroke(uv.y - 1.045,.027,aa)*apron;
		float bead = stroke(d+.037,.006,aa);
		float edge = stroke(d+.015,.015,aa);
		float fade = 1.-smoothstep(.035,.155,aa);
		bool brick = family == 1 || family == 3;
		bool alloy = family == 2 || family == 5;
		vec2 wall = vec2(dot(position_ws.xz,vec2(n.z,-n.x)), -position_ws.y);
		vec3 stock = family == 1 ? vec3(.66,.32,.22) : (family == 2 ? vec3(.28,.36,.47) :
			(family == 3 ? vec3(.60,.27,.19) : (family == 4 ? vec3(.82,.71,.54) :
			(family == 5 ? vec3(.18,.40,.44) : vec3(.76,.71,.63)))));
		stock *= mix(vec3(.83,.89,1.),vec3(1.1,.97,.87),face);
		float luma = dot(paint,vec3(.25,.62,.13));
		float ornament = smoothstep(.035,.145,luma) * (1.-smoothstep(.0,.16,-d));
		if (low) {
			result = mix(stock, vec3(.12,.21,.33)+.12*room, step(0.,d));
			result *= .73 + .27 * step(.5,daylight);
		}
#ifndef PHONE_FLAT
		else {
			if (print_style) {
				// Broad two-tone light shapes, broken ink in deep shade and
				// a narrow warm registration edge on the sunward moulding.
				float cut = smoothstep(.36,.48,daylight + .14 * open);
				vec3 shaded = mix(vec3(.38,.42,.69),surface_color(shadow_color.rgb),.34);
				vec3 sunlit = mix(vec3(1.12,.88,.68),surface_color(sun_color.rgb),.34);
				vec3 color = mix(stock,paint,(brick ? .22 : .38) + .17 * ornament);
				result = color * mix(shaded,sunlit,cut) * (.82 + .24 * open);
				result += vec3(.115,.055,.14)*(1.-cut);
				vec2 screen = vec2(FRAGCOORD.x+FRAGCOORD.y,FRAGCOORD.y-FRAGCOORD.x)*.158;
				vec2 dot_pos = fract(screen)-.5;
				float ink = 1.-smoothstep(.035,.095,dot(dot_pos,dot_pos));
				result *= 1.-ink * (.13+.15*(1.-cut)) * fade;
				if (!alloy) result = courses(result,wall,brick,cut);
				float accent = stroke(uv.x+.05,.007,aa) * smoothstep(-.06,.0,rim.y);
				result += vec3(.26,.072,.054)*accent*fade;
				// Wall-space screen prints. Windows and reflections are composited over them.
				if (web_quality_mode == 9) {
                    float run = fract(face*9.1);
                    if (run < .34) result *= vec3(.48,1.08,1.34);
                    else if (run < .57) result *= vec3(1.11,1.13,.46);
                    else if (run < .73) result *= .59;
                }
                if (web_quality_mode == 9 && range_m < 112.) {
                    vec3 pasted = paste_sheet(result,wall,face,paper_width);
                    if (range_m<55.) {
                        vec3 small = paste_sheet(pasted,wall*1.9+vec2(2.1,1.4),face+.35,paper_width*1.9);
                        pasted=mix(pasted,small,1.-smoothstep(32.,55.,range_m));
                    }
                    result=mix(result,pasted,1.-smoothstep(68.,112.,range_m));
                } else if (web_quality_mode >= 5 && range_m < 155.) {
					vec2 block = wall / vec2(17.,22.) + vec2(face,.27);
					vec2 poster = fract(block)-.5;
					float edition = noise_id(floor(block)+face);
					float edge = max(abs(poster.x),abs(poster.y));
					float mask = (1.-smoothstep(.39,.4,edge))*smoothstep(.66,.71,edition);
					vec2 stripe=vec2(poster.x+.62*poster.y,poster.y-.36*poster.x);
					float sun = 1.-smoothstep(.204,.211,length(poster+vec2(.06,.095)));
					float bands = smoothstep(.41,.46,fract(stripe.x*9.));
					float towers = step(.13-.23*noise_id(vec2(floor(poster.x*13.),edition)),poster.y);
					vec3 enamel = mix(vec3(.088,.077,.23),vec3(.18,.73,.84),bands*.6);
					enamel=mix(enamel,vec3(.99,.21,.18),sun);
					enamel=mix(enamel,vec3(.072,.031,.14),towers);

					if (web_quality_mode==6) mask*=.3;
					if (web_quality_mode==8) mask*=.42;
					result=mix(result,enamel*(.6+.43*cut),mask*(1.-smoothstep(92.,155.,range_m))*.84);
				}
			} else if (realistic) {
				// Continuous real-world masonry and cut stone instead of
				// retinting the printed brick pattern once per window.
				vec3 natural = stock * (.91+.16*q.x);
				if (!alloy) {
					vec2 st = wall * (brick ? .34 : .21);
					vec3 mineral = surface_color(texture(masonry_map,st).rgb);
					float detail = dot(mineral,vec3(.29,.56,.15));
					float relief = clamp((dFdx(detail) - dFdy(detail)) * 1.24,-.09,.09);
					float stains = (.54 + detail + relief) * (.93+.07*open);
					// Water and dust collect at the two ends of a sill.
					float streak = stroke(abs(uv.x-.5)-.525,.069,aa+.031);
					streak *= smoothstep(1.04,1.09,uv.y)*(1.-smoothstep(1.09,1.33,uv.y));
					stains *= 1.-streak*clamp(.59-detail*.57,.12,.47)*near_weight;
					natural = stock * clamp(stains,.55,1.29);
					if (!brick) natural = courses(natural,wall,false,daylight);
				}
				result = mix(natural,paint,.085+ornament*.52);
				result *= mix(vec3(.54,.63,.79),vec3(1.06,.95,.84),daylight)*(.83+.17*open);
				result *= mix(vec3(.98),surface_color(key),.27);
			} else {
				result = stock * (.71 + .29*daylight) * (.88 + .12*open);
			}
			if (alloy) {
				float flute = abs(fract(q.x*13.)-.5);
				float joint = stroke(flute,.044,aa*13.);
				float gleam = stroke(flute-.077,.025,aa*13.);
				result *= 1.+(.16*gleam-.34*joint)*fade;
			}
			if (close_detail && d < .0) {
				vec3 dressed = trim_detail(result,uv,face,daylight,aa,print_style);
				float shade = stroke(uv.y-1.095,.021,aa+.013)*apron;
				dressed *= 1.-.28*shade;
				result = mix(result,dressed,near_weight);
			}
			// A recessed reveal, warm edge of the trim, and projecting sill.
			result *= 1.-(.46*reveal+.47*edge)*fade;
			result += vec3(.24,.19,.115)*bead*fade;
			result = mix(result,stock*(.49+.53*daylight),sill*fade);
			result += vec3(.27,.22,.17)*stroke(uv.y-1.023,.006,aa)*apron*fade;
			result *= 1.-.42*stroke(uv.y-1.079,.009,aa)*apron*fade;
		}
		if (!low) result += vec3(.048,.023,.009)*(1.-open)*(1.-daylight)*fade;
		result *= mix(vec3(1.),vec3(.43,.52,.69),night);
		if (pane > .0 && !low) {
			vec2 bars = family == 1 ? vec2(4.,5.) : (alloy ? vec2(2.,1.) : vec2(2.,2.));
			vec2 grid = (fract(uv*bars+.5)-.5)/bars;
			float line = max(stroke(grid.x,.012,aa),stroke(grid.y,.009,aa))*fade;
			float shade = smoothstep(.01,.15,min(uv.y,uv.x*.82));
			vec3 reflected = architectural_glass(eye,n,position_ws,SCREEN_UV,glass_reflection,sun_direction,sun_color.rgb,room,range_m);
			vec3 glass = surface_color(reflected);
			glass *= mix(vec3(.75,.88,1.),vec3(1.,.96,.94),room);
			if (print_style) {
				float slash = fract(.48*uv.x + .31*uv.y + room + .07*eye.y);
				float shine = stroke(slash-.415,.034,aa) + stroke(slash-.47,.006,aa);
				glass += vec3(.086,.104,.11)*shine*fade;
			}
			vec3 metal = mix(vec3(.055,.078,.117), vec3(.15,.21,.24),daylight);
			float interior = smoothstep(.56,.92,room) * interior_light;
			vec2 inside = uv-ray*.094;
			float blind = .8+.2*step(.5,fract(inside.y*15.));
			float light = smoothstep(.055,.22,inside.y) * (1.-smoothstep(.64,.98,inside.y));
			vec3 distant_light = mix(vec3(.94,.46,.145),vec3(.35,.71,.97),step(.876,room))*light*blind*interior*fade;
			if (close_detail) {
				vec3 room_color = room_view(uv,ray,room,aa,interior,print_style);
				float transmit = (.23+.21*room+.28*interior)*smoothstep(.25,.90,incidence);
				transmit *= 1.-.73*city_mirror_weight;
				glass = mix(glass,room_color,transmit*near_weight);
				glass += distant_light*(1.-near_weight);
			} else {
				glass += distant_light;
			}
			glass *= mix(.72,1.,shade);
			float spec = max(stroke(grid.y+.006,.0018,aa),stroke(grid.x+.008,.002,aa))*fade;
			spec *= 1.-smoothstep(.009,.027,aa);
			glass = mix(glass,metal,line*.94) + vec3(.27,.24,.19)*spec;
			if (close_detail) {
				// Offset the inner opening along the eye ray. The near
				// jamb occludes the pane as the viewer moves sideways.
				vec2 rear = uv-ray*(alloy ? .024 : .068);
				float cut = opening(rear);
				float recess = 1.-smoothstep(-aa,aa,cut);
				float bottom = smoothstep(.88,1.,rear.y);
				vec3 jamb = mix(stock,metal,.42)*(.44+.28*daylight+.51*bottom);
				jamb *= 1.-.46*night;
				glass *= 1.-.31*near_weight*(1.-smoothstep(.0,.073,cut));
				glass = mix(glass,jamb,recess*near_weight);
			}
			glass_area = pane;
			result = mix(result,glass,pane);
		}
#endif
	}
#ifndef PHONE_FLAT
	else if (family == 0) {
		// Individually modelled panes retain their authored frames.
		if (!low) {
			float room = noise_id(floor(position_ws.xy/3.) + floor(position_ws.z/3.));
			result = surface_color(architectural_glass(eye,n,position_ws,SCREEN_UV,glass_reflection,sun_direction,sun_color.rgb,room,range_m));
			result += vec3(.8,.42,.18)*smoothstep(.7,.96,room)*interior_light;
		}
	}
	// Project the print in building space so it stays fixed under camera motion.
	// Two sizes of the same atlas keep distant headlines legible.
	if (web_quality_mode==9) {
		vec2 sheet = abs(n.y)>.6 ? position_ws.xz : vec2(dot(position_ws.xz,vec2(n.z,-n.x)),-position_ws.y);
		sheet += vec2(sheet.y*.073,-sheet.x*.073);
		vec2 offset = vec2(face,fract(face*31.));
		float lod = log2(max(1.,paper_width*28.));
		float lettering = textureLod(newsprint,sheet/36.+offset,clamp(lod,0.,6.)).r;
		float blocks = textureLod(newsprint,sheet/112.+offset.yx,clamp(lod-1.65,0.,6.)).r;
		float letter = mix(lettering,blocks,smoothstep(58.,124.,range_m));
		float text = smoothstep(.12,.66,letter);
		float shade = clamp(dot(result,vec3(.25,.63,.12)),0.,1.);
		vec3 stock = vec3(.99,.93,.81)*(.53+.46*shade);
		vec3 printed = mix(stock,vec3(.034,.019,.072),text);
		float amount = mix(.72,.27,glass_area);
		result = mix(result,printed,amount);
	}
	// Soft contact on both surfaces anchors the climber at a window edge.
	if (city_mirror_weight > .001 && !low) {
		vec3 delta = (position_ws-city_wall_contact)*vec3(1.38,.72,1.38);
		float shade = 1.-smoothstep(.18,1.3,dot(delta,delta));
		result *= 1.-.31*shade*city_mirror_weight;
	}
#endif
	ALBEDO = render_color(max(result,vec3(.0)));
}
