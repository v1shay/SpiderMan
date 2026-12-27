extends Node3D
## Ambient traffic on pre-cleared four-knot sidewalk and park paths.
## Visual only: no bodies, web sockets, nav obstacles or player blockers.
const BASE = "res://life/"
const REACH := 138.
const MAX_PEOPLE := 364
const JOG := [13,19,23,27,33,36,37,38,43,44,45,50,54]
const CLIPS := [0.,21.,42.,81.,126.]
const FRAMES := [20.,20.,38.,44.,20.]
var grid:Dictionary[int,Vector2i]={}
var records=preload("res://packet_reader.gd").new()
var batches:Array[MultiMesh] = []
var used := PackedInt32Array()
var catalog:Array = []
var cells := {}
var nearby:Array = []
var last := Vector3.INF
var eye := Vector3.ZERO
var age := 0.
var count := 0
var walking := 0
var jogging := 0
var social := 0
var standing := 0
var enabled := true
var route_count := 0
var contacts := MultiMesh.new()
var shadow_count := 0
var rider
var impact=Vector3.INF
var impact_time=-10.

class Agent:
	var location38:Vector3
	var facing38:Vector3
	var style:int
	var phase:float
	var tint:float
	var height:float
	var clip:int
	var start:float
	var freq:float

class Pathway:
	var radius38:float
	var pad38:float
	var a:Vector3
	var b:Vector3
	var c:Vector3
	var d:Vector3
	var center:Vector3
	var distance:float
	var first:float
	var second:float
	var length:float
	var run:float
	var radius:float
	var turn:float
	var circuit:float
	var speed:float
	var side:float
	var group:Array[Agent] = []
	var visitors:Array[Agent] = []
	var park:bool
	var reverse:bool
	var id:int

func setup():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	catalog=JSON.parse_string(FileAccess.get_file_as_string(BASE+"ped_models.json"))
	used.resize(catalog.size())
	var contact_node=MultiMeshInstance3D.new()
	var footprint=PlaneMesh.new()
	footprint.size=Vector2(.94,1.23)
	var paint=ShaderMaterial.new()
	paint.shader=load(BASE+"ped_contact.gdshader")
	footprint.material=paint
	contacts.transform_format=MultiMesh.TRANSFORM_3D
	contacts.mesh=footprint
	contacts.instance_count=MAX_PEOPLE
	contacts.visible_instance_count=0
	contact_node.multimesh=contacts
	contact_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact_node)
	for i in catalog.size():
		if i in [49,51,52,53]:
			batches.append(null)
			continue
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_custom_data=true
		if i in [0,14,19]:
			m.mesh=load(BASE+"early_%d.res"%i)
			requested[i]=true
		m.instance_count=196 if i in [0,14,19] else 64
		m.visible_instance_count=0
		var node=MultiMeshInstance3D.new()
		node.name=catalog[i]
		node.multimesh=m
		node.lod_bias=.82
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		batches.append(m)

func _person(r:RandomNumberGenerator,office:float,clip:int,avoid:int) -> Agent:
	var p=Agent.new()
	for attempt in 6:
		if clip==4:p.style=JOG[r.randi()%JOG.size()]
		elif r.randf()<office:p.style=r.randi_range(0,10)
		else:p.style=r.randi_range(11,48)
		if p.style!=avoid:break
	p.clip=clip
	p.height=r.randf_range(.997,1.074)
	p.tint=r.randf()
	p.phase=r.randf()
	p.freq=r.randf_range(.87,1.12)/(3.125 if clip==2 else 3.667)
	return p

