extends Node3D

const WebPacks = preload("res://web_packs.gd")
const ComicLook = preload("res://comic_look.gd")
const StreetLOD = preload("res://city_street_lod.gd")

const FLOW := "res://assets/city_rebuild/street-flow.json"
const AVATAR_FOLDER := "res://assets/city_avatars/"
const WALK_DISTANCE := 145.0
const WALK_CAP := 54
const WALK_LOAD_AHEAD := 6
const WALK_SPEED := 1.43
const CAR_DISTANCE := 110.0
const STREET_SAMPLE_STEP := 40.0
const NATIVE_TRAFFIC_PHASES := 4
const WEB_TRAFFIC_PHASES := 6
const WEB_DETAIL_CAR_DISTANCE := 36.0
const WEB_DETAIL_CAR_HEIGHT := 20.0
const WEB_DETAIL_CAR_CAP := 8
const WEB_DETAIL_WALK_DISTANCE := 32.0
const WEB_DETAIL_WALK_HEIGHT := 17.0
const WEB_DETAIL_WALK_CAP := 6
const WEB_WALK_POOL_CAP := 16
const WALK_TILE := 128.0
const LAYOUT_SLICE_US := 1400
const DISTANT_REACH := 280.0
const DISTANT_KEEP_REACH := 305.0
const DISTANT_CAR_CAP := 112
const DISTANT_WALK_CAP := 112
const DISTANT_SAMPLE := .1333333
const CAR_ASSETS := "res://assets/city_stream/fleet/"
const CITY_VEHICLE_LAYER := 1
const STOP_GAP := 2.25
const DRIVE_ACCELERATION := 1.65
const COMFORT_BRAKE := 2.85
const SIGNAL_LOOKAHEAD := 51.0
const TRAFFIC_SPACING := {
	"Original west": Vector2(16.5, 22.0),
	"Original southeast": Vector2(18.0, 25.0),
	"Marquee Junction": Vector2(14.4, 20.0),
	"Brownstone Rows": Vector2(23.0, 34.0),
	"Painted Rail": Vector2(19.0, 26.0),
	"Warehouse Point": Vector2(26.0, 36.0),
}
const FLEET_FOLDER := "res://assets/city_rebuild/fleet/"
const STRAIGHT_STREET_CARS := ["taxi", "charger", "model3", "impala", "suv", "cargovan", "uspsllv",
	"auditt", "lincoln", "mercedes", "mini", "mustang", "nypd", "police", "taxinv200", "uspsngdv", "van"]


class Lane:
	var pace := WALK_SPEED
	const LOOKUP_STEP := 8.0
	var lookup := PackedInt32Array()
	var points := PackedVector3Array()
	var meters := PackedFloat32Array()
	var turns := PackedByteArray()
	var length := 0.0
	var center := Vector3.ZERO
	var radius := 0.0
	var coarse_points := PackedVector2Array()

	func _init(records: Array) -> void:
		for record: Array in records:
			var point := Vector3(record[0], record[1], record[2])
			if not points.is_empty():
				length += point.distance_to(points[-1])
			points.append(point)
			meters.append(length)
			turns.append(record[3])
			center += point
		length += points[-1].distance_to(points[0])
		center /= points.size()
		for point in points:
			radius = maxf(radius, point.distance_to(center))
		lookup.resize(ceili(length / LOOKUP_STEP) + 1)
		var segment := 0
		for slot in lookup.size():
			var mark := slot * LOOKUP_STEP
			while segment + 1 < meters.size() and meters[segment + 1] <= mark:
				segment += 1
			lookup[slot] = segment
		var count := maxi(1, ceili(length / STREET_SAMPLE_STEP))
		for i in count:
			var at := sample(length * i / count)
			coarse_points.append(Vector2(at.x, at.z))

	func nearby(eye: Vector2, distance: float) -> bool:
		if eye.distance_squared_to(Vector2(center.x, center.z)) > (distance + radius) ** 2:
			return false
		var reach := (distance + STREET_SAMPLE_STEP * .5) ** 2
		for point in coarse_points:
			if eye.distance_squared_to(point) <= reach:
				return true
		return false

	func index_at(distance: float) -> int:
		return index_at_wrapped(fposmod(distance, length))

	func index_at_wrapped(at: float) -> int:
		var slot := mini(floori(at / LOOKUP_STEP), lookup.size() - 2)
		var low := lookup[slot]
		var high := lookup[slot + 1] + 1
		while high - low > 1:
			var middle := (low + high) / 2
			if meters[middle] <= at:
				low = middle
			else:
				high = middle
		return low

	func sample(distance: float) -> Vector3:
		var at := fposmod(distance, length)
		var index := index_at_wrapped(at)
		var ahead := (index + 1) % points.size()
		var until := length if ahead == 0 else meters[ahead]
		var phase := (at - meters[index]) / (until - meters[index])
		return points[index].lerp(points[ahead], phase)

	func facing(at: float, radius_m: float) -> float:
		var direction := sample(at + radius_m) - sample(at - radius_m)
		return atan2(-direction.x, -direction.z)

	func distant_pose(distance: float) -> Vector4:
		var at := fposmod(distance, length)
		var index := index_at_wrapped(at)
		var count := points.size()
		var ahead := (index + 1) % count
		var until := length if ahead == 0 else meters[ahead]
		var phase := (at - meters[index]) / maxf(until - meters[index], .0001)
		var position := points[index].lerp(points[ahead], phase)
		var enter := points[ahead] - points[posmod(index - 1, count)]
		var leave := points[(ahead + 1) % count] - points[index]
		var tangent := enter.lerp(leave, phase)
		return Vector4(position.x, position.y, position.z, atan2(-tangent.x, -tangent.z))

	func near_turn(at: float) -> bool:
		return turns[index_at(at + 7.5)] != 0 or turns[index_at(at)] != 0


class Car:
	var road: Road
	var rig: AnimatableBody3D
	var render_slot := -1
	var model: String
	var id: String
	var bounds: AABB
	var distance := 0.0
	var length := 0.0
	var cruise := 0.0
	var speed := 0.0
	var reaction := 1.0
	var braking := false
	var busy := false
	var in_sample := false
	var tint: Color


class FleetBatch:
	var node: MultiMeshInstance3D
	var members: Array[Car] = []

class TrafficSignal:
	var mark := 0.0
	var period := 0.0
	var phase := 0.0
	var lens: MeshInstance3D
	var position: Vector3
	var heading: float
	var junction := false
	var red := false

	func update(clock: float, stop: Material, go: Material) -> void:
		var mark_in_cycle := fposmod(clock + phase, period)
		var closed := mark_in_cycle >= period * .39 if junction else mark_in_cycle < period * .33
		if lens != null and closed != red:
			lens.material_override = stop if closed else go
		red = closed


class Road:
	var name := ""
	var lane: Lane
	var cars: Array[Car] = []
	var signals: Array[TrafficSignal] = []
	var advances := PackedFloat32Array()
	var near_camera := false
	var last_step := 0.0
	var next_visibility_check := 0.0


