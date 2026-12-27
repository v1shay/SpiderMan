extends RefCounted
## Resolve a ledge or obstacle against the live city collision before selecting an animation.

const Street = preload("res://street.gd")
const Hero = preload("res://hero_pose.gd")
const ESCAPES := "res://assets/city_stream/fire-escapes.json"
const Interactions = preload("res://city_interactions.gd")
const GRID := 12.0
const LOW_PROPS := ["rooftop", "curb", "bench", "bin", "planter", "movable_planter", "crate", "loose_crate",
	"rooftop_equipment", "barrier", "bollard", "vehicle", "equipment", "water_tank", "bus_shelter"]
enum Mode { NONE, VAULT, CATCH, HANG, MANTLE, EXIT, LADDER }

var rider: CharacterBody3D
var city: Street
var hero: Hero
var mode := Mode.NONE
var clip := ""
var exit_clip := ""
var exit_caption := "Push off"
var exit_pose_time := 0.0
var duration := 0.0
var elapsed := 0.0
var cooldown := 0.0
var _ledge_probe_pause := 0.0
var _ground_probe_pause := 0.0
var _ladder_probe_pause := 0.0
var _escape_grid: Dictionary[Vector2i, Array] = {}
var _rails_by_owner: Dictionary = {}
var _balcony_faces_by_building: Dictionary[String, Array] = {}
var _route := PackedVector3Array()
var _route_lengths := PackedFloat32Array()
var _ladder_rail := Vector3.ZERO
var _route_finish_clip := ""
var ledge := Vector3.ZERO
var normal := Vector3.ZERO
var facing := Vector3.FORWARD
var incoming := Vector3.ZERO
var automatic := false
var landed := false
var _start := Vector3.ZERO
var _rise := Vector3.ZERO
var _across := Vector3.ZERO
var _end := Vector3.ZERO
var _deck := Vector3.ZERO
var _grip_ready := false
var _mantle_brace := false
var _balcony_tuck := false
var _web_tuck := false
var _balcony_hang_only := false
var _support: WeakRef
var _exclude: Array[RID] = []
var _fit := PhysicsShapeQueryParameters3D.new()
var _tuck_fit := PhysicsShapeQueryParameters3D.new()
var _collider: CollisionShape3D
var _standing_capsule: CapsuleShape3D
var _tucked_capsule := CapsuleShape3D.new()

func _init(character: CharacterBody3D, street: Street, pose: Hero, collider: CollisionShape3D) -> void:
	rider = character
	city = street
	hero = pose
	_collider = collider
	_standing_capsule = collider.shape
	_tucked_capsule.radius = _standing_capsule.radius
	_tucked_capsule.height = .91
	_exclude.append(rider.get_rid())
	_fit.shape = _standing_capsule
	_fit.collision_mask = 1
	_fit.exclude = _exclude
	_tuck_fit.shape = _tucked_capsule
	_tuck_fit.collision_mask = _fit.collision_mask
	_tuck_fit.exclude = _exclude
	_tuck_fit.margin = .009
	if street.full_city and FileAccess.file_exists(ESCAPES):load_contacts38()

var contacts_ready38:=false
func load_contacts38():
	if not contacts_ready38:
		contacts_ready38=true
		_load_escapes()
		if FileAccess.file_exists(Interactions.RAILS_FILE):
			_rails_by_owner = JSON.parse_string(FileAccess.get_file_as_string(Interactions.RAILS_FILE))

func reset() -> void:
	mode = Mode.NONE
	_web_tuck = false
	_balcony_tuck = false
	_balcony_hang_only = false
	_set_tuck(false)
	cooldown = 0.0
	_ledge_probe_pause = 0.0
	_ground_probe_pause = 0.0
	_ladder_probe_pause = 0.0
	exit_pose_time = 0.0
	landed = false

func tick(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	_ledge_probe_pause = maxf(0.0, _ledge_probe_pause - delta)
	_ground_probe_pause = maxf(0.0, _ground_probe_pause - delta)
	_ladder_probe_pause = maxf(0.0, _ladder_probe_pause - delta)
	exit_pose_time = maxf(0.0, exit_pose_time - delta)
	if mode == Mode.NONE and not _web_tuck and _collider.shape == _tucked_capsule and _fits(rider.global_position):
		_set_tuck(false)

func active() -> bool:
	return mode != Mode.NONE

func _hit(from: Vector3, to: Vector3) -> Dictionary:
	return city.hit(from, to, 1, _exclude)

func _top(point: Vector3, high: float, low: float) -> Dictionary:
	var at := Vector3(point.x, high, point.z)
	var hit := _hit(at, Vector3(point.x, low, point.z))
	if not hit.is_empty() and hit.normal.y >= .56:
		return hit
	return {}

func _kind(body: Object) -> String:
	if body == null or not is_instance_valid(body):
		return ""
	return str(body.get_meta("semantic_kind", ""))

func _fits(feet: Vector3) -> bool:
	_fit.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * .83)
	return rider.get_world_3d().direct_space_state.intersect_shape(_fit, 1).is_empty()

func _swept(from: Vector3, to: Vector3) -> bool:
	if from.distance_squared_to(to) < .0001:
		return true
	var transform := Transform3D(Basis.IDENTITY, from)
	return not rider.test_move(transform, to - from, null, .009)

func _tuck_swept(from: Vector3, to: Vector3) -> bool:
	_tuck_fit.transform = Transform3D(Basis.IDENTITY, from + Vector3.UP * .47)
	_tuck_fit.motion = to - from
	var state := rider.get_world_3d().direct_space_state
	if not state.intersect_shape(_tuck_fit, 1).is_empty():
		return false
	if from.distance_squared_to(to) < .0001:
		return true
	var travel := state.cast_motion(_tuck_fit)
	return not travel.is_empty() and travel[0] >= .999

func _set_tuck(enabled: bool) -> void:
	var shape := _tucked_capsule if enabled else _standing_capsule
	if _collider.shape != shape:
		_collider.shape = shape
		_collider.position.y = shape.height * .5 + .015

static func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / GRID), floori(at.z / GRID))

func _load_escapes() -> void:
	for record: Array in JSON.parse_string(FileAccess.get_file_as_string(ESCAPES)):
		var positions := PackedVector3Array()
		for p: Array in record[1]:
			positions.append(Vector3(p[0], p[1], p[2]))
		var heading: Array = record[2]
		var entry := {"id": record[0], "path": positions,
			"direction": Vector3(heading[0], heading[1], heading[2]).normalized()}
		var key := _cell(positions[0])
		if not _escape_grid.has(key):
			_escape_grid[key] = []
		_escape_grid[key].append(entry)

