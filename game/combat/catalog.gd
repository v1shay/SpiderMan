extends RefCounted
## A standalone source belongs to one tier, even when it has several cuts.
## The fitted clip and its measurements live and die with the suit library.
const Moves = preload("res://combat/moves.gd")
const STANDING := [
	["Body one-two", "Cross jab", "Front thrust", "Straight", "Snap kick", "Short hook", "High snap",
		"Long cross", "Rolling chop", "Turning palm", "Inside crescent", "Flash punch", "Gut hook",
		"Quick lead", "Lead snap", "Low jab", "Toe strike", "Outside crescent", "Body check",
		"Skimming hook", "Reel catch"],
	["Drive hook", "Armada", "Power hook", "Side kick", "Roundhouse", "High hammer", "Split kicks",
		"Turning crescent", "High kick", "Cartwheel kick", "Compass kick", "Heel thrust",
		"Kick and palm", "Scissor pair", "Push kick", "Drop kick", "Wire drive"],
	["Flurry", "Double spin", "Triple wheel", "Palm slam", "Turning heel", "Overhead heel",
		"Drop hammer", "Ground hammer", "Wheel pair", "Reverse compass", "Power roundhouse",
		"Intercept", "Flying kick", "Floor wheel", "Descending cross", "Inverted pair"],
]
const ADDITIONAL := [
	["Cross", "Jab", "Hook", "Body hook", "Double hook", "Uppercut", "Falling palm", "Floor press",
		"Vaulting fist", "Diving fist"],
	["Drive", "Haymaker", "Rising blow", "Flip kick", "Leg sweep", "Plunge", "Spring kick",
		"Swing kick", "Rake and return", "Swinging fist"],
	["Sweep", "Windmill", "Rising kick", "Leaping uppercut", "Axe kick", "Double palm",
		"Somersault heel", "Anvil", "Dive and kick", "Wire boots"],
]
# Offer the short cuts alongside their source in the standing rotation.
const OPENERS := [["Cross", "Jab"], ["Drive", "Haymaker"], []]
const CONTEXT := {
	"behind": ["Body one-two", "Low jab", "Straight", "Turning palm", "Falling palm", "Body check",
		"Drive hook", "Body hook", "Roundhouse", "Rake and return", "Swinging fist", "Flurry",
		"Windmill", "Haymaker", "Skimming hook", "Wire drive"],
	"side": ["Cross jab", "Short hook", "Hook", "Rolling chop", "Body check", "Scissor pair", "Roundhouse",
		"Body hook", "Side kick", "Turning palm", "Rake and return", "Wheel pair", "Cartwheel kick",
		"Windmill", "Floor wheel", "Skimming hook"],
	"above": ["Axe kick", "Falling palm", "Dive and kick", "Swing kick", "Plunge", "Double palm", "Palm slam",
		"Descending cross", "Anvil", "Diving fist"],
	"below": ["Rising blow", "High snap", "Vaulting fist", "Rising kick", "Uppercut", "Spring kick",
		"Somersault heel", "Leaping uppercut", "Inverted pair"],
	"swing": ["Swing kick", "Intercept", "High snap", "Falling palm", "Wire boots", "Swinging fist",
		"Flying kick", "Spring kick", "Dive and kick", "Descending cross", "Somersault heel",
		"Wire drive"],
	"juggle": ["Rising blow", "Flip kick", "High snap", "Vaulting fist", "Rising kick", "Inverted pair",
		"Rake and return", "Spring kick", "Somersault heel", "Dive and kick"],
	"catch": ["Cross jab", "Straight", "Jab", "Falling palm", "Body check", "Reel catch", "Body one-two",
		"Drive", "Push kick", "Rolling chop", "Plunge", "Drive hook", "Haymaker", "Power hook",
		"Double palm", "Anvil"],
	"down": ["Sweep", "Double palm", "Floor press", "Falling palm", "Diving fist", "Wire boots",
		"Leg sweep", "Plunge", "Palm slam", "Anvil"],
	"pull": ["Cross jab", "Low jab", "Turning palm", "Body check", "Reel catch", "Body one-two", "Drive",
		"Body hook", "Rolling chop", "Flurry", "Haymaker", "Palm slam", "Floor wheel", "Skimming hook",
		"Wire drive"],
	"up": ["Cross jab", "Uppercut", "Rising blow", "High snap", "Vaulting fist", "Reel catch", "Drive hook",
		"Rising kick", "Rake and return", "Spring kick", "Swinging fist", "Flurry", "Leaping uppercut",
		"Inverted pair", "Somersault heel"],
	"hook": ["Body one-two", "Hook", "Body hook", "Short hook", "Rolling chop", "Body check", "Skimming hook",
		"Double hook", "Power hook", "Cartwheel kick", "Turning palm", "Rake and return", "Reel catch",
		"Double spin", "Haymaker", "Inverted pair", "Floor wheel", "Wire drive"],
	"back": ["Split kicks", "Push kick", "Sweep", "Rolling chop", "Falling palm", "Body check",
		"Kick and palm", "Side kick", "Leg sweep", "Roundhouse", "Plunge", "Wire boots", "Triple wheel",
		"Windmill", "Floor wheel", "Descending cross", "Dive and kick"],
}
# A directed air move or a live tether explicitly requests a technique.
# Its contacts depend on the situation, independently of standalone weight.
const TECHNIQUES := {
	"zip": [
		["Split kicks", "Intercept", "Swing kick", "Turning palm", "Wire boots", "Swinging fist"],
		["Scissor pair", "Swing kick", "Flying kick", "Spring kick", "Wire drive", "Wire boots"],
		["Wheel pair", "Intercept", "Flying kick", "Dive and kick", "Wire drive", "Wire boots"],
	],
	"rise": [["Spring kick", "Wire boots", "Drop kick"]],
	"rise_low": [["Sweep", "Leg sweep", "Floor press"]],
	"rise_high": [["Vaulting fist", "Rising blow", "Rising kick"]],
	"dive": [["Double palm", "Plunge", "Floor press"]],
	"throw": [["Reel catch", "Turning palm", "Skimming hook"]],
	"slam": [["Plunge", "Double palm", "Palm slam"]],
	"airzip": [["Wire drive", "Wire boots", "Swinging fist"]],
}
static var _homes := {}
static var _rows := {}

