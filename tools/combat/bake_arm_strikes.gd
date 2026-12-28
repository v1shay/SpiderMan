extends SceneTree
## Run with -- /absolute/path/to/dist/arm_kits [verified Studio CDN directory].
## Only rotation keys and uniform socket scales ship. No second rig or mesh.
const CHAINS := ["L_High_", "R_High_", "L_Low_", "R_Low_"]
# First Studio ID, Guard / Reach source hashes, packed scene hash.
const SOURCES := {
	"alabaster": [5539,
		"71ba77d89f238950dcf367a6ff3e3f7a37c8db56f08ff4876886377f8b3e8f0f",
		"c3328105e9e62742cb815f7fcc5ca2033fa449942a8539a77018fa69335d28a0",
		"df48612a29330bdbba920e2fe17af8ae3dbc9dc3e0c63a3cedb8ad160c05e898"],
	"aurum": [5541,
		"eec8fb4d7d2f3c713fc9ca29d72f3f404f7611082f405e3127bdda06c0edd9ab",
		"51a963aa17b27554d9ad321cd1cefd308c692dd441c646d5c08853eeffcb756e",
		"bcf0d70c3b5aa1510e3c091a5e1a76e824bfd0dc4fa4e317e50ba0276e32bf8a"],
	"gunmetal": [5543,
		"c23462f8d5e50fef9cf06a2cc0fe28de4c50797f9b8cb93db72b8cd709f8f227",
		"383f9509a9c06127ec896e4df9351b6e3e1b2c748a59643bc85b66f5bde5ff41",
		"627f28261dfde3e5482909dd0675acc352395febfb7e6faf53080aebf113f8bc"],
	"ignition": [5545,
		"782c993d9bfa3e9f7660e8a759a881c2ac5caf8138b3b69817943e02f64656d6",
		"2dc65f0e42e54874c04733654d166390c75e195c3160603eb0f5e0857cafc50a",
		"25df6a844e0b30f2357ccadf27f5e6a420838a5f7523bd1199c44ba4a5da0175"],
	"tendril": [5547,
		"54e2c8e1795ef048072ec9ec05027b842fe004d0c6403a350a37622b8d61c84d",
		"259a14fb6821811acc55d436ec11a8942bcbf7214630ceded5d4d5104ea17355",
		"9e50b693674dbc7284667fbc3b1bc67146e5a9a7e7f76dcc306c917dc6bb5c06"],
	"voltage": [5549,
		"b9e2060feb86115bc40c73e58563f2d73166e50b71e7150f8872a927fb39da15",
		"53d3cfcbec1b7e753d9bc342c25d0ff3523eebffc25e449c5244f169de90e174",
		"56c31556c126b1ff1dca1d490d626b4472382fd0f16651f4b5d25ba0936ee079"],
}

