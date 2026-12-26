extends RefCounted
const UP=Vector3.UP
var age:=0.
var travel:=0.
var pose_weight:=0.
var handed:=1.
var contacts=PackedVector3Array()
func pose(h,flow:float,beat:float,lean:float):
	var w:=pose_weight
	var rig:Skeleton3D=h.rig
	var hip:int=h.hips
	var size:=rig.get_bone_global_rest(hip).origin.y
	var height:=size*(.720-.143*flow+.033*beat-.088*exp(-age*6.))
	var root:=Vector3(lean*.43,height,-.030)
	rig.set_bone_pose_position(hip,rig.get_bone_pose_position(hip).lerp(root,w))
	rig.set_bone_pose_rotation(hip,rig.get_bone_pose_rotation(hip).slerp(
		Quaternion(UP,-handed*1.04)*h.neutral_rotation(hip),w))
	h.rotate_joint(h.bone("Spine1"),UP,handed*.22*w)
	h.rotate_joint(h.bone("Spine"),Vector3.RIGHT,(.26+.27*flow+.06*beat)*w)
	h.rotate_joint(h.bone("Spine2"),Vector3.BACK,handed*(.235+.10*flow)*w)
	h.rotate_joint(h.bone("Head"),Vector3.RIGHT,-(.15+.27*flow)*w)
	h.rotate_joint(h.bone("Spine2"),Vector3.BACK,(-lean+.052*beat)*w)
	h.rotate_joint(h.bone("Head"),UP,handed*.75*w)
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
		var sole:=Vector3(0.,0.,front*size*(.275+.065*flow))
		var goal:=sole+UP*size*.092-fwd*.043
		var axis:=(goal-a).normalized()
		var dist:=clampf(a.distance_to(goal),absf(l1-l2)+.005,l1+l2-.003)
		var run:=(l1*l1-l2*l2+dist*dist)/(2.*dist)
		var bend:=(fwd+Vector3.RIGHT*side*.24).slide(axis).normalized()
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
		var balance:=side*(lean*1.9+.17*beat)+.10*sin(travel*.21+side)
		h.aim_joint(arm,h.limb_direction(arm,elbow),Vector3(side*.48,-.49+balance-.18*front,front*.82-.19*flow),w*.94)
		h.aim_joint(elbow,h.limb_direction(elbow,wrist),Vector3(side*.29-handed*.29,-.44+balance+.26*flow+.31*front,front*.68-.31*flow),w*.91)