static func _static_init() -> void:
	for level in STANDING.size():
		for move in STANDING[level] + ADDITIONAL[level]:
			_homes[move] = level
	for group in CONTEXT:
		var rows := [[], [], []]
		for move in CONTEXT[group]:
			rows[home(move)].append(move)
		_rows[group] = rows

static func home(move: String) -> int:
	return _homes.get(move, -1)

static func family(group: String) -> String:
	return "ground" if group in ["close", "mid", "far"] else group

static func options(group: String, level: int) -> Array:
	if level < 0 or level >= STANDING.size(): return []
	if family(group) == "ground": return STANDING[level]
	if TECHNIQUES.has(group):
		var rows: Array = TECHNIQUES[group]
		return rows[0 if rows.size() == 1 else level]
	return _rows[group][level] if _rows.has(group) else []

static func candidates(group: String, level: int) -> Array:
	var row := options(group, level)
	if family(group) == "ground" and not row.is_empty(): return row + OPENERS[level]
	return row

static func matches_intent(group: String, fitted: Dictionary) -> bool:
	var hand: bool = fitted.contacts[0].limb.ends_with("Hand")
	match group:
		"up": return fitted.reaction == "launch"
		"hook": return hand and fitted.reaction != "launch"
		"back": return not hand and fitted.reaction == "down"
	return false

const LIMBS := ["LeftHand", "RightHand", "LeftFoot", "RightFoot"]
const STEP := 1./30.
const FLOOR_MOVES := ["Ground hammer", "Reverse compass", "Floor wheel", "Cartwheel kick"]

static func _endpoint(hero: Node, clip: Animation, at: float, inward: float) -> Dictionary:
	var labels := LIMBS + ["Hips"]
	var pose := Moves.sample(hero, clip, labels, at)
	var near := Moves.sample(hero, clip, labels, at+inward)
	var positions := {}
	var velocities := {}
	var plant := ""
	var slowest := INF
	for limb in LIMBS:
		var point: Vector3 = pose[limb].origin
		var velocity: Vector3 = (near[limb].origin-point)/inward
		positions[limb] = point
		velocities[limb] = velocity
		if limb.ends_with("Foot") and point.y <= .2 and velocity.length_squared() < slowest:
			plant = limb
			slowest = velocity.length_squared()
	var facing: Vector3 = pose.Hips.basis.z.slide(Vector3.UP).normalized()
	var next: Vector3 = near.Hips.basis.z.slide(Vector3.UP).normalized()
	return {"positions": positions, "velocities": velocities, "plant": plant,
		"hip": pose.Hips.origin, "facing": facing,
		"angular_velocity": facing.signed_angle_to(next, Vector3.UP)/inward}

static func profile(hero: Node, move: String, mirrored: bool) -> Dictionary:
	if home(move) < 0 and move not in Moves.SPECIAL_ATTACKS: return {}
	var clip: Animation = hero.prepared.get_animation(Moves.prepare(hero, move, mirrored))
	if clip.has_meta("strike_profile"): return clip.get_meta("strike_profile")
	for label in LIMBS + ["Hips", "LeftForeArm", "RightForeArm", "LeftLeg", "RightLeg"]:
		if hero.bone(label) < 0: return {}
	var entry := _endpoint(hero, clip, 0., STEP)
	var exit_pose := _endpoint(hero, clip, clip.length, -STEP)
	var contacts := []
	for beat in Moves.hit_count(move):
		var at := Moves.impact_time(move, beat)
		var limb := Moves.limb_of(move, mirrored, beat)
		var tip := Moves.tip(hero, clip, limb, at)
		contacts.append({"at": at, "limb": limb, "tip": tip, "reach": tip.z})
	var data := {"entry": entry, "exit": exit_pose, "mirrored": mirrored,
		"displacement": exit_pose.hip-entry.hip, "contacts": contacts,
		"reaction": Moves.TAKES[move][10], "requires_floor": move in FLOOR_MOVES,
		"recovery": Vector2(contacts[-1].at, clip.length)}
	clip.set_meta("strike_profile", data)
	return data

# Compare both fitted poses in the incoming attack's local frame.
static func join_cost(previous: Dictionary, next: Dictionary, turn: Basis) -> Vector3:
	var a: Dictionary = previous.exit
	var b: Dictionary = next.entry
	var plant := int(a.plant != b.plant)
	var travel: Vector3 = (turn * previous.displacement).slide(Vector3.UP)
	var reverse := int(travel.dot(next.displacement) < 0.)
	var distance := 0.
	for limb in LIMBS:
		var outgoing: Vector3 = turn * a.positions[limb]
		distance += outgoing.distance_squared_to(b.positions[limb])
	return Vector3(plant, reverse, distance)