func _build_cell(index:int) -> Array:
	var offset=grid[index].x
	var size=grid[index].y
	var result:Array[Pathway]=[]
	records.seek(64*offset)
	var rows=records.get_buffer(64*size).to_float32_array()
	var rng=RandomNumberGenerator.new()
	for i in size:
		var k=i*16
		var kind=int(rows[k+12])
		var district=int(rows[k+13])
		var clear=rows[k+14]
		var busy=clampf(rows[k+15],0.,1.)
		rng.seed=(offset+i+5)*1299721
		var path=Pathway.new()
		path.id=offset+i
		path.park=kind==3
		path.a=Vector3(rows[k],rows[k+1],rows[k+2])
		path.b=Vector3(rows[k+3],rows[k+4],rows[k+5])
		path.c=Vector3(rows[k+6],rows[k+7],rows[k+8])
		path.d=Vector3(rows[k+9],rows[k+10],rows[k+11])
		path.first=path.a.distance_to(path.b)
		path.second=path.first+path.b.distance_to(path.c)
		path.length=path.second+path.c.distance_to(path.d)
		if path.length<3. or clear<.29:continue
		path.center=path.b.lerp(path.c,.5)
		var office=.022 if path.park else (.45 if district in [1,2,3,7,9,20] else (.24 if kind==2 else .08))
		var social_rate=.46 if clear<.79 and busy>.95 else (.27 if kind in [2,4] else (.28 if path.park else .12))
		var pair=path.length>=9. and rng.randf()<social_rate*busy
		var waiting=not pair and rng.randf()<(.12 if kind in [2,4] else (.12 if path.park else .047))
		path.reverse=rng.randf()<.5
		if path.reverse:
			var start=path.a
			var bend=path.b
			path.a=path.d
			path.b=path.c
			path.c=bend
			path.d=start
			var dist=path.first
			path.first=path.length-path.second
			path.second=path.length-dist
		# Separate stationary groups at the sheltered end, clear of the turn.
		if pair or waiting:
			var lead=_person(rng,office,3 if pair else 2,-1)
			lead.start=.35
			path.visitors.append(lead)
			if pair:
				var friend=_person(rng,office,2 if rng.randf()<.67 else 3,lead.style)
				friend.start=1.57
				path.visitors.append(friend)
			path.side=rng.randf_range(-1.,1.)*clampf(clear-.44,0.,1.)
		var jogging_here=path.park and path.length>=14. and rng.randf()<.34
		path.speed=rng.randf_range(2.58,3.35) if jogging_here else rng.randf_range(1.1,1.60)
		path.radius=clampf(clear-.38,0.,.43 if path.park else .36)
		path.turn=PI*maxf(path.radius,.245)
		path.run=path.length-2.*path.radius-.56-(2.65 if pair else (1.45 if waiting else 0.))
		path.circuit=2.*(path.run+path.turn)
		var interval=lerpf(11.,4.6,busy)
		if path.park:interval*=.88
		if kind==2:interval*=.76
		var total=clampi(floori(path.length/interval+rng.randf()),0,8)
		if not pair and not waiting:
			if path.run>=2.:
				total=maxi(1,total)
			else:
				var visitor=_person(rng,office,2,-1)
				visitor.start=path.length*.5
				path.visitors.append(visitor)
		if path.radius<.345:total=mini(1,total)
		if path.run<2.:total=0
		var phase=rng.randf()*path.circuit
		var previous=-1
		for j in total:
			var clip=4 if jogging_here else (1 if rng.randf()<.19+office else 0)
			var p=_person(rng,office,clip,previous)
			var spacing=path.circuit/total
			p.start=phase+j*spacing+rng.randf_range(-.19,.19)*spacing
			p.freq=path.speed/((2.18 if jogging_here else 1.33)*p.height)
			previous=p.style
			path.group.append(p)
		path.radius38=pow(path.length*.62+110.,2.)
		path.pad38=path.length*.62+4.
		var travel=(path.b-path.a).normalized()
		for p in path.visitors:
			var pos=_along(path,p.start)+travel.cross(Vector3.UP)*path.side
			var aim=travel.rotated(Vector3.UP,.12 if p.start<1. else PI-.19)
			if path.visitors.size()==1:aim=travel.rotated(Vector3.UP,1.1 if path.side<0 else -1.1)
			p.location38=pos
			p.facing38=aim
		if total+path.visitors.size()>0:result.append(path)
	return result

