extends RefCounted
## Windows in the original 30 fps Mixamo takes. Only the playback duration
## changes. The existing rig adapter fits the selected keys to each suit.
const Motion = preload("res://venom_motion.gd")
const BANK = preload("res://combat/moves.res")
# Source, first frame, last frame, seconds, impact frame, limb, damage.
const TAKES = {
	"Jab": ["Lead_Jab", 4, 22, .31, 11, "LeftHand", 12],
	"Cross": ["Cross_Punch", 22, 46, .36, 34, "RightHand", 16],
	"Drive": ["Punching", 2, 24, .38, 11, "RightHand", 21],
	"Hook": ["Right_Hook", 2, 27, .39, 10, "RightHand", 19],
	"Power hook": ["Hook_Punch", 20, 50, .46, 34, "RightHand", 24],
	"Uppercut": ["Uppercut", 7, 23, .44, 14, "LeftHand", 25],
	"Rising blow": ["Surprise_Uppercut", 22, 46, .44, 34, "RightHand", 25],
	"Push kick": ["Side_Kick", 9, 43, .50, 21, "RightFoot", 22],
	"Sweep": ["Leg_Sweep", 10, 56, .61, 31, "RightFoot", 19],
	"Swing kick": ["Flying_Kick", 6, 22, .45, 13, "LeftFoot", 26],
	"Roundhouse": ["Mma_Kick", 12, 48, .54, 29, "RightFoot", 23],
	"Overhead": ["Standing_Melee_Attack_Downward", 12, 38, .47, 25, "RightHand", 26],
	"Intercept": ["Lead_Jab_2", 6, 34, .38, 15, "LeftHand", 21],
	# The three turns end at frame 32. The rest of the take is stationary.
	"Barrage": ["Spin_In_Place", 3, 34, 1.75, 0, "", 0],
	"Guard": ["Fighting_Idle", 0, 99, 3.3, 0, "", 0],
	"Flinch": ["Standing_React_Small_From_Front", 0, 36, .36, 0, "", 0],
	"Stagger": ["Standing_React_Large_From_Front", 0, 30, .58, 0, "", 0],
	"Launch": ["Receiving_An_Uppercut", 0, 50, .80, 0, "", 0],
}

static func fit(actor, move: String, mirror := false) -> Animation:
	var take: Array = TAKES[move]
	var source: Animation = BANK.get_animation(take[0])
	return Motion.retarget_span(actor, source, Vector3(take[1]/30., take[2]/30., take[3]), mirror)

static func play(hero, move: String, mirror: bool, heading: Vector3) -> void:
	var key := "training_" + move.replace(" ", "_") + ("_left" if mirror else "")
	if not hero.prepared.has_animation(key):
		var clip: Animation
		if move in ["Tag", "Pull"]:
			var cast := move == "Tag"
			var source: Animation = hero.VENOM_GAMEPLAY.get_animation("WireAttack" if cast else "WirePull")
			var span := Vector3(.04, .15, .21) if cast else Vector3(.02, .85, .60)
			span.x *= source.length
			span.y *= source.length
			clip = Motion.retarget_span(hero, source, span, false)
			hero.keep_in_place(clip, "point_reel")
		else:
			clip = fit(hero, move, mirror)
		hero.prepared.add_animation(key, clip)
	hero.training_heading = heading
	hero.current = key
	hero.current_venom = ""
	hero.player.speed_scale = 1.
	hero.player.play("motion/" + key, .055)
	hero.player.seek(0., true)

static func strike(approach: String, direction: int, zone: String, chain: int, last: String) -> String:
	match approach:
		"pull": return "Intercept"
		"above": return "Overhead"
		"below": return "Rising blow"
		"swing": return "Swing kick"
		"side": return "Roundhouse"
	match direction:
		KEY_W: return "Uppercut"
		KEY_A, KEY_D: return "Power hook" if chain >= 2 else "Hook"
		KEY_S: return "Push kick"
	match zone:
		"chin": return "Uppercut"
		"legs": return "Sweep"
		"chest": return "Drive"
	if last in ["Uppercut","Rising blow"]: return "Swing kick"
	if chain % 3 == 0: return "Jab"
	if chain % 3 == 1: return "Cross"
	return "Power hook"

static func damage(base: int, closing_speed: float, marked: bool) -> int:
	return base + roundi(base * .6 * clampf(closing_speed / 36., 0., 1.)) + (18 if marked else 0)

# Both endpoints are relative to the target at the corresponding tick.
# Returning the contact point also lets the caller check for obstructions.
static func contact_point(start: Vector3, end: Vector3) -> Vector3:
	var near := Geometry3D.get_closest_points_between_segments(start, end, Vector3.UP*.26, Vector3.UP*1.61)
	return near[1] if near[0].distance_squared_to(near[1]) <= .49*.49 else Vector3.INF