class Walk:
	var lane: Lane
	var indices := PackedInt32Array()
	var starts := PackedFloat32Array()
	var kinds := PackedInt32Array()


class Pedestrian:
	var model: Node3D
	var player: AnimationPlayer
	var meshes: Array[MeshInstance3D] = []
	var shadow_near := false
	var tracked := -1
	var kind := -1
	var yaw := 0.0
	var lane: Lane
	var offset := 0.0
	var animation_elapsed := 0.0


var fleet_roster: Array[String] = []
var _fleet_serial := 0
var _specialty_serial := 0
var roads: Array[Road] = []
var sidewalks: Array[Walk] = []
var actors: Array[Pedestrian] = []
var _avatar_paths: PackedStringArray = []
var _avatar_order: Array[int] = []
var _walker_queue: Array[Dictionary] = []
var _avatar_pending: Dictionary[int, String] = {}
var _avatar_ready: Dictionary[int, PackedScene] = {}
var _avatar_recency: Array[int] = []
var _next_lights_at := 0.0
var _traffic_time := 0.0
var _vehicle_catalog: Dictionary = {}
var _dressed: Array[Car] = []
var _coarse_contacts: Array[Car] = []
var _contact_refresh := 0.0
var _traffic_phase := 0
var _vehicle_batches: Dictionary[String, FleetBatch] = {}
var _front_brush: MultiMeshInstance3D
var _rear_brush: MultiMeshInstance3D
var _brake_brush: MultiMeshInstance3D
var _car_imports: Dictionary[String, String] = {}
var _night := false
var _pedestrian_refresh := 0.0
var _walking_count := 0
var _head := StandardMaterial3D.new()
var _rear := StandardMaterial3D.new()
var _brake := StandardMaterial3D.new()
var _green := StandardMaterial3D.new()
var _signal_body := StandardMaterial3D.new()
var _web_signal_posts: MultiMeshInstance3D
var _web_signal_lights: MultiMeshInstance3D
var _web_signals: Array[TrafficSignal] = []
var _next_web_signal := .17
var _rng := RandomNumberGenerator.new()
var _web := OS.has_feature("full_city_web")
var _phone := false
var packs: WebPacks
var _vehicle_loading := false
var _fleet_preload := WebPacks.PreloadBatch.new()
var _preparing_model := ""
var _fleet_selected_at := 0
var _last_selection_frame := -1
var _crowd_loading := false
var _browser_rosters: Array[Array] = []
var _walk_tiles: Dictionary[Vector2i, Array] = {}
var _detail_eye := Vector3.ZERO
var _detail_speed := 0.0
var visual_pressure := 0.0
var spread_visual_updates := false
var _visual_sample_frame := -1
var _next_new_fleet_at := 0.0
var _next_car_mount_at := 0.0
var _next_walker_at := 0.0
var _distant_cars: StreetLOD
var _distant_people: StreetLOD
var _coarse_cars: Array[Car] = []
var _fleet_cursor := 0
var _native_fleet_loads: Dictionary[String, String] = {}
var _coarse_people: Array[Dictionary] = []
var _detailed_walkers: Dictionary[int, bool] = {}
var _coarse_walker_ids: Dictionary[int, bool] = {}
var _distant_car_refresh := 0.0
var _distant_car_sample := 0.0
var _distant_walk_sample := 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for path in _native_fleet_loads.values():
			ResourceLoader.load_threaded_get(path)
		# Each car refers to its road while the simulation is running.
		for road in roads:
			road.cars.clear()


func _prepare_rendering() -> void:
	_phone = packs != null and packs.phone
	if _front_brush != null:
		return
	name = "City street life"
	_distant_cars = StreetLOD.new(false, DISTANT_CAR_CAP)
	add_child(_distant_cars)
	_distant_people = StreetLOD.new(true, DISTANT_WALK_CAP)
	add_child(_distant_people)
	if _web:
		# Spread the two pose batches over different physics ticks.
		_distant_walk_sample = DISTANT_SAMPLE * .5
		_pedestrian_refresh = .21
	_rng.seed = 44382
	_head.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_head.albedo_color = Color("#fff2cd")
	_rear.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rear.albedo_color = Color("#a82c43")
	_brake.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_brake.albedo_color = Color("#ff3857")
	_green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_green.albedo_color = Color("#55ec9c")
	_signal_body.albedo_color = Color("#33363c")
	if _web:
		_build_web_signal_batches()
	var lens := BoxMesh.new()
	lens.size = Vector3(.24,.075,.035)
	_front_brush = _new_batch("Headlights", lens, _head)
	_rear_brush = _new_batch("Tail lights", lens, _rear)
	_brake_brush = _new_batch("Brake lights", lens, _brake)

func warm_web_rendering(eye: Transform3D) -> void:
	_prepare_rendering()
	set_process(false)
	set_physics_process(false)
	var sample := Transform3D(Basis.IDENTITY, eye * Vector3(0, -.3, -3.0))
	_distant_cars.start_sample(0.0, eye.origin)
	_distant_cars.add_pose(sample, Color.WHITE, 0.0)
	_distant_cars.finish_sample()
	var brushes := [_front_brush, _web_signal_posts, _web_signal_lights]
	for brush: MultiMeshInstance3D in brushes:
		var mesh := brush.multimesh
		if mesh.instance_count == 0:
			mesh.instance_count = 32
		mesh.set_instance_transform(0, sample)
		if mesh.use_colors:
			mesh.set_instance_color(0, Color.WHITE)
		mesh.visible_instance_count = 1
	await RenderingServer.frame_post_draw
	_distant_cars.multimesh.visible_instance_count = 0
	for brush: MultiMeshInstance3D in brushes:
		brush.multimesh.visible_instance_count = 0
	set_process(true)
	set_physics_process(true)

func build() -> void:
	_prepare_rendering()
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string(FLEET_FOLDER + "fleet.json"))
	var bounds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FLEET_FOLDER + "bounds.json"))
	for entry: Dictionary in catalog:
		fleet_roster.append(entry.id)
		_vehicle_catalog[entry.id] = bounds[entry.id]
		_car_imports[entry.id] = FLEET_FOLDER + str(entry.file)
	var layout: Dictionary
	if packs:
		while not await packs.fetch("street-flow"):
			await get_tree().create_timer(2.0).timeout
		await _build_streamed_routes(packs.groups.street_layout.roads, _build_road)
	else:
		layout = JSON.parse_string(FileAccess.get_file_as_string(FLOW))
		for row: Dictionary in layout.vehicle_lanes + layout.get("additional_vehicle_lanes", []):
			_build_road(row)
	var avatars: Array = JSON.parse_string(FileAccess.get_file_as_string(AVATAR_FOLDER + "avatars.json"))
	var roster_count := ceili(float(avatars.size()) / 8.0)
	if packs:
		_browser_rosters.resize(roster_count)
		for group in roster_count:
			_browser_rosters[group] = []
	for entry: Dictionary in avatars:
		var kind := _avatar_paths.size()
		_avatar_order.append(_avatar_paths.size())
		var scene: String = packs.groups.crowd_scenes.get(entry.id, "") if packs else ""
		_avatar_paths.append(AVATAR_FOLDER + entry.id + ".glb" if scene.is_empty() else "res://" + scene)
		if packs:
			_browser_rosters[kind % roster_count].append(kind)
	for i in range(_avatar_order.size()-1,0,-1):
		var slot := _rng.randi_range(0,i)
		var swap := _avatar_order[slot]
		_avatar_order[slot] = _avatar_order[i]
		_avatar_order[i] = swap
	if packs:
		await _build_streamed_routes(packs.groups.street_layout.footpaths, _build_walk)
	else:
		for row: Dictionary in layout.sidewalk_loops + layout.get("additional_sidewalk_loops", []):
			_build_walk(row)

