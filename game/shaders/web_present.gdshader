shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/travel_blur.gdshaderinc"

// The scene texture is already bound for the final display-sized blit.
// Simple and Poly can use the same shutter without copying color or depth.
void fragment() {
	float amount = shutter(UV);
	COLOR.rgb = travel_sample(TEXTURE, COLOR.rgb, UV, amount, 1. / TEXTURE_PIXEL_SIZE);
}
