shader_type canvas_item;
#include "rift_grade.gdshaderinc"
uniform int style;
void fragment() {
	COLOR.rgb = rift_grade(COLOR.rgb,style);
}
