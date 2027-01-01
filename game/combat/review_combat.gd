extends RefCounted
## Routes and ownership for the five reviews. Training owns inputs, damage,
## stamina and the single combat clock. A trial can prefer a compatible take
## but cannot bypass kit, target, direction or clearance checks.
const Moves = preload("res://combat/moves.gd")
const H = preload("res://combat/review_h.gd")
const Clip = preload("res://combat/review_gs.gd")
const GROUP := ["I19","I23","B13"]
const OVERLAP := [["I11","I14","I15"],["I12","I16","I17","I18"],["H25","H16","N3927"],["P12","P19"],["B01","homemade_atk_01"],["B02","homemade_atk_02"]]
const ARM_GAP := {"I02":1.45,"I11":.85,"I14":.85,"I16":1.30,"I17":1.15,"I18":1.15,"I21":1.15}
var volley := preload("res://combat/iron_volley.gd").new()
var arms := preload("res://combat/iron_arms.gd").new()
var lines := preload("res://combat/review_web.gd").new()
var people := preload("res://combat/review_people.gd").new()
var counts := {}
var bridge := ""
var follow := ""
var air_shot: Node
var post := false

func every(key: String, n: int) -> bool:
	counts[key] = counts.get(key,0)+1
	return counts[key]%n == 0

func allows(a, family: String) -> bool:
	return not a.gwen_trial and (not a.review_trial or a.review_trial.family == family)

func pick(a, choices: Array) -> String:
	var best := ""
	var oldest := INF
	var oldest_cut := INF
	for id in choices:
		if not allows(a,id.left(-2)): continue
		if a.review_trial and a.review_trial.focused:
			var selected: String = a.review_trial.selected()
			if id == {"H23":"H24","H26":"H25","H27":"H25"}.get(selected,selected): return id
		var source := Moves.source_id(id)
		var when: float = a.rotation_bank.last_play.get(source,-1)
		for family in OVERLAP:
			if source in family and not a.rotation_bank.recent.is_empty() and a.rotation_bank.recent[-1] in family:
				when += 100000.
		var cut: float = a.rotation_bank.last_cut.get(id,-1)
		if when < oldest or (when == oldest and cut < oldest_cut):
			best = id
			oldest = when
			oldest_cut = cut
	return best

# Alternate the requested web move with the oldest other compatible source.
# An isolated trial still follows its selected checklist row.
func _alternate(a, web: String, others: Array) -> String:
	if a.review_trial: return pick(a,[web]+others)
	var source := Moves.source_id(web)
	var recent = a.rotation_bank.recent
	if every(web,2) and (recent.is_empty() or recent[-1] != source): return web
	return pick(a,others)

func dodge(a) -> String:
	if a.gwen_trial: return ""
	if a.review_trial: return {"GS":"GS02","H":"H33"}.get(a.review_trial.family,"")
	if not every("retreat",3): return ""
	return "GS02" if every("flip",2) else "H33"

func choose(a, airborne: bool, falling: bool, direction: int, linked: bool, arm_slot: bool, group: String) -> String:
	var who = a.victim
	if a.gwen_trial or direction or a.counter or not is_instance_valid(who) or who.dead or who.bound > 0. or who.gripping: return ""
	if not a.body.anchor.is_empty() or not a._clear_to(who): return ""
	var gap: float = a.body.global_position.distance_to(who.global_position)
	var tier: int = a.level
	var kit = a.body.get("harness")
	var iron: bool = allows(a,"I") and kit != null and kit.strike_ready()
	var trial: bool = a.review_trial != null
	if airborne and tier == 3 and air_shot == who and allows(a,"B") and who.mark > 0. and gap <= 6.:
		return "B18"
	if a.web not in [a.Web.NONE,a.Web.LOOSE] or who.pulled or (who.downed() and who.is_on_floor()): return ""
	if airborne:
		if tier >= 2 and iron and people.can_start(a,who,"I19") and (trial or not every("air pair",3)): return "I19"
		if gap > 11.: return ""
		# Leave pursuit, medium and falling light routes on their original cadence.
		if not trial:
			if tier == 0 and a.air.chasing(who,a.body): return ""
			if tier == 1 or (falling and tier == 0):
				if not every("air"+str(tier),2): return ""
			else:
				var key := "air web "+str(tier)
				counts[key] = counts.get(key,0)+1
				if counts[key]%4 == 1: return ""
		if falling and tier == 0:
			var dive := pick(a,["H20","H24","P20"])
			if dive: return dive
		if gap > 4. and tier != 0: return ""
		if tier == 3: return _alternate(a,"B14",["H25","P05"])
		if tier == 2: return pick(a,["H28","H10"])
		if tier == 1:
			if a.air.chasing(who,a.body) and allows(a,"B"): return "B10"
			return pick(a,["H21","H22","H14","H17"]) if gap <= 2.8 else ""
		var choices := ["H16"]
		if not who.heavy: choices.insert(1,"H18")
		if not who.is_on_floor() and who.global_position.y > who.home.y+.25: choices.push_front("B10")
		return _alternate(a,"P23",choices)
	if gap > 3.4 or absf(who.global_position.y-a.body.global_position.y) > .85: return ""
	if iron and not a.queued_airborne and not a.queued_direction and (group == "close" or (trial and group == "pull")) and gap <= 1.75:
		# Keep linked Light taps available for slide and shoulder exchanges.
		if tier == 0 and not linked and not trial and every("light arms",3):
			return pick(a,["I16","I17"])
		if tier == 1 and (trial or not every("medium arms",3)): return pick(a,["I16","I17","I18"])
		if tier >= 2 and (trial or (arm_slot and a.arm_strikes.slot in a.arm_strikes.IRON_SLOTS)):
			if tier == 3:
				if linked and people.can_start(a,who,"I23"): return "I23"
				return _alternate(a,"I13",["I14","I11","I12"])
			if linked and (trial or every("hammer",2)): return "I15"
			return pick(a,["I02","I21","I22","I28","I24"])
	# Preserve linked slide, shoulder pull and group throws.
	if linked and tier < 2 and not trial: return ""
	if arm_slot: return ""
	if tier in [1,2]:
		if not trial and not every("ground"+str(tier),2): return ""
		# Keep the first web slot early even with an equipped kit.
		var id := "B11" if tier == 1 else "B12"
		var rest := ["B02"] if tier == 1 else ["P01","H03","H29"]
		if trial: return pick(a,[id]+rest)
		return pick(a,rest) if every(id,2) else id
	if not trial and not every("ground"+str(tier),4): return ""
	return pick(a,["H01","H02","B01"] if tier == 0 else ["H15","H30"])

