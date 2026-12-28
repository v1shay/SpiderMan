extends RefCounted
## Strike and reaction windows, in frames of the original 30 fps takes. The
## existing rig adapter fits the selected keys to each suit. See SOURCES.txt.
const Motion = preload("res://venom_motion.gd")
const Dodge = preload("res://combat/dodge.gd")
const STUDIO = preload("res://combat/strikes_extra.res")
const STRIKES = preload("res://combat/strikes.res")
const TECHNIQUE = preload("res://combat/technique.res")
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
	"Quick lead": ["Lead_Jab", 4, 22, .28, 11, "LeftHand", 12, .95, .045, 2., "light"],
	"Low jab": ["Lead_Jab_2", 6, 34, .32, 15, "LeftHand", 14, .9, .045, 2., "light"],
	"Straight": ["Punching", 2, 24, .30, 11, "RightHand", 16, 1., .05, 2.2, "light"],
	"Long cross": ["Cross_Punch", 22, 46, .37, 34, "RightHand", 19, 1., .07, 3., "light"],
	"Power hook": ["Hook_Punch", 20, 50, .46, 34, "RightHand", 25, 1., .09, 5., "heavy"],
	"Short hook": ["Right_Hook", 2, 27, .35, 10, "RightHand", 19, 1., .07, 4., "light"],
	"Leg sweep": ["Leg_Sweep", 10, 56, .54, 31, "RightFoot", 22, 1., .09, 4., "down"],
	"Side kick": ["Side_Kick", 9, 43, .50, 21, "RightFoot", 24, 1., .10, 8., "down"],
	"Leaping uppercut": ["Surprise_Uppercut", 22, 46, .50, 34, "RightHand", 28, 1., .10, 2., "launch"],
	"Flying kick": ["Flying_Kick", 6, 22, .45, 13, "LeftFoot", 26, 1., .10, 9., "down"],
	"Armada": ["armada_7e55cfca", 22, 49, 0.44, 38.0, "LeftFoot", 26, 1.0, 0.085, 5.0, "heavy"],
	"Front thrust": ["bencao_0abac5f7", 9, 32, 0.35, 19.0, "RightFoot", 19, 1.0, 0.05, 2.4, "light"],
	"Heel thrust": ["chapa_2_416d46bc", 9, 34, 0.39, 20.0, "RightFoot", 22, 1.0, 0.085, 5.0, "heavy"],
	"Turning heel": ["chapa_giratoria_2_074428a8", 39, 70, 0.51, 54.0, "RightFoot", 30, 1.0, 0.11, 8.0, "down"],
	"Overhead heel": ["chapaeu_de_couro_434ffd55", 32, 65, 0.51, 47.0, "LeftFoot", 32, 1.0, 0.11, 8.0, "down"],
	"Snap kick": ["martelo_2_166a4f86", 4, 30, 0.32, 14.0, "LeftFoot", 16, 1.0, 0.05, 2.4, "light"],
	"High hammer": ["martelo_3_f9c37c0e", 14, 45, 0.47, 27.0, "LeftFoot", 26, 1.0, 0.085, 5.0, "heavy"],
	"Ground hammer": ["martelo_do_chau_b049c5a8", 21, 54, 0.48, 34.0, "RightFoot", 26, 1.0, 0.11, 8.0, "down"],
	"Drop hammer": ["martelo_do_chau_sem_mao_9440a2db", 23, 55, 0.49, 37.0, "RightFoot", 29, 1.0, 0.11, 8.0, "down"],
	"Reverse compass": ["meia_lua_de_compasso_back_ff8034f3", 32, 64, 0.5, 48.0, "LeftFoot", 30, 1.0, 0.11, 8.0, "down"],
	"Compass kick": ["meia_lua_de_compasso_c255b604", 23, 51, 0.48, 36.0, "RightFoot", 26, 1.0, 0.085, 5.0, "heavy"],
	"Inside crescent": ["meia_lua_de_frente_098303b0", 14, 43, 0.4, 27.0, "LeftFoot", 21, 1.0, 0.05, 2.4, "light"],
	"Toe strike": ["pontera_bb97e286", 8, 35, 0.34, 20.0, "RightFoot", 17, 1.0, 0.05, 2.4, "light"],
	"Outside crescent": ["queshada_1_7280f806", 51, 78, 0.39, 64.0, "LeftFoot", 20, 1.0, 0.05, 2.4, "light"],
	"Turning crescent": ["queshada_2_64a1739f", 32, 60, 0.43, 45.0, "LeftFoot", 25, 1.0, 0.085, 5.0, "heavy"],
	"Triple wheel": ["capoeira_3_58f1b562", 89, 127, 0.83, 97.0, "RightFoot", 31, 1.0, 0.11, 8.0, "down"],
	"Scissor pair": ["scissor_kick_72b7b7f3", 15, 40, 0.58, 22.0, "RightFoot", 29, 1.0, 0.11, 8.0, "down"],
	"Drop kick": ["goalkeeper_drop_kick_df1bb868", 54, 82, 0.48, 65.0, "RightFoot", 29, 1.0, 0.11, 8.0, "down"],
	"Body one-two": ["Body_Jab_Cross", 6, 32, 0.54, 13.0, "LeftHand", 20, 1.0, 0.05, 2.4, "light"],
	"Lead snap": ["Lead_Jab_3", 4, 25, 0.29, 12.0, "LeftHand", 14, 1.0, 0.05, 2.4, "light"],
	"Gut hook": ["Hook", 19, 45, 0.38, 30.0, "LeftHand", 19, 1.0, 0.05, 2.4, "light"],
	"High kick": ["Kicking", 23, 52, 0.45, 37.0, "LeftFoot", 24, 1.0, 0.085, 5.0, "heavy"],
	"Power roundhouse": ["Mma_Kick_2", 9, 39, 0.48, 22.0, "RightFoot", 28, 1.0, 0.11, 8.0, "down"],
	"Flurry": ["spot_skill03_03", 2, 30, 0.75, 7.0, "RightHand", 29, 1.0, 0.085, 5.0, "heavy"],
	"Double spin": ["gwen_skill05_01", 31, 62, 0.72, 36.0, "RightFoot", 30, 1.0, 0.11, 8.0, "down"],
	"Flash punch": ["gwen_skill01_01", 0, 11, 0.31, 4.0, "RightHand", 14, 1.0, 0.05, 2.4, "light"],
	"Split kicks": ["homemade_skill07_02", 0, 17, 0.5, 4.0, "RightFoot", 25, 1.0, 0.085, 5.0, "heavy"],
	"Diving fist": ["homemade_skill03_04", 4, 16, 0.36, 7.0, "LeftHand", 22, 1.0, 0.085, 5.0, "heavy"],
	"Kick and palm": ["spot_skill01", 9, 31, 0.62, 15.0, "LeftFoot", 26, 1.0, 0.085, 5.0, "heavy"],
	"Cross jab": ["homemade_atk_01", 0, 12, 0.4, 3.5, "RightHand", 18, 1.0, 0.05, 2.4, "light"],
	"Drive hook": ["spot_atk01", 1, 19, 0.5, 5.0, "RightHand", 25, 1.0, 0.085, 5.0, "heavy"],
	"Double hook": ["spot_skill02", 2, 30, 0.62, 7.0, "RightHand", 24, 1.0, 0.085, 5.0, "heavy"],
	"Wheel pair": ["gwen_skill03_02", 19, 50, 0.68, 26.0, "LeftFoot", 28, 1.0, 0.11, 8.0, "down"],
	# Studio spans are baked from frame zero of the cut.
	"High snap": ["N3867", 0, 9, 0.32, 5, "LeftFoot", 17, 1.0, 0.055, 2.6, "light"],
	"Inverted pair": ["N3876", 0, 30, 0.84, 6, "RightHand", 26, 1.0, 0.1, 1.8, "launch"],
	"Rolling chop": ["N3880", 0, 13, 0.5, 4, "RightHand", 21, 1.0, 0.085, 5.0, "heavy"],
	"Turning palm": ["N3883", 0, 10, 0.36, 6, "RightHand", 21, 1.0, 0.085, 5.0, "heavy"],
	"Falling palm": ["N3884", 0, 14, 0.39, 7, "LeftHand", 19, 1.0, 0.055, 2.6, "light"],
	"Floor wheel": ["N3886", 0, 19, 0.79, 5, "RightFoot", 31, 1.0, 0.11, 8.0, "down"],
	"Rake and return": ["N3926", 0, 15, 0.56, 5, "LeftHand", 23, 1.0, 0.085, 5.0, "heavy"],
	"Plunge": ["N3927", 0, 10, 0.38, 3, "RightHand", 25, 1.0, 0.11, 8.0, "down"],
	"Spring kick": ["N3929", 0, 7, 0.35, 4, "LeftFoot", 23, 1.0, 0.1, 1.8, "launch"],
	"Vaulting fist": ["N3933", 0, 11, 0.41, 4, "LeftHand", 24, 1.0, 0.1, 1.8, "launch"],
	"Double palm": ["N3934", 0, 7, 0.45, 2, "RightHand", 23, 1.0, 0.11, 8.0, "down"],
	"Descending cross": ["N3939", 0, 10, 0.51, 2, "LeftHand", 29, 1.0, 0.11, 8.0, "down"],
	"Somersault heel": ["N3945", 0, 7, 0.295, 6, "RightFoot", 28, 1.0, 0.1, 1.8, "launch"],
	"Anvil": ["N3984", 0, 7, 0.45, 1, "RightHand", 30, 1.0, 0.11, 8.0, "down"],
	"Body check": ["N3988", 0, 11, 0.33, 4, "RightHand", 16, 1.0, 0.055, 2.6, "light"],
	"Skimming hook": ["N3989", 0, 8, 0.3, 3, "RightHand", 18, 1.0, 0.055, 2.6, "light"],
	"Dive and kick": ["N6224", 0, 20, 0.63, 3, "RightHand", 28, 1.0, 0.11, 8.0, "down"],
	"Wire drive": ["N6241", 0, 16, 0.44, 7, "RightHand", 25, 1.0, 0.085, 5.0, "heavy"],
	"Floor press": ["N6244", 0, 12, 0.4, 6, "LeftHand", 20, 1.0, 0.11, 8.0, "down"],
	"Wire boots": ["N6251", 0, 17, 0.46, 6, "RightFoot", 26, 1.0, 0.11, 8.0, "down"],
	"Reel catch": ["N6253", 0, 17, 0.4, 6, "LeftHand", 18, 1.0, 0.055, 2.6, "light"],
	"Swinging fist": ["N6254", 0, 10, 0.34, 6, "RightHand", 19, 1.0, 0.055, 2.6, "light"],
	# Reuse the Swinging fist and Double palm cuts. Only the kit can hit.
	"Arm cross": ["N6254", 0, 10, .37, 6, "", 30, 1.35, .12, 9., "heavy"],
	"Arm smash": ["N3934", 0, 7, .56, 2, "", 32, 1.35, .13, 11., "down"],
	"Barrage": ["Spin_In_Place", 3, 34, 1.75, 0, "", 0, 0., 0., 0., ""],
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
# Each follow-up is another contact in the same unbroken source animation.
const FOLLOW_UPS = {
	"Inverted pair": [[26, "LeftHand"]],
	"Rolling chop": [[7, "LeftHand"]],
	"Floor wheel": [[8, "LeftFoot"], [10, "RightFoot"], [13, "LeftFoot"]],
	"Rake and return": [[13, "LeftHand"]],
	"Descending cross": [[4, "RightHand"]],
	"Dive and kick": [[14, "RightFoot"]],
	"Triple wheel": [[104.0, "LeftFoot"], [113.0, "RightFoot"]],
	"Scissor pair": [[28.0, "LeftFoot"]],
	"Body one-two": [[20.0, "RightHand"]],
	"Flurry": [[10.0, "LeftHand"], [18.0, "LeftHand"], [22.0, "RightHand"]],
	"Double spin": [[52.0, "RightFoot"]],
	"Split kicks": [[8.0, "LeftFoot"]],
	"Kick and palm": [[28.0, "LeftHand"]],
	"Cross jab": [[9.0, "LeftHand"]],
	"Drive hook": [[15.0, "LeftHand"]],
	"Double hook": [[19.0, "LeftHand"]],
	"Wheel pair": [[42.0, "RightFoot"]],
}
# Ground attacks rotate across distance bands. Context rows with three
# entries share their heavy animation choices with full charge.
const GROUND = [
	["Cross", "Lead snap", "Snap kick", "Quick lead", "Straight", "Flash punch", "Low jab", "Gut hook", "Front thrust", "Short hook", "Toe strike", "Drive", "Inside crescent", "Long cross", "Hook", "Outside crescent", "Body one-two", "Heel thrust", "High kick", "Diving fist", "High snap", "Body check", "Skimming hook", "Reel catch"],
	["Body one-two", "Drive", "Side kick", "Double hook", "High hammer", "Kick and palm", "Gut hook", "Power hook", "Turning crescent", "Cross jab", "Roundhouse", "Front thrust", "Long cross", "High kick", "Split kicks", "Short hook", "Heel thrust", "Armada", "Inside crescent", "Cartwheel kick", "Power roundhouse", "Scissor pair", "Compass kick", "Push kick", "Rolling chop", "Turning palm"],
	["Drive hook", "Armada", "Power hook", "Triple wheel", "Palm slam", "Turning heel", "Double hook", "Overhead heel", "Roundhouse", "High hammer", "Double spin", "Side kick", "Kick and palm", "Drop hammer", "Push kick", "Power roundhouse", "Scissor pair", "Turning crescent", "High kick", "Ground hammer", "Cartwheel kick", "Wheel pair", "Reverse compass", "Drop kick", "Split kicks", "Compass kick", "Heel thrust", "Flurry", "Inverted pair", "Wire drive"],
	["Flurry", "Turning heel", "Wheel pair", "Palm slam", "Triple wheel", "Intercept", "Drop hammer", "Double spin", "Haymaker", "Ground hammer", "Power roundhouse", "Kick and palm", "Power hook", "Overhead heel", "Scissor pair", "Drop kick", "Push kick", "Cartwheel kick", "Double hook", "Side kick", "High hammer", "Armada", "Split kicks", "Reverse compass", "High kick", "Turning crescent", "Roundhouse", "Compass kick", "Heel thrust", "Body one-two", "Flying kick", "Cross jab", "Floor wheel", "Descending cross"],
]
const SETS = {
	"close": GROUND, "mid": GROUND, "far": GROUND,
	"behind": [["Body one-two", "Low jab", "Straight", "Turning palm", "Falling palm", "Body check"], ["Drive hook", "Body hook", "Roundhouse", "Rake and return", "Swinging fist"], ["Flurry", "Windmill", "Haymaker", "Skimming hook", "Wire drive"]],
	"side": [["Cross jab", "Short hook", "Hook", "Rolling chop", "Body check"], ["Scissor pair", "Roundhouse", "Body hook", "Side kick", "Turning palm", "Rake and return"], ["Wheel pair", "Cartwheel kick", "Windmill", "Floor wheel", "Skimming hook"]],
	"above": [["Axe kick", "Falling palm", "Dive and kick"], ["Swing kick", "Axe kick", "Plunge", "Double palm"], ["Axe kick", "Palm slam", "Descending cross", "Anvil", "Dive and kick"]],
	"below": [["Rising blow", "High snap", "Vaulting fist"], ["Rising kick", "Uppercut", "Spring kick", "Somersault heel"], ["Leaping uppercut", "Rising kick", "Inverted pair", "Vaulting fist", "Somersault heel"]],
	"swing": [["Swing kick", "Intercept", "High snap", "Falling palm", "Wire boots", "Swinging fist"], ["Flying kick", "Swing kick", "Spring kick", "Dive and kick", "Swinging fist"], ["Intercept", "Flying kick", "Descending cross", "Somersault heel", "Wire drive"]],
	"juggle": [["Rising blow", "Flip kick", "High snap", "Vaulting fist"], ["Flip kick", "Rising kick", "Inverted pair", "Rake and return", "Spring kick"], ["Rising kick", "Flip kick", "Somersault heel", "Dive and kick"]],
	"catch": [["Cross jab", "Straight", "Jab", "Falling palm", "Body check", "Reel catch"], ["Body one-two", "Drive", "Push kick", "Rolling chop", "Plunge"], ["Drive hook", "Haymaker", "Power hook", "Double palm", "Anvil"]],
	"down": [["Sweep", "Double palm", "Floor press", "Wire boots"], ["Leg sweep", "Sweep", "Plunge", "Floor press", "Wire boots"], ["Palm slam", "Double palm", "Anvil", "Floor press"]],
	"pull": [["Cross jab", "Low jab", "Turning palm", "Body check", "Reel catch"], ["Body one-two", "Drive", "Body hook", "Rolling chop", "Reel catch"], ["Flurry", "Haymaker", "Palm slam", "Floor wheel", "Skimming hook", "Wire drive"]],
	"zip": [["Split kicks", "Intercept", "Swing kick", "Turning palm", "Wire boots", "Swinging fist"], ["Scissor pair", "Swing kick", "Flying kick", "Spring kick", "Wire drive", "Wire boots"], ["Wheel pair", "Intercept", "Flying kick", "Dive and kick", "Wire drive", "Wire boots"]],
	# The same fitted contacts serve every charge. Timing, damage, recovery
	# and stamina still use the actual tier, and edits share one rotation.
	"rise": [["Spring kick", "Wire boots", "Drop kick"]],
	"rise_low": [["Sweep", "Leg sweep", "Floor press"]],
	"rise_high": [["Vaulting fist", "Rising blow", "Rising kick"]],
	"dive": [["Double palm", "Plunge", "Floor press"]],
	"throw": [["Reel catch", "Turning palm", "Skimming hook"]],
	"slam": [["Plunge", "Double palm", "Palm slam"]],
	"airzip": [["Wire drive", "Wire boots", "Swinging fist"]],
	"up": [["Cross jab", "Uppercut", "Rising blow", "High snap", "Vaulting fist", "Reel catch"], ["Drive hook", "Rising kick", "Uppercut", "Rising blow", "Rake and return", "Spring kick", "Swinging fist"], ["Flurry", "Leaping uppercut", "Rising kick", "Inverted pair", "Vaulting fist", "Somersault heel"]],
	"hook": [["Body one-two", "Hook", "Body hook", "Short hook", "Rolling chop", "Body check", "Skimming hook"], ["Double hook", "Body hook", "Short hook", "Hook", "Power hook", "Cartwheel kick", "Turning palm", "Rake and return", "Reel catch"], ["Double spin", "Cartwheel kick", "Power hook", "Haymaker", "Inverted pair", "Floor wheel", "Skimming hook", "Wire drive"]],
	"back": [["Split kicks", "Push kick", "Sweep", "Rolling chop", "Falling palm", "Body check"], ["Kick and palm", "Sweep", "Side kick", "Leg sweep", "Push kick", "Roundhouse", "Plunge", "Wire boots"], ["Triple wheel", "Side kick", "Windmill", "Push kick", "Floor wheel", "Descending cross", "Dive and kick"]],
}
const DIRECTIONS = {KEY_W:"up", KEY_A:"hook", KEY_D:"hook", KEY_S:"back"}

