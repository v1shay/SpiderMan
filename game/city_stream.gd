extends Node3D

signal mounted(chunk: Node3D)

const WebPacks = preload("res://web_packs.gd")

const ROOT := "res://assets/city_stream/"
const INDEX := ROOT + "index.json"
const CELL_SIZE := 184.0
const ENTER_RADIUS := 245.0
const KEEP_RADIUS := 335.0
const MAX_INFLIGHT := 2
const SKYLINE_CELL := CELL_SIZE * 2.0
const WEB_DETAIL_REACH := 158.0
const WEB_DETAIL_MIN := 104.0
const WEB_COLLISION_REACH := 160.0
const WEB_VISUAL_REACH := 122.0
const WEB_KEEP_REACH := 242.0

var cells: Dictionary[Vector2i, String] = {}
var active: Dictionary[Vector2i, Node3D] = {}
var pending: Dictionary[Vector2i, String] = {}
var replaced_colliders: Dictionary[Vector2i, Array] = {}
var loaded_total := 0
var unloaded_total := 0
var _pinned: Array[Vector2i] = []
var _moved: Dictionary[String, bool] = {}
var _clock := 0.0
var packs: WebPacks
var _regions_loading: Dictionary[String, bool] = {}
var _fallback_collisions: Dictionary[Vector2i, Node3D] = {}
var _facade_proxies: Dictionary[String, GeometryInstance3D] = {}
var _facade_pairs: Dictionary[Vector2i, Array] = {}
var _skyline_fallbacks: Dictionary[Vector2i, Array] = {}
# One speculative destination. The ordinary queues still service the player first.
var portal_cell := Vector2i.MAX
var _eye := Vector3.ZERO
var _detail_reach := WEB_DETAIL_REACH
var mobile_fast := false
var detail_limit := WEB_DETAIL_REACH
var _quality_headroom := 0
var _skyline_paths: Dictionary[Vector2i, String] = {}
var _skyline_active: Dictionary[Vector2i, Node3D] = {}
var _skyline_fetching := false
var _web_lookahead := Vector2.ZERO
var travel_velocity := Vector2.ZERO
var _web_previous_eye := Vector2.INF
var _web_collision := StreamLoad.new()
var _web_arrival := StreamLoad.new()
var _web_visual := StreamLoad.new()
var _visual_resume_frame := 0
var _web_collision_wanted: Array[Vector2i] = []
var _web_visual_wanted: Array[Vector2i] = []
var _web_spawn_collisions: Array[Vector2i] = []
var _warming_approach := false
var _opening_art := WebPacks.PreloadBatch.new()

class StreamLoad:
	var key: Vector2i
	var path := ""
	var dependencies: Array = []
	var scene: PackedScene
	var collision_source: Node3D
	var collision_root: Node3D
	var collision_children: Array[Node]
	var collision_cursor := 0
	var batch := WebPacks.PreloadBatch.new()

	func clear() -> void:
		path = ""
		dependencies = []
		scene = null
		if collision_source:
			collision_source.free()
			collision_source = null
		if collision_root:
			collision_root.queue_free()
			collision_root = null
		collision_children.clear()
		collision_cursor = 0
		batch.clear()

# Earlier city packs only tagged the distant mesh with its cell. Both
# meshes were baked from the same transforms, with the same bounds center.
static func _legacy_id(key: Vector2i, node: MultiMeshInstance3D) -> String:
	return "cell:%s/%s/%d" % [key, node.position, node.multimesh.instance_count]

