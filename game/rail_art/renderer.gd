extends RefCounted
# Reuse the same 36 m sections, bent in the vertex stage onto baked riding curves.
const CATALOG_PATH := "res://rail_art/styles.res"
const ShaderFile=preload("res://rail_art/live.gdshader")
const Atmosphere=preload("res://city_atmosphere.gd")
var meshes: Array
var palettes: Array
var textures: Array
var leaves:ImageTexture
var paths:ImageTexture
var mats:={}
var batches:={}
var previous:={}
var look:=0
var last:=Vector3.INF
var last_scale:=0.

func setup(data: Resource, catalog: Resource) -> void:
	meshes = catalog.get_meta("profiles")
	palettes = catalog.get_meta("palettes")
	textures = catalog.get_meta("maps")
	paths=ImageTexture.create_from_image(data.get_meta("paths"))
	leaves=ImageTexture.create_from_image(catalog.get_meta("leaf"))

func finish(code:int,close:bool)->ShaderMaterial:
	var key:=code*2+int(close)
	if not mats.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=ShaderFile
		mat.set_shader_parameter("rail_paths",paths)
		mat.set_shader_parameter("leaf",leaves)
		mat.set_shader_parameter("plate",textures[0])
		mat.set_shader_parameter("grain",textures[1])
		mat.set_shader_parameter("gloss",textures[2])
		mat.set_shader_parameter("near_detail",close)
		mat.set_meta("pair",palettes[code/8][code%8])
		mats[key]=mat
		tone(mat)
	return mats[key]

static func phase(i:int)->float:
	return fmod((i+1)*2.399963229728653,TAU)

static func path_instance(index: int, point_count: int) -> Color:
	# Compatibility stores each component as a half float. Split the row
	# into bytes so odd rows above 2048 still address their own curve.
	return Color(index & 255, point_count - 1, phase(index), index >> 8)

func refresh(net,p:Vector3,sky:int):
	if sky!=look:time_of_day(sky)
	var view:Viewport=net.get_viewport()
	var scale:=clampf(view.get_visible_rect().size.y*view.scaling_3d_scale/900.,.56,1.5)
	if last.distance_squared_to(p)<36. and is_equal_approx(last_scale,scale):return
	last=p
	last_scale=scale
	var groups:={}
	var center:Vector2i=net.tile(p)
	for x in range(-5,6):
		for z in range(-5,6):
			var key:=center+Vector2i(x,z)
			if not net.tiles.has(key):continue
			for i:int in net.tiles[key]:
				var row:Array=net.spans[i]
				var code:int=row[5]
				if code<0:continue
				var path:PackedVector3Array=row[0]
				var dist:=p.distance_squared_to(path[path.size()/2])
				if dist>(160000. if row[1]>=2 else 52900.):continue
				var lod:=0
				if dist<16384.:
					var d:=p.distance_to(Geometry3D.get_closest_point_to_segment(p,path[0],path[-1]))
					if d<70.*scale and net.street and net.street.web_packs:
						net.request_detail(code)
					if d<17.*scale:lod=2
					elif d<46.*scale:lod=1
				var batch:=code*3+lod
				if not groups.has(batch):groups[batch]=[]
				groups[batch].append(i)
	for key in previous:
		if not groups.has(key):batches[key].hide()
	for key:int in groups:
		var ids:Array=groups[key]
		if previous.get(key)==ids:continue
		if not batches.has(key):
			var node:=MultiMeshInstance3D.new()
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.material_override=finish(key/3,key%3>0)
			node.multimesh=MultiMesh.new()
			node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
			node.multimesh.use_custom_data=true
			node.multimesh.mesh=meshes[key]
			net.add_child(node)
			batches[key]=node
		var page:MultiMeshInstance3D=batches[key]
		var mm:=page.multimesh
		if mm.instance_count<ids.size():mm.instance_count=nearest_po2(ids.size())
		mm.visible_instance_count=ids.size()
		var bounds:=AABB(net.spans[ids[0]][0][0],Vector3.ZERO)
		for j in ids.size():
			var i:int=ids[j]
			var path:PackedVector3Array=net.spans[i][0]
			bounds=bounds.expand(path[0]).expand(path[-1])
			mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,path[0]))
			mm.set_instance_custom_data(j, path_instance(i, path.size()))
		mm.custom_aabb=bounds.grow(12.)
		page.show()
	previous=groups

func time_of_day(index:int):
	look=index
	for mat in mats.values():tone(mat)

func tone(mat):
	var sky:=Atmosphere.profile(look)
	var pair:String=mat.get_meta("pair")
	var night:=look in [3,4,5,7]
	var tint:=Color(sky[6])
	var sun:=Color(sky[5])
	var head:=Color(pair.left(6))
	var tail:=Color(pair.right(6))
	# Adapt in HSV to keep primary and secondary colors saturated.
	head.h=fposmod(head.h+[0.,-.026,.024,.045,.064,-.044,.021,.033][look],1.)
	tail.h=fposmod(tail.h+[0.,-.012,.046,.072,.094,-.025,.04,.058][look],1.)
	mat.set_shader_parameter("head",head.lerp(sun,.008 if night else .022))
	mat.set_shader_parameter("tail",tail.lerp(tint,.032))
	mat.set_shader_parameter("power",[1.15,1.3,1.55,1.95,2.35,1.72,1.24,1.91][look])
	mat.set_shader_parameter("rim",tint)
	mat.set_shader_parameter("sun",sun)
	mat.set_shader_parameter("dusk",Color(sky[4]))

func impact_color(row:Array,i:int,fraction:float)->Color:
	var code:int=row[5]
	if code<0:
		var style:=preload("res://grind_styles.gd").design(row)
		if style in [5,6,9,10]:return preload("res://grind_styles.gd").enamel(style,row[2])
		return Color("ffac37")
	if code>=72:return [Color("91e651"),Color("ffabc3"),Color("ffe889")][1 if code==74 else (2 if code in [75,77] else 0)]
	if code/8 in [3,4,6,8]:return Color("ffac37")
	var mat:=finish(code,true)
	var head:Color=mat.get_shader_parameter("head")
	var tail:Color=mat.get_shader_parameter("tail")
	var stripe:=smoothstep(.12,.93,.5+.5*sin(fraction*36.*.88+phase(i)+.13*Time.get_ticks_msec()*.001))
	return head.srgb_to_linear().lerp(tail.srgb_to_linear(),stripe).linear_to_srgb()
