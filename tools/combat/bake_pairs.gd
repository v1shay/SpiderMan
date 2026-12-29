extends SceneTree
## Godot 4.7, from the repo root
## godot --headless --path game --script "$PWD/tools/combat/bake_pairs.gd"
## Original impact keys over the project's credited Kabiidev takes. See
## reaction_pairs.json and game/combat/SOURCES.txt for provenance and limits.
const Source = preload("export_takes.gd")
const BANK = preload("res://combat/moves.res")
const HENRY = preload("res://combat/henry.scn")
const LOCK = {
	"moves.res":"d71abca7a5775ea90d47bc5c767205543755d52a5ce9dbcae9955a881665eba2",
	"henry.scn":"014524785b0e7983897562c439499729afb4d65453f2064cc3499e6a6e52841f",
}
# Ordered like Henry's skeleton. The missing shoulders and middle spine
# contribute their full rotation to the next joint down the hierarchy.
const LABELS = ["", "Hips","Spine","Spine2","LeftArm","LeftForeArm","LeftHand",
	"RightArm","RightForeArm","RightHand","Neck","Head","LeftUpLeg","LeftLeg",
	"LeftFoot","RightUpLeg","RightLeg","RightFoot"]
# Take, peak seconds, chest and head offsets in degrees at impact, arm recoil.
# X folds forward, Y turns the shoulders and Z rolls away from the incoming side.
const KEYS = {
	"jab":["gwen_hit",.065,Vector3(-6,-5,3),Vector3(-12,-9,6),5.],
	"cross":["spot_hit",.09,Vector3(-10,-16,5),Vector3(-14,-9,5),12.],
	"hook":["spot_hit",.10,Vector3(-3,-24,12),Vector3(5,-19,12),15.],
	"gut":["gwen_hit",.115,Vector3(24,-9,5),Vector3(15,-2,0),-18.],
	"elbow":["gwen_hit",.075,Vector3(-8,-18,12),Vector3(-5,-24,11),8.],
	"butt":["spot_hit",.075,Vector3(-10,0,0),Vector3(-24,0,-2),10.],
	"stock":["homemade_hit",.115,Vector3(-14,-15,11),Vector3(-17,-8,18),22.],
	"knee":["gwen_hit",.10,Vector3(17,-8,12),Vector3(9,-3,7),-10.],
	"heel":["spot_hit",.105,Vector3(-13,-20,16),Vector3(-8,-18,9),21.],
	"boot":["homemade_hit",.125,Vector3(21,-2,1),Vector3(11,-5,0),-20.],
	"rise":["homemade_hit",.095,Vector3(-18,-6,4),Vector3(-24,-5,2),24.],
	"smash":["gwen_hit",.135,Vector3(26,-13,7),Vector3(19,-9,7),18.],
	"snare":["gwen_hit",.12,Vector3(-8,12,3),Vector3(13,7,-4),-26.],
	"catch":["spot_hit",.125,Vector3(16,13,-6),Vector3(9,12,-9),20.],
	"shot":["homemade_die",.075,Vector3(-13,-9,-2),Vector3(-15,-3,3),21.],
}
const PLAYER = ["jab","hook","gut","elbow","butt","stock","boot","shot"]
const TURN := Quaternion(Vector3.UP,PI)
var library := AnimationLibrary.new()

func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	for file in LOCK:
		if FileAccess.get_sha256("res://combat/"+file) != LOCK[file]:
			push_error("Unexpected pair source "+file)
			quit(1)
			return
	var model := HENRY.instantiate()
	var rig: Skeleton3D = model.get_node("Turn/Skeleton3D")
	root.add_child(model)
	var skin := FloorFit.new(rig)
	for key in KEYS:
		for fall in [false,true]:
			if key == "shot" and not fall: continue
			var label: String = key + (" down" if fall else "")
			var source: String = "homemade_die" if fall else KEYS[key][0]
			var clip := BANK.get_animation(source)
			# Use the complete project take. Daze and impulse have their own clocks.
			var duration := 1.12 if fall else (.66 if source == "homemade_hit" else .46)
			if key in PLAYER:
				library.add_animation("hero "+label, compose(clip, key, 1.05 if fall else duration, false))
			if key == "shot": continue
			for mirror in [false,true]:
				var neutral := compose(clip,key,duration,mirror)
				var fitted := bind_henry(neutral,rig,skin)
				library.add_animation(label+(" left" if mirror else ""),fitted)
	model.free()
	print("Paired takes ",library.get_animation_list().size())
	quit(ResourceSaver.save(library,"res://combat/paired_takes.res",ResourceSaver.FLAG_COMPRESS))

