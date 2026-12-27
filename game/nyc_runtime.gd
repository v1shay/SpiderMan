extends Node3D
var city
var player
var visual=self
var runtime=self
var detail=self
var window_tiles=self
var materials=[]
var field=ImageTexture.create_from_image(Image.create(512,512,false,Image.FORMAT_RF))
var paving_started=false
var sun=DirectionalLight3D.new()
var world=Environment.new()
var atlas=preload("res://atmos/atlas.gd").new()
var clay=ShaderMaterial.new()
var skim_material
var print_pass=preload("res://city_print.gd").new()
var camera
var host
var rifts=preload("res://city_rifts.gd").new()
var districts=[]
var district_index=0
var stops={}
var ready_for_play=false
var paused=false
var link
var packets={}
var readers={}
var banks38={}
var label=Label.new()
var last=Vector2.INF
var target=Vector2.INF
var focus=Vector3(-3399.809,67.1945,-3619.343)
var boot=true
var ground=ShaderMaterial.new()
var lawns=ShaderMaterial.new()
var geometry31:=ImageTexture.create_from_image(Image.create(256,256,false,Image.FORMAT_RGBAF))
var ray_actors=preload("res://actors30.gd").new()
var traffic=preload("res://life_traffic.gd").new()
var people=preload("res://life_people.gd").new()
var art=preload("res://props.gd").new()
const Shuttle=preload("res://mechanic_train.gd")
var shuttle
func _physics_process(dt):
	if not ready_for_play or paused:return
	if not player.preview_mode and not host.browser_open and host.hud_enabled:
		arrival_at(player.position,dt)
	var distance=player.position.distance_squared_to(Shuttle.LOCATION)
	if distance<550.*550. and not shuttle:
		shuttle=Shuttle.new()
		add_child(shuttle)
		player.actions.train=shuttle
	if shuttle:
		if distance>660.*660.:
			player.actions.train=null
			shuttle.queue_free()
			shuttle=null
		else:shuttle.advance(dt)
