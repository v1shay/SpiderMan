extends RefCounted
## Authored portals are immutable. Only nearby sectors own collision and rotors.
const P = preload("res://thread_profiles.gd")
const PROFILE = P.PROFILE
const TILE := 80.
const UP := Vector3.UP
const PARTS := ["rialto","luna","grand","depot","market","foundry","steam","marquee","cinema","clock","atrium","crown","exchange","relay","lattice","solar","bridge","uplink","turbine","rotor","tank"]
var tiles := {}
var mounted := {}
var rotors := {}
var models := {}
var last_eye := Vector3.INF
var host: Node3D
var clock := 0.
var shapes := {}

static func key(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x/TILE),floori(at.z/TILE))

static func profile(row: Array) -> Vector4:
	var shape: Vector4 = PROFILE[row[0]]
	if row[0]=="alley":
		shape.y = row[3]
		return shape
	if row[0]=="tank":
		return shape*Vector4(1.,1.,row[3],row[3])
	return shape*float(row[3]) if row.size()>3 else shape

static func box(body: StaticBody3D, center: Vector3, size: Vector3, cache := {}) -> void:
	var shape := cache.get(size) as BoxShape3D
	if not shape:
		shape = BoxShape3D.new()
		shape.size = size
		cache[size] = shape
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = center
	body.add_child(collision)

var packs
var loading := {}

func build(parent: Node3D, web_packs = null) -> Array:
	host = parent
	packs = web_packs
	if packs == null:
		for kind in PARTS:
			var mesh := load("res://assets/thread/%s.res" % kind) as ArrayMesh
			if mesh == null: return []
			models[kind] = mesh
	var resource := load("res://assets/thread/lanes.res")
	var rows: Array = resource.get_meta("lanes")
	for row: Array in rows:
		tiles.get_or_add(key(row[1]),[]).append(row)
	return rows

func nearby(at: Vector3, radius := 1) -> Array:
	var center := key(at)
	var result := []
	for i in range(-radius, radius + 1):
		for j in range(-radius, radius + 1):
			var k := center+Vector2i(i,j)
			if tiles.has(k) and (packs == null or mounted.has(k)): result.append_array(tiles[k])
	return result

func _style(row: Array) -> String:
	var kind: String = row[0]
	var style := kind
	if kind=="marquee":
		style = "depot" if row[1].z<200. else ("market" if row[1].x<0. else "marquee")
	elif kind=="cinema":
		var pos: Vector3 = row[1]
		if pos.x<0.:style = "cinema" if pos.z < -200. else "luna"
		elif pos.z < -500.:style = "rialto" if pos.x<320. else "grand"
		elif pos.z > 0.:style = "grand" if pos.x<320. else "cinema"
		else:style = "rialto" if pos.x>550. else "luna"
	return style

func _model(style: String) -> void:
	if models.has(style) or loading.has(style): return
	loading[style] = true
	var path := "res://assets/thread/%s.res" % style
	if ResourceLoader.exists(path) or await packs.fetch("portal-" + style):
		while not packs.reserve_asset_mount():
			await host.get_tree().process_frame
		var model := load(path) as ArrayMesh
		if model:
			preload("res://comic_look.gd").use_web_mesh(model)
			models[style] = model
	else:
		await host.get_tree().create_timer(2.).timeout
	loading.erase(style)
	last_eye = Vector3.INF

func _tile_ready(k: Vector2i) -> bool:
	var complete := true
	for row: Array in tiles[k]:
		var style := _style(row)
		if style not in PARTS: continue
		if not models.has(style):
			_model(style)
			complete = false
		if style == "turbine" and not models.has("rotor"):
			_model("rotor")
			complete = false
	return complete

