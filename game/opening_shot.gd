extends RefCounted
## Shared camera, pose blending, retargeting and silk for offline opening shots.
const U=Vector3.UP
const R=Vector3.RIGHT
const B=Vector3.BACK
var origin: Vector3
var original_mask: int
var light_layers={}
var grade: ShaderMaterial
var menu
var eye
var h
var hang
var rig
var original_grade
var far_plane
var near_plane
var attacks={}
var clock=0.
var street

func bone(n):
	return rig.to_global(rig.get_bone_global_pose(h.bone(n)).origin)-origin

func align(at):
	h.global_position+=at-bone("Hips")

func camera(from,to,fov,roll=0.):
	eye.global_position=origin+from
	eye.global_basis=Basis.looking_at(to-from)*Basis(B,roll)
	eye.fov=fov

func sm(a,b,t):return smoothstep(a,b,t)

func prog(a,b,t):return clampf((t-a)/(b-a),0.,1.)

func sample_attack(name,phase):
	if not attacks.has(name):
		var motion=h.VenomMotion.library().get_animation(name.trim_prefix("mirror/"))
		var anim=h.VenomMotion.retarget_span(h,motion,Vector3(0.,motion.length,motion.length),name.begins_with("mirror/"))
		var bones=[]
		for j in anim.get_track_count():bones.append(rig.find_bone(anim.track_get_path(j).get_subname(0)))
		attacks[name]=[anim,bones]
	var clipdata=attacks[name]
	var anim=clipdata[0]
	var t=phase*anim.length
	rig.reset_bone_poses()
	for j in anim.get_track_count():
		var index=clipdata[1][j]
		if anim.track_get_type(j)==Animation.TYPE_ROTATION_3D:rig.set_bone_pose_rotation(index,anim.rotation_track_interpolate(j,t))
		elif anim.track_get_type(j)==Animation.TYPE_POSITION_3D:rig.set_bone_pose_position(index,anim.position_track_interpolate(j,t))

# Each channel is a monotone cubic Hermite curve. Stop at extrema but allow
# nonzero derivatives on both sides of a through-key, even on a time ramp.

func slope(keys,i,j):
	if i<=0 or i>=keys.size()-1:return 0.
	var l=keys[i-1]
	var m=keys[i]
	var r=keys[i+1]
	var a=(m[j]-l[j])/(m[0]-l[0])
	var b=(r[j]-m[j])/(r[0]-m[0])
	return 0. if a*b<=0. else 2.*a*b/(a+b)

func sample_key(keys,t,j):
	var i=0
	while i+2<keys.size() and keys[i+1][0]<t:i+=1
	var a=keys[i]
	var b=keys[i+1]
	var d=b[0]-a[0]
	var u=clampf((t-a[0])/d,0.,1.)
	return lerpf(a[j],b[j],u*u*(3.-2.*u))+d*u*(1.-u)*((1.-u)*slope(keys,i,j)-u*slope(keys,i+1,j))

func path(keys,t):
	return Vector3(ch(keys,t,1),ch(keys,t,2),ch(keys,t,3))

func take_pose():
	var q=hang.pose_rotations()
	q[h.hips]=(rig.global_basis*rig.get_bone_global_pose(h.hips).basis).orthonormalized().get_rotation_quaternion()
	return q

func mix_in(q,w):
	var parent=rig.global_basis
	var j=rig.get_bone_parent(h.hips)
	if j>=0:parent*=rig.get_bone_global_pose(j).basis
	q[h.hips]=parent.orthonormalized().get_rotation_quaternion().inverse()*q[h.hips]
	hang.blend_rotations(q,w)

func venom(name,phase,yaw=0.,pitch=0.,bank=0.):
	h.global_basis=Basis(U,PI-yaw)*Basis(R,pitch)*Basis(B,bank)
	sample_attack(name,phase)

func reach(index,direction,elbow,w):
	var upper=h.left_upper if index==0 else h.right_upper
	var lower=h.left_lower if index==0 else h.right_lower
	var hand=h.left_hand if index==0 else h.right_hand
	var inv=rig.global_basis.inverse()
	h.aim_joint(upper,h.limb_direction(upper,lower),inv*(direction+elbow),w)
	h.aim_joint(lower,h.limb_direction(lower,hand),inv*(direction-elbow),w)

func gaze(yaw,tilt,bank,w):
	var head=h.bone("Head")
	var parent=rig.global_basis*rig.get_bone_global_pose(rig.get_bone_parent(head)).basis
	var target=Basis(U,PI-yaw)*Basis(R,tilt)*Basis(B,bank)*rig.get_bone_global_rest(head).basis
	var local=(parent.orthonormalized().inverse()*target.orthonormalized()).get_rotation_quaternion()
	rig.set_bone_pose_rotation(head,rig.get_bone_pose_rotation(head).slerp(local,w))

func ch(keys,t,j=1): return sample_key(keys,t,j)

func transition(key,phase,yaw,weight,pitch=0.,bank=0.):
	var old=take_pose()
	venom(key,phase,yaw,pitch,bank)
	mix_in(old,1.-weight)

func web(left,pin,w,index=0):
	if w<=0.:return
	var start=bone("LeftHand" if left else "RightHand")
	if h.bone("LeftHandMiddle1" if left else "RightHandMiddle1")>=0:
		start=bone("LeftHandMiddle1" if left else "RightHandMiddle1")
	street.silk(index,start,pin,w)


func perch(t):
	venom("JumpAttackDescLand",.664+.02*sm(4.41,5.3,t),PI-.52)
	h.rotate_joint(h.bone("Spine"),R,.18)
	gaze(PI-.49+.326*sm(4.77,5.53,t),.21+.13*sm(4.85,5.54,t),-.09,.96)
