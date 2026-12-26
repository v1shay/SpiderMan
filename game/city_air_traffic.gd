extends Node3D

const ComicLook = preload("res://comic_look.gd")
const WebPacks = preload("res://web_packs.gd")

# Fuselage sections in each imported model’s local coordinates. Outer
# wing tips, blades and propellers are deliberately outside the rideable deck.
const HULLS := {
	"helicopter": [Vector3(0, 1.56, -.30), Vector3(.95, 1.45, 2.53), .67, "Helicopter"],
	"light-plane": [Vector3(0, 1.56, .38), Vector3(.80, 1.13, 2.48), .64, "Light plane"],
	"biplane": [Vector3(0, 1.75, .12), Vector3(.72, .82, 2.32), .53, "Biplane"],
	"airliner": [Vector3(0, 3.15, 2.0), Vector3(1.88, 1.95, 14.5), .74, "Airliner"],
	"airship-blimp": [Vector3(0, 9.90, -1.0), Vector3(6.68, 6.92, 25.2), .73, "Blimp"],
}
const SAMPLES := 112
const FOLDER := "res://assets/city_rebuild/air/"
const CITY_RIGHT := Vector2(.508016, .861348)
const CITY_NORTH := Vector2(.861348, -.508016)
const CITY_ORIGIN := Vector2(198.0, 271.2)
const ROUTES := [
	# Model, count, circuit radii, typical altitude, spacing between levels, orbit duration, visibility.
	["helicopter", 36, Vector2(128.0, 208.0), 59.0, 12.0, 75.0, 560.0],
	["light-plane", 16, Vector2(218.0, 335.0), 108.0, 14.0, 69.0, 715.0],
	["biplane", 8, Vector2(198.0, 246.0), 83.0, 16.0, 92.0, 640.0],
	["airliner", 8, Vector2(420.0, 650.0), 193.0, 26.0, 92.0, 1000.0],
	["airship-blimp", 14, Vector2(172.0, 268.0), 71.0, 14.0, 228.0, 965.0],
]

class Flight:
	var rig: AnimatableBody3D
	var hull: CollisionShape3D
	var craft: Node3D
	var rotors: Array[Node3D] = []
	var model: String
	var center: Vector3
	var axes: Vector2
	var speed: float
	var phase: float
	var angle: float
	var rise: float
	var bank: float
	var distance_limit: float
	var clearance := PackedFloat32Array()

var flights: Array[Flight] = []
var _clock := 0.0
var _refresh := 0.0
var _web := OS.has_feature("full_city_web")
var _web_airspace: Dictionary = {}
var packs: WebPacks
var _hulls: Dictionary[String, ConvexPolygonShape3D] = {}
var _model_cache: Dictionary[String, PackedScene] = {}
var _queued_flight: Flight
var _model_batch := WebPacks.PreloadBatch.new()

func build(airspace: Dictionary = {}) -> void:
	name = "Civilian air traffic"
	if _web:
		_web_airspace = airspace
	for profile: Array in ROUTES:
		var model: String = profile[0]
		for index: int in profile[1]:
			var flight := Flight.new()
			flight.model = model
			flight.rig = AnimatableBody3D.new()
			flight.rig.sync_to_physics = false
			flight.rig.collision_layer = 0
			flight.rig.collision_mask = 0
			flight.rig.name = "%s_%02d" % [model, index + 1]
			add_child(flight.rig)
			var sector := (index * 5 + flights.size() / 7) % 16
			var grid := Vector2(sector % 4 - 1.5, sector / 4 - 1.5) * 435.0 + CITY_ORIGIN
			grid += Vector2(sin(index * 2.13), cos(index * 2.44)) * 57.0
			var anchor := CITY_RIGHT * grid.x + CITY_NORTH * grid.y
			flight.center = Vector3(anchor.x, profile[3] + profile[4] * (index % 3), anchor.y)
			flight.axes = profile[2] * (1.0 + .08 * (index % 3))
			flight.angle = index * 1.31
			flight.speed = TAU / (profile[5] + 5.0 * (index % 5)) * (-1.0 if index % 2 else 1.0)
			flight.phase = fposmod(index * 2.39 + flights.size() * .42, TAU)
			flight.rise = 2.8 if model == "airship-blimp" else 5.7
			flight.bank = .025 if model == "airship-blimp" else .13
			flight.distance_limit = profile[6]
			flight.rig.set_meta("semantic_id", "flight/" + str(flight.rig.name))
			flight.rig.set_meta("semantic_kind", "aircraft")
			flight.rig.set_meta("rideable_vehicle", true)
			flight.rig.set_meta("vehicle_label", HULLS[model][3])
			if not _web and not airspace.is_empty():
				_sample_clearance(flight, airspace)
			flights.append(flight)
			_place(flight, 0.0)

