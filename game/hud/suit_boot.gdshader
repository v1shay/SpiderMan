shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec4 tile;
uniform float pulse = 1.;
uniform float sheen = 0.;
uniform bool calm_reveal = false;
uniform bool straight_alpha = false;
uniform float elapsed = 0.;
uniform vec2 focus_point = vec2(0.);
uniform float focus_radius = 0.;
uniform float density = 2.;
uniform bool soft_rail = false;
uniform int panel = 0;
uniform float progress = 0.;

#include "res://shaders/signal_scan.gdshaderinc"

void fragment() {
	float t = elapsed;
	vec2 uv = UV;
	vec4 c = texture(TEXTURE, uv);
	if (soft_rail && t >= 1.18) {
		// Filter in HUD units so desktop and mobile share the same softness.
		vec2 step_uv = vec2(1.22) / vec2(410.,126.);
		vec2 h = vec2(step_uv.x,0.);
		vec2 v = vec2(0.,step_uv.y);
		c = (4.*c + 2.*(texture(TEXTURE,uv-h)+texture(TEXTURE,uv+h)
			+texture(TEXTURE,uv-v)+texture(TEXTURE,uv+v))
			+texture(TEXTURE,uv+h+v)+texture(TEXTURE,uv-h-v)
			+texture(TEXTURE,uv+h-v)+texture(TEXTURE,uv-h+v)) / 16.;
	}
	if (straight_alpha) c.rgb *= c.a;
	if (t < 0.) {
		c = vec4(0.);
	} else if (calm_reveal) {
		// Quiet reveal after the train. No temporal noise or strobe.
		c *= smoothstep(0.,.52,t);
	} else if (t < 1.18) {
		ScanBand band = scan_band(UV,TEXTURE_PIXEL_SIZE,t,panel);
		vec4 a = texture(TEXTURE,band.uv);
		if (straight_alpha) a.rgb *= a.a;
		c = scan_color(band,t,a,texture(TEXTURE,band.uv-band.offset),
			texture(TEXTURE,band.uv+band.offset),
			texture(TEXTURE,band.uv+vec2(2.,3.)*TEXTURE_PIXEL_SIZE).a);
		vec2 px = UV / TEXTURE_PIXEL_SIZE;
		// A pair of counter-rotating acquisition arcs settle into the bezel.
		vec2 focus = panel == 0 ? vec2(66.,61.) : vec2(300.,108.);
		vec2 delta = px/density-(focus_radius>0. ? focus_point : focus);
		float radius = focus_radius>0. ? focus_radius : (panel == 0 ? 48. : 15.);
		float len = length(delta);
		float angle = atan(delta.y,delta.x+.00001);
		float lock = smoothstep(.06,.36,t);
		float ring = len-radius-(1.-lock)*24.;
		float arcs = smoothstep(.26,.62,cos(angle*3.-t*21.))*exp(-abs(ring)*.88);
		arcs += step(.7,cos(angle*48.+t*10.))*exp(-abs(ring-5.)*.62);
		arcs += smoothstep(.1,.45,cos(angle*4.+t*17.))*exp(-abs(ring+4.)*.76);
		float ring_pulse = smoothstep(.0,.12,t)*(1.-smoothstep(.37,.85,t));
		float bloom = exp(-abs(ring)*.17)*.32;
		float energy = (arcs+bloom)*ring_pulse;
		c.rgb += vec3(.24,.82,1.)*energy;
		c.a = max(c.a,clamp(energy,0.,1.));
		float flash = exp(-abs(t-.86)*17.);
		c.rgb += vec3(.26,.63,1.)*flash*c.a;
		vec4 final_color = texture(TEXTURE,UV);
		if (straight_alpha) final_color.rgb *= final_color.a;
		c = mix(c,final_color,smoothstep(.93,1.18,t));
	}
	// Draw the hold meter in portrait space without redrawing the cached headshot.
	if (panel == 0 && progress > 0. && t > .44) {
		vec2 delta = UV / TEXTURE_PIXEL_SIZE / density - (focus_radius>0. ? focus_point : vec2(66.,61.));
		float hold_radius = focus_radius>0. ? focus_radius-2. : 46.;
		float radius = length(delta);
		float angle = fract(atan(delta.x,-delta.y+.00001)/TAU + 1.);
		float end = progress*TAU;
		float aa = max(fwidth(radius),.25);
		float tip = length(delta - hold_radius*vec2(sin(end),-cos(end)));
		float dist = angle <= progress ? abs(radius-hold_radius) : min(tip,length(delta+vec2(0.,hold_radius)));
		float ring = 1.-smoothstep(2.45-aa*.5,2.45+aa*.5,dist);
		float glow = exp(-dist*.38)*.55;
		float bright = exp(-tip*.27);
		float strength = smoothstep(.44,.82,t)*smoothstep(0.,.035,progress);
		vec3 cyan = mix(vec3(.03,.69,1.),vec3(.27,1.,.91),progress);
		c.rgb = mix(c.rgb,cyan,ring*strength) + strength*(cyan*glow+vec3(.86,1.,1.)*bright);
		c.a = max(c.a,strength*max(ring,glow));
	}
	if (straight_alpha) {
		float x = UV.x + .082 * (UV.y - .5) - (sheen * 1.44 - .22);
		float glint = .30 * exp(-abs(x)*37.) + .62 * exp(-abs(x+.038)*175.);
		c.rgb += vec3(1.,.78,.68) * glint * c.a;
	}
	if (pulse < 1. && !calm_reveal) {
		vec2 local = (UV / TEXTURE_PIXEL_SIZE * .5 - tile.xy) / max(tile.zw,vec2(1.));
		if (all(greaterThanEqual(local,vec2(0.))) && all(lessThanEqual(local,vec2(1.)))) {
			float strip = hash(vec2(floor(local.y*42.),floor(pulse*27.)));
			float d = pulse*1.48-.18-local.y + (strip-.5)*.055;
			float scan = .64+.36*cos(local.y*230.-pulse*64.);
			float edge = exp(-abs(d)*19.);
			vec3 light = vec3(.13,.88,1.)*scan;
			c.rgb += c.a * (light*edge*1.65+light*(1.-smoothstep(-.05,.12,d))*(.25+.5*strip));
		}
	}
	COLOR = c;
}
