extends Node3D

signal footstep(strength: float)

const Takes = preload("res://traversal_takes.gd")
var takes := Takes.new()
const VenomMotion = preload("res://venom_motion.gd")
const VenomTraversal = preload("res://venom_traversal.gd")
const StreetCloth = preload("res://street_cloth.gd")
const CARRY_PATH := "res://libraries/venom_carry.res"
static var carry_bank: AnimationLibrary

static func load_carry() -> bool:
	if carry_bank == null and ResourceLoader.exists(CARRY_PATH):
		carry_bank = load(CARRY_PATH) as AnimationLibrary
	return carry_bank != null

var charge_bank: AnimationLibrary
var venom_gameplay: AnimationLibrary
var locker_only := false
var awaiting_bank := false

const Suits = preload("res://suit_catalog.gd")
const CHARACTERS = Suits.TAGS
const LABELS = Suits.NAMES
const AIR_FLIPS := ["air_flip_tuck", "air_flip_open", "air_flip_twist", "standing_backflip"]
const TURN_TRICKS := ["corkscrew", "corkscrew_mirror", "aerial_evade", "aerial_evade_mirror"]
const STRAIGHT_RELEASE_TRICKS := ["scissor_kick", "goalkeeper_drop_kick"]
const BANKED_RELEASE_TRICKS := ["hurricane_kick", "side_flip", "chapa_giratoria", "breakdance_swipe"]
const MIRRORED_RELEASE_TRICKS := ["hurricane_kick_mirror", "side_flip_mirror", "chapa_giratoria_mirror", "breakdance_swipe_mirror"]
const RELEASE_FLIPS := AIR_FLIPS + ["front_tuck", "front_twist", "swing_backflip"] + TURN_TRICKS + STRAIGHT_RELEASE_TRICKS + BANKED_RELEASE_TRICKS + MIRRORED_RELEASE_TRICKS
const RELEASE_TRICK_NAMES := {
	"hurricane_kick": "Hurricane kick",
	"side_flip": "Side flip",
	"chapa_giratoria": "Chapa Giratoria",
	"scissor_kick": "Scissor kick",
	"goalkeeper_drop_kick": "Drop kick",
	"breakdance_swipe": "Breakdance swipe",
}
const WALL_JOINTS := ["Head", "Hips", "LeftForeArm", "RightForeArm", "LeftHand", "RightHand",
	"LeftHandMiddle2", "RightHandMiddle2", "LeftLeg", "RightLeg", "LeftToeBase", "RightToeBase"]
const WALL_LOOPS := ["wall_run_stride", "wall_run_dash", "wall_climb_up", "wall_climb_down",
	"wall_climb_left", "wall_climb_right", "wall_cling"]
const CONTACT_CLIPS := {
	"wall_run_stride": "action_adventure_pack_running_04753107",
	"wall_run_dash": "magic_locomotion_pack_standing_sprint_forward_250abe4c",
	"wall_cling": "individual_clips_free_hang_to_braced_1d758723",
	"wall_climb_up": "individual_clips_sprint_to_wall_climb_ad2e5c23",
	"wall_climb_down": "individual_clips_sprint_to_wall_climb_ad2e5c23",
	"wall_climb_left": "individual_clips_diagonal_wall_run_ada26c34",
	"wall_climb_right": "individual_clips_diagonal_wall_run_ada26c34",
	"wall_push": "individual_clips_jump_from_wall_37bb707a",
	"vault_step": "individual_clips_running_jump_b8abe328",
	"vault_knee": "pro_magic_pack_standing_jump_running_2abca790",
	"vault_speed": "individual_clips_wall_run_1_e0029dc9",
	"vault_flip": "individual_clips_front_flip_232e1b7b",
	"vault_twist": "individual_clips_front_twist_flip_191f8a08",
	"vault_tuck": "pro_melee_axe_pack_unarmed_jump_running_1f75df97",
	"ledge_catch": "individual_clips_jump_to_hang_9501cf60",
	"ledge_reach": "individual_clips_jump_to_freehang_c4be9c1d",
	"ledge_hang": "individual_clips_hanging_idle_3f51e5c3",
	"ledge_climb": "individual_clips_freehang_climb_51c1ef76",
	"ledge_press": "individual_clips_braced_hang_to_crouch_40b4bcda",
	"ledge_drive": "individual_clips_sprint_to_wall_climb_ad2e5c23",
	"ledge_step": "individual_clips_wall_run_61f55459",
	"ledge_scramble": "individual_clips_diagonal_wall_run_ada26c34",
	"ledge_brace": "individual_clips_free_hang_to_braced_1d758723",
	"ladder_drive": "individual_clips_sprint_to_wall_climb_ad2e5c23",
	"ladder_reach": "individual_clips_jump_to_hang_9501cf60",
	"ledge_push": "individual_clips_jump_from_wall_37bb707a",
	"ledge_drop": "individual_clips_freehang_drop_e4f2554b",
}
const CONTACT_SEGMENTS := {
	"wall_cling": Vector3(.42, .52, .65),
	"wall_push": Vector3(.12, .48, .32),
	# The controller moves the capsule. Retain only the authored contact and recovery poses.
	"vault_step": Vector3(.48, 1.13, .65),
	"vault_knee": Vector3(.18, .79, .61),
	"vault_speed": Vector3(.18, .84, .66),
	"vault_flip": Vector3(.49, 1.38, .89),
	"vault_twist": Vector3(.65, 1.40, .75),
	"vault_tuck": Vector3(.23, .83, .60),
	"ledge_catch": Vector3(.14, .93, .79),
	"ledge_reach": Vector3(.72, 1.76, 1.04),
	"ledge_climb": Vector3(.43, 3.78, 3.35),
	"ledge_press": Vector3(.06, 1.12, 1.06),
	"ledge_drive": Vector3(.69, 1.78, 1.09),
	"ledge_step": Vector3(.72, 1.78, 1.06),
	"ledge_scramble": Vector3(.30, 1.10, .80),
	"ledge_brace": Vector3(.12, .78, .66),
	"ladder_drive": Vector3(.76, 1.64, .88),
	"ladder_reach": Vector3(.17, .73, .56),
	"ledge_push": Vector3(.16, .94, .78),
	"ledge_drop": Vector3(.12, .64, .52),
}
const ZIP_CASTS := ["zip_reach", "zip_cast_over", "zip_cast_quick", "zip_cast_cross",
	"zip_cast_twin"]
const ZIP_DRAWS := ["zip_draw", "zip_draw_brace", "zip_draw_hip", "zip_draw_reach",
	"zip_draw_hook", "zip_draw_wide"]
const ZIP_CARRIES := ["zip_carry_line", "zip_carry_fold", "zip_carry_bank"]
const ZIP_EXITS := ["zip_exit_fold", "zip_exit_open", "zip_exit_step", "zip_exit_kick",
	"zip_exit_twist", "zip_exit_sweep"]
const POINT_REELS := ["point_reel", "point_reel_braced", "point_reel_climb", "point_reel_stride",
	"point_reel_cross", "point_reel_double"]
const POINT_COILS := ["point_coil", "point_coil_press", "point_coil_wall", "point_coil_vault",
	"point_coil_load"]
const POINT_PLANTS := ["point_foot", "point_hand", "point_both", "point_spring_step",
	"point_spring_bound", "point_spring_wall", "point_spring_split", "point_spring_stride"]
const ZIP_MOTIONS := ZIP_CASTS + ZIP_DRAWS + ZIP_CARRIES + ZIP_EXITS
const POINT_MOTIONS := POINT_REELS + POINT_COILS + POINT_PLANTS
const WEB_ACTION_CLIPS := POINT_MOTIONS + ZIP_MOTIONS + ["corner_slip", "corner_slip_mirror",
	"corner_curl", "corner_curl_mirror", "duck_shoulders", "duck_slide"]
const CLIPS := {
	"carry_box": "farming_pack_box_idle_9cd9b99e",
	"zip_carry_line": "individual_clips_rope_swinging_837f35ee",
	"zip_carry_fold": "individual_clips_free_hang_to_braced_1d758723",
	"zip_carry_bank": "individual_clips_swinging_1_f6a3b969",
	"zip_cast_over": "soccer_game_pack_goalkeeper_catch_3_c68a844b",
	"zip_cast_quick": "individual_clips_start_swinging_9d033faa",
	"zip_cast_cross": "individual_clips_jump_to_hang_9501cf60",
	"zip_cast_twin": "individual_clips_braced_to_free_hang_9ad1ecce",
	"zip_draw_brace": "individual_clips_free_hang_to_braced_1d758723",
	"zip_draw_hip": "individual_clips_swinging_1_f6a3b969",
	"zip_draw_reach": "individual_clips_braced_to_free_hang_9ad1ecce",
	"zip_draw_hook": "individual_clips_rope_swinging_837f35ee",
	"zip_draw_wide": "individual_clips_swinging_2223b0ee",
	"zip_exit_fold": "individual_clips_braced_to_free_hang_9ad1ecce",
	"zip_exit_open": "individual_clips_jump_from_wall_37bb707a",
	"zip_exit_step": "individual_clips_jump_from_wall_37bb707a",
	"zip_exit_kick": "mixamo_swing_to_land_high_leg_0c564856",
	"zip_exit_twist": "mixamo_corkscrew_evade_5b6c469b",
	"zip_exit_sweep": "individual_clips_freehang_drop_e4f2554b",
	"point_reel_braced": "individual_clips_free_hang_to_braced_1d758723",
	"point_reel_climb": "individual_clips_jump_to_hang_9501cf60",
	"point_reel_stride": "individual_clips_rope_swinging_837f35ee",
	"point_reel_cross": "individual_clips_swinging_1_f6a3b969",
	"point_reel_double": "individual_clips_jump_to_hang_9501cf60",
	"point_coil_press": "individual_clips_freehang_climb_51c1ef76",
	"point_coil_wall": "individual_clips_wall_run_61f55459",
	"point_coil_vault": "vault_two",
	"point_coil_load": "running_slide",
	"point_spring_step": "individual_clips_running_jump_b8abe328",
	"point_spring_bound": "individual_clips_front_flip_232e1b7b",
	"point_spring_wall": "individual_clips_jump_from_wall_37bb707a",
	"point_spring_split": "pro_melee_axe_pack_unarmed_jump_running_1f75df97",
	"point_spring_stride": "mixamo_swing_to_land_high_leg_0c564856",
	"point_reel": "individual_clips_jump_to_freehang_c4be9c1d",
	"point_coil": "individual_clips_braced_hang_to_crouch_40b4bcda",
	"zip_reach": "individual_clips_jump_to_freehang_c4be9c1d",
	"zip_draw": "individual_clips_free_hang_to_braced_1d758723",
	"point_foot": "individual_clips_jump_from_wall_37bb707a",
	"point_hand": "individual_clips_braced_to_free_hang_9ad1ecce",
	"point_both": "individual_clips_jump_from_wall_37bb707a",
	"corner_slip": "dodging_right",
	"corner_slip_mirror": "dodging_right",
	"corner_curl": "mixamo_corkscrew_evade_5b6c469b",
	"corner_curl_mirror": "mixamo_corkscrew_evade_5b6c469b",
	"duck_shoulders": "ducking",
	"duck_slide": "running_slide",
	"idle": "action_adventure_pack_idle_2_a494fe1b",
	"idle_shift": "action_adventure_pack_idle_2_a494fe1b",
	"idle_ready": "action_adventure_pack_idle_4_a3ecf475",
	"walk": "locomotion_pack_walking_6c5a5ded",
	"walk_brisk": "action_adventure_pack_walking_3c58a39d",
	"walk_light": "female_locomotion_pack_walking_6950336c",
	"jog": "soccer_game_pack_jog_forward_c5e945c8",
	"sprint": "action_adventure_pack_running_04753107",
	"sprint_stride": "locomotion_pack_running_bbbfd6f7",
	"sprint_quick": "magic_locomotion_pack_standing_sprint_forward_250abe4c",
	"sprint_light": "female_locomotion_pack_running_9cebea77",
	"stop": "action_adventure_pack_run_to_stop_5ef64ee8",
	"stop_mirror": "action_adventure_pack_run_to_stop_5ef64ee8",
	"turn_left": "locomotion_pack_left_turn_90_5df2a564",
	"turn_right": "locomotion_pack_right_turn_90_3a3d1756",
	"jump": "action_adventure_pack_jumping_up_09d4612f",
	"jump_charge": "pro_magic_pack_standing_idle_to_crouch_1fcf1d34",
	"jump_tuck": "magic_locomotion_pack_standing_jump_a60138de",
	"run_jump": "individual_clips_running_jump_b8abe328",
	"rise_reach": "magic_locomotion_pack_standing_jump_running_d3507316",
	"rise_tuck": "pro_melee_axe_pack_unarmed_jump_running_1f75df97",
	"rise_open": "individual_clips_jump_from_wall_37bb707a",
	"rise_bound": "pro_melee_axe_pack_standing_jump_f3a7eb13",
	"air_flip_tuck": "free_test_pack_back_flip_to_uppercut_2a090d1b",
	"air_flip_open": "individual_clips_front_flip_232e1b7b",
	"air_flip_twist": "individual_clips_front_twist_flip_191f8a08",
	"front_tuck": "individual_clips_front_flip_232e1b7b",
	"front_twist": "individual_clips_front_twist_flip_191f8a08",
	"standing_backflip": "mixamo_standing_backflip_4826c1d2",
	"swing_backflip": "mixamo_swing_to_land_backflip_d0d498d3",
	"corkscrew": "mixamo_corkscrew_evade_5b6c469b",
	"corkscrew_mirror": "mixamo_corkscrew_evade_5b6c469b",
	"aerial_evade": "mixamo_aerial_evade_7d00f87d",
	"aerial_evade_mirror": "mixamo_aerial_evade_7d00f87d",
	"hurricane_kick": "mixamo_hurricane_kick",
	"side_flip": "cmu_side_flip_90_08",
	"chapa_giratoria": "capoeira_pack_chapa_giratoria_2_074428a8",
	"scissor_kick": "soccer_game_pack_scissor_kick_72b7b7f3",
	"goalkeeper_drop_kick": "soccer_game_pack_goalkeeper_drop_kick_df1bb868",
	"hurricane_kick_mirror": "mixamo_hurricane_kick",
	"side_flip_mirror": "cmu_side_flip_90_08",
	"chapa_giratoria_mirror": "capoeira_pack_chapa_giratoria_2_074428a8",
	"breakdance_swipe": "breakdance_pack_breakdance_swipes_b335ec5e",
	"breakdance_swipe_mirror": "breakdance_pack_breakdance_swipes_b335ec5e",
	"soar": "individual_clips_front_flip_232e1b7b",
	"fall": "action_adventure_pack_falling_idle_54bf9884",
	"dive": "soccer_game_pack_goalkeeper_diving_save_d1c0c109",
	"dive_twist": "soccer_game_pack_goalkeeper_diving_save_2_b6b1abb6",
	"dive_pike": "individual_clips_front_flip_232e1b7b",
	"dive_track": "individual_clips_running_jump_b8abe328",
	"dive_recover": "individual_clips_running_jump_b8abe328",
	"dive_entry": "mixamo_run_to_dive_5150b3e1",
	"roll_brace": "action_adventure_pack_falling_to_roll_bc002eda",
	"brace": "action_adventure_pack_hard_landing_91d9ac08",
	"land": "action_adventure_pack_hard_landing_91d9ac08",
	"land_soft": "magic_locomotion_pack_standing_land_to_standing_idle_a7ffea5d",
	"land_roll": "action_adventure_pack_falling_to_roll_bc002eda",
	"land_roll_short": "mixamo_falling_to_roll_game_blend_68abbf96",
	"land_fall": "mixamo_falling_to_landing_89595ae5",
	"land_swing_crouch": "mixamo_swing_to_land_backflip_d0d498d3",
	"swing_land": "magic_locomotion_pack_standing_jump_running_landing_cb24befd",
	"swing_start": "individual_clips_start_swinging_9d033faa",
	"swing_start_left": "individual_clips_start_swinging_9d033faa",
	"swing_reach": "individual_clips_jump_to_freehang_c4be9c1d",
	"swing_catch": "individual_clips_jump_to_hang_9501cf60",
	"swing_dive_catch": "soccer_game_pack_goalkeeper_catch_3_c68a844b",
	"swing_dive_turn": "soccer_game_pack_goalkeeper_catch_4_2f32ae5f",
	"run_swing": "individual_clips_run_and_swing_cea822b2",
	"swing": "individual_clips_rope_swinging_837f35ee",
	"swing_left": "individual_clips_rope_swinging_837f35ee",
	"swing_extend": "individual_clips_swinging_1_f6a3b969",
	"swing_extend_right": "individual_clips_swinging_1_f6a3b969",
	"swing_tuck": "individual_clips_swinging_2223b0ee",
	"swing_hang": "individual_clips_hanging_idle_3f51e5c3",
	"swing_long": "individual_clips_run_and_swing_cea822b2",
	"swing_fold": "individual_clips_free_hang_to_braced_1d758723",
	"swing_unfold": "individual_clips_braced_to_free_hang_9ad1ecce",
	"swing_high_leg": "mixamo_swing_to_land_high_leg_0c564856",
	"swing_high_leg_mirror": "mixamo_swing_to_land_high_leg_0c564856",
	"kick_drive": "individual_clips_rope_swinging_837f35ee",
	"kick_drive_left": "individual_clips_rope_swinging_837f35ee",
	"kick_split": "individual_clips_swinging_1_f6a3b969",
	"kick_split_right": "individual_clips_swinging_1_f6a3b969",
	"kick_tuck": "individual_clips_swinging_2223b0ee",
	"kick_snap": "individual_clips_run_and_swing_cea822b2",
	"release": "individual_clips_freehang_drop_e4f2554b",
	"swing_jump": "mixamo_swing_to_land_high_leg_0c564856",
	"swing_jump_left": "mixamo_swing_to_land_high_leg_0c564856",
}
const IDLES := ["idle", "idle_personality"]
const WALKS := ["walk", "walk_brisk", "walk_light"]
const RUNS := ["sprint", "sprint_stride", "sprint_quick", "sprint_light"]
const BRAKES := ["stop", "stop_mirror"]
const DIVE_CATCHES := ["swing_dive_catch", "swing_dive_turn"]
const SWING_STARTS := ["swing_start", "swing_start_left"]
const SWING_ENTRIES := SWING_STARTS + ["swing_reach", "swing_catch", "run_swing"] + DIVE_CATCHES
const SWING_RELEASES := ["release", "swing_jump", "swing_jump_left"]
const SWING_BODIES := {
	# Source phases at the drop, low point, and climb.
	"swing": Vector3(.172, .314, .454),
	"swing_left": Vector3(.172, .314, .454),
	"swing_extend": Vector3(.04, .22, .63),
	"swing_extend_right": Vector3(.04, .22, .63),
	"swing_tuck": Vector3(.09, .30, .57),
	"swing_hang": Vector3(.13, .41, .71),
	"swing_long": Vector3(.28, .39, .57),
	"swing_fold": Vector3(.18, .46, .64),
	"swing_unfold": Vector3(.32, .60, .86),
	"swing_high_leg": Vector3(.15, .21, .62),
	"swing_high_leg_mirror": Vector3(.15, .21, .62),
}
const SWING_KICKS := ["kick_drive", "kick_drive_left", "kick_split", "kick_split_right", "kick_tuck", "kick_snap"]
const ROLL_LANDINGS := ["land_roll", "land_roll_short"]
const LANDINGS := ["land", "land_soft", "swing_land", "land_fall", "land_swing_crouch"] + ROLL_LANDINGS
const DIVE_POSES := ["dive_pike", "dive", "dive_twist", "dive_track"]
const BRACES := ["brace", "roll_brace"]
const FLIGHT := RELEASE_FLIPS + DIVE_POSES + BRACES + SWING_RELEASES + [
	"rise_reach", "rise_tuck", "rise_open", "rise_bound", "soar", "fall", "dive_recover", "dive_entry"]
