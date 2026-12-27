extends Node3D
# Each span shares its measured centerline between the renderer and controller.
# Only legacy scenes call setup(). Citywide uses enter_nyc() with live
# route packets and must not instantiate the old rail atlas on script load.
const STEEL = preload("res://grind_metal.gdshader")
const UP := Vector3.UP
const INK := Color("263347")
const BRASS := Color("dd9961")
const SILVER := Color("b1c4ce")
const Styles = preload("res://grind_styles.gd")
const METER := 96.
const RADIUS := .059
var spans: Array
var nodes := {}
var tiles := {}
var mounted := {}
var rod := CylinderMesh.new()
var _phone := false
var pieces: Array[Transform3D] = []
var finish: Array[Color] = []
var last := Vector3.INF
var poles := {}
var art:=preload("res://rail_art/renderer.gd").new()
var street
var live_profiles := false
var _profile_source: Resource
var _near_banks := {}
var _tiles_pending: Array[Vector2i] = []


func setup(full: bool):
	var data: Resource = load("res://grind_city.res" if full else "res://grind_district.res")
	spans = data.get_meta("spans")
	rod.top_radius = 1.
	rod.bottom_radius = 1.
	rod.height = 1.
	_phone = street != null and street.web_packs != null and street.web_packs.phone
	rod.radial_segments = 5 if _phone else 8
	rod.cap_top = not _phone
	rod.cap_bottom = not _phone
	rod.rings = 0
	var mat := ShaderMaterial.new()
	mat.shader = STEEL
	rod.material = mat
	for i in spans.size():
		var path: PackedVector3Array = spans[i][0]
		for p in [path[0],path[-1]]:
			if not nodes.has(p):
				nodes[p]=[]
				poles[p]=i
			nodes[p].append(i)
		var key:=tile(path[path.size()/2])
		if not tiles.has(key): tiles[key]=[]
		tiles[key].append(i)
	if data.has_meta("paths"):
		if street and street.web_packs:
			_profile_source = data
		else:
			_load_profiles(data)

func _load_profiles(data: Resource) -> void:
	var packs = street.web_packs if street else null
	if packs and packs.groups.has("rail-art"):
		while not await packs.fetch("rail-art"):
			await get_tree().create_timer(2.0).timeout
	if not ResourceLoader.exists(art.CATALOG_PATH):
		return
	var catalog := load(art.CATALOG_PATH)
	if packs and catalog.has_meta("profile_banks"):
		if not await _load_browser_banks(catalog, packs):
			return
	art.setup(data, catalog)
	live_profiles = true
	print("AVENUE ART READY")
	if packs:
		var camera := get_viewport().get_camera_3d()
		if camera:
			art.refresh(self, camera.global_position, street.atmosphere_index)
	for page: MultiMeshInstance3D in mounted.values():
		page.hide()
		page.queue_free()
	mounted.clear()
	last = Vector3.INF

func _load_browser_banks(catalog: Resource, packs: Node) -> bool:
	var profiles: Array = []
	var maps: Array = []
	for file: String in catalog.get_meta("profile_banks"):
		while not packs.reserve_stream_slice():
			await get_tree().process_frame
		var bank := load("res://rail_art/" + file)
		if not bank: return false
		profiles.append_array(bank.get_meta("entries"))
	for file: String in catalog.get_meta("map_banks"):
		while not packs.reserve_stream_slice():
			await get_tree().process_frame
		var bank := load("res://rail_art/" + file)
		if not bank: return false
		var texture := Texture2DArray.new()
		var layers: Array[Image] = []
		layers.assign(bank.get_meta("entries"))
		if texture.create_from_images(layers) != OK: return false
		maps.append(texture)
		packs.finish_stream_slice()
	catalog.set_meta("profiles", profiles)
	catalog.set_meta("maps", maps)
	return true

func tile(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/METER),floori(p.z/METER))