func refresh(pos:Vector3,full:bool):
	eye=pos
	if not enabled or pos.y>REACH+10.:
		if not nearby.is_empty():
			nearby.clear()
			_draw()
		last=Vector3.INF
		return
	if not full and last.distance_squared_to(pos)<36.:return
	last=pos
	var x=floori(pos.x/64.)+512
	var z=floori(pos.z/64.)+512
	var current={}
	nearby.clear()
	for cx in range(maxi(x-4,0),mini(x+5,1024)):
		for cz in range(maxi(z-4,0),mini(z+5,1024)):
			var index=cx*1024+cz
			if not grid.has(index) or grid[index].y==0 or (Vector2(cx-512+.5,cz-512+.5)*64.-Vector2(pos.x,pos.z)).length_squared()>pow(REACH+63.,2.):continue
			var paths=cells[index] if cells.has(index) else _build_cell(index)
			current[index]=paths
			for path:Pathway in paths:
				path.distance=path.center.distance_squared_to(pos)
				if path.distance<(REACH+8.)*(REACH+8.):nearby.append(path)
	cells=current
	nearby.sort_custom(func(a:Pathway,b:Pathway):return a.distance<b.distance)
	if full or (nearby.is_empty() and count>0):_draw()

var ray_actors
var view_inverse:=Transform3D.IDENTITY
var view_bounds:=Vector2.ZERO
func _place(p:Agent,where:Vector3,forward:Vector3):
	if ray_actors and ray_actors.writing:ray_actors.place(where,2)
	if view_bounds.x>0.:
		var point:=view_inverse*where
		if point.z>4. or absf(point.x)>view_bounds.x*(4.-point.z)+4. or absf(point.y)>view_bounds.y*(4.-point.z)+4.:return
	var distance_sq:=eye.distance_squared_to(where)
	var style=p.style
	if distance_sq>60.*60.:style=style%3 if style<11 else (13 if p.clip==4 else 14+style%5)
	if not batches[style].mesh:
		var far_style=style%3 if style<11 else (13 if p.clip==4 else 14+style%5)
		if not requested.has(far_style):
			requested[far_style]=true
			window.model(10000+far_style)
		if distance_sq<29.*29. and not requested.has(style):
			requested[style]=true
			window.model(10000+style)
		style=far_style if batches[far_style].mesh else (19 if p.clip==4 else (0 if style<11 else 14))
	var n:=used[style]
	var mesh:MultiMesh=batches[style]
	if not mesh.mesh:return
	if n>=mesh.instance_count:return
	var angle=atan2(forward.x,forward.z)
	var react=0.
	var glance=0.
	if rider and distance_sq<196.:
		var delta=rider.position+Vector3.UP*1.2-where
		var dist=where.distance_to(impact)
		var since=age-impact_time-.025*dist-.085*p.phase
		react=(1.-smoothstep(1.,7.,dist))*smoothstep(0.,.16,since)*(1.-smoothstep(.26,.93,since))
		var interest=maxf(react,(1.-smoothstep(2.,11.,delta.length()))*smoothstep(2.,5.,delta.y))
		glance=clampf(atan2(delta.y-1.5,delta.slide(Vector3.UP).length()),-.36,.58)*interest
		angle=lerp_angle(angle,atan2(delta.x,delta.z),interest*.52)
	var pose=Transform3D(Basis(Vector3.UP,angle).scaled(Vector3(1.08,.995,1.08)*p.height),where)
	mesh.set_instance_transform(n,pose)
	if distance_sq<3600.:
		pose.origin.y+=.014
		contacts.set_instance_transform(shadow_count,pose)
		shadow_count+=1
	var frame:float=CLIPS[p.clip]+FRAMES[p.clip]*fposmod(age*p.freq+p.phase,1.)
	mesh.set_instance_custom_data(n,Color(frame,p.tint,react,glance))
	used[style]+=1
	count+=1
	if p.clip==4:jogging+=1
	elif p.clip<=1:walking+=1
	elif p.clip==3:social+=1
	else:standing+=1