const MIRRORED := ["swing_start_left", "swing_left", "swing_extend_right", "kick_drive_left", "kick_split_right", "stop_mirror",
	"swing_high_leg_mirror", "swing_jump_left", "corkscrew_mirror", "aerial_evade_mirror",
	"corner_slip_mirror", "corner_curl_mirror"] + MIRRORED_RELEASE_TRICKS
const GAIT := {
	# Source pace and left/right foot plant phases.
	"walk": Vector3(1.68, .27, .76),
	"walk_brisk": Vector3(1.76, .27, .77),
	"walk_light": Vector3(1.66, .27, .76),
	"jog": Vector3(2.85, .27, .77),
	"sprint": Vector3(4.78, .37, .87),
	"sprint_stride": Vector3(4.85, .36, .86),
	"sprint_quick": Vector3(5.65, .34, .84),
	"sprint_light": Vector3(4.60, .39, .89),
}
const AIR_SEGMENTS := {
	"zip_carry_line": Vector3(1.10, 1.58, .46),
	"zip_carry_fold": Vector3(.39, .92, .42),
	"zip_carry_bank": Vector3(.14, .72, .46),
	"zip_cast_over": Vector3(1.30, 1.80, 0.18),
	"zip_cast_quick": Vector3(0.48, 0.93, 0.16),
	"zip_cast_cross": Vector3(0.64, 1.00, 0.19),
	"zip_cast_twin": Vector3(0.34, 0.70, 0.18),
	"zip_draw_brace": Vector3(.20, .85, .24),
	"zip_draw_hip": Vector3(.33, .83, .23),
	"zip_draw_reach": Vector3(0.34, 0.82, 0.24),
	"zip_draw_hook": Vector3(1.04, 1.67, .25),
	"zip_draw_wide": Vector3(.28, .86, .25),
	"zip_exit_fold": Vector3(.36, .77, .25),
	"zip_exit_open": Vector3(.56, .98, .25),
	"zip_exit_step": Vector3(0.58, 0.98, 0.26),
	"zip_exit_kick": Vector3(.51, .87, .23),
	"zip_exit_twist": Vector3(.72, .92, .23),
	"zip_exit_sweep": Vector3(0.40, 0.84, 0.28),
	"point_reel_braced": Vector3(.25, 1.04, .43),
	"point_reel_climb": Vector3(0.60, 1.22, 0.44),
	"point_reel_stride": Vector3(1.17, 1.64, 0.44),
	"point_reel_cross": Vector3(0.13, 0.62, 0.43),
	"point_reel_double": Vector3(.76, 1.56, .45),
	"point_coil_press": Vector3(2.81, 3.40, .25),
	"point_coil_wall": Vector3(1.15, 1.68, .22),
	"point_coil_vault": Vector3(.18, .53, .23),
	"point_coil_load": Vector3(.31, .63, .22),
	"point_spring_step": Vector3(0.53, 0.98, 0.38),
	"point_spring_bound": Vector3(0.35, 0.63, 0.37),
	"point_spring_wall": Vector3(.52, .93, .38),
	"point_spring_split": Vector3(.56, .96, .34),
	"point_spring_stride": Vector3(0.50, 0.88, 0.33),
	"point_reel": Vector3(.78, 1.60, .49),
	"point_coil": Vector3(.37, .80, .22),
	"zip_reach": Vector3(0.73, 1.14, 0.18),
	"zip_draw": Vector3(0.30, 0.76, 0.23),
	"point_foot": Vector3(0.56, 0.92, 0.40),
	"point_hand": Vector3(0.52, 0.96, 0.39),
	"point_both": Vector3(0.44, 0.88, 0.40),
	"corner_slip": Vector3(.21, 1.10, .41),
	"corner_slip_mirror": Vector3(.21, 1.10, .41),
	"corner_curl": Vector3(.70, .88, .39),
	"corner_curl_mirror": Vector3(.70, .88, .39),
	"duck_shoulders": Vector3(.26, 1.17, .38),
	"duck_slide": Vector3(.37, .89, .32),
	"swing_start": Vector3(.10, 1.17, .54),
	"swing_start_left": Vector3(.10, 1.17, .54),
	"swing_reach": Vector3(.73, 1.14, .24),
	"swing_catch": Vector3(.42, 1.04, .23),
	"swing_dive_catch": Vector3(1.30, 1.80, .22),
	"swing_dive_turn": Vector3(.61, 1.09, .22),
	"run_swing": Vector3(.29, .73, .22),
	"kick_drive": Vector3(1.17, 1.64, .18),
	"kick_drive_left": Vector3(1.17, 1.64, .18),
	"kick_split": Vector3(.12, .56, .20),
	"kick_split_right": Vector3(.12, .56, .20),
	"kick_tuck": Vector3(.31, .80, .18),
	"kick_snap": Vector3(1.01, 1.46, .17),
	"swing_land": Vector3(.22, .62, .27),
	"land_soft": Vector3(.17, .95, .38),
	"land_roll": Vector3(.17, 1.43, .74),
	"land_roll_short": Vector3(.11, 1.48, .64),
	"land_fall": Vector3(.20, 1.04, .49),
	"land_swing_crouch": Vector3(1.24, 1.86, .43),
	"land": Vector3(.17, 1.40, .62),
	"brace": Vector3(.02, .16, .15),
	"roll_brace": Vector3(.00, .075, .15),
	"release": Vector3(.40, .72, .17),
	"swing_jump": Vector3(.50, .88, .21),
	"swing_jump_left": Vector3(.50, .88, .21),
	"stop": Vector3(.16, .66, .26),
	"stop_mirror": Vector3(.16, .66, .26),
	"jump_charge": Vector3(.0, .53, .45),
	"jump_tuck": Vector3(.15, .56, .27),
	"run_jump": Vector3(.30, .82, .27),
	"rise_reach": Vector3(.92, 1.14, .37),
	"rise_tuck": Vector3(.53, .84, .38),
	"rise_open": Vector3(.57, .91, .40),
	"rise_bound": Vector3(.71, 1.06, .41),
	"soar": Vector3(.10, .21, 2.6),
	"dive": Vector3(.92, 1.21, .37),
	"dive_twist": Vector3(.90, 1.23, .39),
	"dive_pike": Vector3(.61, .75, .36),
	"dive_track": Vector3(.62, .91, .35),
	"dive_recover": Vector3(1.06, 1.34, .30),
	"dive_entry": Vector3(.53, .99, .34),
	# Airborne source ranges, cut clear of takeoff and foot contact in either direction.
	"air_flip_tuck": Vector3(1.53, 2.06, .62),
	"air_flip_open": Vector3(1.36, .53, .60),
	"air_flip_twist": Vector3(1.30, .56, .68),
	"front_tuck": Vector3(.53, 1.36, .56),
	"front_twist": Vector3(.56, 1.30, .63),
	"standing_backflip": Vector3(.70, 1.28, .60),
	"swing_backflip": Vector3(.54, 1.16, .62),
	"corkscrew": Vector3(.66, 1.16, .53),
	"corkscrew_mirror": Vector3(.66, 1.16, .53),
	"aerial_evade": Vector3(1.82, 2.23, .47),
	"aerial_evade_mirror": Vector3(1.82, 2.23, .47),
	# Keep a single rotation of the Hurricane and exit the other clips before ground contact.
	"hurricane_kick": Vector3(.47, .93, .52),
	"side_flip": Vector3(1.60, 1.97, .57),
	"chapa_giratoria": Vector3(1.40, 2.23, .63),
	"scissor_kick": Vector3(.55, .95, .50),
	"goalkeeper_drop_kick": Vector3(2.30, 2.60, .43),
	"hurricane_kick_mirror": Vector3(.47, .93, .52),
	"side_flip_mirror": Vector3(1.60, 1.97, .57),
	"chapa_giratoria_mirror": Vector3(1.40, 2.23, .63),
	# Keep the sweeping leg rotation and exit as the chest opens.
	"breakdance_swipe": Vector3(2.27, 2.87, .63),
	"breakdance_swipe_mirror": Vector3(2.27, 2.87, .63),
}
const TRANSITION_JOINTS := ["Hips", "Spine1", "LeftArm", "RightArm", "LeftUpLeg", "RightUpLeg"]
# The original soar's limb directions in Mixamo skeleton space (+Z forward).
const SOAR_LIMBS := [
	["LeftArm", "LeftForeArm", Vector3(.37, .43, -.82), .76],
	["LeftForeArm", "LeftHand", Vector3(.28, .58, -.77), .83],
	["RightArm", "RightForeArm", Vector3(-.43, .10, -.90), .82],
	["RightForeArm", "RightHand", Vector3(-.40, .27, -.88), .89],
	["LeftUpLeg", "LeftLeg", Vector3(.18, -.12, .97), .72],
	["LeftLeg", "LeftFoot", Vector3(.07, -.85, -.52), .63],
	["RightUpLeg", "RightLeg", Vector3(-.24, -.94, -.25), .88],
	["RightLeg", "RightFoot", Vector3(-.17, .51, -.84), .82],
]