func _build_streamed_routes(files: Array, add_route: Callable) -> void:
	var deadline := Time.get_ticks_usec() + LAYOUT_SLICE_US
	for file: String in files:
		if Time.get_ticks_usec() >= deadline:
			await get_tree().process_frame
			deadline = Time.get_ticks_usec() + LAYOUT_SLICE_US
		var layer: Array = JSON.parse_string(FileAccess.get_file_as_string("res://" + file))
		for row: Dictionary in layer:
			if Time.get_ticks_usec() >= deadline:
				await get_tree().process_frame
				deadline = Time.get_ticks_usec() + LAYOUT_SLICE_US
			add_route.call(row)

func _build_walk(row: Dictionary) -> void:
	var walk := Walk.new()
	walk.lane = Lane.new(row.points)
	var park: bool = row.get("kind", "") in ["park", "promenade"]
	var count := int(row.count)
	if not park:
		count *= 3
		count += int(count * .42 * (_rng.randf() if walk.lane.length > 60.0 else .22))
		count = mini(count, maxi(1, int(walk.lane.length / 5.5)))
	walk.lane.pace = WALK_SPEED * _rng.randf_range(.79 if park else .90, 1.09)
	var phase := _rng.randf() * walk.lane.length
	var roster: Array = []
	var offset := 0
	if not _browser_rosters.is_empty():
		var district := Vector2i(floori(walk.lane.center.x / 340.0), floori(walk.lane.center.z / 340.0))
		var key := hash(district)
		roster = _browser_rosters[posmod(key, _browser_rosters.size())]
		offset = posmod(key, roster.size())
	for i in count:
		walk.indices.append(_walking_count)
		walk.starts.append(phase + walk.lane.length * (i + _rng.randf_range(-.27,.27)) / count)
		var kind := _avatar_order[_walking_count % _avatar_order.size()]
		if not roster.is_empty():
			kind = roster[(offset + _walking_count % mini(4, roster.size())) % roster.size()]
		walk.kinds.append(kind)
		_walking_count += 1
	sidewalks.append(walk)
	var covered := {}
	for point in walk.lane.coarse_points:
		var key := _walk_key(point)
		if covered.has(key):
			continue
		covered[key] = true
		if not _walk_tiles.has(key):
			_walk_tiles[key] = []
		_walk_tiles[key].append(walk)

static func _walk_key(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / WALK_TILE), floori(point.y / WALK_TILE))

func _walks_near(eye: Vector2) -> Array[Walk]:
	var reach := (135. if _phone else DISTANT_KEEP_REACH) if _web else WALK_DISTANCE
	var area := Vector2.ONE * (reach + STREET_SAMPLE_STEP * .5)
	var low := _walk_key(eye - area)
	var high := _walk_key(eye + area)
	var found := {}
	var result: Array[Walk] = []
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			for walk: Walk in _walk_tiles.get(Vector2i(x, z), []):
				if not found.has(walk):
					found[walk] = true
					result.append(walk)
	return result

func _build_road(row: Dictionary) -> void:
	var road := Road.new()
	road.name = row.name
	road.lane = Lane.new(row.points)
	var spacing: float = row.get("spacing", _road_spacing(road.name, row.direction))
	var count := maxi(2, roundi(road.lane.length / spacing))
	var specialty := fleet_roster.filter(func(model: String) -> bool: return model not in STRAIGHT_STREET_CARS)
	for index in count:
		var model: String = STRAIGHT_STREET_CARS[_fleet_serial % STRAIGHT_STREET_CARS.size()]
		if row.bus and index % 13 == 4:
			model = specialty[_specialty_serial % specialty.size()]
			_specialty_serial += 1
		_fleet_serial += 1
		var data: Array = _vehicle_catalog[model]
		var car := Car.new()
		car.road = road
		car.bounds = AABB(Vector3(data[0], data[1], data[2]), Vector3(data[3], data[4], data[5]))
		car.model = model
		car.id = "traffic/%05d" % _fleet_serial
		car.tint = StreetLOD.CAR_PAINT[posmod(hash(car.id), StreetLOD.CAR_PAINT.size())]
		car.length = car.bounds.size.z
		car.cruise = _rng.randf_range(7.6,11.6) if car.length < 8.0 else _rng.randf_range(6.6,8.6)
		car.speed = car.cruise * _rng.randf_range(.62,.89)
		car.reaction = _rng.randf_range(1.05,1.46)
		road.cars.append(car)
	_seed_platoons(road)
	if row.get("signals", true):
		_add_signals(road, row.direction, spacing)
	_build_junctions(road, row.get("junctions", []))
	road.advances.resize(road.cars.size())
	roads.append(road)


func _new_batch(label: String, mesh: Mesh, paint: Material = null) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = label
	if _web:
		# A freed slot can be reassigned to a completely different car in the same tick.
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.lod_bias = .65
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	add_child(node)
	return node

# Prepare nearby meshes while their animated traffic proxies are visible.
# Keep the queue short so city streaming can still use the worker pool.
func _warm_fleet() -> void:
	for model: String in _native_fleet_loads.keys():
		var path := _native_fleet_loads[model]
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var mesh := ResourceLoader.load_threaded_get(path) as Mesh
		_native_fleet_loads.erase(model)
		if mesh and not _vehicle_batches.has(model):
			_fleet_batch(model, mesh)
		break
	if _native_fleet_loads.size() >= 2:
		return
	while _fleet_cursor < _coarse_cars.size():
		var car := _coarse_cars[_fleet_cursor]
		_fleet_cursor += 1
		if _vehicle_batches.has(car.model) or _native_fleet_loads.has(car.model):
			continue
		var path := CAR_ASSETS + car.model + ".res"
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path) == OK:
			_native_fleet_loads[car.model] = path
			break

func _fleet_batch(model: String, loaded: Mesh = null) -> FleetBatch:
	if _vehicle_batches.has(model):
		return _vehicle_batches[model]
	var path := CAR_ASSETS + model + ".res"
	var mesh: Mesh
	if loaded:
		mesh = loaded
	elif ResourceLoader.exists(path):
		mesh = load(path)
	else:
		var scene: PackedScene = load(_car_imports[model])
		var store := scene.instantiate()
		var source := store.find_child("Fleet_" + model, true, false) as MeshInstance3D
		mesh = source.mesh
		store.free()
	if _web:
		ComicLook.use_web_mesh(mesh)
	var batch := FleetBatch.new()
	batch.node = _new_batch("Fleet_" + model, mesh)
	_vehicle_batches[model] = batch
	return batch

