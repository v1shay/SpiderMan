extends RefCounted
## Strike and reaction windows, in frames of the original 30 fps takes. The
## existing rig adapter fits the selected keys to each suit. See SOURCES.txt.
const Motion = preload("res://venom_motion.gd")
const BANK = preload("res://combat/moves.res")
const EXTRA = preload("res://combat/hero_takes.res")
# Source, first frame, last frame, seconds, impact frame, limb, damage,
# reach in meters at impact, hitstop seconds, knockback speed, reaction.
const TAKES = {
	"Cross": ["homemade_atk_01", 0, 7, .27, 3.5, "RightHand", 14, 1.04, .055, 2.6, "light"],
	"Jab": ["homemade_atk_01", 6, 12, .27, 9, "LeftHand", 14, .94, .055, 2.6, "light"],
	"Drive": ["spot_atk01", 1, 10, .34, 4.4, "RightHand", 19, 1.28, .075, 4., "light"],
	"Haymaker": ["spot_atk01", 10, 19, .37, 14.2, "LeftHand", 23, 1.27, .09, 5.5, "heavy"],
	"Hook": ["spot_skill02", 3, 13, .36, 7.1, "RightHand", 20, .95, .08, 4.5, "heavy"],
	"Body hook": ["spot_skill02", 52, 61, .36, 56, "LeftHand", 21, 1.28, .08, 4.5, "heavy"],
	"Uppercut": ["Uppercut", 7, 23, .44, 14, "LeftHand", 25, .86, .10, 1.6, "launch"],
	"Rising kick": ["gwen_atk01", 6, 17, .44, 11.1, "LeftFoot", 27, 1.00, .11, 1.8, "launch"],
	"Rising blow": ["gwen_atk03", 1, 14, .44, 4.8, "LeftHand", 25, .92, .10, 1.8, "launch"],
	"Flip kick": ["gwen_atk03", 13, 27, .46, 18, "RightFoot", 27, 1.06, .11, 7., "down"],
	"Push kick": ["spot_atk02", 5, 18, .46, 9.3, "RightFoot", 26, 1.62, .12, 10., "down"],
	"Palm slam": ["spot_skill03_01", 6, 20, .48, 11.5, "RightHand", 28, 1.18, .13, 8.5, "down"],
	"Sweep": ["gwen_skill03_02", 3, 18, .46, 9.4, "LeftFoot", 21, 1.30, .10, 3., "down"],
	"Windmill": ["gwen_skill03_02", 36, 51, .48, 41.4, "RightFoot", 28, 1.28, .12, 8.5, "down"],
	"Roundhouse": ["Mma_Kick", 12, 48, .52, 29, "RightFoot", 23, 1.00, .10, 7., "heavy"],
	"Cartwheel kick": ["gwen_skill01_02", 2, 16, .50, 6.2, "LeftFoot", 25, 1.08, .11, 8., "down"],
	"Swing kick": ["spot_skill05_03", 4, 20, .48, 9, "RightFoot", 30, 1.14, .13, 11., "down"],
	"Axe kick": ["homemade_atk_03", 17, 30, .46, 23.8, "LeftFoot", 30, .60, .13, 3., "down"],
	"Intercept": ["homemade_atk_02", 7, 22, .46, 10.6, "RightFoot", 32, 1.25, .15, 12., "down"],
	# The web arm thrown out straight, then the same take drawn back.
	"Twip": ["spot_skill02", 53, 56.3, .19, 56, "LeftHand", 5, 0., .04, 5., "web"],
	"Yank": ["spot_skill02", 56.3, 52, .26, 0, "", 0, 0., 0., 0., ""],
	"Stance": ["gwen_wait", 0, 32, 1.07, 0, "", 0, 0., 0., 0., ""],
	# Taking a hit. player_health.gd plays these.
	"Hurt 1": ["spot_hit", 1, 19, .46, 0, "", 0, 0., 0., 0., ""],
	"Hurt 2": ["gwen_hit", 1, 20, .46, 0, "", 0, 0., 0., 0., ""],
	"Hurt heavy": ["homemade_hit", 1, 17, .60, 0, "", 0, 0., 0., 0., ""],
	"Shot": ["homemade_die", 2, 41, 1.05, 0, "", 0, 0., 0., 0., ""],
	"Kip up": ["Kip_Up", 6, 52, .85, 0, "", 0, 0., 0., 0., ""],
}
# R draws from the pool for where the player is standing. A new take needs one
# row above and its name here. Each pool plays through before it repeats.
const POOLS = {
	"close": ["Cross", "Jab", "Hook", "Body hook", "Drive", "Haymaker"],
	"mid": ["Drive", "Push kick", "Haymaker", "Palm slam"],
	"far": ["Intercept", "Cartwheel kick", "Push kick", "Windmill"],
	"finish": ["Push kick", "Windmill", "Rising kick", "Palm slam", "Cartwheel kick"],
	"behind": ["Roundhouse", "Sweep", "Haymaker", "Windmill"],
	"side": ["Roundhouse", "Cartwheel kick", "Body hook"],
	"above": ["Axe kick", "Swing kick"],
	"below": ["Rising blow", "Rising kick"],
	"swing": ["Swing kick", "Intercept"],
	"juggle": ["Rising blow", "Flip kick", "Rising kick"],
	"catch": ["Haymaker", "Push kick", "Drive"],
	"down": ["Sweep", "Palm slam"],
	# Bent double on the line, or standing his ground while the player flies in.
	"pull": ["Haymaker", "Palm slam", "Drive"],
	"zip": ["Intercept", "Swing kick"],
}
const DIRECTIONS = {
	KEY_W: ["Uppercut", "Rising kick"],
	KEY_A: ["Hook", "Body hook", "Cartwheel kick"],
	KEY_D: ["Hook", "Body hook", "Cartwheel kick"],
	KEY_S: ["Push kick", "Sweep"],
}
const COMBO := 4

