extends Node3D
## Fleet meshes have -Z noses, Y=0 at tire contact, origin at footprint center.
## One shared shader and a single surface per shell. Pool order is transient;
## vehicle identity is always derived from the simulation seed.
const ROOT:="res://life/"
const LIMIT:=1024
const PAINT:=["f2eee9", "e7f1fa", "dcdeda", "c8dde5", "cae6f2", "cccbc6", "a7c1d4", "b5aca2", "95adbe", "69899f", "5c6874", "505765", "313d4b", "272b33", "313130", "243449", "38699d", "2056a0", "396fbd", "375579", "1f7885", "4d8d79", "4e7661", "929c68", "cbb896", "d2ac82", "aa7157", "973d3d", "bc3933", "e95340", "c97733", "734e82"]
# Relative frequencies within the non-taxi fleet, ordered as in fleet.json.
const MIX:=[2,2,2,3,3,4,4,4,4,4,4,5,5,5,5,6,7,7,7,7,7,7,7,7,8,8,8,8,9,9,9,9,10,11,12,12,12]
var _fleet:Array=[]
var _colors:Array[Color]=[]
var _batches:Array[MultiMesh]=[]
var _used:=PackedInt32Array()
var _previous:=PackedInt32Array()
var _center:=Vector3.ZERO
var _inverse:=Transform3D.IDENTITY
var _perspective:=false
var _view:=Vector2.ONE
var _shadow:=0
var _shader:=ShaderMaterial.new()
var _initialized:=false
var _moving:Dictionary={}
var _recent:Dictionary={}
var ray_actors
var _generation:=0
var parked_cache:Dictionary={}
var stall_order:=PackedInt64Array()
var stall_slot:=0
var slots39:=PackedInt32Array()
var _taxi:=Color("f6b414")
var count:=0
var submitted:=0
var triangles:=0
var batches:=0
var tiers:=PackedInt32Array([0,0,0])

func _pool(mesh:Mesh,material:Material,label:String,cast:bool,custom:bool)->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=custom
	mm.mesh=mesh
	# LIMIT is shared by all 39 model/tier combinations. Reserve by
	# expected density so the renderer needn't stream 39 full fleets.
	mm.instance_count=[16,32,128][_batches.size()%3] if custom else 256
	mm.visible_instance_count=0
	var node:=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=mm
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	_batches.append(mm)

func _grow_pool(index:int)->void:
	# Called only when every old slot has already been written or reused
	# this frame. Preserve transforms and paint, including cached parked cars.
	var batch:=_batches[index]
	var size:=mini(LIMIT,batch.instance_count*2)
	var packed:=batch.buffer
	packed.resize(size*(16 if batch.use_custom_data else 12))
	batch.instance_count=size
	batch.buffer=packed
	# Resizing may reset visible_instance_count. Force finish() to publish it.
	_previous[index]=-1

func setup()->void:
	if _initialized:return
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"fleet.json"))
	_fleet=data.vehicles
	var stream:=FileAccess.open(ROOT+"fleet.bin",FileAccess.READ)
	var textures:Array[Image]=[]
	var n:=int(data.layers)
	var size:=int(data.size)
	var stride:=stream.get_length()/n
	for i in n:
		var page=Image.new()
		page.load_webp_from_buffer(stream.get_buffer(stream.get_32()))
		page.generate_mipmaps()
		textures.append(page)
	var array:=Texture2DArray.new()
	array.create_from_images(textures)
	_shader.shader=preload("res://life/fleet.gdshader")
	_shader.set_shader_parameter("panel",array)
	for rgb in PAINT:_colors.append(Color(rgb))
	for vehicle in _fleet:
		for tier in 3:
			var label:="fleet_%s_%d"%[vehicle[0],tier]
			_pool(load(ROOT+"fleet_%s_2.res"%vehicle[0]),_shader,label,tier==0,true)
	_shadow=_batches.size()
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://life/fleet_contact.gdshader")
	_pool(plane,shade,"Contact",false,false)
	slots39.resize(_batches.size()*LIMIT)
	slots39.fill(-1)
	_used.resize(_batches.size())
	_previous.resize(_batches.size())
	_initialized=true

func begin()->void:
	# A moving car keeps its original body across district boundaries. Retain
	# active IDs, while expiring cars removed by the simulation.
	_generation+=1
	if _generation%240==0:
		_moving=_recent
		_recent={}
	_used.fill(0)
	count=0
	submitted=0
	triangles=0
	batches=0
	tiers.fill(0)
	var cam:=get_viewport().get_camera_3d()
	_perspective=cam!=null and cam.projection==Camera3D.PROJECTION_PERSPECTIVE
	if cam!=null:
		_center=cam.global_position
		_inverse=cam.get_camera_transform().affine_inverse()
		if _perspective:
			var area:=get_viewport().get_visible_rect().size
			var ratio:=area.x/maxf(1.,area.y)
			var slope:=tan(deg_to_rad(cam.fov)*.5)
			_view=Vector2(slope*ratio,slope) if cam.keep_aspect==Camera3D.KEEP_HEIGHT else Vector2(slope,slope/ratio)

func _mix(seed_id:int)->int:
	var v:=(seed_id^(seed_id>>32))&0xffffffff
	v=((v^(v>>16))*0x45d9f3b)&0xffffffff
	v=((v^(v>>16))*0x45d9f3b)&0xffffffff
	return (v^(v>>16))&0x7fffffff