func ground_approach(intent: Vector3, speed: float, departure: bool, moving: bool) -> bool:
	if cooldown > 0.0 or _ground_probe_pause > 0.0:
		return departure and try_vault(intent, maxf(3.2, speed), true)
	_ground_probe_pause = .072
	if _try_balcony_exit(intent, speed):
		return true
	if departure and try_vault(intent, maxf(3.2, speed), true):
		return true
	return moving and (try_ladder(intent, speed) or try_vault(intent, speed))

func try_ladder(intent: Vector3, speed: float, airborne := false) -> bool:
	if cooldown > 0.0 or _ladder_probe_pause > 0.0:
		return false
	var at := rider.global_position
	var key := _cell(at)
	for z in range(key.y - 1, key.y + 2):
		for x in range(key.x - 1, key.x + 2):
			for entry: Dictionary in _escape_grid.get(Vector2i(x, z), []):
				var heading: Vector3 = entry.direction
				if heading.dot(intent) < .50:
					continue
				var points: PackedVector3Array = entry.path
				var start := points[0] - heading * .66
				var gap := start - at
				var lateral := heading.cross(Vector3.UP)
				var within_height := (at.y >= points[1].y - .85 and at.y <= points[2].y - .20) if airborne else absf(gap.y) <= .94
				if not within_height or absf(gap.dot(lateral)) > .54:
					continue
				if gap.dot(heading) > .98 or gap.dot(heading) < -.45:
					continue
				_ladder_probe_pause = .13
				if _begin_ladder(entry, heading, speed):
					return true
	return false

func _begin_ladder(entry: Dictionary, heading: Vector3, speed: float) -> bool:
	var points: PackedVector3Array = entry.path
	var at := rider.global_position
	var outer := Vector3.UP.cross(heading)
	var path := PackedVector3Array()
	var support: StaticBody3D
	for offset: Vector3 in [Vector3.ZERO, heading * .29, -outer * .14, -heading * .22, outer * .18]:
		var exit := points[3] + offset
		var deck := _top(exit, exit.y + .43, exit.y - .36)
		if deck.is_empty() or deck.collider.get_meta("semantic_id", "") != entry.id:
			continue
		var foot: Vector3 = deck.position + Vector3.UP * .054
		if not _fits(foot):
			continue
		path = _ladder_path(at, points, foot, heading)
		if not path.is_empty():
			support = deck.collider
			break
	if path.is_empty():
		return false
	_support = weakref(support)
	_route = path
	_route_lengths = PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		_route_lengths.append(_route_lengths[-1] + path[i - 1].distance_to(path[i]))
	facing = heading
	normal = -heading
	incoming = rider.velocity
	_ladder_rail = points[1] + Vector3.UP * .70
	var climb := hero.pick_motion("ladder", ["ladder_reach", "ladder_drive"],
		{"ladder_drive": smoothstep(2.0, 7.0, speed)}, false)
	_begin(Mode.LADDER, climb, maxf(1.10, _route_lengths[-1] / 2.25))
	_route_finish_clip = "ledge_press"
	return true

func _ladder_path(at: Vector3, points: PackedVector3Array, foot: Vector3, heading: Vector3) -> PackedVector3Array:
	var outer := Vector3.UP.cross(heading)
	var back := (points[3] - points[2]).slide(Vector3.UP).length() * .78 + .42
	for offset: Vector3 in [outer * .65 - heading * .28, outer * .89 - heading * .36, -heading * back]:
		var start := points[1] + offset
		start.y = maxf(at.y + .12, start.y)
		for lift: float in [.20, .48, .79]:
			var top := points[2] + offset
			top.y = maxf(top.y, foot.y + lift)
			var above := Vector3(foot.x, top.y, foot.z)
			var path := PackedVector3Array([at, start, top, above, foot])
			if _route_clear(path):
				return path
	return []

func _route_clear(path: PackedVector3Array) -> bool:
	for i in range(1, path.size()):
		if not _swept(path[i - 1], path[i]):
			return false
	return true

func ladder_grips() -> PackedVector3Array:
	var hand_height := rider.global_position.y + 1.28
	var forward_gap := .21
	var lateral := facing.cross(Vector3.UP)
	var targets := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		var mark := (hand_height - _ladder_rail.y + side * .125) / .27
		var reach := floorf(mark) + smoothstep(.52, .94, fposmod(mark, 1.0))
		var target := _ladder_rail + lateral * side * forward_gap
		target.y = _ladder_rail.y + reach * .27
		targets.append(target)
	return targets

func _route_position(progress: float) -> Vector3:
	var distance := _route_lengths[-1] * smoothstep(0.0, 1.0, progress)
	for i in range(1, _route.size()):
		if distance <= _route_lengths[i]:
			var segment := _route_lengths[i] - _route_lengths[i - 1]
			return _route[i - 1].lerp(_route[i], (distance - _route_lengths[i - 1]) / maxf(.001, segment))
	return _route[-1]

