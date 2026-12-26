extends RefCounted
## Source ranges are normalized. Trim grounded recoveries from airborne beats.
const CLIPS := {
	"sling_pull": ["WirePull", 0., 1.],
	"carry_lift_small": ["CarryLiftSmall", 0., 1.],
	"carry_lift_large": ["CarryLiftLarge", 0., 1.],
	"carry_box": ["CarryIdleSmall", 0., 1.],
	"carry_idle_small": ["CarryIdleSmall", 0., 1.],
	"carry_idle_large": ["CarryIdleLarge", 0., 1.],
	"carry_walk_small": ["CarryWalkSmall", 0., 1.],
	"carry_walk_large": ["CarryWalkLarge", 0., 1.],
	"carry_run_small": ["CarryRunSmall", 0., 1.],
	"carry_run_large": ["CarryRunLarge", 0., 1.],
	"carry_jump_small": ["CarryJumpSmall", 0., 1.],
	"carry_jump_large": ["CarryJumpLarge", 0., 1.],
	"carry_fall_small": ["CarryFallSmall", 0., 1.],
	"carry_fall_large": ["CarryFallLarge", 0., 1.],
	"carry_land_small": ["CarryLandSmall", 0., 1.],
	"carry_land_large": ["CarryLandLarge", 0., 1.],

	"idle": ["Stand", 0.0, 1.0], "idle_shift": ["PowerStand", 0.0, 1.0],
	"idle_ready": ["Stand", 0.0, 1.0],
	"walk": ["Walk", 0.0, 1.0], "walk_brisk": ["Walk", 0.0, 1.0], "walk_light": ["Walk", 0.0, 1.0],
	"jog": ["Run", 0.0, 1.0], "sprint": ["Run", 0.0, 1.0],
	"sprint_stride": ["SuperRun", 0.0, 1.0], "sprint_quick": ["SuperRun", 0.0, 1.0],
	"sprint_light": ["Run", 0.0, 1.0],
	"stop": ["WalkLand", .27, .82], "stop_mirror": ["WalkLand", .27, .82],
	"turn_left": ["StandToRunLeft", .02, .72], "turn_right": ["StandToRunRight", .02, .72],
	"jump_charge": ["Jump", .03, .16], "jump": ["Jump", .32, .55],
	"jump_tuck": ["SuperJump", .17, .43], "run_jump": ["RunJump", .29, .71],
	"rise_reach": ["Jump", .42, .82], "rise_tuck": ["SuperJump", .39, .71],
	"rise_open": ["WallRunJumpOff", .45, .79], "rise_bound": ["SuperRunJump", .40, .86],
	"air_flip_tuck": ["DodgeBack", .07, .55], "air_flip_open": ["JumpAttackDesc", .04, .66],
	"air_flip_twist": ["DodgeRight", .08, .54], "standing_backflip": ["DodgeBack", .04, .55],
	"swing_backflip": ["WireSwingJump", .16, .53],
	"front_tuck": ["WireAttack", .06, .86], "front_twist": ["JumpAttackDesc", .03, .65],
	"corkscrew": ["DodgeLeft", .05, .55], "aerial_evade": ["DodgeLeft", .08, .58],
	"hurricane_kick": ["SuperWireAttack", .17, .74], "side_flip": ["DodgeLeft", .03, .55],
	"chapa_giratoria": ["SuperJumpAttack", .11, .72], "scissor_kick": ["SuperRunJump", .23, .61],
	"goalkeeper_drop_kick": ["DodgeForward", .07, .45], "breakdance_swipe": ["WireAttack", .19, .68],
	"soar": ["WallRunJumpOff", .49, .73], "fall": ["Fall", .36, .99],
	"dive": ["JumpAttackDesc", 0.180, 0.365], "dive_twist": ["JumpAttackDesc", 0.195, 0.370],
	"dive_pike": ["JumpAttackDesc", 0.225, 0.370], "dive_track": ["JumpAttackDesc", 0.160, 0.320],
	"dive_entry": ["JumpAttackDesc", 0.030, 0.270], "dive_recover": ["JumpAttackDesc", 0.370, 0.680],
	"roll_brace": ["Land", 0.0, .17], "brace": ["SuperLand", 0.0, .12],
	"land": ["Land", 0.0, .92], "land_soft": ["WalkLand", 0.0, .78],
	"land_roll": ["WallAttackEnd", .09, .57], "land_roll_short": ["WallAttackEnd", .12, .49],
	"land_fall": ["Land", 0.0, .72], "swing_land": ["RunLand", 0.0, 1.0],
	"land_swing_crouch": ["SuperLand", 0.0, .53],

	"swing_start": ["WireExtend", .02, .26], "swing_start_left": ["WireExtend", .02, .26],
	"swing_reach": ["WireExtend", .55, .94], "swing_catch": ["WireSwing", 0.0, .24],
	"swing_dive_catch": ["WireSwing", .03, .33], "swing_dive_turn": ["WireExtend", .62, .92],
	"run_swing": ["WireExtend", .21, .60], "swing": ["WireSwing", .17, .76],
	"swing_left": ["WireSwing", .17, .76], "swing_extend": ["WireSwing", .05, .60],
	"swing_extend_right": ["WireSwing", .05, .60], "swing_tuck": ["WireSwing", .28, .72],
	"swing_hang": ["LedgeHang", .12, .62], "swing_long": ["WireSwing", .12, .79],
	"swing_fold": ["WireSwing", .38, .75], "swing_unfold": ["WireSwing", .20, .65],
	"swing_high_leg": ["WireSwing", .44, .83], "swing_high_leg_mirror": ["WireSwing", .44, .83],
	"kick_drive": ["WireSwing", .40, .71], "kick_drive_left": ["WireSwing", .40, .71],
	"kick_split": ["WireSwing", .46, .79], "kick_split_right": ["WireSwing", .46, .79],
	"kick_tuck": ["WireSwing", .22, .57], "kick_snap": ["WireSwing", .56, .84],
	"release": ["WireSwingJump", 0.0, .16], "swing_jump": ["WireSwingJump", 0.0, .16],
	"swing_jump_left": ["WireSwingJump", 0.0, .16],

	"zip_reach": ["WireSwing", .01, .063], "zip_cast_over": ["WireSwing", 0.0, .27],
	"zip_cast_quick": ["WireAttack", 0.04, 0.15], "zip_cast_cross": ["RunJump", 0.580, 0.810],
	"zip_cast_twin": ["WireAttack", 0, 0.09],
	"zip_draw": ["WirePull", .27, .55], "zip_draw_brace": ["WirePull", .32, .61],
	"zip_draw_hip": ["WireAttack", 0.09, 0.31], "zip_draw_reach": ["WireSwing", .063, .144],
	"zip_draw_hook": ["WireAttack", 0.15, 0.35], "zip_draw_wide": ["WirePull", .24, .57],
	"zip_carry_line": ["WireSwing", .144, .19], "zip_carry_fold": ["WireAttack", 0.31, 0.48],
	"zip_carry_bank": ["WireAttack", 0.35, 0.55],
	"zip_exit_fold": ["WireSwing", .19, .275], "zip_exit_open": ["WireAttack", 0.48, 0.92],
	"zip_exit_step": ["WallRunJumpOff", 0.460, 0.740], "zip_exit_kick": ["WireAttack", 0.55, 0.99],
	"zip_exit_twist": ["DodgeLeft", .12, .44], "zip_exit_sweep": ["RunJump", 0.680, 0.950],

	"point_reel": ["WireAttack", 0.02, 0.94], "point_reel_braced": ["WirePull", .25, .60],
	"point_reel_climb": ["WireSwing", 0.05, 0.39], "point_reel_stride": ["WireAttack", 0.08, 0.97],
	"point_reel_cross": ["WireAttack", 0.140, 0.570], "point_reel_double": ["WirePull", .19, .53],
	"point_coil": ["WallClimbStand", .24, .62], "point_coil_press": ["LedgeGrab", .09, .38],
	"point_coil_wall": ["WallRunJumpOff", .03, .22], "point_coil_vault": ["LedgeGrab", 0.32, 0.69],
	"point_coil_load": ["SuperRunJump", 0.0, 0.04],
	"point_foot": ["SuperRunJump", 0.450, 0.710], "point_hand": ["WallRunJumpOff", .10, .58],
	"point_both": ["SuperJump", .48, .80], "point_spring_step": ["RunJump", 0.15, 0.56],
	"point_spring_bound": ["SuperJump", .38, .77], "point_spring_wall": ["WallRunJumpOff", 0.04, 0.43],
	"point_spring_split": ["WireSwingJump", .15, .57], "point_spring_stride": ["SuperRunJump", 0.04, 0.29],
	"corner_slip": ["DodgeRight", .06, .53], "corner_slip_mirror": ["DodgeLeft", .06, .53],
	"corner_curl": ["DodgeRight", .10, .48], "corner_curl_mirror": ["DodgeLeft", .10, .48],
	"duck_shoulders": ["WireExtend", .23, .39], "duck_slide": ["WallAttackEnd", .14, .29],

	"vault_step": ["RunJump", .25, .62], "vault_speed": ["DodgeForward", .06, .43],
	"vault_tuck": ["DodgeForward", .09, .43], "vault_twist": ["DodgeRight", .07, .46],
	"vault_knee": ["SuperRunJump", .07, .45], "vault_flip": ["DodgeForward", .05, .48],
	"ledge_catch": ["LedgeHang", 0.0, .20], "ledge_reach": ["LedgeGrab", 0.0, .21],
	"ledge_hang": ["LedgeHang", 0.0, 1.0], "ledge_press": ["PullUp", 0.0, 1.0],
	"ledge_climb": ["LedgeGrab", .08, .95], "ledge_kip": ["PullUp", .09, .95],
	"ladder_reach": ["WallClimbUp", .12, .86], "ladder_drive": ["WallClimbUp", .12, .86],
	"ledge_brace": ["WallClimbStand", .14, .52], "ledge_drive": ["LedgeGrab", .10, .98],
	"ledge_drop": ["Fall", .05, .46], "ledge_push": ["WallRunJumpOff", .11, .63],
	"ledge_scramble": ["PullUp", .21, .99], "ledge_step": ["LedgeGrab", .58, 1.0],
	"wall_cling": ["WallClimbStand", 0.0, 1.0],
	"wall_climb_up": ["WallClimbUp", 0.0, 1.0], "wall_climb_down": ["WallClimbDown", 0.0, 1.0],
	"wall_climb_left": ["WallClimbLeft", 0.0, 1.0], "wall_climb_right": ["WallClimbRight", 0.0, 1.0],
	"wall_run_stride": ["Run", 0.0, 1.0], "wall_run_dash": ["SuperRun", 0.0, 1.0],
	"wall_push": ["WallRunJumpOff", .035, .27],
}