var index := 1
var model: Node3D
var rig: Skeleton3D
var player: AnimationPlayer
var source: AnimationLibrary
var prepared: AnimationLibrary
var bone_ids: Dictionary[String, int] = {}
var wall_joints := PackedInt32Array()
var current := ""
var current_venom := ""
var venom_only := false
var _playing_venom_only := false
var venom_enabled := true
var venom := VenomMotion.new()
var motion_neutral: Array = []
var motion_velocity := Vector3.ZERO
var motion_steer := 0.0
var jacket: StreetCloth
const NoirCoat = preload("res://noir_coat.gd")
var coat: NoirCoat
var _venom_sequence := 0
var _venom_route := ""
var _venom_route_left := false
var motion_age := 0.0
var stepped_air := false
var _pose_debt := 0.
var right_hand := -1
var left_hand := -1
var right_upper := -1
var right_lower := -1
var left_upper := -1
var left_lower := -1
var web_left := false
var hips := -1
var _support_grip := 0.0
var _left_grip := 0.0
var _right_grip := 0.0
var _left_target := Vector3.ZERO
var _right_target := Vector3.ZERO
var _left_load := 0.0
var _right_load := 0.0
var _pose_from: Array[Quaternion] = []
var _rendered_pose: Array[Quaternion] = []
var _angular_velocity := PackedVector3Array()
var _outgoing_velocity := PackedVector3Array()
var _hips_from := Vector3.ZERO
var restore_base_pose: Callable
var _joined_swing := false
var _recovering_sweep := false
var _blend_age := 0.0
var _blending_from_trick := false
var _blending_from_wall := false
var _release_age := 1.0
var _reach_age := 1.0
var _outgoing_left := false
var _released_upper := Vector3.ZERO
var _released_forearm := Vector3.ZERO
var _release_shape := Vector3.ZERO
var _shoulder_turn := 0.0
var _hip_turn := 0.0
var _recent_motions: Dictionary[String, Array] = {}
var _transition_tracks: Dictionary[Animation, Array] = {}
var _selection_count := 0

func choose(who: int) -> void:
	who = posmod(who, CHARACTERS.size())
	if model != null and who == index:
		return
	if model != null:
		if venom.native != null:
			venom.native.free()
		venom = VenomMotion.new()
		model.free()
	_fists.clear()
	_open_digits.clear()
	index = who
	var tag: String = CHARACTERS[index]
	model = (load("res://characters/%s.glb" % tag) as PackedScene).instantiate() as Node3D
	add_child(model)
	rig = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	bone_ids.clear()
	for i in rig.get_bone_count():
		var label := str(rig.get_bone_name(i)).trim_prefix("mixamorig").lstrip(":_")
		bone_ids[label] = i
	wall_joints.clear()
	for label in WALL_JOINTS:
		var id := bone(label)
		if id >= 0:
			wall_joints.append(id)
	right_hand = bone("RightHand")
	left_hand = bone("LeftHand")
	right_upper = bone("RightArm")
	right_lower = bone("RightForeArm")
	left_upper = bone("LeftArm")
	left_lower = bone("LeftForeArm")
	hips = bone("Hips")
	_cache_dive_fingers()
	var motion_tag := Suits.motion(tag)
	awaiting_bank = OS.has_feature("web") and not FileAccess.file_exists("res://libraries/traversal.res")
	locker_only = motion_tag=="peter" and awaiting_bank
	var base := load("res://libraries/locker.res" if locker_only else "res://libraries/%s.res" % motion_tag) as AnimationLibrary
	var tricks_path := "res://libraries/tricks/%s.res" % motion_tag
	var tricks := load(tricks_path) as AnimationLibrary if ResourceLoader.exists(tricks_path) else null
	var baked: bool = base.has_meta("baked_gameplay")
	motion_neutral = base.get_meta("motion_neutral", [])
	coat = NoirCoat.new(rig,hips) if tag == "noir" else null
	jacket = StreetCloth.new(self) if tag == "street" else null
	source = AnimationLibrary.new() if baked else base.duplicate() as AnimationLibrary
	if tricks:
		for clip in tricks.get_animation_list():
			source.add_animation(clip, tricks.get_animation(clip))
	prepared = base.duplicate() as AnimationLibrary if baked else AnimationLibrary.new()
	if not baked and not awaiting_bank:
		for trick: String in STRAIGHT_RELEASE_TRICKS + BANKED_RELEASE_TRICKS + MIRRORED_RELEASE_TRICKS + ZIP_MOTIONS + POINT_MOTIONS:
			prepare_motion(trick)
	# Both the dismount and gameplay sample motion/idle directly.
	if prepared.has_animation("idle_shift"):
		if prepared.has_animation("idle"):
			prepared.remove_animation("idle")
		prepared.add_animation("idle", prepared.get_animation("idle_shift"))
	player = AnimationPlayer.new()
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	model.add_child(player)
	player.add_animation_library(&"motion", prepared)
	current = ""
	current_venom = ""
	_recent_motions.clear()
	_transition_tracks.clear()
	reset_web_pose()
	play_motion("idle")
	player.advance(0.0)

	pole_neutral.clear()
	for joint in rig.get_bone_count():
		pole_neutral.append(rig.get_bone_pose_rotation(joint))
var pole_neutral:Array[Quaternion]=[]

func mount_gameplay() -> void:
	awaiting_bank=false
	charge_bank=load("res://libraries/charge.res") as AnimationLibrary
	Takes.BANK=load("res://libraries/traversal.res") as AnimationLibrary
	venom_gameplay = load("res://libraries/venom_gameplay.res") as AnimationLibrary
	if not locker_only:return
	var full := load("res://libraries/peter.res") as AnimationLibrary
	for key in full.get_animation_list():
		if not prepared.has_animation(key):
			prepared.add_animation(key,full.get_animation(key))
	locker_only=false

func bone(label: String) -> int:
	return bone_ids.get(label, -1)

func grounded_idle() -> String:
	if current == "idle_personality":
		return "idle" if motion_age >= player.current_animation_length else current
	if current == "idle" and motion_age < 4.6:
		return current
	return "idle_personality"

func play_motion(key: String, rate := 1.0, restart := false, source_override := -1) -> void:
	var gameplay := not key.begins_with("preview/")
	var mode_changed := gameplay and _playing_venom_only != venom_only
	var draw_changed := key == "jump_charge" and (source_override == Takes.DRAW) != (takes.active in [Takes.SLING_BRACE,"Spiderman_WebZip","WireExtend"])
	if current == key and not restart and not mode_changed and not draw_changed:
		player.speed_scale = _motion_rate(key, rate)
		return
	var phase := -1.0
	if mode_changed and current == key and not restart and player.current_animation_length > 0.0:
		phase = player.current_animation_position / player.current_animation_length
	# A route override or the animation preset must never replace Falling Idle.
	var take := [] if awaiting_bank or key == "fall" else takes.resolve(self, key, source_override)
	var use_venom := key != "fall" and key not in IDLES and not awaiting_bank and take.is_empty() and gameplay and not key.begins_with("thread_") and (venom_only or (_use_venom(key) if source_override < 0 else source_override == 1))
	var next_venom := str(VenomTraversal.profile(key)[0]) if use_venom else ""
	if not take.is_empty(): next_venom = take[0]
	if mode_changed and current == key and not restart and current_venom == next_venom:
		_playing_venom_only = venom_only
		player.speed_scale = _motion_rate(key, rate)
		return
	var motion_name := key.replace("/", "_")
	var animation: Animation
	if not take.is_empty():
		var mirrored := take_mirror(key)
		if source_override in [Takes.DRAW,Takes.SLING_LAUNCH]:mirrored=takes.draw_left
		elif source_override==Takes.EXIT:mirrored=takes.air.mirror
		elif source_override in [Takes.POINT_DRAW,Takes.ZIP_DRAW]:mirrored=_venom_route_left
		elif source_override==Takes.SINGLE:mirrored=key.ends_with("_mirror")
		motion_name = take_name(key, take, mirrored)
		animation = prepare_take(key, take, mirrored)
	elif use_venom:
		var left := _venom_mirror(key)
		motion_name = _venom_motion_name(key, left)
		animation = prepare_venom(key, left)
	else:
		animation = prepare_motion(key)
	if animation == null:
		return
	venom.select(self, key)
	var matched_phase := -1.0
	if GAIT.has(key) and GAIT.has(current) and player.current_animation_length > 0.0:
		matched_phase = match_foot_phase(current, key, next_venom)
	var start_time := 0.0
	if take.is_empty() and not current.is_empty() and (key in SWING_RELEASES or key in SWING_ENTRIES) and key != "run_swing" and (
			key not in SWING_STARTS and not (use_venom and key in SWING_RELEASES)):
		start_time = match_transition_pose(animation).y
	# Match the actual outgoing pose, including interrupted flips, without
	# delaying the new cast or replaying the previous trick.
	if key in SWING_ENTRIES and (current in RELEASE_FLIPS or current in SWING_RELEASES):
		start_time = match_transition_pose(animation).y
		if takes.family == "roll" and not take.is_empty():
			start_time = minf(start_time,animation.length * .08)
	elif key in SWING_RELEASES and not take.is_empty() and takes.finish not in ["double","open","recover"]:
		start_time = minf(match_transition_pose(animation).y,animation.length*.13)
	# Both halves of a paired exit share the same authored boundary frame.
	_recovering_sweep = current in SWING_RELEASES and current_venom == "H_Biohazard_WireSwingAttack2" and key in ["soar","fall"]
	_joined_swing = key in SWING_BODIES and current in SWING_ENTRIES and not take.is_empty() and current_venom == next_venom
	var same_take := (key == "swing_backflip" and current in SWING_RELEASES
		and (next_venom == "WireSwingJump" or not take.is_empty()) and current_venom == next_venom)
	if key in ZIP_MOTIONS and current in ZIP_MOTIONS and next_venom != "" and next_venom == current_venom:
		same_take = next_venom=="DI_slingshot_01" or is_equal_approx(VenomTraversal.profile(current)[2],VenomTraversal.profile(key)[1])
	var blend := .085 if key in ["jump", "run_jump"] else .15
	# The crane turn already blends the entire rig. Capturing that overlay
	# as the source of another fade would turn the pelvis twice.
	if key in IDLES and current in IDLES:
		blend = .36
	if same_take or (key == "fall" and current == "run_jump" and not takes.launched and restore_base_pose.is_valid()):
		_pose_from.clear()
		_blending_from_wall = false
		blend = 0.0
	elif (not current.is_empty() and not key.begins_with("preview/") and not current.begins_with("preview/")
			and (uses_pose_blend(current) or uses_pose_blend(key))):
		# Carry the rendered pose, including the outgoing line and IK, into the new motion.
		_pose_from.resize(rig.get_bone_count())
		for i in _pose_from.size():
			_pose_from[i] = rig.get_bone_pose_rotation(i)
		_outgoing_velocity = _angular_velocity.duplicate()
		_hips_from = rig.get_bone_pose_position(hips)
		_blending_from_wall = key not in WALL_LOOPS and (current in WALL_LOOPS or (_blending_from_wall and _blend_age < .067))
		_blend_age = 0.0
		_blending_from_trick = current in RELEASE_FLIPS
		blend = 0.0
	else:
		_pose_from.clear()
		_blending_from_wall = false
	if restart and current == key:
		player.stop(true)
	player.play("motion/" + motion_name, blend)
	if phase >= 0.0:
		player.seek(phase * player.current_animation_length)
	elif matched_phase >= 0.0:
		player.seek(matched_phase * player.current_animation_length)
	elif start_time > 0.0:
		player.seek(start_time)
	current = key
	current_venom = next_venom
	takes.active = "" if take.is_empty() else next_venom
	if gameplay:
		_playing_venom_only = venom_only
	if key.begins_with(VenomMotion.KEY):
		current_venom = key.trim_prefix(VenomMotion.KEY)
	player.speed_scale = _motion_rate(key, rate)
	if source_override==Takes.EXIT:
		takes.air.start_phase=start_time/animation.length
	motion_age = 0.0

static func motion_source(key: String) -> String:
	return CLIPS.get(key, CONTACT_CLIPS.get(key, key.trim_prefix("preview/")))

func prepare_motion(key: String) -> Animation:
	var motion_name := key.replace("/", "_")
	if prepared.has_animation(motion_name):
		return prepared.get_animation(motion_name)
	if key == "idle_personality":
		var original_idle: Animation = preload("res://libraries/personality.res")
		var personality := VenomMotion.retarget_span(self, original_idle, Vector3(0, original_idle.length, original_idle.length), false)
		personality.loop_mode = Animation.LOOP_LINEAR
		prepared.add_animation(motion_name, personality)
		return personality
	var id: String = motion_source(key)
	if id.begins_with(VenomMotion.PREFIX):
		var preview := VenomMotion.retarget(self, id.trim_prefix(VenomMotion.PREFIX))
		if preview:
			prepared.add_animation(motion_name, preview)
		return preview
	if key == "carry_box" and prepared.has_meta("baked_gameplay") and load_carry():
		var box := "box_" + Suits.motion(CHARACTERS[index])
		if carry_bank.has_animation(box):
			var idle := carry_bank.get_animation(box)
			prepared.add_animation(motion_name,idle)
			return idle
	if not source.has_animation(id):
		return null
	var original := source.get_animation(id)
	var animation: Animation
	if key in AIR_SEGMENTS or key in CONTACT_SEGMENTS or key in MIRRORED:
		var segment: Vector3 = CONTACT_SEGMENTS.get(key, AIR_SEGMENTS.get(key, Vector3(0.0, original.length, original.length)))
		segment.x = minf(segment.x, maxf(0.0, original.length - .02))
		segment.y = minf(segment.y, original.length)
		var samples := ceili(original.length * 30.0) + 1 if key not in AIR_SEGMENTS else (31 if key in RELEASE_FLIPS else 17)
		animation = air_segment(original, segment, key in MIRRORED, samples)
	else:
		animation = original.duplicate() as Animation
	var looping := key == "carry_box" or key in IDLES or GAIT.has(key) or key in WALL_LOOPS or key in ["fall", "ledge_hang"] or key.begins_with("preview/")
	animation.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	keep_in_place(animation, key)
	if key.begins_with("turn_"):
		keep_turn_heading(animation)
	limit_web_heading(animation, key)
	prepared.add_animation(motion_name, animation)
	return animation

func venom_swing() -> bool:
	return venom_only or venom_enabled

func begin_venom_route(action: String, left: bool) -> void:
	_venom_route = action
	_venom_route_left = left

func _venom_roll() -> float:
	_venom_sequence += 1
	return float(posmod(hash([index, _venom_sequence, 71]), 1009)) / 1009.0

func _use_venom(key: String) -> bool:
	# Keep a stable contact cycle at each speed band.
	if key in ["jog","sprint_stride"] and venom_enabled: return true
	if key in WALKS or key == "fall":
		return false
	if not venom_enabled or (not VenomTraversal.CLIPS.has(key) and not VenomTraversal.CLIPS.has(key.trim_suffix("_mirror"))):
		return false
	if not _venom_route.is_empty() and key.begins_with(_venom_route + "_"):
		return true
	if key in ["swing", "swing_left"] or key in SWING_RELEASES:
		return true
	if key in SWING_STARTS:
		# Unpaired auditions may sample both libraries. Live paired casts
		# explicitly request their matching source in catch_web.
		return _venom_roll() < VenomTraversal.chance(key, motion_velocity, motion_steer)
	if key in SWING_ENTRIES or key in SWING_BODIES or key in SWING_KICKS:
		return false
	return _venom_roll() < VenomTraversal.chance(key, motion_velocity, motion_steer)

