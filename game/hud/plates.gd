extends "res://hud/instrument.gd"
# Pixel coordinates reference the original supplied crops. Static frames and
# portraits are cached separately from the two moving meter windows.
const SHEET = preload("plates.res")
const OFFSET = [Vector2(-16,-45),Vector2(190,-3),Vector2(174,22),Vector2(200,124),Vector2(-54,97),Vector2.ZERO,Vector2(682,-50),Vector2(0,245),Vector2(705,190),Vector2(0,632),Vector2(-20,446)]
const GROUPS = {
 "spiderman":0,"superior":0,"black_suited":0,"spider_scarlet":0,"phantom_blue":0,"chasm":0,"rivals_miles":0,"all_new_classic":0,"rivals_mcu":0,"de_mist":0,
 "battle_pass":2,"future_foundation":2,"alliance3":4,"edge_time":4,"web_shadows":6,"nemesis_psp":7,"mua09":8,"sm2099":9,"classic2099":10
}
# origin, pixel scale, panel dimensions, portrait center, interaction radius
const LAYOUT = {
 0:[Vector2(3,-8),.69,Vector2i(457,129),Vector2(119,100),48.],
 2:[Vector2(63,18),.68,Vector2i(430,123),Vector2(15,56),55.],
 4:[Vector2(-14,-4),.62,Vector2i(460,110),Vector2(120,96),48.],
 6:[Vector2(8,-17),.79,Vector2i(245,159),Vector2(137,129),53.],
 7:[Vector2(19,18),.48,Vector2i(425,136),Vector2(103,116),86.],
 8:[Vector2(-67,-27),.87,Vector2i(176,176),Vector2(188,138),58.],
 9:[Vector2(23,13),.66,Vector2i(166,176),Vector2(98,98),77.],
 10:[Vector2(7,4),.48,Vector2i(498,113),Vector2(94,89),65.]
}
var kind:int
var layout:Array
func _init(id:int):
	kind=id
	layout=LAYOUT[id]

func center() -> Vector2:
	return layout[0]+layout[3]*layout[1]

func radius() -> float:
	return layout[4]*layout[1]

func cut(c:Control,id:int,pts:PackedVector2Array) -> void:
	var uv:=PackedVector2Array()
	for p in pts: uv.append((p+OFFSET[id])/SHEET.get_size())
	c.draw_colored_polygon(pts,Color.WHITE,uv,SHEET)

func patch(c:Control,id:int,src:Rect2,dst:Rect2,tint:=Color.WHITE) -> void:
	src.position+=OFFSET[id]
	c.draw_texture_rect_region(SHEET,dst,src,tint)

func meter(c:Control,id:int,src:Rect2,dst:Rect2,value:float,tint:=Color.WHITE) -> void:
	c.draw_rect(dst,Color("0b101bdd"))
	if value<=0.: return
	src.size.x*=value
	dst.size.x*=value
	patch(c,id,src,dst,tint)

func printed_meter(c:Control,row:int,dst:Rect2,value:float) -> void:
	c.draw_rect(dst,Color("0b101bf8"))
	if value<=0.: return
	dst.size.x*=value
	c.draw_texture_rect_region(SHEET,dst,Rect2(Vector2(224,row),dst.size))

func _left(c:Control) -> void:
	if suit<0: return
	c.draw_set_transform(layout[0],0.,Vector2.ONE*layout[1])
	var a:=clampf(readiness*.01,0.,1.)
	var b:=clampf(velocity/60.,0.,1.)
	match kind:
		0:
			for j in 2:
				var y:=96+j*31
				patch(c,1,Rect2(15,6,447,29),Rect2(163,y+2,440,28))
				meter(c,1,Rect2(35,8,411,16),Rect2(184,y+4,403,16),a if j==0 else b,WHITE if j==0 else Color("87caff"))
		2:
			cut(c,2,[Vector2(72,25),Vector2(511,25),Vector2(500,88),Vector2(56,86)])
			c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(-.2,1),Vector2(85,0)).scaled(Vector2.ONE*layout[1]).translated(layout[0]))
			printed_meter(c,650,Rect2(-4,49,437,36),a)
			printed_meter(c,700,Rect2(-4,26,437,20),b)
		4:
			cut(c,4,[Vector2(58,68),Vector2(74,52),Vector2(737,52),Vector2(737,114),Vector2(723,128),Vector2(181,128),Vector2(164,143),Vector2(58,143)])
			printed_meter(c,736,Rect2(194,68,527,13),a)
			printed_meter(c,766,Rect2(194,96,527,15),b)
		6:
			for j in 2:
				var pos:=Vector2(147,54) if j==0 else Vector2(116,178)
				c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(-.25,1),pos).scaled(Vector2.ONE*layout[1]).translated(layout[0]))
				c.draw_rect(Rect2(0,0,119,26),Color.BLACK)
				if j==0:
					patch(c,6,Rect2(151,56,94,22),Rect2(3,3,113,20))
					if a>0: patch(c,6,Rect2(255,57,5,19),Rect2(116-113*a,3,113*a,20))
				else: meter(c,6,Rect2(119,181,103,18),Rect2(3,3,113,20),b)
		7:
			cut(c,7,[Vector2(103,19),Vector2(805,19),Vector2(814,28),Vector2(814,99),Vector2(805,110),Vector2(103,110)])
			meter(c,7,Rect2(206,36,521,40),Rect2(206,35,586,41),a)
			meter(c,7,Rect2(206,78,541,13),Rect2(206,78,586,13),b)
		8:
			# Reveal each original arc from its own start angle.
			for j in 2:
				var p:=Vector2(188,138)
				var start:float=-112 if j==0 else 0
				var sweep:float=107
				_arc(c,p,66,start,start+sweep,Color("26384ccd"),13)
				var fill:=a if j==0 else b
				if fill>0.:
					var points:=PackedVector2Array()
					for r in [73,59]:
						for k in 33:
							var f:=float(k if r==73 else 32-k)/32.
							points.append(p+Vector2.RIGHT.rotated(deg_to_rad(start+sweep*f*fill))*r)
					cut(c,8,points)
		9:
			cut(c,9,[Vector2(4,24),Vector2(14,14),Vector2(182,14),Vector2(193,24),Vector2(193,221),Vector2(185,231),Vector2(12,231),Vector2(4,220)])
			c.draw_rect(Rect2(5,171,185,57),Color("192335"))
			printed_meter(c,800,Rect2(5,174,184,23),a)
			printed_meter(c,840,Rect2(5,202,184,22),b)
		10:
			cut(c,10,[Vector2(160,65),Vector2(982,65),Vector2(974,90),Vector2(951,113),Vector2(160,114)])
			meter(c,10,Rect2(164,80,655,11),Rect2(160,79,771,13),a)
			meter(c,10,Rect2(164,98,762,9),Rect2(160,98,770,9),b)
	c.draw_set_transform(Vector2.ZERO)