func try_vault(intent: Vector3, speed: float, departure := false, face: Dictionary = {}) -> bool:
	if cooldown > 0.0 or intent.is_zero_approx():
		return false
	var at := rider.global_position
	var stride := clampf(.74 + speed * .082, .74, 1.40)
	var wall := face
	if wall.is_empty():
		for height: float in [.24, .61, .13, 1.05]:
			var from := at + Vector3.UP * height
			wall = _hit(from, from + intent * stride)
			if not wall.is_empty() and absf(wall.normal.y) < .45:
				break
	if wall.is_empty() or absf(wall.normal.y) >= .45 or not wall.collider is StaticBody3D:
		return false
	var kind := _kind(wall.collider)
	var structure: bool = kind in ["building", "surface"]
	if departure and not structure:
		return false
	if kind not in LOW_PROPS and not structure:
		return false
	var toward := -Vector3(wall.normal.x, 0.0, wall.normal.z).normalized()
	if toward.dot(intent) < .49:
		return false
	# Small props often have beveled or perforated collision. Keep the
	# player's direction instead of following an individual triangle normal.
	if not structure:
		toward = intent
	var edge: Vector3 = wall.position
	var top := {}
	var min_height := .21 if structure else .14
	for inset in [.08, .21, .39, .59]:
		var sample := _top(edge + toward * inset, at.y + 2.85, at.y + min_height)
		if not sample.is_empty() and (sample.collider == wall.collider
				or (structure and _kind(sample.collider) in ["building", "surface"])):
			top = sample
			break
	if top.is_empty() and not structure:
		var record: Dictionary = city.semantics.get(str(wall.collider.get_meta("semantic_id", "")), {})
		if not record.is_empty():
			var prop_height := float(record.height_m)
			var upper_edge := float(record.center_m[1]) + prop_height * .5
			if prop_height <= 1.4 and upper_edge > at.y + min_height and upper_edge < at.y + 1.4:
				top = {"collider": wall.collider, "position": Vector3(edge.x, upper_edge, edge.z)}
	if top.is_empty():
		return false
	var height: float = top.position.y - at.y
	var tall := height > 1.38 or (structure and height > 1.12)
	if tall and try_ledge(wall.collider, edge, wall.normal, toward * speed, false, true):
		return true
	if height > 2.15 or (departure and tall):
		return false
	var path := PackedVector3Array()
	var landing := false
	for depth in [.72, 1.10, 1.58, 2.05, 2.62, 3.15]:
		var floor_hit := _top(edge + toward * depth, top.position.y + .16, at.y - .74)
		if floor_hit.is_empty() or floor_hit.position.y >= top.position.y - .19:
			continue
		path = _vault_path(at, floor_hit.position + Vector3.UP * .05, top.position.y, speed)
		if not path.is_empty():
			landing = true
			break
	var airborne_exit := not landing and structure and height <= 1.12
	if departure and not airborne_exit:
		return false
	if not landing and not airborne_exit:
		return try_ledge(wall.collider, edge, wall.normal, toward * speed, false, true)
	if airborne_exit:
		var destination := Vector3(edge.x, top.position.y + .24, edge.z) + toward * 1.10
		path = _vault_path(at, destination, top.position.y, speed)
		if path.is_empty():
			return false
	incoming = Vector3(rider.velocity.x, 0.0, rider.velocity.z)
	facing = toward
	normal = -toward
	_support = weakref(top.collider)
	_rise = path[0]
	_across = path[1]
	_end = path[2]
	var pool := ["vault_step", "vault_knee", "vault_speed", "vault_tuck"]
	if tall:
		pool = ["ledge_drive", "ledge_scramble", "vault_speed"]
	elif speed > 6.7 and height < 1.05 and _swept(_across, _across + Vector3.UP * .35):
		pool.append_array(["vault_flip", "vault_twist"])
	var sprint := smoothstep(2.0, 9.0, speed)
	var action := hero.pick_motion("vault", pool, {
		"vault_step": (1.0 - sprint) * 1.45, "vault_knee": height * .92,
		"vault_speed": sprint * 1.2, "vault_flip": sprint * .91, "vault_twist": sprint * .85,
		"vault_tuck": .66 + height * .25, "ledge_drive": speed * .1, "ledge_scramble": .55,
	}, false)
	_begin(Mode.EXIT if airborne_exit else Mode.VAULT, action,
		clampf((at.distance_to(_end) + height * .4) / maxf(3.9, speed * .8), .39, .88))
	return true

func _vault_path(at: Vector3, destination: Vector3, top: float, speed: float) -> PackedVector3Array:
	if not _fits(destination):
		return []
	var lift := .25 if speed > 7.4 and top - at.y < .93 else .18
	for extra: float in [lift, lift + .18, lift + .38]:
		var apex := maxf(destination.y, top + extra)
		var rise := Vector3(at.x, apex, at.z)
		var across := Vector3(destination.x, apex, destination.z)
		if _swept(at, rise) and _swept(rise, across) and _swept(across, destination):
			return PackedVector3Array([rise, across, destination])
	return []

func try_ledge(body: Object, contact: Vector3, surface_normal: Vector3, velocity: Vector3,
		from_swing: bool, from_ground := false) -> bool:
	if cooldown > 0.0 or not body is StaticBody3D:
		return false
	if _ledge_probe_pause > 0.0 or absf(surface_normal.y) > .42:
		return false
	var kind := _kind(body)
	if kind != "building" and kind != "surface" and kind not in LOW_PROPS:
		return false
	var outward := Vector3(surface_normal.x, 0.0, surface_normal.z).normalized()
	var force := -velocity.dot(outward)
	if not from_ground and (force < 1.25 or velocity.y < -26.0):
		return false
	_ledge_probe_pause = .09
	var at := rider.global_position
	var inward := -outward
	for inset: float in [.06, .18, .32, .52, .70]:
		var lip := _top(contact + inward * inset, at.y + (2.85 if from_ground else 2.58),
			at.y + (.62 if from_ground else .91))
		if lip.is_empty():
			continue
		var lip_kind := _kind(lip.collider)
		if lip.collider != body and not (kind in ["building", "surface"] and lip_kind in ["building", "surface"]):
			continue
		var edge := Vector3(contact.x, lip.position.y, contact.z)
		var deck := _find_deck(edge, outward, body, kind)
		if deck.is_empty():
			continue
		var hang := edge + outward * .44 - Vector3.UP * 1.63
		var stand: Vector3 = deck.position + Vector3.UP * .05
		if from_ground:
			hang = at
		var clearance := Vector3(hang.x, edge.y + .19, hang.z)
		var above := Vector3(stand.x, clearance.y, stand.z)
		if not _fits(stand) or (not from_ground and (not _fits(hang) or not _swept(at, hang))):
			continue
		if not _swept(hang, clearance) or not _swept(clearance, above) or not _swept(above, stand):
			continue
		normal = outward
		facing = inward
		ledge = edge
		incoming = velocity
		automatic = from_swing or from_ground
		_grip_ready = not from_ground
		_support = weakref(deck.collider)
		_deck = stand
		_rise = clearance
		_across = above
		_end = hang
		_balcony_hang_only = false
		if from_ground:
			_balcony_tuck = false
			_mantle()
			return true
		_balcony_tuck = false
		_begin_catch(force, velocity.y)
		return true
	return false

