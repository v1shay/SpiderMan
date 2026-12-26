extends RefCounted
## Animation affordances live independently of streamed art and collision nodes.
## The public API returns world-space values, never references to scene objects.
const FILE := "res://assets/city_stream/animation-map.json"
const RAILS_FILE := "res://assets/city_stream/traversal-rails.json"
const STEP := 24.0
const ACTIONS := {
	"swing_bar":["pole_swing"],
	"trunk":["climb","brace","push_off"], "fork":["climb","perch","web_anchor"],
	"balcony":["climb","hang","shimmy"], "juliet_rail":["climb","hang"],
	"fire_escape":["climb","hang","shimmy"], "terrace":["climb","hang","shimmy"],
	"wall":["wall_run","climb","push_off"], "roof":["land","crouch","launch"],
	"seat":["sit","vault"], "lamp":["perch","web_anchor"], "pole":["climb","pivot"],
	"crate":["vault","step_up"], "carry":["grab","carry","set_down"],
	"planter":["step_over","dodge"], "bin":["vault","dodge"], "hydrant":["step_over","dodge"],
	"vehicle":["vault","perch"], "barrier":["vault","balance"], "rock":["step","perch"],
	"crane":["balance","perch","web_anchor"], "tank":["perch","web_anchor"],
	"equipment":["vault","perch"], "boat":["board","balance"], "pavement":["stride","slide"],
	"street_sign":["look_at","duck"], "display":["look_at","window_shop"],
	"awning":["duck","look_at"], "lantern":["look_at"], "mural":["look_at","pose"],
	"marquee":["look_at","pose"], "illustration":["look_at"], "sign":["read","look_at"],
	"artwork":["look_at","pose"], "support":["inspect"], "garden":["step","pause"], "detail":["look_at"],
}
var _grid := {}
var _owners := {}
var _points := {}
var _aliases := {}
var _offsets := {}
var _initial := {}
var _patch_of := {}

static func vec(a: Array) -> Vector3:
	return Vector3(a[0],a[1],a[2])

static func cell(p: Vector3) -> Vector3i:
	return Vector3i((p / STEP).floor())

func load_map(semantics: Dictionary) -> void:
	var text := FileAccess.get_file_as_string(FILE) if FileAccess.file_exists(FILE) else (
		FileAccess.get_file_as_bytes(FILE + ".gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	var data: Dictionary = JSON.parse_string(text)
	assert(data.version==1)
	_grid.clear()
	_owners.clear()
	_points.clear()
	_offsets.clear()
	_initial.clear()
	_aliases = data.aliases
	_patch_of.clear()
	for patch in data.roof_patches:
		_owners[patch] = data.roof_patches[patch]
		for id in _owners[patch]:
			_patch_of[id] = patch
	for owner: String in data.targets:
		var ids: Array[String] = []
		for row: Array in data.targets[owner]:
			var id := owner+"#"+str(row[0])
			var p := vec(row[2])
			_points[id] = [owner,row[1],p,vec(row[3]),row[4],row[5],row[6]]
			_grid.get_or_add(cell(p),[]).append(id)
			ids.append(id)
		_owners[owner] = ids
		if "carry" in semantics[owner].actions:
			_initial[owner] = _points[owner+"#carry-0"][2]
			relocate(owner,vec(semantics[owner].center_m))

func relocate(owner: String, center: Vector3) -> void:
	if not _initial.has(owner):
		return
	var old: Vector3 = _offsets.get(owner,Vector3.ZERO)
	var offset: Vector3 = center-_initial[owner]
	for id in _owners[owner]:
		var p: Vector3 = _points[id][2]
		if cell(p+old)!=cell(p+offset):
			_grid[cell(p+old)].erase(id)
			_grid.get_or_add(cell(p+offset),[]).append(id)
	_offsets[owner] = offset

func get_target(id: String) -> Dictionary:
	if not _points.has(id):
		return {}
	var row: Array = _points[id]
	var delta: Vector3 = _offsets.get(row[0],Vector3.ZERO)
	var actions: Array = ACTIONS[row[1]].duplicate()
	var target := {"id":id, "owner":row[0], "feature":row[1], "point":row[2]+delta,
		"normal":row[3], "span_m":row[4], "actions":actions, "approach_clear":row[6]}
	if _patch_of.has(id):
		target.roof_patch = _patch_of[id]
	if row[5]!=null:
		target.landing = vec(row[5])+delta
		actions.append_array(["mantle","land"])
	return target

func for_object(id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in _owners.get(_aliases.get(id,id),[]):
		result.append(get_target(key))
	return result

## Use Euclidean distance, including height, so a street query ignores higher floors.
func nearby(at: Vector3, radius: float, action := "", include_blocked := false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if radius<0 or not is_finite(radius) or not at.is_finite():
		return result
	var a := cell(at-Vector3.ONE*radius)
	var b := cell(at+Vector3.ONE*radius)
	var cells: Array = []
	if float(b.x-a.x+1)*(b.y-a.y+1)*(b.z-a.z+1)>_grid.size():
		cells = _grid.keys()
	else:
		for x in range(a.x,b.x+1):
			for y in range(a.y,b.y+1):
				for z in range(a.z,b.z+1):
					cells.append(Vector3i(x,y,z))
	for key in cells:
		for id in _grid.get(key,[]):
			var row: Array = _points[id]
			if not include_blocked and not row[6]:
				continue
			var p: Vector3 = row[2]+_offsets.get(row[0],Vector3.ZERO)
			if p.distance_squared_to(at)>radius*radius:
				continue
			var t := get_target(id)
			if action.is_empty() or action in t.actions:
				t.distance_m = p.distance_to(at)
				result.append(t)
	result.sort_custom(func(x,y): return x.distance_m<y.distance_m)
	return result

func add_bar(id: String, point: Vector3, axis: Vector3, span: float) -> bool:
	var key := id + "#swing_bar"
	if id.is_empty() or _points.has(key) or not point.is_finite() or not axis.is_finite():
		return false
	if not is_finite(span) or span < 1.4 or axis.is_zero_approx() or absf(axis.normalized().y) > .01:
		return false
	_points[key] = [id, "swing_bar", point, axis.slide(Vector3.UP).normalized(), span, null, true]
	_grid.get_or_add(cell(point), []).append(key)
	_owners.get_or_add(id, []).append(key)
	return true

func is_empty() -> bool:
	return _points.is_empty()
