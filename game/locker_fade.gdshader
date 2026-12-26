shader_type canvas_item;
render_mode unshaded;
uniform float strength;
uniform float end_x;

void fragment() {
	float shade = 1.0-smoothstep(.0,end_x,UV.x);
	float base = .11 * smoothstep(.62,1.,UV.y);
	COLOR = vec4(.007,.028,.096,strength*(.92*shade+base));
}
