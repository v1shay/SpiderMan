shader_type canvas_item;
render_mode unshaded;

uniform vec2 travel_focus = vec2(.5);
#include "res://shaders/travel_ink.gdshaderinc"

void fragment() {
	COLOR = travel_ink(UV, SCREEN_PIXEL_SIZE, COLOR.a);
}
