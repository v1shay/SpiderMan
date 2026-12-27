extends Node3D

const Hero = preload("res://hero_pose.gd")
const HangWink = preload("res://hang_wink.gd")
const CLIP_PREFIX := "golden_hour_upside_down_"
const VARIANTS := {
	"peace_sign": "Peace sign",
	"wave": "Wave",
	"wink": "Wink (Peter)",
	"finger_gun": "Finger gun",
	"flex": "Flex",
	"blow_a_kiss": "Blow a kiss",
	"thumbs_up": "Thumbs up",
	"salute": "Salute",
	"rock_horns": "Rock horns",
}
const OPEN_DIGITS := {
	"peace_sign": {"Index": .25, "Middle": -.16},
	"wave": {"Thumb": .88, "Index": .23, "Middle": .035, "Ring": -.115, "Pinky": -.31},
	"finger_gun": {"Thumb": .94, "Index": .045},
	"blow_a_kiss": {"Thumb": .52, "Index": .12, "Middle": .015, "Ring": -.08, "Pinky": -.16},
	"thumbs_up": {"Thumb": 1.25},
	"salute": {"Thumb": .23, "Index": .13, "Middle": .015, "Ring": -.075, "Pinky": -.18},
	"rock_horns": {"Index": .22, "Pinky": -.40},
}
const FIST_GESTURES := ["finger_gun", "thumbs_up", "flex"]
const RELEASE := 1.14
const TOUCHDOWN := 1.76
const CAMERA_SIDE := Vector3(-.39, 0.0, .92)
const DISMOUNT_STEP := Vector3(-.08, 0.0, .28)
const CONTACT_DEPTH := .085

var elapsed := 0.0
var active := false
var variant := "peace_sign"
var release_at := RELEASE
var touchdown_at := TOUCHDOWN
var wink := HangWink.new()
var actor: Hero
var camera: Camera3D
var rig: Skeleton3D
var floor_origin := Vector3.ZERO
var rest_hips := Vector3.ZERO
var idle_hips := Vector3.ZERO
var idle_length := 0.0
var contact_hips_height := 0.0
var contact_pose: Array[Quaternion] = []
var web_pin := Vector3.ZERO
var web_end := Vector3.ZERO
var strand: WebRig3D
var feet: Array[Vector3] = []
var foot_bases: Array[Basis] = []
var _live_release: Callable
var _release_offset: Vector3
var _underlay: Array[Quaternion] = []
var _underlay_hips: Vector3
var _hemisphere: Array[Quaternion] = []

func _ready() -> void:
	# Use the gameplay core and fiber wraps. The pose controls both endpoints,
	# so this taut line needs neither rope simulation nor frame interpolation.
	strand = preload("res://web_rig.tscn").instantiate() as WebRig3D
	strand.render_thin_strand = "--glitch-title" in OS.get_cmdline_user_args()
	if strand.render_thin_strand:
		strand.strand_scale = .87
		strand.display_material = WebRig3D.silk_material()
	strand.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(strand)
	if not strand.render_thin_strand: strand.use_closeup_silk()
	strand.set_physics_process(false)
	stop()

func start(hero: Hero, view: Camera3D, floor_at: Vector3, gesture := "peace_sign") -> void:
	wink.restore()
	actor = hero
	strand.set_cinematic_suit(hero.index)
	camera = view
	rig = actor.rig
	floor_origin = floor_at
	variant = gesture
	release_at = RELEASE if variant == "peace_sign" else 1.46
	touchdown_at = release_at + (TOUCHDOWN - RELEASE)
	if variant == "wink" and actor.LABELS[actor.index] == "Peter":
		wink.bind(actor.model)
	actor.player.stop()
	rig.reset_bone_poses()
	rest_hips = rig.get_bone_global_pose(actor.hips).origin
	idle_length = actor.prepare_motion("idle").length
	actor.prepare_motion("land")
	sample_motion("idle", 0.0)
	idle_hips = rig.get_bone_global_pose(actor.hips).origin
	var landing_frame := Basis(Vector3.UP, landing_yaw())
	feet.clear()
	foot_bases.clear()
	# Land in the idle's footprint so the feet can stay planted during recovery.
	for foot_name: String in ["LeftFoot", "RightFoot"]:
		var foot := rig.get_bone_global_pose(actor.bone(foot_name))
		feet.append(floor_origin + DISMOUNT_STEP + landing_frame * foot.origin)
		foot_bases.append(foot.basis.orthonormalized())
	sample_motion("land", 0.0)
	contact_hips_height = rig.get_bone_global_pose(actor.hips).origin.y
	pose_ground(0.0)
	contact_pose = pose_rotations()
	web_pin = floor_origin + Vector3(0.0, 5.6, 0.0)
	elapsed = 0.0
	active = true
	set_process(true)
	sample_pose(0.0)
	web_pin.x = web_end.x
	web_pin.z = web_end.z
	update_strand(0.0)

