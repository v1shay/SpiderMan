extends "res://hud/instrument.gd"
func _bezel(c:Control) -> void:
	var p:=Vector2(300,108)
	if TAGS[suit]=="web_shadows":
		c.draw_circle(p,79,Color("07070b"),false,3.,true)
	else:
		# Use the blue strip of the supplied Fortnite map as the border.
		for j in 4:
			c.draw_set_transform(p,j*PI*.5)
			c.draw_texture_rect_region(preload("plates.res"),Rect2(-81,-81,162,5),Rect2(201,124,333,4))
		c.draw_set_transform(Vector2.ZERO)
