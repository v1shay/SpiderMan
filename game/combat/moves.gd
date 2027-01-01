extends RefCounted
## Strike and reaction windows, in frames of the original 30 fps takes. The
## existing rig adapter fits the selected keys to each suit. See SOURCES.txt.
const Motion = preload("res://venom_motion.gd")
const Dodge = preload("res://combat/dodge.gd")
const GWEN = preload("res://combat/gwen.res")
# These require a specific action or paired path, never a random neutral draw.
const REVIEW_ACTIONS := ["Air scissors", "Inverted finish", "Wheel rush", "Web heave",
	"Vault kick", "Web descent", "Silk spiral", "Jump snap"]
const STUDIO = preload("res://combat/strikes_extra.res")
const STRIKES = preload("res://combat/strikes.res")
const TECHNIQUE = preload("res://combat/technique.res")
const BANK = preload("res://combat/moves.res")
const EXTRA = preload("res://combat/hero_takes.res")
const SPECIAL = preload("res://combat/special_v1.res")
const SPECIAL_ATTACKS := ["Silk hook", "Web vault", "Sling strike", "Slip counter"]
# Fitted dodge seconds. Begin a counter once the head is back above the
# pelvis and a foot can take weight. Avoid cutting out of an inverted pose.
const COUNTER_EXIT := {
	"Dive roll": .48, "Twist flip": .47, "Cartwheel": .61, "Low spin": .54,
	"Backflip": .60, "Back roll": .67, "Side spring": .51, "Duck under": .45,
}
# Source, first frame, last frame, seconds, impact frame, limb, damage,
# reach in meters at impact, hitstop seconds, knockback speed, reaction.
static var TAKES := {
	"Jump snap": ["G02", 0, 9, .30, 5, "LeftFoot", 17, .48, .055, 2., "light"],
	"Air scissors": ["G03", 0, 31, 31./30., 5, "RightHand", 25, .7, .075, 3., "heavy"],
	"Inverted finish": ["G11", 0, 72, 2.4, 26, "RightHand", 30, .65, .10, 6., "down"],
	"Wheel rush": ["G15", 0, 85, 85./30., 9, "RightHand", 32, .55, .07, 8., "down"],
	"Web heave": ["G18", 0, 72, 2.4, 48, "RightHand", 32, 1.15, .11, 9., "heavy"],
	"Vault kick": ["G20", 86, 119, 1.1, 109, "RightFoot", 28, .70, .09, 5., "down"],
	"Web descent": ["G21", 43, 139, 96./30., 61, "RightHand", 30, .55, .08, 6., "down"],
	"Silk spiral": ["G22", 0, 96, 3.2, 51, "LeftFoot", 32, .86, .09, 7., "down"],
	# Full neutral takes. The route owns eligibility and charge level.
	"Silk hook": ["Silk hook", 0, 20, 20./30., 10, "RightHand", 20, .687, .075, 4., "heavy"],
	"Web vault": ["Web vault", 0, 24, 24./30., 12, "RightFoot", 29, .896, .11, 10., "down"],
	"Sling strike": ["Sling strike", 0, 22, 22./30., 11, "RightHand", 26, .868, .09, 7., "heavy"],
	"Slip counter": ["Slip counter", 0, 15, 15./30., 6, "LeftHand", 21, .787, .07, 4., "heavy"],
	# Non-damaging. The pull marker is the gather.
	"Object pull": ["Object pull", 0, 12, 12./30., 12, "", 0, 0., 0., 0., ""],
	"Object hold": ["Object hold", 0, 24, 24./30., 0, "", 0, 0., 0., 0., ""],
	"Cross": ["homemade_atk_01", 0, 7, .27, 3.5, "RightHand", 14, 1.04, .055, 2.6, "light"],
	"Jab": ["homemade_atk_01", 6, 12, .27, 9, "LeftHand", 14, .94, .055, 2.6, "light"],
	"Drive": ["spot_atk01", 1, 10, .34, 4.4, "RightHand", 19, 1.28, .075, 4., "light"],
	"Haymaker": ["spot_atk01", 10, 19, .37, 14.2, "LeftHand", 23, 1.27, .09, 5.5, "heavy"],
	"Hook": ["spot_skill02", 3, 13, .36, 7.1, "RightHand", 20, .95, .08, 4.5, "heavy"],
	"Body hook": ["spot_skill02", 52, 61, .36, 56, "LeftHand", 21, 1.28, .08, 4.5, "heavy"],
	"Uppercut": ["Uppercut", 7, 23, .44, 14, "LeftHand", 25, .86, .10, 1.6, "launch"],
	"Rising kick": ["G01", 0, 19, 19./30., 11.1, "LeftFoot", 27, 1.00, .11, 1.8, "launch"],
	"Rising blow": ["gwen_atk03", 1, 14, .44, 4.8, "LeftHand", 25, .92, .10, 1.8, "launch"],
	"Flip kick": ["gwen_atk03", 13, 31, 0.591429, 18, "RightFoot", 27, 1.06, .11, 7., "down"],
	"Push kick": ["spot_atk02", 5, 24, 0.672308, 9.3, "RightFoot", 26, 1.62, .12, 10., "down"],
	"Palm slam": ["spot_skill03_01", 6, 20, .48, 11.5, "RightHand", 28, 1.18, .13, 8.5, "down"],
	"Sweep": ["G13", 3, 18, .46, 9.4, "LeftFoot", 21, 1.30, .10, 3., "down"],
	"Windmill": ["G14", 36, 51, .48, 41.4, "RightFoot", 28, 1.28, .12, 8.5, "down"],
	"Roundhouse": ["Mma_Kick", 12, 61, .76, 29, "RightFoot", 23, 1.00, .10, 7., "heavy"],
	"Cartwheel kick": ["G10", 2, 25, 0.821429, 6.2, "LeftFoot", 25, 1.08, .11, 8., "down"],
	"Swing kick": ["spot_skill05_03", 4, 30, 0.78, 9, "RightFoot", 30, 1.14, .13, 11., "down"],
	"Axe kick": ["homemade_atk_03", 17, 30, .46, 23.8, "LeftFoot", 30, .60, .13, 3., "down"],
	"Intercept": ["homemade_atk_02", 7, 25, 0.552, 10.6, "RightFoot", 32, 1.25, .15, 12., "down"],
	"Low jab": ["Lead_Jab_2", 6, 34, .47, 15, "LeftHand", 14, .9, .045, 2., "light"],
	"Long cross": ["Cross_Punch", 22, 46, .40, 34, "RightHand", 19, 1., .07, 3., "light"],
	"Leg sweep": ["Leg_Sweep", 10, 56, .71, 31, "RightFoot", 22, 1., .09, 4., "down"],
	"Side kick": ["Side_Kick", 9, 51, .66, 21, "RightFoot", 24, 1., .10, 8., "down"],
	"Leaping uppercut": ["Surprise_Uppercut", 22, 61, 0.8125, 34, "RightHand", 28, 1., .10, 2., "launch"],
	"Flying kick": ["Flying_Kick", 6, 37, 0.871875, 13, "LeftFoot", 26, 1., .10, 9., "down"],
	"Armada": ["armada_7e55cfca", 22, 49, 0.44, 38.0, "LeftFoot", 26, 1.0, 0.085, 5.0, "heavy"],
	"Front thrust": ["bencao_0abac5f7", 9, 32, 0.35, 19.0, "RightFoot", 19, 1.0, 0.05, 2.4, "light"],
	"Heel thrust": ["chapa_2_416d46bc", 9, 41, .50, 20.0, "RightFoot", 22, 1.0, 0.085, 5.0, "heavy"],
	"Turning heel": ["chapa_giratoria_2_074428a8", 39, 70, 0.51, 54.0, "RightFoot", 30, 1.0, 0.11, 8.0, "down"],
	"Overhead heel": ["chapaeu_de_couro_434ffd55", 32, 65, 0.51, 47.0, "LeftFoot", 32, 1.0, 0.11, 8.0, "down"],
	"Snap kick": ["martelo_2_166a4f86", 4, 39, .59, 14.0, "LeftFoot", 16, 1.0, 0.05, 2.4, "light"],
	"High hammer": ["martelo_3_f9c37c0e", 14, 59, .70, 27.0, "LeftFoot", 26, 1.0, 0.085, 5.0, "heavy"],
	"Ground hammer": ["martelo_do_chau_b049c5a8", 21, 54, 0.48, 34.0, "RightFoot", 26, 1.0, 0.11, 8.0, "down"],
	"Drop hammer": ["martelo_do_chau_sem_mao_9440a2db", 23, 55, 0.49, 37.0, "RightFoot", 29, 1.0, 0.11, 8.0, "down"],
	"Reverse compass": ["meia_lua_de_compasso_back_ff8034f3", 32, 64, 0.5, 48.0, "LeftFoot", 30, 1.0, 0.11, 8.0, "down"],
	"Compass kick": ["meia_lua_de_compasso_c255b604", 23, 51, 0.48, 36.0, "RightFoot", 26, 1.0, 0.085, 5.0, "heavy"],
	"Inside crescent": ["meia_lua_de_frente_098303b0", 14, 54, .67, 27.0, "LeftFoot", 21, 1.0, 0.05, 2.4, "light"],
	"Toe strike": ["pontera_bb97e286", 8, 41, .55, 20.0, "RightFoot", 17, 1.0, 0.05, 2.4, "light"],
	"Outside crescent": ["queshada_1_7280f806", 51, 78, .46, 64.0, "LeftFoot", 20, 1.0, 0.05, 2.4, "light"],
	"Turning crescent": ["queshada_2_64a1739f", 32, 60, 0.43, 45.0, "LeftFoot", 25, 1.0, 0.085, 5.0, "heavy"],
	"Triple wheel": ["capoeira_3_58f1b562", 89, 133, .961053, 97.0, "RightFoot", 31, 1.0, 0.11, 8.0, "down"],
	"Body one-two": ["Body_Jab_Cross", 6, 32, 0.54, 13.0, "LeftHand", 20, 1.0, 0.05, 2.4, "light"],
	"Lead snap": ["Lead_Jab_3", 4, 25, .35, 12.0, "LeftHand", 14, 1.0, 0.05, 2.4, "light"],
	"Gut hook": ["Hook", 19, 45, .44, 30.0, "LeftHand", 19, 1.0, 0.05, 2.4, "light"],
	"Power roundhouse": ["Mma_Kick_2", 9, 60, .816, 22.0, "RightFoot", 28, 1.0, 0.11, 8.0, "down"],
	"Split kicks": ["homemade_skill07_02", 0, 20, 0.588235, 4.0, "RightFoot", 25, 1.0, 0.085, 5.0, "heavy"],
	"Kick and palm": ["spot_skill01", 9, 31, 0.62, 15.0, "LeftFoot", 26, 1.0, 0.085, 5.0, "heavy"],
	"Cross jab": ["homemade_atk_01", 0, 12, 0.4, 3.5, "RightHand", 18, 1.0, 0.05, 2.4, "light"],
	"Drive hook": ["spot_atk01", 1, 19, 0.5, 5.0, "RightHand", 25, 1.0, 0.085, 5.0, "heavy"],
	"Double hook": ["spot_skill02", 2, 30, 0.62, 7.0, "RightHand", 24, 1.0, 0.085, 5.0, "heavy"],
	# Studio spans are baked from frame zero of the cut.
	"High snap": ["N3867", 0, 9, 0.32, 5, "LeftFoot", 17, 1.0, 0.055, 2.6, "light"],
	"Inverted pair": ["N3876", 0, 52, 1.456, 6, "RightHand", 26, 1.0, 0.1, 1.8, "launch"],
	"Rolling chop": ["N3880", 0, 13, 0.5, 4, "RightHand", 21, 1.0, 0.085, 5.0, "heavy"],
	"Turning palm": ["N3883", 0, 10, 0.36, 6, "RightHand", 21, 1.0, 0.085, 5.0, "heavy"],
	"Falling palm": ["N3884", 0, 14, 0.39, 7, "LeftHand", 19, 1.0, 0.055, 2.6, "light"],
	"Plunge": ["N3927", 0, 12, 0.456, 3, "RightHand", 25, 1.0, 0.11, 8.0, "down"],
	"Spring kick": ["N3929", 0, 7, 0.35, 4, "LeftFoot", 23, 1.0, 0.1, 1.8, "launch"],
	"Double palm": ["N3934", 0, 12, 0.771429, 2, "RightHand", 23, 1.0, 0.11, 8.0, "down"],
	"Descending cross": ["N3939", 0, 12, 0.612, 2, "LeftHand", 29, 1.0, 0.11, 8.0, "down"],
	"Somersault heel": ["N3945", 0, 31, 1.306429, 6, "RightFoot", 28, 1.0, 0.1, 1.8, "launch"],
	"Dive and kick": ["N6224", 0, 26, 0.819, 3, "RightHand", 28, 1.0, 0.11, 8.0, "down"],
	"Floor press": ["N6244", 0, 40, 0.727273, 11, "LeftHand", 20, 1.0, 0.11, 8.0, "down"],
	"Reel catch": ["N6253", 0, 40, 0.941176, 6, "LeftHand", 18, 1.0, 0.055, 2.6, "light"],
	"Swinging fist": ["N6254", 0, 27, 0.918, 6, "RightHand", 19, 1.0, 0.055, 2.6, "light"],
	# Reuse the Swinging fist and Double palm cuts. Only the kit can hit.
	"Arm cross": ["N6254", 0, 10, .37, 6, "", 30, 1.35, .12, 9., "heavy"],
	"Arm smash": ["N3934", 0, 7, .56, 2, "", 32, 1.35, .13, 11., "down"],
	# The web arm thrown out straight, then the same take drawn back.
	"Twip": ["spot_skill02", 53, 56.3, .19, 56, "LeftHand", 5, 0., .04, 5., "web"],
	"Yank": ["spot_skill02", 56.3, 52, .26, 0, "", 0, 0., 0., 0., ""],
	"Combat walk": ["G26", 0, 20, 20./30., 0, "", 0, 0., 0., 0., ""],
	"Power pose": ["G19", 27, 54, .80, 0, "", 0, 0., 0., 0., ""],
	"Combat landing": ["G24", 36, 56, .46, 0, "", 0, 0., 0., 0., ""],
	"Defeat": ["G06", 0, 50, 50./30., 0, "", 0, 0., 0., 0., ""],
	"Stance": ["spot_wait", 0, 35, 35./30., 0, "", 0, 0., 0., 0., ""],
	# Taking a hit. player_health.gd plays these.
	"Hurt 1": ["spot_hit", 1, 19, .46, 0, "", 0, 0., 0., 0., ""],
	"Hurt 2": ["G07", 1, 20, .46, 0, "", 0, 0., 0., 0., ""],
	"Hurt heavy": ["homemade_hit", 1, 17, .60, 0, "", 0, 0., 0., 0., ""],
	"Shot": ["homemade_die", 2, 41, 1.05, 0, "", 0, 0., 0., 0., ""],
	"Kip up": ["Kip_Up", 6, 52, .85, 0, "", 0, 0., 0., 0., ""],
}
# Each follow-up is another contact in the same unbroken source animation.
static var FOLLOW_UPS := {
	"Vault kick": [[115, "LeftFoot"]],
	"Air scissors": [[18, "RightFoot"]],
	"Inverted finish": [[46, "LeftHand"]],
	"Wheel rush": [[11, "LeftHand"], [34, "RightFoot"], [46, "LeftFoot"], [73, "LeftFoot"]],
	"Web descent": [[110, "RightHand"], [117, "RightFoot"], [122, "RightFoot"]],
	"Silk spiral": [[71, "LeftFoot"], [76, "LeftFoot"], [79, "RightFoot"]],
	"Inverted pair": [[26, "LeftHand"]],
	"Rolling chop": [[7, "LeftHand"]],
	"Descending cross": [[4, "RightHand"]],
	"Dive and kick": [[14, "RightFoot"]],
	"Triple wheel": [[104.0, "LeftFoot"], [113.0, "RightFoot"]],
	"Body one-two": [[20.0, "RightHand"]],
	"Split kicks": [[8.0, "LeftFoot"]],
	"Kick and palm": [[28.0, "LeftHand"]],
	"Cross jab": [[9.0, "LeftHand"]],
	"Drive hook": [[15.0, "LeftHand"]],
	"Double hook": [[19.0, "LeftHand"]],
}
# Contextual actions have no standing pool. Keep each complete source clock
# and register only real beats. Bridges, dodges and poses never deal damage.
const ReviewClip = preload("res://combat/review_gs.gd")
const REVIEWED = ReviewClip.BANK
const AIR_REVIEW := ["H14","H17","B10","B14","B18","H10","H16","H18","H20","H21","H22","H24","H25","H27","H28","P05","P20","P23","I19"]
static var reviewed := {}