func _venom_mirror(key: String) -> bool:
	# DodgeLeft and DodgeRight already contain a direction.
	if key == "sling_pull_mirror": return true
	if key.begins_with("corner_"):
		return false
	if key.begins_with("point_") or key.begins_with("zip_"):
		return _venom_route_left
	if key in ["release", "swing_backflip"]:
		return web_left
	return key in MIRRORED

static func _venom_motion_name(key: String, mirrored: bool) -> String:
	return "venom_" + key + ("_left_cast" if mirrored else "")

func prepare_venom(key: String, mirrored := false) -> Animation:
	var motion_name := _venom_motion_name(key, mirrored)
	if prepared.has_animation(motion_name):
		return prepared.get_animation(motion_name)
	var profile := VenomTraversal.profile(key)
	if not venom_gameplay:venom_gameplay=load("res://libraries/venom_gameplay.res") as AnimationLibrary
	var bank := venom_gameplay
	if key.begins_with("carry_"):
		if not load_carry(): return null
		bank = carry_bank
	var original := bank.get_animation(profile[0])
	var duration := original.length
	if AIR_SEGMENTS.has(key):
		duration = AIR_SEGMENTS[key].z
	elif CONTACT_SEGMENTS.has(key):
		duration = CONTACT_SEGMENTS[key].z
	var segment := Vector3(float(profile[1]) * original.length, float(profile[2]) * original.length, duration)
	var clip := VenomMotion.retarget_span(self, original, segment, mirrored)
	if key in SWING_BODIES or key in SWING_ENTRIES or key in SWING_RELEASES:_fit_neck(clip)
	clip.loop_mode = Animation.LOOP_LINEAR if key.begins_with("carry_walk") or key.begins_with("carry_run") or key.begins_with("carry_idle") or key in IDLES or key in GAIT or key in WALL_LOOPS or key in ["soar", "fall", "ledge_hang"] else Animation.LOOP_NONE
	keep_in_place(clip, key)
	if key.begins_with("turn_"):
		keep_turn_heading(clip)
	if key not in ZIP_MOTIONS and key not in POINT_REELS:
		limit_web_heading(clip, key)
	prepared.add_animation(motion_name, clip)
	return clip

func take_mirror(key: String) -> bool:
	if key in SWING_ENTRIES or key in SWING_RELEASES or key in SWING_BODIES or key == "swing_backflip":
		# These takes were authored with the left hand high.
		if (key in SWING_BODIES or key in SWING_ENTRIES) and takes.family in ["inside","tuck","coil","pull"]:return not web_left
		return web_left
	return key.ends_with("_mirror")

func take_name(key: String, take: Array, mirrored: bool) -> String:
	var span_id := "_" + str(take[1]) + "_" + str(take[2]) if key == "run_jump" or key in SWING_RELEASES or take[0]=="H_Biohazard_WireSwingAttack2" else ""
	return "catalog_" + key + "_" + str(take[0]) + span_id + ("_left" if mirrored else "")

static var infinity_bank: AnimationLibrary
static var swing_bank: AnimationLibrary

# M_power_10 freezes inverted after 80%. Complete the roll using the
# mirrored side dodge as the legs come back underneath the torso. Build once per
# rig/hand so the controller still owns the full 0.62 second release clock.
func _complete_roll(clip: Animation, mirrored: bool) -> void:
	var src := Takes.BANK.get_animation("Spiderman_DodgeLeft")
	var recovery := VenomMotion.retarget_span(self, src, Vector3(.22*src.length,.74*src.length,.33), not mirrored)
	for track in clip.get_track_count():
		var kind := clip.track_get_type(track)
		var other := recovery.find_track(clip.track_get_path(track),kind)
		if other < 0:continue
		var values := []
		for frame in clip.track_get_key_count(track):
			var t := clip.track_get_key_time(track,frame)
			var at := minf(t + .083*smoothstep(.0,.21,t),clip.length)
			var tail := clampf(t-(clip.length-recovery.length),0.,recovery.length)
			var mix := smoothstep(clip.length-.36,clip.length-.16,t)
			if kind == Animation.TYPE_ROTATION_3D:
				var q := clip.rotation_track_interpolate(track,at)
				values.append(q.slerp(recovery.rotation_track_interpolate(other,tail),mix).normalized())
			else:
				var point := clip.position_track_interpolate(track,at)
				values.append(point.lerp(recovery.position_track_interpolate(other,tail),mix))
		for frame in values.size():
			clip.track_set_key_value(track,frame,values[frame])

func prepare_take(key: String, take: Array, mirrored: bool) -> Animation:
	var id := take_name(key, take, mirrored)
	if prepared.has_animation(id): return prepared.get_animation(id)
	var tag := str(take[0])
	if tag.begins_with("@"):
		var move:=tag.substr(1)
		if mirrored and (move+"_mirror") in MIRRORED:move+="_mirror"
		var baked:=prepare_motion(move)
		if baked:
			prepared.add_animation(id,baked)
			return baked
		tag="DodgeLeft"
	var bank := Takes.BANK
	if tag.begins_with("DI_"):
		if not infinity_bank:infinity_bank=load("res://infinity_air.res")
		bank=infinity_bank
	elif not bank.has_animation(tag):
		if not venom_gameplay:venom_gameplay=load("res://libraries/venom_gameplay.res")
		if venom_gameplay.has_animation(tag):bank=venom_gameplay
		elif tag in [Takes.SLING_BRACE,Takes.SLING_FLIGHT] or key in SWING_ENTRIES or key in SWING_BODIES or key in SWING_RELEASES or key=="swing_backflip":
			if not swing_bank:swing_bank=load("res://swing_bank.res")
			bank=swing_bank
		else:
			if not charge_bank:charge_bank=load("res://libraries/charge.res")
			bank=charge_bank
	var original := bank.get_animation(tag)
	var span := Vector3(take[1]*original.length, take[2]*original.length, original.length)
	if AIR_SEGMENTS.has(key): span.z = AIR_SEGMENTS[key].z
	if key in SWING_RELEASES and take.size()>3:span.z=.76
	if key=="run_jump" and tag in [Takes.SLING_FLIGHT,"Spiderman_WebZip","WireExtend"]:span.z=.52
	if tag.begins_with("DI_dive") or key in IDLES:span.z=span.y-span.x
	var clip := VenomMotion.retarget_span(self, original, span, mirrored)
	if (key=="swing_backflip" or key in SWING_RELEASES) and tag=="M_power_10":
		_complete_roll(clip,mirrored)
	_fit_neck(clip)
	clip.loop_mode = Animation.LOOP_LINEAR if key in GAIT else Animation.LOOP_NONE
	keep_in_place(clip, key)
	prepared.add_animation(id, clip)
	return clip

func audition(key: String, source := -1) -> Animation:
	var take := takes.resolve(self, key, source)
	if not take.is_empty(): return prepare_take(key, take, take_mirror(key))
	if source == 1: return prepare_venom(key, _venom_mirror(key))
	return prepare_motion(key)

func _gait(key: String, authored: String) -> Vector3:
	return Takes.FEET.get(authored, VenomTraversal.GAITS.get(authored, GAIT.get(key, Vector3.ZERO)))

func _motion_rate(key: String, rate: float) -> float:
	if current_venom.is_empty() or not GAIT.has(key):
		return rate
	var pace := _gait(key, current_venom).x
	return clampf(rate * GAIT[key].x / pace, .45, 1.78)

func uses_pose_blend(key: String) -> bool:
	if key.begins_with("thread_"):
		return true
	return key in SWING_ENTRIES or key in SWING_BODIES or key in SWING_KICKS or key in FLIGHT or key in LANDINGS or key in CONTACT_CLIPS or key in WEB_ACTION_CLIPS or key == "jump_charge"

static func swing_sample(key: String, angle: float) -> float:
	var bands: Vector3 = SWING_BODIES[key]
	var low := lerpf(bands.x, bands.y, smoothstep(-.97, -.075, angle))
	return lerpf(low, bands.z, smoothstep(-.075, .94, angle))

func pick_motion(group: String, candidates: Array, preferences: Dictionary = {}, match_pose := true,
		swing_angle := INF, outgoing: Animation = null) -> String:
	var recent: Array = _recent_motions.get(group, [])
	var web_group := group.begins_with("zip_") or group.begins_with("point_")
	var deep_pool := web_group or group in ["trick", "double_jump", "swing_climb", "swing_crest", "swing_arc"]
	var best: String = candidates[0]
	var best_score := -INF
	for candidate: String in candidates:
		var motion := audition(candidate)
		if motion == null:
			continue
		var recency := recent.find(motion_source(candidate))
		var score: float = preferences.get(candidate, 0.0)
		if recency >= 0:
			score -= [1.30, .95, .70, .42][recency] * (1.45 if web_group else 1.0)
			if group == "trick":
				score -= .58
		score += float(posmod(hash([index, _selection_count, candidate]), 997)) / 997.0 * .23
		if match_pose:
			var sample := swing_sample(candidate, swing_angle) if candidate in SWING_BODIES and not is_inf(swing_angle) else -1.0
			if outgoing:
				sample = 0.0
			score -= match_transition_pose(motion, sample, outgoing).x * .30
		if score > best_score:
			best = candidate
			best_score = score
	_selection_count += 1
	recent.erase(motion_source(best))
	recent.push_front(motion_source(best))
	recent.resize(mini(recent.size(), 4 if deep_pool else 2))
	_recent_motions[group] = recent
	return best

func match_transition_pose(animation: Animation, phase := -1.0, outgoing: Animation = null) -> Vector2:
	var costs := PackedFloat32Array()
	costs.resize(1 if phase >= 0.0 else 5)
	if not _transition_tracks.has(animation):
		var tracks: Array[Vector2i] = []
		for track in animation.get_track_count():
			if animation.track_get_type(track) != Animation.TYPE_ROTATION_3D:
				continue
			var label := str(animation.track_get_path(track).get_subname(0)).trim_prefix("mixamorig").lstrip(":_")
			var joint := bone(label)
			if joint >= 0 and label in TRANSITION_JOINTS:
				tracks.append(Vector2i(track, joint))
		_transition_tracks[animation] = tracks
	for row: Vector2i in _transition_tracks[animation]:
		var track := row.x
		var rotation := rig.get_bone_pose_rotation(row.y)
		if outgoing:
			var previous_track := outgoing.find_track(animation.track_get_path(track), Animation.TYPE_ROTATION_3D)
			if previous_track >= 0:
				rotation = outgoing.rotation_track_interpolate(previous_track, outgoing.length)
		for sample in costs.size():
			var time := animation.length * (phase if phase >= 0.0 else .065 * sample)
			var entry := animation.rotation_track_interpolate(track, time)
			var difference := 1.0 - absf(rotation.dot(entry))
			costs[sample] += difference * (1.8 if row.y == hips else 1.0)
	var best := 0
	for i in range(1, costs.size()):
		if costs[i] < costs[best]:
			best = i
	return Vector2(costs[best], animation.length * .065 * best)

func match_foot_phase(from: String, to: String, next_venom := "") -> float:
	var previous := _gait(from, current_venom)
	var next := _gait(to, next_venom)
	var phase := fposmod(player.current_animation_position / player.current_animation_length - previous.y, 1.0)
	var right := fposmod(previous.z - previous.y, 1.0)
	var next_right := fposmod(next.z - next.y, 1.0)
	var matched := remap(phase, 0.0, right, 0.0, next_right) if phase < right else remap(phase, right, 1.0, next_right, 1.0)
	return fposmod(next.y + matched, 1.0)

func near_foot_plant() -> bool:
	if current not in GAIT or player.current_animation_length <= 0.0:
		return false
	var phase := player.current_animation_position / player.current_animation_length
	var gait := _gait(current, current_venom)
	return minf(absf(wrapf(phase - gait.y, -.5, .5)), absf(wrapf(phase - gait.z, -.5, .5))) < .065

func left_foot_leads() -> bool:
	if current not in GAIT or player.current_animation_length <= 0.0:
		return true
	var phase := player.current_animation_position / player.current_animation_length
	var gait := _gait(current, current_venom)
	return fposmod(gait.y - phase, 1.0) < fposmod(gait.z - phase, 1.0)

func gait_rate(key: String, speed: float) -> float:
	return clampf(speed / float(GAIT[key].x), .45, 1.78)

func air_segment(original: Animation, segment: Vector3, mirror := false, samples := 13) -> Animation:
	var result := Animation.new()
	result.length = segment.z
	for track in original.get_track_count():
		var kind := original.track_get_type(track)
		var path := original.track_get_path(track)
		if kind == Animation.TYPE_POSITION_3D:
			var root_track := result.add_track(kind)
			result.track_set_path(root_track, path)
			var rest_position: Vector3 = original.track_get_key_value(track, 0)
			for sample in samples:
				var fraction := float(sample) / (samples - 1)
				var sampled := original.position_track_interpolate(track, lerpf(segment.x, segment.y, fraction))
				result.position_track_insert_key(root_track, fraction * result.length,
					Vector3(rest_position.x, sampled.y, rest_position.z))
		elif kind == Animation.TYPE_ROTATION_3D:
			var rotation_track := result.add_track(kind)
			var source_rest := Quaternion.IDENTITY
			var target_rest := Quaternion.IDENTITY
			var reflected_frame := Basis.IDENTITY
			if mirror:
				var track_bone := str(path.get_subname(0))
				var label := track_bone.trim_prefix("mixamorig").lstrip(":_")
				var source_bone := bone(label)
				var opposite := label.replace("Left", "Right") if label.begins_with("Left") else label.replace("Right", "Left")
				var target_bone := bone(opposite)
				if mini(source_bone, target_bone) >= 0:
					path = NodePath(str(path).get_slice(":", 0) + ":" + str(rig.get_bone_name(target_bone)))
					source_rest = neutral_rotation(source_bone)
					target_rest = neutral_rotation(target_bone)
					var reflection := Basis.from_scale(Vector3(-1, 1, 1))
					reflected_frame = rest_parent_basis(target_bone).transposed() * reflection * rest_parent_basis(source_bone)
			result.track_set_path(rotation_track, path)
			for sample in samples:
				var fraction := float(sample) / (samples - 1)
				var rotation := original.rotation_track_interpolate(track, lerpf(segment.x, segment.y, fraction))
				if mirror:
					var delta := Basis(rotation * source_rest.inverse())
					var reflected := reflected_frame * delta * reflected_frame.transposed()
					rotation = reflected.orthonormalized().get_rotation_quaternion() * target_rest
				result.rotation_track_insert_key(rotation_track, fraction * result.length, rotation)
	return result

func neutral_rotation(joint: int) -> Quaternion:
	if motion_neutral.is_empty():
		return rig.get_bone_rest(joint).basis.orthonormalized().get_rotation_quaternion()
	var parent := rig.get_bone_parent(joint)
	return motion_neutral[parent].inverse() * motion_neutral[joint] if parent >= 0 else motion_neutral[joint]