func _portrait(c:Control) -> void:
	if suit<0: return
	c.draw_set_transform(layout[0],0.,Vector2.ONE*layout[1])
	var p:Vector2=layout[3]
	match kind:
		0:
			cut(c,0,[Vector2(24,67),Vector2(95,76),Vector2(95,92),Vector2(154,96),Vector2(181,118),Vector2(205,179),Vector2(82,163),Vector2(80,158),Vector2(54,140),Vector2(43,102)])
			c.draw_colored_polygon([Vector2(69,86),Vector2(150,86),Vector2(173,154),Vector2(84,156)],Color("080b18"))
			if head_bounds()[1]==10:
				draw_head(c,p+Vector2(0,-8),65)
			else:
				draw_head(c,p,65)
		2:
			c.draw_circle(p,56,WHITE,true,-1,true)
			c.draw_circle(p,52,Color("192950"),true,-1,true)
			draw_head(c,p,59)
		4:
			draw_head(c,p,50)
		6:
			# This suit uses its supplied close-up of the eyes.
			cut(c,6,[Vector2(20,170),Vector2(41,87),Vector2(257,87),Vector2(235,170)])
			c.draw_set_transform(Vector2.ZERO)
			return
		7:
			var pts:=PackedVector2Array()
			for i in 96: pts.append(p+Vector2.RIGHT.rotated(TAU*i/96.)*98)
			cut(c,7,pts)
			c.draw_circle(p,83,Color("283549"),true,-1,true)
			bust(c,p,82,Vector2(78,64),44)
		8:
			c.draw_circle(p,59,Color("b3e3fb"),true,-1,true)
			# Preserve the white inner sweep from the single-player side of the rim.
			var rim:=PackedVector2Array()
			for r in [62,54]:
				for step in 33:
					var k:=step if r==62 else 32-step
					rim.append(p+Vector2.RIGHT.rotated(deg_to_rad(-52.+107.*k/32.))*r)
			cut(c,8,rim)
			c.draw_circle(p,56,Color("354a60"),true,-1,true)
			bust(c,p,55,Vector2(76,67),42)
		9:
			c.draw_rect(Rect2(13,24,170,147),Color("0a0d1c"))
			patch(c,9,Rect2(15,36,20,78),Rect2(13,24,170,147))
			draw_head(c,p,87)
		10:
			# The clean metal between the fill and the end cap continues around
			# the portrait. Use paired cross sections to keep the bevel aligned.
			var sections := [Vector2(32,58),Vector2(52,38),Vector2(131,38),Vector2(158,65),Vector2(161,65)]
			for i in range(1,sections.size()):
				var a:Vector2=sections[i-1]
				var b:Vector2=sections[i]
				var pts:=PackedVector2Array([a,b,Vector2(b.x,179.-b.y),Vector2(a.x,179.-a.y)])
				var uv:=PackedVector2Array()
				for sample in [Vector2(939,65),Vector2(948,65),Vector2(948,114),Vector2(939,114)]:
					uv.append((sample+OFFSET[10])/SHEET.get_size())
				c.draw_colored_polygon(pts,WHITE,uv,SHEET)
			patch(c,10,Rect2(940,65,7,5),Rect2(31,58,4,63))
			bust(c,p,48,Vector2(80,63),38)
	c.draw_set_transform(Vector2.ZERO)

# Keep the lower neck and shoulders in round medallions.
func bust(c:Control,p:Vector2,r:float,focus:Vector2,half:float) -> void:
	var pts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in 64:
		var axis:=Vector2.RIGHT.rotated(TAU*i/64.)
		pts.append(p+axis*r)
		uv.append((Vector2(suit%5,floori(suit/5.))+(focus+axis*half)/150.)/preload("res://suit_catalog.gd").ATLAS_SIZE)
	c.draw_colored_polygon(pts,WHITE,uv,ROSTER)
