extends Control
const PAPER := Color("fff5df")
const BLACK := Color("180c2c")
const PINK := Color("ff1368")
const LIME := Color("cbff25")
const CYAN := Color("10efff")
const SHEET = preload("res://assets/signal/cuttings.png")
var edition := -1
var bag: Array[int] = []
var rng := RandomNumberGenerator.new()
var tilt := 0.
var dye_index := 0
var last_shape := -1
var duration := .3

func _ready() -> void:
	rng.randomize()

func _pick_symbol() -> void:
	if bag.is_empty():
		for i in SHEET.get_height()/64*16: bag.append(i)
	# Draw without replacement. Spread out related expressions and logos.
	for attempt in 12:
		var slot := rng.randi_range(0,bag.size()-1)
		var pick := bag[slot]
		if attempt<11 and (pick==edition or (pick>=64 and edition>=64 and floori((pick-70)/10.)==floori((edition-70)/10.))):
			continue
		edition = pick
		bag.remove_at(slot)
		break
	tilt = rng.randf_range(-.38,.38)
	dye_index = (dye_index+rng.randi_range(1,3))%4

func _start_tear(shader: ShaderMaterial) -> void:
	# 4 directions x 8 edge combinations x 6 profiles x 32 origins per strip.
	var shape := (last_shape+rng.randi_range(1,5))%6
	last_shape = shape
	var sides := rng.randi_range(0,7)
	var direction := rng.randi_range(0,3)
	tear_seed = rng.randf()
	duration = rng.randf_range(.21,.46)
	tear_age = 0.
	next_tear = clock+duration+rng.randf_range(.48,2.85)
	shader.set_shader_parameter("layout_id",Vector3(direction,sides,shape))
	shader.set_shader_parameter("rips",Vector4(rng.randi_range(0,31)/31.,rng.randf(),rng.randi_range(0,31)/31.,rng.randf()))

var punk := false
var clock := 0.
var event := 0.
var impact := 0.
var flash := 0.
var travel := 0.
var tear_age := 1.
var tear_seed := 0.
var next_tear := 0.
var last_burst := 0.
var falling := 0.
var was_ground := true
var attached := false
var move := -1
var center := Vector2.ZERO
var feet := Vector2.ZERO
var scale_px := 1.
var accent := PINK
var marked := false

var sticker := Vector2.ZERO
var sticker_axis := Vector2.UP
var sticker_valid := false

func _place_symbol(body, cam: Camera3D, ratio: Vector2, fresh: bool, dt: float) -> void:
	var rig: Skeleton3D = body.hero.rig
	var joint: int = body.hero.bone("Head")
	if joint<0 or not is_instance_valid(rig):
		sticker_valid = false
		return
	var head := rig.to_global(rig.get_bone_global_pose(joint).origin)
	var depth := -cam.to_local(head).z
	if depth<=cam.near:
		sticker_valid = false
		return
	var face := cam.unproject_position(head)*ratio
	var view_velocity: Vector3 = cam.global_basis.transposed()*body.velocity
	var flow := Vector2(view_velocity.x,-view_velocity.y)
	var speed := smoothstep(4.,49.,view_velocity.length())
	var px := size.y/(2.*depth*tan(deg_to_rad(cam.fov*.5)))
	var radius := maxf(.19*px+38.*scale_px,(57.+23.*speed)*scale_px)
	var margin := Vector2.ONE*41.*scale_px
	var safe := Rect2(margin,size-margin*2.)
	var preferred := (face-center).normalized()+Vector2.UP*.42
	preferred -= flow.normalized()*smoothstep(1.,15.,flow.length())*1.3
	# Favor the wake of a turn, clear the hands, and keep the chosen side
	# stable throughout the burst even as the camera banks.
	if fresh or not sticker_valid or not safe.has_point(face+sticker_axis*radius):
		var avoid := PackedVector2Array([center])
		for bone in [body.hero.left_hand,body.hero.right_hand]:
			if bone<0: continue
			var hand := rig.to_global(rig.get_bone_global_pose(bone).origin)
			if not cam.is_position_behind(hand): avoid.append(cam.unproject_position(hand)*ratio)
		var best := -1000.
		for i in 12:
			var axis := Vector2.from_angle(i*TAU/12.+tilt*.38)
			var point := face+axis*radius
			if not safe.has_point(point): continue
			var score := axis.dot(preferred)+rng.randf_range(-.46,.46)
			for target in avoid:
				score -= 3.*(1.-smoothstep(30.,78.,point.distance_to(target)/scale_px))
			if score>best:
				best = score
				sticker_axis = axis
		if best == -1000.:
			sticker_valid = false
			return
	else:
		var wake := sticker_axis+preferred*.12
		sticker_axis = sticker_axis.slerp(wake.normalized(),1.-exp(-5.*dt))
	sticker = face+sticker_axis*radius
	sticker_valid = safe.has_point(sticker)