func start(g):
	# start() is called during the film, before prepare_opening(). Keep
	# partial batches out of _process and avoid a single synchronous task
	# monopolizing the browser during texture decode and scene construction.
	set_process(false)
	host=g
	focus=g.starter.HIPS
	player=g.player
	camera=player.camera
	city=g.city
	# Preserve the actual locker crane while replacing the lighting rig.
	for child in city.get_children():
		if child==city.web_packs or child==host.starter.stage:continue
		city.remove_child(child)
		child.queue_free()
	city.stream=null
	city.street_life=null
	city.air_traffic=null
	city.mirror=null
	city._practicals.clear()
	city._socket_cells.clear()
	city.sockets.clear()
	city.semantics.clear()
	city.play_bounds=Rect2(-32768.,-32768.,65536.,65536.)
	city.skyline=preload("res://sky_collision.gd").new()
	city.add_child(city.skyline)
	city.skyline.setup(city)
	city.sky_mode=true
	player.enter_nyc()
	var flight=player.thread_gap.opening_book
	player.thread_gap.opening_book={}
	for row in flight.views:
		if not stops.has(row[4]):
			districts.append(row[4])
			stops[row[4]]={"views":[]}
		stops[row[4]].views.append(row)
	city.roof_floor=focus
	city.street_floor=focus
	await get_tree().process_frame
	var env=WorldEnvironment.new()
	env.environment=world
	add_child(env)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	atlas.install(self)
	sun.directional_shadow_max_distance=138.
	sun.directional_shadow_fade_start=.74
	sun.directional_shadow_split_1=.25
	RenderingServer.directional_shadow_atlas_set_size(2048,true)
	clay.shader=preload("res://web_city.gdshader")
	ground.shader=preload("res://land.gdshader")
	lawns.shader=ground.shader
	lawns.set_shader_parameter("park",true)
	for row in [["soil",2048,2048,Image.FORMAT_RG8,2],["park_lakes",2048,2048,Image.FORMAT_R8,1],["walk_index",310,310,Image.FORMAT_RGB8,3],["walk_tiles",3696,1716,Image.FORMAT_R8,1]]:
		var raw=FileAccess.get_file_as_bytes("res://"+row[0]+".bin").decompress(row[1]*row[2]*row[4],FileAccess.COMPRESSION_DEFLATE)
		var map=ImageTexture.create_from_image(Image.create_from_data(row[1],row[2],false,row[3],raw))
		lawns.set_shader_parameter(row[0],map)
		if row[0]=="soil":ground.set_shader_parameter("soil",map)
		await get_tree().process_frame
	player.camera.far=1150.
	var sea=MeshInstance3D.new()
	sea.mesh=ocean_mesh()
	sea.extra_cull_margin=65536.
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.position.y=-.45
	skim_material=ShaderMaterial.new()
	skim_material.shader=preload("res://shaders/skim_water.gdshader")
	var mask=FileAccess.get_file_as_bytes("res://inland.bin").decompress(8388608,FileAccess.COMPRESSION_DEFLATE)
	var inland=Image.create_from_data(2048,4096,false,Image.FORMAT_R8,mask)
	skim_material.set_shader_parameter("inland",ImageTexture.create_from_image(inland))
	var dry=FileAccess.get_file_as_bytes("res://dry.bin").decompress(1638*1638,FileAccess.COMPRESSION_DEFLATE)
	skim_material.set_shader_parameter("dry",ImageTexture.create_from_image(Image.create_from_data(1638,1638,false,Image.FORMAT_R8,dry)))
	await get_tree().process_frame
	var raster=FileAccess.get_file_as_bytes("res://skyline28.bin").decompress(16777216,FileAccess.COMPRESSION_DEFLATE)
	var city_height=ImageTexture.create_from_image(Image.create_from_data(4096,4096,false,Image.FORMAT_R8,raster))
	for target in [skim_material,lawns]:target.set_shader_parameter("distant_height",city_height)
	sea.material_override=skim_material
	await get_tree().process_frame
	for surface in [clay,skim_material,lawns]:
		surface.set_shader_parameter("heights",field)
	add_child(sea)
	player.actions.water_material=skim_material
	var grain_image=Image.create_from_data(512,512,false,Image.FORMAT_R8,FileAccess.get_file_as_bytes("res://roadgrain.bin"))
	grain_image.generate_mipmaps()
	var grain_texture=ImageTexture.create_from_image(grain_image)
	clay.set_shader_parameter("winter_grain",grain_texture)
	for i in 3:
		var road=ShaderMaterial.new()
		road.shader=preload("res://midtown/pavement.gdshader")
		road.set_shader_parameter("grain_map",grain_texture)
		road.set_shader_parameter("kind",i)
		road.set_shader_parameter("balance",1.184 if i==0 else 1.)
		road.set_shader_parameter("heights",field)
		materials.append(road)
	# Supply actual diffuse, normal and roughness before the first frame.
	for i in 2:
		for channel in ["Diffuse","Rough","nor_gl"]:
			var img=Image.new()
			var base="asphalt_01" if i==0 else "concrete_pavement"
			img.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://"+base+channel+".bin"))
			img.generate_mipmaps()
			var tex=ImageTexture.create_from_image(img)
			materials[i].set_shader_parameter(channel,tex)
			if i==1:materials[2].set_shader_parameter(channel,tex)
			await get_tree().process_frame
	for m in [ground,lawns]:m.set_shader_parameter("concrete",materials[1].get_shader_parameter("Diffuse"))
	print_pass.setup(player.camera,1<<17,visual)
	var s=city.skyline
	s.deck_traffic=traffic.bridges
	banks38={"physics":s,"facades":s.facades,"curb":s.curb}
	readers={"physics":s._file,"facades":s.facades._records,"curb":s.curb._file,"ledges":player.grind.rails.data}
	link=JavaScriptBridge.get_interface("CityWindow")
	add_child(art)
	art.setup(city,link)
	art.stone.setup(clay,link)
	await get_tree().process_frame
	add_child(traffic)
	traffic.setup()
	traffic.fleet._shader.set_shader_parameter("heights",field)
	traffic.player_here=true
	player.actions.traffic=traffic
	await get_tree().process_frame
	add_child(people)
	people.window=link
	people.setup()
	people.rider=player
	ray_actors.surfaces=materials+[clay,skim_material,lawns,traffic.fleet._shader]
	people.ray_actors=ray_actors
	traffic.fleet.ray_actors=ray_actors
	for mat in ray_actors.surfaces:
		mat.set_shader_parameter("triangles31",geometry31)
		mat.set_shader_parameter("actors30",ray_actors.texture)
	player.actions.people=people
	art.fleet=traffic.fleet
	art.people=people
	art.paving=materials

	city._ambient=world
	city._sun=sun
	city.street_floor=Vector3(-3244.366,.04,-4049.955)
	add_child(rifts)
	rifts.setup(self)
	set_process(true)
	# Startup tiles are independently streamed during the intro. The locker
	# becomes interactive only once its immediate landing corridor is available.