func build(index: Dictionary, origin: Vector3, all_details: bool, browser_starts := PackedVector3Array()) -> void:
	name = "CityCells"
	for row: Array in index.cells:
		cells[Vector2i(int(row[0]), int(row[1]))] = ROOT + str(row[2])
	var startup_skyline := ROOT + "skyline.scn"
	if packs and ResourceLoader.exists("res://web-skyline/skyline.scn"):
		startup_skyline = "res://web-skyline/skyline.scn"
		for row: Array in packs.groups.get("skyline", []):
			_skyline_paths[Vector2i(int(row[0]), int(row[1]))] = "res://web-skyline/" + str(row[2])
	var skyline: PackedScene = load(startup_skyline)
	var backdrop := skyline.instantiate() as Node3D
	_eye = origin
	for node in backdrop.get_children():
		if packs and node is MultiMeshInstance3D and node.has_meta("detail_cell") and not node.has_meta("facade_lod"):
			node.set_meta("facade_lod", _legacy_id(node.get_meta("detail_cell"), node))
		if packs and node is GeometryInstance3D and node.has_meta("facade_lod"):
			_facade_proxies[node.get_meta("facade_lod")] = node
			node.visibility_range_begin = 0.0
		elif node is MultiMeshInstance3D and node.has_meta("detail_cell"):
			var key: Vector2i = node.get_meta("detail_cell")
			_skyline_fallbacks.get_or_add(key, []).append([node, node.visibility_range_begin])
			node.visibility_range_begin = 0.0
	add_child(backdrop)
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless" and ResourceLoader.exists(ROOT + "occluders.res"):
		var walls := OccluderInstance3D.new()
		walls.name = "Opaque wall occluders"
		walls.occluder = load(ROOT + "occluders.res")
		add_child(walls)
		get_viewport().use_occlusion_culling = true
	if all_details:
		for key in cells:
			_mount(key, load(cells[key]))
		return
	if packs:
		# Reset floors need collision immediately. The camera chooses detailed
		# visuals once it reaches the crane, avoiding a full spawn-area mount twice.
		for start: Vector3 in browser_starts:
			var key := key_at(start)
			if cells.has(key):
				_mount_collision(key)
		_keep_spawn_collisions()
		# The crane is on a cell boundary. A number of the adjacent
		# concave shapes take longer than one WebGL frame to construct.
		# Build this first physics ring behind the opening cover. Only
		# the original reset cells are pinned, so this ring can unload.
		if not browser_starts.is_empty():
			var opening := browser_starts[browser_starts.size()-1]
			var flat := Vector2(opening.x,opening.z)
			for key in cells:
				if distance_to_cell(flat,key) <= CELL_SIZE * CELL_SIZE:
					_mount_collision(key)
	else:
		prime(origin)
	set_process(true)

func _keep_spawn_collisions() -> void:
	# The spawn neighborhood is built behind the loading overlay. Retain its
	# collision so street and roof resets can stream visuals like normal travel.
	for key in active:
		if _fallback_collisions.has(key):
			continue
		var collision: Node3D
		for child in active[key].get_children():
			if child is StaticBody3D:
				if collision == null:
					collision = Node3D.new()
					add_child(collision)
				child.reparent(collision)
		if collision:
			_fallback_collisions[key] = collision
	_web_spawn_collisions.assign(_fallback_collisions.keys())

static func key_at(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / CELL_SIZE), floori(point.z / CELL_SIZE))

func prime(point: Vector3) -> void:
	var center := key_at(point)
	for y in range(-1, 2):
		for x in range(-1, 2):
			var cell := center + Vector2i(x, y)
			if cells.has(cell) and not active.has(cell):
				if packs and not ResourceLoader.exists(cells[cell]):
					_mount_collision(cell)
				elif pending.has(cell):
					_mount(cell, ResourceLoader.load_threaded_get(pending[cell]))
					pending.erase(cell)
				else:
					_mount(cell, load(cells[cell]))

func pin(node: Node3D) -> void:
	var ancestor: Node = node
	while ancestor and ancestor.get_parent() != self:
		ancestor = ancestor.get_parent()
	if ancestor:
		for key in active:
			if active[key] == ancestor and not _pinned.has(key):
				_pinned.append(key)
				return

func unpin(node: Node3D) -> void:
	for key in _pinned.duplicate():
		if active[key].is_ancestor_of(node):
			_pinned.erase(key)

func remember_moved(node: Node3D, id: String) -> void:
	unpin(node)
	_moved[id] = true
	if node.get_parent() != self:
		node.reparent(self)