static func _static_init() -> void:
	for source in [preload("res://combat/review_b.gd"),preload("res://combat/review_h.gd"),
			preload("res://combat/review_i.gd"),preload("res://combat/review_p.gd")]:
		reviewed.merge(source.DATA)
	for id in reviewed:
		var row: Dictionary = reviewed[id]
		var beats: Array = row.beats
		if beats.is_empty(): continue
		var length := ReviewClip.span(id)
		var light: bool = row.reaction == "light"
		TAKES[id] = [id,0,length*30.,length,beats[0][0]*30.,beats[0][1],
			16 if light else 28,.7,.055 if light else .085,2. if light else 5.,row.reaction]
		if beats.size() > 1:
			FOLLOW_UPS[id] = []
			for hit in beats.slice(1): FOLLOW_UPS[id].append([hit[0]*30.,hit[1]])

const DIRECTIONS = {KEY_W:"up", KEY_A:"hook", KEY_D:"hook", KEY_S:"back"}

# Each original take key is a source, even for alternate edits. The Studio
# bank stores only one representative per audited family under its N ID.
static func source_id(move: String) -> String:
	# Studio aliases of the same performance must share a rotation slot.
	var key: String = TAKES[move][0]
	return {"H03":"homemade_atk_03","H17":"N3929","H01":"homemade_atk_01","H02":"homemade_atk_02","H15":"N3927",
		"H21":"N3933","H22":"N3934","H27":"N3939","I23":"I13","I28":"I22",
		"G14":"G13","G02":"N3867","G03":"gwen_atk03","G11":"N3876",
		"G15":"N3880","G18":"N3883","G19":"N3884"}.get(key,key)