var nyc_edges
var data
var route_data=[]
func enter_nyc():
	if nyc_edges:return
	nyc_edges=true
	data=preload("res://packet_reader.gd").new()
	_profile_source=null
	live_profiles=false
	for page in mounted.values():page.queue_free()
	mounted.clear()
	tiles.clear()
	nodes.clear()
	poles.clear()
	spans=[]
	rod.height=1.
	rod.radial_segments=6
	rod.rings=0
	var material=ShaderMaterial.new()
	material.shader=STEEL
	rod.material=material
	route_data=JSON.parse_string(FileAccess.get_file_as_string("res://routes.json"))
	var atlas=Image.create(16,route_data[0].size(),false,Image.FORMAT_RGBAF)
	for r in route_data[0]:
		var a=Vector3(r[0],r[1],r[2])
		var b=Vector3(r[3],r[4],r[5])
		var line=PackedVector3Array([a])
		var count=clampi(ceili(a.distance_to(b)/4.),2,15)
		if r.size()>7:
			for q in r[7]:line.append(Vector3(q[0],q[1],q[2]))
		else:
			for j in range(1,count):line.append(a.lerp(b,float(j)/count))
		line.append(b)
		var zone=int(r[6])
		var idx=spans.size()
		for p in [a,b]:
			if not poles.has(p):poles[p]=idx
			nodes.get_or_add(p,[]).append(idx)
		tiles.get_or_add(tile((a+b)*.5),[]).append(idx)
		spans.append([line,1,zone%4,[a.slide(UP),1],[b.slide(UP),1],zone*7%72,zone%12])
		for j in line.size():
			# Mesh instances already translate to line[0]. Profiles use the top of the rail.
			var point=line[j]-line[0]+UP*RADIUS
			atlas.set_pixel(j,idx,Color(point.x,point.y,point.z,1.))
	_profile_source=Resource.new()
	_profile_source.set_meta("paths",atlas)
	last=Vector3.INF

func exposed(_point:Vector3,_along:Vector3)->bool:
	return true

var lamp_slots=[]
func nearby(p:Vector3)->Array:
	
	var k:=tile(p)
	var result: Array=[]
	for x in range(-1,2):
		for z in range(-1,2):
			result.append_array(tiles.get(k+Vector2i(x,z),[]))
	if nyc_edges:
		var lamps=street.skyline.grips.lamps
		for j in lamps.size():
			if j==lamp_slots.size():
				lamp_slots.append(spans.size())
				spans.append([])
			spans[lamp_slots[j]]=[lamps[j],3,0]
			result.append(lamp_slots[j])
	return result

func request_detail(code: int) -> void:
	if _near_banks.has(code): return
	var group := "rail-near-%d" % code
	var packs = street.web_packs
	_near_banks[code] = true
	if not await packs.fetch(group):
		await get_tree().create_timer(2.).timeout
		_near_banks.erase(code)
		return
	while not packs.reserve_asset_mount():
		await get_tree().process_frame
	var entries: Array = load("res://rail_art/near-%d.res" % code).get_meta("entries")
	for i in 2:
		var key := code*3+i+1
		art.meshes[key] = entries[i]
		if art.batches.has(key): art.batches[key].multimesh.mesh = entries[i]

func refresh(p: Vector3) -> void:
	if spans.is_empty(): return
	# Plain spans share collision and centre lines with the optional profiles.
	if _profile_source and (nyc_edges or not street.web_packs.light_start) and p.y < 105.:
		for i in nearby(p):
			var path: PackedVector3Array = spans[i][0]
			if spans[i].size()>5 and spans[i][5] >= 0 and p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,path[0],path[-1])) < 10000.:
				var data := _profile_source
				_profile_source = null
				_load_profiles(data)
				break
	if live_profiles: art.refresh(self,p,street.atmosphere_index if street else 0)
	var packs = street.web_packs if street else null
	if last.distance_squared_to(p) >= 144.:
		last = p
		var flat := Vector2(p.x,p.z)
		for key: Vector2i in mounted.keys():
			if flat.distance_squared_to(_tile_center(key)) > (202. if _phone else 295.) ** 2:
				mounted[key].queue_free()
				mounted.erase(key)
		_tiles_pending.clear()
		var center := tile(p)
		for x in range(-3,4):
			for z in range(-3,4):
				var key := center + Vector2i(x,z)
				if tiles.has(key) and not mounted.has(key) and flat.distance_squared_to(_tile_center(key)) < (169. if _phone else 245.) ** 2:
					_tiles_pending.append(key)
		_tiles_pending.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return flat.distance_squared_to(_tile_center(a)) < flat.distance_squared_to(_tile_center(b)))
	if packs:
		if not _tiles_pending.is_empty() and packs.reserve_stream_slice():
			build_tile(_tiles_pending.pop_front())
	else:
		for key in _tiles_pending:
			build_tile(key)
		_tiles_pending.clear()