func sync(eye: Vector3) -> void:
	if eye.distance_squared_to(last_eye)<100.: return
	last_eye = eye
	var center := key(eye)
	for k: Vector2i in mounted.keys():
		if (Vector2(k)+Vector2(.5,.5)).distance_to(Vector2(eye.x,eye.z)/TILE)<3.45: continue
		for row: Array in tiles[k]: rotors.erase(row[1])
		var old: Node3D = mounted[k]
		host.remove_child(old)
		old.queue_free()
		mounted.erase(k)
	for i in range(-3,4):
		for j in range(-3,4):
			var k := center+Vector2i(i,j)
			if mounted.has(k) or not tiles.has(k): continue
			if (Vector2(k)+Vector2(.5,.5)).distance_to(Vector2(eye.x,eye.z)/TILE)>3.3: continue
			if packs:
				# Ignore the far corners of the square grid until a real site
				# is close enough to see or to target from the current altitude.
				var close := false
				for row: Array in tiles[k]:
					if eye.distance_squared_to(row[1]) < (165. if packs.phone else 246.) ** 2:
						close = true
						break
				if not close or not _tile_ready(k): continue
			_mount(k)

func _mount(k: Vector2i) -> void:
	var sector := Node3D.new()
	var origin := Vector3((k.x+.5)*TILE,0,(k.y+.5)*TILE)
	sector.position = origin
	mounted[k] = sector
	var batches := {}
	for row: Array in tiles[k]:
		var kind: String = row[0]
		if kind=="jib":
			# The original mast feet now sit on a matching steel riser.
			var support := StaticBody3D.new()
			support.set_meta("web_surface",true)
			support.transform = Transform3D(Basis.looking_at(row[2],UP),row[1]-origin)
			var foot: Vector3 = Vector3.LEFT*7.2344*row[3]-UP*row[4]
			box(support,foot+UP*row[4]*.5,Vector3(1.7,row[4],1.7),shapes)
			sector.add_child(support)
			continue
		if kind not in PARTS: continue # Already present in the shipped city.
		var basis := Basis.looking_at(row[2],UP)
		var local := Transform3D(basis,row[1]-origin)
		# Neighbourhood signage shares the same structural clearances.
		var style := _style(row)
		if kind!="tank":batches.get_or_add(style,[]).append(local)
		var body := StaticBody3D.new()
		body.transform = local
		body.set_meta("semantic_kind","roof")
		body.set_meta("semantic_id","thread/%s/%s" % [kind,row[1]])
		body.set_meta("web_surface",true)
		sector.add_child(body)
		_solids(body,kind,row[3] if kind=="tank" else 1.)
		if kind=="turbine":
			var vane := MeshInstance3D.new()
			vane.mesh = models.rotor
			vane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			vane.visibility_range_end = 170.
			vane.position = UP*P.HUB
			body.add_child(vane)
			var rate := 1.2+fposmod(row[1].z,.72)
			vane.rotation.z = fposmod(row[1].x+clock*rate,P.TURN)
			rotors[row[1]] = {"vane":vane,"rate":rate,"speed":rate,"locked":false}
	for kind: String in batches:
		var bank := MultiMesh.new()
		bank.transform_format = MultiMesh.TRANSFORM_3D
		bank.mesh = models[kind]
		bank.instance_count = batches[kind].size()
		for index in bank.instance_count:
			bank.set_instance_transform(index,batches[kind][index])
		var art := MultiMeshInstance3D.new()
		art.multimesh = bank
		art.visibility_range_end = 340.
		art.lod_bias = .32
		art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sector.add_child(art)
	host.add_child(sector)
	sector.reset_physics_interpolation()

