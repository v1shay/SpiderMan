extends Node3D
# Fallback geometry shares the exact collision transform until the local
# model finishes streaming. Batch by cell and mesh, not per instance.
var city
var stone=preload("res://stone.gd").new()
var close={}
var district_mesh={}
var saving:=false
var detail_eye:=Vector3.INF
var detailed_tiles:={}
var local_batches:=0
var district_batches:=0
var paving=[]
var terrain_materials=[]
var people
var link
var frames={}
var lamp_cells={}
var tile_lamps={}
func cache_lamps(key,lights):
	forget_lamps(key)
	var cells={}
	for point in lights:
		var cell=Vector2i(floori(point.x/64.),floori(point.z/64.))
		cells.get_or_add(cell,[]).append(point)
	for cell in cells:lamp_cells.get_or_add(cell,{})[key]=cells[cell]
	tile_lamps[key]=cells.keys()

func forget_lamps(key):
	if not tile_lamps.has(key):return
	for cell in tile_lamps[key]:
		lamp_cells[cell].erase(key)
		if lamp_cells[cell].is_empty():lamp_cells.erase(cell)
	tile_lamps.erase(key)

func nearby_lamps(at:Vector3):
	# The lighting radius is 60 m, so only the nine adjacent buckets matter.
	var groups=[]
	for x in range(floori((at.x-60.)/64.),floori((at.x+60.)/64.)+1):
		for z in range(floori((at.z-60.)/64.),floori((at.z+60.)/64.)+1):
			var owners=lamp_cells.get(Vector2i(x,z))
			if owners!=null:groups.append_array(owners.values())
	return groups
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
var indexed:={}
func _load_district():
	if not FileAccess.file_exists("res://district.bin"):return
	var stream:=FileAccess.open("res://district.bin",FileAccess.READ)
	while stream.get_position()<stream.get_length():
		var key:=stream.get_32()
		var size:=stream.get_32()
		var error:=stream.get_float()
		var count:=stream.get_32()
		var full:=stream.get_32()
		var vertices:=stream.get_buffer(12*size).to_vector3_array()
		var indices:=stream.get_buffer(4*full).to_int32_array()
		indexed[key]=[vertices,indices]
		if count>0:
			indexed[key].append([size,error,stream.get_buffer(4*count).to_int32_array()])

func setup(street,window):
	_load_district()
	if indexed.is_empty():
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
var detail_scale:=1.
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
var occlusion
var proxy_finishes := {}
var far_finishes := {}