func stop() -> void:
	if is_instance_valid(actor): actor.restore_base_pose = Callable()
	_underlay.clear()
	_hemisphere.clear()
	_live_release = Callable()
	active = false
	wink.restore()
	strand.clear_visual()
	strand.hide()
	set_process(false)

func begin_live_release(is_falling: Callable, pelvis: Vector3) -> void:
	_release_offset = pelvis - actor.global_position
	# The next motion transition must read the animation player's pose,
	# never a second copy of the procedural turn layered over it.
	actor.restore_base_pose = _restore_live_pose
	_live_release = is_falling
	elapsed = 0.
	set_process(true)
	_render_live_release(0.)

func _restore_live_pose() -> void:
	if _underlay.is_empty() or not is_instance_valid(rig) or actor.rig != rig: return
	for i in _underlay.size():
		rig.set_bone_pose_rotation(i, _underlay[i])
	rig.set_bone_pose_position(actor.hips, _underlay_hips)
	_underlay.clear()

func _process(delta: float) -> void:
	if _live_release.is_valid():
		_render_live_release(delta)
		return
	var previous := elapsed
	elapsed += delta
	# Preserve the attachment point even when a frame spans the release.
	if previous < release_at and elapsed >= release_at:
		sample_pose(release_at)
	sample_pose(elapsed)

func _render_live_release(delta: float) -> void:
	if not is_instance_valid(actor) or actor.rig != rig:
		stop()
		return
	elapsed += delta
	var flip := clampf(elapsed / (touchdown_at - release_at),0.,1.)
	if flip >= 1.:
		stop()
		return
	if _live_release.call():
		_underlay = pose_rotations()
		_underlay_hips = rig.get_bone_pose_position(actor.hips)
		var live_hip := rig.get_bone_global_pose(actor.hips)
		# Gather into a tuck, lead with the right shoulder, then extend
		# into the actual, steerable fall. Keep each joint on one arc even
		# if the source quaternion crosses 180 degrees during the blend.
		var tuck := .48 * smoothstep(0., .52, flip)
		pose_air(release_at + elapsed, tuck)
		var open := smoothstep(.30, .97, flip)
		var first := _hemisphere.is_empty()
		if first: _hemisphere.resize(_underlay.size())
		for i in _underlay.size():
			var from := rig.get_bone_pose_rotation(i)
			var to := _underlay[i]
			if to.dot(from if first or open == 0. else _hemisphere[i]) < 0.: to = -to
			_hemisphere[i] = to
			rig.set_bone_pose_rotation(i, from.slerpni(to, open).normalized())
		var hip := rig.get_bone_global_pose(actor.hips)
		var turn := smoothstep(.01, .97, flip)
		var follow := smoothstep(.12, .96, flip)
		var local_rig := actor.global_basis.inverse() * rig.global_basis
		var heading := Basis(Vector3.UP, landing_yaw())
		var twist := actor.global_basis.inverse() * heading
		var sweep := twist.slerp(Basis.IDENTITY, follow) * _recovery_basis(turn, sin(release_at*4.1)*.035*(1.-turn))
		hip.basis = local_rig.inverse() * sweep * local_rig * hip.basis
		var origin := rig.to_local(actor.global_position + _release_offset)
		hip.origin = origin.lerp(live_hip.origin, follow)
		rig.set_bone_global_pose(actor.hips, hip)
	update_strand(release_at + elapsed)

