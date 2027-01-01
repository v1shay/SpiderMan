extends "bake_gwen.gd"
## Godot 4.7 --headless --path game --script "$PWD/tools/combat/bake_reviewed.gd"
## Optional -- /folder/containing/the/five/originals
## Only body channels enter the neutral bank. The controller owns displacement,
## the arm kit owns its chains and the player owns the camera.
const BANK := "res://combat/reviewed.res"
const MEASUREMENTS := "/tmp/reviewed_moves.json"
const RATE := 30.
# Mirrored and unmirrored full-span playback re-samples on an even time
# grid. These fast toe sweeps came within 5 mm of the roof on that grid.
const TOE_SWEEPS := {"B14": 2.552, "I17": .145, "H18": .397, "H29": .936}
const EXTRAS := {
	"LeftShoulder":"LeftArm", "RightShoulder":"RightArm",
	"LeftFoot":"LeftToeBase", "RightFoot":"RightToeBase", "Neck":"Head",
}
const DIGITS := ["Thumb", "Index", "Middle", "Ring", "Pinky"]
var reviewed := AnimationLibrary.new()
var measured := {}

func run():
	var project := ProjectSettings.globalize_path("res://").path_join("..")
	var fixture := project.path_join("tools/fixtures/striker.scn")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		project.path_join("tasks/animation-handoff.json")))
	if FileAccess.get_sha256(fixture) != STRIKER:
		push_error("Missing or changed striker fixture")
		quit(1)
		return
	var model: Node3D = load(fixture).instantiate()
	var rig: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in rig.get_bone_count():
		var joint := str(rig.get_bone_name(i)).trim_prefix("mixamorig8_")
		rest[joint] = rig.get_bone_global_rest(i).origin
	model.free()
	var args := OS.get_cmdline_user_args()
	for source in manifest.sources.values():
		var path: String = source.glb
		if not args.is_empty(): path = args[0].path_join(path.get_file())
		if FileAccess.get_sha256(path) != source.glb_sha256 or not _read_rig(path, source, manifest.takes):
			push_error("Unable to verify and retarget " + path)
			quit(1)
			return
	if measured.size() != 62:
		push_error("Reviewed selection changed")
		quit(1)
		return
	var err := ResourceSaver.save(reviewed, BANK, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		quit(err)
		return
	var file := FileAccess.open(MEASUREMENTS, FileAccess.WRITE)
	if not file:
		quit(FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(measured))
	file.close()
	print("Saved ", measured.size(), " reviewed body takes and ", MEASUREMENTS)
	quit()

func _read_rig(path: String, source: Dictionary, rows: Array) -> bool:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	state.handle_binary_image = 0
	if doc.append_from_file(path, state) != OK: return false
	var raw: Array = state.json.animations
	if raw.size() != source.glb_entries: return false
	for row in rows:
		if row.source != source.code: continue
		var take: Dictionary = raw[int(row.source_index)]
		if take.name != row.source_name or take.channels.size() != row.channels: return false
	# Keep constant tracks and the source timeline.
	var model := doc.generate_scene(state, RATE, false, false)
	root.add_child(model)
	var rig: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	# The node rest is an exported action pose. Skin data is available even
	# when the headless importer doesn't construct any MeshInstance3D nodes.
	var skin: GLTFSkin = state.get_skins()[0]
	var nodes: Array = state.json.nodes
	var ids := {}
	var bind := {}
	for index in skin.joints_original.size():
		var name_: String = nodes[skin.joints_original[index]].name
		var joint := label(name_.replace("Toes_", "ToeBase_"))
		if source.code == "I" and " Finger" in name_:
			var number := name_.get_slice("_", 0).get_slice("Finger", 1)
			var hand := "LeftHand" if " L " in name_ else "RightHand"
			joint = hand + DIGITS[int(number[0])] + ("1" if number.length() == 1 else "3")
		if joint.is_empty(): continue
		ids[joint] = rig.find_bone(name_.replace(":", "_"))
		bind[joint] = skin.inverse_binds[index].affine_inverse()
	for joint in PARENT:
		if joint == "Spine2" and source.code in ["B", "I", "H"]: continue
		if ids.get(joint, -1) < 0:
			push_error("Unmapped bone " + joint)
			model.free()
			return false
	# Map the striker's actual segment directions to the skin's bind pose.
	# In particular both Mixamo sources and Bip001 have lowered arms at bind.
	var fix := {}
	for joint in AIM.keys() + EXTRAS.keys():
		var child: String = EXTRAS[joint] if EXTRAS.has(joint) else AIM[joint][0]
		var axis: Vector3 = (rest[child] - rest[joint]).normalized()
		var target: Vector3 = (bind[child].origin - bind[joint].origin).normalized()
		fix[joint] = Quaternion(axis, target)
	for side in ["Left", "Right"]:
		fix[side+"Hand"] = fix[side+"ForeArm"]
		fix[side+"ToeBase"] = fix[side+"Foot"]
		if source.code == "I" and not _fit_hand(side+"Hand", ids, bind, fix):
			model.free()
			return false
	for row in rows:
		if row.source != source.code or row.status != "Use": continue
		var key: String = row.source_name.replace("@", "_")
		if not player.has_animation(key):
			model.free()
			return false
		player.stop()
		rig.reset_bone_poses()
		player.play(key)
		var clip := _body(row, source, player, rig, ids, bind, fix)
		if not clip or reviewed.add_animation(row.id, clip) != OK:
			push_error("Failed to fit " + row.id)
			model.free()
			return false
	model.free()
	return true

# A forearm axis alone leaves wrist roll and the angle to the knuckles ambiguous.
# Match the middle knuckle ray and the index-to-pinky span in both bind poses.
func _fit_hand(hand: String, ids: Dictionary, bind: Dictionary, fix: Dictionary) -> bool:
	for digit in DIGITS:
		for end in ["1", "3"]:
			if ids.get(hand + digit + end, -1) < 0: return false
	var palm := Basis.looking_at(rest[hand+"Middle1"] - rest[hand],
		rest[hand+"Index1"] - rest[hand+"Pinky1"])
	var source := Basis.looking_at(bind[hand+"Middle1"].origin - bind[hand].origin,
		bind[hand+"Index1"].origin - bind[hand+"Pinky1"].origin)
	var align := (source * palm.transposed()).get_rotation_quaternion()
	fix[hand] = align
	for digit in DIGITS:
		var stem: String = hand + digit
		var first: Basis = bind[stem+"1"].basis.orthonormalized()
		var last: Basis = bind[stem+"3"].basis.orthonormalized()
		# Both S05 finger bones point down local +X. Match the first and
		# last rays exactly and share their bend across the two suit hinges.
		for i in range(1, 4):
			var joint := stem + str(i)
			var axis: Vector3 = align * (rest[stem + str(i+1)] - rest[joint]).normalized()
			var frame := first.slerp(last, (i-1)*.5)
			fix[joint] = frame.get_rotation_quaternion().inverse() * Quaternion(axis, frame.x) * align
	return true

func _key_fingers(clip: Animation, at: float, rig: Skeleton3D, ids: Dictionary,
		fix: Dictionary, tracks: Dictionary, turns: Dictionary) -> void:
	for hand in ["LeftHand", "RightHand"]:
		for digit in DIGITS:
			var stem: String = hand + digit
			var first := rig.get_bone_global_pose(ids[stem+"1"]).basis.get_rotation_quaternion()
			var last := rig.get_bone_global_pose(ids[stem+"3"]).basis.get_rotation_quaternion()
			var parent: Quaternion = turns[hand]
			for i in range(1, 4):
				var joint := stem + str(i)
				var delta: Quaternion = first.slerp(last, (i-1)*.5) * fix[joint]
				clip.rotation_track_insert_key(tracks[joint], at, (parent.inverse() * delta).normalized())
				parent = delta

func _body(row: Dictionary, source: Dictionary, player: AnimationPlayer, rig: Skeleton3D,
		ids: Dictionary, bind: Dictionary, fix: Dictionary) -> Animation:
	var duration: float = row.duration_s
	if absf(player.current_animation_length - maxf(duration, .001)) > .00001: return null
	var last := ceili(duration * RATE - .0001)
	var clip := Animation.new()
	clip.length = maxf(.001, duration) # Godot's minimum length for a single-key pose
	clip.step = 1. / RATE
	clip.set_meta("source", source.glb.get_file())
	clip.set_meta("sha256", source.glb_sha256)
	clip.set_meta("source_name", row.source_name)
	clip.set_meta("source_seconds", duration)
	clip.set_meta("source_index", int(row.source_index))
	clip.set_meta("first", 0)
	clip.set_meta("last", last)
	var tracks := {}
	for joint in PARENT:
		tracks[joint] = clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(tracks[joint], NodePath("Skeleton:" + joint))
	var hips := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(hips, "Skeleton:Hips")
	if source.code == "I":
		clip.set_meta("preserve_key_grid", true)
		for hand in ["LeftHand", "RightHand"]:
			for digit in DIGITS:
				for i in range(1, 4):
					var joint: String = hand + digit + str(i)
					tracks[joint] = clip.add_track(Animation.TYPE_ROTATION_3D)
					clip.track_set_path(tracks[joint], NodePath("Skeleton:" + joint))
	var lift := PackedFloat32Array()
	for frame in last + 1:
		var at := duration if frame == last else frame / RATE
		player.seek(at, true)
		var turns := {}
		var low := INF
		for joint in PARENT:
			var parent: Quaternion = turns.get(PARENT[joint], Quaternion.IDENTITY)
			var delta := parent # Bip001's two spine joints drive all three target joints.
			if ids.has(joint):
				var x := rig.get_bone_global_pose(ids[joint])
				low = minf(low, x.origin.y)
				var inverse: Basis = bind[joint].basis.orthonormalized().inverse()
				delta = (x.basis.orthonormalized() * inverse).get_rotation_quaternion()
				if fix.has(joint): delta *= fix[joint]
			turns[joint] = delta
			clip.rotation_track_insert_key(tracks[joint], at, (parent.inverse() * delta).normalized())
		if source.code == "I":
			_key_fingers(clip, at, rig, ids, fix, tracks, turns)
		# Compress large aerial arcs to the same scale as the Gwen bank.
		var thigh := rig.get_bone_global_pose(ids.LeftUpLeg).origin
		var knee := rig.get_bone_global_pose(ids.LeftLeg).origin
		var ankle := rig.get_bone_global_pose(ids.LeftFoot).origin
		var leg := thigh.distance_to(knee) + knee.distance_to(ankle)
		lift.append(.38 * tanh(maxf(0., low / leg - .05) / .6))
	measured[row.id] = _clearance(clip, hips, lift, TOE_SWEEPS.get(row.id, -1.))
	return clip if not measured[row.id].is_empty() else null

func _clearance(clip: Animation, hips: int, lift: PackedFloat32Array, sweep: float) -> Array:
	var poses := []
	var heights := PackedFloat32Array()
	for frame in lift.size():
		var pose := _pose(clip, clip.track_get_key_time(0, frame))
		poses.append(pose)
		heights.append(_floor(pose, "", frame) + lift[frame])
	for i in heights.size() - 1:
		var start := clip.track_get_key_time(0, i)
		var end := clip.track_get_key_time(0, i+1)
		for sub in [.25, .5, .75]:
			var pose := _pose(clip, lerpf(start, end, sub))
			var gap := _floor(pose, "", i+sub) - lerpf(heights[i], heights[i+1], sub)
			if gap > 0.:
				heights[i] += gap
				heights[i+1] += gap
	if sweep >= 0.:
		for i in heights.size():
			var distance := absf(clip.track_get_key_time(0, i) - sweep)
			heights[i] += .024 * (1. - smoothstep(.035, .105, distance))
	# Limit hip velocity in both directions, including the fractional last interval.
	for i in range(1, heights.size()):
		var step := 4.2 * (clip.track_get_key_time(0, i) - clip.track_get_key_time(0, i-1))
		heights[i] = maxf(heights[i], heights[i-1]-step)
	for i in range(heights.size()-2, -1, -1):
		var step := 4.2 * (clip.track_get_key_time(0, i+1) - clip.track_get_key_time(0, i))
		heights[i] = maxf(heights[i], heights[i+1]-step)
	var frames := []
	for i in poses.size():
		var height := heights[i]
		if not is_finite(height) or height > 1.9: return []
		clip.position_track_insert_key(hips, clip.track_get_key_time(0, i), Vector3.UP * (height-1.))
		var row := {}
		for joint in PARENT:
			var p: Vector3 = poses[i][joint] + Vector3.UP * height
			row[joint] = [snappedf(p.x,.0001), snappedf(p.y,.0001), snappedf(p.z,.0001)]
		frames.append(row)
	return frames