static func _tile_center(key: Vector2i) -> Vector2:
	return (Vector2(key) + Vector2.ONE * .5) * METER

func build_tile(k:Vector2i):
	pieces.clear()
	finish.clear()
	for i:int in tiles[k]:
		draw_span(i)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=rod
	mm.instance_count=pieces.size()
	for i in pieces.size():
		mm.set_instance_transform(i,pieces[i])
		mm.set_instance_custom_data(i,finish[i])
	var page:=MultiMeshInstance3D.new()
	page.multimesh=mm
	page.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(page)
	mounted[k]=page

func beam(a:Vector3,b:Vector3,r:float,color:Color,mode:=.45):
	var along:=(b-a).normalized()
	if along.is_zero_approx():return
	var cross:=along.cross(UP if absf(along.y)<.995 else Vector3.RIGHT).normalized()
	var basis:=Basis(cross*r,along*(a.distance_to(b)+minf(.013,r*.35)),cross.cross(along)*r)
	pieces.append(Transform3D(basis,(a+b)*.5))
	finish.append(Color(color.srgb_to_linear(),mode))

func socket(p:Vector3,base:Vector3,kind:int,style:int,side:Vector3,d:int):
	var stem:=Vector3(base.x,p.y-.23,base.z)
	var offset:=(p-stem).slide(UP)
	var paint:=Styles.enamel(d,style)
	if _phone:
		# Preserve supports and attachment points without tiny stacked fittings.
		if kind!=2 or (base.y>=4. and p.y-base.y<74.):
			beam(base,stem,.14,INK)
			beam(stem,p,.10,paint)
		beam(p-UP*.25,p+UP*.04,.135,SILVER)
		return
	if kind==2 and p.y-base.y>10.:
		# Open truss above roof anchors. Unanchored bays hang between pylons.
		beam(p-UP*.42,p,.15,INK)
		beam(p-UP*.16,p-UP*.075,.165,paint,.74)
		if base.y<4. or p.y-base.y>74.:return
		var rise:=p.y-base.y
		var top:=stem-UP*minf(6.,rise*.32)
		var r:=clampf(rise*.011,.18,.57)
		beam(base-UP*.16,top,r,INK)
		beam(base-UP*.16,base+UP*.48,r*1.66,SILVER)
		beam(top-UP*.66,top,r*1.11,paint,.68)
		beam(stem,p-UP*.23,.14,INK)
		for s:float in [-1.,1.]:
			var arm:=stem+side*s*.76
			beam(top,arm,.115,SILVER)
			beam(arm,stem,.122,INK)
			beam(arm,p-UP*.32,.081,SILVER)
		beam(top,p-UP*.39,.109,INK)
		return
	if kind==0:
		var wood:=d==Styles.TELEPHONE
		beam(base-UP*.09,stem,.125,Color("765042") if wood else INK,.07 if wood else .4)
		beam(base,base+UP*.62,.182,INK)
		beam(base+UP*.54,base+UP*.65,.191,paint)
		beam(stem-UP*.63,stem,.16,INK)
		if d==Styles.MARQUEE:
			beam(stem-UP*3.4,stem-UP*1.1,.134,paint,.86)
			beam(stem-UP*.52,stem-UP*.41,.167,paint,.75)
		elif d in [Styles.GANTRY,Styles.CONDUIT]:
			for level:float in [1.,1.27,1.54]:
				beam(base+UP*level,base+UP*(level+.12),.14,Styles.GOLD)
			beam(stem-UP*1.6+offset*.32,stem+offset*.32,.064,SILVER)
			beam(stem-UP*1.6,stem-UP*1.6+offset*.32,.064,SILVER)
		elif wood:
			beam(stem-UP*1.37,stem-UP*1.24,.142,BRASS)
			beam(stem-UP*1.48,stem-UP*1.44,.145,INK)
		beam(stem-offset*.58,p-UP*.23,.087,INK)
		beam(stem-UP*1.13,p-UP*.25,.048,SILVER)
		beam(stem-UP*.81,stem-offset*.54,.042,BRASS)
		for u:float in [-.54,-.21,.34]:
			var at:=stem+offset*u
			beam(at,at+UP*.16,.065,SILVER)
			beam(at+UP*.12,at+UP*.17,.08,INK)
		# Shielded lamp below the beam.
		var lamp:=stem+offset*.86-UP*.49
		beam(lamp,p-UP*.22,.05,INK)
		beam(lamp-UP*.08,lamp+UP*.04,.233,INK)
		beam(lamp-UP*.17,lamp-UP*.08,.183,Color("ffd29b"),.8)
	else:
		beam(base-UP*.09,p-UP*.13,.096,INK)
		beam(base-UP*.04,base+UP*.13,.21 if kind==2 else .148,INK)
		beam(base+UP*.12,base+UP*.19,.147,BRASS)
		if kind==1:
			for level:float in [.34,.59]:
				beam(base+UP*level,base+UP*(level+.085),.118,BRASS)
			beam(p-UP*.65,p-UP*.55,.118,paint,.69)
			beam(p-UP*.55,p-UP*.31,.115,INK)
			if p.y-base.y>4.:
				beam(base+UP*1.13,base+UP*2.16,.105,paint,.78 if d==Styles.THEATRE else .46)
		if kind==2:
			beam(p-UP*.56,p-UP*.39,.115,paint)
			for s in [-1.,1.]:
				beam(p-UP*.17+side*s*.34,p-UP*.68,.043,SILVER)
			beam(p-UP*.17-side*.36,p-UP*.17+side*.36,.063,INK)
	beam(p-UP*.30,p,.12,INK)
	beam(p-UP*.17,p-UP*.09,.125,paint,.74)