func _dress_car(car: Car) -> void:
	var batch := _fleet_batch(car.model)
	car.render_slot = batch.members.size()
	batch.members.append(car)
	var mesh := batch.node.multimesh
	if mesh.instance_count < batch.members.size():
		mesh.instance_count = maxi(4, mesh.instance_count * 2)
		for member in batch.members:
			if member.rig != null:
				mesh.set_instance_transform(member.render_slot, member.rig.transform)
	mesh.visible_instance_count = batch.members.size()
	if car.rig == null:
		_build_car_contact(car)
	_coarse_contacts.erase(car)
	_dressed.append(car)
	_distant_car_sample = 0.0

func _build_car_contact(car: Car) -> void:
	var body := AnimatableBody3D.new()
	body.name = "Moving_" + car.model
	body.set_meta("semantic_id", car.id)
	body.set_meta("model", car.model)
	body.set_meta("semantic_kind", "vehicle")
	body.set_meta("rideable_vehicle", true)
	body.set_meta("vehicle_label", "Vehicle" if car.length > 7.5 else "Car")
	body.sync_to_physics = false
	body.collision_layer = CITY_VEHICLE_LAYER
	body.collision_mask = 0
	add_child(body)
	car.rig = body
	var center := car.bounds.get_center()
	var dimensions := car.bounds.size
	if car.length > 7.5:
		_car_contact_box(body, center, dimensions * Vector3(.9, 1.0, .94))
	else:
		# Separate the hood and cabin so the player lands at the visible height.
		var base_height := dimensions.y * .55
		_car_contact_box(body, Vector3(center.x, base_height * .5, center.z),
			Vector3(dimensions.x * .95, base_height, dimensions.z * .97))
		var cab_height := dimensions.y * .44
		_car_contact_box(body, Vector3(center.x, base_height + cab_height * .5, center.z + dimensions.z * .025),
			Vector3(dimensions.x * .72, cab_height, dimensions.z * .44))

func _car_contact_box(body: AnimatableBody3D, at: Vector3, extent: Vector3) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = extent
	collision.shape = shape
	collision.position = at
	body.add_child(collision)


func _shed_car(car: Car) -> void:
	if car.rig != null:
		car.rig.queue_free()
	car.rig = null
	car.busy = false
	var batch := _vehicle_batches[car.model]
	var last := batch.members.pop_back() as Car
	if last != car:
		last.render_slot = car.render_slot
		batch.members[car.render_slot] = last
		batch.node.multimesh.set_instance_transform(last.render_slot, last.rig.transform)
	batch.node.multimesh.visible_instance_count = batch.members.size()
	_dressed.erase(car)
	_distant_car_sample = 0.0

func _replace_lights(node: MultiMeshInstance3D, rows: Array[Transform3D]) -> void:
	var mesh := node.multimesh
	if mesh.instance_count < rows.size():
		mesh.instance_count = maxi(rows.size(), maxi(32, mesh.instance_count * 2))
	mesh.visible_instance_count = rows.size()
	for i in rows.size():
		mesh.set_instance_transform(i, rows[i])

func _paint_vehicle_lights() -> void:
	var fronts: Array[Transform3D] = []
	var rears: Array[Transform3D] = []
	var brakes: Array[Transform3D] = []
	for car in _dressed:
		var body := car.rig.transform
		var bounds := car.bounds
		var x := bounds.size.x * .33
		var tail := bounds.end.z + .004
		var nose := bounds.position.z - .004
		for side in [-1.0, 1.0]:
			if _night:
				fronts.append(body.translated_local(Vector3(side*x, .55, nose)))
			if car.braking:
				brakes.append(body.translated_local(Vector3(side*x, .64, tail)))
			elif _night:
				rears.append(body.translated_local(Vector3(side*x, .64, tail)))
	_replace_lights(_front_brush, fronts)
	_replace_lights(_rear_brush, rears)
	_replace_lights(_brake_brush, brakes)

func _road_spacing(route_name: String, direction: int) -> float:
	for district: String in TRAFFIC_SPACING:
		if route_name.begins_with(district):
			var interval: Vector2 = TRAFFIC_SPACING[district]
			return interval[direction] * _rng.randf_range(.90,1.12)
	return 36.0


func _seed_platoons(road: Road) -> void:
	var weights := PackedFloat32Array()
	var total_weight := 0.0
	var occupied := 0.0
	var remaining := _rng.randi_range(3,6)
	for car in road.cars:
		remaining -= 1
		var weight := _rng.randf_range(.35,.88)
		if remaining <= 0:
			weight = _rng.randf_range(1.85,3.75)
			remaining = _rng.randi_range(3,8)
		weights.append(weight)
		total_weight += weight
		occupied += car.length + STOP_GAP
	var available := road.lane.length - occupied
	var mark := _rng.randf_range(0.0,road.lane.length)
	for i in road.cars.size():
		var car := road.cars[i]
		var lead := road.cars[(i + 1) % road.cars.size()]
		car.distance = fposmod(mark,road.lane.length)
		mark += (car.length+lead.length)*.5 + STOP_GAP + weights[i]*available/total_weight


func _add_signals(road: Road, direction: int, spacing: float) -> void:
	var corner := 0
	var lane := road.lane
	for i in lane.points.size():
		if lane.turns[i] == 0 or lane.turns[posmod(i-1,lane.points.size())] != 0:
			continue
		corner += 1
		if corner % 2 != 1 and spacing >= 24.0:
			continue
		var signal_light := TrafficSignal.new()
		signal_light.mark = fposmod(lane.meters[i] - 2.5,lane.length)
		signal_light.period = 49.0 + corner * 3.0
		signal_light.phase = float(corner)*14.0 + direction*4.8 + lane.center.x*.12 + lane.center.z*.08
		var at := lane.sample(signal_light.mark)
		var heading := lane.facing(signal_light.mark,1.0)
		var shoulder := Basis(Vector3.UP,heading) * Vector3(4.45,0.0,-.45)
		signal_light.position = at + shoulder
		signal_light.heading = heading
		if _web:
			_web_signals.append(signal_light)
		else:
			signal_light.lens = _place_signal(signal_light.position, heading)
		road.signals.append(signal_light)


func _build_junctions(road: Road, rows: Array) -> void:
	for row: Array in rows:
		var mark := road.lane.meters[int(row[0])]
		var signal_light := TrafficSignal.new()
		signal_light.mark = fposmod(mark - 6.0, road.lane.length)
		signal_light.period = 46.0
		signal_light.phase = fposmod(row[1] * .082 + row[2] * .157, 46.0) + 23.0 * int(row[3])
		signal_light.junction = true
		signal_light.heading = road.lane.facing(mark, 1.2)
		signal_light.position = road.lane.sample(signal_light.mark) + (
			Basis(Vector3.UP, signal_light.heading) * Vector3(4.20, 0.0, -.35))
		if _web:
			_web_signals.append(signal_light)
		road.signals.append(signal_light)
	road.signals.sort_custom(func(a: TrafficSignal, b: TrafficSignal): return a.mark < b.mark)