# Keep the double-sided standard shader alive for streamed meshes.
var two_sided_surface:=StandardMaterial3D.new()
# Both emissive surface variants first become visible during departure.
# Keep a reference to each until the streamed meshes take over.
var opening_emissive: Array[StandardMaterial3D]=[]
func warm_street():
	two_sided_surface.cull_mode=BaseMaterial3D.CULL_DISABLED
	# The temporary rim light changes the renderer-wide directional-light
	# shader key even at zero energy or with a portrait-only layer mask.
	# Compile all street and portal passes with the actual gameplay light set.
	var portrait=host.starter.side_flip if host.starter.side_flip else host.starter.ballistic
	var rim:DirectionalLight3D=portrait.rim if portrait else null
	var restore_rim:=rim!=null and rim.visible
	if restore_rim:rim.hide()
	var draws=[]
	rifts._build()
	# Keep the exact materials alive through gameplay, including standard
	# materials whose shader variants are freed with the last instance.
	for effect in [two_sided_surface,preload("res://grove.gdshader"),preload("res://crossing.gdshader"),preload("res://solid.gdshader"),preload("res://finish.gdshader"),ground,lawns,materials[0],clay,preload("res://mechanic_lens.gdshader"),preload("res://native_film.gdshader"),player.flow.fx.ink,city.skyline.grips.batches[0].mesh.material,
			preload("res://shaders/web_strand_core.gdshader"),preload("res://shaders/web_strand_wrap.gdshader"),
			preload("res://shaders/dash_light.gdshader"),preload("res://atmos/precipitation.gdshader"),
			preload("res://vent_air.gdshader"),preload("res://web_wings.gdshader"),
			preload("res://shaders/verse_lead.gdshader"),preload("res://atmos/deck.gdshader"),preload("res://midtown/press.gdshader"),preload("res://silver.gdshader"),preload("res://verse.gdshader")]:
		var swatch=MeshInstance3D.new()
		swatch.mesh=QuadMesh.new()
		swatch.mesh.size=Vector2(.08,.08)
		var paint=ShaderMaterial.new()
		if effect is Shader:paint.shader=effect
		swatch.material_override=paint if effect is Shader else effect
		if effect!=preload("res://crossing.gdshader"):swatch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camera.add_child(swatch)
		swatch.position=Vector3(0.,0.,-1.6)
		draws.append(swatch)
		if draws.size()%2==0:
			await RenderingServer.frame_post_draw
			draws[-1].hide()
			draws[-2].hide()
	var lamp=MultiMesh.new()
	lamp.transform_format=MultiMesh.TRANSFORM_3D
	lamp.use_custom_data=true
	lamp.mesh=QuadMesh.new()
	var painted=MultiMesh.new()
	painted.transform_format=MultiMesh.TRANSFORM_3D
	painted.mesh=QuadMesh.new()
	var carriage=MultiMesh.new()
	carriage.transform_format=MultiMesh.TRANSFORM_3D
	carriage.use_colors=true
	carriage.mesh=BoxMesh.new()
	carriage.mesh.material=Shuttle.carriage_material()
	var steel=MultiMesh.new()
	steel.transform_format=MultiMesh.TRANSFORM_3D
	steel.use_colors=true
	steel.use_custom_data=true
	steel.mesh=BoxMesh.new()
	var metal=ShaderMaterial.new()
	metal.shader=preload("res://grind_metal.gdshader")
	steel.mesh.material=metal
	var distant=MultiMesh.new()
	distant.transform_format=MultiMesh.TRANSFORM_3D
	distant.use_colors=true
	distant.use_custom_data=true
	distant.mesh=BoxMesh.new()
	var district=ShaderMaterial.new()
	district.shader=preload("res://life/boulevard.gdshader")
	distant.mesh.material=district
	var cutout=MultiMesh.new()
	cutout.transform_format=MultiMesh.TRANSFORM_3D
	cutout.mesh=QuadMesh.new()
	cutout.mesh.material=art.finish_mat(Color.WHITE,true)
	var live_rail=MultiMesh.new()
	live_rail.transform_format=MultiMesh.TRANSFORM_3D
	live_rail.use_custom_data=true
	live_rail.mesh=BoxMesh.new()
	var railing=ShaderMaterial.new()
	railing.shader=preload("res://rail_art/live.gdshader")
	live_rail.mesh.material=railing
	for source in [cutout,live_rail,steel,distant,carriage,painted,lamp,traffic.fleet._batches[0],traffic.fleet._batches.back(),people.batches[0],people.contacts,city.skyline.grips.batches[0]]:
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=source.use_colors
		batch.use_custom_data=source.use_custom_data
		batch.mesh=source.mesh
		batch.instance_count=1
		batch.set_instance_transform(0,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.09),Vector3.ZERO))
		var node=MultiMeshInstance3D.new()
		node.multimesh=batch
		camera.add_child(node)
		node.position=Vector3(0.,-.1,-1.6)
		if source==painted:node.material_override=art.finish_mat(Color.WHITE,false)
		elif source==lamp and not art.lenses.is_empty():node.material_override=art.lenses[0]
		elif source==traffic.fleet._batches[0]:node.material_override=traffic.fleet._shader
		elif source==traffic.fleet._batches.back():node.material_override=traffic.fleet.get_child(traffic.fleet._shadow).material_override
		draws.append(node)
		if draws.size()%2==0:
			await RenderingServer.frame_post_draw
			draws[-1].hide()
			draws[-2].hide()
	for with_ao in [false,true]:
		var finish=StandardMaterial3D.new()
		finish.cull_mode=BaseMaterial3D.CULL_DISABLED
		finish.emission_enabled=true
		finish.ao_enabled=with_ao
		if with_ao:
			# Match the imported packed roughness channel and emissive operation.
			finish.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			finish.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		opening_emissive.append(finish)
		var chip=MeshInstance3D.new()
		chip.mesh=QuadMesh.new()
		chip.material_override=finish
		chip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camera.add_child(chip)
		chip.position=Vector3(0.,0.,-2.)
		chip.scale=Vector3.ONE*.02
		draws.append(chip)
	rifts.lens.global_transform=camera.global_transform
	rifts.view.render_target_update_mode=SubViewport.UPDATE_ONCE
	rifts.gate.global_transform=camera.global_transform.translated_local(Vector3(0.,0.,-3.))
	for item39 in draws:item39.show()
	rifts.gate.show()
	rifts.lens.cull_mask |= 1
	await RenderingServer.frame_post_draw
	rifts.gate.hide()
	rifts.gate.transform=Transform3D.IDENTITY
	var street_light=OmniLight3D.new()
	street_light.omni_range=125.
	street_light.light_energy=.02
	street_light.shadow_enabled=false
	camera.add_child(street_light)
	street_light.position=Vector3(0.,0.,-4.)
	street_light.force_update_transform()
	# Pair the local light with the runtime's persistent shadowed sun.
	# Both the street and portal cameras share this world, even at night.
	await RenderingServer.frame_post_draw
	rifts.lens.global_transform=camera.global_transform
	rifts.view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	street_light.free()
	if restore_rim:rim.show()
	for node in draws:node.free()

