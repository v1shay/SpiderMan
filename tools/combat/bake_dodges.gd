extends SceneTree
## Godot 4.7, from the repo root. The first argument is the extracted
## animations-v2 Animations directory. Only the fitted spans ship in game.
## godot --headless --path game --script "$PWD/tools/combat/bake_dodges.gd" -- /path/to/Animations
const Export = preload("export_takes.gd")
# Mixamo file, first and last frame at 30 Hz, playback seconds.
const TAKES = {
	"Dive roll": ["action_adventure_pack/falling_to_roll_bc002eda.fbx", 1, 44, .61],
	"Twist flip": ["individual_clips/front_twist_flip_191f8a08.fbx", 10, 60, .73],
	"Backflip": ["free_test_pack/back_flip_to_uppercut_2a090d1b.fbx", 33, 76, .65],
	"Back roll": ["capoeira_pack/esquiva_1_976be4bc.fbx", 54, 110, .71],
	"Cartwheel": ["capoeira_pack/au_2b59978e.fbx", 20, 75, .68],
	"Low spin": ["capoeira_pack/esquiva_2_011e1efb.fbx", 12, 64, .61],
	"Side spring": ["capoeira_pack/macaco_side_1f323ae3.fbx", 32, 83, .67],
	"Duck under": ["capoeira_pack/esquiva_4_dae385ae.fbx", 17, 62, .54],
}

func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	var folder := OS.get_cmdline_user_args()[0].path_join("Mixamo/FBX")
	var bank := AnimationLibrary.new()
	for key in TAKES:
		var row: Array = TAKES[key]
		var path := folder.path_join(row[0])
		var digest := FileAccess.get_sha256(path)
		if digest.is_empty() or not path.get_basename().ends_with(digest.left(8)):
			push_error("Missing or changed source " + path)
			quit(1)
			return
		var doc := FBXDocument.new()
		var state := FBXState.new()
		if doc.append_from_file(path, state) != OK:
			quit(1)
			return
		var model := doc.generate_scene(state)
		root.add_child(model)
		var clip := sample(model, row)
		model.free()
		if not clip:
			push_error("Incompatible source " + path)
			quit(1)
			return
		clip.set_meta("source", "Mixamo/FBX/" + row[0])
		clip.set_meta("sha256", digest)
		bank.add_animation(key, clip)
		print(key, "  ", row[0])
	quit(ResourceSaver.save(bank, "res://combat/dodges.res", ResourceSaver.FLAG_COMPRESS))

static func sample(model: Node3D, row: Array) -> Animation:
	var rig: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var base := model.global_transform.affine_inverse()*rig.global_transform
	var ids := {}
	var rest := {}
	for i in rig.get_bone_count():
		var label := String(rig.get_bone_name(i)).trim_prefix("mixamorig_")
		ids[label] = i
		rest[i] = base*rig.get_bone_global_rest(i)
	# When present, the skin bind pose takes precedence over the first pose.
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var skin: Skin = mesh.skin
		if not skin: continue
		for b in skin.get_bind_count():
			var j := skin.get_bind_bone(b)
			if j < 0: j = rig.find_bone(skin.get_bind_name(b))
			rest[j] = base*skin.get_bind_pose(b).affine_inverse()
	var clip := Animation.new()
	clip.length = row[3]
	var tracks := {}
	for label in Export.PARENT:
		if not ids.has(label): return null
		tracks[label] = clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(tracks[label], NodePath("Skeleton:"+label))
	var hips := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(hips, "Skeleton:Hips")
	var height: float = rest[ids.Hips].origin.y
	var take := player.get_animation_list()[0]
	player.play(take)
	if player.current_animation_length < row[2]/30.-.001: return null
	var steps := ceili(clip.length*30.)
	for k in steps+1:
		var phase := float(k)/steps
		var at := phase*clip.length
		player.seek(lerpf(row[1],row[2],phase)/30., true)
		var rotations := {}
		for label in Export.PARENT:
			var j: int = ids[label]
			var pose := base*rig.get_bone_global_pose(j)
			var neutral: Transform3D = rest[j]
			var q := (pose.basis.orthonormalized()*neutral.basis.orthonormalized().inverse()).get_rotation_quaternion()
			rotations[label] = q
			if label == "Hips":
				# The controller owns horizontal travel and collision.
				clip.position_track_insert_key(hips, at, Vector3.UP*(pose.origin.y/height-1.))
			else:
				q = rotations[Export.PARENT[label]].inverse()*q
			clip.rotation_track_insert_key(tracks[label], at, q.normalized())
	return clip