func try_wall_mantle(body: Object, contact: Vector3, outward: Vector3, velocity: Vector3) -> bool:
	if cooldown > 0.0 or not body is StaticBody3D or not contact.is_finite():
		return false
	if try_balcony(body, contact, velocity):
		return true
	var at := rider.global_position
	# Crawler feet can be close to the edge already. Check for a real deck
	# inside the lip and verify the full rise, cross and landing before taking over.
	for inset: float in [.78, 1.12, 1.55, 1.95]:
		var inner := contact - outward * inset
		var deck := _top(inner, at.y + 2.50, at.y - .18)
		if deck.is_empty() or not deck.collider is StaticBody3D:
			continue
		var kind := _kind(deck.collider)
		if deck.collider != body and kind not in ["building", "surface", "roof"]:
			continue
		var top: Vector3 = deck.position
		var room := _top(top - outward * .55, top.y + .12, top.y - .16)
		if room.is_empty():
			continue
		var outside := _top(contact + outward * .42, top.y + .12, top.y - .21)
		if not outside.is_empty():
			continue
		var stand := top + Vector3.UP * .055
		var route := _rail_route(at, stand, top.y, {}, {})
		if route.is_empty():
			continue
		normal = outward
		facing = -outward
		ledge = Vector3(contact.x, top.y, contact.z)
		incoming = velocity
		automatic = true
		_grip_ready = true
		_support = weakref(deck.collider)
		_deck = stand
		_rise = route.rise
		_across = route.across
		_balcony_tuck = route.tucked
		_balcony_hang_only = false
		_mantle()
		return true
	return false

static func _vector(data: Array) -> Vector3:
	return Vector3(data[0], data[1], data[2])

func _balcony_faces(body: Object) -> Array:
	if not body is StaticBody3D:
		return []
	var id: String = body.get_meta("semantic_id", "")
	if _balcony_faces_by_building.has(id):
		return _balcony_faces_by_building[id]
	var owner: String = city.semantics.get(id, {}).get("animation_owner", id)
	var contacts: Array = _rails_by_owner.get(owner, [])
	if contacts.is_empty():
		return []
	var faces: Array[Dictionary] = []
	for row: Array in contacts:
		var grip := _vector(row[1])
		var outward := _vector(row[2]).slide(Vector3.UP).normalized()
		var landing := _vector(row[4])
		var center := Vector3(grip.x, landing.y, grip.z)
		var setback := (center - landing).dot(outward)
		faces.append({"center": center, "outward": outward, "lateral": outward.cross(Vector3.UP),
			"half_width": float(row[3]) * .5, "depth": maxf(.56, setback * 1.85),
			"landing": landing, "label": str(row[0]).replace("_", " ").capitalize()})
	_balcony_faces_by_building[id] = faces
	return faces

func try_balcony(body: Object, contact: Vector3, velocity: Vector3) -> bool:
	if cooldown > 0.0 or velocity.slide(Vector3.UP).length_squared() < 2.4 * 2.4:
		return false
	var at := rider.global_position
	var candidates: Array[Dictionary] = []
	for face: Dictionary in _balcony_faces(body):
		var center: Vector3 = face.center
		var height := center.y - at.y
		if height < -1.20 or height > 2.58:
			continue
		var outward: Vector3 = face.outward
		var force := -velocity.dot(outward)
		if force < 2.4:
			continue
		var lateral: Vector3 = face.lateral
		var offset := (contact - center).dot(lateral)
		if absf(offset) > face.half_width + .38 or absf((contact - center).dot(outward)) > .92:
			continue
		var usable_width := maxf(0.0, face.half_width - .35)
		var edge := center + lateral * clampf(offset, -usable_width, usable_width)
		var distance := contact.distance_squared_to(edge) + absf(height - 1.20) * .68 - force * .018
		candidates.append({"edge": edge, "face": face, "score": distance, "force": force})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score < b.score)
	for candidate: Dictionary in candidates:
		if _catch_balcony(body, candidate, at, velocity):
			return true
	for candidate: Dictionary in candidates:
		var edge: Vector3 = candidate.edge
		var outward: Vector3 = candidate.face.outward
		var supported := _top(edge - outward * clampf(candidate.face.depth * .48, .34, .82), edge.y + .31, edge.y - .31)
		var hang := edge + outward * .49 - Vector3.UP * 1.49
		if not supported.is_empty() and supported.collider == body and _fits(hang) and _swept(at, hang):
			_start_balcony_catch(body, edge, outward, hang, velocity, candidate.force)
			_balcony_hang_only = true
			return true
	return false

func _catch_balcony(body: StaticBody3D, candidate: Dictionary, at: Vector3, velocity: Vector3) -> bool:
	var edge: Vector3 = candidate.edge
	var face: Dictionary = candidate.face
	var outward: Vector3 = face.outward
	var hang := edge + outward * .49 - Vector3.UP * 1.49
	var hanging := edge.y - at.y > .33
	if hanging and (not _fits(hang) or not _swept(at, hang)):
		return false
	var tangent: Vector3 = face.lateral
	for shift: float in [0.0, -.43, .43, -.86, .86, -1.25, 1.25]:
		var inner_edge := edge + tangent * shift
		if shift != 0.0 and absf((inner_edge - Vector3(face.center)).dot(tangent)) > face.half_width - .28:
			continue
		var mapped_setback := (inner_edge - Vector3(face.landing)).dot(outward)
		for inset: float in [mapped_setback, face.depth * .48, face.depth * .32, face.depth * .90]:
			var setback := clampf(inset, .27, 2.8)
			var deck := _top(inner_edge - outward * setback, edge.y + .31, edge.y - .31)
			if deck.is_empty() or deck.collider != body:
				continue
			var stand: Vector3 = deck.position + Vector3.UP * .05
			var route := _rail_route(hang if hanging else at, stand, edge.y, {}, {})
			if route.is_empty():
				continue
			_set_balcony_contact(body, Vector3(edge.x, deck.position.y, edge.z), outward, velocity)
			_balcony_tuck = route.tucked
			_deck = stand
			_rise = route.rise
			_across = route.across
			_grip_ready = hanging
			if hanging:
				_end = hang
				_begin_catch(candidate.force, velocity.y)
			else:
				_mantle()
			return true
	return false

func _start_balcony_catch(body: StaticBody3D, edge: Vector3, outward: Vector3, hang: Vector3,
		velocity: Vector3, force: float) -> void:
	_set_balcony_contact(body, edge, outward, velocity)
	_end = hang
	_begin_catch(force, velocity.y)

func _set_balcony_contact(body: StaticBody3D, edge: Vector3, outward: Vector3, velocity: Vector3) -> void:
	normal = outward
	facing = -outward
	ledge = edge
	incoming = velocity
	automatic = true
	_grip_ready = true
	_balcony_hang_only = false
	_balcony_tuck = false
	_support = weakref(body)