func _start_flights():
	if not city.web_packs:return
	for attempt in 3:
		if await city.web_packs.fetch("aircraft"):break
		if attempt==2 or not is_inside_tree():return
		await get_tree().create_timer(2.4).timeout
	if not is_inside_tree() or city.air_traffic:return
	var aircraft=preload("res://city_air_traffic.gd").new()
	aircraft.packs=city.web_packs
	city.add_child(aircraft)
	aircraft.build_city()
	city.air_traffic=aircraft

func prepare_opening():
	var window=JavaScriptBridge.get_interface("window")
	var film=JavaScriptBridge.eval("document.documentElement.dataset.intro")
	if film=="rail":atlas.set_preset(4)
	elif film=="storm":atlas.set_preset(1)
	elif film=="fall":atlas.set_preset(0)
	elif film=="snow":
		atlas.set_preset(6)
		atlas.weather=5
	atlas.running=false
	atlas.apply(self,camera,0.)
	window.smv2CitySky(atlas.current,atlas.weather,host._nyc_tempo)
	window.beginStreet34()
	await warm_street()
	JavaScriptBridge.eval("performance.mark('locker39-shaders-ready')")
	# A late tile should not trigger repeated hidden world+portal draws.
	# Ingestion and the bridge drain both run in _process.
	if not link.downloaded or not link.done():
		RenderingServer.render_loop_enabled=false
		while not link.downloaded or not link.done():
			await get_tree().process_frame
		RenderingServer.render_loop_enabled=true
	JavaScriptBridge.eval("performance.mark('locker39-tiles-ready')")
	last=Vector2.INF
	player.grind.rails.refresh(player.position)
	var original=player.grind.candidate
	player.grind.seek()
	player.grind.candidate=original
	await get_tree().physics_frame
	var check=KinematicCollision3D.new()
	player.test_move(player.global_transform,player.look*8.,check,.075)
	player.move_and_collide(Vector3.DOWN*.04,true)
	await RenderingServer.frame_post_draw
var opening_staged:=false
var opening_mounted:=false
func _mount_opening():
	if opening_mounted:return
	city.skyline.update_at(player.position,true)
	opening_mounted=true
func expand_street34():
	if not boot:return
	boot=false
	if opening_staged:_mount_opening()
func release_opening():
	expand_street34()
	# Never give control to the player with an incomplete safety window,
	# including an immediate Enter or an unusually slow departure frame.
	_mount_opening()
	ready_for_play=true
	atlas.running=host._nyc_tempo>0
	atlas.apply(self,camera,0.)
	city.skyline.update_at(player.position)
	print("NYC LIVE ",player.position," tiles ",packets.size()," hud ",host.instruments.visible," suit ",player.hero.index)
	JavaScriptBridge.eval("document.documentElement.dataset.citywide='live'")
func practice(repeat_spot):
	if not repeat_spot:district_index=(district_index+1)%districts.size()
	var row=stops[districts[district_index]].views[0]
	pin(Vector2(row[0],row[2]))
	await get_tree().process_frame
	while not warm_exit():await get_tree().process_frame
	teleport(Vector3(row[0],row[1]+.4,row[2]),row[3])
	pin(Vector2.INF)
	host.progress_label.text=districts[district_index]
func pin(v):
	target=v
	last=Vector2.INF