func _mount(key: Vector2i, scene: PackedScene) -> void:
	if scene == null:
		return
	var chunk := scene.instantiate() as Node3D
	preload("res://thread_fixtures.gd").mount(chunk)
	if not _moved.is_empty():
		for body in chunk.find_children("*", "StaticBody3D", true, false):
			if body.has_meta("carry_from_parent") and _moved.has(str(body.get_meta("semantic_id", ""))):
				body.get_parent().free()
	_remove_replaced_colliders(key, chunk)
	if _fallback_collisions.has(key):
		# The resident collision pack already owns these static bodies. Keep
		# their RIDs stable when visual detail arrives or leaves.
		for node in chunk.get_children():
			if node is StaticBody3D:
				node.free()
	var pairs: Array = []
	if packs:
		for node in chunk.get_children():
			if node is MultiMeshInstance3D and node.visibility_range_end > 0. and not node.has_meta("facade_lod"):
				var id := _legacy_id(key, node)
				if _facade_proxies.has(id):
					node.set_meta("facade_lod", id)
			if node is GeometryInstance3D and node.has_meta("facade_lod"):
				var proxy := _facade_proxies.get(node.get_meta("facade_lod")) as GeometryInstance3D
				if proxy:
					pairs.append([node, proxy, node.visibility_range_end])
					node.visible = false
					node.visibility_range_end = 0.0
			elif packs.phone and node is GeometryInstance3D:
				# Large road spans still need to reach the horizon.
				var span: float = node.get_aabb().size.length()
				var reach := clampf(45. + span*.7,52.,165.)
				if node.visibility_range_end == 0. or node.visibility_range_end > reach:
					node.visibility_range_end = reach
	add_child(chunk)
	active[key] = chunk
	for fallback: Array in _skyline_fallbacks.get(key, []):
		fallback[0].visibility_range_begin = fallback[1]
	if not pairs.is_empty():
		_facade_pairs[key] = pairs
		_update_facades(pairs)
	mounted.emit(chunk)
	loaded_total += 1

func _update_facades(pairs: Array) -> void:
	for pair: Array in pairs:
		var detail: GeometryInstance3D = pair[0]
		var proxy: GeometryInstance3D = pair[1]
		var cutoff: float = minf(pair[2], minf(_detail_reach, detail_limit)) + (12.0 if detail.visible else -12.0)
		var show_detail := not mobile_fast and _eye.distance_squared_to(detail.global_position) < cutoff * cutoff
		if detail.visible != show_detail:
			proxy.visible = not show_detail
			detail.visible = show_detail

func update_detail_budget(fps: float, p95: float, target_fps := 60) -> void:
	if fps < target_fps * .94 and p95 > 1320.0 / target_fps:
		_detail_reach = maxf(WEB_DETAIL_MIN, _detail_reach - 18.0)
		_quality_headroom = 0
	elif fps >= target_fps - 1.0 and p95 < 1110.0 / target_fps:
		_quality_headroom += 1
		if _quality_headroom >= 8:
			_detail_reach = minf(WEB_DETAIL_REACH, _detail_reach + 9.0)
			_quality_headroom = 0
	else:
		_quality_headroom = 0

func _collision_path(key: Vector2i) -> String:
	return "res://web-collision/" + cells[key].get_file()

func _mount_collision(key: Vector2i, scene: PackedScene = null) -> bool:
	if _fallback_collisions.has(key):
		return false
	var path := _collision_path(key)
	if scene == null and ResourceLoader.exists(path):
		scene = load(path)
	if scene:
		var fallback := _prepare_collision(key, scene)
		_fallback_collisions[key] = fallback
		add_child(fallback)
		return true
	return false

func _prepare_collision(key: Vector2i, scene: PackedScene) -> Node3D:
	var chunk := scene.instantiate() as Node3D
	preload("res://thread_fixtures.gd").mount(chunk)
	_remove_replaced_colliders(key, chunk)
	return chunk

func _remove_replaced_colliders(key: Vector2i, chunk: Node3D) -> void:
	if not replaced_colliders.has(key):
		return
	var ids: Array = replaced_colliders[key]
	for body: StaticBody3D in chunk.find_children("*", "StaticBody3D", true, false):
		if body.get_meta("semantic_id", "") in ids:
			body.free()