# Pace and contact phases measured from the supplied cycles.
const GAITS := {"Walk": Vector3(1.63, .66, .085), "Run": Vector3(4.85, .66, .085),
	"SuperRun": Vector3(8.2, .54, .045)}
const FALLBACK := ["Stand", 0.0, 1.0]

static func profile(key: String) -> Array:
	return CLIPS.get(key, CLIPS.get(key.trim_suffix("_mirror"), FALLBACK))

static func chance(key: String, velocity: Vector3, steer: float) -> float:
	var speed := velocity.slide(Vector3.UP).length()
	var drive := smoothstep(11.0, 57.0, speed)
	if key in ["fall", "dive", "dive_entry", "dive_pike", "dive_twist", "dive_track", "dive_recover"]:
		return lerpf(.82, .97, smoothstep(8.0, 30.0, -velocity.y))
	if key == "soar":
		return lerpf(.16, .47, drive)
	if key.begins_with("swing") or key.begins_with("kick") or key == "release":
		return clampf(.24 + .49 * drive + .12 * steer, 0.0, .86)
	if key.begins_with("sprint") or key == "jog":
		return lerpf(.36, .82, smoothstep(4.6, 8.9, speed))
	if key.begins_with("vault") or key.begins_with("ledge") or key.begins_with("ladder"):
		return lerpf(.33, .67, smoothstep(2.0, 12.0, speed))
	if key.begins_with("jump") or key == "run_jump" or key.begins_with("rise"):
		return lerpf(.27, .74, smoothstep(4.0, 22.0, maxf(speed, velocity.y)))
	return lerpf(.23, .72, drive)