var live_yaw := INF
func landing_yaw() -> float:
	if is_finite(live_yaw):return live_yaw
	return atan2(CAMERA_SIDE.x, CAMERA_SIDE.z) + .22

func sample_pose(time: float) -> void:
	var flip := clampf((time - release_at) / (touchdown_at - release_at), 0.0, 1.0)
	var turn := smoothstep(.03, .94, flip)
	var opening := smoothstep(.57, 1.0, flip)
	var sway := sin(time * 4.1) * .035 * (1.0 - turn)
	var height := lerpf(2.09, idle_hips.y - CONTACT_DEPTH, flip * flip)
	var idle_bend := 0.0
	if time < touchdown_at:
		pose_air(time, flip)
		if opening > 0.0:
			blend_rotations(contact_pose, opening)
	else:
		var contact_age := time - touchdown_at
		height = idle_hips.y - pose_ground(contact_age)
		idle_bend = smoothstep(.22, .62, contact_age)
	var body := Basis(Vector3.UP, landing_yaw()) * _recovery_basis(turn,sway)
	var center := floor_origin + Vector3(sway, height, 0.0) + DISMOUNT_STEP * smoothstep(0.0, 1.0, flip)
	actor.global_transform = Transform3D(body, center - body * rig.get_bone_global_pose(actor.hips).origin)
	if opening > 0.0:
		plant_foot("Left", 0, opening, idle_bend)
		plant_foot("Right", 1, opening, idle_bend)
	update_strand(time)
	var look_at := floor_origin + Vector3.UP * lerpf(2.04, 1.13, smoothstep(.08, 1.0, flip))
	var distance := lerpf(3.55, 4.25, opening)
	var closeup := 0.0
	if variant == "wink" and is_instance_valid(wink.lens):
		var eye := smoothstep(.48, .60, time) * (1.0 - smoothstep(.77, .90, time))
		wink.set_closure(eye)
		closeup = smoothstep(.09, .46, time) * (1.0 - smoothstep(.93, 1.28, time))
		var head := rig.get_bone_global_pose(actor.bone("Head")).origin
		look_at = look_at.lerp(rig.to_global(head), closeup * .88)
		distance -= closeup * 1.15
	camera.fov = 35.0 - closeup * 6.0
	camera.global_position = look_at + CAMERA_SIDE * distance + Vector3.UP * .22
	camera.look_at(look_at)

func _recovery_basis(turn: float, sway: float) -> Basis:
	var angle := PI*(1.-turn)
	return Basis(Vector3.UP,-angle)*Basis(Vector3.RIGHT,angle)*Basis(Vector3.BACK,sway)

func release_into_fall(age: float) -> Basis:
	# Use the hang clip's actual release clock, tuck and rotation. The arms and
	# knees open into Falling Idle where the short version would plant its feet.
	var time := release_at + age
	var flip := clampf(age/(touchdown_at-release_at),0.,1.)
	var turn := smoothstep(.03,.94,flip)
	var opening := smoothstep(.32,.98,flip)
	var recovery: Array[Quaternion] = []
	if opening < 1.:
		pose_air(time,flip)
		if opening > 0.: recovery = pose_rotations()
	if opening > 0.:
		var motion := actor.prepare_motion("fall")
		# The middle of the source take has the open, weightless silhouette.
		var phase := .36 + .097*sin(1.75*age-.5) + .033*cos(2.82*age)
		sample_motion("fall",phase*motion.length)
		if opening < 1.: blend_rotations(recovery,1.-opening)
	update_strand(time)
	return _recovery_basis(turn,sin(time*4.1)*.035*(1.-turn))

func pose_air(time: float, flip: float) -> void:
	rig.reset_bone_poses()
	var greet := smoothstep(.23, .44, time) * (1.0 - smoothstep(release_at - .31, release_at - .09, time))
	var beat := clampf((time - .38) / (release_at - .59), 0.0, 1.0)
	actor.rotate_joint(actor.bone("Spine"), Vector3.RIGHT, .14 * greet)
	actor.rotate_joint(actor.bone("Head"), Vector3.UP, -.15 * greet)
	actor.rotate_joint(actor.bone("Head"), Vector3.RIGHT, -.12 * greet)
	if variant == "wink":
		actor.rotate_joint(actor.bone("Head"), Vector3.BACK, .15 * greet)
	elif variant == "flex":
		actor.rotate_joint(actor.bone("Head"), Vector3.UP, -.24 * greet)
	for side: float in [1.0, -1.0]:
		pose_air_leg(side, flip)
		pose_air_arm(side, greet, beat, flip)

