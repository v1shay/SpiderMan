extends RefCounted
## S05's four independent tracks run on the body clip's source clock.
const Hitbox = preload("res://combat/hitbox.gd")
const Harness = preload("res://arm_harness.gd")

# High left and low right lead I02. A retracting claw should never
# spend the second pair's hit.
const DIAGONALS := [[0,3],[1,2]]

var kit: Harness
var equipped: Node3D
var generation := -1
var suit := -1
var take := ""
var tips := PackedVector3Array()
var last_age := 0.
var landed := -1

func ready(arena: Node, id: String) -> bool:
	var harness := arena.body.get("harness") as Harness
	return harness != null and is_instance_valid(harness.hero) and harness.hero == arena.body.hero \
		and harness.strike_ready() and Harness.IRON.has_animation(Harness.STYLES[harness.selected]+" "+id)

func begin(arena: Node, id: String) -> bool:
	clear()
	if not ready(arena,id): return false
	kit = arena.body.get("harness") as Harness
	equipped = kit.arms
	generation = kit.generation
	suit = kit.hero.index
	take = id
	tips = kit.sample_iron(take,0.)
	return true

func clear() -> void:
	if is_instance_valid(kit) and kit.arms == equipped: kit.end_strike()
	equipped = null
	kit = null
	take = ""
	tips.clear()
	last_age = 0.
	landed = -1

func valid(arena: Node) -> bool:
	return is_instance_valid(kit) and arena.body.get("harness") == kit and kit.generation == generation \
		and kit.hero == arena.body.hero and is_instance_valid(kit.hero) and kit.hero.index == suit \
		and kit.arms == equipped and kit.strike_ready() and kit.striking and kit.arms.is_visible_in_tree()

func step(arena: Node, age: float, dt: float, beat: int, active: bool, on_hit := Callable()) -> void:
	if not valid(arena):
		clear()
		return
	var previous := tips
	var advancing := age > last_age and dt > 0.
	last_age = age
	# A frozen body can still move. Reattach the pose and discard that
	# displacement so unfreezing can't sweep a tip through an opponent.
	tips = kit.sample_iron(take,age)
	if not advancing or not active or arena.contact or landed == beat or take == "I31": return
	for dummy in arena.targets:
		if not is_instance_valid(dummy) or dummy.dead or (arena.victim and dummy != arena.victim): continue
		var motion: Vector3 = dummy.global_position-dummy.previous
		for i in tips.size():
			if take == "I02" and (beat not in [0,1] or i not in DIAGONALS[beat]): continue
			var part := Hitbox.sweep(dummy.rig,previous[i]+motion,tips[i],.12)
			if part < 0 or not arena._ray(arena.body.global_position+Vector3.UP,Hitbox.point).is_empty(): continue
			landed = beat
			if on_hit.is_valid(): on_hit.call(dummy,part,Hitbox.point)
			else: arena._land(dummy,part,Hitbox.point)
			return