func _request_region(key: Vector2i) -> void:
	var region: String = packs.groups.cells.get(cells[key].get_file().get_basename(), "")
	if region.is_empty() or _regions_loading.has(region) or _regions_loading.size() >= 2:
		return
	_regions_loading[region] = true
	if await packs.fetch("city-shared"):
		await packs.fetch(region)
	_regions_loading.erase(region)

func portal_ready() -> bool:
	if not active.has(portal_cell): return false
	var sky := Vector2i(floori(portal_cell.x*.5),floori(portal_cell.y*.5))
	return not _skyline_paths.has(sky) or _skyline_active.has(sky)

func _refresh_skyline(point: Vector2) -> void:
	var remote := Vector2i(floori(portal_cell.x*.5),floori(portal_cell.y*.5))
	if packs.defer_detail: return
	var nearest := (306. if packs.phone else 805.) ** 2
	var chosen := Vector2i.MAX
	for key in _skyline_paths:
		var origin := Vector2(key) * SKYLINE_CELL
		var distance := point.distance_squared_to(point.clamp(origin, origin + Vector2.ONE * SKYLINE_CELL))
		if _skyline_active.has(key):
			if key != remote and distance > (385. if packs.phone else 970.) ** 2:
				_skyline_active[key].queue_free()
				_skyline_active.erase(key)
		elif distance < nearest:
			nearest = distance
			chosen = key
	if chosen == Vector2i.MAX or point.distance_squared_to(Vector2(178.,-269.)) < 45.*45.:
		if _skyline_paths.has(remote) and not _skyline_active.has(remote):
			chosen = remote
		else:
			return
	if _skyline_active.has(chosen):
		return
	var path := _skyline_paths[chosen]
	if ResourceLoader.exists(path):
		if not packs.reserve_asset_mount():
			return
		var scene: PackedScene = load(path)
		var chunk := scene.instantiate() as Node3D
		_skyline_active[chosen] = chunk
		add_child(chunk)
		mounted.emit(chunk)
	elif not _skyline_fetching:
		_skyline_fetching = true
		if packs.phone or await packs.fetch("city-shared"):
			await packs.fetch(path.get_file().get_basename())
		_skyline_fetching = false

func _unmount(key: Vector2i) -> void:
	var chunk := active[key]
	chunk.hide()
	for pair: Array in _facade_pairs.get(key, []):
		pair[1].show()
	_facade_pairs.erase(key)
	for fallback: Array in _skyline_fallbacks.get(key, []):
		fallback[0].visibility_range_begin = 0.0
	chunk.queue_free()
	active.erase(key)
	unloaded_total += 1

func distance_to_cell(point: Vector2, key: Vector2i) -> float:
	var start := Vector2(key) * CELL_SIZE
	return point.distance_squared_to(point.clamp(start, start + Vector2.ONE * CELL_SIZE))

func refresh(point: Vector3) -> void:
	_eye = point
	for pairs: Array in _facade_pairs.values():
		_update_facades(pairs)
	var flat := Vector2(point.x, point.z)
	if packs:
		_refresh_web(flat)
		return
	var mounted_this_pass := false
	for key in pending.keys():
		var path := pending[key]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			if mounted_this_pass:
				continue
			var asset: PackedScene = ResourceLoader.load_threaded_get(path)
			if key == portal_cell or distance_to_cell(flat, key) < KEEP_RADIUS * KEEP_RADIUS:
				_mount(key, asset)
				mounted_this_pass = true
			pending.erase(key)
		elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			pending.erase(key)
	if not mounted_this_pass:
		for key in active.keys():
			if key != portal_cell and not _pinned.has(key) and distance_to_cell(flat, key) > KEEP_RADIUS * KEEP_RADIUS:
				_unmount(key)
				break
	var center := key_at(point)
	var wanted: Array[Vector2i] = []
	for y in range(-2, 3):
		for x in range(-2, 3):
			var key := center + Vector2i(x, y)
			if cells.has(key) and not active.has(key) and not pending.has(key) and (
					distance_to_cell(flat, key) <= ENTER_RADIUS * ENTER_RADIUS):
				wanted.append(key)
	wanted.sort_custom(func(a: Vector2i, b: Vector2i): return distance_to_cell(flat, a) < distance_to_cell(flat, b))
	if cells.has(portal_cell) and not active.has(portal_cell) and not pending.has(portal_cell) and not wanted.has(portal_cell):
		wanted.append(portal_cell)
	for index in mini(wanted.size(), MAX_INFLIGHT - pending.size()):
		var key := wanted[index]
		var path := cells[key]
		if OS.has_feature("web"):
			if ResourceLoader.exists(path):
				_mount(key, load(path))
				return
			continue
		if ResourceLoader.load_threaded_request(path) == OK:
			pending[key] = path
	if not _skyline_paths.is_empty():
		_refresh_skyline(flat)

