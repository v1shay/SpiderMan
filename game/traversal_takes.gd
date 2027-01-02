extends RefCounted
# Neutral-space clips, cut at normalized source times. Movement and collision
# remain in traversal.gd. Choose a family once per anchor, never per frame.
static var BANK: AnimationLibrary:
	get:
		if not BANK:BANK=load("res://libraries/traversal.res") as AnimationLibrary
		return BANK
const DRAW := 2
const SLING_LAUNCH := 5
const SLING_BRACE := "M_power_4"
const SLING_FLIGHT := "M_power_8_start"
const CHARGED := 4
var charged_take := []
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
	"jump_charge": [SLING_BRACE,0.,.40],
}
const AIR := {
	"air_flip_tuck": ["Spiderman_DodgeBack",.04,.68],
	"standing_backflip": ["Spiderman_DodgeBack",.04,.68],
	"side_flip": ["Spiderman_DodgeLeft",.06,.76],
	"corkscrew": ["Biohazard_WireSwingAttack1",.01,.58],
	"front_twist": ["Spiderman_JumpAttackDesc",.02,.69],
	"rise_reach": ["Biohazard_WebDismount",.23,.8]
}
# Entry and loaded arc meet at the middle timestamp. Only the body is
# scrubbed by the rope angle. The default one-hand route lives in VenomTraversal.
const ARCS := {
	"double": ["Spiderman_WireSwing", 0., .30, .93],
	"twirl": ["D_Defcon_SuperSwingAttack", .01, .10, .51],
	"roll": ["H_Biohazard_WireSwingAttack1", .02, .30, .57],
	"inside": ["R_103551_Swing_Start", .12, .30, .66],
	"wide": ["R_103551_Swing_Start_02", .17, .39, .73],
	"sweep": ["H_Biohazard_WireSwingAttack2", .23, .39, .97],
	"heel": ["P_Spiderman_SwingAttack2", 0., .14, .46],
	"vault": ["M_power_16", .01, .23, .76],
	"tuck": ["R_SwingingStart_To_LowCrawl", 0., .20, .80],
	"coil": ["R_Swingingloop_To_LowCrawl", .01, .18, .78],
	"pull": ["M_power_15", .01, .23, .76],
}
const LEADS := {
	"grab": ["DI_grab",.01,.92],
	"split": ["E_Elektra_SuperRunJump", .08, .60],
	"stride": ["C_WireSwing", .01, .42],
}
# Release and continuation share a cut. No independent flip lottery.
const NATIVE_DIVE := 6
const ZIP_DRAW := 7
const POINT_DRAW := 8
const EXIT := 9
const AIR_JUMP := 10
const LAND_IDLE := 11
const SINGLE := 12
const SEATED := 13
# Start and end at the same loaded frame. WebZip and WireExtend
# already leave the ground at ~22% of the original clips.
const DRAWS := [["M_power_4",0.,.375],["Spiderman_WebZip",0.,.19],["WireExtend",.02,.197]]
const LAUNCHES := [["M_power_8_start",0.,.30],["Spiderman_WebZip",.19,.65],["WireExtend",.197,.70]]
var draw_index:=0
var draw_left:=false
var launched:=false
var air = preload("res://air_routes.gd").new()
var family := ""
var lead := ""
var finish := ""
var active := ""
const RECENCY_COST := [1.65,.96,.55,.29]
var recent: Array[String] = []
var exit_history: Array[String] = []
var pending := false
var credit := {}
var options := {}
var saved_run := 0
var compact := false
var phase := 0.

# An interrupted reach never showed the body. Don't let it consume
# the next compatible catch or suppress the move for four anchors.
func settle(visible: bool) -> void:
	if not pending:return
	pending = false
	if not visible:
		recent.pop_front()
		wire_run = saved_run
	else:
		# Credit only relevant, missed opportunities. Off-context clips
		# cannot win even at full credit. Ignore aborted casts entirely.
		for key in options:
			if key != family and recent.find(key) < 0:
				credit[key] = minf(1.15,credit.get(key,0.) + .26)
		credit.erase(family)
		if recent.size() > 4:recent.pop_back()

func played_exit() -> void:
	if finish == "open":return
	exit_history.push_front(finish)
	if exit_history.size() > 2:exit_history.pop_back()

var wire_run := 0
var long_line := false
var previous_finish := ""
# The next anchor is unknown until the player casts. Let a completed exit
# bias a compatible catch only while the incoming line still fits.
const RECEIVERS := {
	"spin": "double", "side": "inside", "drive": "pull",
	"reverse": "double", "over": "double",
}