func proxy(id,model,unit,kind):
	var key=id*4+kind
	if fallback.has(key):return fallback[key]
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var pts=lightweight.get(key)
	if indexed.has(key):
		var vertices:PackedVector3Array=indexed[key][0]
		var corners:PackedInt32Array=indexed[key][1]
		var expanded:=PackedVector3Array()
		expanded.resize(corners.size())
		for i in corners.size():expanded[i]=vertices[corners[i]]
		pts=expanded
	elif pts==null:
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
	# Distant shells have flat shading and no UVs. Index only identical
	# positions, once per source mesh, preserving triangle order and winding.
	var unique:=PackedVector3Array()
	var indices:=PackedInt32Array()
	if indexed.has(key):
		unique=indexed[key][0]
		indices=indexed[key][1]
		if indexed[key].size()==3:mesh.set_meta("district",indexed[key][2])
	else:
		var lookup:={}
		for v:Vector3 in pts:
			if not lookup.has(v):
				lookup[v]=unique.size()
				unique.append(v)
			indices.append(lookup[v])
	mesh.set_meta("proxy_vertices",unique)
	mesh.set_meta("proxy_indices",indices)
	if not far_finishes.has(kind):
		var far_material=ShaderMaterial.new()
		far_material.shader=preload("res://district_shell.gdshader")
		far_material.set_shader_parameter("paint",PROXY_COLORS[kind])
		far_material.set_shader_parameter("weather_tex",weather_tex)
		far_finishes[kind]=far_material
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
		node.visibility_range_end=(108. if kind=="details" else 82.) if saving else (205. if kind=="details" else (145. if kind=="curb" else 120.))
		node.visibility_range_end_margin=9.
		if kind!="curb" and mesh and mesh.get_aabb().size.length()*item[1][0].basis.get_scale().length()<6.:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
		if mesh and not mm.use_custom_data:
			var finish=mesh.get_meta("finish")
			var bundle=bundles.get_or_add(finish,[PackedVector3Array(),PackedInt32Array(),[],far_finishes[finish],PackedInt32Array(),0.])
			var vertices=mesh.get_meta("proxy_vertices")
			var local:PackedInt32Array=mesh.get_meta("proxy_indices")
			var positions42:PackedVector3Array=bundle[0]
			var indices:PackedInt32Array=bundle[1]
			bundle[0]=null
			bundle[1]=null
			var coarse:PackedInt32Array=bundle[4]
			bundle[4]=null
			var alt:Array=mesh.get_meta("district",[])
			var far_indices:PackedInt32Array=local if alt.is_empty() else alt[2]
			var next:=coarse.size()
			coarse.resize(next+far_indices.size()*item[1].size())
			var cursor:=indices.size()
			indices.resize(cursor+local.size()*item[1].size())
			for t:Transform3D in item[1]:
				var base:=positions42.size()
				positions42.append_array(t*vertices)
				if not alt.is_empty():
					bundle[5]=maxf(bundle[5],alt[1]*maxf(t.basis.x.length(),maxf(t.basis.y.length(),t.basis.z.length())))
				for index:int in far_indices:
					coarse[next]=base+index
					next+=1
				for index:int in local:
					indices[cursor]=base+index
					cursor+=1
			bundle[0]=positions42
			bundle[1]=indices
			bundle[4]=coarse
			bundle[2].append(node)
		var records=queue.get_or_add(id,{})
		var box=AABB(item[1][0].origin,Vector3.ZERO)
		for pose in item[1]:box=box.expand(pose.origin)
		var record=[weakref(node),item[1],item[2],box]
		records[key]=record
		bounds_all=box if grouped.is_empty() else bounds_all.merge(box)
		grouped[id]=record
		if assets.has(id):replace(record,assets[id],district_mesh.get(id))
	if not grouped.is_empty():
		tile_groups[key]=grouped
		tile_bounds[key]=bounds_all
		if detail_eye.is_finite() and _tile_near(bounds_all,detail_eye,52.):detailed_tiles[key]=true
		if search_center.is_finite():_index_candidate(key,bounds_all)
	for batch in bundles.values():
		if batch[0].is_empty():continue
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=batch[0]
		arrays[Mesh.ARRAY_INDEX]=batch[1]
		var far=MeshInstance3D.new()
		far.mesh=ArrayMesh.new()
		# Keep every original vertex and the full index list. Godot tests
		# the bundle's nearest bound against the largest scaled mesh error.
		var levels:={}
		if batch[4].size()<batch[1].size()*.95:
			levels[maxf(.001,batch[5])]=batch[4]
		# Permit the baked district simplification at ~2.5 px error
		# at native quality. Local painted meshes retain their own LOD.
		far.lod_bias=.35 if saving else .56
		far.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],levels)
		far.material_override=batch[3]
		far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far.visibility_range_end=batch[2][0].visibility_range_end
		# Switch the entire group only when its closest member is distant.
		# Keep the high resolution silhouette for any near camera.
		far.visibility_range_begin=14. if saving else (26. if kind=="details" else 24.)
		far.visibility_range_begin_margin=4.
		var bounds=far.mesh.get_aabb().grow(1.)
		far.custom_aabb=bounds
		root.add_child(far)
		if occlusion:occlusion.watch(far,bounds)
		for node in batch[2]:
			node.visibility_parent=node.get_path_to(far)
			node.visibility_range_end=0.
			node.visibility_range_end_margin=0.
	frames[key]=root
	if lights.size():cache_lamps(key,lights)
