extends "res://hud/instrument.gd"
# Packed frame and compass regions of the Classic reference.
const ATLAS = preload("res://hud/classic.res")

func _portrait(c: Control) -> void:
	draw_head(c,Vector2(68,85),32.)

func patch(c: Control, points: PackedVector2Array):
	var uv := PackedVector2Array()
	for pt in points:
		var sample_point := pt
		if points.size() == 4 and pt.y > 450 and pt.y <= 496 and pt.x > 657:
			sample_point.x = 1314 - pt.x
		var offset := Vector2(399,448) if pt.x > 500 else Vector2(30,46)
		uv.append((sample_point-offset)/ATLAS.get_size())
	c.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,ATLAS)

func _left(c: Control) -> void:
	var fill := readiness*.01
	var speed := clampf(velocity/60.,0.,1.)
	patch(c,[Vector2(34,85),Vector2(36,73),Vector2(42,63),Vector2(51,55),Vector2(63,51),Vector2(76,52),Vector2(85,56),Vector2(94,65),Vector2(98,72),Vector2(185,72),Vector2(192,75),Vector2(196,82),Vector2(196,94),Vector2(192,101),Vector2(187,104),Vector2(96,104),Vector2(90,112),Vector2(84,117),Vector2(84,172),Vector2(81,181),Vector2(75,184),Vector2(63,184),Vector2(57,180),Vector2(55,173),Vector2(55,119),Vector2(45,113),Vector2(38,104),Vector2(34,94)])
	c.draw_circle(Vector2(68,85),32.,Color("0b153b"))
	if fill<1.:
		c.draw_rect(Rect2(101+87*fill,81,87*(1.-fill),13),Color("10153c"))
	if speed<1.:
		c.draw_rect(Rect2(62,122,13,52*(1.-speed)),Color("171b48"))

func _bezel(c: Control) -> void:
	c.draw_set_transform(Vector2(300,108)-Vector2(657,496))
	# The ring is hollow so the city remains visible beneath it.
	for side in [-1,1]:
		for leg in [
			[[-19,-29],[-47,-35],[-54,-31],[-54,-18],[-46,-18],[-43,-26],[-30,-22]],
			[[-35,-17],[-69,-16],[-74,-10],[-74,5],[-62,5],[-62,-5],[-43,-5]],
			[[-42,3],[-72,3],[-76,10],[-76,28],[-62,28],[-62,17],[-39,17]],
			[[-37,19],[-66,31],[-66,44],[-54,55],[-48,55],[-42,50],[-42,42],[-49,37],[-29,28]]]:
			var pts := PackedVector2Array()
			for pt in leg: pts.append(Vector2(657-side*pt[0],495+pt[1]))
			patch(c,pts)
	for i in 64:
		var a := TAU*i/64.
		var b := TAU*(i+1)/64.
		var u := Vector2.from_angle(a)
		var v := Vector2.from_angle(b)
		var center := Vector2(657,496)
		patch(c,[center+u*Vector2(48,34+maxf(0,u.y)*12),center+v*Vector2(48,34+maxf(0,v.y)*12),center+v*Vector2(36,26),center+u*Vector2(36,26)])

func _navigation(c: Control) -> void:
	c.draw_set_transform(Vector2(300,108),bearing)
	var arrow := PackedVector2Array([
		Vector2(0,-24),Vector2(15,-2),Vector2(5,-5),
		Vector2(5,17),Vector2(-5,17),Vector2(-5,-5),Vector2(-15,-2)])
	var rim := arrow.duplicate()
	rim.append(arrow[0])
	c.draw_polyline(rim,Color("302110"),3.2,true)
	c.draw_colored_polygon(arrow,Color("c7a645"))
	c.draw_colored_polygon([Vector2(0,-24),Vector2(15,-2),Vector2(5,-5),Vector2(5,17),Vector2(0,17)],Color("b49136"))
	c.draw_polyline([Vector2(-13,-4),Vector2(0,-23),Vector2(13,-4)],Color("dfc478"),1.25,true)
	c.draw_line(Vector2(-4,-5),Vector2(-4,15),Color("d8b960"),1.,true)
	for chip in [Vector2(-7,-8),Vector2(4,-12),Vector2(3,7),Vector2(-3,13)]:
		c.draw_line(chip,chip+Vector2(2,-1),Color("79582399"),1.,true)
