extends RefCounted

const FULL_TIME := .68
const UP := Vector3.UP
const Arc = preload("res://swing_profile.gd")
const FINGERS := {"Index":-.31, "Middle":-.07, "Ring":.15, "Pinky":.42}
var strength := 0.
var age := 0.
var acrobatic := false
var twist := false
var vertical := false
var turn_end := 0.
var camera_load := 0.
var camera_rise := 0.

static func power(held: float) -> float:
	# Leave a tap window before the knees start loading.
	return smoothstep(.075, FULL_TIME, held)

func stop() -> void:
	strength = 0.
	age = 0.
	twist = false
	vertical = false

func launch(charge: float, tag: String, incoming: Vector3, wish: Vector3, facing: Vector3, assisted := false) -> Vector3:
	strength = charge
	age = 0.
	var stationary := wish.length_squared() <= .02 and incoming.length_squared() < .16
	var rise := 12. + 21. * charge
	var lift := .6 if assisted else 1.
	vertical = charge > .4 and stationary
	if vertical:
		# Complete the turn early enough to open into falling idle at the apex.
		rise *= lift
		turn_end = .76 * rise / Arc.AIR_GRAVITY
		return UP * rise
	acrobatic = tag in ["miles", "miles_hood"]
	var running := smoothstep(2., 8., incoming.length())
	var course := wish.normalized() if wish.length_squared() > .02 else facing
	var stride := lerpf(5., 19., wish.length()) + running * 10.
	var carry := Vector3.ZERO if stationary else incoming.lerp(course * maxf(stride, incoming.length()), charge)
	if assisted and not stationary:
		carry = incoming + .45 * (carry - incoming)
	return carry + UP * ((rise + incoming.length() * .17) * lift)

func camera(dt: float, held: float) -> void:
	var rise := strength * smoothstep(0., .19, age) * (1. - smoothstep(.36, 1.2, age))
	camera_load = lerpf(camera_load, power(held), 1. - exp(-15. * dt))
	camera_rise = lerpf(camera_rise, rise, 1. - exp(-13. * dt))

func render(hero, feet: Vector3, facing: Vector3, held: float, pace: float) -> void:
	var charging := held >= 0.
	var amount := power(held) if charging else strength
	if amount <= .001:
		return
	if vertical:
		if age <= turn_end:
			_twirl(hero, feet, facing)
		return
	var planted := (1. - smoothstep(.1, 2.45, pace)) if charging else 0.
	if planted >= .999:
		_coil(hero, feet, facing, smoothstep(.0, .92, amount))
		return
	if age >= .55:
		return
	var basis: Basis = hero.rig.global_basis.inverse()
	var forward := (basis * facing).normalized()
	var lateral := facing.cross(UP)
	var right := (basis * lateral).normalized()
	var up := (basis * UP).normalized()
	var drive := smoothstep(0., .084, age)
	var open := smoothstep(.11, .36, age)
	var influence := smoothstep(.0, .54, amount) * (1. - smoothstep(.24, .42 if acrobatic else .55, age)) * (1. - planted)
	var plant := (1. - smoothstep(.1, 3.1, pace)) if charging else 0.
	var sink := amount * (1. - drive)
	var lean := lerpf(.50, 1.18, amount) * (1. - drive)
	var spine: int = hero.bone("Spine2")
	var neck: int = hero.bone("Neck")
	var head: int = hero.bone("Head")
	var lead := -1. if acrobatic else 1.
	# Keep the gait's own contacts at speed. At rest, brace the front leg
	# and bring the opposite shoulder low over the bent knee.
	if charging or drive < 1.:
		var hip: Vector3 = hero.rig.to_global(hero.rig.get_bone_global_pose(hero.hips).origin)
		hero.global_position.y += (feet.y + .91 - .49 * sink - hip.y) * influence * (plant if charging else 1. - drive)
	var hips_axis: Vector3 = hero.limb_direction(hero.bone("LeftUpLeg"), hero.bone("RightUpLeg"))
	hero.aim_joint(hero.hips, hips_axis, right + forward * .12 * lead, influence * plant)
	var chest := up + forward * (lean + .12 * open) + right * (.20 * lead * sink)
	hero.aim_joint(hero.hips, hero.limb_direction(hero.hips, spine), chest, influence)
	hero.aim_joint(spine, hero.limb_direction(hero.left_upper, hero.right_upper), right + forward * .24 * lead, influence * sink)
	if mini(neck, head) >= 0:
		hero.aim_joint(neck, hero.limb_direction(neck, head), up + forward * .35, influence)
		var rest: Basis = hero.rig.get_bone_global_rest(head).basis.orthonormalized()
		var current: Basis = hero.rig.get_bone_global_pose(head).basis.orthonormalized()
		hero.aim_joint(head, current * rest.transposed() * forward, forward + up * .20, influence)
	for i in 2:
		var left := i == 0
		var side := -1. if left else 1.
		var near := side == lead
		var out := right * side
		var upper: int = hero.left_upper if left else hero.right_upper
		var lower: int = hero.left_lower if left else hero.right_lower
		var hand: int = hero.left_hand if left else hero.right_hand
		if plant > 0.:
			var foot := feet + lateral * side * .34 + facing * (.31 if near else -.09)
			hero.lock_web_foot(left, foot, facing + lateral * side * .34, plant * influence)
		if not charging:
			var thigh := -up - forward * .39 if near else forward + out * .28 + up * .15
			var shin := -up - forward * (.34 if near else .95)
			hero.aim_leg(left, thigh.lerp(forward * .72 + out * .43 - up * .45, open),
				shin.lerp(-forward * .91 - up * .49, open), drive * influence)
		var arm := -up + out * .18 if near else -forward * .60 + out * 1.12 + up * .18
		var forearm := forward * .48 - up if near else -forward * .46 - up * .66 + out * .64
		# Punch one elbow forward opposite the rising knee. Let the other
		# arm trail and open both arms as the existing flight pose takes over.
		var pump := forward + up * .43 + out * .23 if near else -forward - up * .6 + out * .5
		var reach := up + forward * .18 if near else -up + forward * .23
		arm = arm.lerp(pump, drive).lerp(out + forward * (.52 if near else -.24), open)
		forearm = forearm.lerp(reach, drive).lerp(out * .51 - up * .75 + forward * .39, open)
		var weight := influence * (lerpf(.55, 1., plant) if charging else 1.)
		hero.aim_joint(upper, hero.limb_direction(upper, lower), arm, weight)
		hero.aim_joint(lower, hero.limb_direction(lower, hand), forearm, weight)

	if planted > .001:
		_coil(hero, feet, facing, planted * smoothstep(.0, .92, amount))

