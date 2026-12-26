extends RefCounted
## Runtime loader for the dumped fight GLBs. The web pack has no import
## remaps for these files, so they open through GLTFDocument.

const PATHS := {
	"spot": "res://combat/clips/the-spot-across-the-spider-verse.glb",
	"pavitr": "res://combat/clips/spider-man-pavitr-prabhakar.glb",
	"gwen": "res://combat/clips/spider-gwen-across-the-spider-verse.glb",
	"homemade": "res://combat/clips/spider-man-homemade-suit-homecoming.glb",
}
const BIP := {
	"Pelvis": "Hips",
	"Spine": "Spine",
	"Spine1": "Spine1",
	"Spine2": "Spine2",
	"Neck": "Neck",
	"Head": "Head",
	"L Thigh": "LeftUpLeg",
	"L Calf": "LeftLeg",
	"L Foot": "LeftFoot",
	"L Toe0": "LeftToes",
	"R Thigh": "RightUpLeg",
	"R Calf": "RightLeg",
	"R Foot": "RightFoot",
	"R Toe0": "RightToes",
	"L Clavicle": "LeftShoulder",
	"L UpperArm": "LeftArm",
	"L Forearm": "LeftForeArm",
	"L Hand": "LeftHand",
	"R Clavicle": "RightShoulder",
	"R UpperArm": "RightArm",
	"R Forearm": "RightForeArm",
	"R Hand": "RightHand",
}

static var scenes := {}
static var players := {}
static var rigs := {}

static func scene(pack: String) -> Node3D:
	if scenes.has(pack):
		return scenes[pack]
	var path: String = PATHS[pack]
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_error("Missing combat clip pack " + path)
		return null
	var model := doc.generate_scene(state) as Node3D
	if model == null:
		push_error("Could not build " + path)
		return null
	model.name = pack
	scenes[pack] = model
	rigs[pack] = model.find_children("*", "Skeleton3D", true, false)[0]
	var found := model.find_children("*", "AnimationPlayer", true, false)
	players[pack] = found[0] if not found.is_empty() else null
	return model

static func hold(host: Node) -> void:
	for pack in PATHS:
		var model := scene(pack)
		if model and model.get_parent() == null:
			host.add_child(model)
			model.visible = false
			model.process_mode = Node.PROCESS_MODE_DISABLED

static func animation(pack: String, token: String) -> Animation:
	scene(pack)
	var player: AnimationPlayer = players.get(pack)
	if player == null:
		return null
	for name in player.get_animation_list():
		if _has_token(str(name), token):
			return player.get_animation(name)
	push_error("No clip %s in %s" % [token, pack])
	return null

static func clip_name(pack: String, token: String) -> String:
	scene(pack)
	var player: AnimationPlayer = players.get(pack)
	if player == null:
		return ""
	for name in player.get_animation_list():
		if _has_token(str(name), token):
			return str(name)
	return ""

static func meshes(model: Node) -> Array:
	var found := model.find_children("*", "MeshInstance3D", true, false)
	found.append_array(model.find_children("*", "ImporterMeshInstance3D", true, false))
	return found

static func _has_token(name: String, token: String) -> bool:
	var at := name.find(token)
	if at < 0:
		return false
	if at > 0 and not token.begins_with("_"):
		var before := name[at - 1]
		if before not in ["|", "_", "@", "/"]:
			return false
	var rest := name.substr(at + token.length())
	return rest.is_empty() or rest.begins_with("|") or rest.begins_with("@") or rest.begins_with("_RM")

static func label_of(bone_name: String) -> String:
	var name := bone_name
	if name.begins_with("mixamorig"):
		name = name.trim_prefix("mixamorig").lstrip(":_")
		var cut := name.rfind("_")
		if cut >= 0 and name.substr(cut + 1).is_valid_int():
			name = name.substr(0, cut)
		return name
	if name.begins_with("Bip001 "):
		name = name.trim_prefix("Bip001 ")
		var cut := name.rfind("_")
		if cut >= 0 and name.substr(cut + 1).is_valid_int():
			name = name.substr(0, cut)
		return BIP.get(name, "")
	return ""

static func source_joint(pack: String, label: String) -> int:
	var rig: Skeleton3D = rigs.get(pack)
	if rig == null:
		return -1
	for i in rig.get_bone_count():
		if label_of(str(rig.get_bone_name(i))) == label:
			return i
	return -1