func _rail_route(start: Vector3, end: Vector3, deck_height: float,
		standing_rises: Dictionary[float, bool], tucked_rises: Dictionary[float, bool]) -> Dictionary:
	if not _fits(end):
		return {}
	for lift: float in [.10, .43, .71, .92, 1.10, 1.30, 1.52, 1.74]:
		var height := maxf(deck_height + lift, maxf(start.y, end.y))
		var rise := Vector3(start.x, height, start.z)
		var across := Vector3(end.x, height, end.z)
		if not standing_rises.has(height):
			standing_rises[height] = _swept(start, rise)
		if standing_rises[height] and _swept(rise, across) and _swept(across, end):
			return {"rise": rise, "across": across, "tucked": false}
		if not tucked_rises.has(height):
			tucked_rises[height] = _tuck_swept(start, rise)
		if tucked_rises[height] and _tuck_swept(rise, across) and _tuck_swept(across, end):
			return {"rise": rise, "across": across, "tucked": true}
	return {}

func _try_balcony_exit(intent: Vector3, speed: float) -> bool:
	if intent.is_zero_approx():
		return false
	var at := rider.global_position
	var support := _top(at, at.y + .15, at.y - .26)
	if support.is_empty():
		# The capsule can still be supported at a lip after the center ray moves past it.
		for setback: float in [.16, .28]:
			support = _top(at - intent * setback, at.y + .15, at.y - .26)
			if not support.is_empty():
				break
	if support.is_empty():
		return false
	var reach := clampf(.62 + speed * .074, .75, 1.32)
	var closest := reach
	var selected := {}
	var crossing := Vector3.ZERO
	for face: Dictionary in _balcony_faces(support.collider):
		var center: Vector3 = face.center
		var outward: Vector3 = face.outward
		var aim := outward.dot(intent)
		if aim < .46 or absf(center.y - at.y) > .37:
			continue
		var setback := (center - at).dot(outward)
		if setback < .10 or setback > face.depth + .18:
			continue
		var distance := setback / aim
		var edge := at + intent * distance
		if distance >= closest or absf((edge - center).dot(face.lateral)) > face.half_width + .13:
			continue
		closest = distance
		crossing = edge
		selected = face
	if selected.is_empty() or _swept(at, crossing + intent * .34):
		return false
	# Standing contact can leave the capsule fractionally inside a thin deck.
	# Start the clearance sweep just above that supporting face.
	var start := at
	start.y = maxf(at.y, float(support.position.y) + .032)
	# Candidate exits share the vertical leg. Sweep it only once per height.
	var standing_rises: Dictionary[float, bool] = {}
	var tucked_rises: Dictionary[float, bool] = {}
	for reach_out: float in [.91, 1.24, .67]:
		var outside := crossing + intent * reach_out
		outside.y = start.y + .20
		var route := _rail_route(start, outside, start.y, standing_rises, tucked_rises)
		if route.is_empty():
			continue
		incoming = rider.velocity.slide(Vector3.UP)
		normal = selected.outward
		facing = intent
		_support = weakref(support.collider)
		_rise = route.rise
		_across = route.across
		_end = outside
		if route.tucked:
			_set_tuck(true)
		var pace := smoothstep(2.0, 8.5, speed)
		var motion := hero.pick_motion("balcony_exit", ["vault_tuck", "vault_knee", "vault_speed"], {
			"vault_tuck": 1.0 if route.tucked else .48, "vault_knee": (1.0 - pace) * .95,
			"vault_speed": .32 + pace * 1.10,
		}, false)
		_begin(Mode.EXIT, motion, lerpf(.61, .39, pace))
		return true
	return false

func _begin_catch(force: float, rising: float) -> void:
	var grab := hero.pick_motion("ledge_catch", ["ledge_catch", "ledge_reach"],
		{"ledge_catch": maxf(0.0, force) * .08, "ledge_reach": .58 + maxf(0.0, rising) * .09}, false)
	_begin(Mode.CATCH, grab, lerpf(.29, .17, smoothstep(2.0, 23.0, force)))

func _find_deck(edge: Vector3, outward: Vector3, body: Object, kind: String) -> Dictionary:
	var tangent := outward.cross(Vector3.UP)
	for inset: float in [.70, 1.02, .52, 1.29]:
		var inner := edge - outward * inset
		var deck := _top(inner, edge.y + .09, edge.y - 1.08)
		if deck.is_empty() or (kind not in ["building", "surface"] and deck.collider != body):
			continue
		var point: Vector3 = deck.position
		var left := _top(point - tangent * .18, point.y + .12, point.y - .18)
		var right := _top(point + tangent * .18, point.y + .12, point.y - .18)
		if not left.is_empty() and not right.is_empty() and _fits(point + Vector3.UP * .05):
			return deck
	return {}

# Scan once for both web actions. Off-center rays catch thin rails, rooftop
# edges and street fixtures without requiring pixel-perfect crosshair aim.
func scan_web_surfaces(origin: Vector3, heading: Vector3, right: Vector3, reach: float) -> Array[Dictionary]:
	var up := right.cross(heading).normalized()
	var samples: Array[Dictionary] = []
	for spread: Vector2 in [Vector2.ZERO, Vector2(-.075, 0), Vector2(.075, 0), Vector2(0, .085),
			Vector2(0, -.085), Vector2(-.18, .09), Vector2(.18, .09), Vector2(-.18, -.10),
			Vector2(.18, -.10), Vector2(0, .20), Vector2(0, -.21), Vector2(-.25, 0), Vector2(.25, 0)]:
		var ray := (heading + right * spread.x + up * spread.y).normalized()
		var hit := _hit(origin, origin + ray * reach)
		if hit.is_empty():
			continue
		var point: Vector3 = hit.position
		if samples.any(func(other: Dictionary) -> bool:
				return other.collider == hit.collider and point.distance_squared_to(other.position) < .72):
			continue
		hit.aim = ray
		samples.append(hit)
	return samples

func point_launch_targets(origin: Vector3, heading: Vector3, samples: Array[Dictionary], reach: float) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	var probes42:Dictionary={}
	for hit: Dictionary in samples:
		if rider.global_position.distance_squared_to(hit.position) > (reach + 10.0) ** 2:
			continue
		var target := _point_launch_target(hit, hit.aim,probes42)
		if target.is_empty():
			continue
		var point: Vector3 = target.point
		var range_squared := rider.global_position.distance_squared_to(point)
		if range_squared < 1.50 ** 2 or range_squared > reach ** 2:
			continue
		if targets.any(func(other: Dictionary) -> bool: return point.distance_squared_to(other.point) < 1.35):
			continue
		var bearing := (point - origin).normalized().dot(heading)
		if bearing < .925:
			continue
		target.score = (1.0 - bearing) * 74.0 + sqrt(range_squared) * .004
		targets.append(target)
	targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score < b.score)
	var reachable: Array[Dictionary] = []
	for target in targets:
		if target.has("probed_path") or not point_launch_path(target).is_empty():
			target.erase("probed_path")
			reachable.append(target)
			if reachable.size() == 3:
				break
	return reachable

