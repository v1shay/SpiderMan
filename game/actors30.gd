extends RefCounted
# A camera-local, two metre broad phase. Store each object's subcell
# center and elevation to test the actual ray segment, including underpasses.
var pixels:=PackedByteArray()
var texture:ImageTexture
var corner:=Vector2.ZERO
var next:=0
var writing:=false
var player_position:=Vector3.ZERO
var surfaces=[]
var bottom31:=4096.
var top31:=-4096.
func _init():
	pixels.resize(64*128*4)
	texture=ImageTexture.create_from_image(Image.create_from_data(64,128,false,Image.FORMAT_RGBA8,pixels))
func begin(pos:Vector3):
	var now=Time.get_ticks_usec()
	writing=now>=next
	if not writing:return
	next=now+30000
	player_position=pos
	corner=Vector2(floorf(pos.x*.5)*2.-64.,floorf(pos.z*.5)*2.-64.)
	pixels.fill(0)
	bottom31=4096.
	top31=-4096.
func place(pos:Vector3,kind:int):
	var x:float=(pos.x-corner.x)*.5
	var z:float=(pos.z-corner.y)*.5
	if x<0. or x>=64. or z<0. or z>=64. or pos.y< -1. or pos.y>2046.:return
	var radius31:=6.7 if kind>=12 else (2.6 if kind>=10 else 1.4)
	bottom31=minf(bottom31,pos.y+.85-radius31)
	top31=maxf(top31,pos.y+.85+radius31)
	var slot:=(int(z)*64+int(x))*4
	if pos.y>=32.:slot+=64*64*4
	var height:=roundi((pos.y+1.)*2.)
	pixels[slot]=int((x-int(x))*255.)
	pixels[slot+1]=int((z-int(z))*255.)
	pixels[slot+2]=height&255
	pixels[slot+3]=kind|((height>>8)<<4)
func air(traffic):
	if not traffic:return
	for flight in traffic.flights:
		if flight.craft==null:continue
		var body:Transform3D=flight.rig.global_transform
		if body.origin.distance_squared_to(player_position)>110.*110.:continue
		var hull:Array=traffic.HULLS[flight.model]
		var extent:Vector3=hull[1]
		var category:=12 if extent.x>4. else (11 if extent.x>1.4 else 10)
		var radius:=5 if category==12 else (2 if category==11 else 1)
		var length:=int(extent.z)
		for i in range(-length,length+1,2):
			for j in range(1-radius,radius,2):
				place(body*(hull[0]+Vector3(j,-.85,i)),category)
var published38:=PackedByteArray()
var corner39:=Vector2.INF
var bounds39:=Vector2.INF
var bound_count39:=-1
func publish():
	if not writing:return
	writing=false
	if published38!=pixels:
		texture.update(Image.create_from_data(64,128,false,Image.FORMAT_RGBA8,pixels))
		var scratch38:=published38
		published38=pixels
		pixels=scratch38
		if pixels.is_empty():pixels.resize(64*128*4)
	var height39:=Vector2(bottom31,top31)
	var rebind := bound_count39 != surfaces.size()
	var moved := rebind or corner39 != corner
	var resized := rebind or bounds39 != height39
	if moved or resized:
		for mat in surfaces:
			if moved:mat.set_shader_parameter("actor_corner",corner)
			if resized:mat.set_shader_parameter("actor_y31",height39)
		corner39=corner
		bounds39=height39
		bound_count39=surfaces.size()