func compose(source: Animation, key: String, seconds: float, mirror: bool) -> Animation:
	var clip := Animation.new()
	clip.length = seconds
	var row: Array = KEYS[key]
	var steps := ceili(seconds*30.)
	var reflection := Basis.from_scale(Vector3(-1,1,1))
	for t in source.get_track_count():
		var bone := str(source.track_get_path(t).get_subname(0))
		var track := clip.add_track(source.track_get_type(t))
		var label := bone.replace("Left","@").replace("Right","Left").replace("@","Right") if mirror else bone
		clip.track_set_path(track,NodePath("Skeleton:"+label))
		var offset := Vector3.ZERO
		match bone:
			"Spine": offset = row[2]*.38
			"Spine2": offset = row[2]*.62
			"Head": offset = row[3]
			"LeftArm": offset = Vector3(0.,row[4],-row[4]*.5)
			"RightArm": offset = Vector3(0.,-row[4]*.65,row[4]*.35)
		var turn := Quaternion.from_euler(offset*PI/180.)
		for frame in steps+1:
			var phase := float(frame)/steps
			var at := phase*seconds
			if source.track_get_type(t) == Animation.TYPE_POSITION_3D:
				clip.position_track_insert_key(track,at,source.position_track_interpolate(t,phase*source.length))
				continue
			var peak: float = row[1] + (.03 if bone in ["LeftArm","RightArm"] else 0.)
			# The arms drag behind the blow. The shoulders rebound before the
			# source's unmodified recovery and terminal keys take over.
			var weight := smoothstep(0.,peak,at)-1.14*smoothstep(peak,peak+.13,at)+.14*smoothstep(peak+.13,peak+.26,at)
			var pose := Quaternion.IDENTITY.slerp(turn,weight)*source.rotation_track_interpolate(t,phase*source.length)
			if mirror: pose = (reflection*Basis(pose)*reflection).get_rotation_quaternion()
			clip.rotation_track_insert_key(track,at,pose.normalized())
	return clip

func bind_henry(source: Animation, rig: Skeleton3D, skin: FloorFit) -> Animation:
	var clip := Animation.new()
	clip.length = source.length
	var tracks := {}
	for i in source.get_track_count():
		if source.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			tracks[str(source.track_get_path(i).get_subname(0))] = i
	var rest := []
	for j in rig.get_bone_count():
		rest.append(rig.get_bone_global_rest(j).basis.orthonormalized().get_rotation_quaternion())
		if j == 0: continue
		var t := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(t,NodePath("Turn/Skeleton3D:"+rig.get_bone_name(j)))
	var hips := clip.add_track(Animation.TYPE_POSITION_3D)
	var path := NodePath("Turn/Skeleton3D:Hips_16")
	clip.track_set_path(hips,path)
	var height := source.find_track("Skeleton:Hips",Animation.TYPE_POSITION_3D)
	var origin := rig.get_bone_rest(1).origin
	var steps := ceili(source.length*30.)
	for frame in steps+1:
		var at := frame*source.length/steps
		var deltas := {"":Quaternion.IDENTITY}
		for label in Source.PARENT:
			deltas[label] = deltas[Source.PARENT[label]]*source.rotation_track_interpolate(tracks[label],at)
		var world := [rest[0]]
		for j in range(1,LABELS.size()):
			var q: Quaternion = TURN.inverse()*deltas[LABELS[j]]*TURN*rest[j]
			var local: Quaternion = world[rig.get_bone_parent(j)].inverse()*q
			world.append(q)
			clip.rotation_track_insert_key(j-1,at,local.normalized())
			rig.set_bone_pose_rotation(j,local.normalized())
		var center := origin+source.position_track_interpolate(height,at)*origin.y
		rig.set_bone_pose_position(1,center)
		center.y += maxf(0.,-.008-skin.lowest(rig))
		clip.position_track_insert_key(hips,at,center)
	return clip

# Correct each pose on the skinned mesh after reflection. A hip curve
# copied from a different edit can put the boots below the roof.
class FloorFit:
	var vertices: PackedVector3Array
	var bones: PackedInt32Array
	var weights: PackedFloat32Array
	var joints := PackedInt32Array()
	var bind: Array[Transform3D] = []
	var stride: int

	func _init(rig: Skeleton3D) -> void:
		var mesh: MeshInstance3D = rig.get_node("Body")
		var data := mesh.mesh.surface_get_arrays(0)
		vertices = data[Mesh.ARRAY_VERTEX]
		bones = data[Mesh.ARRAY_BONES]
		weights = data[Mesh.ARRAY_WEIGHTS]
		@warning_ignore("integer_division")
		stride = bones.size()/vertices.size()
		for b in mesh.skin.get_bind_count():
			var j := mesh.skin.get_bind_bone(b)
			joints.append(j if j >= 0 else rig.find_bone(mesh.skin.get_bind_name(b)))
			bind.append(mesh.skin.get_bind_pose(b))

	func lowest(rig: Skeleton3D) -> float:
		rig.force_update_all_bone_transforms()
		var poses: Array[Transform3D] = []
		for b in joints.size(): poses.append(rig.get_bone_global_pose(joints[b])*bind[b])
		var low := INF
		for i in vertices.size():
			var y := 0.
			for k in stride:
				var n := i*stride+k
				if weights[n] > 0.: y += (poses[bones[n]]*vertices[i]).y*weights[n]
			low = minf(low,y)
		return low
