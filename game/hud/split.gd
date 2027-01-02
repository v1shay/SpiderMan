extends "res://hud/instrument.gd"
const MAP_CENTER := Vector2(300,108)
const HOUSING = preload("res://hud/instrument04.res")
const DIAL_SCALE := 1.13
const PORTRAIT_CENTER := Vector2(95,71)*DIAL_SCALE
const PORTRAIT_RADIUS := 30.

func _left(c: Control) -> void:
	if suit < 0: return
	c.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*DIAL_SCALE)
	var face := Rect2(37,29,111,91)
	c.draw_texture_rect_region(HOUSING,face,face)
	# The second layer contains only the two colored strips. Each reveals
	# along its longest axis, preserving the highlights on the original rim.
	var red := 55.*clampf(readiness*.01,0.,1.)
	var blue := 51.*clampf(velocity/60.,0.,1.)
	for window in [Rect2(48,92,red,28),Rect2(114,93.-blue,33,blue)]:
		if window.has_area():
			var sample: Rect2 = window
			sample.position.y += 142.
			c.draw_texture_rect_region(HOUSING,window,sample)
	c.draw_set_transform(Vector2.ZERO)

func _portrait(c: Control) -> void:
	draw_head(c,PORTRAIT_CENTER,PORTRAIT_RADIUS)

func _bezel(c: Control) -> void:
	# The rim is cut out, leaving the streamed city visible through the glass.
	c.draw_set_transform(MAP_CENTER,0.,Vector2(1.,40./86.5))
	_arc(c,Vector2.ZERO,86.5,0.,360.,Color("171820"),7.)
	_arc(c,Vector2.ZERO,88.,216.,249.,Color("777777"),2.)
	# Only the source bitmap carries the old lens angle. Level it locally.
	c.draw_set_transform(MAP_CENTER,-.177)
	var dst := Rect2(-Vector2(89,42)*DIAL_SCALE,Vector2(180,100)*DIAL_SCALE)
	c.draw_texture_rect_region(HOUSING,dst,Rect2(16,312,180,100))
	c.draw_set_transform(Vector2.ZERO)