func rest_parent_basis(joint: int) -> Basis:
	var parent := rig.get_bone_parent(joint)
	if parent >= 0 and not motion_neutral.is_empty():
		return Basis(motion_neutral[parent])
	return rig.get_bone_global_rest(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY

func keep_in_place(animation: Animation, key: String) -> void:
	for track in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_POSITION_3D:
			continue
		var base: Vector3 = animation.track_get_key_value(track, 0)
		if (key in AIR_SEGMENTS or key in CONTACT_CLIPS) and str(animation.track_get_path(track)).ends_with("Hips"):
			base = rig.get_bone_rest(hips).origin
		var amount := .85 if key in LANDINGS else (.82 if key == "idle" else .48)
		if key == "soar" or key in CONTACT_CLIPS:
			amount = 0.0
		var max_drop := .76 if key in ROLL_LANDINGS else .45
		for sample in animation.track_get_key_count(track):
			var translated: Vector3 = animation.track_get_key_value(track, sample)
			var rise := clampf((translated.y - base.y) * amount, -max_drop, .33)
			animation.track_set_key_value(track, sample, base + Vector3.UP * rise)

func keep_turn_heading(animation: Animation) -> void:
	for track in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_ROTATION_3D or not str(animation.track_get_path(track)).ends_with("Hips"):
			continue
		var first: Quaternion = animation.track_get_key_value(track, 0)
		var forward := Basis(first).z.slide(Vector3.UP).normalized()
		for sample in animation.track_get_key_count(track):
			var rotation: Quaternion = animation.track_get_key_value(track, sample)
			var yaw := forward.signed_angle_to(Basis(rotation).z.slide(Vector3.UP).normalized(), Vector3.UP)
			animation.track_set_key_value(track, sample, (Quaternion(Vector3.UP, -yaw) * rotation).normalized())

func limit_web_heading(animation: Animation, key: String) -> void:
	var max_yaw := .26 if key in POINT_COILS else (.72 if key in POINT_PLANTS else INF)
	if key in POINT_REELS or key in ZIP_CASTS or key in ZIP_DRAWS or key in ZIP_CARRIES:
		max_yaw = .86
	if is_inf(max_yaw):
		return
	var parent := rest_parent_basis(hips)
	var local_forward := (parent * Basis(neutral_rotation(hips))).transposed() * Vector3.BACK
	var local_up := parent.transposed() * Vector3.UP
	for track in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_ROTATION_3D or not str(animation.track_get_path(track)).ends_with("Hips"):
			continue
		var heading := 0.0
		for sample in animation.track_get_key_count(track):
			var rotation: Quaternion = animation.track_get_key_value(track, sample)
			var forward := (parent * (rotation * local_forward)).slide(Vector3.UP)
			if forward.length_squared() >= .025:
				var yaw := Vector3.BACK.signed_angle_to(forward.normalized(), Vector3.UP)
				heading += wrapf(yaw - heading, -PI, PI)
			var correction := clampf(heading, -max_yaw, max_yaw) - heading
			animation.track_set_key_value(track, sample, (Quaternion(local_up, correction) * rotation).normalized())

func advance(dt: float, web_on: bool, anchor: Vector3, fixed_phase: float = -1.0,
		ground_speed := 0.0, web_shape := Vector2.ZERO, swing_pose := Vector4.ZERO, air_pose := Vector2.ZERO,
		swing_expression := Vector3.ZERO, wing_pose := false) -> void:
	if restore_base_pose.is_valid(): restore_base_pose.call()
	# Bank clips without finger tracks leave the previous IK pose in place.
	# Restore the exact pre-grip rotations before sampling the next frame.
	if not _open_digits.is_empty():
		for joint in _open_digits:
			rig.set_bone_pose_rotation(joint,_open_digits[joint])
		_open_digits.clear()
	motion_age += dt
	var prior := player.current_animation_position
	# Only sample loose airborne cycles on twos. Keep physics, camera, hand
	# contacts, grounded gait and authored move clocks at their native rate.
	if stepped_air and current in ["fall", "fall_fast"] and not web_on and fixed_phase < 0. and motion_age > .18 and not (_recovering_sweep and not _pose_from.is_empty()):
		_pose_debt += dt
		var slice := floorf(_pose_debt * 12.) / 12.
		if slice > 0.:
			player.advance(slice)
			_pose_debt -= slice
	else:
		_pose_debt = 0.
		player.advance(dt)
	if ground_speed > .7 and GAIT.has(current) and player.current_animation_length > 0.0:
		var duration := player.current_animation_length
		var traveled := fposmod(player.current_animation_position - prior, duration)
		var gait := _gait(current, current_venom)
		for beat: float in [gait.y, gait.z]:
			if fposmod(beat * duration - prior, duration) < traveled:
				footstep.emit(lerpf(.24, .72, smoothstep(1.6, 8.2, ground_speed)))
	if fixed_phase >= 0.0 and player.current_animation_length > 0:
		if not current_venom.is_empty() and current in SWING_BODIES:
			var bands: Vector3 = SWING_BODIES[current]
			fixed_phase = remap(fixed_phase, bands.x, bands.z, .08, .93)
		var edge := 0. if current == "jump_charge" and current_venom in [Takes.SLING_BRACE,"WireExtend","Spiderman_WebZip"] or current in SWING_RELEASES or current in ZIP_MOTIONS or current in POINT_MOTIONS else .04
		var time := clampf(fixed_phase, edge, 1.-edge) * player.current_animation_length
		player.seek(time, true)
	if venom.native != null:
		venom.sync(player.current_animation_position)
	var left_on := web_on and web_left
	var right_on := web_on and not web_left
	var authored_entry := current in SWING_ENTRIES
	var authored_start := current in SWING_STARTS
	_left_grip = move_toward(_left_grip, float(left_on), dt * (10.5 if left_on else 15.0))
	_right_grip = move_toward(_right_grip, float(right_on), dt * (10.5 if right_on else 15.0))
	if web_on:
		if web_left:
			_left_target = anchor
			_left_load = web_shape.x
		else:
			_right_target = anchor
			_right_load = web_shape.x
	_release_age += dt
	_reach_age += dt
	if current == "soar" and not wing_pose:
		for limb: Array in SOAR_LIMBS:
			# WallRunJumpOff already splits the knees, but its arms reach forward.
			# Match the swept arms on both takes when returning from a trick.
			var shaping := air_pose.x
			if not current_venom.is_empty() and "Leg" in limb[0]:
				shaping *= .42
			var joint := bone(limb[0])
			var child := bone(limb[1])
			if joint >= 0 and child >= 0:
				aim_joint(joint, limb_direction(joint, child), limb[2], shaping * float(limb[3]))
	carry_turn(dt, web_shape.y)
	if not current_venom.is_empty():
		swing_pose.y *= .70
		swing_pose.z *= .72
	if web_on:
		if authored_start:
			swing_pose.y *= smoothstep(.24, .48, motion_age)
		shape_swing(swing_pose, web_shape, swing_expression)
	elif wing_pose:
		pass # Wing rig shapes the sampled clip after body clearance.
	elif current_venom.begins_with("DI_dive"):
		rotate_joint(bone("Spine2"),Vector3.BACK,web_shape.y*.12)
	elif current == "dive_recover":
		shape_glide(air_pose, web_shape.y)
	elif current in DIVE_POSES or (current in ["fall", "dive_entry"] and air_pose.x > .001):
		if current == "fall":
			shape_tracked_fall(air_pose.x, air_pose.y, web_shape.y, dt)
		else:
			shape_dive(air_pose, web_shape.y)
	blend_web_pose(dt)
	var reach_bias := lerpf(.40, 1.0, smoothstep(.025, .18, _reach_age)) if authored_entry else 1.0
	if authored_start:
		reach_bias = lerpf(.12, 1.0, smoothstep(.09, .26, _reach_age))
	if _left_grip > .01:
		align_grip(true, _left_target, _left_load, smoothstep(0.0, 1.0, _left_grip) * reach_bias)
	if _right_grip > .01:
		align_grip(false, _right_target, _right_load, smoothstep(0.0, 1.0, _right_grip) * reach_bias)
	sweep_released_arm(web_on)
	if web_on:
		shape_swing_hands(dt, anchor, web_shape.x, swing_pose, web_shape.y)
	else:
		_support_grip = 0.
	if takes.active == "A_Ultimate_END_RM" or (not takes.charged_take.is_empty() and takes.active == takes.charged_take[0]):
		relax_air_wrists()
	record_pose_motion(dt)
	if jacket != null:
		jacket.advance(self, dt)

# Limit twist in forearm-local space first. Aligning the fingers alone
# cannot detect a palm rotated 180 degrees around the forearm.
func relax_air_wrists() -> void:
	for left in [true,false]:
		var hand := left_hand if left else right_hand
		var middle := bone("LeftHandMiddle1" if left else "RightHandMiddle1")
		if mini(hand,middle)<0:continue
		var rest := rig.get_bone_rest(hand).basis.orthonormalized().get_rotation_quaternion()
		var pose := rig.get_bone_pose_rotation(hand)
		var twist := rest.angle_to(pose)
		if twist > .82:rig.set_bone_pose_rotation(hand,rest.slerp(pose,.82/twist))
		var axis := limb_direction(left_lower if left else right_lower,hand)
		var palm := limb_direction(hand,middle)
		var bend := palm.angle_to(axis)
		if bend > .47:aim_joint(hand,palm,axis,1.-.47/bend)

func shape_swing_hands(dt: float, anchor: Vector3, load: float, pose: Vector4, steer: float) -> void:
	# Solve in the moving shoulder frame, including inverted and mirrored takes.
	var arm := right_upper if web_left else left_upper
	var elbow := right_lower if web_left else left_lower
	var wrist := right_hand if web_left else left_hand
	var across := limb_direction(right_upper, left_upper)
	var outward := -across if web_left else across
	var center := (rig.get_bone_global_pose(left_upper).origin + rig.get_bone_global_pose(right_upper).origin) * .5
	var up := (center - rig.get_bone_global_pose(hips).origin).slide(across).normalized()
	var forward := across.cross(up)
	var engagement := smoothstep(.015, .16, _reach_age)
	# The free elbow trails outside the ribs. Preserve the take when it already clears the body.
	var offset := rig.get_bone_global_pose(wrist).origin - center
	var span := rig.get_bone_global_pose(arm).origin.distance_to(center)
	var clearance := offset.dot(outward) / maxf(span, .001)
	var guard := 1. - smoothstep(1.4, 2.4, clearance)
	guard = maxf(guard, smoothstep(.15, 1.8, offset.dot(up) / maxf(span, .001)))
	var sweep := outward * (.94 - .36 * pose.w) - up * (.58 - .24 * pose.z) - forward * (.25 + .55 * pose.w - .20 * pose.x)
	var together := takes.paired_hands()
	var weight := 0. if together else engagement * maxf(guard, .26)
	aim_joint(arm, limb_direction(arm, elbow), sweep, weight)
	aim_joint(elbow, limb_direction(elbow, wrist), outward * .58 - up * (.79 + .16 * steer) - forward * .23, weight)
	# A paired catch must be reachable from both shoulders, even under side load.
	var paired := (together and (current in SWING_BODIES or current in SWING_ENTRIES)) or (
		takes.active.is_empty() and current in ["swing_reach", "swing_catch", "swing_hang", "swing_fold"])
	_support_grip = move_toward(_support_grip, float(paired), dt * 7.)
	if _support_grip > 0.:
		_pair_grip(anchor, load, engagement, arm, elbow, wrist, center, outward, up, forward)
	# Limit wrist extension after both elbow solves, including on mirrored takes.
	for left: bool in [true, false]:
		var hand := left_hand if left else right_hand
		var middle := bone("LeftHandMiddle1" if left else "RightHandMiddle1")
		if middle < 0:continue
		var axis := limb_direction(left_lower if left else right_lower, hand)
		var palm := limb_direction(hand, middle)
		var bend := palm.angle_to(axis)
		if bend > .30:
			aim_joint(hand, palm, axis, engagement * (1. - .30 / bend))

	if _support_grip > 0.:
		close_web_hand(web_left, engagement)
		close_web_hand(not web_left, engagement * _support_grip)

func swing_contact() -> Vector3:
	return hand_position().lerp(web_contact(web_left),_support_grip) if _support_grip>0. else hand_position()

# Build each fist once from this suit's rest pose. Local rotations keep the
# thumb opposed to the fingers even when a held animation stops advancing.
var _fists := {}
var _open_digits := {}

func close_web_hand(left: bool, weight: float) -> void:
	if weight <= .001:return
	if not _fists.has(left):
		var chain := "LeftHand" if left else "RightHand"
		var hand := bone(chain)
		var middle := bone(chain+"Middle1")
		var pinky := bone(chain+"Pinky1")
		var index_id := bone(chain+"Index1")
		if mini(mini(hand,middle),mini(pinky,index_id)) < 0:return
		var fist := {}
		var along := limb_direction(hand,middle)
		var across := limb_direction(pinky,index_id)
		var palm := along.cross(across).normalized() * (-1. if left else 1.)
		for digit in ["Index","Middle","Ring","Pinky","Thumb"]:
			var stem: String = chain + digit
			for j in range(1,4):
				var id := bone(stem + str(j))
				if id < 0:break
				_open_digits[id] = rig.get_bone_pose_rotation(id)
				rig.set_bone_pose_rotation(id,rig.get_bone_rest(id).basis.get_rotation_quaternion())
				var next := bone(stem + str(j+1))
				if next >= 0:
					var aim := along.rotated(along.cross(palm).normalized(),[.96,2.27,2.98][j-1])
					if digit == "Thumb":
						aim = along * (.89-.23*j) + palm * (.77-.20*j) - across * (.23*j)
					aim_joint(id,limb_direction(id,next),aim,1.)
				fist[id] = rig.get_bone_pose_rotation(id)
		_fists[left] = fist
	var target: Dictionary = _fists[left]
	for id in target:
		if not _open_digits.has(id):_open_digits[id] = rig.get_bone_pose_rotation(id)
		var original: Quaternion = _open_digits[id]
		rig.set_bone_pose_rotation(id,original.slerp(target[id],weight))

func web_contact(left: bool) -> Vector3:
	var hand := left_hand if left else right_hand
	var middle := bone("LeftHandMiddle1" if left else "RightHandMiddle1")
	if mini(hand,middle) < 0:return wrist_position(left)
	var wrist := joint_position(hand)
	var knuckle := joint_position(middle)
	var palm := hand_palm("Left" if left else "Right")
	return rig.to_global(wrist.lerp(knuckle,.83) - palm * wrist.distance_to(knuckle)*.19)

func support_contact() -> Vector3:
	if _support_grip <= .68:return Vector3.INF
	return web_contact(web_left).lerp(web_contact(not web_left),smoothstep(.68,1.,_support_grip))

func _pair_grip(anchor: Vector3, load: float, engagement: float, arm: int, elbow: int, wrist: int,
		center: Vector3, outward: Vector3, up: Vector3, forward: Vector3) -> void:
	var line := (rig.to_local(anchor) - center).normalized()
	var reach := rig.get_bone_global_pose(arm).origin.distance_to(rig.get_bone_global_pose(elbow).origin)
	reach += rig.get_bone_global_pose(elbow).origin.distance_to(rig.get_bone_global_pose(wrist).origin)
	var grip := center + reach * (forward * .58 + up * .30 + line * .21)
	# Leave space for the lower fist even on the shorter, hunched rigs.
	var head := rig.get_bone_global_pose(bone("Head")).origin
	var lower := grip - line * reach * .22
	var clear := (forward - up * .55).normalized()
	grip += clear * maxf(0., reach * .39 - (lower - head).dot(clear))
	var blend := smoothstep(0., 1., _support_grip) * engagement
	align_grip(web_left, rig.to_global(grip), load, blend, true, -outward - up)
	align_grip(not web_left, rig.to_global(grip - line * reach * .22), load, blend, true, outward - up)

func shape_web_zip(phase: float, power: float, left: bool, elevation: float) -> void:
	var handed := 1.0 if left else -1.0
	var tension := smoothstep(.14, .37, phase) * (1.0 - smoothstep(.67, .91, phase))
	# Keep the authored tuck and follow-through. The gripping hand is
	# constrained to the real strand separately from this torso response.
	rotate_joint(bone("Spine2"), Vector3.UP, handed * .24 * tension)
	rotate_joint(bone("Spine"), Vector3.RIGHT, (.17 - elevation * .28) * tension)
	if current in ["zip_reach","zip_draw_reach","zip_carry_line","zip_exit_fold"]:
		# End the slow zip before the pendulum portion of WireSwing. Pull
		# the elbow to the ribs, then trail both arms as the chest leads.
		var drive := smoothstep(.25,.54,phase)
		var coast := smoothstep(.48,.84,phase)
		var weight := smoothstep(.0,.24,phase)
		var elbow := Vector3(handed*.24,.04,.97).lerp(Vector3(handed*.38,-.72,-.6),drive)
		var wrist := Vector3(handed*.10,.22,.97).lerp(Vector3(-handed*.12,.24,.97),drive)
		_zip_arm(left,elbow.lerp(Vector3(handed*.67,-.3,-.68),coast),
			wrist.lerp(Vector3(handed*.52,-.27,-.81),coast),weight)
		_zip_arm(not left,Vector3(-handed*(.56-.25*drive),-.61,-.73),
			Vector3(-handed*.25,-.38,-.91),weight*.96)
		var tuck := smoothstep(.21,.5,phase) * (1.-smoothstep(.57,.96,phase))
		web_knee(not left, Vector3(-handed*.24,-.33,.91),Vector3(0.,-.46,-.89),tuck*.89)
		web_knee(left, Vector3(handed*.22,-.8,-.56),Vector3(0.,-.71,-.7),weight*.75)

func _zip_arm(left: bool, upper: Vector3, lower: Vector3, weight: float) -> void:
	var arm := left_upper if left else right_upper
	var elbow := left_lower if left else right_lower
	var wrist := left_hand if left else right_hand
	if mini(arm,mini(elbow,wrist)) < 0: return
	aim_joint(arm,limb_direction(arm,elbow),upper.normalized(),weight)
	aim_joint(elbow,limb_direction(elbow,wrist),lower.normalized(),weight)

func shape_point_reel(progress: float, left: bool, elevation: float) -> void:
	var tension := sin(PI * clampf(progress, 0.0, 1.0))
	var hand := 1.0 if left else -1.0
	rotate_joint(bone("Spine2"), Vector3.UP, hand * .21 * tension)
	rotate_joint(bone("Spine"), Vector3.RIGHT, (.19 - elevation * .32) * tension)
	var prepare := smoothstep(.73, .97, progress)
	web_knee(left, Vector3(hand * .18, -.57, .80), Vector3(0, -.65, -.76), prepare * .46)
	web_knee(not left, Vector3(-hand * .18, -.55, .81), Vector3(0, -.61, -.79), prepare * .38)

func shape_hurdle(phase: float) -> void:
	var fold := sin(PI * phase)
	web_knee(true, Vector3(.27,-.22,.94), Vector3(.12,-.60,-.8), fold*.9)
	web_knee(false, Vector3(-.19,-.48,.86), Vector3(-.06,-.39,-.91), fold*.84)
	rotate_joint(bone("Spine"), Vector3.RIGHT, .30*fold)

func shape_point_plant(phase: float, surface: Vector3, outward: Vector3, heading: Vector3, tight: bool) -> void:
	var squeeze := sin(PI * clampf(phase * 1.29, 0.0, 1.0))
	var dressing := 1.0 if current_venom.is_empty() else .68
	var stretch := smoothstep(.58, 1.0, phase)
	var local_scale := global_basis.y.length()
	var bias := .22 if tight else .13
	var low_coil := current in ["point_coil_load", "point_coil_press"]
	var lower := lerpf(.25 + bias + (.19 if low_coil else .11) * squeeze, .08 + bias * .65, stretch)
	var lowered := rig.get_bone_pose_position(hips)
	lowered.y -= lower * dressing / maxf(.001, rig.global_basis.y.length())
	rig.set_bone_pose_position(hips, lowered)
	rotate_joint(bone("Spine"), Vector3.RIGHT, lerpf(.55 + squeeze * .12, -.19, stretch) * dressing)
	rotate_joint(bone("Neck"), Vector3.RIGHT, lerpf(-.33, .11, stretch))
	var tangent := Vector3.UP.cross(outward) if tight else Vector3.UP.cross(heading)
	if tangent.dot(global_basis.x) < 0.0:
		tangent = -tangent
	for left in [true, false]:
		var handed := 1.0 if left else -1.0
		var upper := left_upper if left else right_upper
		var elbow := left_lower if left else right_lower
		var hand := left_hand if left else right_hand
		var balance: bool = current in ["point_coil_wall", "point_coil_vault"] and left != web_left
		var reach := .96 if balance else .55
		aim_joint(upper, limb_direction(upper, elbow),
			Vector3(handed * reach, -.81 + .65 * stretch, -.30 - .64 * stretch), .92 * dressing)
		aim_joint(elbow, limb_direction(elbow, hand), Vector3(handed * .31, -.88, .28 - stretch * .57), .84 * dressing)
		var sole := surface + tangent * ((.158 if tight else .21) * handed * local_scale)
		sole -= outward * (.027 if tight else .085)
		lock_web_foot(left, sole, heading, 1.0)

func shape_point_spring(phase: float, left: bool) -> void:
	var push := 1.0 - smoothstep(.08, .56, phase)
	var handed := 1.0 if left else -1.0
	rotate_joint(bone("Spine"), Vector3.RIGHT, .19 * push)
	web_knee(not left, Vector3(-handed * .23, -.56, .80), Vector3(0, -.61, -.79), push * .32)

func web_knee(left: bool, lifted: Vector3, folded: Vector3, weight: float) -> void:
	var side := "Left" if left else "Right"
	var thigh := bone(side + "UpLeg")
	var shin := bone(side + "Leg")
	var ankle := bone(side + "Foot")
	if mini(thigh, mini(shin, ankle)) < 0:
		return
	aim_joint(thigh, limb_direction(thigh, shin), lifted, weight)
	aim_joint(shin, limb_direction(shin, ankle), folded, weight * .85)

func lock_web_foot(left: bool, contact: Vector3, outward: Vector3, weight: float, knee_pole := Vector3.ZERO) -> void:
	var side := "Left" if left else "Right"
	var thigh := bone(side + "UpLeg")
	var shin := bone(side + "Leg")
	var ankle := bone(side + "Foot")
	var toe := bone(side + "ToeBase")
	if mini(mini(thigh, shin), mini(ankle, toe)) < 0:
		return
	var hip := rig.get_bone_global_pose(thigh).origin
	var knee := rig.get_bone_global_pose(shin).origin
	var sole := rig.get_bone_global_pose(ankle).origin
	var toe_at := rig.get_bone_global_pose(toe).origin
	var shin_length := knee.distance_to(sole)
	var thigh_length := hip.distance_to(knee)
	var forward := (rig.to_local(contact + outward) - rig.to_local(contact)).normalized()
	var up := (rig.to_local(contact + Vector3.UP) - rig.to_local(contact)).normalized()
	# Lock the ball of the foot to the narrow surface and let the heel rise.
	var toe_direction := (forward - up * .38).normalized()
	var ball := rig.to_local(contact + Vector3.UP * .043)
	var ankle_goal := ball - toe_direction * sole.distance_to(toe_at)
	var axis := (ankle_goal - hip).normalized()
	var distance := clampf(ankle_goal.distance_to(hip), absf(thigh_length - shin_length) + .002, thigh_length + shin_length - .003)
	var along := (thigh_length * thigh_length - shin_length * shin_length + distance * distance) / (2.0 * distance)
	var spread := Vector3(.29 if left else -.29, .0, .0)
	var pole := forward + spread if knee_pole.is_zero_approx() else knee_pole
	var knee_dir := pole.slide(axis).normalized()
	var knee_goal := hip + axis * along + knee_dir * sqrt(maxf(0.0, thigh_length * thigh_length - along * along))
	aim_joint(thigh, knee - hip, knee_goal - hip, weight)
	aim_joint(shin, limb_direction(shin, ankle), (hip + axis * distance) - rig.get_bone_global_pose(shin).origin, weight)
	aim_joint(ankle, limb_direction(ankle, toe), toe_direction, weight)

func shape_swing_duck(weight: float) -> void:
	var slide := current == "duck_slide"
	for side: String in ["Left", "Right"]:
		var thigh := bone(side + "UpLeg")
		var shin := bone(side + "Leg")
		var ankle := bone(side + "Foot")
		if mini(thigh, mini(shin, ankle)) < 0:
			continue
		var lead := side == "Right" or not slide
		var fold := weight * (1.0 if lead else .68)
		aim_joint(thigh, limb_direction(thigh, shin),
			Vector3(.13 if side == "Left" else -.13, -.58, .81), fold * .78)
		aim_joint(shin, limb_direction(shin, ankle), Vector3(0, -.55, -.83), fold * .65)

func shape_swing(pose: Vector4, web_shape: Vector2, expression: Vector3) -> void:
	var side := 1.0 if web_left else -1.0
	var free_arm := right_upper if web_left else left_upper
	var free_elbow := right_lower if web_left else left_lower
	var opening := maxf(0.0, pose.x)
	var pull := web_shape.x
	var pace := pose.w
	var reach := Vector3(-side * lerpf(.81, .34, pace), -.32 + .30 * pose.z, -.41 - .43 * pace + .51 * opening)
	var accent := .35 + .65 * maxf(absf(pose.x), pose.w)
	reach.x += web_shape.y * .19 - side * expression.x * .19 * accent
	reach.y += expression.y * .17 * accent
	var wide_reach := .0
	if current in ["swing_reach", "swing_catch"] or current in DIVE_CATCHES:
		wide_reach = .36
	elif current in ["swing_tuck", "swing_hang", "kick_tuck"]:
		wide_reach = .15
	if not takes.paired_hands():
		aim_joint(free_arm, limb_direction(free_arm, free_elbow), reach, (.22 + pull * .31 + wide_reach) * pose.y)
	var leg := bone("RightUpLeg" if web_left else "LeftUpLeg")
	var trailing_leg := bone("LeftUpLeg" if web_left else "RightUpLeg")
	var leg_weight := .47 if current in ["swing_high_leg", "swing_high_leg_mirror"] else 1.0
	rotate_joint(bone("Spine2"), Vector3.RIGHT,
		(pace * (.19 + .18 * pose.z) - .10 * opening + .14 * expression.y * accent) * pose.y)
	rotate_joint(leg, Vector3.RIGHT,
		-(.19 * opening + lerpf(.25, .48, pace) * pose.z + .15 * expression.z * accent) * pose.y * leg_weight)
	var trailing_knee := bone("LeftLeg" if web_left else "RightLeg")
	aim_joint(trailing_leg, limb_direction(trailing_leg, trailing_knee),
		Vector3(side * (.14 + .11 * expression.x), -.84 + pose.z * .30, -.42 - pace * .40),
		(.23 + pace * .39) * pose.y * leg_weight)

func shape_glide(pose: Vector2, steer: float) -> void:
	var weight := smoothstep(.015, .16, motion_age)
	aim_joint(hips, limb_direction(hips, bone("Head")), Vector3(0.0, .55, .84), weight * .85)
	for left: bool in [true, false]:
		var arm := left_upper if left else right_upper
		var elbow := left_lower if left else right_lower
		var side := 1.0 if left else -1.0
		var trailing := side * pose.y > 0.0
		var sweep := Vector3(side * (.55 if trailing else .86), -.27 + steer * side * .20, -.73 if trailing else -.41)
		aim_joint(arm, limb_direction(arm, elbow), sweep, weight * .83)
		var thigh := Vector3(side * .14, -.88, -.54) if trailing else Vector3(side * .31, -.66 - pose.x * .15, .60 - pose.x * .31)
		var shin := Vector3(side * .10, -.91, -.33) if trailing else Vector3(side * .14, -.40, -.94)
		aim_leg(left, thigh, shin, weight * .94)

const DiveTracks = preload("res://dive_tracks.gd")
enum DiveTake { BULLET, FREEFALL, TORPEDO }
var dive_take := DiveTake.BULLET
var dive_sign := 1.

var _previous_dive := -1
var _unused_dives := 0
var _dive_digits: Array[int] = []
var _dive_relaxed: Array[Quaternion] = []

func begin_dive(velocity: Vector3, facing: Vector3) -> void:
	# Sample once per descent. The same trajectory can yield any of the three.
	var pace := smoothstep(3.,28.,velocity.slide(Vector3.UP).length())
	var drop := smoothstep(7.,42.,-velocity.y)
	var lateral := velocity.dot(facing.cross(Vector3.UP))
	var turn := smoothstep(1.,13.,absf(lateral))
	var bullet := (.36+.82*drop)*(.32 if _previous_dive == DiveTake.BULLET else 1.)
	var flip := (.31+.72*pace+.26*(1.-drop))*(.32 if _previous_dive == DiveTake.FREEFALL else 1.)
	var spin := (.23+.82*turn+.26*pace)*(.32 if _previous_dive == DiveTake.TORPEDO else 1.)
	# Draw without replacement, retaining trajectory weights.
	if _unused_dives==0:_unused_dives=7
	if not (_unused_dives & 1):bullet=0.
	if not (_unused_dives & 2):flip=0.
	if not (_unused_dives & 4):spin=0.
	var pick := randf()*(bullet+flip+spin)
	dive_take = DiveTake.BULLET if pick < bullet else (DiveTake.FREEFALL if pick < bullet+flip else DiveTake.TORPEDO)
	dive_sign = signf(lateral) if absf(lateral) > 1. else (1. if randf() < .5 else -1.)
	_unused_dives &= ~(1 << dive_take)
	_previous_dive = dive_take
	_dive_ribs = 0.
	_dive_hips = 0.
	_dive_feet = 0.

func _cache_dive_fingers() -> void:
	_dive_digits.clear()
	_dive_relaxed.clear()
	for prefix in ["LeftHand","RightHand"]:
		for digit in ["Thumb","Index","Middle","Ring","Pinky"]:
			for segment in range(1,4):
				var id := bone(prefix+digit+str(segment))
				if id < 0: continue
				var curl := .04 if digit == "Thumb" else (.19 if segment == 2 else .10)
				_dive_digits.append(id)
				_dive_relaxed.append(rig.get_bone_rest(id).basis.orthonormalized().get_rotation_quaternion()*Quaternion(Vector3.RIGHT,curl))

func _dive_hand(left: bool, direction: Vector3, thumb: Vector3, weight: float) -> void:
	var hand := left_hand if left else right_hand
	var middle := bone("LeftHandMiddle1" if left else "RightHandMiddle1")
	var pinky := bone("LeftHandPinky1" if left else "RightHandPinky1")
	var index_base := bone("LeftHandIndex1" if left else "RightHandIndex1")
	if middle < 0: return
	aim_joint(hand,limb_direction(hand,middle),direction,weight)
	if pinky < 0 or index_base < 0: return
	# A wrist needs a second axis. Align the index side toward the chest
	# side of the body so both palms stay inward even through a full roll.
	var axis := limb_direction(hand,middle)
	var edge := limb_direction(pinky,index_base).slide(axis).normalized()
	var desired := thumb.slide(axis).normalized()
	rotate_joint(hand,axis,edge.signed_angle_to(desired,axis)*weight)
	var thumb_base := bone("LeftHandThumb1" if left else "RightHandThumb1")
	var thumb_tip := bone("LeftHandThumb3" if left else "RightHandThumb3")
	if thumb_base >= 0 and thumb_tip >= 0:
		aim_joint(thumb_base,limb_direction(thumb_base,thumb_tip),axis+desired*.32,weight*.8)

func _dive_axis(side: float, spread: float, bend: float) -> Vector3:
	return Vector3(side*sin(spread), -cos(spread)*cos(bend), cos(spread)*sin(bend))

var _dive_ribs := 0.
var _dive_hips := 0.
var _dive_feet := 0.

func shape_tracked_fall(tuck: float, age: float, steer: float, dt: float) -> void:
	var weight := smoothstep(.02,.96,tuck)*smoothstep(.0,.16,motion_age)
	if weight < .001: return
	var samples: Array = DiveTracks.TAKES[dive_take]
	var last := samples.size()-1
	var frame := age*30.
	var extra := 0.
	if frame > last:
		if dive_take == DiveTake.TORPEDO:
			extra = TAU * ceilf((frame-last)/15.)
			frame = last-15.+fposmod(frame-last,15.)
		else:
			frame = last-pingpong(frame-last,25.)
	var i := mini(int(frame),last-1)
	var a: Array = samples[i]
	var b: Array = samples[i+1]
	var f := frame-i
	var pitch := lerpf(a[0],b[0],f)
	var settled := smoothstep(.08,.54,age)
	if dive_take == DiveTake.FREEFALL:
		settled *= 1.-smoothstep(.76,.96,age)+smoothstep(1.54,1.93,age)
	var plunge := smoothstep(12.,59.,-motion_velocity.y)
	# The airborne turn travels down the body. Use seconds so the delay
	# stays consistent across render rates and release each joint in order.
	_dive_ribs = lerpf(_dive_ribs,steer,1.-exp(-14.*dt))
	_dive_hips = lerpf(_dive_hips,_dive_ribs,1.-exp(-8.*dt))
	_dive_feet = lerpf(_dive_feet,_dive_hips,1.-exp(-6.*dt))
	var bullet := dive_take == DiveTake.BULLET
	var spin := dive_take == DiveTake.TORPEDO
	var roll := (lerpf(a[1],b[1],f)+extra)*dive_sign
	var beat := age*4.5 + .48*sin(age*2.6)
	var loading := smoothstep(.08,.32,age)*(1.-smoothstep(.32,.87,age))
	var curl := smoothstep(.92,1.21,age)*(1.-smoothstep(1.27,1.59,age)) if dive_take == DiveTake.FREEFALL else 0.
	var reach_out := smoothstep(1.39,1.59,age)*(1.-smoothstep(1.59,2.17,age)) if dive_take == DiveTake.FREEFALL else 0.
	var drive := (.49 if spin else 1.)*settled
	var angle := 2.12+.23*plunge+(.085 if bullet else 0.)
	pitch += (angle-wrapf(pitch,0.,TAU))*.64*settled
	pitch += .07*drive*sin(beat-.82)+.09*loading
	var sway := sin(beat)*.095*drive
	var bank := lerpf(a[2],b[2],f)+_dive_hips*.19+sway
	if spin:
		bank = lerpf(bank,.18*dive_sign+_dive_hips*.16+.055*sin(roll),settled*.85)
	var axis := Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,bank)
	var windup := (dive_sign*.36*smoothstep(.28,.63,age)+.075*sin(roll)) if spin else .14*sin(beat+.6)
	var twist := settled*(windup+.29*(_dive_ribs-_dive_feet))
	var target := axis*Basis(Vector3.UP,roll-twist*.48)
	var shoulders := axis*Basis(Vector3.UP,roll+twist*.52)
	var neck := bone("Neck")
	var head := bone("Head")
	var spine := bone("Spine")
	var up := limb_direction(hips,spine)
	var across := limb_direction(right_upper,left_upper).slide(up).normalized()
	var rest := Basis(across,up,across.cross(up))
	var turn := (target*rest.transposed()).orthonormalized().get_rotation_quaternion()
	if turn.w < 0.: turn = -turn
	if turn.w < .999999:
		rotate_joint(hips,turn.get_axis(),turn.get_angle()*weight)
	# Remove the fall clip's forward hunch before fitting the captured head.
	var mid_spine := bone("Spine1")
	var chest := bone("Spine2")
	# Flex in the tuck, extend through the catch of air, and unwind the
	# upper back separately from the pelvis during the corkscrew.
	var arch := .09+.13*loading+.14*reach_out-.51*curl+.06*drive*sin(beat+.55)
	var lean := .17*(_dive_ribs-_dive_hips)+sway*.67
	aim_joint(spine,limb_direction(spine,mid_spine),target*Vector3(lean,1,arch*.6),weight)
	aim_joint(mid_spine,limb_direction(mid_spine,chest),target*Vector3(lean,1,-arch*.45),weight)
	aim_joint(chest,limb_direction(chest,neck),shoulders*Vector3(lean,1,-arch*1.38),weight)
	rotate_joint(mid_spine,target.y,twist*.43*weight)
	rotate_joint(chest,shoulders.y,twist*.57*weight)
	aim_joint(neck,limb_direction(neck,head),shoulders*Vector3(lerpf(a[3],b[3],f)+lean,1,-.16+curl*.55),weight)
	rotate_joint(head,shoulders.x,(-.13+.32*curl-.06*drive*sin(beat+.9))*weight)
	for j in _dive_digits.size():
		var id := _dive_digits[j]
		rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id).slerp(_dive_relaxed[j],weight))
	for left in [true,false]:
		var side := 1. if left else -1.
		var arm := left_upper if left else right_upper
		var elbow := left_lower if left else right_lower
		var hand := left_hand if left else right_hand
		var n := 4 if left else 11
		var hip_flex := lerpf(a[n+5],b[n+5],f)
		var spread := lerpf(a[n],b[n],f)
		var reach := lerpf(a[n+1],b[n+1],f)
		var sweep := -.18
		var fold := smoothstep(.63,1.42,hip_flex)
		var shift := side*(.10*drive*sin(beat-.44)+.15*(_dive_hips-_dive_feet))
		hip_flex = lerpf(hip_flex,.08,settled*(.68 if spin else .32))+shift
		if dive_take == DiveTake.BULLET:
			var narrow := smoothstep(.08,.52,age)
			spread = lerpf(spread,.18,narrow*.45)
			reach = lerpf(reach,.035,narrow*.52)
			sweep -= .08*narrow
		elif dive_take == DiveTake.TORPEDO:
			spread = lerpf(spread,.13,smoothstep(.2,.65,age))
			reach = lerpf(reach,.02,smoothstep(.2,.65,age))
		else:
			spread += .10*(1.-fold)
			reach -= .09*(1.-fold)
		var flare := .12*loading+.09*reach_out+drive*.075*sin(beat+.28)
		var trim := side*(.16*_dive_ribs+.09*drive*cos(beat))
		spread += flare+trim
		reach += .65*flare+trim*.55
		sweep -= .13*loading+.12*drive+.08*side*drive*sin(beat)
		var upper := _dive_axis(side,spread,sweep)
		var lower := _dive_axis(side,reach,sweep+.26+.5*fold+.085*drive*sin(beat-.45))
		aim_joint(arm,limb_direction(arm,elbow),shoulders*upper,weight)
		aim_joint(elbow,limb_direction(elbow,hand),shoulders*lower,weight)
		var fingers := _dive_axis(side,reach-.06,sweep+.29+.48*fold+.105*drive*sin(beat-.82))
		_dive_hand(left,shoulders*fingers,shoulders*Vector3(-side*.08,0,1),weight)
		# Asymmetric heel recovery, with the boots trailing the knee.
		var kick := .5+.5*side*sin(beat-1.26)
		var flex := lerpf(a[n+4],b[n+4],f)
		if bullet:
			flex += settled*(.17+.28*kick+.13*side)
		elif spin:
			flex += settled*(.10+.14*kick+.07*side*sin(roll-.48))
		else:
			flex += settled*(.12+.43*kick)+.21*reach_out
		var trail := side*(_dive_feet-_dive_hips)*.23
		var thigh := _dive_axis(side,lerpf(a[n+2],b[n+2],f)+trail+.05*drive,hip_flex)
		var bend := hip_flex-minf(flex,1.8)
		var shin := _dive_axis(side,lerpf(a[n+3],b[n+3],f)+trail-.07*drive,bend)
		aim_leg(left,target*thigh,target*shin,weight)
		var foot := bone("LeftFoot" if left else "RightFoot")
		var toe := bone("LeftToeBase" if left else "RightToeBase")
		if foot >= 0 and toe >= 0:
			var boot := _dive_axis(side,lerpf(a[n+6],b[n+6],f),bend+.42+.13*drive*side*sin(beat-1.65))
			aim_joint(foot,limb_direction(foot,toe),target*boot,weight*.92)

