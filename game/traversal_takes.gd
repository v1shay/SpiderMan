extends RefCounted
# Neutral-space clips, cut at normalized source times. Movement and collision
# remain in traversal.gd. Choose a family once per anchor, never per frame.
const BANK = preload("res://libraries/traversal.res")
const DRAW := 2
const FEET := {
	"Spiderman_walk": Vector3(1.72, .07, .57),
	"Spiderman_Run": Vector3(7.5, .44, .94)
}
const GROUND := {
	"walk": ["Spiderman_walk",0.,1.],
	"sprint": ["Spiderman_Run",0.,1.],
	"jump": ["Spiderman_Jump",.16,.46],
	"jump_tuck": ["Spiderman_SuperVerticalJump",.11,.49],
	"run_jump": ["Spiderman_RunJump",.14,.51],
	"rise_tuck": ["Spiderman_SuperRunJump",.32,.65],
	"rise_bound": ["Spiderman_SuperRunJump",.4,.72],
	"rise_open": ["Spiderman_WallJumpOff",.15,.66],
	"swing_land": ["Spiderman_RunLand2",0.,.87],
	"land": ["Spiderman_RunLand2",0.,.64],
	"jump_charge": ["Spiderman_WebZip",0.,.36],
}
const AIR := {
	"air_flip_tuck": ["Spiderman_DodgeBack",.04,.68],
	"standing_backflip": ["Spiderman_DodgeBack",.04,.68],
	"side_flip": ["Spiderman_DodgeLeft",.06,.76],
	"corkscrew": ["Biohazard_WireSwingAttack1",.01,.58],
	"front_twist": ["Spiderman_JumpAttackDesc",.02,.69],
	"rise_reach": ["Biohazard_WebDismount",.23,.8]
}
const ARC := {
	"double": {
		"entry":["Spiderman_WireSwing",0.,.30],
		"body":["Spiderman_WireSwing",.30,.93],
		"exit":["Spiderman_WireSwingJump",0.,.16],
		"flip":["Spiderman_WireSwingJump",.16,.53]
	},
	"invert": {
		"entry":["Biohazard_WebSwing3",0.,.31],
		"body":["Biohazard_WebSwing3",.31,.89],
		"exit":["Biohazard_WebDismount",.05,.36]
	}
}
var family := ""
var active := ""
func catch_line(speed: float, height: float, lateral: float, chaining: bool, diving: bool, grounded: bool) -> void:
	family = ""
	var bank := absf(lateral)
	if diving and height > 13. and speed > 28. and bank < .55:
		family = "invert"
	elif bank < .52 and (grounded or (not chaining and speed < 26.) or (chaining and height > 6. and speed > 32.)):
		family = "double"

func resolve(hero, key: String, source: int) -> Array:
	if hero.venom_only or not hero.venom_enabled or key.begins_with("preview/"):
		return []
	if key == "jump_charge":
		return GROUND[key] if source == DRAW else []
	if source == 1 and ARC.has(family):
		var route: Dictionary = ARC[family]
		if key in hero.SWING_ENTRIES: return route.entry
		if key in hero.SWING_BODIES: return route.body
		if key in hero.SWING_RELEASES: return route.exit
		if key == "swing_backflip" and route.has("flip") and hero.current in hero.SWING_RELEASES:
			return route.flip
	if source == 1: return []
	if key in hero.WALKS: return GROUND.walk
	if key in hero.RUNS and key != "sprint_stride": return GROUND.sprint
	if key == "land" and hero.motion_velocity.slide(Vector3.UP).length() < 4.: return []
	if key == "run_jump" and hero.motion_velocity.slide(Vector3.UP).length() > 8.:
		return ["Spiderman_SuperRunJump",.1,.47]
	return GROUND.get(key,AIR.get(key.trim_suffix("_mirror"),[]))
