extends SceneTree
## Godot 4.7 --headless --path game --script "$PWD/tools/combat/bake_iron_arms.gd"
## Optional -- /path/to/original.glb /path/to/dist/arm_kits
## Kabiidev, Iron Spider (Avengers Infinity War), CC BY 4.0. Motion only.
## https://sketchfab.com/3d-models/iron-spider-avengers-infinity-war-99e52e57a8dc4feda750af87b87d2955
const Kits = preload("res://../tools/combat/bake_arm_strikes.gd")
const SHA := "8f4710bdf03c11d5012ffbf8620ea9398c611ee54f145e1c1b9af3802d0d7169"
# GLB node numbers in the harness order. The final joint is the claw's
# hinge. Local offsets to the distal vertex measured on the aligned mesh.
const ROOTS := [79, 89, 84, 94]
const CLAWS := [
	Vector3(.3253,-.0002,.0044), Vector3(.3253,-.0002,-.0044),
	Vector3(.3288,-.0015,-.0035), Vector3(.3288,-.0015,.0035)]
const FPS := 30.
var worst := 0.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var base := ProjectSettings.globalize_path("res://../")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base+"tasks/animation-handoff.json"))
	var source: String = manifest.sources.I.glb if args.is_empty() else args[0]
	var kits := base+"dist/arm_kits" if args.size() < 2 else args[1]
	if FileAccess.get_sha256(source) != SHA:
		push_error("Expected the original Iron Spider S05 GLB")
		quit(1)
		return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	state.handle_binary_image = 0
	if doc.append_from_file(source,state) != OK:
		quit(1)
		return
	var model := doc.generate_scene(state)
	root.add_child(model)
	var rig: Skeleton3D = model.find_children("*","Skeleton3D",true,false)[0]
	var player: AnimationPlayer = model.find_children("*","AnimationPlayer",true,false)[0]
	# S05 ends at Spine1. The body adapter passes that delta through
	# Spine2. Remove the same delta here, retaining the animated back plate.
	var chest := rig.find_bone("Bip001 Spine1_014")
	var skin: Skin = state.get_skins()[0].godot_skin
	var binding := -1
	for index in skin.get_bind_count():
		if skin.get_bind_bone(index) == chest or skin.get_bind_name(index) == rig.get_bone_name(chest):
			binding = index
			break
	if binding < 0:
		push_error("Missing S05 spine bind")
		quit(1)
		return
	var bind := skin.get_bind_pose(binding).basis.inverse().orthonormalized()
	var roots: Array[int] = []
	for node in ROOTS:
		var first := rig.find_bone(state.json.nodes[node].name)
		for k in 5:
			if first < 0 or rig.get_bone_name(first+k) != state.json.nodes[node+k].name:
				push_error("Unexpected mechanical arm chain at node "+str(node+k))
				quit(1)
				return
		roots.append(first)
	var samples := {}
	for take in manifest.takes:
		if take.source != "I" or take.status != "Use": continue
		var raw: String = state.json.animations[int(take.source_index)].name
		var key := raw.replace("@","_")
		if raw != take.source_name or not player.has_animation(key) or not is_equal_approx(player.get_animation(key).length,take.duration_s):
			push_error("Unexpected take "+take.id)
			quit(1)
			return
		rig.reset_bone_poses()
		player.play(key,0.)
		var frames := []
		for frame in roundi(take.duration_s*FPS)+1:
			player.seek(minf(frame/FPS,take.duration_s),true)
			var local := bind * rig.get_bone_global_pose(chest).basis.orthonormalized().inverse()
			var paths := []
			for i in 4:
				var points := PackedVector3Array()
				var first := rig.get_bone_global_pose(roots[i]).origin
				for k in 5:
					var pose := rig.get_bone_global_pose(roots[i]+k)
					points.append(local*(pose.origin-first))
					if k == 4: points.append(local*(pose*CLAWS[i]-first))
				# I02 has two alternating thrusts peaking beyond 2.1 m.
				# Fit both to the same 1.45 m standing lane. Preserve
				# each elbow angle, direction and authored extension.
				if take.id == "I02":
					for n in points.size(): points[n] *= .74
				paths.append(points)
			frames.append(paths)
		samples[take.id] = frames
	model.free()
	var bank := AnimationLibrary.new()
	for style in Kits.SOURCES:
		var path := kits.path_join(style+".scn.bin")
		if FileAccess.get_sha256(path) != Kits.SOURCES[style][3]:
			push_error("Unexpected kit "+style)
			quit(1)
			return
		var temp := "/tmp/iron-%s-%s.scn" % [OS.get_process_id(),style]
		var file := FileAccess.open(temp, FileAccess.WRITE)
		if not file:
			quit(1)
			return
		file.store_buffer(FileAccess.get_file_as_bytes(path).decompress_dynamic(8388608,FileAccess.COMPRESSION_GZIP))
		file.close()
		var scene := ResourceLoader.load(temp,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		DirAccess.remove_absolute(temp)
		if not scene:
			quit(1)
			return
		var kit := scene.instantiate()
		for id in samples:
			var clip := _bake(kit.get_node("Skeleton3D"),samples[id])
			# Keep each rapid turn within one compression page.
			clip.compress(65536,30)
			bank.add_animation(style+" "+id,clip)
		kit.free()
	print(bank.get_animation_list().size()," fitted clips, largest tip error ",worst," m")
	if bank.get_animation_list().size() != 102 or worst > .01:
		quit(1)
		return
	quit(ResourceSaver.save(bank,"res://combat/iron_arms.res",ResourceSaver.FLAG_COMPRESS))

func _bake(rig: Skeleton3D, frames: Array) -> Animation:
	var clip := Animation.new()
	clip.length = (frames.size()-1)/FPS
	for i in 4:
		var prefix: String = Kits.CHAINS[i]
		var first := rig.find_bone(prefix+"Socket")
		if first < 0: first = rig.find_bone(prefix+"00")
		var count := 20 if rig.find_bone(prefix+"20") >= 0 else 6
		var scale_track := clip.add_track(Animation.TYPE_SCALE_3D)
		var lengths := PackedFloat32Array()
		var total := 0.
		var axes := PackedVector3Array()
		var rotations: Array[Quaternion] = []
		for k in count:
			var path := NodePath("Skeleton3D:"+rig.get_bone_name(first+k))
			if k == 0: clip.track_set_path(scale_track,path)
			clip.track_set_path(clip.add_track(Animation.TYPE_ROTATION_3D),path)
			var offset := rig.get_bone_rest(first+k+1).origin
			total += offset.length()
			lengths.append(offset.length())
			axes.append(offset.normalized())
			rotations.append(Quaternion.IDENTITY)
		for f in frames.size():
			var source: PackedVector3Array = frames[f][i]
			var arc := PackedFloat32Array([0.])
			for k in 5: arc.append(arc[-1]+source[k].distance_to(source[k+1]))
			var deployment := arc[-1]/total
			var points := PackedVector3Array([Vector3.ZERO])
			# Resample at the kit's own hinge spacing along the source curve.
			var distance := 0.
			var segment := 0
			for length in lengths:
				distance += length*deployment
				while segment < 4 and distance > arc[segment+1]: segment += 1
				var u := inverse_lerp(arc[segment],arc[segment+1],distance)
				points.append(source[segment].lerp(source[segment+1],u))
			_fit(points,lengths,source[-1],deployment)
			worst = maxf(worst,points[-1].distance_to(source[-1]))
			clip.scale_track_insert_key(scale_track,f/FPS,Vector3.ONE*deployment)
			var parent := Quaternion.IDENTITY
			for k in count:
				# Transport each joint's roll across frames. Re-aiming from
				# rest every tick would flip the claw at antipodal directions.
				var axis := points[k].direction_to(points[k+1])
				var swing := Quaternion(rotations[k]*axes[k],axis)
				var absolute := (swing*rotations[k]).normalized()
				clip.rotation_track_insert_key(scale_track+1+k,f/FPS,(parent.inverse()*absolute).normalized())
				rotations[k] = absolute
				parent = absolute
	return clip

# FABRIK from the resampled elbow shape. Keep every segment rigid with
# one uniform deployment per socket, including the twenty-link tendril.
func _fit(points: PackedVector3Array, lengths: PackedFloat32Array, tip: Vector3, deployment: float) -> void:
	for pass_index in 24:
		points[-1] = tip
		for k in range(lengths.size()-1,-1,-1):
			points[k] = points[k+1]+points[k+1].direction_to(points[k])*lengths[k]*deployment
		points[0] = Vector3.ZERO
		for k in lengths.size():
			points[k+1] = points[k]+points[k].direction_to(points[k+1])*lengths[k]*deployment
		if points[-1].distance_to(tip) < .0002: break