func shape_dive(pose: Vector2, steer: float) -> void:
	var falling_source := current == "fall"
	var depth := pose.x
	var weight := smoothstep(.005, .15, motion_age)
	if falling_source:
		weight *= smoothstep(.12, .78, depth)
	var nose := lerpf(.74, 1.51, depth)
	var axis := Vector3(0.0, -sin(nose), cos(nose))
	var perpendicular := Vector3(0.0, -cos(nose), -sin(nose))
	aim_joint(hips, limb_direction(hips, bone("Head")), axis, weight)
	for left: bool in [true, false]:
		var arm := left_upper if left else right_upper
		var elbow := left_lower if left else right_lower
		var wrist := left_hand if left else right_hand
		var side := 1.0 if left else -1.0
		var lead := side * pose.y > 0.0
		var spread := lerpf(.76 if lead else .52, .29 + .08 * absf(steer), depth)
		var sweep := -axis * .76 + Vector3(side * spread, 0.0, 0.0) + perpendicular * (.15 + steer * side * .18)
		aim_joint(arm, limb_direction(arm, elbow), sweep, weight * .96)
		aim_joint(elbow, limb_direction(elbow, wrist), sweep + perpendicular * .14, weight * .86)
		var bend := (1.0 - depth) * (.62 if lead else .23)
		var thigh := -axis + perpendicular * bend + Vector3(side * lerpf(.18, .065, depth), 0, 0)
		var shin := -axis - perpendicular * bend * .86 + Vector3(side * .04, 0, 0)
		aim_leg(left, thigh, shin, weight)

