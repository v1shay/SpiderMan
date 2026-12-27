extends Node3D
# Fallback geometry shares the exact collision transform until the local
# model finishes streaming. Batch by cell and mesh, not per instance.
var city
var stone=preload("res://stone.gd").new()
var close={}
var paving=[]
var people
var link
var frames={}
var bulbs={}
var assets={}
var fallback={}
var queue={}
var inflight={}
var painting_id39:=-1
var retry={}
var catalog
var painting=false
var clock=0.
var settled=0.
const Lights=preload("res://life_signals.gd")
var lenses=[]
var head_groups={}
var light_step=-1
func sync_lights(seconds):
	var step=floori(seconds)
	if step==light_step:return
	light_step=step
	var a=Vector4.ZERO
	var b=Vector4.ZERO
	for group in 4:
		a[group]=Lights.aspect(group,seconds)
		b[group]=Lights.aspect(group+4,seconds)
	for lens in lenses:
		lens.set_shader_parameter("phases_a",a)
		lens.set_shader_parameter("phases_b",b)
var lightweight={}
func setup(street,window):
	var file=FileAccess.open("res://lod.bin",FileAccess.READ)
	while file.get_position()<file.get_length():
		var key=file.get_32()
		var count=file.get_32()
		lightweight[key]=file.get_buffer(count*36).to_vector3_array()
	var heads=FileAccess.get_file_as_bytes("res://life/heads.bin").to_int32_array()
	for j in range(0,heads.size(),2):head_groups[heads[j]]=heads[j+1]
	for j in 3:
		var lens=ShaderMaterial.new()
		lens.shader=preload("res://mechanic_lens.gdshader")
		lens.set_shader_parameter("lens",j)
		lens.set_shader_parameter("tint",[Color("03d84d"),Color("ed0904"),Color("ffb633")][j])
		lenses.append(lens)
	sync_lights(0.)
	city=street
	link=window
	catalog=JSON.parse_string(FileAccess.get_file_as_string("res://atlas/props.json"))
var conditions=Image.create(1,1,false,Image.FORMAT_RGBA8)
var weather_tex=ImageTexture.create_from_image(conditions)
var previous=Color.BLACK
func update_finish(sky,clay):
	var primary=clay.get_shader_parameter("art_id")
	var secondary=clay.get_shader_parameter("gate_art")
	var value=Color(float(primary if primary!=null else 3)/255.,float(secondary if secondary!=null else 3)/255.,snappedf(sky.wet,.025),snappedf(sky.snow,.025))
	if previous!=value:
		previous=value
		conditions.set_pixel(0,0,value)
		weather_tex.update(conditions)
func finish_mat(color,cut):
	var m=ShaderMaterial.new()
	m.shader=preload("res://finish.gdshader") if cut else preload("res://solid.gdshader")
	m.set_shader_parameter("paint",color)
	m.set_shader_parameter("cut",cut)
	m.set_shader_parameter("weather_tex",weather_tex)
	return m
# Proxies share four immutable finishes and this city's weather texture.
# Keep streamed materials separate because receive() assigns their textures.
const PROXY_COLORS = [Color("93989b"), Color("565861"), Color("535959"), Color("695948")]
var proxy_finishes := {}

func proxy(id,model,unit,kind):
	var key=id*4+kind
	if fallback.has(key):return fallback[key]
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var pts=lightweight.get(key)
	if pts==null:
		if model[0]!=null:
			if kind==0:
				# Rooftop shells are partitioned in source order. Draw the same
				# complete mesh regardless of whether physics or art arrived first.
				pts=PackedVector3Array()
				for shape in model[0]:pts.append_array(shape.get_faces())
			else:
				pts=model[0].get_faces()
		else:
			# Reproduce shell33 scaling exactly without constructing a collision tree.
			pts=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*unit),Vector3.ZERO)*model[-1].to_vector3_array()
		if unit!=1.:pts=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE/unit),Vector3.ZERO)*pts
	a[Mesh.ARRAY_VERTEX]=pts
	var normals=PackedVector3Array()
	normals.resize(pts.size())
	for k in range(0,pts.size(),3):
		var dir=(pts[k+2]-pts[k]).cross(pts[k+1]-pts[k]).normalized()
		normals[k]=dir
		normals[k+1]=dir
		normals[k+2]=dir
	a[Mesh.ARRAY_NORMAL]=normals
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	if not proxy_finishes.has(kind):
		proxy_finishes[kind] = finish_mat(PROXY_COLORS[kind],false)
	mesh.surface_set_material(0,proxy_finishes[kind])
	mesh.set_meta("proxy_vertices",pts)
	mesh.set_meta("proxy_normals",normals)
	mesh.set_meta("finish",kind)
	fallback[key]=mesh
	return mesh