func reserve_exit(_p):pass
func warm_exit():return last!=Vector2.INF and link.done() and background33.is_empty() and mounts.is_empty()
func ready_at(_p):return warm_exit()
func teleport(pos,angle,_rift=false):
	city.skyline.update_at(pos,true)
	var discontinuity=player.global_position.distance_squared_to(pos)>128.*128.
	player.respawn(false,pos,angle)
	if discontinuity:
		player.force_update_transform()
		player._resume_after_physics_frame=Engine.get_physics_frames()+2
	player.yaw=angle
	player.look=Vector3(-sin(angle),0,-cos(angle))
	player._previous_look=player.look
	player._course=player.look
	player.facing=player.look
	player._requested_course=player.look
	player.camera.global_position=pos+Vector3.UP*1.3
	player._adjust_camera(.4,pos)
	player.reset_physics_interpolation()
var mounted_keys={}
var mounts=[]
var live_visual={}
var deferrals38:=0
func flush_visual(start):
	if mounts.size() and ready_for_play and deferrals38<3 and Time.get_ticks_usec()-start>=1100:
		deferrals38+=1
		return
	deferrals38=0
	var mounted=false
	while mounts.size() and (not mounted or Time.get_ticks_usec()-start<(1100 if ready_for_play else 4400)):
		mounted=true
		var job=mounts.pop_front()
		if live_visual.get(job[0])==job[5]:
			art.mount(job[1],job[2],job[3],job[4])
			mounted_keys.get_or_add(job[0],[]).append(job[1])
var boulevard=preload("res://life/boulevard.gd").new()
var background33=[]
var congested39:=false
func upload33(job,deadline):
	var group=job[0]
	if not is_instance_valid(group) or group.is_queued_for_deletion():return true
	var data:PackedByteArray=job[1]
	var sections:PackedInt32Array=job[2]
	var cursor:int=job[3]
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	for j in range(job[4],sections.size(),2):
		var width=int(sections[j])*4
		var end=cursor+int(sections[j+1])*4
		a[Mesh.ARRAY_VERTEX]=data.slice(cursor,cursor+width*3).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=data.slice(cursor+width*3,cursor+width*5).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2]=data.slice(cursor+width*5,cursor+width*7).to_vector2_array()
		a[Mesh.ARRAY_INDEX]=data.slice(cursor+width*7,end).to_int32_array() if end>cursor+width*7 else null
		var piece=MeshInstance3D.new()
		piece.mesh=ArrayMesh.new()
		piece.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		piece.material_override=clay
		group.add_child(piece)
		cursor=end
		if deadline and Time.get_ticks_usec()>=deadline:
			job[3]=cursor
			job[4]=j+2
			return j+2>=sections.size()
	return true
