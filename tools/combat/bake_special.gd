extends SceneTree
## Godot 4.7, from the repository root
## godot --headless --path game --script "$PWD/tools/combat/bake_special.gd"
## Bake the keyed poses once. The runtime only sees ordinary neutral tracks.
const Keys = preload("bake_special_keys.gd")
const Export = preload("export_takes.gd")
const FIXTURE := "3d9ae70b40c7e090b6c9126ca66cc8415239c77e789497769b8848068a62af21"
const BANK := "res://combat/special_v1.res"
var rest := {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../tools/fixtures/striker.scn")
	if FileAccess.get_sha256(path) != FIXTURE:
		push_error("Missing or changed striker bind pose")
		quit(1)
		return
	var model: Node3D = load(path).instantiate()
	var rig: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for label in Export.PARENT:
		var bone := rig.find_bone("mixamorig8_" + label)
		rest[label] = rig.get_bone_global_rest(bone).origin
	model.free()
	var bank := AnimationLibrary.new()
	for move in Keys.TAKES:
		var clip := _bake(Keys.TAKES[move])
		clip.set_meta("source", "tools/combat/bake_special_keys.gd")
		clip.set_meta("sha256", FileAccess.get_sha256("res://../tools/combat/bake_special_keys.gd"))
		clip.set_meta("bind_sha256", FIXTURE)
		clip.set_meta("version", 1)
		clip.set_meta("family", move)
		bank.add_animation(move, clip)
	quit(ResourceSaver.save(bank, BANK, ResourceSaver.FLAG_COMPRESS))

# Cubic in source frame time. Clamp tangent overshoot at the ankle plants.
func _key(rows: Array, frame: int) -> Array:
	var index := 0
	while frame > rows[index+1][0]: index += 1
	var before: Array = rows[maxi(0,index-1)]
	var a: Array = rows[index]
	var b: Array = rows[index+1]
	var after: Array = rows[mini(index+2,rows.size()-1)]
	var span: float = b[0]-a[0]
	var t: float = (frame-a[0])/span
	var values := []
	for column in range(1, a.size()):
		var point := Vector3.ZERO
		for axis in a[column].size():
			var start: float = a[column][axis]
			var end: float = b[column][axis]
			var v0: float = span * (end-before[column][axis]) / (b[0]-before[0])
			var v1: float = span * (after[column][axis]-start) / (after[0]-a[0])
			var value := lerpf(start, end, smoothstep(0.,1.,t)) + t*(1.-t)*(v0*(1.-t)-v1*t)
			if column >= 5: value = clampf(value, minf(start,end), maxf(start,end))
			if column == 7: values.append(value)
			else: point[axis] = value
		if column != 7: values.append(point * (PI/180. if column == 2 else .01))
	return values

func _bake(rows: Array) -> Animation:
	var clip := Animation.new()
	clip.length = rows.back()[0]/30.
	var tracks := {}
	for label in Export.PARENT:
		tracks[label] = clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(tracks[label], NodePath("Skeleton:" + label))
	var hips := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(hips, "Skeleton:Hips")
	for frame in rows.back()[0]+1:
		var key := _key(rows, frame)
		var turns := _solve(key)
		var at: float = frame/30.
		clip.position_track_insert_key(hips, at, (key[0] - rest.Hips)/rest.Hips.y)
		for label in tracks:
			var parent: Basis = turns.get(Export.PARENT[label], Basis.IDENTITY)
			var delta: Basis = parent.inverse() * turns[label]
			clip.rotation_track_insert_key(tracks[label], at, delta.orthonormalized().get_rotation_quaternion())
	return clip

# Resolve a bone's twist from the plane of its hinge, including at extension.
static func _axes(along: Vector3, hinge: Vector3) -> Basis:
	var x := along.normalized()
	var y := hinge.slide(x).normalized()
	return Basis(x,y,x.cross(y))

func _chain(turns: Dictionary, upper: String, lower: String, tip: String,
		start: Vector3, goal: Vector3, pole: Vector3, axis: Vector3) -> void:
	var a: Vector3 = rest[lower]-rest[upper]
	var b: Vector3 = rest[tip]-rest[lower]
	var line := start.direction_to(goal)
	var distance := clampf(start.distance_to(goal), absf(a.length()-b.length())+.01, a.length()+b.length()-.001)
	var projection := (a.length_squared()-b.length_squared()+distance*distance)/(2.*distance)
	var elbow := line*projection + pole.slide(line).normalized()*sqrt(maxf(0.,a.length_squared()-projection*projection))
	var hinge := elbow.cross(line).normalized()
	turns[upper] = _axes(elbow, hinge) * _axes(a,axis).inverse()
	turns[lower] = _axes(line*distance-elbow, hinge) * _axes(b,axis).inverse()

func _solve(key: Array) -> Dictionary:
	var chest: Vector3 = key[1]
	var turns := {
		"Hips": Basis.from_euler(chest * Vector3(.27,.47,.29)),
		"Spine": Basis.from_euler(chest * .62),
		"Spine1": Basis.from_euler(chest * .87),
		"Spine2": Basis.from_euler(chest),
		"Neck": Basis.from_euler(chest * .52),
		"Head": Basis.from_euler(chest * .17),
	}
	var spine: Vector3 = key[0]
	for label in ["Spine", "Spine1", "Spine2"]:
		var parent: String = Export.PARENT[label]
		spine += turns[parent]*(rest[label]-rest[parent])
	for i in 2:
		var side := "Left" if i == 0 else "Right"
		var sign_x := 1. if i == 0 else -1.
		var shoulder := side+"Shoulder"
		var arm := side+"Arm"
		var wrist: Vector3 = key[2+i]
		var socket: Vector3 = spine + turns.Spine2*(rest[shoulder]-rest.Spine2)
		var shrug := clampf((wrist.y-socket.y)*.9, 0., .54)
		var protract := clampf((wrist.z-socket.z)*.62, -.15, .38)
		turns[shoulder] = turns.Spine2 * Basis.from_euler(Vector3(0., -sign_x*protract, sign_x*shrug))
		var origin: Vector3 = socket + turns[shoulder]*(rest[arm]-rest[shoulder])
		_chain(turns, arm, side+"ForeArm", side+"Hand", origin, wrist,
			Vector3(sign_x*.80,-1.,lerpf(-1.65,-.50,smoothstep(-.23,.18,wrist.z-origin.z))), Vector3.DOWN*sign_x)
		turns[side+"Hand"] = turns[side+"ForeArm"]
		var thigh := side+"UpLeg"
		var hip: Vector3 = key[0] + turns.Hips*(rest[thigh]-rest.Hips)
		var ankle: Vector3 = key[4+i]
		var knee := (ankle-hip).cross(Vector3.RIGHT).normalized() + Vector3.RIGHT*sign_x*.29
		_chain(turns, thigh, side+"Leg", side+"Foot", hip, ankle, knee, Vector3.RIGHT)
		turns[side+"Foot"] = Basis.from_euler(Vector3(key[6+i*2], key[7+i*2], 0.) * PI/180.)
		turns[side+"ToeBase"] = turns[side+"Foot"]
	return turns