func begin_iron(a, id: String) -> bool:
	a.arm_strikes.clear()
	return arms.begin(a,id)

func begin(a) -> bool:
	var id: String = a.move
	if id.begins_with("I") and not begin_iron(a,id): return false
	if id in GROUP: return people.begin(a,a.victim,id)
	if id in ["H01","H02"] and not a.review_trial: a.melee_web.start(a,false)
	if id == "H24": return start_bridge(a,"H23")
	# H17 has two independent strikes. Losing a wrist shot must leave
	# the normal hand and foot sweeps available.
	return lines.begin(a,a.victim,Moves.reviewed[id].get("web",[])) or id == "H17"

func start_bridge(a, id: String) -> bool:
	bridge = id
	a.age = 0.
	Clip.play(a.body.hero,id,a.forward)
	a.duration = a.body.hero.player.current_animation_length
	if id == "H26": return lines.carry(Moves.reviewed[id].web)
	return lines.begin(a,a.victim,Moves.reviewed[id].get("web",[]))

func clear(a) -> void:
	bridge = ""
	H.cancel_swap(a)
	volley.clear()
	lines.clear()
	people.clear()
	arms.clear()

func draw() -> void:
	volley.draw()
	lines.draw()
	people.draw()

func step(a, dt: float) -> bool:
	var id: String = a.move
	var who = a.victim
	var age: float = a.age*a.rate
	var paired := id in GROUP
	if id in Moves.AIR_REVIEW and not a.body.grounded and is_instance_valid(who) and not who.dead:
		# The controller owns height. Leave the swing arc and horizontal
		# travel to the tether and allow normal gravity through recovery.
		if age <= Moves.impact_time(id,Moves.hit_count(id)-1) or id == "H25" or bridge:
			a.body.velocity.y = 0.
			if a.body.has_method("combat_air_hit"): a.body.combat_float = .10
			if who == a.air.partner and not paired and not who.is_on_floor():
				who.air_hold = .14
				who.velocity.y = 0.
	if paired:
		a._brake(dt)
		if arms.kit: arms.step(a,age,dt,a.beat,false)
		return people.step(a,age,dt)
	if not is_instance_valid(who) or who.dead:
		lines.clear()
		if bridge or (a.body.combat_opening.kicking and not a.connected): return false
		if arms.kit: arms.step(a,age,dt,a.beat,false)
		return true
	if not lines.step(a,age,dt,bridge != "" or id == "H25"): return id == "H17"
	if bridge:
		if a.age >= a.duration:
			var next := "H24" if bridge == "H23" else "H27"
			bridge = ""
			a.move = next
			a.age = 0.
			a.sequence.current = next
			a.last_strike = next
			if next == "H27": a.rotation_bank.record_external(next)
			Moves.play(a.body.hero,next,false,a.forward,true)
			a.duration = a.body.hero.player.current_animation_length
			a._set_beat(0)
			return lines.carry(Moves.reviewed[next].web)
		return true
	if id == "H18" and H.step_swap(a,dt*a.rate): return true
	if id == "H25" and a.age >= a.duration and a.connected and lines.connected:
		a.sequence.offset = Moves.hit_count(id)
		return start_bridge(a,"H26")
	return true

func mechanical(a, dt: float) -> bool:
	var id: String = a.move
	if not arms.kit: return false
	var tip: bool = a.beat in Moves.reviewed[id].get("tips",[])
	var window: bool = a.age >= a.impact-.035 and a.age-dt <= a.impact+.075
	arms.step(a,a.age*a.rate,dt,a.beat,tip and window)
	return tip

func hold_pose(a) -> bool:
	if not post and arms.take != "I31": return false
	post = false
	var still: bool = a.body.grounded and a.body._move_intent.is_zero_approx() and not a.pending and not a.rhythm.charging
	if not still or a.threat() > .15 or a.move or a.object_action or a.health.busy() or a.tether:
		if arms.take == "I31": arms.clear()
		return false
	if arms.take != "I31":
		if not begin_iron(a,"I31"): return false
		Clip.play(a.body.hero,"I31",a.forward)
		a.stance = true
	return true