func _refresh_web(flat: Vector2) -> void:
	if _web_previous_eye.is_finite():
		var motion := flat - _web_previous_eye
		# A camera orbit is not travel. Track the player's tangent through
		# the swing and discard old momentum on respawns or hard reversals.
		var horizon := clampf(1.1 + packs.region_latency, 1.35, 2.6)
		var predicted := (travel_velocity * horizon).limit_length(140.)
		if motion.length_squared() >= 2500.:
			_web_lookahead = Vector2.ZERO
		elif predicted.dot(_web_lookahead) < 0.:
			_web_lookahead = predicted * .65
		else:
			_web_lookahead = _web_lookahead.lerp(predicted, .55)
	_web_previous_eye = flat
	var ahead := flat + _web_lookahead
	# Ask for art a little earlier at speed. Physics keeps the original
	# prediction and always has priority over visual streaming.
	var visual_ahead := ahead + _web_lookahead.limit_length(44.)
	var center := key_at(Vector3(flat.x, 0, flat.y))
	_web_collision_wanted.clear()
	_web_visual_wanted.clear()
	for z in range(-2, 3):
		for x in range(-2, 3):
			var key := center + Vector2i(x, z)
			if not cells.has(key) or active.has(key):
				continue
			var here := distance_to_cell(flat, key)
			var forward := distance_to_cell(ahead, key)
			if not _fallback_collisions.has(key) and minf(here, forward) <= WEB_COLLISION_REACH ** 2:
				if ResourceLoader.exists(_collision_path(key)):
					_web_collision_wanted.append(key)
			if packs.defer_detail: continue
			# The skyline includes the textured facade proxies and solid geometry.
			# At altitude defer sidewalk props and full district surfaces.
			if mobile_fast and _eye.y > 44.: continue
			var reach := 72. if packs.phone else WEB_VISUAL_REACH
			if here <= reach ** 2 or distance_to_cell(visual_ahead, key) <= (58. if packs.phone else 85.) ** 2:
				_web_visual_wanted.append(key)
	_web_collision_wanted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return distance_to_cell(flat, a) < distance_to_cell(flat, b))
	# Keep immediate surroundings first, then stream the leading edge
	# of the route before scenery the player is already moving away from.
	var scores := {}
	for key in _web_visual_wanted:
		var distance := distance_to_cell(flat, key)
		scores[key] = distance if distance < 900. else 900. + .32 * distance + .68 * distance_to_cell(visual_ahead, key)
	_web_visual_wanted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return scores[a] < scores[b])

	if cells.has(portal_cell) and not active.has(portal_cell):
		if not _fallback_collisions.has(portal_cell) and not _web_collision_wanted.has(portal_cell) and ResourceLoader.exists(_collision_path(portal_cell)):
			_web_collision_wanted.append(portal_cell)
		if not _web_visual_wanted.has(portal_cell):
			_web_visual_wanted.append(portal_cell)
	for key in _web_visual_wanted:
		if not ResourceLoader.exists(cells[key]):
			_request_region(key)

# Request the next district in parallel with the locker. Do not wait for
# the network during warmup. Late packs follow the normal streaming path.
func prefetch_approach(point: Vector3) -> void:
	var center := key_at(point + Vector3.BACK * CELL_SIZE * 1.5)
	for key in [center, center + Vector2i.RIGHT, center + Vector2i.LEFT]:
		if cells.has(key) and not ResourceLoader.exists(cells[key]):
			var region: String = packs.groups.cells.get(cells[key].get_file().get_basename(), "")
			if not region.is_empty():
				packs.fetch(region)
				break