static func source(take: Array) -> Animation:
	return (EXTRA if EXTRA.has_animation(take[0]) else BANK).get_animation(take[0])

static func fit(actor, move: String, mirror := false) -> Animation:
	var take: Array = TAKES[move]
	return Motion.retarget_span(actor, source(take), Vector3(take[1]/30., take[2]/30., take[3]), mirror)

static func impact_time(move: String) -> float:
	var take: Array = TAKES[move]
	return take[3] * (take[4]-take[1]) / float(take[2]-take[1])

## Where the fist or foot is at the impact frame, relative to the body and facing
## +Z. Read from the clip itself, so a new take needs no hand measuring.
static func tip(actor, clip: Animation, limb: String, at: float) -> Vector3:
	var rig: Skeleton3D = actor.rig
	var turns := {}
	var shifts := {}
	for track in clip.get_track_count():
		var joint := rig.find_bone(clip.track_get_path(track).get_subname(0))
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D: turns[joint] = clip.rotation_track_interpolate(track, at)
		elif clip.track_get_type(track) == Animation.TYPE_POSITION_3D: shifts[joint] = clip.position_track_interpolate(track, at)
	var joint: int = actor.bone(limb)
	var out := Vector3.ZERO
	while joint >= 0:
		var rest := rig.get_bone_rest(joint)
		var turn: Basis = Basis(turns[joint]).scaled_local(rest.basis.get_scale()) if turns.has(joint) else rest.basis
		out = turn*out + shifts.get(joint, rest.origin)
		joint = rig.get_bone_parent(joint)
	return actor.global_transform.affine_inverse() * (rig.global_transform*out)

static func limb_of(move: String, mirror: bool) -> String:
	var limb: String = TAKES[move][5]
	return limb.replace("Right","@").replace("Left","Right").replace("@","Left") if mirror else limb

static func prepare(hero, move: String, mirror: bool) -> String:
	var key := "training_" + move.replace(" ", "_") + ("_left" if mirror else "")
	if not hero.prepared.has_animation(key):
		var clip := fit(hero, move, mirror)
		if move == "Stance": clip.loop_mode = Animation.LOOP_LINEAR
		hero.prepared.add_animation(key, clip)
	return key

static func play(hero, move: String, mirror: bool, heading: Vector3) -> void:
	var key := prepare(hero, move, mirror)
	hero.training_heading = heading
	hero.current = key
	hero.current_venom = ""
	hero.player.speed_scale = 1.
	hero.player.play("motion/" + key, .16 if move == "Stance" else (.10 if move in ["Sweep","Windmill"] else .045))
	hero.player.seek(0., true)

## Name the player's position relative to the target. `gap` is flat distance,
## `rise` is how far the target stands above the player.
static func spot(gap: float, rise: float, behind: bool, crossing: bool) -> String:
	if rise > .45: return "below"
	if behind: return "behind"
	if crossing: return "side"
	if gap > 2.7: return "far"
	return "mid" if gap > 1.75 else "close"

## `turns` remembers where each pool got to. `count` is hits already landed.
static func strike(place: String, direction: int, count: int, last: String, turns: Dictionary) -> String:
	var pool: Array = POOLS[place]
	var key: Variant = place
	if direction and place in ["close","mid","far","side","behind"]:
		pool = DIRECTIONS[direction]
		key = direction
	elif count % (COMBO+1) == COMBO and place in ["close","mid","behind","side"]:
		pool = POOLS.finish
		key = "finish"
	var turn: int = turns.get(key, 0)
	if pool[turn % pool.size()] == last: turn += 1
	turns[key] = turn + 1
	return pool[turn % pool.size()]

static func damage(base: int, closing_speed: float, marked: bool, zone := 1.) -> int:
	return roundi(base*zone) + roundi(base * .6 * clampf(closing_speed / 36., 0., 1.)) + (18 if marked else 0)