func sample_motion(key: String, offset: float) -> void:
	var motion := "motion/" + key
	if actor.player.assigned_animation != motion or not actor.player.is_playing():
		actor.player.play(motion, 0.0)
		actor.player.advance(0.0)
	actor.player.seek(offset, true)

func pose_rotations() -> Array[Quaternion]:
	var pose: Array[Quaternion] = []
	for joint in rig.get_bone_count():
		pose.append(rig.get_bone_pose_rotation(joint))
	return pose

func blend_rotations(target: Array[Quaternion], weight: float) -> void:
	for joint in target.size():
		rig.set_bone_pose_rotation(joint, rig.get_bone_pose_rotation(joint).slerp(target[joint], weight))

func pose_ground(age: float) -> float:
	var settle := smoothstep(.055, .54, age)
	var idle_phase := fposmod(maxf(0.0, age - .08), idle_length)
	if settle >= 1.0:
		sample_motion("idle", idle_phase)
		return 0.0
	# Use the impact beat and blend out before the source clip steps into its own stance.
	sample_motion("land", minf(age * .72, .16))
	var impact := pose_rotations()
	var compression := maxf(0.0, contact_hips_height - rig.get_bone_global_pose(actor.hips).origin.y) * .68
	sample_motion("idle", idle_phase)
	blend_rotations(impact, .74 * (1.0 - settle))
	return (CONTACT_DEPTH + compression) * (1.0 - settle)

func plant_foot(prefix: String, index: int, weight: float, idle_bend: float) -> void:
	var hip := actor.bone(prefix + "UpLeg")
	var knee := actor.bone(prefix + "Leg")
	var foot := actor.bone(prefix + "Foot")
	var ankle := rig.get_bone_global_pose(foot)
	var rotation := ankle.basis.orthonormalized().get_rotation_quaternion()
	var planted_rotation := foot_bases[index].get_rotation_quaternion()
	var target := ankle.origin.lerp(rig.to_local(feet[index]), weight)
	var side := 1.0 if index == 0 else -1.0
	var landing_pole := Vector3(side * .13, 0.0, 1.0)
	var knee_direction := actor.limb_direction(hip, knee)
	solve_limb(hip, knee, foot, target, landing_pole.lerp(knee_direction, idle_bend * .74))
	var parent_basis := rig.get_bone_global_pose(rig.get_bone_parent(foot)).basis.orthonormalized()
	var wanted := rotation.slerp(planted_rotation, weight)
	rig.set_bone_pose_rotation(foot, (parent_basis.transposed() * Basis(wanted)).get_rotation_quaternion())

func pose_air_leg(side: float, flip: float) -> void:
	var prefix := "Left" if side > 0.0 else "Right"
	var hip: int = actor.bone(prefix + "UpLeg")
	var knee: int = actor.bone(prefix + "Leg")
	var foot: int = actor.bone(prefix + "Foot")
	var toe: int = actor.bone(prefix + "ToeBase")
	var tuck := sin(flip * PI)
	var ankle := rest_hips + Vector3(side * (.072 + tuck * .094), -.29 - tuck * .09, .15 + tuck * .28)
	solve_limb(hip, knee, foot, ankle, Vector3(side, .22, .14))
	if toe >= 0:
		actor.aim_joint(foot, actor.limb_direction(foot, toe), Vector3(-side * .38, -.87, .32), 1.0)