func _solids(body: StaticBody3D,kind: String, stretch: float) -> void:
	var shape: Vector4 = PROFILE[kind]
	# The cross sections match the actual gaps in the baked meshes.
	match kind:
		"foundry","crown","exchange":
			for r in [-1.,1.]:
				var height: float = {"foundry":10.9+r*1.25, "crown":15.6, "exchange":7.65}[kind]
				var dims: Vector2 = {"foundry":Vector2(1.56,1.56),"crown":Vector2(2.,2.38),"exchange":Vector2(1.58,1.65)}[kind]
				box(body,Vector3(r*shape.y,height/2.,0),Vector3(dims.x,height,dims.y),shapes)
		"clock","atrium","steam","marquee","cinema":
			var top: float = {"clock":9.25,"atrium":7.66,"steam":7.75,"marquee":8.4,"cinema":9.8}[kind]
			var width: float = {"clock":1.4,"atrium":.46,"steam":.64,"marquee":.4,"cinema":.48}[kind]
			for r in [-1.,1.]:
				box(body,Vector3(r*shape.y,top/2.,0),Vector3(width,top,2.*shape.x+.24),shapes)
			box(body,Vector3(0,top,0),Vector3(2.*shape.y+width,.38,2.*shape.x+.28),shapes)
			match kind:
				"clock":box(body,Vector3(0,11.92,0),Vector3(5.3,5.,2.84),shapes)
				"marquee":box(body,Vector3(0,9.96,0),Vector3(11.8,3.,.54),shapes)
				"cinema":box(body,Vector3(0,11.5,0),Vector3(12.,3.3,.7),shapes)
				"atrium":box(body,Vector3(0,8.7,0),Vector3(5.,1.75,6.35),shapes)
				"steam":box(body,Vector3(0,8.55,0),Vector3(5.,1.4,2.95),shapes)
		"turbine":
			box(body,Vector3(0,6.93,1.46),Vector3(1.05,13.86,1.05),shapes)
			box(body,Vector3(0,14,1.2),Vector3(1.2,1.2,3.1),shapes)
			box(body,Vector3(0,1.,1.46),Vector3(2.4,2.,2.4),shapes)
		"uplink","relay":
			for r in [-1.,1.]:
				var x: float = r*shape.y
				var h := (7.4 if r<0 else 6.05) if kind=="uplink" else (12.95 if r<0 else 14.7)
				box(body,Vector3(x,h*.5,0),Vector3(1.11,h,1.11),shapes)
				box(body,Vector3(x,1.,0),Vector3(2.6,2.,2.6),shapes)
				if kind=="uplink":
					box(body,Vector3(x,h+4.,0),Vector3(4.4,4.6,2.86),shapes)
					box(body,Vector3(x,h,0),Vector3(3.58,.43,3.5),shapes)
		_:
			var h: float = {"tank":6.11*stretch,"lattice":7.85,"bridge":10.9,"solar":10.8}[kind]
			for r in [-1.,1.]:
				box(body,Vector3(r*shape.y,h*.5,0),Vector3(.34,h,shape.x*2.+.32),shapes)
			box(body,Vector3(0,h,0),Vector3(shape.y*2.+.7,.6,shape.x*2.+.42),shapes)
			if kind=="lattice":box(body,Vector3(0,11.94,0),Vector3(1.7,7.95,1.7),shapes)
			if kind=="solar":box(body,Vector3(0,12.5,0),Vector3(6.3,2.94,2.65),shapes)
			if kind=="bridge":
				for z in [-1.55,1.55]:
					box(body,Vector3(0,12.2,z),Vector3(24.,2.7,.2),shapes)

func spin(dt: float) -> void:
	clock += dt
	for rotor: Dictionary in rotors.values():
		if rotor.locked: continue
		rotor.speed = move_toward(rotor.speed,rotor.rate,dt*3.)
		rotor.vane.rotate_z(rotor.speed*dt)

func brake(plan: Dictionary) -> void:
	if plan.kind!="turbine":return
	var rotor: Dictionary = rotors[plan.center]
	rotor.locked = true
	var angle: float = rotor.vane.rotation.z
	plan.rotor = rotor
	plan.angle = angle
	plan.stop = ceilf((angle+.025)/P.TURN)*P.TURN
	plan.brake = minf(.6,plan.span*.76)

func track(plan: Dictionary,time: float) -> void:
	if not plan.has("rotor"):return
	var t := clampf(time/plan.brake,0.,1.)
	var angle := lerpf(plan.angle,plan.stop,t*(2.-t))
	plan.rotor.vane.rotation.z = angle
	# Use the same local pivot as the mesh. Both web tips follow the gold cuffs.
	var pivot: Vector3 = plan.center+UP*P.HUB
	var spin_basis := Basis(plan.axis,plan.stop-angle)
	for i in 2:
		var cuff := Vector3(UP*2.)+Vector3(plan.along).cross(UP)*3.4641*(2*i-1)
		plan.pins[i] = pivot+spin_basis*cuff

func unlock(plan: Dictionary) -> void:
	if plan.has("rotor"):
		plan.rotor.locked = false
		plan.rotor.speed = 0.
