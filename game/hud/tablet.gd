extends "res://hud/instrument.gd"
const MAP_CENTER := Vector2(149,79)
const TABLET = preload("res://hud/tablet.res")
const PORTRAIT_CENTER := Vector2(44,95)
const PORTRAIT_RADIUS := 14.

func _left(c: Control) -> void:
	if suit < 0: return
	var p := PORTRAIT_CENTER
	c.draw_colored_polygon(PackedVector2Array([p+Vector2(-19,0),p+Vector2(-9,-7),p+Vector2(-9,7)]),Color("95111c"))
	c.draw_circle(p,15.,Color("360a0c77"),true,-1,true)
	c.draw_circle(p,13.5,Color("98121d"),true,-1,true)
	c.draw_circle(p,11.5,Color("251b20"),true,-1,true)
	_arc(c,p,12.,195,330,Color("f67467"),1.)
	c.draw_rect(Rect2(26,141,138.*readiness*.01,2),Color("e6584c"))
	var font := preload("res://assets/signal/SignalWide.ttf")
	var label := str(altitude)+"m"
	var pt := 12
	while pt > 8 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x > 57.: pt -= 1
	c.draw_string(font,Vector2(197,157),label,HORIZONTAL_ALIGNMENT_RIGHT,60,pt,Color("80262c"))

func _portrait(c: Control) -> void:
	draw_head(c,PORTRAIT_CENTER,PORTRAIT_RADIUS)

func _bezel(c: Control) -> void:
	c.draw_texture_rect(TABLET,Rect2(1,3,298,174),false)