func draw_span(i:int):
	var row:Array=spans[i]
	var path:PackedVector3Array=row[0]
	var kind:int=row[1]
	var style:int=row[2]
	var d:int=row[6] if nyc_edges else Styles.design(row)
	var paint:=Styles.enamel(d,style)
	var side:=(path[-1]-path[0]).cross(UP).normalized()
	for end in 2:
		var p:=path[0] if end==0 else path[-1]
		if nyc_edges and poles[p]==i:
			var base:Vector3=p+side*4.6
			base.y=0.
			beam(base,base+UP*(p.y-1.),.17,INK)
			beam(base+UP*(p.y-1.),p-UP*.14,.12,paint)
			beam(base+UP*(p.y-4.),p-UP*.14,.085,SILVER)
			beam(p-UP*.15,p,.18,paint)
		elif poles[p]==i:socket(p,row[3+end][0],row[3+end][1],style,side,d)
	if _phone:
		# Drop only redundant collinear joints. Gameplay samples the full path.
		var start:=path[0]
		for k in range(1,path.size()):
			if k+1<path.size() and (path[k]-start).normalized().dot((path[k+1]-path[k]).normalized()) > .999995:
				continue
			beam(start,path[k],RADIUS*1.18,paint,1.)
			start=path[k]
		return
	var wire_a:Vector3=row[3][0]
	var wire_b:Vector3=row[4][0]
	wire_a.y=path[0].y
	wire_b.y=path[-1].y
	var n:=path.size()-1
	for j in n:
		var a:=path[j]
		var b:=path[j+1]
		var direction:=(b-a).normalized()
		if not live_profiles or row.size()<6 or row[5]<0:
			beam(a,b,RADIUS,paint,1.)
			Styles.bay(self,d,j,n,a,b,side,paint)
			if j==0 or j==n-1 or (kind>=2 and j%5==0):
				var c:=a.lerp(b,.45)
				beam(c-direction*.18,c+direction*.18,.078,INK)
				beam(c-direction*.105,c+direction*.105,.080,BRASS if kind>=2 else SILVER)
				beam(c-direction*.038,c+direction*.038,.082,paint,.78)
		if kind==0:
			# Utility wires terminate at porcelain insulators on each pole.
			for line in (2 if style%2==0 else 1):
				var u:float=[-.54,-.21][line]
				var start:=wire_a.lerp(path[0],u)-UP*.09
				var end:=wire_b.lerp(path[-1],u)-UP*.09
				var ta:=float(j)/n
				var tb:=float(j+1)/n
				var sag:=UP*(1.15+.46*line)
				beam(start.lerp(end,ta)-sag*4.*ta*(1.-ta),start.lerp(end,tb)-sag*4.*tb*(1.-tb),.019,INK,.12)