static func source(take: Array) -> Animation:
	if REVIEWED.has_animation(take[0]): return REVIEWED.get_animation(take[0])
	if GWEN.has_animation(take[0]): return GWEN.get_animation(take[0])
	if SPECIAL.has_animation(take[0]): return SPECIAL.get_animation(take[0])
	if STUDIO.has_animation(take[0]): return STUDIO.get_animation(take[0])
	if STRIKES.has_animation(take[0]): return STRIKES.get_animation(take[0])
	if TECHNIQUE.has_animation(take[0]): return TECHNIQUE.get_animation(take[0])
	return (EXTRA if EXTRA.has_animation(take[0]) else BANK).get_animation(take[0])

static func fit(actor, move: String, mirror := false) -> Animation:
	if Dodge.BANK.has_animation(move):
		var clip := Dodge.BANK.get_animation(move)
		return Motion.retarget_span(actor, clip, Vector3(0., clip.length, clip.length), mirror)
	var take: Array = TAKES[move]
	return Motion.retarget_span(actor, source(take), Vector3(take[1]/30., take[2]/30., take[3]), mirror)

static func hit_count(move: String) -> int:
	return 1 + FOLLOW_UPS[move].size() if FOLLOW_UPS.has(move) else 1

static func beat_power(move: String, base: int) -> int:
	var count := hit_count(move)
	return roundi(base*1.25/count) if count > 1 else base