func model_index(seed_id:int,district:int,parked:bool)->int:
	var h:=_mix(seed_id+4127)
	var chance:=2 if parked else (19 if district<=9 else (11 if district<=13 else (6 if district in [14,20,24,26] else 3)))
	if h%100<chance:return 1 if (h/100)%4==0 else 0
	return MIX[(h/100)%MIX.size()]

func _paint(model:int,seed_id:int,parked:bool,braking:bool)->Color:
	var h:=_mix(seed_id+23051)
	var paint:=_colors[h%_colors.size()]
	if model==0 or model==1:paint=_taxi
	elif model in [2,3] and h%10<8:paint=_colors[h%5]
	paint.a=0. if parked else (1. if braking else .5)
	return paint

func may_submit_stalls(group:Vector4)->bool:
	var center:=Vector3(group.x,group.y,group.z)
	var r:=group.w
	if center.distance_squared_to(_center)>(280.+r)*(280.+r):return false
	# Offscreen cars also feed the mirror field. Keep the complete 82 m
	# square while writing it, regardless of the current camera direction.
	if not _perspective:return true
	if ray_actors and ray_actors.writing and absf(center.x-_center.x)<82.+r and absf(center.z-_center.z)<82.+r:return true
	var q:=_inverse*center
	return q.z<=5.+r and absf(q.x)<=_view.x*(4.+r-q.z)+5.+r and absf(q.y)<=_view.y*(4.+r-q.z)+5.+r

func put(pos:Vector3,dir:Vector3,seed_id:int,district:int,parked:bool,braking:bool)->void:
	submitted+=1
	if count>=LIMIT:return
	var range_sq:=pos.distance_squared_to(_center)
	if range_sq>(280.*280. if parked else 271.*271.):return
	if ray_actors and ray_actors.writing and absf(pos.x-_center.x)<82. and absf(pos.z-_center.z)<82.:
		var kind:=4+absi(seed_id%6)
		ray_actors.place(pos,kind)
		ray_actors.place(pos+dir*1.35,kind)
		ray_actors.place(pos-dir*1.35,kind)
	if _perspective:
		var q:=_inverse*pos
		if q.z>5. or absf(q.x)>_view.x*(-q.z+4.)+5. or absf(q.y)>_view.y*(-q.z+4.)+5.:return
	var model:=-1
	if not parked:
		model=_moving.get(seed_id,-1)
		if model<0:
			model=model_index(seed_id,district,false)
			_moving[seed_id]=model
		_recent[seed_id]=model
	var cached:Array
	if parked:
		if parked_cache.has(seed_id):cached=parked_cache[seed_id]
		else:
			model=model_index(seed_id,district,true)
			var fixed:=Transform3D(Basis(Vector3.UP,atan2(-dir.x,-dir.z)),pos)
			var dims:Array=_fleet[model]
			var shadow:=Transform3D(fixed.basis.scaled_local(Vector3(dims[1]*1.2,1.,dims[3]*1.12)),pos+Vector3.UP*.018)
			cached=[model,fixed,_paint(model,seed_id,true,false),shadow]
			if stall_order.size()<8192:
				stall_order.append(seed_id)
			else:
				parked_cache.erase(stall_order[stall_slot])
				stall_order[stall_slot]=seed_id
				stall_slot=(stall_slot+1)%8192
			parked_cache[seed_id]=cached
		model=cached[0]
	var tier:=0 if range_sq<31.*31. else (1 if range_sq<74.*74. else 2)
	var tr:Transform3D=cached[1] if parked else Transform3D(Basis(Vector3.UP,atan2(-dir.x,-dir.z)),pos)
	if not parked and absf(dir.y)>.0001:tr.basis=Basis.looking_at(dir,Vector3.UP)
	var i:=model*3+tier
	if tier<2 and not requested.has(i):
		requested[i]=true
		stream_link.model(40000+i)
	var batch:=_batches[i]
	var slot:=_used[i]
	if slot==batch.instance_count:_grow_pool(i)
	var at39:=i*LIMIT+slot
	if not parked or slots39[at39]!=seed_id:
		slots39[at39]=seed_id if parked else -1
		batch.set_instance_transform(slot,tr)
		batch.set_instance_custom_data(slot,cached[2] if parked else _paint(model,seed_id,false,braking))
	_used[i]+=1
	tiers[tier]+=1
	count+=1
	triangles+=_fleet[model][4][tier]
	if range_sq<150.*150.:
		if _used[_shadow]==_batches[_shadow].instance_count:_grow_pool(_shadow)
		if parked:
			var shadow39:=_shadow*LIMIT+_used[_shadow]
			if slots39[shadow39]!=seed_id:
				slots39[shadow39]=seed_id
				_batches[_shadow].set_instance_transform(_used[_shadow],cached[3])
			_used[_shadow]+=1
			return
		var dim:Array=_fleet[model]
		var cover:=Vector3(dim[1]*1.2,1.,dim[3]*1.12)
		tr.basis=tr.basis.scaled_local(cover)
		tr.origin.y+=.018
		slots39[_shadow*LIMIT+_used[_shadow]]=-1
		_batches[_shadow].set_instance_transform(_used[_shadow],tr)
		_used[_shadow]+=1

func finish()->void:
	for i in _batches.size():
		if _used[i]!=_previous[i]:
			_batches[i].visible_instance_count=_used[i]
			_previous[i]=_used[i]
		if _used[i]:batches+=1

func stats()->Dictionary:
	return {"submitted":submitted,"visible":count,"batches":batches,"triangles":triangles,"lod":tiers.duplicate()}

var stream_link=JavaScriptBridge.get_interface("CityWindow")
var requested={}