func append_swing_contacts(raycast: Callable, from: Vector3, reach: float, contacts: Array[Dictionary], aim := Vector3.ZERO) -> void:
	for flight in flights:
		if flight.hull == null:
			continue
		var center := flight.hull.global_position
		var offset := center - from
		if offset.y < -.35 or offset.length_squared() > (reach + 7.0) ** 2:
			continue
		if offset.length_squared() > 75.*75. and offset.normalized().dot(aim) < .96: continue
		var hit: Dictionary = raycast.call(from, center)
		if hit.is_empty() or hit.collider != flight.rig:
			continue
		var pin: Vector3 = hit.position + hit.normal * .055
		contacts.append({"point": pin, "type": "vehicle", "vehicle": weakref(flight.rig),
			"local": flight.rig.to_local(pin), "label": flight.rig.get_meta("vehicle_label")})

func _sample_clearance(flight: Flight, airspace: Dictionary) -> void:
	var peaks := PackedFloat32Array()
	peaks.resize(SAMPLES)
	var footprint := 26.0 if flight.model in ["airship-blimp", "airliner"] else 8.5
	for index in SAMPLES:
		var angle := TAU * index / SAMPLES
		var offset := (Vector2(cos(angle),sin(angle)) * flight.axes).rotated(flight.angle)
		var at := Vector2(flight.center.x,flight.center.z) + offset
		for spread: Vector2 in [Vector2.ZERO, Vector2.RIGHT * footprint, Vector2.LEFT * footprint,
				Vector2.UP * footprint, Vector2.DOWN * footprint]:
			peaks[index] = maxf(peaks[index], _ceiling(at + spread, airspace) + 23.0 - flight.center.y)
	flight.clearance.resize(SAMPLES)
	for index in SAMPLES:
		var height := 0.0
		for step in range(-12,13):
			var weight := 1.0 - smoothstep(1.0, 12.0, absf(step))
			height = maxf(height, peaks[posmod(index+step,SAMPLES)] * weight)
		flight.clearance[index] = height

func _ceiling(at: Vector2, data: Dictionary) -> float:
	var origin := Vector2(data.x, data.z)
	var sample := (at-origin) / float(data.step)
	var x := floori(sample.x)
	var y := floori(sample.y)
	var width: int = data.width
	var height: int = data.height
	if x < 0 or y < 0 or x + 1 >= width or y + 1 >= height:
		return 0.0
	var grid: Array = data.samples
	var offset := x + y * width
	return maxf(maxf(grid[offset], grid[offset+1]), maxf(grid[offset+width], grid[offset+width+1]))

func _fuselage(model: String) -> ConvexPolygonShape3D:
	if _hulls.has(model):
		return _hulls[model]
	var half: Vector3 = HULLS[model][1]
	var shoulder: float = HULLS[model][2]
	var points := PackedVector3Array()
	for along: float in [-1.0, -shoulder, 0.0, shoulder, 1.0]:
		var profile := .24 if absf(along) > .99 else (.86 if along != 0.0 else 1.0)
		for index in 12:
			var angle := (float(index) + .5) * TAU / 12.0
			points.append(Vector3(cos(angle) * half.x * profile, sin(angle) * half.y * profile, along * half.z))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	_hulls[model] = shape
	return shape

func _mount(flight: Flight, asset: PackedScene) -> void:
	if flight.clearance.is_empty() and not _web_airspace.is_empty():
		_sample_clearance(flight, _web_airspace)
		_place(flight, 0.0)
	flight.craft = asset.instantiate() as Node3D
	flight.rig.add_child(flight.craft)
	flight.hull = CollisionShape3D.new()
	flight.hull.shape = _fuselage(flight.model)
	flight.hull.position = HULLS[flight.model][0]
	flight.rig.add_child(flight.hull)
	flight.rig.collision_layer = 1
	flight.rig.reset_physics_interpolation()
	for mesh: MeshInstance3D in flight.craft.find_children("*", "MeshInstance3D", true, false):
		if _web and mesh.mesh:
			ComicLook.use_web_mesh(mesh.mesh)
		mesh.lod_bias = .66
		# Aircraft paint and silhouettes remain visible while distant objects skip shadow submissions.
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if flight.model == "airship-blimp":
		flight.craft.position.z = 26.0
	for child_name in [&"Main_Rotor", &"Tail_Rotor", &"Propeller"]:
		var rotor := flight.craft.find_child(child_name, true, false) as Node3D
		if rotor:
			flight.rotors.append(rotor)

func _place(flight: Flight, _delta: float) -> void:
	var phase := _clock * flight.speed + flight.phase
	var offset := (Vector2(cos(phase), sin(phase)) * flight.axes).rotated(flight.angle)
	var tangent := (Vector2(-sin(phase), cos(phase)) * flight.axes * signf(flight.speed)).rotated(flight.angle)
	var lift := 0.0
	if not flight.clearance.is_empty():
		var sample := fposmod(phase, TAU) * float(SAMPLES) / TAU
		var index := floori(sample)
		lift = lerpf(flight.clearance[index], flight.clearance[(index + 1) % SAMPLES],
			sample - float(index) if not sectors.is_empty() else smoothstep(0.0, 1.0, sample - float(index)))
	flight.rig.position = flight.center + Vector3(offset.x, sin(phase * 2.0) * flight.rise + lift, offset.y)
	flight.rig.rotation = Vector3(0.0, atan2(-tangent.x, -tangent.y) + PI, signf(flight.speed) * flight.bank)