var pages38:Dictionary={}
func ingest(msg):
	if msg.type=="retire38":
		var file38=msg.file
		for item38 in pages38.get(file38,[]):
			item38[0]=null
			item38[-1]=PackedByteArray()
		pages38.erase(file38)
		return
	if msg.type=="shape34":
		var entries38:Array=[]
		pages38[msg.file]=entries38
		var bytes=JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data)
		var banks=[city.skyline._shapes,city.skyline.facades._models,city.skyline.curb._models]
		var offset=0
		while offset<bytes.size():
			var item=banks[bytes.decode_u32(offset)][bytes.decode_u32(offset+4)]
			var size=bytes.decode_u32(offset+8)
			offset+=12
			entries38.append(item)
			item[-1]=bytes.slice(offset,offset+size)
			offset+=size
		return
	if msg.type=="crossing":
		var i=int(msg.id)
		if crossing_live.get(i,-1)!=int(msg.generation):return
		if not msg.ok:
			release_bridge39(i)
			crossing_clock=5.
			return
		if crossing_parts.is_empty():crossing_parts=JSON.parse_string(FileAccess.get_file_as_string("res://crossings.json"))
		var bytes=JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data)
		for part in crossing_parts[i]:crossing_jobs.append([i,part,bytes])
		return
	if msg.type=="paint":
		var pixels=JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data)
		if pixels.size()==160000:
			var lines=Image.create_from_data(500,20,false,Image.FORMAT_RGBAF,pixels)
			if lanes40:
				lanes40.update(lines)
			else:
				lanes40=ImageTexture.create_from_image(lines)
				materials[0].set_shader_parameter("lane_map",lanes40)
			materials[0].set_shader_parameter("lane_origin",Vector2(msg.x,msg.z))
		return
	if msg.type=="height":
		host.instruments.chart.set_shader_parameter("blocks",field)
		host.instruments.chart.set_shader_parameter("field_origin",Vector2(msg.ox,msg.oz))
		field.update(Image.create_from_data(512,512,false,Image.FORMAT_RF,JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data)))
		var mesh_bytes=JavaScriptBridge.js_buffer_to_packed_byte_array(msg.geometry)
		if mesh_bytes.size()==1048576:
			geometry31.update(Image.create_from_data(256,256,false,Image.FORMAT_RGBAF,mesh_bytes))
		link.recycle(msg.data,msg.geometry)
		for m in ray_actors.surfaces:
			m.set_shader_parameter("field_origin",Vector2(msg.ox,msg.oz))
			m.set_shader_parameter("field_caps",Vector2(msg.ceiling,msg.deckCeiling) if msg.ceiling!=null else Vector2(65536.,256.))
			m.set_shader_parameter("grid_ready",mesh_bytes.size()==1048576)
			m.set_shader_parameter("rays",true)
		return
	if msg.type=="drop":
		traffic.unload39(msg.id)
		art.stone.untrack(msg.id)
		if live_visual.erase(msg.id):
			for j in range(mounts.size()-1,-1,-1):
				if mounts[j][0]==msg.id:mounts.remove_at(j)
		traffic.drop_stalls39(msg.id)
		var entry=packets.get(msg.id)
		for k in mounted_keys.get(msg.id,[]):
			art.unmount(k)
		mounted_keys.erase(msg.id)
		if entry is PackedInt32Array:
			for idx in entry:
				if people.grid.has(idx):
					people.records.blocks.erase(people.grid[idx].x*64)
					people.grid.erase(idx)
					people.cells.erase(idx)
		elif entry is Node:
			for j in range(background33.size()-1,-1,-1):
				if background33[j][0]==entry:background33.remove_at(j)
			entry.queue_free()
		elif entry is Array:
			var reader=readers[entry[0]]
			var owner=banks38.get(entry[0])
			for column in entry[1].size():
				if owner==null or owner.release_cell38(entry[2][column]):
					reader.blocks.erase(entry[1][column])
		packets.erase(msg.id)
		return
	var row=msg.row
	var kind=row[0]
	var id=row[5]
	var data=JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data)
	if kind=="boulevard":
		if int(row.length)>8:
			var offset=data.size()-int(row[9])*24
			traffic.add_stalls(id,int(row[8]),data.slice(offset))
			data=data.slice(0,offset)
		var distant=boulevard.mount(data,msg.sweep40)
		packets[id]=distant
		add_child(distant)
		return
	if kind=="routes":
		traffic.mount(data,id)
	elif kind=="people":
		packets[id]=people.mount(data)
	elif kind in ["roads","walk","kerb","parks"]:
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		var vertex_bytes=int(msg.streetVertices)*4 if msg.streetVertices!=null else data.size()/5
		a[Mesh.ARRAY_VERTEX]=data.slice(0,vertex_bytes*3).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=data.slice(vertex_bytes*3,vertex_bytes*5).to_vector2_array()
		if msg.streetVertices!=null:a[Mesh.ARRAY_INDEX]=data.slice(vertex_bytes*5).to_int32_array()
		var node=MeshInstance3D.new()
		node.mesh=ArrayMesh.new()
		node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override=lawns if kind=="parks" else materials[["roads","walk","kerb"].find(kind)]
		add_child(node)
		packets[id]=node
	elif kind in ["mesh","ground"]:
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		if kind=="mesh" and msg.sections!=null:
			var group=Node3D.new()
			var p=player.position
			var nearest=Vector2(clampf(p.x,float(row[1]),float(row[3])),clampf(p.z,float(row[2]),float(row[4])))
			var job=[group,data,JavaScriptBridge.js_buffer_to_packed_byte_array(msg.sections).to_int32_array(),0,0]
			if ready_for_play and nearest.distance_to(Vector2(p.x,p.z))>480.:
				background33.append(job)
			else:upload33(job,0)
			art.stone.track(id,JavaScriptBridge.js_buffer_to_packed_byte_array(msg.bins).to_int32_array())
			add_child(group)
			packets[id]=group
			return
		if kind=="mesh":
			var n=int(row[int(row.length)-1])*4 if data.size()<int(row[6]) else data.size()/7
			if n*7<data.size():a[Mesh.ARRAY_INDEX]=data.slice(n*7).to_int32_array()
			a[Mesh.ARRAY_VERTEX]=data.slice(0,n*3).to_vector3_array()
			a[Mesh.ARRAY_TEX_UV]=data.slice(n*3,n*5).to_vector2_array()
			a[Mesh.ARRAY_TEX_UV2]=data.slice(n*5,n*7).to_vector2_array()
			art.stone.track(id,JavaScriptBridge.js_buffer_to_packed_byte_array(msg.bins).to_int32_array())
		else:a[Mesh.ARRAY_VERTEX]=data.to_vector3_array()
		var node=MeshInstance3D.new()
		node.mesh=ArrayMesh.new()
		node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		node.material_override=clay if kind=="mesh" else ground
		if kind=="ground":
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.position.y=-.26
		add_child(node)
		packets[id]=node
	elif readers.has(kind) or kind=="details":
		var stride=28 if kind=="physics" else (20 if kind=="details" else 16)
		var n=data.decode_u32(0)
		var offset=4+stride*n
		var keys=[]
		var cells38:=PackedInt32Array()
		var bank=banks38.get(kind)
		var serial=Time.get_ticks_usec()
		live_visual[id]=serial
		var mult={"curb":32,"facades":48}.get(kind,1)
		for j in n:
			var k=data.decode_u32(8+j*stride)*mult
			var len=data.decode_u32((j+1)*stride)
			var block=data.slice(offset,offset+len)
			if bank!=null:
				cells38.append(data.decode_u32(4+j*stride))
				bank.register_cell(data.slice(4+j*stride,(j+1)*stride).to_int32_array())
			if kind in ["facades","curb","details"]:mounts.insert(0 if kind=="details" else mounts.size(),[id,str(id)+"_"+str(j),kind,block,k,serial])
			if readers.has(kind):readers[kind].blocks[k]=block
			keys.append(k)
			offset+=len
		if readers.has(kind):packets[id]=[kind,keys,cells38]
		# Only missing cells in the player’s current 7×7 collision window
		# can benefit from a rescan. Distant data and art-only arrivals
		# must not clear pending physics jobs or rebuild the grip index.
		var skyline=city.skyline
		if kind in ["physics","facades","curb"] and skyline._last!=Vector2i.MAX:
			for j in n:
				var cell=data.decode_u32(4+j*stride)
				if absi((cell>>10)-skyline._last.x)>3 or absi((cell&1023)-skyline._last.y)>3:continue
				if skyline.active.has(cell) or skyline.missing_tile(cell) or skyline.curb.missing_tile(cell) or skyline.facades.missing_tile(cell):continue
				skyline._last=Vector2i.MAX
				break
