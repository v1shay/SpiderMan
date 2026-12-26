extends RefCounted
## Fight takes from the dumped GLBs. Windows are seconds in the source clip.
const Clips = preload("res://combat/clips.gd")
# pack, clip token, start, end, playback seconds, impact seconds, limb, damage
const TAKES = {
	"Jab": ["homemade", "atk-01", 0.00, 0.40, .31, 0.23, "RightHand", 12],
	"Cross": ["homemade", "atk-02", 0.00, 0.84, .36, 0.67, "RightHand", 16],
	"Drive": ["homemade", "skill02-01", 0.00, 0.64, .38, 0.16, "RightHand", 21],
	"Hook": ["gwen", "atk01", 0.00, 0.63, .39, 0.40, "RightHand", 19],
	"Power hook": ["homemade", "atk-03", 0.00, 1.16, .46, 0.63, "RightHand", 24],
	"Uppercut": ["gwen", "atk03", 0.00, 1.03, .44, 0.57, "RightHand", 25],
	"Rising blow": ["gwen", "skill01-01", 0.00, 0.86, .44, 0.70, "RightHand", 25],
	"Push kick": ["pavitr", "Special_D", 0.55, 1.70, .50, 1.30, "RightFoot", 22],
	"Sweep": ["pavitr", "SideHandSpring", 0.40, 1.55, .61, 1.13, "RightFoot", 19],
	"Swing kick": ["pavitr", "DropIn", 0.00, 1.13, .45, 0.40, "RightFoot", 26],
	"Roundhouse": ["pavitr", "Special_D", 0.70, 1.85, .54, 1.30, "RightFoot", 23],
	"Overhead": ["pavitr", "DropIn", 0.10, 0.95, .47, 0.40, "RightFoot", 26],
	"Intercept": ["pavitr", "Special_A", 0.85, 1.90, .38, 1.67, "RightHand", 21],
	"Barrage": ["pavitr", "Ultimate_YoYo", 0.00, 2.10, 1.75, 0.00, "", 0],
	"Guard": ["pavitr", "CombatIdle", 0.00, 3.33, 3.33, 0.00, "", 0],
	"Flinch": ["homemade", "_hit", 0.00, 0.64, .36, 0.00, "", 0],
	"Stagger": ["homemade", "_stun", 0.00, 1.64, .58, 0.00, "", 0],
	"Launch": ["gwen", "_stun", 0.00, 1.33, .80, 0.00, "", 0],
}

static func fit(actor, move: String, mirror := false) -> Animation:
	var take: Array = TAKES[move]
	return Clips.retarget(actor, take[0], take[1], take[2], take[3], take[4], mirror)

static func play(hero, move: String, mirror: bool, heading: Vector3) -> void:
	var key := "training_" + move.replace(" ", "_") + ("_left" if mirror else "")
	if not hero.prepared.has_animation(key):
		var clip: Animation
		if move in ["Tag", "Pull"]:
			var Motion = preload("res://venom_motion.gd")
			var cast := move == "Tag"
			var source: Animation = hero.VENOM_GAMEPLAY.get_animation("WireAttack" if cast else "WirePull")
			var span := Vector3(.04, .15, .21) if cast else Vector3(.02, .85, .60)
			span.x *= source.length
			span.y *= source.length
			clip = Motion.retarget_span(hero, source, span, false)
			hero.keep_in_place(clip, "point_reel")
		else:
			clip = fit(hero, move, mirror)
			hero.keep_in_place(clip, "training")
			if move == "Guard":
				clip.loop_mode = Animation.LOOP_LINEAR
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

static func contact_point(start: Vector3, end: Vector3) -> Vector3:
	var near := Geometry3D.get_closest_points_between_segments(start, end, Vector3.UP*.26, Vector3.UP*1.61)
	return near[1] if near[0].distance_squared_to(near[1]) <= .49*.49 else Vector3.INF
