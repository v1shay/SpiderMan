// Printed in facade coordinates. Offset the second run so the sheets overlap.
uniform sampler2D gig_sheet : filter_linear_mipmap, repeat_disable;
vec3 paste_sheet(vec3 wall_color, vec2 wall, float seed, float aa_world) {
    vec2 block = wall / vec2(6.5,9.0) + vec2(seed,seed*3.0);
    float id = noise_id(floor(block)+seed);
    vec2 uv = fract(block)-.5;
    uv.x += (id-.5)*.39*uv.y;
    uv.y -= (id-.5)*.31*uv.x;
    float rough = noise_id(floor(uv*vec2(42.,64.)));
    float border = max(abs(uv.x)*1.17,abs(uv.y))+(rough-.5)*.039;
    float mask = (1.-smoothstep(.425,.439,border))*step(.37,id);
    float index = floor(fract(id*17.)*8.);
    vec2 atlas = vec2(mod(index,4.),floor(index*.25));
    float print_ink = textureLod(gig_sheet,(atlas+clamp(uv*vec2(1.34,1.14)+.5,.001,.999))/vec2(4.,2.),clamp(log2(max(1.,aa_world*32.)),0.,5.)).r;
    vec3 stock = id>.76 ? vec3(1.,.06,.39) : (id>.55 ? vec3(.84,1.,.13) : vec3(.98,.92,.76));
    vec3 flyer = mix(stock,vec3(.025,.014,.053),print_ink);
    if (border>.408) flyer=vec3(.94,.91,.81);
    return mix(wall_color,flyer*(.93+.11*rough),mask);
}