func replace(record,mesh,mid=null):
	var node=record[0].get_ref()
	if not node:return
	# Keep the original far proxy as the shared visibility parent. Split only
	# dense upgraded batches so a single visible lamp cannot draw a whole
	# block behind the camera. Signal phase data stays in its original order.
	var transforms:Array=record[1]
	if record.size()==4:
		# The first upgrade is also used on distant blocks. Let its original
		# low-detail silhouette keep casting when the close model arrives.
		var silhouette=node.multimesh.mesh
		if node.cast_shadow and silhouette and not node.multimesh.use_custom_data and not node.visibility_parent.is_empty() and mesh.get_surface_count()>0 and mesh.surface_get_array_index_len(0)>silhouette.surface_get_array_len(0)*3:
			var caster=MultiMeshInstance3D.new()
			caster.multimesh=node.multimesh
			caster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			node.get_parent().add_child(caster)
			caster.visibility_parent=node.visibility_parent
			node.multimesh=MultiMesh.new()
			node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.set_meta("caster",caster)
		# A handful of dense meshes can dwarf an entire district. Separate
		# their culling bounds even when there are fewer than eight copies.
		var corners:=0
		for i in mesh.get_surface_count():corners+=mesh.surface_get_array_index_len(i)
		var dense:=corners>=12000
		var span:=16. if dense else 44.
		var slices=[]
		if transforms.size()>=(2 if dense else 8) and not node.multimesh.use_custom_data and not node.visibility_parent.is_empty() and record[3].size.length_squared()>span*span:
			var groups={}
			for pose:Transform3D in transforms:
				var cell=Vector2i(floori(pose.origin.x/span),floori(pose.origin.z/span))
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
		for part in slices:
			var extent:=AABB(part[1][0].origin,Vector3.ZERO)
			for tr:Transform3D in part[1]:extent=extent.expand(tr.origin)
			part.append(extent)
			part.append(null)
		record.append(slices)
	for slice in record[4]:
		var mm=slice[0].multimesh
		# A model is downloaded once per ID, but proximity belongs to this
		# group. Keep a travel buffer beyond the 24 m detail request radius.
		var choice=mesh
		if mid and detail_eye.is_finite():
			var radius:=(24. if slice[3]==mesh else 19.)*detail_scale
			if not _tile_near(slice[2],detail_eye,radius):choice=mid
			if choice==mid:district_batches+=1
			else:local_batches+=1
		if slice[3]==choice:continue
		slice[3]=choice
		var box=choice.get_aabb()
		var off=box.position+box.size*Vector3(.5,0.,.5)
		slice[0].lod_bias=.78 if choice.has_meta("indexed_prop") else .7
		mm.mesh=choice
		if mm.instance_count!=slice[1].size():mm.instance_count=slice[1].size()
		var world_bounds:=AABB()
		var monitor:bool=occlusion!=null and not slice[0].cast_shadow and (slice[0].has_meta("prop_index") or (choice.get_surface_count()>0 and choice.surface_get_array_index_len(0)*mm.instance_count>=1800))
		for j in slice[1].size():
			var t:Transform3D=slice[1][j]
			t.origin-=t.basis*off
			mm.set_instance_transform(j,t)
			if monitor:world_bounds=t*box if j==0 else world_bounds.merge(t*box)
		if monitor:occlusion.watch(slice[0],world_bounds)
func _with_levels(source:ArrayMesh, data:PackedByteArray) -> ArrayMesh:
	var surfaces:Array=source.get("_surfaces")
	var offset:=0
	while offset<data.size():
		if data.size()-offset<12:return source
		var i:=data.decode_u32(offset)
		var error:=data.decode_float(offset+4)
		var length:=data.decode_u32(offset+8)
		offset+=12
		if i>=surfaces.size() or length>data.size()-offset or not is_finite(error) or error<=0.:return source
		var surface:Dictionary=surfaces[i]
		var width:=2 if surface.vertex_count<=65536 else 4
		if length==0 or length%(width*3)!=0 or length>=surface.index_data.size():return source
		var levels:Array=surface.get_or_add("lods",[])
		levels.append(error)
		levels.append(data.slice(offset,offset+length))
		offset+=length
	var result:=ArrayMesh.new()
	result.set("_surfaces",surfaces)
	result.set_meta("finishes",source.get_meta("finishes"))
	result.set_meta("indexed_prop",true)
	return result