func _along(path:Pathway,at:float) -> Vector3:
	if at<=path.first:return path.a.lerp(path.b,at/path.first)
	if at<=path.second:return path.b.lerp(path.c,(at-path.first)/(path.second-path.first))
	return path.c.lerp(path.d,(at-path.second)/(path.length-path.second))

func _draw():
	count=0
	shadow_count=0
	walking=0
	jogging=0
	social=0
	standing=0
	used.fill(0)
	var cam=get_viewport().get_camera_3d()
	var camera_at:Vector3=cam.global_position if cam else Vector3.ZERO
	var frustum=cam!=null and cam.projection==Camera3D.PROJECTION_PERSPECTIVE
	var inverse=Transform3D.IDENTITY
	var bounds=Vector2.ONE
	if frustum:
		inverse=cam.get_camera_transform().affine_inverse()
		var size=get_viewport().get_visible_rect().size
		var aspect=size.x/maxf(size.y,1.)
		var tan_half=tan(deg_to_rad(cam.fov)*.5)
		bounds=Vector2(tan_half*aspect,tan_half) if cam.keep_aspect==Camera3D.KEEP_HEIGHT else Vector2(tan_half,tan_half/aspect)
	view_inverse=inverse
	view_bounds=bounds if frustum else Vector2.ZERO
	for path:Pathway in nearby:
		if count+path.group.size()+path.visitors.size()>MAX_PEOPLE:break
		if path.distance>REACH*REACH:break
		if frustum and path.center.distance_squared_to(camera_at)>path.radius38:continue
		if frustum:
			var local=inverse*path.center
			var pad=path.pad38
			if local.z>pad or absf(local.x)>bounds.x*(pad-local.z)+pad or absf(local.y)>bounds.y*(pad-local.z)+pad:continue
		for p in path.visitors:
			_place(p,p.location38,p.facing38)
		var half_loop=path.run+path.turn
		var elapsed38=age*path.speed
		for p in path.group:
			var t=fposmod(elapsed38+p.start,path.circuit)
			var direction:=1. if t<half_loop else -1.
			if direction<0.:t-=half_loop
			var angle:=0.
			var side:=direction*path.radius
			var along:=path.length-.28-path.radius-(path.run-minf(path.run,t) if direction>0. else minf(path.run,t))
			if t>path.run:
				angle=(t-path.run)/path.turn*PI
				along+=direction*sin(angle)*path.radius
				side*=cos(angle)
			var aim:=(_along(path,along+.23)-_along(path,along-.23)).normalized()
			var pos=_along(path,along)+aim.cross(Vector3.UP)*side
			var forward:=aim*direction
			_place(p,pos,forward.rotated(Vector3.UP,angle) if angle>0. else forward)
	if contacts.visible_instance_count!=shadow_count:contacts.visible_instance_count=shadow_count
	for i in batches.size():
		if batches[i]!=null and batches[i].visible_instance_count!=used[i]:
			batches[i].visible_instance_count=used[i]

func _process(dt:float):
	age+=dt
	if not nearby.is_empty():_draw()

var window
var requested={}
func mount(data):
	var keys=PackedInt32Array()
	var pos=0
	while pos<data.size():
		var k=data.decode_u32(pos)
		var offset=data.decode_u32(pos+4)
		var n=data.decode_u32(pos+8)
		pos+=12
		keys.append(k)
		grid[k]=Vector2i(offset,n)
		records.blocks[64*offset]=data.slice(pos,pos+64*n)
		pos+=64*n
	last=Vector3.INF
	return keys