# Time, blend towards Reach, deployment, upper and lower endpoints
# relative to each socket. +Z is the strike heading. Mirror X per side.
# Stagger the lower pair in depth to catch an opponent inside the upper arc.
const HOLD := [0., .15, .72, Vector3(1.05,.65,.24), Vector3(.86,-.16,.35)]
const TUCK := [1., 0., .015, Vector3(.02,.01,0.), Vector3(.01,-.01,0.)]
const KEYS := {
	"Raise": [
		[0., 0., .015, TUCK[3], TUCK[4]],
		[.45, 0., .42, Vector3(.72,.06,-.18), Vector3(.52,-.29,-.06)],
		[1., .15, .72, HOLD[3], HOLD[4]]],
	"Control": [
		HOLD,
		[.55, .6, .76, Vector3(.84,.43,.76), Vector3(.68,-.18,.63)],
		[1., .82, .79, Vector3(.51,.18,1.01), Vector3(.42,-.31,.92)]],
	"Arm cross": [
		HOLD,
		[.18, .25, .78, Vector3(1.48,.48,.03), Vector3(1.12,-.28,.13)],
		[.32, .63, .81, Vector3(1.18,.32,.66), Vector3(.94,-.30,.58)],
		[.43, .91, .82, Vector3(.54,.23,1.03), Vector3(.42,-.13,.53)],
		[.5, 1., .82, Vector3(-.09,.19,1.18), Vector3(-.05,.01,.64)],
		[.59, .87, .78, Vector3(-.48,.05,1.06), Vector3(-.36,.14,.52)],
		[.74, .48, .71, Vector3(.68,.26,.57), Vector3(.61,-.32,.46)],
		[.88, .08, .36, Vector3(.49,.08,-.01), Vector3(.39,-.13,.08)], TUCK],
	"Arm smash": [
		HOLD,
		[.22, .31, .82, Vector3(.71,1.58,.29), Vector3(.82,.92,.37)],
		[.36, .72, .86, Vector3(.41,1.55,.87), Vector3(.49,.97,.5)],
		[.5, 1., .83, Vector3(.03,.83,1.16), Vector3(.04,.51,.64)],
		[.57, .94, .81, Vector3(.06,.20,1.1), Vector3(.14,-.06,.52)],
		[.68, .68, .69, Vector3(.43,-.16,.89), Vector3(.51,-.22,.54)],
		[.86, .09, .39, Vector3(.56,.08,.13), Vector3(.46,-.13,.08)], TUCK],
}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(1); return
	var bank := AnimationLibrary.new()
	for style in SOURCES:
		var path := args[0].path_join(style+".scn.bin")
		if FileAccess.get_sha256(path) != SOURCES[style][3]:
			push_error("Unexpected scene "+style)
			quit(1)
			return
		var temp := "/tmp/bake-%d-%s.scn" % [OS.get_process_id(),style]
		var file := FileAccess.open(temp, FileAccess.WRITE)
		if not file: quit(1); return
		file.store_buffer(FileAccess.get_file_as_bytes(path).decompress_dynamic(8388608,FileAccess.COMPRESSION_GZIP))
		file.close()
		var scene := ResourceLoader.load(temp,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		DirAccess.remove_absolute(temp)
		if not scene: quit(1); return
		var kit := scene.instantiate() as Node3D
		var player: AnimationPlayer = kit.get_node("AnimationPlayer")
		for i in 2:
			var name_key := "Guard" if i == 0 else "Reach"
			var clip := player.get_animation(name_key)
			if args.size() > 1 and not _verified(args[1],style,i,name_key,clip):
				push_error("Source mismatch "+style+" "+name_key)
				kit.free()
				quit(1)
				return
		for move in KEYS:
			var clip := bake_pattern(kit, move)
			clip.set_meta("studio", SOURCES[style])
			if bank.add_animation(style+" "+move,clip) != OK: quit(1); return
		print(style," N", SOURCES[style][0], " Guard / Reach -> Raise, Control, Arm cross, Arm smash")
		kit.free()
	quit(ResourceSaver.save(bank,"res://combat/arm_strikes.res",ResourceSaver.FLAG_COMPRESS))

func _verified(path: String, style: String, i: int, take: String, clip: Animation) -> bool:
	var file := path.path_join("Gameplay/arm_kits/%s.glb/000%d - %s.res" % [style,i+1,take])
	if FileAccess.get_sha256(file) != SOURCES[style][i+1]: return false
	var original := load(file) as Animation
	if original.length != clip.length or original.get_track_count() != clip.get_track_count(): return false
	for n in clip.get_track_count():
		if original.track_get_path(n) != clip.track_get_path(n): return false
		for t in [0.,.75,1.5]:
			if not original.rotation_track_interpolate(n,t).is_equal_approx(clip.rotation_track_interpolate(n,t)): return false
	return true

func bake_pattern(kit: Node3D, move: String) -> Animation:
	var rig: Skeleton3D = kit.get_node("Skeleton3D")
	var player: AnimationPlayer = kit.get_node("AnimationPlayer")
	var guard := player.get_animation("Guard")
	var reach := player.get_animation("Reach")
	var clip := Animation.new()
	for prefix in CHAINS:
		var first := rig.find_bone(prefix+"Socket")
		var count := 6
		if first < 0:
			first = rig.find_bone(prefix+"00")
			count = 20
		var side := -1. if prefix.begins_with("L") else 1.
		var high: bool = "High" in prefix
		var scale_track := clip.add_track(Animation.TYPE_SCALE_3D)
		var lengths := PackedFloat32Array()
		var offsets := PackedVector3Array()
		var folded: Array[Quaternion] = []
		var extended: Array[Quaternion] = []
		for k in count:
			var path := NodePath("Skeleton3D:"+rig.get_bone_name(first+k))
			if k == 0: clip.track_set_path(scale_track,path)
			clip.track_set_path(clip.add_track(Animation.TYPE_ROTATION_3D),path)
			folded.append(guard.rotation_track_interpolate(guard.find_track(path,Animation.TYPE_ROTATION_3D),1.5))
			extended.append(reach.rotation_track_interpolate(reach.find_track(path,Animation.TYPE_ROTATION_3D),.75))
			offsets.append(rig.get_bone_rest(first+k+1).origin)
			lengths.append(offsets[k].length())
		for key in KEYS[move]:
			var end: Vector3 = key[3 if high else 4]
			end.x *= side
			var points := PackedVector3Array([Vector3.ZERO])
			var turn := Quaternion.IDENTITY
			for k in count:
				turn *= folded[k].slerp(extended[k],key[1])
				points.append(points[-1]+turn*offsets[k])
			_fit(points,lengths,end,key[2],side)
			clip.scale_track_insert_key(scale_track,key[0],Vector3.ONE*key[2])
			var parent := Quaternion.IDENTITY
			for k in count:
				var absolute := Quaternion(offsets[k].normalized(),(points[k+1]-points[k]).normalized())
				clip.rotation_track_insert_key(scale_track+1+k,key[0],parent.inverse()*absolute)
				parent = absolute
			if key[0] == .5 and high: clip.set_meta("reach",points[-1].z)
	return clip

# Keep the source elbow curve and route it outside the shoulder. Alternating
# tip/socket passes preserve segment lengths at the authored deployment.
func _fit(points: PackedVector3Array, lengths: PackedFloat32Array, end: Vector3, deployment: float, side: float) -> void:
	var count := lengths.size()
	var delta := end - points[-1]*deployment
	for k in range(1,count+1):
		var u := k/float(count)
		points[k] = points[k]*deployment + u*delta + Vector3(side*.44,.14,-.24)*sin(PI*u)*deployment
	for iteration in 32:
		points[count] = end
		for k in range(count-1,-1,-1):
			points[k] = points[k+1]+points[k+1].direction_to(points[k])*lengths[k]*deployment
		points[0] = Vector3.ZERO
		for k in count:
			points[k+1] = points[k]+points[k].direction_to(points[k+1])*lengths[k]*deployment
		if points[-1].distance_to(end) < .0002: break
