extends "res://hud/instrument.gd"
const MAP_CENTER := Vector2(300,123)
const FACE_RIGHT := 86.5

func _left(c: Control) -> void:
	if suit < 0: return
	c.draw_set_transform(Vector2(19,25),0.,Vector2.ONE*1.2)
	_draw_rail(c)
	c.draw_set_transform(Vector2.ZERO)

func _draw_rail(c: Control) -> void:
	# Fit the arch to the active portrait. The lower rail is a single straight edge.
	var b: Array = head_bounds()
	var half_width := float(b[2]-b[0])*head_scale(b)/2.4
	var radius := half_width+3.
	var cx := FACE_RIGHT-half_width-2.
	var left := cx-radius-7.
	var body := PackedVector2Array()
	for j in 49:
		var a := deg_to_rad(201.32+137.36*j/48.)
		body.append(Vector2(cx,35.)+Vector2(cos(a)*radius,sin(a)*33.))
	for corner in 4:
		var r := 14. if corner < 2 else 8.
		var center := Vector2(301.-r if corner<2 else left+r,23.+r if corner==0 or corner==3 else 59.-r)
		for j in 13:
			var a := deg_to_rad(90.*(corner-1)+7.5*j)
			body.append(center+Vector2.from_angle(a)*r)
	# Recessed blue enamel, continuous behind the face and fill.
	var colors := PackedColorArray()
	for vertex in body:
		var t := clampf((vertex.x-left)/(301.-left),0.,1.)
		var blue := Color("4198bf").lerp(Color("354675"),t)
		colors.append(blue.darkened(.22*clampf((vertex.y-23.)/36.,0.,1.)))
	c.draw_polygon(body,colors)
	body.append(body[0])
	c.draw_polyline(body,Color("10193188"),12.,true)
	c.draw_polyline(body,Color("17243b"),9.,true)
	c.draw_polyline(body,Color("898e9c"),6.8,true)
	c.draw_polyline(body,Color("d1d1d4"),5.,true)
	c.draw_polyline(body,Color("f5f3f0"),2.4,true)
	# Dark inset, blue reflected light, then a curved highlight on the green glass.
	c.draw_rect(Rect2(84,30,202,22),Color("7198b4"))
	c.draw_rect(Rect2(84,30,202,21),Color("19223e"))
	c.draw_rect(Rect2(85,31,200,19),Color("040c12"))
	var width := 196.*clampf(readiness*.01,0.,1.)
	if width <= 0.: return
	var bands := ["44731a","95d954","ccff90","c2fc79","adee59","9ce341","8bd62b","80cc1e","73be14","65ae0e","5da20e","518f0b","457a0b","305907","213d08"]
	for j in bands.size():
		c.draw_rect(Rect2(87,33+j,width,1.),Color(bands[j]))
	for k in range(1,8):
		var x := 87.+24.5*k
		if x+2. < 87.+width:
			var y := 33. if k==4 else 40.
			c.draw_rect(Rect2(x-1,y,1.6,48.-y),Color("173309b0"))
			c.draw_rect(Rect2(x+.6,y,1.3,48.-y),Color("edffc6a0"))
	c.draw_rect(Rect2(87.+width-1.,33,1.,15),Color("16280688"))

func head_scale(b: Array) -> float:
	# Keep lower-set lenses clear of the bottom trim.
	var height := 75. if TAGS[suit] in ["miles","spiderman","scarlet","ultimate_1610","alliance3","edge_time"] else 86.
	return minf(height/float(b[3]-b[1]),79./float(b[2]-b[0]))

func _portrait(portrait: Control) -> void:
	if suit < 0 or suit >= TAGS.size(): return
	var b: Array = head_bounds()
	var source := PackedVector2Array([Vector2(b[0],b[1]),Vector2(b[2],b[1]),
		Vector2(b[2],b[7]-12),Vector2(b[6],b[7]),Vector2(b[4]+11,b[3]-4),
		Vector2(b[4]+6,b[3]-1),Vector2(b[4],b[3]),Vector2(b[4]-6,b[3]-1),Vector2(b[5],b[7]),
		Vector2(b[0],b[7]-12)])
	if TAGS[suit] == "gwen":
		source=PackedVector2Array([Vector2(32,11),Vector2(109,11),Vector2(109,92),Vector2(91,99),Vector2(81,96),Vector2(70,92),Vector2(56,105),Vector2(33,105)])
	if TAGS[suit] == "street":
		source=PackedVector2Array([Vector2(34,15),Vector2(138,15),Vector2(138,94),Vector2(117,101),Vector2(107,115),Vector2(95,126),Vector2(88,105),Vector2(74,109),Vector2(59,106),Vector2(49,125),Vector2(43,98),Vector2(34,91)])
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var middle := Vector2(b[0]+b[2],b[1]+b[3])*.5
	var zoom := head_scale(b)
	var center := Vector2(19.+1.2*FACE_RIGHT-float(b[2]-b[0])*zoom*.5,31.+float(b[3]-b[1])*zoom*.5)
	# Clip in source coordinates so the texture and silhouette end together.
	var cutoff := middle.y+(25.+1.2*55.5-center.y)/zoom
	var clipped := PackedVector2Array()
	var prev := source[-1]
	for point in source:
		if (prev.y <= cutoff) != (point.y <= cutoff):
			clipped.append(prev.lerp(point,(cutoff-prev.y)/(point.y-prev.y)))
		if point.y <= cutoff:
			clipped.append(point)
		prev = point
	for v in clipped:
		pts.append(center+(v-middle)*Vector2(-zoom,zoom))
		uvs.append((Vector2(suit%5,floori(suit/5.))+v/150.)/preload("res://suit_catalog.gd").ATLAS_SIZE)
	portrait.draw_colored_polygon(pts,Color.WHITE,uvs,ROSTER)

func _bezel(c: Control) -> void:
	var half_size := Vector2(115,75)
	var frame := Rect2(MAP_CENTER-half_size,2.*half_size)
	c.draw_rect(frame,Color("0b0a11de"),false,12.,true)
	c.draw_rect(frame,Color("f8f6ec"),false,8.5,true)