func _facing_balcony(body: Object, point: Vector3, heading: Vector3) -> Dictionary:
	var best_face: Dictionary = {}
	var best_cost := INF
	var flat42:=heading.slide(Vector3.UP).normalized()
	for face: Dictionary in _balcony_faces(body):
		var offset: Vector3 = point - face.center
		var depth: float = offset.dot(face.outward)
		if offset.y < -1.02 or offset.y > 1.69 or depth > .73 or depth < -float(face.depth) - .12:
			continue
		var lateral: float = offset.dot(face.lateral)
		if absf(lateral) > face.half_width + .15:
			continue
		var approach := flat42.dot(face.outward)
		# A descending approach can see the top of a rail from the deck side.
		if approach > -.47 and heading.y > -.40:
			continue
		var height := minf(absf(offset.y), absf(offset.y - .92))
		var cost := height + absf(depth) * .32 + (1.0 + approach) * (1.0 if heading.y < -.40 else 2.65)
		if cost < best_cost:
			best_cost = cost
			best_face = face.duplicate()
			best_face.edge = Vector3(face.center) + Vector3(face.lateral) * clampf(lateral,
				-maxf(0.0, face.half_width - .38), maxf(0.0, face.half_width - .38))
	return best_face

func zip_rail_label(hit: Dictionary, heading: Vector3) -> String:
	var face:Dictionary = hit.face42 if hit.has("face42") and hit.aim==heading else _facing_balcony(hit.collider, hit.position, heading)
	if face.is_empty():
		return ""
	var offset := Vector3(hit.position) - Vector3(face.edge)
	return face.label if absf(offset.dot(face.outward)) < .55 and offset.y >= -.37 else ""

func balcony_impact_normal(body: Object, contact: Vector3, from: Vector3, velocity: Vector3) -> Vector3:
	if cooldown > 0.0 or velocity.length_squared() < 2.4 * 2.4:
		return Vector3.ZERO
	var face := _facing_balcony(body, contact, velocity.normalized())
	if face.is_empty() or absf(float(face.center.y) - from.y) > 2.58:
		return Vector3.ZERO
	var outward: Vector3 = face.outward
	return outward if velocity.dot(outward) < -2.4 else Vector3.ZERO

func _point_launch_target(hit: Dictionary, heading: Vector3,probes42:Dictionary) -> Dictionary:
	var body: Object = hit.collider
	if body.get_meta("rideable_vehicle", false):
		return {}
	var kind := _kind(body)
	var point: Vector3 = hit.position
	var outward := Vector3(hit.normal).slide(Vector3.UP).normalized()
	var best_face := _facing_balcony(body, point, heading)
	hit.face42=best_face
	if not best_face.is_empty():
		# A clamped endpoint can be selected by several rays. Cache only for
		# this synchronous scan. Store the unscored result before ranking it.
		var group42:Dictionary=probes42.get_or_add(body,{})
		var faces42:Dictionary=group42.get_or_add(best_face.center,{})
		var at42:Dictionary=faces42.get_or_add(best_face.edge,{})
		var by_axis42:Dictionary=at42.get_or_add(best_face.outward,{})
		var by_width42:Dictionary=by_axis42.get_or_add(best_face.half_width,{})
		if not by_width42.has(best_face.label):
			by_width42[best_face.label]=_balcony_point(best_face,body)
		return by_width42[best_face.label].duplicate()

	var roof := bool(body.get_meta("roof", false))
	var building := kind == "building" or bool(body.get_meta("web_surface", false))
	if not roof and not building and kind not in LOW_PROPS and kind not in ["balcony", "fire_escape"]:
		return {}
	var title := "Ledge" if roof or building else kind.replace("loose_", "").replace("_", " ").capitalize()
	if hit.normal.y >= .56:
		var incoming := heading.slide(Vector3.UP).normalized()
		if incoming.is_zero_approx():
			incoming = rider.facing
		for side: Vector3 in [-incoming, incoming]:
			var outer := _top(point + side * .72, point.y + .20, point.y - .48)
			if outer.is_empty():
				return _point_record(point + side * .28, hit, side, title, .60)
		# An aerial ray may land inside a broad roof. The roof itself can
		# support a deliberate drop if the straight approach and stance clear.
		if heading.y < -.30 and _fits(point + Vector3.UP * .055):
			return _point_record(point, hit, -incoming, "Rooftop" if roof or building else title, .60)
		return {}
	if outward.is_zero_approx():
		return {}
	for setback: float in [.64, .95, .44]:
		# Sample the nearby lip first. A long downward probe can otherwise
		# select the ceiling of an arcade instead of the ledge below it.
		var deck := _top(point - outward * setback, point.y + 1.45, point.y + .02)
		if deck.is_empty() or deck.collider != body:
			deck = _top(point - outward * setback, point.y + 8., point.y + .02)
		if deck.is_empty() or (deck.collider != body and not deck.collider.get_meta("roof", false)):
			continue
		var top: Vector3 = deck.position
		var outside := _top(top + outward * (setback + .57), top.y + .22, top.y - .54)
		if outside.is_empty() and _fits(top + Vector3.UP * .055):
			return _point_record(Vector3(point.x, top.y, point.z), deck, outward, title, .82)
	return {}

func _balcony_point(face: Dictionary, body: StaticBody3D) -> Dictionary:
	var lip: Vector3 = face.edge
	var outward: Vector3 = face.outward
	var lateral: Vector3 = face.lateral
	# Sample the actual front bar or exposed concrete lip. A deep deck hit is
	# unsuitable: the rider would have to vault the railing again on exit.
	var ledges: Array[Dictionary] = []
	for shift: float in [0.0, .22, -.22]:
		var across := lip + lateral * shift
		if absf((across - Vector3(face.center)).dot(lateral)) > float(face.half_width) - .13:
			continue
		for inset: float in [0.0, .055, -.055, .11, -.11, .17, .23]:
			var sample := across - outward * inset
			var contact := _top(sample, lip.y + 1.68, lip.y - .17)
			if contact.is_empty() or contact.collider != body:
				continue
			var top: Vector3 = contact.position
			var outside := _top(top + outward * .31, top.y + .12, top.y - .24)
			if not outside.is_empty() and outside.collider == body:
				continue
			var score := absf(shift) + absf(inset) - .75 * smoothstep(.24, .68, top.y - lip.y)
			ledges.append({"contact": contact, "score": score})
	ledges.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score < b.score)
	for candidate in ledges:
		var contact: Dictionary = candidate.contact
		var top: Vector3 = contact.position
		var target := _point_record(top, contact, outward, face.label, .70)
		for offset: float in [0.0, .16, .32, .44]:
			var feet := top + outward * offset + Vector3.UP * .055
			if not _tuck_swept(feet, feet + outward * .54 + Vector3.UP * .18):
				continue
			target.stand = feet
			var path := point_launch_path(target)
			if not path.is_empty():
				target.probed_path = path
				return target
	return {}