func update_ink(body, shader: ShaderMaterial, style: int, animate: bool, dt: float) -> void:
	var cam: Camera3D = body.camera
	var point: Vector3 = body.global_position + Vector3.UP
	var dist := -cam.to_local(point).z
	var trigger := false
	var active := style >= 0 and dist > .2
	var web: bool = not body.anchor.is_empty()
	var trick: int = body.flair.move
	punk = style == 9
	if active and style in [5,9]:
		var uv := cam.unproject_position(point) / Vector2(cam.get_viewport().get_visible_rect().size)
		var extent := .75 / (dist*tan(deg_to_rad(cam.fov*.5)))
		var threshold := cam.near*(cam.far/(dist+1.35)-1.)/(cam.far-cam.near)
		shader.set_shader_parameter("cutout",Vector4(uv.x,uv.y,extent,threshold))
		shader.set_shader_parameter("ink_clock",clock if animate else 0.)
	elif style in [5,9]:
		shader.set_shader_parameter("cutout",Vector4.ZERO)
	visible = active and animate
	if visible:
		clock += dt
		var fresh := trick >= 0 and trick != move
		var release: bool = attached and not web and not body.grounded
		var launch: bool = body.burst > last_burst+.17
		var landed: bool = body.grounded and not was_ground and falling > 10.
		var edge := fresh or release or launch
		if edge or landed:
			if punk: _pick_symbol()
			trigger = true
			accent = LIME if punk else (PAPER if style in [4,7] else CYAN)
			flash = 1.
		if edge:
			event = 1.
		var viewport := Vector2(cam.get_viewport().get_visible_rect().size)
		var ratio := size / viewport
		center = cam.unproject_position(point)*ratio
		scale_px = size.y/800.
		if punk and (event>.18 or impact>.18 or landed):
			_place_symbol(body,cam,ratio,trigger,dt)
		else:
			sticker_valid = false
		if landed:
			feet = cam.unproject_position(body.global_position)*ratio
			impact = 1.
		travel = smoothstep(24.,52.,body.velocity.length())
		if event>0. or impact>0. or (punk and travel>0.) or marked:
			marked = event>0. or impact>0. or (punk and travel>0.)
			queue_redraw()
		event = maxf(0.,event-dt*2.1)
		impact = maxf(0.,impact-dt*2.5)
		flash = maxf(0.,flash-dt*3.)
	else:
		event=0.
		impact=0.
		flash=0.
	if punk:
		tear_age += dt
		if not visible:
			tear_age = 1.
		elif tear_age>duration+.12 and ((trigger and rng.randf()<.73) or (travel>.13 and clock>next_tear)):
			_start_tear(shader)
		var phase := tear_age/duration
		var strength := smoothstep(0.,.15,phase)*(1.-smoothstep(.54,1.,phase))
		shader.set_shader_parameter("tear",Vector2(strength,tear_seed))
	else:
		tear_age = 1.
	if style in [5,9]: shader.set_shader_parameter("print_hit",flash*flash*(1. if style==5 else .8))
	last_burst = body.burst
	attached = web
	was_ground = body.grounded
	falling = -body.velocity.y
	move = trick