func receive(msg):
	if msg.type=="paving":
		# web/paving.mjs packs only the sampled channel for linear roughness.
		var format := Image.FORMAT_R8 if msg.name == "Rough" else Image.FORMAT_RGBA8
		var img=Image.create_from_data(int(msg.width),int(msg.height),false,format,JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data))
		if img:
			img.generate_mipmaps()
			var tex=ImageTexture.create_from_image(img)
			if not msg.road and msg.name=="Diffuse":
				for surface in terrain_materials:surface.set_shader_parameter("concrete",tex)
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
	if msg.levels!=null:
		mesh=_with_levels(mesh,JavaScriptBridge.js_buffer_to_packed_byte_array(msg.levels))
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
	if wire<10000:
		close[id]=true
		if assets.has(id):district_mesh[id]=assets[id]
	assets[id]=mesh
	for record in queue[id].values():replace(record,mesh,district_mesh.get(id))
func update(pos,dt,speed):
	settled=settled+dt if speed<14. else 0.
	var msg=null if painting else link.art()
	if msg!=null:receive(msg)
	clock-=dt
	if clock>0.:return
	clock=.055
	# One conservative index covers both the detail and streaming passes.
	# Refresh even with a full network queue, including on teleports.
	if search_center.distance_squared_to(pos)>32.*32.:
		search_center=pos
		nearby_keys.clear()
		detail_candidates.clear()
		for key in tile_bounds:_index_candidate(key,tile_bounds[key])
	if detail_eye.distance_squared_to(pos)>36.:
		detail_eye=pos
		local_batches=0
		district_batches=0
		# Only revisit local tiles and the tiles that just left the radius.
		# Include the previous set on a teleport so high detail cannot stick.
		var next_tiles:={}
		for key in detail_candidates:
			if _tile_near(tile_bounds[key],pos,52.):
				next_tiles[key]=true
				detailed_tiles[key]=true
		for key in detailed_tiles:
			var group:Dictionary=tile_groups[key]
			for id in group:
				if district_mesh.has(id):replace(group[id],assets[id],district_mesh[id])
		detailed_tiles=next_tiles
	stone.update(pos)
	_request_nearby(pos)

# Each streamed key owns one group per model. Retire it with its visual tile.
var tile_groups={}
var tile_bounds={}
var search_center:=Vector3.INF
var nearby_keys=[]
var detail_candidates=[]

func _index_candidate(key,box:AABB):
	var d:=search_center.distance_squared_to(search_center.clamp(box.position,box.end))
	if d<=118.*118.:nearby_keys.append(key)
	if d<=84.*84.:detail_candidates.append(key)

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
			district_mesh.erase(id)
			assets.erase(id)
			retry.erase(id)
			for hint39 in 4:fallback.erase(id*4+hint39)
	tile_groups.erase(key)
	tile_bounds.erase(key)
	detailed_tiles.erase(key)
	nearby_keys.erase(key)
	detail_candidates.erase(key)
	if frames.has(key):frames[key].queue_free()
	frames.erase(key)
	forget_lamps(key)

func _tile_near(box:AABB,at:Vector3,radius:float)->bool:
	return at.distance_squared_to(at.clamp(box.position,box.end))<=radius*radius

func _request_nearby(pos:Vector3):
	if inflight.size()>=5:return
	var best={}
	var now=Time.get_ticks_msec()
	for key in nearby_keys:
		if not _tile_near(tile_bounds[key],pos,28. if saving else 86.):continue
		var group:Dictionary=tile_groups[key]
		for id in group:
			if inflight.has(id) or close.has(id) or retry.get(id,0)>=now:continue
			var upgrade=assets.has(id)
			if upgrade and (saving or settled<=.35):continue
			var limit:float=best.get(id,324. if upgrade else (784. if saving else 7396.))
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