var paused38=null
var last_lights38=null
var previous_speed39:=0.0
var last_direction38:=Vector2.ZERO
func _process(dt):
	if not link:return
	if not ready_for_play and not opening_staged and host.ready_for_play and not host._hold_web_locker:
		opening_staged=city.skyline.stage_opening(player.position)
		if opening_staged and not boot:_mount_opening()
	paused=host.paused or (host.quick_locker!=null and host.quick_locker.open)
	if paused38!=paused:
		paused38=paused
		traffic.set_process(not paused)
		people.set_process(not paused)
	if city.air_traffic and (city.air_traffic.is_processing()==paused or city.air_traffic.is_physics_processing()==paused):
		city.air_traffic.set_process(not paused)
		city.air_traffic.set_physics_process(not paused)
	ray_actors.publish()
	if not paused and ready_for_play and host._reflections:
		ray_actors.begin(player.position)
		if ray_actors.writing:
			ray_actors.air(city.air_traffic)
			ray_actors.place(player.position,3)
	var start=Time.get_ticks_usec()
	if background33.size() and upload33(background33.front(),start+700):background33.pop_front()
	var allowance=850 if ready_for_play else 3600
	while Time.get_ticks_usec()-start<allowance:
		var msg=link.read()
		if msg==null:break
		ingest(msg)
	flush_visual(start)
	var depth39:=background33.size()+mounts.size()
	if depth39>=8 and not congested39 or depth39<=3 and congested39:
		congested39=not congested39
		link.pressure39(congested39)
	if not boot:stream_crossings(dt)
	var p=player.position
	var v=player.velocity
	if not boot and not paving_started:
		paving_started=true
		link.paving()
	art.sync_lights(traffic.elapsed)
	boulevard.update(traffic.elapsed,atlas)
	art.update_finish(atlas,clay)
	art.update(p,dt,v.length())
	traffic.player_here=not player.actions.goal.has("car") and not player.grind.active and not player.pole.active
	traffic.refresh(p,false)
	people.refresh(p,false)
	if last_lights38!=atlas.night:
		last_lights38=atlas.night
		traffic.fleet._shader.set_shader_parameter("headlight",atlas.night)
	var travel38:=Vector2(v.x,v.z)
	var turn38:=travel38.length_squared()>400. and travel38.normalized().dot(last_direction38)<.5
	var speed39:=travel38.length()
	var brake39:=speed39<8. and previous_speed39>25.
	if not boot and (brake39 or absf(speed39-previous_speed39)>22. or turn38 or last.distance_squared_to(Vector2(p.x,p.z))>2304.):
		previous_speed39=speed39
		last_direction38=travel38.normalized()
		last=Vector2(p.x,p.z)
		link.move(p.x,p.z,v.x,v.z,null if target==Vector2.INF else target.x,null if target==Vector2.INF else target.y,false)
	if not paused:
		atlas.apply(self,player.camera,dt)


var lanes40:ImageTexture
var crossing_mats=[]
var crossing_parts=[]
var crossing_jobs=[]
var crossing_live={}
var crossing_token39:=0
var bridge_nodes39={}
func release_bridge39(i):
	link.release39(i)
	crossing_live.erase(i)
	traffic.bridges.ready.erase(i)
	for j in range(crossing_jobs.size()-1,-1,-1):
		if crossing_jobs[j][0]==i:crossing_jobs.remove_at(j)
	for part in bridge_nodes39.get(i,[]):
		crossing_mats.erase(part.material_override)
		part.queue_free()
	bridge_nodes39.erase(i)