# A three-point stance. The left knee takes the weight while the right leg
# slides out and the right hand meets the floor underneath the shoulder.
func _coil(hero, feet: Vector3, facing: Vector3, weight: float) -> void:
	var basis: Basis = hero.rig.global_basis.inverse()
	var side := facing.cross(UP)
	var right := (basis * side).normalized()
	var forward := (basis * facing).normalized()
	var up := (basis * UP).normalized()
	var hip: Vector3 = hero.rig.to_global(hero.rig.get_bone_global_pose(hero.hips).origin)
	hero.global_position += (feet + UP * .415 - side * .08 - facing * .09 - hip) * weight
	var spine: int = hero.bone("Spine2")
	hero.aim_joint(hero.hips, hero.limb_direction(hero.bone("LeftUpLeg"),hero.bone("RightUpLeg")), right, weight)
	var waist: int = hero.bone("Spine")
	var ribs: int = hero.bone("Spine1")
	hero.aim_joint(hero.hips, hero.limb_direction(hero.hips, waist), up * .87 + forward * .76 - right * .39, weight)
	hero.aim_joint(waist, hero.limb_direction(waist, ribs), up * .80 + forward * .86 - right * .39, weight)
	hero.aim_joint(ribs, hero.limb_direction(ribs, spine), up * .77 + forward * .90 - right * .38, weight)
	hero.aim_joint(spine, hero.limb_direction(hero.left_upper,hero.right_upper), right + forward * .49 - up * .37, weight)
	_look(hero, up, forward + right * .35, weight)
	hero.lock_web_foot(true, feet - side * .42 + facing * .24, facing - side * .58,
		weight, -right * 1.1 + forward * .76 + up * .29)
	hero.lock_web_foot(false, feet + side * .991 - facing * .17, side + facing * .26,
		weight, up * .6 + forward * .66)
	var support := feet + side * .005 + facing * .39 + UP * .105
	hero.align_grip(false, support, 1., weight, true, right * .77 - forward)
	var middle: int = hero.bone("RightHandMiddle1")
	if middle >= 0:
		hero.aim_joint(hero.right_hand, hero.limb_direction(hero.right_hand, middle), forward * .83 - up * .48, weight)
		var index: int = hero.bone("RightHandIndex1")
		var pinky: int = hero.bone("RightHandPinky1")
		if mini(index,pinky) >= 0:
			var axis: Vector3 = hero.limb_direction(hero.right_hand,middle).normalized()
			var across: Vector3 = hero.limb_direction(index,pinky).slide(axis).normalized()
			hero.rotate_joint(hero.right_hand,axis,across.signed_angle_to(right.slide(axis).normalized(),axis) * weight)
		for finger: String in FINGERS:
			var joint: int = hero.bone("RightHand" + finger + "1")
			var next: int = hero.bone("RightHand" + finger + "2")
			var tip: int = hero.bone("RightHand" + finger + "3")
			if mini(joint, mini(next, tip)) < 0:
				continue
			var finger_dir: Vector3 = (forward + right * FINGERS[finger]).normalized()
			var point: Vector3 = hero.rig.get_bone_global_pose(joint).origin
			var pivot: Vector3 = hero.rig.get_bone_global_pose(next).origin
			var span := point.distance_to(pivot) + pivot.distance_to(hero.rig.get_bone_global_pose(tip).origin)
			var height: float = hero.rig.to_global(point).y - feet.y
			var descent := clampf((height - .014) / (span * hero.rig.global_basis.y.length()), .05, .95)
			var plant := finger_dir * sqrt(1. - descent * descent) - up * descent
			hero.aim_joint(joint, hero.limb_direction(joint,next), plant, weight)
			hero.aim_joint(next, hero.limb_direction(next,tip), plant, weight)
	hero.aim_joint(hero.left_upper, hero.limb_direction(hero.left_upper,hero.left_lower), -right - forward * .37 + up * .12, weight)
	hero.aim_joint(hero.left_lower, hero.limb_direction(hero.left_lower,hero.left_hand), -right - forward * .19 - up * .17, weight)