func aim_leg(left: bool, thigh: Vector3, shin: Vector3, weight: float) -> void:
	var prefix := "Left" if left else "Right"
	var upper := bone(prefix + "UpLeg")
	var knee := bone(prefix + "Leg")
	var ankle := bone(prefix + "Foot")
	aim_joint(upper, limb_direction(upper, knee), thigh, weight)
	aim_joint(knee, limb_direction(knee, ankle), shin, weight)

func record_pose_motion(dt: float) -> void:
	if dt <= 0.0:
		return
	var count := rig.get_bone_count()
	var have_prior := _rendered_pose.size() == count
	_rendered_pose.resize(count)
	_angular_velocity.resize(count)
	for i in count:
		var rotation := rig.get_bone_pose_rotation(i)
		var delta := (rotation * _rendered_pose[i].inverse()).normalized() if have_prior else Quaternion.IDENTITY
		if delta.w < 0.0:
			delta = -delta
		var angle := delta.get_angle()
		_angular_velocity[i] = delta.get_axis() * minf(angle / dt, 9.0) if angle > .001 else Vector3.ZERO
		_rendered_pose[i] = rotation

func begin_release(load := .5, elevation := 0.0, carve := 0.0) -> void:
	_outgoing_left = web_left
	var wrist := left_hand if web_left else right_hand
	var arm := left_upper if web_left else right_upper
	var elbow := left_lower if web_left else right_lower
	_released_upper = limb_direction(arm, elbow)
	_released_forearm = limb_direction(elbow, wrist)
	_release_shape = Vector3(load, elevation, carve)
	_release_age = 0.0

func begin_reach() -> void:
	_reach_age = 0.0

func sweep_released_arm(web_on: bool) -> void:
	var sweep := smoothstep(.015, .13, _release_age)
	var follow := smoothstep(.10, .28, _release_age)
	var influence := smoothstep(.018, .085, _release_age) * (1.0 - smoothstep(.24, .39, _release_age))
	if web_on and web_left == _outgoing_left:
		influence *= 1.0 - smoothstep(0.0, .072, _reach_age)
	elif current in RELEASE_FLIPS or current in LANDINGS:
		influence *= 1.0 - smoothstep(.0, .085, motion_age)
	if influence < .005:
		return
	var arm := left_upper if _outgoing_left else right_upper
	var elbow := left_lower if _outgoing_left else right_lower
	var wrist := left_hand if _outgoing_left else right_hand
	var side := 1.0 if _outgoing_left else -1.0
	var carve := side * _release_shape.z
	var open := Vector3(side * (.83 + carve * .15), .15 + _release_shape.y * .40, -.34 - _release_shape.x * .22).normalized()
	var back := Vector3(side * (.43 + carve * .17), -.28 + _release_shape.y * .30, -.88).normalized()
	var upper := _released_upper.slerp(open, sweep).slerp(back, follow)
	var forearm := _released_forearm.slerp(open, sweep).slerp(Vector3(side * .55, .02, -.84).normalized(), follow)
	aim_joint(arm, limb_direction(arm, elbow), upper, influence * .88)
	aim_joint(elbow, limb_direction(elbow, wrist), forearm, influence * .83)