func _mount_queued() -> void:
	if not packs or _queued_flight == null or not packs.allow_visuals() or not packs.reserve_stream_slice():
		return
	var model := _queued_flight.model
	var asset := _model_cache.get(model) as PackedScene
	if asset == null:
		var path := FOLDER + model + ".glb"
		var dependencies := packs.dependencies_for(path)
		if _model_batch.cursor < dependencies.size():
			_model_batch.step(packs.stream_resources, dependencies, packs.visual_slice_us)
			return
		_model_cache[model] = load(path)
		_model_batch.clear()
	else:
		_place(_queued_flight,0.)
		_mount(_queued_flight, asset)
		_queued_flight = null
	packs.finish_stream_slice()

func _physics_process(delta: float) -> void:
	_clock += delta
	for flight in flights:
		if flight.craft != null:
			_place(flight, delta)

func _process(delta: float) -> void:
	_refresh -= delta
	var camera := get_viewport().get_camera_3d()
	if camera and _refresh<=0. and not sectors.is_empty():
		_city_window(camera.global_position)
	for flight in flights:
		for rotor in flight.rotors:
			var axis := Vector3.UP if rotor.name == &"Main_Rotor" else (
				Vector3.RIGHT if rotor.name == &"Tail_Rotor" else Vector3.FORWARD)
			rotor.rotate_object_local(axis, delta * 34.0)
		if _refresh > 0.0 or camera == null:
			continue
		if flight.craft == null:
			_place(flight, 0.0)
		var distance := flight.rig.position.distance_squared_to(camera.global_position)
		var reach := minf(490.0, flight.distance_limit) if _web and sectors.is_empty() else flight.distance_limit
		if flight.craft == null and distance < reach ** 2:
			if packs:
				if _queued_flight == null:
					_queued_flight = flight
			else:
				_mount(flight, load(FOLDER + flight.model + ".glb"))
		elif flight.craft != null and distance > (reach + 80.0) ** 2:
			flight.rig.collision_layer = 0
			flight.hull.queue_free()
			flight.hull = null
			flight.craft.queue_free()
			flight.craft = null
			flight.rotors.clear()
	_mount_queued()
	if _refresh <= 0:
		_refresh = .23 if _web else .36

# Activate only nearby circuits. Phase is a function of world time,
# so a flight remains continuous when a sector is revisited.
const STRIDE=9+SAMPLES
var route_data:PackedFloat32Array
var sectors={}
var active_routes={}
var sector=Vector2i.MAX

func build_city():
	name="Civilian air traffic"
	route_data=FileAccess.get_file_as_bytes("res://flight_map.bin").to_float32_array()
	for i in range(0,route_data.size(),STRIDE):
		var key=Vector2i(floori(route_data[i+1]/1024.),floori(route_data[i+2]/1024.))
		sectors.get_or_add(key,[]).append(i)

func _city_window(pos:Vector3):
	var key=Vector2i(floori(pos.x/1024.),floori(pos.z/1024.))
	if key==sector:return
	sector=key
	var wanted={}
	for x in range(key.x-2,key.x+3):
		for z in range(key.y-2,key.y+3):
			for i in sectors.get(Vector2i(x,z),[]):
				var profile:Array=ROUTES[int(route_data[i])]
				var center=Vector3(route_data[i+1],route_data[i+3],route_data[i+2])
				var nearest=Vector2(center.x,center.z).clamp(Vector2(key)*1024.,Vector2(key+Vector2i.ONE)*1024.)
				if nearest.distance_to(Vector2(center.x,center.z))>profile[6]+route_data[i+5]+100.:continue
				wanted[i]=true
				if active_routes.has(i):continue
				var f=Flight.new()
				f.model=profile[0]
				f.center=center
				f.axes=Vector2(route_data[i+4],route_data[i+5])
				f.angle=route_data[i+6]
				f.phase=route_data[i+7]
				f.speed=TAU*route_data[i+8]/profile[5]
				f.rise=2.8 if f.model=="airship-blimp" else 5.7
				f.bank=.025 if f.model=="airship-blimp" else .13
				f.distance_limit=profile[6]
				f.clearance=route_data.slice(i+9,i+STRIDE)
				f.rig=AnimatableBody3D.new()
				f.rig.sync_to_physics=false
				f.rig.collision_layer=0
				f.rig.collision_mask=0
				f.rig.name=f.model+"_"+str(i)
				f.rig.set_meta("semantic_id","flight/"+str(f.rig.name))
				f.rig.set_meta("semantic_kind","aircraft")
				f.rig.set_meta("rideable_vehicle",true)
				f.rig.set_meta("vehicle_label",HULLS[f.model][3])
				add_child(f.rig)
				flights.append(f)
				active_routes[i]=f
	for i in active_routes.keys():
		if wanted.has(i):continue
		var f:Flight=active_routes[i]
		if _queued_flight==f:
			_queued_flight=null
			_model_batch.clear()
		flights.erase(f)
		f.rig.collision_layer=0
		f.rig.queue_free()
		active_routes.erase(i)
