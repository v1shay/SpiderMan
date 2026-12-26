extends Control
## A lightweight billboard drawn on the HUD at the actual world-space contact.
const KEYCAPS = preload("res://assets/signal/traversal_keycaps.res")
const LEGENDS := "CZBG"
const TILE := 192
const DIAMETER := 56.0
const STEP := 67.0
const PAPER := Color("#fff4de")

var _keys := ""
var _caption := ""

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()

func at(camera: Camera3D, contact: Vector3, keys: String, caption := "") -> void:
	if not contact.is_finite() or camera.is_position_behind(contact):
		hide()
		return
	var viewport := camera.get_viewport().get_visible_rect()
	var canvas := get_parent() as Control
	var center := camera.unproject_position(contact) * canvas.size / viewport.size
	if caption=="POLE SWING":center=canvas.size*Vector2(.5,.72)
	var width := DIAMETER + STEP * (keys.length() - 1)
	var bounds := Rect2(center - Vector2(width, DIAMETER) * .5, Vector2(width, DIAMETER))
	if not Rect2(Vector2.ZERO, canvas.size).grow(-4.0).encloses(bounds):
		hide()
		return
	position = bounds.position
	size = bounds.size
	if _keys != keys or _caption != caption:
		_caption = caption
		_keys = keys
		queue_redraw()
	show()

func _draw() -> void:
	for index in _keys.length():
		var center := Vector2(DIAMETER * .5 + STEP * index, DIAMETER * .5)
		for quadrant in 4:
			var start := float(quadrant) * PI * .5 + .10
			var stop := start + PI * .5 - .22
			draw_arc(center, 24.0, start, stop, 14, Color("#4a35457e"), 2.6, true)
			draw_arc(center, 24.7, start, stop, 14, PAPER, 1.55, true)
		draw_arc(center, 27.6, -2.48, -1.86, 10, Color("#fff8e7da"), 1.7, true)
		draw_arc(center, 27.6, .42, 1.04, 10, Color("#fff8e7cf"), 1.55, true)
		if _keys[index] in ["@","^"]:
			if _keys[index]=="^":
				draw_circle(center,20.,Color("071932da"))
				draw_line(center+Vector2(-10,10),center+Vector2(10,-10),Color("6df4ff"),4.,true)
				draw_polyline(PackedVector2Array([center+Vector2(-3,-10),center+Vector2(10,-10),center+Vector2(10,3)]),PAPER,4.,true)
			else:
				# Ivory mouse cap with the right button picked out in red.
				draw_circle(center,20.,Color("071932da"))
				draw_rect(Rect2(center-Vector2(11,6),Vector2(22,13)),PAPER)
				draw_circle(center+Vector2(0,6),11.,PAPER)
				draw_circle(center-Vector2(0,6),11.,PAPER)
				draw_arc(center-Vector2(0,6),5.5,-PI/2.,0.,12,Color("d11636"),10.,true)
				draw_line(center-Vector2(0,16),center-Vector2(0,2),Color("101732"),2.)
				draw_line(center+Vector2(-11,-3),center+Vector2(11,-3),Color("101732"),2.)
			var font := preload("res://assets/signal/SignalWide.ttf")
			var width := font.get_string_size(_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
			draw_rect(Rect2(center+Vector2(-width*.5-8,29),Vector2(width+16,23)),Color("031830ec"))
			draw_line(center+Vector2(-width*.5-8,29),center+Vector2(width*.5+8,29),Color("50e8ff"),2.)
			draw_string(font,center+Vector2(-width*.5,46),_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14,PAPER)
		var tile := LEGENDS.find(_keys[index])
		if tile >= 0:
			var cap := Rect2(center - Vector2(21, 21), Vector2(42, 42))
			draw_texture_rect_region(KEYCAPS, cap, Rect2(tile * TILE, 0, TILE, TILE))
		if index > 0:
			var cross := center - Vector2(STEP * .5, 0)
			draw_line(cross - Vector2(4, 0), cross + Vector2(4, 0), PAPER, 1.6, true)
			draw_line(cross - Vector2(0, 4), cross + Vector2(0, 4), PAPER, 1.6, true)