func warm_approach(point: Vector3, extra_maps: Array) -> void:
	# Keep this independent of the ready signal. The film and the locker
	# can both cover uploads, but a slow connection must never delay play.
	_warming_approach = true
	var landing := key_at(point)
	var pending: Array[Vector2i] = []
	for z in [0, 2, 1, -1]:
		for x in [0, 1]:
			var key := landing + Vector2i(x, z)
			if cells.has(key):
				pending.append(key)
	var art: Array = []
	var batch := _opening_art
	var until := Time.get_ticks_msec() + 8000
	while _warming_approach and Time.get_ticks_msec() < until:
		if batch.cursor == art.size():
			# Large aircraft share their surface maps across every flight.
			# Queue these once their separate pack has finished downloading.
			if not extra_maps.is_empty() and ResourceLoader.exists(packs.stream_resources[int(extra_maps[0])]):
				art.append_array(extra_maps)
				extra_maps = []
			for key in pending.duplicate():
				if not ResourceLoader.exists(cells[key]):
					continue
				pending.erase(key)
				for index in packs.dependencies_for(cells[key]):
					var path: String = packs.stream_resources[int(index)]
					if not (path.begins_with("res://assets/city_rebuild/city_") or path.begins_with(ROOT + "textures/")):
						continue
					if not art.has(index) and ResourceLoader.exists(path):
						art.append(index)
		if batch.cursor < art.size():
			batch.step(packs.stream_resources, art, 14000 if packs.loading_cover else 1000)
		elif pending.is_empty() and extra_maps.is_empty():
			break
		await get_tree().process_frame
	_warming_approach = false

func leave_approach() -> void:
	# Keep physics and the skyline live from boot. Start both detail
	# downloads during the jump so the mount pause doesn't serialize them.
	if packs.defer_detail:
		packs.defer_detail = false
		if mobile_fast:
			_refresh_web(Vector2(_eye.x, _eye.z))
			_warming_approach = false
			return
		packs.fetch("city-shared")
		# Use the actual departure cells, not a speculative street ahead.
		for key in [key_at(_eye), key_at(_eye) + Vector2i.DOWN]:
			if cells.has(key):
				var region: String = packs.groups.cells.get(cells[key].get_file().get_basename(), "")
				if not region.is_empty(): packs.fetch(region)
		_refresh_web(Vector2(_eye.x, _eye.z))
	_warming_approach = false
	# Start the grace period at departure, even after a full film or a
	# long stay in the locker. Mounted chunks own their own references.
	# Stagger frees when the player has taken another route.
	var batch := _opening_art
	await get_tree().create_timer(12.).timeout
	while not batch.resources.is_empty():
		batch.resources.pop_back()
		await get_tree().process_frame
	batch.clear()

func prepare_arrival(point: Vector3) -> void:
	var key := key_at(point)
	if not packs or not cells.has(key) or active.has(key) or _fallback_collisions.has(key):
		return
	var path := _collision_path(key)
	if not ResourceLoader.exists(path):
		return
	if not _web_collision.path.is_empty() and _web_collision.key == key:
		_web_arrival = _web_collision
		_web_collision = StreamLoad.new()
	else:
		_start_web_load(_web_arrival, key, path)
	while not _web_arrival.path.is_empty():
		await get_tree().process_frame

func _start_web_load(job: StreamLoad, key: Vector2i, path: String) -> void:
	job.key = key
	job.path = path
	job.dependencies = packs.dependencies_for(path)