static func impact_time(move: String, beat := 0) -> float:
	var take: Array = TAKES[move]
	var frame: float = take[4] if beat == 0 else FOLLOW_UPS[move][beat-1][0]
	return take[3] * (frame-take[1]) / float(take[2]-take[1])

## Sample fitted tracks in actor space (+Z forward), without seeking the
## live player. Several limbs share a spine and pelvis at a given instant.
static func sample(actor, clip: Animation, labels: Array, at: float) -> Dictionary:
	var rig: Skeleton3D = actor.rig
	var tracks := {}
	if clip.has_meta("bone_tracks"):
		tracks = clip.get_meta("bone_tracks")
	else:
		for track in clip.get_track_count():
			var joint := rig.find_bone(clip.track_get_path(track).get_subname(0))
			if not tracks.has(joint): tracks[joint] = {}
			tracks[joint][clip.track_get_type(track)] = track
		clip.set_meta("bone_tracks", tracks)
	var poses := {-1: actor.global_transform.affine_inverse() * rig.global_transform}
	var result := {}
	for label in labels:
		var joint: int = actor.bone(label)
		if joint < 0: return {}
		var parents := []
		while not poses.has(joint):
			parents.push_front(joint)
			joint = rig.get_bone_parent(joint)
		for bone in parents:
			var local := rig.get_bone_rest(bone)
			var channels: Dictionary = tracks.get(bone, {})
			if channels.has(Animation.TYPE_ROTATION_3D):
				var turn := clip.rotation_track_interpolate(channels[Animation.TYPE_ROTATION_3D], at)
				local.basis = Basis(turn).scaled_local(local.basis.get_scale())
			if channels.has(Animation.TYPE_POSITION_3D):
				local.origin = clip.position_track_interpolate(channels[Animation.TYPE_POSITION_3D], at)
			poses[bone] = poses[joint] * local
			joint = bone
		result[label] = poses[joint]
	return result