func pose_air_arm(side: float, greet: float, beat: float, flip: float) -> void:
	var left := side > 0.0
	var prefix := "Left" if left else "Right"
	var arm: int = actor.left_upper if left else actor.right_upper
	var elbow: int = actor.left_lower if left else actor.right_lower
	var wrist: int = actor.left_hand if left else actor.right_hand
	var gesture_weight := 0.0 if left or variant == "wink" else greet
	var grip := rest_hips + Vector3(side * .052, -.077 if left else -.04, .26 if left else .29)
	var tuck := rest_hips + Vector3(side * .34, .10, .43)
	var hand_offset := Vector3(-.38, .50, .33)
	var hand_aim := Vector3(-.12, .96, -.12)
	var hand_palm := Vector3.BACK
	var gesture_elbow := Vector3(side, -.34, -.38)
	match variant:
		"wave":
			var sweep := sin(beat * TAU * 2.0)
			hand_offset = Vector3(-.43 + .07 * sweep, .48, .29)
			hand_aim = Vector3(-.32 + .71 * sweep, .86, .05)
			gesture_elbow = Vector3(-1.0, -.29, -.21)
		"finger_gun":
			var kick := smoothstep(.33, .43, beat) * (1.0 - smoothstep(.45, .66, beat))
			hand_offset = Vector3(-.44 + .035 * kick, .35 - .045 * kick, .34 - .055 * kick)
			hand_aim = Vector3(-.93, -.06 - .37 * kick, .37)
			gesture_elbow = Vector3(-.72, -.22, -.55)
		"flex":
			hand_offset = Vector3(-.258, .64, .095)
			hand_aim = Vector3(.53, .77, .19)
			hand_palm = Vector3(.18, -.20, -.95)
			gesture_elbow = Vector3(-1.0, -.14, -.23)
		"blow_a_kiss":
			var flick := smoothstep(.40, .79, beat)
			hand_offset = Vector3(-.078, .43, .197).lerp(Vector3(-.41, .53, .36), flick)
			hand_aim = Vector3(.32, .94, -.08).lerp(Vector3(-.74, .32, .56), flick)
			hand_palm = Vector3.FORWARD.lerp(Vector3(0.0, .67, .74), flick)
			gesture_elbow = Vector3(-1.0, -.41, .29)
		"thumbs_up":
			hand_offset = Vector3(-.37, .43, .30)
			hand_aim = Vector3(-.85, .13, .51)
			gesture_elbow = Vector3(-.79, -.42, -.31)
		"salute":
			hand_offset = Vector3(-.34, .67, .17)
			hand_aim = Vector3(.95, .30, -.04)
			hand_palm = Vector3(.08, -.75, .65)
			gesture_elbow = Vector3(-1.0, .28, -.36)
		"rock_horns":
			hand_offset = Vector3(-.43, .55, .24)
			hand_aim = Vector3(-.44, .87, .18)
			hand_palm = Vector3(.18, .06, 1.0)
	var target := grip.lerp(rest_hips + hand_offset, gesture_weight).lerp(tuck, smoothstep(0.0, .57, flip))
	var elbow_pole := Vector3(side, -.17, .71).lerp(gesture_elbow, gesture_weight)
	solve_limb(arm, elbow, wrist, target, elbow_pole)
	if gesture_weight > 0.0 and variant in FIST_GESTURES:
		var forearm := actor.limb_direction(elbow, wrist)
		hand_aim = hand_aim.normalized().slerp(forearm, .84 if variant == "flex" else .43)
		if variant != "flex":
			hand_palm = Vector3.DOWN.cross(hand_aim).normalized()
	var reach := Vector3(-side * .16, -.97, .24).lerp(hand_aim, gesture_weight)
	var open := smoothstep(.13, .70, flip)
	reach = reach.lerp(Vector3(side * .14, -.64, .74), open)
	var grip_palm := Vector3(-side, 0.0, .35).normalized()
	var palm := grip_palm.lerp(hand_palm, gesture_weight).lerp(Vector3.FORWARD, open)
	pose_hand(prefix, wrist, reach.normalized(), palm, gesture_weight, open)