func mount(key,kind,data,byte_offset=0):
	var phases=[]
	var lights=PackedVector3Array()
	var root=Node3D.new()
	add_child(root)
	var groups={}
	var a=data.to_float32_array()
	var stride=12 if kind=="facades" else 8
	var s=city.skyline
	for i in range(0,a.size(),stride):
		var id=int(a[i+(7 if kind=="facades" else 5)])
		var pos=Vector3(a[i],a[i+1],a[i+2])
		var basis=Basis(Vector3.UP,a[i+3]).scaled(Vector3.ONE*a[i+4])
		if kind=="details" and s.cleared_detail(int(a[i+6])):continue
		if kind=="details" and s.deck_traffic and s.deck_traffic.on_deck(pos):continue
		var hint=0
		var model
		if kind=="facades":
			hint=1
			model=s.facades._models.get(id)
			basis=Basis(Vector3.UP,a[i+3]).scaled_local(Vector3(a[i+4],a[i+5],a[i+6]))
		elif kind=="curb":
			if a[i+6]==2.:lights.append(pos+Vector3.UP*6.2)
			if id==255:phases.append(head_groups.get(byte_offset/32+i/8,0))
			hint=3 if a[i+6]==1. else 2
			model=s.curb._models.get(id*2+int(hint==3))
		else:model=s._shapes.get(id)
		if not groups.has(id):
			var mesh
			if model and (model[0]!=null or not model[-1].is_empty()):mesh=proxy(id,model,model[[4,3,2,2][hint]],hint)
			groups[id]=[mesh,[],pos]
		groups[id][1].append(Transform3D(basis,pos))
	var bundles={}
	var grouped={}
	var bounds_all=AABB()
	for id in groups:
		var item=groups[id]
		var mesh=item[0]
		var node=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.use_custom_data=id==255 and kind=="curb"
		mm.instance_count=item[1].size()
		for j in item[1].size():mm.set_instance_transform(j,item[1][j])
		for j in phases.size() if mm.use_custom_data else 0:mm.set_instance_custom_data(j,Color(phases[j]/8.,0.,0.,1.))
		node.multimesh=mm
		node.visibility_range_end=515. if kind=="details" else (305. if kind=="curb" else 215.)
		node.visibility_range_end_margin=9.
		if kind!="curb" and mesh and mesh.get_aabb().size.length()*item[1][0].basis.get_scale().length()<6.:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
		if mesh and not mm.use_custom_data:
			var finish=mesh.get_meta("finish")
			var bundle=bundles.get_or_add(finish,[PackedVector3Array(),PackedVector3Array(),[],mesh.surface_get_material(0)])
			var vertices=mesh.get_meta("proxy_vertices")
			var norms=mesh.get_meta("proxy_normals")
			var positions42:PackedVector3Array=bundle[0]
			var normals42:PackedVector3Array=bundle[1]
			bundle[0]=null
			bundle[1]=null
			for t:Transform3D in item[1]:
				positions42.append_array(t*vertices)
				normals42.append_array(Transform3D(t.basis.orthonormalized(),Vector3.ZERO)*norms)
			bundle[0]=positions42
			bundle[1]=normals42
			bundle[2].append(node)
		var records=queue.get_or_add(id,{})
		var box=AABB(item[1][0].origin,Vector3.ZERO)
		for pose in item[1]:box=box.expand(pose.origin)
		var record=[weakref(node),item[1],item[2],box]
		records[key]=record
		bounds_all=box if grouped.is_empty() else bounds_all.merge(box)
		grouped[id]=record
		if assets.has(id):replace(record,assets[id])
	if not grouped.is_empty():
		tile_groups[key]=grouped
		tile_bounds[key]=bounds_all
		if search_center.is_finite() and _tile_near(bounds_all,search_center,227.):nearby_keys.append(key)
	for batch in bundles.values():
		if batch[0].is_empty():continue
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=batch[0]
		arrays[Mesh.ARRAY_NORMAL]=batch[1]
		var far=MeshInstance3D.new()
		far.mesh=ArrayMesh.new()
		far.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		far.material_override=batch[3]
		far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far.visibility_range_end=batch[2][0].visibility_range_end
		far.visibility_range_begin=113. if kind=="details" else 95.
		var bounds=far.mesh.get_aabb().grow(1.)
		far.custom_aabb=bounds
		root.add_child(far)
		for node in batch[2]:
			node.visibility_parent=node.get_path_to(far)
			node.visibility_range_end=0.
			node.visibility_range_end_margin=0.
	frames[key]=root
	if lights.size():bulbs[key]=lights
