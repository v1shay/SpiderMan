extends "bake_reviewed.gd"
## Verify the saved resource without the original GLBs, editor or web build.
## godot --headless --path game --script "$PWD/tools/combat/bake_reviewed_test.gd"
const Motion = preload("res://venom_motion.gd")
var model: Node3D
var rig: Skeleton3D
var motion_neutral := []
var player := AnimationPlayer.new()
var fitted := AnimationLibrary.new()
var samples := 0
var lowest := INF
var wrist := INF
var ankle := INF

func bone(joint: String) -> int:
	return rig.find_bone("mixamorig8_" + joint)

func run():
	var base := ProjectSettings.globalize_path("res://").path_join("..")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		base.path_join("tasks/animation-handoff.json")))
	var bank := load(BANK) as AnimationLibrary
	model = load(base.path_join("tools/fixtures/striker.scn")).instantiate()
	root.add_child(model)
	rig = model.find_children("*", "Skeleton3D", true, false)[0]
	model.add_child(player)
	player.add_animation_library("", fitted)
	var checked := 0
	var failed := false
	for row in manifest.takes:
		var selected: bool = row.status == "Use"
		if bank.has_animation(row.id) != selected:
			push_error("Wrong selection for " + row.id)
			failed = true
			continue
		if not selected: continue
		var clip := bank.get_animation(row.id)
		if not _keys(clip, row, manifest.sources[row.source]):
			push_error("Incorrect body channels or source metadata for " + row.id)
			failed = true
			continue
		for mirrored in [false, true]:
			if not _play(clip, row.id, mirrored):
				push_error("Invalid striker pose for " + row.id)
				failed = true
		checked += 1
	model.free()
	print("Reviewed ", checked, " clips, ", samples, " striker poses including mirrors. ",
		"Minimum Y ", lowest, ", wrist ", wrist, ", ankle ", ankle)
	quit(1 if failed or checked != 62 or bank.get_animation_list().size() != checked else 0)

func _keys(clip: Animation, row: Dictionary, source: Dictionary) -> bool:
	if clip.get_meta("source_name") != row.source_name or clip.get_meta("sha256") != source.glb_sha256:
		return false
	if clip.get_meta("source_index") != row.source_index or absf(clip.get_meta("source_seconds") - row.duration_s) > .000001:
		return false
	if absf(clip.length - maxf(.001, row.duration_s)) > .000001: return false
	var labels := PARENT.keys()
	labels.append("Hips")
	if row.source == "I":
		for side in ["Left","Right"]:
			for digit in ["Thumb","Index","Middle","Ring","Pinky"]:
				for i in range(1,4): labels.append(side+"Hand"+digit+str(i))
	if clip.get_track_count() != labels.size(): return false
	var last := ceili(row.duration_s * RATE - .0001)
	for track in clip.get_track_count():
		var hip := track == PARENT.size()
		var kind := Animation.TYPE_POSITION_3D if hip else Animation.TYPE_ROTATION_3D
		var joint: String = labels[track]
		if clip.track_get_path(track) != NodePath("Skeleton:" + joint): return false
		if clip.track_get_type(track) != kind or clip.track_get_key_count(track) != last+1: return false
		for frame in last+1:
			var at := clip.track_get_key_time(track, frame)
			if absf(at - minf(frame / RATE, row.duration_s)) > .000001: return false
			var value = clip.track_get_key_value(track, frame)
			if not value.is_finite(): return false
			if not hip:
				if not value.is_normalized(): return false
				continue
			if value.x != 0. or value.z != 0. or absf(value.y) > .9: return false
			if frame > 0:
				var dt := at - clip.track_get_key_time(track, frame-1)
				var change := absf(value.y - clip.track_get_key_value(track, frame-1).y)
				if change > dt * 4.201: return false
	return true

func _play(clip: Animation, id: String, mirrored: bool) -> bool:
	var span := Vector3(0., clip.length, clip.length)
	var key := id + ("_left" if mirrored else "")
	var take := Motion.retarget_span(self, clip, span, mirrored)
	if take.get_track_count() != clip.get_track_count() or fitted.add_animation(key, take) != OK:
		return false
	player.play(key)
	# Fast toe sweeps can clear the floor on keys but cross it during playback.
	var steps := ceili(clip.length * 480.)
	for tick in steps+1:
		player.seek(clip.length * tick / steps, true)
		rig.force_update_all_bone_transforms()
		samples += 1
		for joint in PARENT:
			var p := rig.get_bone_global_pose(bone(joint)).origin
			if not p.is_finite() or p.y < 0.: return false
			lowest = minf(lowest, p.y)
			if joint.ends_with("Hand"): wrist = minf(wrist, p.y)
			if joint.ends_with("Foot"): ankle = minf(ankle, p.y)
	return true
