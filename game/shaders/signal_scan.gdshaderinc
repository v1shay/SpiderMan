float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.123, .153, .097));
	q += dot(q, q.yzx + 31.32);
	return fract((q.x + q.y) * q.z);
}

// Shared by the locker panels and the outgoing Ballistic masthead.
// Sample in the caller so canvas TEXTURE never crosses a sampler boundary.
struct ScanBand {
	vec2 uv;
	vec2 offset;
	float strip;
	float buzz;
	float distance_to_front;
	float row;
};

ScanBand scan_band(vec2 coord, vec2 pixel, float t, int panel_id) {
	vec2 uv = coord;
	vec2 px = coord / pixel;
	float frame = floor(t * 34.);
	float strip = hash(vec2(floor(px.y / 9.), frame));
	float line = hash(vec2(floor(px.y*.5), frame));
	float phase = panel_id == 0 ? uv.x : uv.y*.84+(1.-uv.x)*.16;
	float front = smoothstep(.045, .79, t)*1.32-.09;
	float d = front-phase;
	float buzz = (1.-smoothstep(.22,.82,t)) + .58*exp(-abs(t-.855)*61.);
	float noise = (strip-.5)*step(.61,strip)*85.+(line-.5)*6.;
	uv.x += noise * buzz * pixel.x;
	vec2 offset = vec2((2.+strip*9.)*buzz,0.)*pixel;
	return ScanBand(uv,offset,strip,buzz,d,px.y);
}

vec4 scan_color(ScanBand band, float t, vec4 a, vec4 b, vec4 e, float neighbor) {
	vec2 uv = band.uv;
	float d = band.distance_to_front;
	float buzz = band.buzz;
	float strip = band.strip;
	vec4 c;
	float mask = max(a.a, max(b.a,e.a)*buzz);
	float outline = abs(a.a-neighbor);
	float scan = .5+.5*cos(band.row*1.46-33.*t);
	float light = exp(-abs(d)*22.);
	float ready = smoothstep(.02,.39,d)*smoothstep(.23,.91,t);
	float transmission = smoothstep(-.09,.03,d+.09*(strip-.5));
	float flicker = (1.-buzz*.23)*(1.-step(.91,strip)*buzz*.82);
	vec3 ion = vec3(.08,.81,1.);
	vec3 holo = ion * (.28+.49*scan+.63*a.g) * mask + outline*ion;
	holo += vec3(.47,.04,.58)*e.a+ion*.5*b.a;
	vec3 rgb = mix(holo,a.rgb,ready)+ion*light*mask;
	float alpha = max(mask,outline);
	c = vec4(rgb,alpha) * transmission * flicker;
	// A fine pilot beam locates the components just ahead of the fill.
	float edge = exp(-abs(d+.038)*165.);
	float gate = smoothstep(.0,.14,t)*(1.-smoothstep(.62,.81,t));
	float flare = (edge+.18*light)*gate*(.52+scan*.42);
	flare *= smoothstep(.0,.13,uv.y)*(1.-smoothstep(.87,1.,uv.y));
	flare *= smoothstep(.0,.09,uv.x)*(1.-smoothstep(.91,1.,uv.x));
	c.rgb += vec3(.41,.94,1.)*flare;
	c.a = max(c.a,flare);
	return c;
}