func replace(record,mesh):
	var node=record[0].get_ref()
	if not node:return
	var box=mesh.get_aabb()
	var off=box.position+box.size*Vector3(.5,0.,.5)
	# Keep the original far proxy as the shared visibility parent. Split only
	# dense upgraded batches so a single visible lamp cannot draw a whole
	# block behind the camera. Signal phase data stays in its original order.
	var transforms:Array=record[1]
	if record.size()==4:
		var slices=[]
		if transforms.size()>=8 and not node.multimesh.use_custom_data and not node.visibility_parent.is_empty() and record[3].size.length_squared()>64.*64.:
			var groups={}
			for pose:Transform3D in transforms:
				var cell=Vector2i(floori(pose.origin.x/64.),floori(pose.origin.z/64.))
				groups.get_or_add(cell,[]).append(pose)
			for poses in groups.values():
				var batch=node
				if not slices.is_empty():
					batch=MultiMeshInstance3D.new()
					batch.cast_shadow=node.cast_shadow
					batch.multimesh=MultiMesh.new()
					batch.multimesh.transform_format=MultiMesh.TRANSFORM_3D
					node.get_parent().add_child(batch)
					batch.visibility_parent=node.visibility_parent
				slices.append([batch,poses])
		else:slices.append([node,transforms])
		record.append(slices)
	for slice in record[4]:
		var mm=slice[0].multimesh
		mm.mesh=mesh
		if mm.instance_count!=slice[1].size():mm.instance_count=slice[1].size()
		for j in slice[1].size():
			var t:Transform3D=slice[1][j]
			t.origin-=t.basis*off
			mm.set_instance_transform(j,t)
func receive(msg):
	if msg.type=="paving":
		# web/paving.mjs packs only the sampled channel for linear roughness.
		var format := Image.FORMAT_R8 if msg.name == "Rough" else Image.FORMAT_RGBA8
		var img=Image.create_from_data(int(msg.width),int(msg.height),false,format,JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data))
		if img:
			img.generate_mipmaps()
			var tex=ImageTexture.create_from_image(img)
			for j in paving.size():
				if (j==0)==msg.road:paving[j].set_shader_parameter(msg.name,tex)
		return
	var wire=int(msg.id)
	if wire>=40000:
		var index=wire-40000
		if msg.type=="missing":
			fleet.requested.erase(index)
			return
		var path="user://vehicle_%d.res"%wire
		var file=FileAccess.open(path,FileAccess.WRITE)
		file.store_buffer(JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data))
		file.close()
		var upgraded=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
		DirAccess.remove_absolute(path)
		if upgraded:fleet._batches[index].mesh=upgraded
		return
	if wire>=30000:
		stone.receive(msg)
		return
	var id=wire-20000 if wire>=20000 else wire
	inflight.erase(id)
	if id<10000 and not queue.has(id):return
	if msg.type=="missing":
		if id>=10000:people.requested.erase(id-10000)
		retry[id]=Time.get_ticks_msec()+30000
		return
	var path="user://city_%d.res"%id
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_buffer(JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data))
	f.close()
	var mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	DirAccess.remove_absolute(path)
	if not mesh:return
	if id>=10000:
		people.batches[id-10000].mesh=mesh
		return
	var finishes=mesh.get_meta("finishes")
	var painted=msg.type=="painted"
	var layer=0
	var textures41=[]
	if painted:
		inflight[id]=true
		painting=true
		painting_id39=id
	for j in finishes.size():
		if id==255 and j>0 and j<=lenses.size():
			mesh.surface_set_material(j,lenses[j-1])
			continue
		var pack=finishes[j]
		var mat=finish_mat(pack[0],pack[1])
		if pack[2].size():
			mat.set_shader_parameter("textured",true)
			var im=Image.new()
			if painted and pack[2][0]==0:
				var alias41=msg.paints[layer].reuse
				if alias41!=null:
					var shared41=textures41[int(alias41)]
					mat.set_shader_parameter("diffuse",shared41)
					mesh.surface_set_material(j,mat)
					textures41.append(shared41)
					layer+=1
					continue
				await get_tree().process_frame
				if not queue.has(id):
					painting=false
					painting_id39=-1
					inflight.erase(id)
					return
				var page=msg.paints[layer]
				layer+=1
				var pixels=JavaScriptBridge.js_buffer_to_packed_byte_array(page.rgba)
				var w=int(page.width)
				var h=int(page.height)
				im=Image.create_from_data(w,h,pixels.size()>4*w*h,Image.FORMAT_RGBA8,pixels)
				if not im.has_mipmaps():im.generate_mipmaps()
				var texture41=ImageTexture.create_from_image(im)
				textures41.append(texture41)
				mat.set_shader_parameter("diffuse",texture41)
			elif im.load_webp_from_buffer(pack[2])==OK:
				im.generate_mipmaps()
				mat.set_shader_parameter("diffuse",ImageTexture.create_from_image(im))
		mesh.surface_set_material(j,mat)
	if painted:
		painting=false
		painting_id39=-1
		inflight.erase(id)
	mesh.remove_meta("finishes")
	if wire<10000:close[id]=true
	assets[id]=mesh
	for record in queue[id].values():replace(record,mesh)
