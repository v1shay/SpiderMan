extends RefCounted
## A landed restraint outlives the striking wrist. Keep the other end on
## the exact surface that was in sight, even for inspection-only rocks.
const Target = preload("res://combat/target.gd")
const WALL := "Wall restraint"
const FLOOR := "Floor restraint"
const OBJECT := "Object restraint"
const KINDS := [WALL,FLOOR,OBJECT]
const PROP_RANGE := 2.25

var anchor: Dictionary
var line
var patch: MeshInstance3D
var origin: Vector3

static func _prop_ray(arena, from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from,to,1 | arena.throwables.INSPECT,[arena.body.get_rid()])
	return arena.get_world_3d().direct_space_state.intersect_ray(query)

static func find(arena, who: Node, technique: String, direction: Vector3) -> Dictionary:
	var hit := {}
	match technique:
		WALL:
			var start: Vector3 = who.chest()
			hit = arena._ray(start,start+direction*1.25)
			if not hit or absf(hit.normal.y) >= .3 or hit.normal.dot(direction) > -.6: return {}
			# Keep the splat visible beside the torso if the same wall extends
			# that far. A corner or a narrow post keeps the original contact.
			var side: Vector3 = hit.normal.cross(Vector3.UP)*.55
			var edge: Dictionary = arena._ray(start,hit.position+side-hit.normal*.06)
			if edge and edge.rid == hit.rid and edge.normal.dot(hit.normal) > .96: hit = edge
		FLOOR:
			var feet: Vector3 = who.global_position
			# Offset the splat so the line stays visible outside his stance.
			var spot := feet+direction.cross(Vector3.UP)*.62
			hit = arena._ray(spot+Vector3.UP*.35,spot-Vector3.UP*.32)
			if not hit or hit.normal.y < .8: return {}
			var below: Dictionary = arena._ray(feet+Vector3.UP*.3,feet-Vector3.UP*.32)
			if not below or below.rid != hit.rid: return {}
		OBJECT:
			var nearest := PROP_RANGE
			for item in arena.throwables.loose:
				if not is_instance_valid(item.body) or not item.body.collision_layer or not item.mesh.is_visible_in_tree(): continue
				var distance: float = who.core().distance_to(item.center())
				if distance >= nearest: continue
				var prop := _prop_ray(arena,who.core(),item.center())
				if prop and prop.collider == item.body:
					hit = prop
					nearest = distance
			if not hit: return {}
			hit.pose = hit.collider.global_transform
		_: return {}
	hit.kind = technique
	return hit if intact(arena,who,hit) else {}

static func intact(arena, who: Node, hit: Dictionary) -> bool:
	if not is_instance_valid(hit.collider): return false
	var tip: Vector3 = hit.position+hit.normal*.035
	var start: Vector3 = who.core()
	if start.distance_to(tip) > PROP_RANGE+.25: return false
	var inside: Vector3 = hit.position-hit.normal*.04
	var support: Dictionary
	if hit.kind == OBJECT:
		if not hit.collider.is_visible_in_tree() or not hit.collider.collision_layer: return false
		if not hit.collider.global_transform.is_equal_approx(hit.pose): return false
		support = _prop_ray(arena,tip,inside)
		if _prop_ray(arena,start,tip): return false
	else:
		support = arena._ray(tip,inside)
		if arena._ray(start,tip): return false
	return not support.is_empty() and support.rid == hit.rid and support.position.distance_to(hit.position) < .025

func bind(arena, who: Node, hit: Dictionary) -> void:
	anchor = hit
	origin = who.global_position
	who.restrain(hit.kind == FLOOR,self)
	line = arena.rescue_strand()
	patch = Target.new_patch(true)
	line.add_child(patch)
	var normal: Vector3 = hit.normal
	var basis := Basis.looking_at(-normal,Vector3.BACK if absf(normal.y) > .9 else Vector3.UP)
	var size := .68 if hit.kind == OBJECT else 1.35
	patch.global_transform = Transform3D(basis.scaled_local(Vector3(size,size,.12)),hit.position+normal*.025)
	draw(who)

func draw(who: Node) -> void:
	line.prepare_surface(who.core(),anchor.position+anchor.normal*.035)

func release(who) -> void:
	if is_instance_valid(who): who.release_restraint(self)
	patch.hide()
	line.clear_visual()
	line.queue_free()