func _point_record(edge: Vector3, deck: Dictionary, outward: Vector3, title: String, height: float) -> Dictionary:
	var stand := Vector3(deck.position) + Vector3.UP * .055
	return {"point": stand, "edge": edge + Vector3.UP * .08, "stand": stand,
		"outward": outward, "label": title, "over": height, "body": weakref(deck.collider)}

func point_support_valid(target: Dictionary) -> bool:
	var support: Object = target.body.get_ref()
	if not is_instance_valid(support):
		return false
	var stand: Vector3 = target.point
	var floor := _top(stand, stand.y + .14, stand.y - .18)
	return not floor.is_empty() and floor.collider == support and absf(stand.y - float(floor.position.y)) < .11

# Long point-launch probes can cross several city tiles. A single diagonal
# capsule cast makes the physics broad phase visit the whole bounding box.
# Reject a solid obstruction through the middle of the capsule first, then
# cover the same path in contiguous short sweeps. Keep the original sweep
# for local contacts and ambiguous grazes. Never reuse a prior frame's hit.
func _approach_clear(from: Vector3, to: Vector3, tucked := false) -> bool:
	var distance := from.distance_to(to)
	# A descending path can immediately cross the roof beneath the feet
	# even when the chest ray clears the ledge. Probe inside the capsule.
	if to.y < from.y and distance > 1.5:
		var heel := Vector3.UP * .026
		if not _hit(from + heel, to + heel).is_empty():
			return false
	if distance <= 2.5:
		return _tuck_swept(from, to) if tucked else _swept(from, to)
	var center := Vector3.UP * .47 if tucked else _collider.position
	var hit := _hit(from + center, to + center)
	if not hit.is_empty():
		var contact: Vector3 = hit.position
		if contact.distance_squared_to(from + center) > 1. and contact.distance_squared_to(to + center) > 1.:
			return false
	# Long Godot test_move casts and casts ending exactly on a segment
	# boundary can disagree at grazing contacts. Confirm clear standing
	# paths on a second partition and resolve ambiguity with the full cast.
	if tucked:
		return _probe_segments(from, to, ceili(distance / 8.), true)
	var clear := _probe_segments(from, to, ceili(distance / 2.5), false)
	if clear and distance > 12. and not _probe_segments(from, to, ceili(distance / 8.), false):
		return _swept(from, to)
	return clear

func _probe_segments(from: Vector3, to: Vector3, segments: int, tucked: bool) -> bool:
	var last := from
	for i in range(1, segments + 1):
		var next := to if i == segments else from.lerp(to, float(i) / segments)
		if tucked:
			if not _tuck_swept(last, next):
				return _tuck_swept(from, to)
		elif not _swept(last, next):
			return false
		last = next
	return true

func point_launch_path(target: Dictionary) -> Dictionary:
	var from := rider.global_position
	var stand: Vector3 = target.stand
	var edge: Vector3 = target.edge
	var outward: Vector3 = target.outward
	if target.label in ["Balcony", "Fire Escape", "Terrace"]:
		var shelf := stand + Vector3.UP * .20
		var outside := shelf + outward * .70
		if not _tuck_swept(shelf, stand):return {}
		if from.y > shelf.y + .32 and _approach_clear(from, shelf, true):
			return {"in": PackedVector3Array([from, shelf, stand]), "tucked": true}
		if not _tuck_swept(outside, shelf):
			return {}
		if _approach_clear(from, outside, true):
			return {"in": PackedVector3Array([from, outside, shelf, stand]), "tucked": true}
		var gate := outside + outward * .52
		gate.y = clampf(from.y, stand.y - 2.1, shelf.y)
		if _approach_clear(from, gate, true) and _tuck_swept(gate, outside):
			return {"in": PackedVector3Array([from, gate, outside, shelf, stand]), "tucked": true}
		return {}
	if not _fits(stand):
		return {}

	var overhead := Vector3.UP * float(target.over)
	var above := stand + overhead
	var approach := edge + outward * .86 + overhead
	if not _fits(above) or not _swept(above, stand):
		var tucked := stand + Vector3.UP * .23
		if _approach_clear(from, approach, true) and _tuck_swept(approach,tucked) and _tuck_swept(tucked,stand):
			return {"in": PackedVector3Array([from,approach,tucked,stand]),"tucked":true}
		return {}
	# Skip the outside waypoint if an elevated approach already clears the lip.
	if from.y >= above.y and _approach_clear(from, above):
		return {"in": PackedVector3Array([from, above, stand])}
	if not _swept(approach, above):
		return {}
	if _approach_clear(from, approach):
		return {"in": PackedVector3Array([from, approach, above, stand])}
	var lower := edge + outward * 1.65 + overhead
	if _approach_clear(from, lower) and _swept(lower, approach):
		return {"in": PackedVector3Array([from, lower, approach, above, stand])}
	return {}

# Test the standing body even while the rider is compressed on a rail.
# Sweeping the initial arc also catches a slab beyond the first metre.
func spring_clear(feet: Vector3, velocity: Vector3, gravity: float) -> bool:
	var state := rider.get_world_3d().direct_space_state
	var last := feet
	for t: float in [.055, .13, .23, .34]:
		var next := feet + velocity * t - Vector3.UP * (.5 * gravity * t * t)
		_fit.transform = Transform3D(Basis.IDENTITY, last + Vector3.UP * .83)
		if not state.intersect_shape(_fit, 1).is_empty():
			return false
		_fit.motion = next - last
		var travel := state.cast_motion(_fit)
		_fit.motion = Vector3.ZERO
		if travel.is_empty() or travel[0] < .999:
			return false
		last = next
	return true

func hurdle_clear(from: Vector3, apex: Vector3, to: Vector3) -> bool:
	return _tuck_swept(from, apex) and _tuck_swept(apex, to) and _fits(to)

