extends "export_takes.gd"
## Godot 4.7 --headless --path game --script "$PWD/tools/combat/bake_extra.gd" -- /path/to/Animations
## The CDN supplies the neutral gameplay clips directly. Character exports
## need the matching source skin and bind pose from the project's GLBs.
var heroes := AnimationLibrary.new()

func run():
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Supply the extracted animations-v2 Animations directory")
		quit(1)
		return
	var manifest: String = get_script().resource_path.get_base_dir().path_join("extra_takes.json")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest))
	var models := ProjectSettings.globalize_path("res://").path_join("../combat-clips")
	for file in data.models:
		if FileAccess.get_sha256(models.path_join(file)) != data.models[file]:
			push_error("Missing or altered source rig " + file)
			quit(1)
			return
	for row in data.takes:
		if FileAccess.get_sha256(args[0].path_join(row.source)) != row.sha256:
			push_error("Missing or altered CDN source " + row.source)
			quit(1)
			return
	export_glbs(models, heroes, {}, data.models)
	var bank := AnimationLibrary.new()
	for row in data.takes:
		var clip := bake_take(args[0].path_join(row.source), row)
		if not clip or bank.add_animation(row.motion_id, clip) != OK:
			push_error("Cannot bake " + row.motion_id)
			quit(1)
			return
	print("Baked ", bank.get_animation_list().size(), " Motion Studio attack sources")
	quit(ResourceSaver.save(bank, "res://combat/strikes_extra.res", ResourceSaver.FLAG_COMPRESS))

func bake_take(path: String, row: Dictionary) -> Animation:
	var src: Animation
	if row.rig == "venom_gameplay":
		src = load(path)
	else:
		src = heroes.get_animation(row.key)
	if not src or absf(src.length-row.duration) > .034 or row.first < 0 or row.last <= row.first:
		return null
	# WireAttack and WireSwing end between 30 Hz keys. Save the exact
	# endpoint in the next slot without moving any preceding source key.
	var end := ceili(src.length*30.-.0001)
	if row.last > end or (row.rig == "venom_gameplay" and (row.first != 0 or row.last != end)):
		return null
	var previous: float = row.first
	for beat in row.beats:
		if beat[0] <= previous or beat[0] >= row.last: return null
		previous = beat[0]
	var clip := Animation.new()
	clip.length = (row.last-row.first)/30.
	for track in src.get_track_count():
		var kind := src.track_get_type(track)
		if kind not in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D]: return null
		var t := clip.add_track(kind)
		clip.track_set_path(t, src.track_get_path(track))
		for frame in range(row.first, row.last+1):
			var at: float = (frame-row.first)/30.
			var from := minf(frame/30.,src.length)
			if kind == Animation.TYPE_POSITION_3D:
				# Horizontal travel belongs to collision. A swing or wall
				# inversion also needs clearance on a flat roof. Measured
				# lift is in rest hip heights and leaves rotations intact.
				var hip := src.position_track_interpolate(track, from)
				if row.has("floor_lift"):
					var offset := frame-int(row.floor_lift.start)
					if offset >= 0 and offset < row.floor_lift.heights.size():
						hip.y += row.floor_lift.heights[offset]
				# Somersault heel peaks at +1.85 before landing at frame 31.
				var ceiling := 1.86 if row.motion_id == "N3945" else 1.5
				if not hip.is_finite() or hip.y < -1.5 or hip.y > ceiling: return null
				clip.position_track_insert_key(t, at, Vector3.UP*hip.y)
			else:
				clip.rotation_track_insert_key(t, at, src.rotation_track_interpolate(track, from))
	clip.set_meta("source_seconds", src.length)
	for key in ["source", "sha256", "motion_id", "first", "last"]:
		clip.set_meta(key, row[key])
	return clip
