extends RefCounted
const UP=Vector3.UP
var age:=0.
var pose_weight:=0.
var handed:=1.
var contacts=PackedVector3Array()
func reset_joint(h,id:int,w:float):
	if id<0:return
	var rig:Skeleton3D=h.rig
	rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id).slerp(h.neutral_rotation(id),w))

func pose(h,flow:float,lean:float):
	var w:=pose_weight
	var rig:Skeleton3D=h.rig
	var hip:int=h.hips
	var size:=rig.get_bone_global_rest(hip).origin.y
	# One shallow compression on contact, then hold height relative to the rail.
	var height:=size*(.535-.078*flow-.024*(1.-smoothstep(.12,.46,age)))
	var root:=Vector3(handed*.046+lean*.33,height,-.093)
	rig.set_bone_pose_position(hip,rig.get_bone_pose_position(hip).lerp(root,w))
	rig.set_bone_pose_rotation(hip,rig.get_bone_pose_rotation(hip).slerp(
		Quaternion(UP,-handed*1.04)*h.neutral_rotation(hip),w))
	# Start from the suit's neutral skeleton every frame. A charge clip can
	# already have a folded spine, and unkeyed joints retain the last IK pose.
	for label in ["Spine","Spine1","Spine2","Neck","Head"]:
		reset_joint(h,h.bone(label),w)
	for prefix in ["Left","Right"]:
		for label in ["Shoulder","Arm","ForeArm","Hand","UpLeg","Leg","Foot","ToeBase"]:
			reset_joint(h,h.bone(prefix+label),w)
	for label in ["Spine","Spine1","Spine2"]:
		h.rotate_joint(h.bone(label),UP,handed*.14*w)
	h.rotate_joint(h.bone("Spine"),Vector3.RIGHT,(.43+.15*flow)*w)
	h.rotate_joint(h.bone("Spine1"),Vector3.RIGHT,.12*w)
	h.rotate_joint(h.bone("Spine2"),Vector3.BACK,(handed*(.22+.09*flow)-lean)*w)
	var neck:int=h.bone("Neck")
	if neck>=0:
		h.rotate_joint(neck,UP,handed*.29*w)
		h.rotate_joint(neck,Vector3.RIGHT,-(.26+.08*flow)*w)
	# Aim along travel in rig space, accounting for the parent's actual twist.
	var head:int=h.bone("Head")
	var facing:=rig.get_bone_global_rest(head).basis.orthonormalized()
	if not h.motion_neutral.is_empty():facing=Basis(h.motion_neutral[head])
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(head)).basis.orthonormalized()
	var gaze:=parent.transposed()*Basis(Vector3.RIGHT,.115)*facing
	rig.set_bone_pose_rotation(head,rig.get_bone_pose_rotation(head).slerp(gaze.get_rotation_quaternion(),w))
	contacts.clear()
	for left in [true,false]:
		var side:float=1. if left else -1.
		var front:=side*handed
		var prefix:String="Left" if left else "Right"
		var upper:int=h.bone(prefix+"UpLeg")
		var lower:int=h.bone(prefix+"Leg")
		var foot:int=h.bone(prefix+"Foot")
		var a:=rig.get_bone_global_pose(upper).origin
		var b:=rig.get_bone_global_pose(lower).origin
		var c:=rig.get_bone_global_pose(foot).origin
		var l1:=a.distance_to(b)
		var l2:=b.distance_to(c)
		var fwd:=Vector3(-handed*(.65-.18*front),0.,.71+.24*front).normalized()
		var sole:=Vector3(0.,0.,front*size*(.338+.045*flow))
		var goal:=sole+UP*size*.092-fwd*.043
		var axis:=(goal-a).normalized()
		var dist:=clampf(a.distance_to(goal),absf(l1-l2)+.005,l1+l2-.003)
		var run:=(l1*l1-l2*l2+dist*dist)/(2.*dist)
		var bend:=(fwd+Vector3.RIGHT*side*.36).slide(axis).normalized()
		var knee:=a+axis*run+bend*sqrt(maxf(0.,l1*l1-run*run))
		h.aim_leg(left,knee-a,goal-knee,w)
		var foot_basis:=rig.get_bone_global_rest(foot).basis.orthonormalized()
		if not h.motion_neutral.is_empty():foot_basis=Basis(h.motion_neutral[foot])
		var planted:=Basis(UP,atan2(fwd.x,fwd.z))*foot_basis
		var local:=rig.get_bone_global_pose(lower).basis.orthonormalized().transposed()*planted
		rig.set_bone_pose_rotation(foot,rig.get_bone_pose_rotation(foot).slerp(local.get_rotation_quaternion(),w))
		contacts.append(rig.to_global(rig.get_bone_global_pose(foot).origin+fwd*.043-UP*size*.092))
		var arm:int=h.bone(prefix+"Arm")
		var elbow:int=h.bone(prefix+"ForeArm")
		var wrist:int=h.bone(prefix+"Hand")
		# Reach past the forward knee and counterbalance with a trailing elbow.
		var balance:=side*lean*1.4+.06*sin(age*2.6+side)
		var reach:=Vector3(side*.66,-.64+balance,.45) if front>0. else Vector3(side*.43,.18+balance,-.88)
		var sweep:=Vector3(-side*.22,-.13+balance,.94) if front>0. else Vector3(side*.61,-.54+balance,-.55)
		h.aim_joint(arm,h.limb_direction(arm,elbow),reach,w)
		h.aim_joint(elbow,h.limb_direction(elbow,wrist),sweep,w)
	# Blending bent legs can briefly put the leading foot through the surface.
	if w<1.:
		var lift:=maxf(0.,-minf(rig.to_local(contacts[0]).y,rig.to_local(contacts[1]).y))
		if lift>0.:
			rig.set_bone_pose_position(hip,rig.get_bone_pose_position(hip)+UP*lift)
			for i in range(2):contacts[i]+=rig.global_basis.y*lift