static func fit_height(model: Node3D, height: float) -> void:
	var box := AABB()
	var started := false
	for mesh in meshes(model):
		var local: AABB = mesh.get_aabb()
		var xf: Transform3D = model.global_transform.affine_inverse() * mesh.global_transform if model.is_inside_tree() else mesh.transform
		var world := xf * local
		box = world if not started else box.merge(world)
		started = true
	if not started or box.size.y < .05:
		return
	model.scale *= height / box.size.y
	model.position.y -= box.position.y * model.scale.y

static func retarget(hero, pack: String, token: String, start: float, finish: float, duration: float, mirrored: bool) -> Animation:
	var source := animation(pack, token)
	var src_rig: Skeleton3D = rigs.get(pack)
	var src_player: AnimationPlayer = players.get(pack)
	if source == null or src_rig == null or src_player == null:
		return Animation.new()
	var clip := Animation.new()
	clip.length = duration
	var samples := maxi(9, ceili(duration * 30.0) + 1)
	var rig: Skeleton3D = hero.rig
	var root_path := str(hero.model.get_path_to(rig)) + ":"
	var mapped: Array[Dictionary] = []
	for i in src_rig.get_bone_count():
		var label := label_of(str(src_rig.get_bone_name(i)))
		if label.is_empty():
			continue
		if mirrored:
			if label.begins_with("Left"):
				label = "Right" + label.trim_prefix("Left")
			elif label.begins_with("Right"):
				label = "Left" + label.trim_prefix("Right")
		var dest: int = hero.bone(label)
		if dest < 0:
			continue
		mapped.append({"src": i, "dst": dest, "label": label})
	mapped.sort_custom(func(a, b): return _depth(rig, a.dst) < _depth(rig, b.dst))
	var tracks := {}
	for row in mapped:
		var rot := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(rot, NodePath(root_path + str(rig.get_bone_name(row.dst))))
		tracks[row.dst] = rot
		if row.label == "Hips":
			var pos := clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(pos, NodePath(root_path + str(rig.get_bone_name(row.dst))))
			tracks["hips_pos"] = pos
	var src_model: Node3D = scenes[pack]
	var hidden := src_model.process_mode
	src_model.process_mode = Node.PROCESS_MODE_INHERIT
	src_player.play(clip_name(pack, token))
	var reflection := Basis.from_scale(Vector3(-1, 1, 1))
	var src_hips := source_joint(pack, "Hips")
	var dst_hips: int = hero.bone("Hips")
	var hip_scale := 1.0
	if src_hips >= 0 and dst_hips >= 0:
		hip_scale = rig.get_bone_global_rest(dst_hips).origin.y / maxf(.05, src_rig.get_bone_global_rest(src_hips).origin.y)
	for sample in samples:
		var progress := float(sample) / float(samples - 1)
		var at := lerpf(start, finish, progress)
		src_player.seek(at, true)
		src_rig.force_update_all_bone_transforms()
		rig.reset_bone_poses()
		var posed := {}
		for row in mapped:
			var src_global := src_rig.get_bone_global_pose(row.src)
			var src_rest := src_rig.get_bone_global_rest(row.src)
			var delta := src_global.basis.orthonormalized() * src_rest.basis.orthonormalized().inverse()
			if mirrored:
				delta = reflection * delta * reflection
			var dst_rest := rig.get_bone_global_rest(row.dst)
			var target_global := delta * dst_rest.basis.orthonormalized()
			var parent: int = rig.get_bone_parent(row.dst)
			var local := target_global
			if parent >= 0:
				var parent_global: Basis = posed.get(parent, rig.get_bone_global_rest(parent).basis.orthonormalized())
				local = parent_global.inverse() * target_global
			var q := local.orthonormalized().get_rotation_quaternion()
			clip.rotation_track_insert_key(tracks[row.dst], progress * duration, q)
			rig.set_bone_pose_rotation(row.dst, q)
			posed[row.dst] = rig.get_bone_global_pose(row.dst).basis.orthonormalized()
			if row.label == "Hips" and tracks.has("hips_pos"):
				var rest := rig.get_bone_rest(row.dst).origin
				var offset: Vector3 = src_global.origin - src_rest.origin
				if mirrored:
					offset.x = -offset.x
				clip.position_track_insert_key(tracks["hips_pos"], progress * duration, rest + offset * hip_scale)
	src_player.stop()
	src_rig.reset_bone_poses()
	src_model.process_mode = hidden
	rig.reset_bone_poses()
	return clip

static func _depth(rig: Skeleton3D, joint: int) -> int:
	var depth := 0
	while joint >= 0:
		joint = rig.get_bone_parent(joint)
		depth += 1
	return depth