func reset_swing() -> void:
	air.reset()
	recent.clear()
	exit_history.clear()
	credit.clear()
	options.clear()
	pending = false
	family = ""
	lead = ""
	finish = ""
	wire_run = 0
	long_line = false
	previous_finish = ""

func paired_hands() -> bool:
	return active in ["Spiderman_WireSwing","M_power_16","M_power_15","P_Spiderman_SwingAttack2"]

# Pick a turn using the side of the line. A sustained carve can sweep
# wider on the next line, but never override an established bank mid-arc.
func bank_pose(offset: float, steer: float, speed: float) -> String:
	var pose := "inside" if offset * steer >= 0. else "wide"
	var broad := absf(offset) >= .41 and absf(offset) < .64 and absf(steer) > .65
	if speed > 20. and (broad or recent.slice(0,2).has(pose)) and not recent.slice(0,2).has("sweep"):
		return "sweep"
	return pose

func catch_line(speed: float, height: float, lateral: float, chaining: bool, diving: bool,
		grounded: bool, steer := 0., climb := 0., span := 24., link := false, incoming := "",
		aimed := false, corner := false, recast_age := INF) -> void:
	# Only carry a cue across a real, uninterrupted release. A recast can
	# arrive before the intended flip starts, or after the player changed course.
	previous_finish = finish if chaining and air.ROUTES.has(finish) and incoming == air.ROUTES[finish][0] else ""
	# Predict the next part of the arc from approach velocity, line side and
	# steering. Choose once from compatible clips and retain that choice until release.
	settle(true)
	options.clear()
	var prior := recent[0] if not recent.is_empty() else ""
	saved_run = wire_run
	phase = 0.
	var turn := absf(steer)
	var bank := absf(lateral)
	var clear := height > 8. and span > 12.
	var rotating := previous_finish in ["side","spin","over","reverse"]
	var receiver: String = RECEIVERS.get(previous_finish, "")
	var quick := recast_age < 1.65
	var rising := smoothstep(1.,12.,climb)
	var descent := smoothstep(2.,16.,-climb)
	var fast := smoothstep(14.,37.,speed)
	var tight := 1. - smoothstep(18.,42.,span)
	var straight := turn < .18
	var toward := lateral * steer >= 0.
	long_line = clear and span >= 19.
	compact = height <= 6. and speed > 15. and not grounded and not corner and span >= 18.
	lead = ""
	family = "double" if aimed else ""
	if grounded:
		family = "vault" if speed > 7. and prior != "vault" and (span < 24. or prior == "double" or speed > 15.) else "double"
		if speed > 1. and family == "double":
			lead = "split" if speed > 7. else "stride"
	elif compact:
		family = "sweep"
	elif corner:
		family = "coil" if prior == "tuck" or (prior != "coil" and chaining and turn < .45) else "tuck"
	elif height < 8.:
		family = "heel" if speed > 23. and (chaining or climb < -3.) else "vault"
	else:
		# Decide the grip first. A missed opportunity only helps on compatible lines.
		var loaded := climb > 7. or (bank > .38 and turn < .28) or (quick and span < 25.)
		if not aimed and prior != "double" and ((loaded and (prior == "" or climb > 9.)) or (wire_run >= 2 and chaining)):
			family = "double"
		var best := (1.94 if aimed else 1.78) - .15*minf(wire_run,3)
		if prior not in ["","double"]:best += .80 if straight else .10
		if straight and not aimed:
			if climb < -2.:options["unfold"]=1.24+.43*descent
			if climb > 2.:options["fold"]=1.25+.40*rising
			if span>24. and speed>13.:options["long"]=1.18+.24*fast
			if speed<17. or (absf(climb)<3. and speed<23.):options["hang"]=1.25
			if chaining and quick and speed>12.:options["grab"]=1.20+.32*descent
			if speed>16. and span>20.:options["reach"]=1.04+.32*fast
		if receiver == "double" and straight:best += .21
		if speed > 7. and turn > .12:
			var bank_key := "inside" if toward else "wide"
			options[bank_key] = 1.76 + .74*smoothstep(.12,.64,turn) + (.2 if receiver == "inside" else 0.)
			if turn > .24 and (bank > .12 or chaining or quick):
				options["tuck"] = 1.19 + .48*turn + .48*tight
				if chaining or quick:options["coil"] = 1.18 + .43*turn + .47*fast
		if speed > 14. and (bank > .17 or height < 15. or turn > .28) and not rotating:
			options["sweep"] = 1.04 + .28*fast + .36*turn + .49*(1.-smoothstep(7.,16.,height))
		if speed > 8. and (tight > .46 or height < 14.):
			options["vault"] = 1.09 + .45*tight + .31*(1.-fast)
		if speed > 14. and (climb < -2. or tight > .56):
			options["heel"] = 1.14 + .49*descent + .22*tight + .12*fast
		if climb > 1. and span > 10.:
			options["pull"] = 1.18 + .53*rising + (.35 if receiver == "pull" else 0.)
		if clear and not rotating:
			if diving or (quick and turn < .43) or climb < -speed*.31:
				options["roll"] = 3.4 if diving else 1.28 + .45*(1.-smoothstep(.3,1.6,recast_age)) + .2*descent
			if speed > 15. and (long_line or link) and turn < .5:
				options["twirl"] = 1.15 + .31*fast + (.38 if link else 0.)
		for key in options:
			var score: float = options[key] + credit.get(key,0.) + air.rng.randf_range(-.11,.11)
			var age := recent.find(key)
			if age >= 0:score -= RECENCY_COST[age]
			if score > best:
				best = score
				family = key
	if family=="sweep" and height<7.:compact=true
	recent.push_front(family)
	pending = true
	if family=="grab":lead="grab"
	if family in ["", "double"]:
		wire_run += 1
	else:
		wire_run = 0
	finish = "double" if family == "double" else ""