func update(pos,dt,speed):
	settled=settled+dt if speed<14. else 0.
	var msg=null if painting else link.art()
	if msg!=null:receive(msg)
	clock-=dt
	if clock>0.:return
	clock=.055
	stone.update(pos)
	_request_nearby(pos)

# Each streamed key owns one group per model. Retire it with its visual tile.
var tile_groups={}
var tile_bounds={}
var search_center=Vector3.INF
var nearby_keys=[]

func unmount(key):
	for id in tile_groups.get(key,{}):
		var records=queue[id]
		records.erase(key)
		if records.is_empty():
			# A paint coroutine already inside receive() owns its own cleanup.
			if inflight.has(id):
				link.cancelArt39(id)
				if painting_id39!=id:inflight.erase(id)
			queue.erase(id)
			close.erase(id)
			assets.erase(id)
			retry.erase(id)
			for hint39 in 4:fallback.erase(id*4+hint39)
	tile_groups.erase(key)
	tile_bounds.erase(key)
	nearby_keys.erase(key)
	if frames.has(key):frames[key].queue_free()
	frames.erase(key)
	bulbs.erase(key)

func _tile_near(box:AABB,at:Vector3,radius:float)->bool:
	return at.distance_squared_to(at.clamp(box.position,box.end))<=radius*radius

func _request_nearby(pos:Vector3):
	if inflight.size()>=5:return
	# Conservative 32 m guard allows reuse while moving. The exact distance
	# checks below retain both original upgrade radii and priority order.
	if search_center.distance_squared_to(pos)>32.*32.:
		nearby_keys.clear()
		search_center=pos
		for key in tile_bounds:
			if _tile_near(tile_bounds[key],pos,227.):nearby_keys.append(key)
	var best={}
	var now=Time.get_ticks_msec()
	for key in nearby_keys:
		if not _tile_near(tile_bounds[key],pos,195.):continue
		var group:Dictionary=tile_groups[key]
		for id in group:
			if inflight.has(id) or close.has(id) or retry.get(id,0)>=now:continue
			var upgrade=assets.has(id)
			if upgrade and settled<=.35:continue
			var limit:float=best.get(id,576. if upgrade else 38025.)
			var record:Array=group[id]
			var box:AABB=record[3]
			if pos.distance_squared_to(pos.clamp(box.position,box.end))>=limit:continue
			for tr:Transform3D in record[1]:
				var d:=tr.origin.distance_squared_to(pos)
				if d<limit:
					limit=d
					best[id]=-1. if id==255 else d
	var pending=best.keys()
	pending.sort_custom(func(a,b):return best[a]<best[b])
	for id in pending:
		if inflight.size()>=5:break
		inflight[id]=true
		link.model(id if assets.has(id) else id+20000)

var fleet