func _look(hero, up: Vector3, direction: Vector3, weight: float) -> void:
	var neck: int = hero.bone("Neck")
	var head: int = hero.bone("Head")
	if mini(neck,head) < 0:
		return
	hero.aim_joint(neck,hero.limb_direction(neck,head),up + direction * .26,weight)
	var rest: Basis = hero.rig.get_bone_global_rest(head).basis.orthonormalized()
	var current: Basis = hero.rig.get_bone_global_pose(head).basis.orthonormalized()
	hero.aim_joint(head,current * rest.transposed() * Vector3.BACK,direction + up * .09,weight)

func _twirl(hero, feet: Vector3, facing: Vector3) -> void:
	var basis: Basis = hero.rig.global_basis.inverse()
	var forward := (basis * facing).normalized()
	var right := (basis * facing.cross(UP)).normalized()
	var up := (basis * UP).normalized()
	var t := clampf(age / turn_end, 0., 1.)
	var lift := smoothstep(0., .145, age)
	if lift < 1.:
		_coil(hero, feet, facing, (1. - lift) * smoothstep(.0, .92, strength))
	# Arms gather as the rotation accelerates. Open from the chest first,
	# with the palms and trailing ankle finishing the turn after the hips.
	var fold := smoothstep(.11, .42, t) * (1. - smoothstep(.58, .85, t))
	var reach := smoothstep(.56, .93, t)
	var unfurl := smoothstep(.70, 1., t)
	var spin := smoothstep(.07, 1., t)
	var spine: int = hero.bone("Spine2")
	hero.aim_joint(hero.hips, hero.limb_direction(hero.bone("LeftUpLeg"),hero.bone("RightUpLeg")), right, lift)
	hero.aim_joint(hero.hips, hero.limb_direction(hero.hips, spine), up + forward * (.45 * fold + .29 * reach) - right * (.16 - .32 * reach), lift)
	hero.aim_joint(spine, hero.limb_direction(hero.left_upper,hero.right_upper), right + forward * (.46 - .79 * reach), lift)
	_look(hero, up, forward + up * (.44 - .83 * reach) - right * (.48 * fold), lift)
	for left in [true,false]:
		var out := -right if left else right
		var arm: int = hero.left_upper if left else hero.right_upper
		var elbow: int = hero.left_lower if left else hero.right_lower
		var hand: int = hero.left_hand if left else hero.right_hand
		var pump := out * .44 - up * .83 - forward * .48 if left else up + forward * .64 + out * .27
		var wrist := forward * .47 - up if left else up - forward * .12
		var elbow_dir := pump.lerp(forward * .85 - up * .64 + out * .21, fold)
		var hand_dir := wrist.lerp(-out * .87 + forward * .41 + up * (.74 if left else .33), fold)
		hero.aim_joint(arm, hero.limb_direction(arm,elbow), elbow_dir.lerp(out - forward * .33 + up * (.42 * unfurl if not left else -.21), reach), lift)
		hero.aim_joint(elbow, hero.limb_direction(elbow,hand), hand_dir.lerp(out + forward * .24 + up * (.54 * unfurl if not left else -.54), reach), lift)
		var thigh := forward + out * .29 + up * (.17 + .23 * fold) if left else -up - forward * (.21 + .18 * fold) + out * .15
		var shin := -up - forward * (1.24 if left else .18)
		var open_knee := forward + out * .57 - up * .23 if left else -up + out * .37 - forward * .46
		var trailing := -up * .46 - forward - out * .52 if left else -up - forward * .37
		hero.aim_leg(left, thigh.lerp(open_knee,reach), shin.lerp(trailing,reach),lift)
		var ankle: int = hero.bone("LeftFoot" if left else "RightFoot")
		var toe: int = hero.bone("LeftToeBase" if left else "RightToeBase")
		if mini(ankle,toe) >= 0:
			hero.aim_joint(ankle, hero.limb_direction(ankle,toe), -up + forward * .33, lift * (1. - .55 * reach))
	hero.rotate_joint(hero.hips,up,TAU * spin)