func solve_limb(upper: int, middle: int, end: int, target: Vector3, bend: Vector3) -> void:
	var root := rig.get_bone_global_pose(upper).origin
	var hinge := rig.get_bone_global_pose(middle).origin
	var tip := rig.get_bone_global_pose(end).origin
	var first := root.distance_to(hinge)
	var second := hinge.distance_to(tip)
	var axis := (target - root).normalized()
	var reach := clampf(root.distance_to(target), absf(first - second) + .004, first + second - .004)
	var along := (first * first - second * second + reach * reach) / (2.0 * reach)
	var plane := bend.slide(axis).normalized()
	var new_hinge := root + axis * along + plane * sqrt(maxf(0.0, first * first - along * along))
	actor.aim_joint(upper, hinge - root, new_hinge - root, 1.0)
	var adjusted := rig.get_bone_global_pose(middle).origin
	actor.aim_joint(middle, rig.get_bone_global_pose(end).origin - adjusted, root + axis * reach - adjusted, 1.0)

func pose_hand(prefix: String, wrist: int, fingers: Vector3, palm: Vector3, gesture: float, open: float) -> void:
	var index: int = actor.bone(prefix + "HandIndex1")
	var middle: int = actor.bone(prefix + "HandMiddle1")
	var pinky: int = actor.bone(prefix + "HandPinky1")
	if mini(index, mini(middle, pinky)) < 0:
		return
	actor.aim_joint(wrist, actor.limb_direction(wrist, middle), fingers, 1.0)
	var handedness := 1.0 if prefix == "Left" else -1.0
	var across: Vector3 = actor.limb_direction(pinky, index)
	var normal := fingers.cross(across).normalized() * handedness
	var desired := palm.slide(fingers).normalized()
	if not desired.is_zero_approx():
		actor.rotate_joint(wrist, fingers, normal.signed_angle_to(desired, fingers))
		across = actor.limb_direction(pinky, index)
		normal = desired
	var splay: Dictionary = OPEN_DIGITS.get(variant, {})
	var firm := prefix == "Right" and variant in FIST_GESTURES
	for digit: String in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
		var stem := prefix + "Hand" + digit
		var first: int = actor.bone(stem + "1")
		var next: int = actor.bone(stem + "2")
		if mini(first, next) < 0:
			continue
		var extension := gesture if splay.has(digit) else 0.0
		if extension > 0.0:
			var forward := .52 if digit == "Thumb" else 1.0
			if firm and digit == "Thumb":
				forward = .08 if variant == "thumbs_up" else .28
			var direction := (fingers * forward + across * float(splay[digit])).normalized()
			actor.aim_joint(first, actor.limb_direction(first, next), direction, extension)
			var third := actor.bone(stem + "3")
			if firm and third >= 0:
				actor.aim_joint(next, actor.limb_direction(next, third), direction, extension * .82)
		elif firm and digit == "Thumb" and gesture > 0.0:
			var thumb_fold := fingers * .43 + normal * .68 - across * .40
			actor.aim_joint(first, actor.limb_direction(first, next), thumb_fold, gesture * .66)
		var bend := 1.0 - maxf(open * .82, extension)
		var curl_axis := actor.limb_direction(first, next).cross(normal).normalized()
		for joint_index in range(1, 4):
			var joint: int = actor.bone(stem + str(joint_index))
			var child: int = actor.bone(stem + str(joint_index + 1))
			if joint < 0:
				break
			var direction: Vector3 = actor.limb_direction(joint, child) if child >= 0 else actor.limb_direction(actor.bone(stem + "2"), joint)
			var hinge := direction.cross(normal).normalized()
			var angle := .42 if digit == "Thumb" else (.88 if joint_index == 1 else 1.06)
			if firm and not curl_axis.is_zero_approx():
				hinge = curl_axis
				if digit != "Thumb":
					angle = [1.16, 1.44, .89][joint_index - 1]
			actor.rotate_joint(joint, hinge, angle * bend)

func update_strand(time: float) -> void:
	if time <= release_at:
		var knuckle: int = actor.bone("LeftHandMiddle1")
		var wrist := rig.get_bone_global_pose(actor.left_hand).origin
		var grip: Vector3 = rig.get_bone_global_pose(knuckle).origin if knuckle >= 0 else wrist
		web_end = rig.to_global(wrist.lerp(grip, .81))
	var retract := smoothstep(release_at, release_at + .22, time)
	var end := web_end.lerp(web_pin, retract)
	strand.visible = end.distance_squared_to(web_pin) > .000225
	if strand.visible:
		strand.draw_pull(end,web_pin,Vector3.ZERO,1.,0.)
	else:
		strand.clear_visual()