func _build_web_signal_batches() -> void:
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = Vector3(.11, 3.75, .11)
	body.append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3.UP * 1.88))
	box.size = Vector3(.46, .55, .29)
	body.append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3.UP * 3.88))
	_web_signal_posts = _new_batch("Traffic signal posts", body.commit(), _signal_body)
	var colors := StandardMaterial3D.new()
	colors.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	colors.vertex_color_use_as_albedo = true
	var lens := BoxMesh.new()
	lens.size = Vector3(.25, .22, .32)
	_web_signal_lights = _new_batch("Traffic signal lenses", lens, colors)
	_web_signal_lights.multimesh.use_colors = true
	for batch in [_web_signal_posts, _web_signal_lights]:
		batch.multimesh.instance_count = 48
		batch.multimesh.visible_instance_count = 0

func _refresh_web_signals(eye: Vector3) -> void:
	var index := 0
	for light in _web_signals:
		if eye.distance_squared_to(light.position) > 180.0 ** 2:
			continue
		light.update(_traffic_time, _brake, _green)
		var transform := Transform3D(Basis(Vector3.UP, light.heading), light.position)
		_web_signal_posts.multimesh.set_instance_transform(index, transform)
		_web_signal_lights.multimesh.set_instance_transform(index,
			transform.translated_local(Vector3(0.0, 3.88, .017)))
		_web_signal_lights.multimesh.set_instance_color(index, _brake.albedo_color if light.red else _green.albedo_color)
		index += 1
		if index == _web_signal_posts.multimesh.instance_count:
			break
	_web_signal_posts.multimesh.visible_instance_count = index
	_web_signal_lights.multimesh.visible_instance_count = index

func _place_signal(at: Vector3, heading: float) -> MeshInstance3D:
	var fixture := Node3D.new()
	fixture.name = "Traffic signal"
	fixture.position = at
	fixture.rotation.y = heading
	add_child(fixture)
	var post := _signal_box(fixture,Vector3(.11,3.75,.11),Vector3(0,1.88,0),_signal_body)
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_signal_box(fixture,Vector3(.46,.55,.29),Vector3(0,3.88,0),_signal_body)
	return _signal_box(fixture,Vector3(.25,.22,.32),Vector3(0,3.88,.017),_green)


func _signal_box(parent: Node3D, extent: Vector3, offset: Vector3, material: Material) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = extent
	visual.mesh = cube
	visual.position = offset
	visual.material_override = material
	visual.visibility_range_end = 190.0
	parent.add_child(visual)
	return visual


func _park_pose(lane: Lane, car: Car, ahead := 0.0) -> void:
	var mark := car.distance + ahead
	car.rig.position = lane.sample(mark) + Vector3.UP * .028
	car.rig.rotation.y = lane.facing(mark, minf(car.length * .35, 2.7))
	_vehicle_batches[car.model].node.multimesh.set_instance_transform(car.render_slot, car.rig.transform)


func _step_road(road: Road, delta: float, eye: Vector3, refresh: bool) -> void:
	var car_distance := WEB_DETAIL_CAR_DISTANCE if _web else CAR_DISTANCE
	for signal_light in road.signals:
		signal_light.update(_traffic_time,_brake,_green)
		if not _web and refresh and signal_light.junction:
			var distance := signal_light.position.distance_squared_to(eye)
			if signal_light.lens == null and distance < 155.0 ** 2:
				signal_light.lens = _place_signal(signal_light.position, signal_light.heading)
				signal_light.lens.material_override = _brake if signal_light.red else _green
			elif signal_light.lens != null and distance > 190.0 ** 2:
				signal_light.lens.get_parent().queue_free()
				signal_light.lens = null
	for index in road.cars.size():
		var car := road.cars[index]
		var lead := road.cars[(index + 1) % road.cars.size()]
		var gap := fposmod(lead.distance - car.distance, road.lane.length)
		var clearance := maxf(0.0, gap - (car.length + lead.length) * .5 - STOP_GAP)
		var approach := car.cruise * (.55 if road.lane.near_turn(car.distance) else 1.0)
		var follow := maxf(0.0, lead.speed + (clearance - car.speed * car.reaction) * .70)
		var target := minf(approach,follow)
		var room := _room_to_signal(road,car)
		if room < SIGNAL_LOOKAHEAD:
			target = minf(target,sqrt(2.0 * COMFORT_BRAKE * room))
		var speed := move_toward(car.speed,target,delta * (DRIVE_ACCELERATION if target>car.speed else COMFORT_BRAKE))
		road.advances[index] = minf(minf(speed * delta,clearance),room)
	for index in road.cars.size():
		var car := road.cars[index]
		var speed := road.advances[index]/delta
		car.braking = car.speed-speed > delta*.54 or speed < .7
		car.speed = speed
		car.distance = fposmod(car.distance + road.advances[index], road.lane.length)
		if refresh and (not _web or car.busy):
			var at := road.lane.sample(car.distance)
			var distance := Vector2(at.x-eye.x, at.z-eye.z).length_squared()
			var street_view := absf(at.y - eye.y) <= (WEB_DETAIL_CAR_HEIGHT + 8.0 if _web else 75.0)
			var active := street_view and distance < (car_distance + (20.0 if car.busy else 0.0)) ** 2
			if active and not car.busy:
				_dress_car(car)
				_park_pose(road.lane, car)
				car.rig.reset_physics_interpolation()
			elif not active and car.busy:
				_shed_car(car)
			car.busy = active
			if active:
				car.rig.collision_layer = CITY_VEHICLE_LAYER if distance < 58.0 * 58.0 else 0


func _room_to_signal(road: Road, car: Car) -> float:
	var count := road.signals.size()
	if count == 0:
		return SIGNAL_LOOKAHEAD
	var limit := fposmod(car.distance + car.length * .48, road.lane.length)
	var low := 0
	var high := count
	while low < high:
		var mid := (low + high) / 2
		if road.signals[mid].mark < limit:
			low = mid + 1
		else:
			high = mid
	for offset in count:
		var signal_light := road.signals[(low + offset) % count]
		var ahead := fposmod(signal_light.mark - car.distance, road.lane.length)
		if ahead >= SIGNAL_LOOKAHEAD:
			break
		if signal_light.red and ahead + .0001 >= car.length * .48:
			return maxf(0.0, ahead - car.length * .5 - .26)
	return SIGNAL_LOOKAHEAD


func set_night(active: bool) -> void:
	_night = active


# Sort one packed integer per candidate in native code. Use 1/1024 m²
# precision for the weighted distance. Low bits break ties in traversal order.
static func _sample_key(distance_squared: float, index: int) -> int:
	return (roundi(distance_squared * 1024.) << 32) | index

