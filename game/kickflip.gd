extends RefCounted
# The original deck and skater share a single clock. Use the four boot
# landmarks as the moving frame so different leg lengths don't leave a gap.
const TAKE: Animation = preload("res://assets/kickflip/flip.res")
const DECK: ArrayMesh = preload("res://assets/kickflip/deck.res")
var feet := PackedInt32Array()
var mapping := PackedInt32Array()
var rests: Array[Basis] = []
var parents := PackedInt32Array()
var start_exit: Transform3D
var exit_ready := false
var spin := 0.
var facing := false
var grip_id := -1

func setup(hero, flair):
	var rig: Skeleton3D = hero.rig
	grip_id = hero.bone("LeftHand")
	var board := MeshInstance3D.new()
	board.mesh = DECK
	hero.model.add_child(board)
	board.hide()
	flair.prop = board
	for key in ["LeftFoot","RightFoot","LeftToeBase","RightToeBase"]:
		feet.append(hero.bone(key))
	for track in TAKE.get_track_count()-2:
		var joint: int = hero.bone(str(TAKE.track_get_path(track).get_subname(0)))
		if joint < 0: continue
		mapping.append(track)
		rests.append(rig.get_bone_global_rest(joint).basis.orthonormalized())
		parents.append(flair.joints.find(rig.get_bone_parent(joint)))
		flair.joints.append(joint)

func render(f, eye: Camera3D, u: float):
	var rig: Skeleton3D = f.skeleton
	var t := clampf((u-.24)/.48,0.,1.)
	var mix_in := smoothstep(0.,.245,u)
	var mix_out := smoothstep(.72,1.,u)
	var weight := mix_in*(1.-mix_out)
	if not facing:
		var viewer := rig.global_basis.inverse()*eye.global_basis.z
		spin = fposmod(atan2(viewer.x,viewer.z)+1.15,TAU)
		facing = true
	var bank := (.42-.85*t)*weight
	var turn := Basis(Vector3.UP,spin*mix_in+(TAU-spin)*mix_out)*Basis(Vector3.RIGHT,bank)
	var poses: Array[Basis] = []
	f.base.resize(mapping.size())
	for i in mapping.size():
		var j: int = f.joints[i]
		var pose := Basis(TAKE.rotation_track_interpolate(mapping[i],t))*rests[i]
		poses.append(pose)
		var q := rig.get_bone_pose_rotation(j)
		f.base[i] = Vector4(q.x,q.y,q.z,q.w)
		var local := poses[parents[i]].inverse()*pose if parents[i]>=0 else pose
		var result := q.slerp(local.get_rotation_quaternion(),weight)
		if i == 0: result = turn.get_rotation_quaternion()*result
		rig.set_bone_pose_rotation(j,result)
	var board: MeshInstance3D = f.prop
	board.visible = u>.09 and u<.96
	if not board.visible: return
	var mid := Vector3.ZERO
	for j in feet:
		if j>=0: mid += rig.get_bone_global_pose(j).origin*.25
	var axis := turn * Basis(TAKE.rotation_track_interpolate(TAKE.get_track_count()-2,t))
	var offset := turn * TAKE.position_track_interpolate(TAKE.get_track_count()-1,t)
	var deck := Transform3D(axis,mid+offset-axis.y*.07211)
	var entry := 1.-smoothstep(.09,.245,u)
	if entry>0. and grip_id>=0:
		var grip := rig.get_bone_global_pose(grip_id).origin
		deck.basis = deck.basis.rotated(turn.x,entry*1.3)
		deck.origin = deck.origin.lerp(grip+deck.basis.z*.26,entry)
	if u>=.72 and not exit_ready:
		start_exit = deck
		exit_ready = true
	if exit_ready:
		var dt: float = (u-.72)*f.duration
		deck = start_exit
		deck.origin += start_exit.basis * Vector3(dt*2.,-dt*(1.6+6.*dt),dt*5.)
		deck.basis = deck.basis.rotated(start_exit.basis.x,-dt*4.)
	board.global_transform = rig.global_transform*deck
