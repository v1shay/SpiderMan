extends RefCounted

const FULL_TIME := .68
const UP := Vector3.UP
const Arc = preload("res://swing_profile.gd")
const SPECIAL := ["A_Special",.08,.35]
const ULTIMATE := ["A_Ultimate_YoYo_RM",.015,.20]
const BOUND := [["P_Spiderman_SuperRunJump",.09,.91],["D_Defcon_SuperRunJump",.04,.89],["V_SuperRunJump",.06,.93]]
const SPRINT := [["D_Defcon_SuperRunJump",.05,.92],["E_Elektra_SuperRunJump",.05,.89],["V_SuperRunJump",.075,.96]]
const VERTICAL := [["P_Spiderman_SuperVerticalJump",.07,.94],["V_SuperJump",.04,.9],["D_Defcon_SuperJump",.04,.94]]
var _next := {}
var take := []
var length := 0.

func select_take(speed: float) -> void:
	var pool := VERTICAL if vertical else (SPRINT if speed >= 7.5 else BOUND)
	var group: String = pool[0][0]
	var i: int = _next.get(group,0)
	take = pool[i]
	_next[group] = (i+1)%pool.size()
	length = turn_end if vertical else .45 + .08*smoothstep(2.,15.,speed) + strength*.39

func progress() -> float:
	var t := clampf(age/length,0.,1.)
	return t + .42*t*(1.-t)

var _rig_id := 0
var _layers := {}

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
	length = 0.
	strength = 0.
	age = 0.
	twist = false
	vertical = false

func launch(charge: float, tag: String, incoming: Vector3, wish: Vector3, facing: Vector3) -> Vector3:
	length = 0.
	strength = charge
	age = 0.
	var stationary := wish.length_squared() <= .02 and incoming.length_squared() < .16
	vertical = charge > .4 and stationary
	if vertical:
		# Complete the turn early enough to open into falling idle at the apex.
		var rise := 12. + 21. * charge
		turn_end = .76 * rise / Arc.AIR_GRAVITY
		return UP * rise
	acrobatic = tag in ["miles", "miles_hood", "miles_alt","miles_jacket", "street"]
	var running := smoothstep(2., 8., incoming.length())
	var course := wish.normalized() if wish.length_squared() > .02 else facing
	var stride := lerpf(5., 19., wish.length()) + running * 10.
	var carry := Vector3.ZERO if stationary else incoming.lerp(course * maxf(stride, incoming.length()), charge)
	return carry + UP * (12. + 21. * charge + incoming.length() * .17)

func camera(dt: float, held: float) -> void:
	var rise := strength * smoothstep(0., .19, age) * (1. - smoothstep(.36, 1.2, age))
	camera_load = lerpf(camera_load, power(held), 1. - exp(-15. * dt))
	camera_rise = lerpf(camera_rise, rise, 1. - exp(-13. * dt))

# The standing charge is scrubbed directly by Hero.advance. Moving charges
# borrow only the upper body so the gait still drives the pelvis and feet.
func render(hero, _feet: Vector3, _facing: Vector3, held: float, pace: float) -> void:
	if hero.current not in hero.GAIT or hero.venom_only:return
	var amount := power(held)
	if amount <= 0.:return
	if _rig_id != hero.rig.get_instance_id():
		_rig_id = hero.rig.get_instance_id()
		_layers.clear()
	var fast := smoothstep(4.5,7.5,pace)
	var load := .92 * smoothstep(0.,.56,amount)
	# Sequential slerps with a normalized first weight preserve the gait's share.
	if fast < 1.:_apply(hero,SPECIAL,amount,load*(1.-fast)/(1.-load*fast))
	if fast > 0.:_apply(hero,ULTIMATE,amount,load*fast)
	hero.relax_air_wrists()

func _apply(hero, take: Array, amount: float, weight: float) -> void:
	if not _layers.has(take[0]):
		var anim: Animation = hero.prepare_take("jump_charge",take,false)
		var tracks := {}
		for i in anim.get_track_count():
			if anim.track_get_type(i) != Animation.TYPE_ROTATION_3D:continue
			var name := str(anim.track_get_path(i).get_subname(0))
			for suffix in ["Spine","Spine1","Spine2","Neck","Head","Shoulder","Arm","Hand"]:
				if name.ends_with(suffix):
					var bone: int = hero.rig.find_bone(name)
					if bone >= 0:tracks[bone] = i
					break
		_layers[take[0]] = [anim,tracks]
	var clip: Animation = _layers[take[0]][0]
	var joints: Dictionary = _layers[take[0]][1]
	for joint in joints:
		var base: Quaternion = hero.rig.get_bone_pose_rotation(joint)
		var target := clip.rotation_track_interpolate(joints[joint],amount*clip.length)
		hero.rig.set_bone_pose_rotation(joint,base.slerp(target,weight))
