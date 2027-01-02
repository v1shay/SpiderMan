extends "res://hud/instrument.gd"
const MAP_CENTER := Vector2(300,108)
const RIM = preload("res://hud/rim.res")

func _left(c: Control) -> void:
	if suit < 0: return
	var center := Vector2(124,112)
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 128:
		var unit := Vector2.from_angle(TAU*i/128.)
		points.append(center+unit*85.)
		uv.append((Vector2(90,90)+unit*85.)/180.)
	c.draw_circle(center+Vector2(0,3),87,Color("0a122378"),true,-1,true)
	c.draw_colored_polygon(points,Color.WHITE,uv,RIM)
	c.draw_circle(PORTRAIT_CENTER,46.,Color("381322"),true,-1,true)
	for j in 16:
		c.draw_circle(PORTRAIT_CENTER,41.-j*2.,Color("590d15").lerp(Color("aa2531"),j/15.),true,-1,true)
	_arc(c,PORTRAIT_CENTER,42.,0,360,Color("822935"),3.)
	_arc(c,PORTRAIT_CENTER,44.,205,320,Color("bc6571"),1.5)
	_arc(c,center,85,0,360,Color("8999b7"),1.6)
	_arc(c,center,82,210,320,Color("e6eafb99"),1.6)
	# Two independently moving needles of color inside the sampled metal housing.
	var red := readiness/100.
	var blue := clampf(velocity/60.,0.,1.)
	if red < .999:
		_arc(c,center,60,183+173*red,356,Color("250f1bef"),24.)
	_arc(c,center,63,60,178,Color("0a1635da"),19.)
	if blue > .001:
		_arc(c,center,63,178-118*blue,178,Color("274abd"),18.)
		_arc(c,center,69,178-118*blue,178,Color("5279d9"),2.)

const PORTRAIT_CENTER := Vector2(117,112)
const PORTRAIT_RADIUS := 46.

func _portrait(c: Control) -> void:
	draw_head(c,PORTRAIT_CENTER,PORTRAIT_RADIUS)

func _bezel(c: Control) -> void:
	c.draw_set_transform(MAP_CENTER,0.,Vector2(1.,73./99.))
	for row in [[102., "101628d9", 11.],[101., "8893ac", 8.],[104., "cbd4e7", 1.5],[97., "3e4457", 2.]]:
		_arc(c,Vector2.ZERO,row[0],0,360,Color(row[1]),row[2])
	_arc(c,Vector2.ZERO,102,192,310,Color("d2def4"),3.)
	c.draw_set_transform(Vector2.ZERO)

func _navigation(c: Control) -> void:
	var n := Vector2.UP.rotated(-Vector2.UP.angle_to(heading))
	var p := MAP_CENTER + n*Vector2(101,75)
	c.draw_circle(p,9.,Color("152135"),true,-1,true)
	_type(c,p+Vector2(0,4),"N",11,WHITE)