var crossing_clock=0.
func stream_crossings(dt):
	crossing_clock-=dt
	if crossing_clock<=0.:
		crossing_clock=.6
		var locations=player.grind.rails.route_data[3]
		for i in locations.size():
			var pos=locations[i][1]
			var center39:=Vector2(pos[0],pos[2])
			var distance39:=Vector2(player.position.x,player.position.z).distance_squared_to(center39)
			if target!=Vector2.INF:distance39=minf(distance39,target.distance_squared_to(center39))
			if crossing_live.has(i):
				if distance39>3400.*3400.:release_bridge39(i)
			elif distance39<2900.*2900.:
				crossing_token39+=1
				crossing_live[i]=crossing_token39
				link.crossing(i,crossing_token39)
	if crossing_jobs.is_empty():return
	var job=crossing_jobs.pop_front()
	var idx=job[0]
	var row=job[1]
	var buf:PackedByteArray=job[2]
	var n=int(row[1])
	var offset=int(row[2])
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var verts=buf.slice(offset,offset+n*36).to_vector3_array()
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=buf.slice(offset+n*36,offset+n*60).to_vector2_array()
	var mask=Image.create_from_data(int(row[4]),int(row[3]),false,Image.FORMAT_R8,buf.slice(offset+n*60,offset+n*60+int(row[3]*row[4])))
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://crossing.gdshader")
	crossing_mats.append(mat)
	mat.set_shader_parameter("surface_weather",Vector2(atlas.wet,atlas.snow))
	mat.set_shader_parameter("cutout",ImageTexture.create_from_image(mask))
	mat.set_shader_parameter("tint",Vector3(.83,.63,.41) if idx==0 else Vector3(.47,.60,.67))
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	add_child(node)
	bridge_nodes39.get_or_add(idx,[]).append(node)
	if row[3]==1 and row[4]==1 and mask.get_pixel(0,0).r>.44:
		var shape=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		shape.set_faces(verts)
		var body=city.skyline._body(node,true,"bridge")
		city.skyline._add(body,shape)
	if row==crossing_parts[idx][-1]:
		traffic.bridges.ready[idx]=true
		print("CROSSING READY ",idx)

# Use the portal atlas so a crossing has the same name on foot and in flight.
var area_current=[]
var area_candidate=""
var area_since=0.
var area_poll=0.
var area_quiet=0.

func arrival_at(at:Vector3,dt:float):
	var db=player.grind.rails.route_data
	if not db or not host.instruments:return
	area_quiet=maxf(0.,area_quiet-dt)
	area_poll+=dt
	if area_poll<.20:return
	var elapsed=minf(area_poll,.25)
	area_poll=0.
	var nearest=[]
	var distance=INF
	var previous=INF
	var here=Vector2(at.x,at.z)
	for row in db[1]:
		var d=here.distance_squared_to(Vector2(row[0],row[1]))
		if d<distance:
			distance=d
			nearest=row
		if area_current and row[3]==area_current[3]:previous=minf(previous,d)
	if not nearest:return
	if not area_current:
		area_current=nearest
		area_quiet=3.9
		host.instruments.show_arrival("New York City",nearest[3]+" / "+db[2][int(nearest[2])],2)
		return
	if nearest[3]==area_current[3] or sqrt(previous)-sqrt(distance)<32.:
		area_candidate=""
		area_since=0.
		return
	if area_candidate!=nearest[3]:
		area_candidate=nearest[3]
		area_since=0.
		return
	area_since+=elapsed
	if area_since<.55 or area_quiet>0.:return
	var major=area_current[2]!=nearest[2]
	var borough=db[2][int(nearest[2])]
	area_current=nearest
	area_candidate=""
	area_since=0.
	area_quiet=3.6 if major else 2.8
	host.instruments.show_arrival(borough if major else nearest[3],nearest[3] if major else borough,1 if major else 0)

func portal_arrival(row:Array,borough:String):
	area_current=row
	area_candidate=""
	area_since=0.
	area_quiet=4.
	host.instruments.show_arrival(borough,row[4] if row[4] else row[3],1)

func ocean_mesh():
	var grid=SurfaceTool.new()
	grid.begin(Mesh.PRIMITIVE_TRIANGLES)
	grid.set_normal(Vector3.UP)
	grid.set_tangent(Plane(1,0,0,1))
	for z in range(-32,32):
		for x in range(-32,32):
			var base=(z*64+x+2080)*4
			grid.set_uv(Vector2(x,z))
			grid.add_vertex(Vector3(x*40,0,z*40))
			grid.add_vertex(Vector3((x+1)*40,0,z*40))
			grid.add_vertex(Vector3((x+1)*40,0,(z+1)*40))
			grid.add_vertex(Vector3(x*40,0,(z+1)*40))
			for i in [0,1,2,0,2,3]:grid.add_index(base+i)
	return grid.commit()