func _refresh_walkers(eye: Vector3) -> void:
	var walk_distance := (135. if _phone else DISTANT_KEEP_REACH) if _web else WALK_DISTANCE
	var candidates: Array[Dictionary] = []
	var distant: Array[Dictionary] = []
	var order := PackedInt64Array()
	var flat_eye := Vector2(eye.x, eye.z)
	var local_sidewalks := _walks_near(flat_eye)
	for sidewalk in local_sidewalks:
		var lane := sidewalk.lane
		if not lane.nearby(flat_eye, walk_distance) or absf(eye.y - lane.center.y) >= walk_distance:
			continue
		var near_lane := not _web or lane.nearby(flat_eye, WEB_DETAIL_WALK_DISTANCE + 13.0)
		# Retain an even sample of each walking route at a distance, including park paths.
		var spacing := maxi(1, ceili(sidewalk.indices.size() / 2.0))
		for index in sidewalk.indices.size():
			var id := sidewalk.indices[index]
			var detailed := _detailed_walkers.has(id)
			var retained := _coarse_walker_ids.has(id) or detailed
			if not near_lane and not retained and index % spacing != 0:
				continue
			var offset := sidewalk.starts[index]
			var position := lane.sample(offset + _traffic_time * lane.pace)
			var distance := position.distance_squared_to(eye)
			var reach := walk_distance if retained or not _web else DISTANT_REACH
			if distance > reach * reach:
				continue
			var row := {"id": id, "kind": sidewalk.kinds[index], "lane": lane, "distance": distance, "offset": offset}
			order.append(_sample_key(distance * (.72 if retained else 1.0), distant.size()))
			distant.append(row)
			var detail_radius := (WEB_DETAIL_WALK_DISTANCE if _web else walk_distance) + (13.0 if detailed else 0.0)
			var detail_height := (WEB_DETAIL_WALK_HEIGHT if _web else 42.) + (7.0 if detailed else 0.0)
			if (distance <= detail_radius * detail_radius
					and absf(position.y - eye.y) <= detail_height):
				candidates.append(row)
	order.sort()
	_coarse_people.clear()
	_coarse_walker_ids.clear()
	# Leave enough candidates to cover slots handed over to detailed characters.
	for i in mini(order.size(), 44 if _phone else DISTANT_WALK_CAP + 14):
		var row := distant[order[i] & 0xffffffff]
		_coarse_people.append(row)
		_coarse_walker_ids[row.id] = true
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var rank_a: float = a.distance * (.74 if _detailed_walkers.has(a.id) else 1.0)
		var rank_b: float = b.distance * (.74 if _detailed_walkers.has(b.id) else 1.0)
		return rank_a < rank_b)
	var nearest: Dictionary[int, Dictionary] = {}
	for index in mini(candidates.size(), (2 if _phone else WEB_DETAIL_WALK_CAP) if _web else WALK_CAP):
		var actor := candidates[index]
		nearest[actor.id] = actor
	for actor in actors:
		if actor.tracked == -1:
			continue
		if not nearest.erase(actor.tracked):
			_detailed_walkers.erase(actor.tracked)
			_distant_walk_sample = 0.0
			actor.tracked = -1
			actor.model.hide()
			actor.player.pause()
	_walker_queue.clear()
	for row: Dictionary in nearest.values():
		_walker_queue.append(row)

func _process(_delta: float) -> void:
	if not _web and not _coarse_cars.is_empty():
		_warm_fleet()
	if _distant_cars != null:
		var clock := _traffic_time + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
		_distant_cars.tick(clock)
		_distant_people.tick(clock)
	# At 30 FPS the second physics tick can still refresh a whole
	# traffic buffer. Decide on texture work after both ticks, once
	# the cost of all visibility and contact updates is known.
	if not _preparing_model.is_empty():
		var frame := Engine.get_process_frames()
		var busy := _visual_sample_frame == frame or _last_selection_frame == frame
		if not busy or frame - _fleet_selected_at >= 5:
			_step_fleet_preload()
	if _web and (_traffic_time < _next_walker_at or (_detail_speed > 16.0 and packs)):
		return
	for kind: int in _avatar_pending.keys():
		var path := _avatar_pending[kind]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_remember_avatar(kind, ResourceLoader.load_threaded_get(path))
		_avatar_pending.erase(kind)
	for index in mini(WALK_LOAD_AHEAD, _walker_queue.size()):
		var row := _walker_queue[index]
		var kind: int = row.kind
		if _assign_walker(row):
			_walker_queue.remove_at(index)
			if _web:
				_next_walker_at = _traffic_time + .22
			break
		if packs:
			if not _crowd_loading and not ResourceLoader.exists(_avatar_paths[kind]):
				_install_crowd(kind)
			continue
		if _avatar_pending.size() < WALK_LOAD_AHEAD and not _avatar_pending.has(kind):
			var path := _avatar_paths[kind]
			if ResourceLoader.load_threaded_request(path) == OK:
				_avatar_pending[kind] = path

func _install_crowd(kind: int) -> void:
	_crowd_loading = true
	var group: String = packs.groups.avatars.get(_avatar_paths[kind].get_file().get_basename(), "")
	if not await packs.fetch(group):
		await get_tree().create_timer(2.1).timeout
	_crowd_loading = false

func _remember_avatar(kind: int, source: PackedScene) -> void:
	if source == null:
		return
	_avatar_ready[kind] = source
	_avatar_recency.erase(kind)
	_avatar_recency.append(kind)
	if _avatar_recency.size() > WALK_CAP:
		_avatar_ready.erase(_avatar_recency.pop_front())

func _assign_walker(row: Dictionary) -> bool:
	var actor: Pedestrian
	for available in actors:
		if available.tracked == -1 and available.kind == row.kind:
			actor = available
			break
	if actor == null and (not _web or actors.size() >= WEB_WALK_POOL_CAP):
		for available in actors:
			if available.tracked == -1:
				actor = available
				break
	var kind: int = row.kind
	var source: PackedScene
	if actor == null or actor.kind != kind:
		source = _avatar_ready.get(kind)
		if source == null and (OS.has_feature("web") or DisplayServer.get_name() == "headless"):
			if ResourceLoader.exists(_avatar_paths[kind]):
				if packs and not packs.reserve_asset_mount():
					return false
				source = load(_avatar_paths[kind])
				_remember_avatar(kind, source)
				if packs and source != null:
					# Decode the scene and instantiate its first rig on separate frames.
					return false
		if source == null:
			return false
		if packs and not packs.reserve_asset_mount():
			return false
	if actor == null:
		actor = Pedestrian.new()
		actors.append(actor)
	if actor.kind != kind:
		if actor.model != null:
			actor.model.queue_free()
		actor.model = source.instantiate()
		if _web:
			actor.model.hide()
		add_child(actor.model)
		actor.kind = row.kind
		actor.player = actor.model.find_child("AnimationPlayer", true, false)
		actor.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		actor.meshes.clear()
		for body_mesh: MeshInstance3D in actor.model.find_children("*", "MeshInstance3D", true, false):
			if _web:
				body_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if body_mesh.mesh and _avatar_paths[kind].ends_with(".glb"):
					ComicLook.use_web_mesh(body_mesh.mesh)
			body_mesh.lod_bias = .62
			body_mesh.visibility_range_end = WALK_DISTANCE + 25.0
			actor.meshes.append(body_mesh)
		actor.shadow_near = true
	actor.tracked = row.id
	_detailed_walkers[actor.tracked] = true
	_distant_walk_sample = 0.0
	actor.model.set_meta("semantic_id", "pedestrian/%05d" % actor.tracked)
	actor.model.set_meta("model", _avatar_paths[row.kind].get_file().get_basename())
	var clip: StringName = &"Walk_Formal" if row.id % 5 == 0 else &"Walk"
	var motion := actor.player.get_animation(clip)
	motion.loop_mode = Animation.LOOP_LINEAR
	actor.player.play(clip, .0, row.lane.pace / WALK_SPEED)
	actor.player.seek(fposmod(_traffic_time + row.offset, motion.length), true)
	actor.lane = row.lane
	actor.offset = row.offset
	actor.animation_elapsed = float(actor.tracked % 4) * .016
	actor.yaw = actor.lane.facing(row.offset + _traffic_time * actor.lane.pace,.65)
	_pose_walker(actor,1.0)
	actor.model.reset_physics_interpolation()
	if not _web:
		actor.model.show()
	return true


