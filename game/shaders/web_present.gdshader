shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/travel_blur.gdshaderinc"

#include "res://shaders/travel_ink.gdshaderinc"
uniform float ink_opacity = 0.;

// The scene texture is already bound for the final display-sized blit.
// Simple and Poly can use the same shutter without copying color or depth.
void fragment() {
	float amount = shutter(UV);
	COLOR.rgb = travel_sample(TEXTURE, COLOR.rgb, UV, amount, 1. / TEXTURE_PIXEL_SIZE);
	// Desktop Citywide presents an opaque world. Blend before the HUD and
	// avoid reading and writing the whole display again for the wind layer.
	if (ink_opacity > 0.) {
		vec4 ink = travel_ink(UV, SCREEN_PIXEL_SIZE, ink_opacity);
		COLOR.rgb = mix(COLOR.rgb, ink.rgb, ink.a);
	}
}
