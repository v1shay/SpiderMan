extends RefCounted

const PREFIX := "venom/"
const KEY := "preview/venom/"
const ARCHIVE := "res://libraries/venom_moves.res"
const ORIGINAL := "res://characters/venom_original.glb"

var native: Node3D
var native_player: AnimationPlayer
var native_rig: Skeleton3D
var root_joint: int

static var _archive: AnimationLibrary

static func library() -> AnimationLibrary:
	if _archive == null:
		_archive = load(ARCHIVE) as AnimationLibrary
	return _archive

static func entries() -> Array[Dictionary]:
	var lib := library()
	var result: Array[Dictionary] = []
	for id in lib.get_animation_list():
		result.append({"name":str(id).capitalize(), "pack":"Venom", "id":PREFIX+str(id)})
	return result

static func neutral(hero, j: int) -> Quaternion:
	if j < 0:
		return Quaternion.IDENTITY
	if not hero.motion_neutral.is_empty():
		return hero.motion_neutral[j]
	return hero.rig.get_bone_global_rest(j).basis.orthonormalized().get_rotation_quaternion()

static func retarget(hero, id: String) -> Animation:
	var lib := library()
	if not lib.has_animation(id):
		return null
	var clip := lib.get_animation(id).duplicate() as Animation
	var r: Skeleton3D = hero.rig
	var path := str(hero.model.get_path_to(r))+":"
	for t in clip.get_track_count():
		var label := str(clip.track_get_path(t).get_subname(0))
		var j: int = hero.bone(label)
		clip.track_set_path(t,NodePath(path+str(r.get_bone_name(j))))
		if clip.track_get_type(t) == Animation.TYPE_POSITION_3D:
			var rest := r.get_bone_global_rest(j).origin
			for k in clip.track_get_key_count(t):
				var offset: Vector3 = clip.track_get_key_value(t,k)
				clip.track_set_key_value(t,k,rest+offset*rest.y)
		else:
			var parent := neutral(hero,r.get_bone_parent(j)).inverse()
			var child := neutral(hero,j)
			for k in clip.track_get_key_count(t):
				var q: Quaternion = clip.track_get_key_value(t,k)
				clip.track_set_key_value(t,k,(parent*q*child).normalized())
	clip.loop_mode = Animation.LOOP_LINEAR
	return clip

# The archive is sampled in a shared neutral frame, so a left-handed
# route can reflect before the keys bind to the character's fitted axes.
static func retarget_span(hero, original: Animation, span: Vector3, mirrored: bool) -> Animation:
	var clip := Animation.new()
	clip.length = span.z
	var samples := maxi(9, ceili(span.z * 30.0) + 1)
	# Preserve the original hand and arm keys on full-length fitted takes.
	# Float rounding in a 30 Hz duration can otherwise insert an extra sample.
	if original.get_meta("preserve_key_grid",false) and span.x == 0. and is_equal_approx(span.y,original.length):
		samples = original.track_get_key_count(0)
	var reflection := Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
	var rig: Skeleton3D = hero.rig
	var root_path := str(hero.model.get_path_to(rig)) + ":"
	for t in original.get_track_count():
		var label := str(original.track_get_path(t).get_subname(0))
		if mirrored:
			if label.begins_with("Left"):
				label = "Right" + label.trim_prefix("Left")
			elif label.begins_with("Right"):
				label = "Left" + label.trim_prefix("Right")
		var joint: int = hero.bone(label)
		if joint < 0:
			continue
		var is_position := original.track_get_type(t) == Animation.TYPE_POSITION_3D
		var track := clip.add_track(Animation.TYPE_POSITION_3D if is_position else Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath(root_path + str(rig.get_bone_name(joint))))
		var rest := rig.get_bone_rest(joint).origin
		var parent := neutral(hero, rig.get_bone_parent(joint)).inverse()
		var child := neutral(hero, joint)
		for sample in samples:
			var progress := float(sample) / (samples - 1)
			var from := lerpf(span.x, span.y, progress)
			var at := progress * span.z
			if is_position:
				var offset := original.position_track_interpolate(t, from)
				if mirrored:
					offset.x = -offset.x
				clip.position_track_insert_key(track, at, rest + offset * rest.y)
			else:
				var pose := original.rotation_track_interpolate(t, from)
				if mirrored:
					pose = (reflection * Basis(pose) * reflection).get_rotation_quaternion()
				clip.rotation_track_insert_key(track, at, (parent * pose * child).normalized())
	return clip

func select(hero, key: String) -> void:
	var use_original: bool = key.begins_with(KEY) and hero.CHARACTERS[hero.index] == "venom"
	if use_original and native == null:
		native = (load(ORIGINAL) as PackedScene).instantiate()
		hero.add_child(native)
		native.scale = Vector3.ONE*.91
		native_player = native.find_children("*","AnimationPlayer",true,false)[0]
		native_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		native_rig = native.find_children("*","Skeleton3D",true,false)[0]
		root_joint = native_rig.find_bone("Root")
	if native != null:
		native.visible = use_original
		hero.model.visible = not use_original
	if use_original:
		native_player.stop()
		native_rig.reset_bone_poses()
		native_player.play(key.trim_prefix(KEY),0.)
		sync(0.)

func sync(time: float) -> void:
	if native != null and native.visible:
		native_player.seek(time,true)
		# Keep authored travel in the archive. Remove it from the preview's
		# root before skinning so the mesh stays inside its culling bounds.
		native_rig.set_bone_pose_position(root_joint,Vector3.ZERO)
