extends "bake_reviewed_test.gd"
## Compare the played striker to the S05 original. Optional -- /folder/of/originals
## godot --headless --path game --script "$PWD/tools/combat/iron_hands_test.gd"
var original: Skeleton3D
var joints := {}
var errors := {}

func _point(joint: String) -> Vector3:
	return rig.get_bone_global_pose(bone(joint)).origin

func _raw(joint: String) -> Transform3D:
	return original.get_bone_global_pose(joints[joint])

func _measure(label: String, expected: Vector3, actual: Vector3) -> void:
	var degrees := rad_to_deg(expected.angle_to(actual))
	var data: Vector3 = errors.get(label, Vector3.ZERO)
	errors[label] = Vector3(data.x + degrees, data.y + 1., maxf(data.z, degrees))

func _compare(left: bool, mirrored: bool) -> void:
	var prefix := "Bip001 L " if left else "Bip001 R "
	var side := "Left" if left != mirrored else "Right"
	var hand := side + "Hand"
	var reflect := Vector3(-1.,1.,1.) if mirrored else Vector3.ONE
	var origin := _raw(prefix+"Hand").origin
	var palm := reflect * (_raw(prefix+"Finger2").origin - origin)
	var span := reflect * (_raw(prefix+"Finger1").origin - _raw(prefix+"Finger4").origin)
	var actual := _point(hand+"Middle1") - _point(hand)
	_measure("forearm", reflect * (origin - _raw(prefix+"Forearm").origin), _point(hand) - _point(side+"ForeArm"))
	_measure("palm", palm, actual)
	_measure("normal", palm.cross(span), actual.cross(_point(hand+"Index1") - _point(hand+"Pinky1")))
	for i in DIGITS.size():
		var stem: String = hand + DIGITS[i]
		var first := _raw(prefix+"Finger"+str(i))
		var end := _raw(prefix+"Finger"+str(i)+"1")
		_measure("proximal", reflect * (end.origin - first.origin), _point(stem+"2") - _point(stem+"1"))
		_measure("distal", reflect * end.basis.x, _point(stem+"4") - _point(stem+"3"))

func run():
	var base := ProjectSettings.globalize_path("res://").path_join("..")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		base.path_join("tasks/animation-handoff.json")))
	var path: String = manifest.sources.I.glb
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): path = args[0].path_join(path.get_file())
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	state.handle_binary_image = 0
	if FileAccess.get_sha256(path) != manifest.sources.I.glb_sha256 or doc.append_from_file(path, state) != OK:
		push_error("Missing or changed Iron Spider original")
		quit(1)
		return
	var src := doc.generate_scene(state, RATE, false, false)
	root.add_child(src)
	original = src.find_children("*", "Skeleton3D", true, false)[0]
	var animator: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
	for i in original.get_bone_count():
		joints[str(original.get_bone_name(i)).get_slice("_", 0)] = i
	model = load(base.path_join("tools/fixtures/striker.scn")).instantiate()
	root.add_child(model)
	rig = model.find_children("*", "Skeleton3D", true, false)[0]
	model.add_child(player)
	player.add_animation_library("", fitted)
	var bank := load(BANK) as AnimationLibrary
	var failed := false
	for mirrored in [false, true]:
		errors.clear()
		for row in manifest.takes:
			if row.source != "I" or row.status != "Use": continue
			var clip := bank.get_animation(row.id)
			var key: String = row.id + ("_mirror" if mirrored else "")
			var take := Motion.retarget_span(self, clip, Vector3(0., clip.length, clip.length), mirrored)
			fitted.add_animation(key, take)
			animator.stop()
			original.reset_bone_poses()
			animator.play(row.source_name.replace("@", "_"))
			player.stop()
			rig.reset_bone_poses()
			player.play(key)
			for frame in clip.track_get_key_count(0):
				var at := clip.track_get_key_time(0, frame)
				animator.seek(at, true)
				player.seek(at, true)
				_compare(false, mirrored)
				_compare(true, mirrored)
		# A mirrored striker has slightly different digit lengths and bind directions.
		# Compare mean angles because playback can resample between source keys.
		for label in ["forearm", "palm", "normal", "proximal", "distal"]:
			var data: Vector3 = errors.get(label, Vector3.ZERO)
			var mean := data.x / maxf(data.y, 1.)
			var limit := 1.
			if mirrored:
				limit = {"proximal": 4., "distal": 6.5}.get(label, 1.6)
			print("mirror=", mirrored, " ", label, " count=", data.y, " mean=", mean, " max=", data.z)
			if data.y == 0 or not data.is_finite() or mean > limit: failed = true
	model.free()
	src.free()
	quit(1 if failed else 0)