func soften_point_path(points: PackedVector3Array, tucked: bool) -> PackedVector3Array:
	var route := PackedVector3Array([points[0]])
	for i in range(1, points.size() - 1):
		var corner := points[i]
		var radius := minf(.66, minf(corner.distance_to(points[i - 1]), corner.distance_to(points[i + 1])) * .32)
		var before := corner.move_toward(points[i - 1], radius)
		var after := corner.move_toward(points[i + 1], radius)
		var middle := before.lerp(corner, .50).lerp(corner.lerp(after, .50), .50)
		var clear := _tuck_swept(before, middle) and _tuck_swept(middle, after) if tucked else (
			_swept(before, middle) and _swept(middle, after))
		if clear:
			route.append_array(PackedVector3Array([before, middle, after]))
		else:
			route.append(corner)
	route.append(points[-1])
	return route

func swing_tuck_clear(motion: Vector3) -> bool:
	return _tuck_swept(rider.global_position, rider.global_position + motion)

func set_web_tuck(enabled: bool) -> void:
	if _web_tuck == enabled:
		return
	_web_tuck = enabled
	if enabled or _fits(rider.global_position):
		_set_tuck(enabled)

func _begin(which: Mode, motion: String, seconds: float) -> void:
	mode = which
	clip = motion
	duration = seconds
	elapsed = 0.0
	landed = false
	_start = rider.global_position
	rider.velocity = Vector3.ZERO
	hero.play_motion(motion, 1.0, true)

func _mantle() -> void:
	var speed := Vector2(incoming.x, incoming.z).length()
	var step_up := ledge.y - _deck.y
	var rise := ledge.y - rider.global_position.y
	var pool := ["ledge_press", "ledge_step", "ledge_drive"]
	if _grip_ready:
		pool.append_array(["ledge_climb", "ledge_brace"])
	elif rise > 1.05:
		pool.append("ledge_scramble")
	var action := hero.pick_motion("mantle", pool, {
		"ledge_press": .70 - speed * .035, "ledge_climb": .85 - speed * .055,
		"ledge_drive": smoothstep(2.0, 11.0, speed) * .95,
		"ledge_step": step_up * .66 + smoothstep(.70, 2.35, rise) * .45,
		"ledge_scramble": .46 + speed * .043, "ledge_brace": .42 + step_up * .24,
	}, false)
	if _balcony_tuck:
		action = "ledge_brace"
		_set_tuck(true)
	var seconds := lerpf(.88, .53, smoothstep(1.0, 20.0, speed))
	if action == "ledge_climb":
		seconds += .23
	_end = _deck
	_mantle_brace = action == "ledge_brace"
	_begin(Mode.MANTLE, action, seconds * .76)

func _finish(velocity: Vector3, on_floor: bool) -> void:
	mode = Mode.NONE
	_balcony_tuck = false
	_balcony_hang_only = false
	if _collider.shape == _tucked_capsule and _fits(rider.global_position):
		_set_tuck(false)
	cooldown = .25
	landed = on_floor
	rider.velocity = velocity

func step(delta: float, forward: float, jump: bool, swing: bool) -> void:
	elapsed += delta
	var support: Node3D = _support.get_ref() if _support != null else null
	if not is_instance_valid(support) or not support.is_inside_tree():
		_finish(Vector3.DOWN * 2.0, false)
		return
	if mode == Mode.HANG:
		if forward < -.2 or jump:
			exit_clip = "ledge_push" if jump else "ledge_drop"
			exit_caption = "Wall jump" if jump else "Drop"
			exit_pose_time = .30
			var push := clampf(incoming.length() * .38, 4.0, 13.0) if jump else 2.2
			_finish(normal * push + Vector3.UP * (7.2 if jump else -1.6), false)
		elif not _balcony_hang_only and elapsed > .16 and (forward > .16 or swing or automatic):
			_mantle()
		return
	var progress := clampf(elapsed / duration, 0.0, 1.0)
	if mode == Mode.MANTLE and _mantle_brace and progress > .31 and clip == "ledge_brace":
		clip = "ledge_press"
		hero.play_motion(clip, 1.0, true)
	var destination := _start.lerp(_end, smoothstep(0.0, 1.0, progress))
	if mode == Mode.LADDER:
		destination = _route_position(progress)
		if progress > .69 and not _route_finish_clip.is_empty():
			clip = _route_finish_clip
			hero.play_motion(clip, 1.0, true)
			_route_finish_clip = ""
	elif mode != Mode.CATCH:
		var peak := .52 if mode == Mode.MANTLE else .32
		if progress < peak:
			destination = _start.lerp(_rise, smoothstep(0.0, peak, progress))
		elif progress < .81:
			destination = _rise.lerp(_across, smoothstep(peak, .81, progress))
		else:
			destination = _across.lerp(_end, smoothstep(.81, 1.0, progress))
	var motion := destination - rider.global_position
	if motion.length_squared() > .000001:
		var hit := rider.move_and_collide(motion, false, .009)
		if hit and rider.global_position.distance_to(destination) > .055:
			_finish(Vector3.DOWN * 1.8, hit.get_normal().y > .56)
			return
	if progress < 1.0:
		return
	if mode == Mode.CATCH:
		_begin(Mode.HANG, "ledge_hang", 1.0)
	elif mode == Mode.EXIT:
		exit_clip = "vault_knee"
		exit_caption = "Vault"
		exit_pose_time = .20
		_finish(facing * clampf(incoming.length(), 3.5, 17.0) + Vector3.UP * 2.0, false)
	elif mode == Mode.VAULT:
		_finish(facing * maxf(1.55, incoming.length() * .93), true)
	else:
		var pace := clampf(incoming.slide(Vector3.UP).length() * .56, 1.8, 4.5)
		_finish(facing * (pace if forward > .16 else 0.0), true)

func phase() -> float:
	if mode == Mode.HANG:
		return -1.0
	var progress := clampf(elapsed / maxf(duration, .01), 0.0, 1.0)
	if mode == Mode.LADDER:
		return remap(progress, 0.0, .69, 0.0, 1.0) if not _route_finish_clip.is_empty() else remap(progress, .69, 1.0, 0.0, 1.0)
	if mode == Mode.MANTLE and _mantle_brace:
		return remap(progress, 0.0, .31, 0.0, 1.0) if clip == "ledge_brace" else remap(progress, .31, 1.0, 0.0, 1.0)
	return progress

func grip_weight() -> float:
	if mode == Mode.MANTLE and not _grip_ready:
		return smoothstep(.10, .29, phase()) * (1.0 - smoothstep(.40, .76, phase()))
	match mode:
		Mode.CATCH: return smoothstep(.2, .96, phase())
		Mode.HANG: return 1.0
		Mode.MANTLE: return 1.0 - smoothstep(.23, .71, phase())
	return 0.0
