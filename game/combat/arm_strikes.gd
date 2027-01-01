extends RefCounted
const Hitbox = preload("res://combat/hitbox.gd")
const Moves = preload("res://combat/moves.gd")
const Rotation = preload("res://combat/rotation.gd")
const PATTERNS := ["Arm cross", "Arm smash"]
var next_pattern := 0
# Two legacy reservations and seven Iron starts. Every fourth eligible
# start stays open for ordinary strikes and crowd transfers.
const PATTERN_SLOTS := [2,5]
const IRON_SLOTS := [1,3,6,7,9,10,11]
var slot := 0
var due := false
var tips := PackedVector3Array()

# Capture the exact kit. Pending HTTP loads must never take over a live sweep.
var kit
var generation := -1
var suit := -1
var raised := 0.
var control := 0.

static func eligible(group: String, level: int, gap: float, loaded: bool, grounded: bool) -> bool:
	return loaded and grounded and group == "close" and level >= 2 and gap <= 1.75

# Called only for accepted, equipped starts. A deferred slot stays due.
func reserve() -> String:
	if not due:
		slot = slot%12+1
		due = slot in PATTERN_SLOTS or slot in IRON_SLOTS
	return PATTERNS[next_pattern] if due else ""

func commit_pattern(bank: Rotation) -> void:
	if not due: return
	bank.record_external(PATTERNS[next_pattern])
	next_pattern = (next_pattern+1)%PATTERNS.size()
	due = false

func choose(bank: Rotation) -> String:
	var move := reserve()
	if not move or (not bank.recent.is_empty() and bank.recent[-1] == Moves.source_id(move)): return ""
	commit_pattern(bank)
	return move

func valid(body) -> bool:
	return is_instance_valid(kit) and body.get("harness") == kit and generation == kit.generation \
		and kit.hero == body.hero and suit == body.hero.index and kit.strike_ready() and kit.striking \
		and kit.arms.is_visible_in_tree()

func bind(harness) -> void:
	kit = harness
	generation = kit.generation
	suit = kit.hero.index

func clear() -> void:
	if is_instance_valid(kit): kit.end_strike()
	kit = null
	tips.clear()
	raised = 0.
	control = 0.

func display(harness, lift: float, gripping: bool, dt: float) -> void:
	if not kit:
		if (not gripping and lift <= 0.) or not harness or not harness.strike_ready(): return
		bind(harness)
	if gripping and raised < 1.:
		raised = move_toward(raised,1.,dt/.05)
	else:
		control = move_toward(control,1. if gripping else 0.,dt/.08)
		if control == 0.: raised = maxf(lift,move_toward(raised,0.,dt/.14))
	if control > 0.: kit.sample_strike("Control",control)
	elif raised > 0.: kit.sample_strike("Raise",raised)
	else: clear()

func start(harness, move: String) -> void:
	raised = 0.
	control = 0.
	bind(harness)
	tips = kit.sample_strike(move,0.)

func _sample_attack(arena) -> void:
	var age: float = arena.age
	var impact: float = arena.impact
	# A normalized half phase is the peak of each fitted clip.
	var phase: float = .5*age/impact if age <= impact else .5+.5*(age-impact)/(arena.duration-impact)
	tips = kit.sample_strike(arena.move,phase)

# The hero can jump during hitstop. Reattach the frozen pose without
# advancing its clock or sweeping across the distance travelled.
func hold(arena) -> void:
	if arena.move in PATTERNS: _sample_attack(arena)
	elif control > 0.: kit.sample_strike("Control",control)
	elif raised > 0.: kit.sample_strike("Raise",raised)

func step(arena, dt: float) -> void:
	var age: float = arena.age
	var impact: float = arena.impact
	var previous := tips
	_sample_attack(arena)
	if arena.contact or age < impact-.035 or age-dt > impact+.075: return
	for dummy in arena.targets:
		if dummy.dead: continue
		var motion: Vector3 = dummy.global_position-dummy.previous
		for i in tips.size():
			var part := Hitbox.sweep(dummy.rig,previous[i]+motion,tips[i],.12)
			if part < 0 or not arena._ray(arena.body.global_position+Vector3.UP,Hitbox.point).is_empty(): continue
			arena._land(dummy,part,Hitbox.point)
			return