func carry_turn(dt: float, steer: float) -> void:
	var reach := smoothstep(.008, .074, _reach_age) * (1.0 - smoothstep(.105, .27, _reach_age))
	var opening := smoothstep(.022, .10, _release_age) * (1.0 - smoothstep(.20, .36, _release_age))
	var reaching_side := 1.0 if web_left else -1.0
	var outgoing_side := 1.0 if _outgoing_left else -1.0
	var arm_lead := reaching_side * reach * .24 - outgoing_side * opening * .16
	var chest_target := steer * .43 + arm_lead * (1.0 - .72 * absf(steer))
	_shoulder_turn = lerpf(_shoulder_turn, chest_target, 1.0 - exp(-17.0 * dt))
	_hip_turn = lerpf(_hip_turn, _shoulder_turn * .68, 1.0 - exp(-6.2 * dt))
	twist_bone(hips, _hip_turn)
	twist_bone(bone("Spine1"), _shoulder_turn - _hip_turn)

func twist_bone(joint: int, angle: float) -> void:
	if joint < 0 or absf(angle) < .001:
		return
	rotate_joint(joint, Vector3.UP, angle)

func limb_direction(start: int, finish: int) -> Vector3:
	return (rig.get_bone_global_pose(finish).origin - rig.get_bone_global_pose(start).origin).normalized()

func reset_web_pose() -> void:
	_support_grip = 0.
	_left_grip = 0.0
	_right_grip = 0.0
	_release_age = 1.0
	_reach_age = 1.0
	_shoulder_turn = 0.0
	_hip_turn = 0.0
	_pose_from.clear()
	_rendered_pose.clear()
	_angular_velocity.clear()
	_outgoing_velocity.clear()
	_blending_from_wall = false

func blend_web_pose(dt: float) -> void:
	if _pose_from.is_empty():
		return
	_blend_age += dt
	var duration := .28 if _recovering_sweep else .20
	if current.begins_with("thread_"):
		# Let the incoming swing unwind during the two-handed reach.
		duration = .155 if current == "thread_cast" else .083
	if current in SWING_ENTRIES or current in SWING_RELEASES:
		duration = .16 if current in SWING_RELEASES else .12
	elif _joined_swing and current in SWING_BODIES:
		duration = .065
	elif current in POINT_COILS:
		duration = .069
	elif current in ZIP_MOTIONS or current in POINT_MOTIONS:
		duration = .105
	elif _blending_from_trick and current in RELEASE_FLIPS:
		duration = .115
	elif current in SWING_KICKS or current in RELEASE_FLIPS or current in LANDINGS or current in BRACES:
		duration = .085
	if _blending_from_wall:
		duration = .067
	var body := smoothstep(0.0, duration, _blend_age)
	var carry_time := minf(_blend_age, .085)
	if _blending_from_trick:
		# Ease out the rotation of the outgoing flip as the next pose takes over.
		var elapsed := minf(_blend_age, duration)
		carry_time = elapsed * (1.0 - .5 * elapsed / duration)
	if _blending_from_wall:
		carry_time = 0.0
	var reach := smoothstep(0.0, .116, _blend_age) if current in SWING_BODIES and not _blending_from_wall else body
	var arm := left_upper if web_left else right_upper
	var elbow := left_lower if web_left else right_lower
	var wrist := left_hand if web_left else right_hand
	for i in _pose_from.size():
		var weight := reach if i == arm or i == elbow or i == wrist else body
		var outgoing := _pose_from[i]
		if i < _outgoing_velocity.size():
			var motion := _outgoing_velocity[i]
			if motion.length_squared() > .001:
				var carry := carry_time * motion.length()
				outgoing = (Quaternion(motion.normalized(), carry) * outgoing).normalized()
		rig.set_bone_pose_rotation(i, outgoing.slerp(rig.get_bone_pose_rotation(i), weight))
	rig.set_bone_pose_position(hips, _hips_from.lerp(rig.get_bone_pose_position(hips), body))
	if body >= 1.0:
		_pose_from.clear()
		_blending_from_wall = false

func align_grip(left: bool, anchor: Vector3, load: float, influence: float, exact := false, elbow_pole := Vector3.ZERO) -> void:
	var hand_id := left_hand if left else right_hand
	var upper_arm := left_upper if left else right_upper
	var lower_arm := left_lower if left else right_lower
	if mini(hand_id, mini(upper_arm, lower_arm)) < 0:
		return
	var shoulder := rig.get_bone_global_pose(upper_arm).origin
	var elbow := rig.get_bone_global_pose(lower_arm).origin
	var hand := rig.get_bone_global_pose(hand_id).origin
	var aim := (rig.to_local(anchor) - shoulder).normalized()
	var length_upper := shoulder.distance_to(elbow)
	var length_lower := elbow.distance_to(hand)
	if minf(length_upper, length_lower) < 0.05:
		return
	var reach := (length_upper + length_lower) * lerpf(.80, .947, load)
	if exact:
		reach = clampf(shoulder.distance_to(rig.to_local(anchor)), absf(length_upper - length_lower) + .012,
			(length_upper + length_lower) * .975)
	var target := shoulder + aim * reach
	var distance_on_axis := (length_upper * length_upper - length_lower * length_lower + reach * reach) / (2.0 * reach)
	var side := 1.0 if left else -1.0
	var outward := Vector3(side, -.45, -.38).slide(aim).normalized()
	var elbow_off := (elbow - shoulder).slide(aim).normalized().lerp(outward, .65).normalized()
	if not elbow_pole.is_zero_approx():
		elbow_off = elbow_pole.slide(aim).normalized()
	var elbow_placement := shoulder + aim * distance_on_axis
	elbow_placement += elbow_off * sqrt(maxf(0.0, length_upper * length_upper - distance_on_axis * distance_on_axis))
	var weight := influence * .95
	aim_joint(upper_arm, elbow - shoulder, elbow_placement - shoulder, weight)
	var adjusted_elbow := rig.get_bone_global_pose(lower_arm).origin
	var adjusted_hand := rig.get_bone_global_pose(hand_id).origin
	aim_joint(lower_arm, adjusted_hand - adjusted_elbow, target - adjusted_elbow, weight)
	if index >= 3 and Suits.motion(CHARACTERS[index]) != "peter":
		var middle := bone("LeftHandMiddle1" if left else "RightHandMiddle1")
		if middle >= 0:
			var wrist := rig.get_bone_global_pose(hand_id).origin
			var forearm := (wrist - adjusted_elbow).normalized()
			var line := (rig.to_local(anchor) - wrist).normalized()
			aim_joint(hand_id, limb_direction(hand_id, middle), forearm.lerp(line, .35), weight * .9)

func aim_joint(joint: int, old: Vector3, desired: Vector3, weight: float) -> void:
	if (weight <= .001 or not old.is_finite() or not desired.is_finite()
			or minf(old.length_squared(), desired.length_squared()) < .00001):
		return
	var from := old.normalized()
	var to := desired.normalized()
	var axis := from.cross(to)
	var dot := from.dot(to)
	if axis.length_squared() < .000001:
		if dot > 0.0:
			return
		axis = from.cross(Vector3.UP if absf(from.y) < .85 else Vector3.RIGHT)
	rotate_joint(joint, axis.normalized(), acos(clampf(dot, -1.0, 1.0)) * weight)

func rotate_joint(joint: int, axis: Vector3, angle: float) -> void:
	# Apply only a rotation so repeated IK updates preserve the retargeted bone scales.
	var parent := rig.get_bone_parent(joint)
	var parent_frame := rig.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	var local_axis := (parent_frame.transposed() * axis).normalized()
	if not local_axis.is_zero_approx():
		var offset := Quaternion(local_axis, angle)
		var rotation := rig.get_bone_pose_rotation(joint)
		rig.set_bone_pose_rotation(joint, (offset * rotation).normalized())

func hand_position() -> Vector3:
	return wrist_position(web_left)

func wrist_position(left: bool) -> Vector3:
	var hand := left_hand if left else right_hand
	if hand < 0:
		return global_position + Vector3.UP * 1.55
	return rig.to_global(rig.get_bone_global_pose(hand).origin)

func joint_position(joint: int) -> Vector3:
	return rig.get_bone_global_pose(joint).origin


func hand_palm(side: String) -> Vector3:
	var ray := limb_direction(bone(side + "Hand"), bone(side + "HandMiddle1"))
	var across := limb_direction(bone(side + "HandPinky1"), bone(side + "HandIndex1"))
	return ray.cross(across).normalized() * (1.0 if side == "Left" else -1.0)


func distribute_forearm_roll(side: String, palm: Vector3, weight: float) -> void:
	var lower := bone(side + "ForeArm")
	var wrist := bone(side + "Hand")
	var axis := limb_direction(lower, wrist)
	var before := hand_palm(side).slide(axis).normalized()
	var after := palm.slide(axis).normalized()
	if not before.is_zero_approx() and not after.is_zero_approx():
		var correction := clampf(before.signed_angle_to(after, axis), -1.27, 1.27)
		rotate_joint(lower, axis, correction * .65 * weight)


func preview_wrist(side: String, fingers: Vector3, palm: Vector3, weight: float,
		max_bend: float, flex: float, spread: float) -> void:
	if weight <= .001 or mini(bone(side+"HandMiddle1"),mini(bone(side+"HandPinky1"),bone(side+"HandIndex1")))<0:
		return
	var wrist := bone(side + "Hand")
	var middle := bone(side + "HandMiddle1")
	var forearm := limb_direction(bone(side + "ForeArm"), wrist)
	var wanted := fingers.normalized()
	var bend := forearm.angle_to(wanted)
	if bend > max_bend:
		wanted = forearm.slerp(wanted, max_bend / bend).normalized()
	distribute_forearm_roll(side, palm, weight)
	var start := rig.get_bone_global_pose(wrist).basis.orthonormalized()
	set_joint_basis(wrist, start.slerp(hand_frame(side, wanted, palm), weight))
	var ray := limb_direction(wrist, middle)
	shape_digits(side, ray, hand_palm(side), spread, Vector4(flex, flex + .05, flex + .10, flex + .16),
		flex + .16, weight)


func set_joint_basis(joint: int, basis: Basis) -> void:
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(joint)).basis.orthonormalized()
	rig.set_bone_pose_rotation(joint, (parent.transposed() * basis).get_rotation_quaternion())


func hand_frame(side: String, fingers: Vector3, palm: Vector3) -> Basis:
	var wrist := bone(side + "Hand")
	var original := rig.get_bone_pose_rotation(wrist)
	var middle := bone(side + "HandMiddle1")
	var index := bone(side + "HandIndex1")
	var pinky := bone(side + "HandPinky1")
	aim_joint(wrist, limb_direction(wrist, middle), fingers, 1.0)
	var across := limb_direction(pinky, index)
	var normal := fingers.cross(across).normalized() * (1.0 if side == "Left" else -1.0)
	var desired := palm.slide(fingers).normalized()
	rotate_joint(wrist, fingers, normal.signed_angle_to(desired, fingers))
	var aligned := rig.get_bone_global_pose(wrist).basis.orthonormalized()
	rig.set_bone_pose_rotation(wrist, original)
	return aligned


func shape_digits(side: String, fingers: Vector3, palm: Vector3, spread: float, curls: Vector4,
		thumb_curl: float, weight := 1.0) -> void:
	var normal := palm.slide(fingers).normalized()
	var across := normal.cross(fingers) * (1.0 if side == "Left" else -1.0)
	var digits := ["Index", "Middle", "Ring", "Pinky", "Thumb"]
	var fan := [.19, .015, -.13, -.32]
	for digit in digits.size():
		var stem: String = side + "Hand" + digits[digit]
		var thumb := digit == 4
		var ray := fingers + across * float(fan[mini(digit, 3)]) * spread
		if thumb:
			ray = fingers * .54 + across * lerpf(.34, .76, spread)
			var folded := smoothstep(.66, 1.07, thumb_curl)
			ray = ray.lerp(fingers * .58 + across * .22 + normal * .28, folded)
		var flex := thumb_curl if thumb else curls[digit]
		for segment in range(1, 4):
			var joint := bone(stem + str(segment))
			var child := bone(stem + str(segment + 1))
			if mini(joint, child) < 0:
				break
			var amount: float = [.50, 1.22, 1.93][segment - 1]
			var curl_axis := ray.cross(normal).normalized()
			var direction := ray.normalized().rotated(curl_axis, minf(2.53, flex * amount))
			aim_joint(joint, limb_direction(joint, child), direction, weight)


# Work in chest space once per prepared clip. Never limit world rotation during flips.
func _fit_neck(clip:Animation):
	var n:=bone("Neck")
	var h:=bone("Head")
	if n<0 or h<0 or rig.get_bone_parent(h)!=n:return
	var path:=str(model.get_path_to(rig))+":"
	var nt:=clip.find_track(NodePath(path+str(rig.get_bone_name(n))),Animation.TYPE_ROTATION_3D)
	var ht:=clip.find_track(NodePath(path+str(rig.get_bone_name(h))),Animation.TYPE_ROTATION_3D)
	if nt<0 or ht<0 or clip.track_get_key_count(nt)!=clip.track_get_key_count(ht):return
	var parent:=VenomMotion.neutral(self,rig.get_bone_parent(n))
	var nr:=VenomMotion.neutral(self,n)
	var hr:=VenomMotion.neutral(self,h)
	for i in clip.track_get_key_count(nt):
		var nq:Quaternion=clip.track_get_key_value(nt,i)
		var hq:Quaternion=clip.track_get_key_value(ht,i)
		var neck:Quaternion=(parent*nq*nr.inverse()).normalized()
		var gaze:Quaternion=(parent*nq*hq*hr.inverse()).normalized()
		var adjusted:=_soft_turn(neck,.61,.84)
		var target:=_soft_turn(gaze,1.04,1.36)
		var skull:=_soft_turn((adjusted.inverse()*target).normalized(),.65,.9)
		clip.track_set_key_value(nt,i,(parent.inverse()*adjusted*nr).normalized())
		clip.track_set_key_value(ht,i,(nr.inverse()*skull*hr).normalized())

static func _soft_turn(q:Quaternion, start:float, stop:float)->Quaternion:
	var angle:=Quaternion.IDENTITY.angle_to(q)
	if angle<=start:return q
	var arc:=stop-start
	return Quaternion.IDENTITY.slerp(q,(start+arc*tanh((angle-start)/arc))/angle).normalized()