# Each original take key is a source, even for alternate edits. The Studio
# bank stores only one representative per audited family under its N ID.
static func source_id(move: String) -> String:
	return TAKES[move][0]

static func source(take: Array) -> Animation:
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

static func limb_of(move: String, mirror: bool, beat := 0) -> String:
	var limb: String = TAKES[move][5] if beat == 0 else FOLLOW_UPS[move][beat-1][1]
	return limb.replace("Right","@").replace("Left","Right").replace("@","Left") if mirror else limb

static func prepare(hero, move: String, mirror: bool) -> String:
	var key := "training_" + move.replace(" ", "_") + ("_left" if mirror else "")
	if not hero.prepared.has_animation(key):
		var clip := fit(hero, move, mirror)
		if move == "Stance": clip.loop_mode = Animation.LOOP_LINEAR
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

static func pool(group: String, level: int) -> Array:
	return SETS[group][mini(level, SETS[group].size()-1)]

static func strike(group: String, level: int, count: int, last: String) -> String:
	var options := pool(group, level)
	var index := count % options.size()
	if options[index] == last: index = (index+1) % options.size()
	return options[index]

static func damage(base: int, closing_speed: float, marked: bool, zone := 1.) -> int:
	return roundi(base*zone) + roundi(base * .6 * clampf(closing_speed / 36., 0., 1.)) + (18 if marked else 0)