func _pose_walker(actor: Pedestrian, delta: float) -> void:
	var at := actor.offset + _traffic_time * actor.lane.pace
	var pose := actor.lane.distant_pose(at)
	actor.yaw = lerp_angle(actor.yaw, pose.w, minf(delta * 9.0, 1.0))
	actor.model.position = Vector3(pose.x, pose.y + .018, pose.z)
	actor.model.rotation.y = actor.yaw + PI


func _step_traffic(eye: Vector3) -> void:
	var flat_eye := Vector2(eye.x, eye.z)
	# Stagger road decisions. Collision bodies still advance every physics tick.
	var phases := WEB_TRAFFIC_PHASES if _web else NATIVE_TRAFFIC_PHASES
	for index in range(_traffic_phase, roads.size(), phases):
		var road := roads[index]
		var altitude := absf(eye.y - road.lane.center.y)
		var height := (73.0 if road.near_camera else 61.0) if _web else 195.0
		var close := altitude < height and road.lane.nearby(flat_eye, 156.0 if _web else 210.0)
		if not close and not road.near_camera:
			continue
		var delta := _traffic_time - road.last_step
		if not road.near_camera:
			for car in road.cars:
				car.distance = fposmod(car.distance + maxf(delta - .1, 0.0) * 7.2, road.lane.length)
			delta = minf(delta, .1)
		var refresh := not close or not road.near_camera or _traffic_time >= road.next_visibility_check
		if refresh:
			road.next_visibility_check = _traffic_time + .18
		var step := maxf(delta, .001)
		_step_road(road, step, eye, refresh)
		road.near_camera = close
		road.last_step = _traffic_time
	_traffic_phase = (_traffic_phase + 1) % phases
	for car in _dressed:
		_park_pose(car.road.lane, car, car.speed * (_traffic_time - car.road.last_step))


func _road_travel(car: Car) -> float:
	var rate := car.speed if car.road.near_camera else 7.2
	return car.distance + (_traffic_time - car.road.last_step) * rate

func _collect_distant_cars(eye: Vector3) -> void:
	var flat_eye := Vector2(eye.x, eye.z)
	var candidates: Array[Car] = []
	var order := PackedInt64Array()
	for road in roads:
		if not road.lane.nearby(flat_eye, 155. if _phone else DISTANT_KEEP_REACH):
			continue
		for car in road.cars:
			var distance := road.lane.sample(_road_travel(car)).distance_squared_to(eye)
			var present := car.in_sample or car.busy
			var reach := (155. if present else 137.) if _phone else (DISTANT_KEEP_REACH if present else DISTANT_REACH)
			if distance <= reach * reach:
				order.append(_sample_key(distance * (.76 if present else 1.0), candidates.size()))
				candidates.append(car)
	order.sort()
	for car in _coarse_cars:
		car.in_sample = false
	_coarse_cars.clear()
	_fleet_cursor = 0
	for i in mini(order.size(), 70 if _phone else DISTANT_CAR_CAP + 55):
		var car := candidates[order[i] & 0xffffffff]
		car.in_sample = true
		_coarse_cars.append(car)

# Finish a selected model across successive frames, even if the nearest
# car changes mid-decode. Contact bodies and moving LODs remain live.
func _step_fleet_preload() -> void:
	if not packs.allow_visuals() or not packs.reserve_stream_slice():
		return
	var path := CAR_ASSETS + _preparing_model + ".res"
	var deps := packs.dependencies_for(path)
	if _fleet_preload.cursor < deps.size():
		_fleet_preload.step(packs.stream_resources, deps, packs.visual_slice_us)
		_fleet_selected_at = Engine.get_process_frames()
		return
	_fleet_batch(_preparing_model)
	packs.finish_stream_slice()
	_next_new_fleet_at = _traffic_time + .32
	_fleet_preload.clear()
	_preparing_model = ""

func _promote_nearest_vehicle(eye: Vector3) -> void:
	if not _preparing_model.is_empty():
		return
	if _traffic_time < _next_car_mount_at or _dressed.size() >= (3 if _phone else WEB_DETAIL_CAR_CAP):
		return
	for index in mini(_coarse_cars.size(), 64):
		var car := _coarse_cars[index]
		if car.busy or not car.road.near_camera:
			continue
		var offset := car.road.lane.sample(_road_travel(car)) - eye
		var horizontal := Vector2(offset.x, offset.z).length_squared()
		if horizontal > WEB_DETAIL_CAR_DISTANCE ** 2 or absf(offset.y) > WEB_DETAIL_CAR_HEIGHT:
			continue
		if packs and _detail_speed > 16.0 and horizontal > 16.0 ** 2:
			continue
		if not _vehicle_batches.has(car.model):
			if packs and not ResourceLoader.exists(CAR_ASSETS + car.model + ".res"):
				if not _vehicle_loading:
					_install_vehicle(car.model)
				continue
			if _traffic_time < _next_new_fleet_at:
				continue
			if packs:
				if not packs.can_decode_vehicle(CAR_ASSETS + car.model + ".res"):
					continue
				_preparing_model = car.model
				_fleet_selected_at = Engine.get_process_frames()
				return
			_fleet_batch(car.model)
			_next_new_fleet_at = _traffic_time + .32
		_dress_car(car)
		car.busy = true
		car.rig.collision_layer = CITY_VEHICLE_LAYER if horizontal < 58.0 ** 2 else 0
		_park_pose(car.road.lane, car, car.speed * (_traffic_time - car.road.last_step))
		car.rig.reset_physics_interpolation()
		_next_car_mount_at = _traffic_time + .075
		return
	_next_car_mount_at = _traffic_time + .10

func _install_vehicle(model: String) -> void:
	_vehicle_loading = true
	if not await packs.fetch(packs.groups.vehicles.get(model, "")):
		await get_tree().create_timer(1.4).timeout
	_vehicle_loading = false