func _draw() -> void:
	var s := scale_px
	var tick := floorf(clock*11.)
	if punk and (event>0. or travel>0. or impact>0.):
		var width := maxf(.025,maxf(event,travel*.42))
		for side in [-1.,1.]:
			var edge := PackedVector2Array()
			var margin := PackedVector2Array()
			for i in 31:
				var y := float(i)/30.
				var jag := sin(i*17.+tick)*.014+sin(i*4.75+tick)*.01
				var x := (.028+jag+.055*absf(y-.5))*width
				edge.append(Vector2(x if side>0 else 1.-x,y)*size)
				margin.append(Vector2(0. if side>0 else size.x,y*size.y))
			margin.reverse()
			draw_colored_polygon(edge+margin,BLACK)
			draw_polyline(edge,PAPER,s*5.)
			draw_polyline(edge,accent,s*1.5)
			for j in [4,17,23]:
				var tip := edge[j]
				var v := Vector2(side*size.x*.033*width,-size.y*.009)
				draw_line(tip-v*.55,tip+v,accent,s*7.)
				draw_line(tip-v*.3+Vector2.DOWN*7.*s,tip+v*.55+Vector2.DOWN*7.*s,PINK,s*3.)
		if edition>=0 and sticker_valid and (event>.18 or impact>.18):
			_stamp(sticker,s,edition)

	if impact>.01 or event>.01:
		var hit := impact>.01
		var t := impact if hit else event
		var origin := Vector2.ZERO if hit else center
		if hit:
			if not feet.is_finite():return
			draw_set_transform(feet)
		for i in (23 if hit else 7):
			var axis := Vector2.from_angle(i*2.4+.26)
			var reach := (1.-t*t)*(.72+.28*sin(i*8.))
			var v := axis*Vector2(1.,.42 if hit else 1.)*s
			var end := origin+v*((24.+144.*reach) if hit else (93.+78.*reach))
			var start := end-v*(47.*t)
			var perp := axis.orthogonal()*s
			var dye := accent if i%3 else PAPER
			if hit:
				draw_colored_polygon(PackedVector2Array([start-perp*5.*t,start+perp*4.*t,end]),BLACK)
				draw_circle(end,(2.+i%5)*t*s,dye if i%2 else BLACK)
			elif i%2:
				draw_line(start,end,dye,3.*t*s)
				draw_polyline(PackedVector2Array([end-v*12.+perp*7.,end,end-v*14.-perp*5.]),dye,3.*t*s)
			else:
				draw_line(end-v*10.*t,end+v*10.*t,dye,3.*s*t)
				draw_line(end-perp*8.*t,end+perp*8.*t,dye,2.*s*t)

		if hit:draw_set_transform(Vector2.ZERO)

func _stamp(pos: Vector2, unit: float, code: int) -> void:
	var color: Color = [LIME,PAPER,CYAN,PINK][dye_index]
	var pop := 1.+.17*sin(clampf((1.-maxf(impact,event))*5.,0.,1.)*PI)
	draw_set_transform(pos,tilt,Vector2.ONE*unit*pop)
	var tile := Rect2((code%16)*64,(code>>4)*64,64,64)
	var bounds := Rect2(-33,-33,66,66)
	draw_texture_rect_region(SHEET,Rect2(bounds.position+Vector2(5,5),bounds.size),tile,PINK if dye_index!=3 else CYAN)
	for offset in [Vector2(-3,1),Vector2(3,0),Vector2(0,3),Vector2(0,-3),Vector2.ZERO]:
		draw_texture_rect_region(SHEET,Rect2(bounds.position+offset,bounds.size),tile,color if offset==Vector2.ZERO else BLACK)
	draw_set_transform(Vector2.ZERO)