static func tip(actor, clip: Animation, limb: String, at: float) -> Vector3:
	return sample(actor, clip, [limb], at)[limb].origin

static func limb_of(move: String, mirror: bool, beat := 0) -> String:
	var limb: String = TAKES[move][5] if beat == 0 else FOLLOW_UPS[move][beat-1][1]
	return limb.replace("Right","@").replace("Left","Right").replace("@","Left") if mirror else limb

static func prepare(hero, move: String, mirror: bool) -> String:
	var key := "training_" + move.replace(" ", "_") + ("_left" if mirror else "")
	if not hero.prepared.has_animation(key):
		var clip := fit(hero, move, mirror)
		if move in ["Stance", "Object hold", "Combat walk"]: clip.loop_mode = Animation.LOOP_LINEAR
		hero.prepared.add_animation(key, clip)
	return key

static func play(hero, move: String, mirror: bool, heading: Vector3, linked := false, rate := 1.) -> void:
	var key := prepare(hero, move, mirror)
	hero.training_heading = heading
	hero.current = key
	hero.current_venom = ""
	hero.player.speed_scale = rate
	var blend := .16 if move == "Stance" else (.10 if move in ["Sweep","Windmill"] else .045)
	# AnimationPlayer scales the blend clock with speed_scale too.
	if linked: blend = minf(.07*rate, .5*impact_time(move))
	# Blend the planted dodge exit into the counter's crouch before contact.
	if move == "Slip counter": blend = .10
	hero.player.play("motion/" + key, blend)
	hero.player.seek(0., true)

## Name the player's position relative to the target. `gap` is flat distance,
## `rise` is how far the target stands above the player.
static func spot(gap: float, rise: float, behind: bool, crossing: bool) -> String:
	if rise > .45: return "below"
	if behind: return "behind"
	if crossing: return "side"
	if gap > 2.7: return "far"
	return "mid" if gap > 1.75 else "close"

static func family(place: String, direction: int) -> String:
	if direction and place in ["close","mid","far","side","behind"]:
		return DIRECTIONS[direction]
	return place

static func damage(base: int, closing_speed: float, marked: bool, zone := 1.) -> int:
	return roundi(base*zone) + roundi(base * .6 * clampf(closing_speed / 36., 0., 1.)) + (18 if marked else 0)