# Cull individual instances before filling each shared GPU buffer.
# Keep nearby actors and a generous edge for camera turns and extrapolation.
# Contacts, route simulation and the native renderer stay independent.
func _street_planes() -> Array[Plane]:
	var planes: Array[Plane] = []
	if packs:
		var camera := get_viewport().get_camera_3d()
		if camera: planes = camera.get_frustum()
	return planes

static func _outside_view(planes: Array[Plane], offset: Vector3, point: Vector3) -> bool:
	if planes.is_empty() or offset.length_squared() < 45. * 45.: return false
	var guard := 16. + .27 * offset.length()
	for i in range(2, planes.size()):
		if planes[i].distance_to(point) > guard: return true
	return false

func _sample_distant_cars(eye: Vector3) -> void:
	var planes := _street_planes()
	_distant_cars.start_sample(_traffic_time, eye)
	var count := 0
	for car in _coarse_cars:
		if car.busy:
			continue
		var at := _road_travel(car)
		var lane := car.road.lane
		var pose := lane.distant_pose(at)
		var feet := Vector3(pose.x, pose.y, pose.z)
		if _outside_view(planes, feet - eye, feet): continue
		var basis := Basis(Vector3.UP, pose.w)
		var center := car.bounds.get_center()
		var position := feet + basis * Vector3(center.x, 0.012, center.z)
		var rate := car.speed if car.road.near_camera else 7.2
		_distant_cars.add_pose(Transform3D(basis.scaled_local(car.bounds.size), position), car.tint,
			rate / maxf(.1, car.bounds.size.z))
		count += 1
		if count >= (48 if _phone else DISTANT_CAR_CAP):
			break
	_distant_cars.finish_sample()

func _sample_distant_people(eye: Vector3) -> void:
	var planes := _street_planes()
	_distant_people.start_sample(_traffic_time, eye)
	var count := 0
	for row: Dictionary in _coarse_people:
		if _detailed_walkers.has(row.id):
			continue
		var lane: Lane = row.lane
		var at: float = row.offset + _traffic_time * lane.pace
		var pose := lane.distant_pose(at)
		var position := Vector3(pose.x, pose.y, pose.z)
		if _outside_view(planes, position - eye, position): continue
		var basis := Basis(Vector3.UP, pose.w)
		var tint: Color = StreetLOD.COATS[int(row.id) % StreetLOD.COATS.size()]
		_distant_people.add_pose(Transform3D(basis, position + Vector3.UP * .02), tint, lane.pace,
			fposmod(at * 7.0, TAU))
		count += 1
		if count >= (32 if _phone else DISTANT_WALK_CAP):
			break
	_distant_people.finish_sample()

func _update_coarse_contacts(eye: Vector3, delta: float) -> void:
	_contact_refresh -= delta
	if _contact_refresh <= 0.0:
		_contact_refresh = .14
		for index in range(_coarse_contacts.size() - 1, -1, -1):
			var car := _coarse_contacts[index]
			if car.rig.global_position.distance_squared_to(eye) > 36.0 ** 2:
				car.rig.collision_layer = 0
				car.rig.queue_free()
				car.rig = null
				_coarse_contacts.remove_at(index)
		for index in mini(DISTANT_CAR_CAP, _coarse_cars.size()):
			if _coarse_contacts.size() >= 12:
				break
			var car := _coarse_cars[index]
			if car.rig != null or car.road.lane.sample(_road_travel(car)).distance_squared_to(eye) > 29.0 ** 2:
				continue
			_build_car_contact(car)
			_coarse_contacts.append(car)
			_place_coarse_contact(car)
			car.rig.reset_physics_interpolation()
	for car in _coarse_contacts:
		_place_coarse_contact(car)

func _place_coarse_contact(car: Car) -> void:
	var pose := car.road.lane.distant_pose(_road_travel(car))
	car.rig.position = Vector3(pose.x, pose.y + .012, pose.z)
	car.rig.rotation.y = pose.w

func _update_distant_street_life(eye: Vector3, delta: float) -> void:
	_distant_car_refresh -= delta
	_distant_car_sample -= delta
	_distant_walk_sample -= delta
	if _distant_car_refresh <= 0.0:
		_last_selection_frame = Engine.get_process_frames()
		_collect_distant_cars(eye)
		_distant_car_refresh = .46
	if _web:
		_promote_nearest_vehicle(eye)
		_update_coarse_contacts(eye, delta)
	# A 30 Hz display frame usually contains two physics ticks. Contacts
	# stay at physics rate, but only rebuild one distant buffer per frame.
	var frame := Engine.get_process_frames()
	if spread_visual_updates and _visual_sample_frame == frame:
		return
	var interval := DISTANT_SAMPLE * (1. + .42 * visual_pressure)
	var sample_cars := _distant_car_sample <= 0.
	if sample_cars:
		_sample_distant_cars(eye)
		_distant_car_sample = interval
		_visual_sample_frame = frame
	# Avoid rebuilding both visual instance buffers in one expensive tick.
	if _distant_walk_sample <= 0. and (not sample_cars or (not spread_visual_updates and visual_pressure == 0.)):
		_sample_distant_people(eye)
		_distant_walk_sample = interval
		_visual_sample_frame = frame
		for actor in actors:
			if actor.tracked >= 0 and not actor.model.visible:
				actor.model.show()

func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera != null else Vector3.ZERO
	_traffic_time += delta
	if _web:
		if _traffic_time > delta:
			var speed := eye.distance_to(_detail_eye) / delta
			_detail_speed = lerpf(_detail_speed, minf(speed, 48.0), 1.0 - exp(-8.0 * delta))
		_detail_eye = eye
		_step_traffic(eye)
		if _traffic_time >= _next_web_signal:
			_refresh_web_signals(eye)
			_next_web_signal = _traffic_time + .37
	else:
		_step_traffic(eye)
	if _traffic_time >= _next_lights_at:
		_paint_vehicle_lights()
		_next_lights_at = _traffic_time + (.066 if _web else .028)
	_pedestrian_refresh -= delta
	if _pedestrian_refresh <= 0.0:
		_last_selection_frame = Engine.get_process_frames()
		_refresh_walkers(eye)
		_pedestrian_refresh = .48 if _web else .38
	if _distant_cars != null:
		_update_distant_street_life(eye, delta)
	for actor in actors:
		if actor.tracked != -1:
			_pose_walker(actor, delta)
			actor.animation_elapsed += delta
			var distance := actor.model.position.distance_squared_to(eye)
			var near := distance < 45.0 * 45.0
			var shadow := distance < 20.0 * 20.0
			if not _web and actor.shadow_near != shadow:
				actor.shadow_near = shadow
				for mesh in actor.meshes:
					mesh.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow
						else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			var pose_interval := (.066 if near else .158 + .10 * visual_pressure) if _web else (.031 if near else .118)
			if actor.animation_elapsed >= pose_interval:
				actor.player.advance(actor.animation_elapsed)
				actor.animation_elapsed = 0.0
