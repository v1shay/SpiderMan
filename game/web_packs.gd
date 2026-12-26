extends Node

signal request_finished(pack: String)

const MANIFEST := "res://web-packs.json"
const LOAD_SLICE_US := 1_700

# Retain prepared dependencies until their owning scene has taken references.
class PreloadBatch:
	var resources: Array[Resource] = []
	var cursor := 0

	func step(paths: Array, indices: Array, slice_us := LOAD_SLICE_US) -> void:
		var deadline := Time.get_ticks_usec() + slice_us
		while cursor < indices.size():
			var asset := ResourceLoader.load(paths[int(indices[cursor])])
			if asset:
				resources.append(asset)
			cursor += 1
			if Time.get_ticks_usec() >= deadline:
				break

	func clear() -> void:
		resources.clear()
		cursor = 0

var visual_slice_us := LOAD_SLICE_US
var _next_visual_frame := 0
var _target_rate := 60
var _submission := .0
var loading_cover := false
var light_start := false
var phone := false
var defer_detail := false
var region_latency := .45
var menu_open := false
var _sizes: Dictionary[String,int] = {}
var groups: Dictionary = {}
var stream_resources: Array = []
var _stream_preload: Dictionary = {}
var _browser: JavaScriptObject
var _inflight: Dictionary[String, JavaScriptObject] = {}
var _mounted: Dictionary[String, bool] = {}
var _staged: Array[Array] = []
var _retry_after: Dictionary[String, int] = {}
var _next_asset_mount := 0
var _mount_frame := -1

func _ready() -> void:
	groups = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	stream_resources = groups.get("stream_resources", [])
	_stream_preload = groups.get("stream_preload", {})
	_browser = JavaScriptBridge.get_interface("window")
	phone = OS.has_feature("ios") or _browser != null and _browser.smv2Phone == true
	light_start = phone or _browser != null and _browser.smv2LightStart == true
	defer_detail = phone or _browser != null and _browser.smv2DeferDetail == true
	if phone or (light_start and str(_browser.smv2Mode) == "poly"):
		groups.merge(groups.get("light_districts", {}), true)

func _process(_dt: float) -> void:
	if not _staged.is_empty():
		if not reserve_stream_slice():
			return
		var pending: Array = _staged.pop_front()
		_finish(pending[0], pending[1], true)
	elif _browser and _browser.smv2PackReady and reserve_stream_slice():
		_browser.smv2MountNextPack()
		finish_stream_slice()

func dependencies_for(path: String) -> Array:
	return _stream_preload.get(path.trim_prefix("res://"), [])

# Never starve collision or arrival work. Defer at most two successive
# frames of appearance updates after an expensive render submission.
func observe_submission(work_seconds: float, fps: int) -> void:
	_target_rate = fps
	_submission = lerpf(_submission,work_seconds,.14)
	if work_seconds * fps > .69:
		var frame := Engine.get_process_frames()
		if frame > _next_visual_frame:
			_next_visual_frame = frame + 2

func allow_visuals() -> bool:
	return Engine.get_process_frames() >= _next_visual_frame

func can_decode_vehicle(path: String) -> bool:
	# A mesh resource must decode in one call on the single-threaded
	# web build. Budget by packed size and keep the moving LOD (including
	# its independent contact shape) until there's time to promote it.
	if menu_open or ResourceLoader.has_cached(path): return true
	if not _sizes.has(path):
		var file := FileAccess.open(path,FileAccess.READ)
		if not file: return true
		_sizes[path] = file.get_length()
	var budget := maxf(.002, 1. / _target_rate - _submission - .001)
	var estimated := .001 + _sizes[path] / 20000000.
	return estimated <= budget

func reserve_asset_mount() -> bool:
	if not allow_visuals(): return false
	# Geometry, fleet and crowd can all complete in the same browser frame.
	if not reserve_stream_slice():
		return false
	finish_stream_slice()
	return true

func reserve_stream_slice() -> bool:
	var frame := Engine.get_process_frames()
	if _mount_frame == frame or Time.get_ticks_msec() < _next_asset_mount:
		return false
	_mount_frame = frame
	return true

func finish_stream_slice() -> void:
	if not loading_cover: pause_mounts(.042)

func pause_mounts(seconds: float) -> void:
	_next_asset_mount = maxi(_next_asset_mount, Time.get_ticks_msec() + roundi(seconds * 1000.0))

func fetch(group: String) -> bool:
	if _mounted.has(group):
		return true
	if not _inflight.has(group):
		var part: String = groups.get(group, "")
		if OS.has_feature("ios") and not part.is_empty():
			# Installed read-only packs stay memory mapped. Never copy them to user data.
			var local := OS.get_executable_path().get_base_dir().path_join("City").path_join(part)
			if ProjectSettings.load_resource_pack(local, false):
				_mounted[group] = true
				return true
			push_error("Missing iOS pack: " + part)
			return false
		if part.is_empty() or _browser == null or Time.get_ticks_msec() < _retry_after.get(group, 0):
			return false
		var path := "/tmp/smv2-" + part.replace("/", "-")
		var start := Time.get_ticks_msec()
		var callback := JavaScriptBridge.create_callback(func(result: Array) -> void:
			if result[0]:
				if group.begins_with("cell-") and not loading_cover:
					var elapsed := float(Time.get_ticks_msec() - start) * .001
					region_latency = lerpf(region_latency, clampf(elapsed, .1, 1.5), .35)
				_staged.append([group, path])
			else:
				_finish(group, path, false))
		_inflight[group] = callback
		_browser.smv2FetchPack(part, path, callback)
	while _inflight.has(group):
		await request_finished
	return _mounted.has(group)

func _finish(group: String, path: String, downloaded: bool) -> void:
	if downloaded and ProjectSettings.load_resource_pack(path, false):
		_mounted[group] = true
		finish_stream_slice()
	else:
		if downloaded:
			push_warning("Could not mount browser asset pack " + group)
		_retry_after[group] = Time.get_ticks_msec() + 1800
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_inflight.erase(group)
	request_finished.emit(group)