func choose_exit(speed: float, rise: float, steer: float, height: float, boosted: bool,
		diving: bool, progress: float, room: float, held := 0., left := false) -> void:
	finish=air.choose(family,speed,rise,steer,height,boosted,diving,progress,room,held,left)
	if finish=="recover":
		air.release=["H_Biohazard_WireSwingAttack2",.80 if compact else .70,.95,.32] if family=="sweep" else ["Spiderman_WireSwingJump",.40,.55,.26]
		air.mirror=left

func redirect(next: String) -> void:
	family = next
	phase = 0.
	if not recent.is_empty():recent[0] = family
	lead = ""
	wire_run = 0
	finish = ""

func resolve(hero, key: String, source: int) -> Array:
	if hero.venom_only or not hero.venom_enabled or key.begins_with("preview/"):
		return []
	if source == SEATED:return []
	if source == EXIT:return air.release
	if source == AIR_JUMP:return air.air_jump
	if source == LAND_IDLE:
		# The first four seconds end turned away. The last look-around
		# starts and settles facing the player's heading.
		return ["DI_celebrate",0.,.97] if key=="idle_crowd" else ["DI_idle_dynamic",0.,1.]
	if source == SINGLE:return ["WireExtend",.02,.82]
	if source == NATIVE_DIVE:
		if key=="dive_entry":return ["DI_dive_super_intro" if air.dive_fast else "DI_dive",0.,1.]
		return ["DI_dive_super" if air.dive_fast else "DI_dive_end",0.,1.]
	if source == POINT_DRAW:return ["DI_slingshot_01",.02,.94]
	if source == ZIP_DRAW:
		if key.begins_with("zip_cast") or key=="zip_reach":return ["DI_slingshot_01",.02,.23]
		if key.begins_with("zip_draw"):return ["DI_slingshot_01",.23,.49]
		if key.begins_with("zip_carry"):return ["DI_slingshot_01",.49,.78]
		return ["DI_slingshot_01",.78,.98]
	if source == CHARGED:return charged_take
	if source == SLING_LAUNCH and key == "run_jump":return LAUNCHES[draw_index]
	if key == "jump_charge":
		if source==DRAW:return DRAWS[draw_index]
		return ["A_Ultimate_END_RM",.005,.14]
	if source == 1:
		if key in hero.SWING_ENTRIES and LEADS.has(lead):return LEADS[lead]
		if ARCS.has(family):
			var route: Array = ARCS[family]
			# At road height skip the axial roll and use the forward recovery.
			if compact and family=="sweep":route=[route[0],.66,.74,.96]
			if key in hero.SWING_ENTRIES:return [route[0],route[1],route[2]]
			if key in hero.SWING_BODIES:return [route[0],route[2],route[3]]
		return []
	if key in hero.WALKS: return GROUND.walk
	if key in hero.RUNS and key != "sprint_stride": return GROUND.sprint
	if key == "land" and hero.motion_velocity.slide(Vector3.UP).length() < 4.: return []
	if key == "run_jump" and hero.motion_velocity.slide(Vector3.UP).length() > 8.:
		return ["Spiderman_SuperRunJump",.1,.47]
	return GROUND.get(key,AIR.get(key.trim_suffix("_mirror"),[]))