func _advance_web_load(job: StreamLoad, collision: bool) -> void:
	if not collision and (not packs.allow_visuals() or Engine.get_process_frames() < _visual_resume_frame):
		return
	if not packs.reserve_stream_slice():
		return
	# Keep scene instantiation separate from dependency decoding.
	if job.batch.cursor < job.dependencies.size():
		var start := Time.get_ticks_usec()
		var budget := WebPacks.LOAD_SLICE_US if collision else packs.visual_slice_us
		job.batch.step(packs.stream_resources, job.dependencies, budget)
		# A single texture decode is indivisible on the web. Space expensive
		# batches so multiple sets of mipmaps never queue on consecutive frames.
		if not collision and Time.get_ticks_usec() - start >= 2200:
			_visual_resume_frame = Engine.get_process_frames() + 4
		return
	if not job.scene:
		job.scene = load(job.path) as PackedScene
		if not job.scene:
			job.clear()
		return
	if collision:
		if not _step_collision_mount(job):
			return
	else:
		_mount(job.key, job.scene)
	job.clear()
	packs.finish_stream_slice()

func _step_collision_mount(job: StreamLoad) -> bool:
	if not job.collision_source:
		job.collision_source = _prepare_collision(job.key, job.scene)
		job.collision_root = Node3D.new()
		job.collision_root.transform = job.collision_source.transform
		job.collision_children = job.collision_source.get_children()
		add_child(job.collision_root)
		return false
	# Budget the physics registration separately from decoding and instantiation.
	var deadline := Time.get_ticks_usec() + WebPacks.LOAD_SLICE_US
	while job.collision_cursor < job.collision_children.size():
		var child := job.collision_children[job.collision_cursor]
		child.owner = null
		for descendant in child.find_children("*", "", true, false):
			if descendant.owner == job.collision_source:
				descendant.owner = null
		job.collision_source.remove_child(child)
		job.collision_root.add_child(child)
		job.collision_cursor += 1
		if Time.get_ticks_usec() >= deadline:
			return false
	_fallback_collisions[job.key] = job.collision_root
	job.collision_root = null
	return true

func _step_web_stream() -> void:
	if not _web_arrival.path.is_empty():
		_advance_web_load(_web_arrival, true)
		return
	var flat := Vector2(_eye.x, _eye.z)
	if not _web_collision.path.is_empty() and (
			_fallback_collisions.has(_web_collision.key) or active.has(_web_collision.key) or
			not _web_collision_wanted.has(_web_collision.key)):
		_web_collision.clear()
	if not _web_visual.path.is_empty() and (
			active.has(_web_visual.key) or not _web_visual_wanted.has(_web_visual.key)):
		_web_visual.clear()
	if _web_collision.path.is_empty():
		for key in _web_collision_wanted:
			if not _fallback_collisions.has(key) and not active.has(key):
				_start_web_load(_web_collision, key, _collision_path(key))
				break
	if not _web_collision.path.is_empty():
		_advance_web_load(_web_collision, true)
		return
	if _web_visual.path.is_empty():
		for key in _web_visual_wanted:
			if not active.has(key) and ResourceLoader.exists(cells[key]):
				_start_web_load(_web_visual, key, cells[key])
				break
	if not _web_visual.path.is_empty():
		_advance_web_load(_web_visual, false)
		return
	for key in active:
		if key != portal_cell and not _pinned.has(key) and distance_to_cell(flat, key) > WEB_KEEP_REACH ** 2:
			if packs.reserve_asset_mount():
				_unmount(key)
			return
	var ahead := flat + _web_lookahead
	for key in _fallback_collisions:
		if key != portal_cell and not active.has(key) and not _web_spawn_collisions.has(key) and (
				minf(distance_to_cell(flat, key), distance_to_cell(ahead, key)) > WEB_KEEP_REACH ** 2):
			if packs.reserve_asset_mount():
				_fallback_collisions[key].queue_free()
				_fallback_collisions.erase(key)
			return
	if not _skyline_paths.is_empty() and _clock >= .07:
		_refresh_skyline(flat)

func _process(delta: float) -> void:
	_clock -= delta
	if _clock <= 0.0:
		_clock = .085
		var camera := get_viewport().get_camera_3d()
		if camera:
			# Follow the ground below the camera, including at rooftop altitude.
			refresh(camera.global_position)
	if packs:
		_step_web_stream()


func _exit_tree() -> void:
	_web_arrival.clear()
	_web_collision.clear()
	_web_visual.clear()
	for path: String in pending.values():
		ResourceLoader.load_threaded_get(path)
	pending.clear()
