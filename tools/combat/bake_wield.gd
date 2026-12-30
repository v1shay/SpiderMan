extends SceneTree
## Godot 4.7 --headless --path game --script "$PWD/tools/combat/bake_wield.gd" -- /path/to/Animations
## Use the project's animations-v2 archive. Only already-neutral Wield tracks
## are accepted. Keep every source key, including fingers and full recovery.
const TAKES := ["WieldThrow", "WieldSwing", "WieldSwing2", "WieldStomp", "WieldFlySwing"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Supply the extracted Animations directory")
		quit(1)
		return
	var manifest: String = get_script().resource_path.get_base_dir().path_join("wield.json")
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(manifest))
	var bank := AnimationLibrary.new()
	for row in rows:
		var path: String = args[0].path_join(row.source)
		if row.rig != "venom_moves" or row.take not in TAKES or FileAccess.get_sha256(path) != row.sha256:
			push_error("Unverified Wield source " + path)
			quit(1)
			return
		var source := load(path) as Animation
		var clip := source.duplicate() as Animation if source else null
		if not clip or absf(clip.length - row.seconds) > .00001 or not _is_neutral(clip):
			push_error("Incompatible Wield source " + path)
			quit(1)
			return
		if row.has("floor_lift"):
			_clear_floor(clip, row.floor_lift)
		for key in row:
			clip.set_meta(key, row[key])
		if bank.add_animation(row.id, clip) != OK:
			quit(1)
			return
	if bank.get_animation_list().size() != TAKES.size():
		push_error("Incomplete Wield bank")
		quit(1)
		return
	quit(ResourceSaver.save(bank, "res://combat/wield.res", ResourceSaver.FLAG_COMPRESS))

func _is_neutral(clip: Animation) -> bool:
	for t in clip.get_track_count():
		var path := clip.track_get_path(t)
		if path.get_name(0) != &"Skeleton" or path.get_subname_count() != 1:
			return false
		if clip.track_get_type(t) == Animation.TYPE_POSITION_3D and path.get_subname(0) == &"Hips":
			continue
		if clip.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			return false
	return true

# Minimum vertical clearance measured across both grips on Striker and
# Peter, in rest hip heights at the fitted sample times. Only lift existing
# root keys. The source rotations, horizontal travel and timing are unchanged.
func _clear_floor(clip: Animation, lift: Array) -> void:
	var hips := clip.find_track("Skeleton:Hips", Animation.TYPE_POSITION_3D)
	for k in clip.track_get_key_count(hips):
		var at := clip.track_get_key_time(hips, k) / clip.length * (lift.size() - 1)
		var lo := floori(at)
		var hip: Vector3 = clip.track_get_key_value(hips, k)
		hip.y += lerpf(lift[lo], lift[mini(lo + 1, lift.size() - 1)], at - lo)
		clip.track_set_key_value(hips, k, hip)
