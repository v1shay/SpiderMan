extends RefCounted

var max_error := 0.0


# Two-bone reach with mirrored elbow poles. Work in the rotating torso frame.
func arm(h, p, side, grip, free, pre):
	var u = h.bone(p + "Arm")
	var e = h.bone(p + "ForeArm")
	var w = h.bone(p + "Hand")
	var a = h.joint_position(u).distance_to(h.joint_position(e))
	var b = h.joint_position(e).distance_to(h.joint_position(w))
	var shoulder = h.joint_position(u)
	var d = grip - shoulder
	var line = d.normalized()
	var x = clampf((a * a - b * b + d.length_squared()) / (2 * d.length()), 0., a)
	var elbow = line * x + Vector3(side * .48, 0, -1).slide(line).normalized() * sqrt(maxf(0., a * a - x * x))
	var out = Vector3(side * .61, -.42 if side > 0 else .32, 1. if side < 0 else -.74)
	h.aim_joint(u, h.limb_direction(u, e), elbow.normalized().slerp(out.normalized(), free), 1.)
	var wrist = grip - h.joint_position(e)
	h.aim_joint(
		e,
		h.limb_direction(e, w),
		wrist.normalized().slerp(
			Vector3(side * .24, -.72 if side > 0 else .62, 1. if side < 0 else -.35).normalized(), free
		),
		1.
	)
	h.preview_wrist(
		p,
		Vector3(0, 1, -.04).lerp(out, free),
		Vector3.BACK.lerp(Vector3.DOWN, free),
		1.,
		.97,
		1.32 - free * 1.15 - pre * 1.18,
		.09
	)
	if free == 0.:
		max_error = maxf(max_error, h.joint_position(w).distance_to(grip))


# Returns the hip offset from the bar, before rotating into the travel plane.
func pose(h, ang, dt, pre, turn_angle):
	for i in h.pole_neutral.size():
		h.rig.set_bone_pose_rotation(i, h.pole_neutral[i])
	var fly = smoothstep(0., .36, dt)
	var recover = smoothstep(.32, .83, dt)
	var kick = sin(ang + .22)
	var fold = pow(maxf(0., sin(ang + .32)), 3.)
	var arch = cos(ang)
	var turn = turn_angle * fly
	h.basis = (
		Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -ang + fly * (fmod(ang, TAU) + 1.08 + .55 * recover))
	)
	for j in ["Spine", "Spine1", "Spine2"]:
		h.rotate_joint(h.bone(j), Vector3.RIGHT, .085 * kick + .045 * arch - .09 * fly)
	h.rotate_joint(h.bone("Neck"), Vector3.RIGHT, -.25 - .21 * fly)
	var mid = (h.joint_position(h.bone("LeftArm")) + h.joint_position(h.bone("RightArm"))) * .5
	var reach = (
		(
			h.joint_position(h.bone("LeftArm")).distance_to(h.joint_position(h.bone("LeftForeArm")))
			+ h.joint_position(h.bone("LeftForeArm")).distance_to(h.joint_position(h.bone("LeftHand")))
		)
		* (.975 - .19 * fold - .08 * pre)
	)
	var origin = Vector3(0, -reach - .082, -.036) - mid
	for side in [-1., 1.]:
		var p = "Left" if side > 0 else "Right"
		var thigh = .46 * kick + .67 * fold + .16 * arch + side * (.11 + .18 * pre)
		var bend = .22 + .48 * maxf(0., -kick) + .42 * fold + .26 * pre
		thigh = lerpf(thigh, 1.12 - .92 * recover if side > 0 else -.25 + .75 * recover, fly)
		bend = lerpf(bend, 1.48 - 1.10 * recover if side > 0 else .51 + .6 * recover, fly)
		h.aim_leg(
			side > 0,
			Vector3(side * .12, -cos(thigh), sin(thigh)),
			Vector3(side * .06, -cos(thigh - bend), sin(thigh - bend)),
			1.
		)
		var foot = h.bone(p + "Foot")
		h.aim_joint(
			foot,
			h.limb_direction(foot, h.bone(p + "ToeBase")),
			Vector3(side * .08, -cos(thigh - bend + .46), sin(thigh - bend + .46)),
			.85
		)
		arm(
			h,
			p,
			side,
			Vector3(.23 * side, -.082, -.036) - origin,
			smoothstep(0., .23, dt),
			smoothstep(0., .25, pre)
		)
	return Basis(Vector3.RIGHT, -ang) * (origin + h.joint_position(h.hips))
