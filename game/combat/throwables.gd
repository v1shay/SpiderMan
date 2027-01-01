extends RefCounted
## One F acquires a real prop. Wield and the two-handed heave
## keep their recovery independently of the projectile's swept flight.
const Wield = preload("res://combat/wield.gd")
const Moves = preload("res://combat/moves.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const Roof = preload("res://combat/training_roof.gd")
const MeleeWeb = preload("res://combat/melee_web.gd")
const REACH := 12.
const INSPECT := 8
const GRAVITY := Vector3.DOWN*17.
const NO_GRIP := -2
const HEAVE := -1
# F03, GS01, F05, F07, G18, F09, P20. One cycle across jumps and landings.
const ROTATION := [0,7,2,5,HEAVE,8,11]
const HEAVE_MOVE := "Web heave"
# P20 holds the raised left hand, draws it back, then snaps it forward.
const ZIP_CATCH := Wield.ZIP_CATCH
const ZIP_RELEASE := Wield.ZIP_RELEASE
enum Phase { IDLE, CAST, REEL, WINDUP, FLIGHT, FOLLOW }

class Item:
	var mesh: MeshInstance3D
	var body: StaticBody3D
	var gunner: Node
	var kind: String
	var home: Transform3D
	var layer: int
	func _init(visual: MeshInstance3D, solid: StaticBody3D, label: String) -> void:
		mesh = visual
		body = solid
		kind = label
	func center() -> Vector3:
		return mesh.to_global(mesh.get_aabb().get_center())
	func size() -> Vector3:
		return mesh.get_aabb().size * mesh.global_basis.get_scale().abs()

var arena
var loose: Array[Item] = []
var left := true
var active: bool:
	get: return phase != Phase.IDLE and not _zip_target and (phase != Phase.FLIGHT or _posing)
var _zip_target: WeakRef
var phase := Phase.IDLE
var _item: Item
var _hover: Item
var _choice := 0
var _displayed: Item
var _displayed_choice := 0
var _displayed_grounded := true
var _next := 0
var _mirror := false
var _take := {}
var _step_seconds := 1./60.
var _nearby := PhysicsShapeQueryParameters3D.new()
var _glow: MeshInstance3D
var _age := 0.
var _aim := Vector3.INF
var _velocity := Vector3.ZERO
var _posing := false
var _borrowed := false
var _fresh_gun := false
var _rounds := 0
var _sweep := PhysicsShapeQueryParameters3D.new()
var _samples := PackedVector3Array()
var _suit := -1
var _reach := 0.
var heave_only := false
var _heaving := false
var _heave_spent := false
var _air_heave := false
var _spread := Vector3.ZERO

func setup(owner) -> void:
	arena = owner
	_nearby.shape = SphereShape3D.new()
	_nearby.shape.radius = REACH+2.
	_nearby.collision_mask = 1 | INSPECT
	_sweep.shape = BoxShape3D.new()
	_sweep.collision_mask = 1 | INSPECT
	_glow = MeshInstance3D.new()
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.albedo_color = Color("66ffec88")
	rim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rim.grow = true
	rim.grow_amount = .009
	rim.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow.material_override = rim
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.hide()
	arena.add_child(_glow)

func enter() -> void:
	clear()
	# Leave the spawn row and its approach open. A vent or a missing tile
	# disqualifies a spot, including when only one corner lacks support.
	var stone := _stone()
	var crate := BoxMesh.new()
	crate.size = Vector3.ONE*.68
	crate.material = _paint(Color("99643c"))
	var count := loose.size()
	for offset in [Vector3(-3.,0.,2.7), Vector3(3.2,0.,3.4), Vector3(4.,0.,-4.),
			Vector3(-5.,0.,-3.), Vector3(.6,0.,5.), Vector3(-6.,0.,1.)]:
		if loose.size() == 3: break
		var box := loose.size()-count == 2
		var resource: Mesh = crate if box else stone
		var extent := resource.get_aabb().size*.5
		var floor_at := _floor(arena.SITE+offset,extent)
		if not floor_at.is_finite() or absf(floor_at.y-arena.SITE.y) > .3: continue
		var at := floor_at + Vector3.UP*(extent.y+.025)
		if not _empty(at,extent*2.): continue
		var entry := _spawn(resource,Transform3D(Basis.IDENTITY,at),"Crate" if box else "Rock")
		if box:
			entry.body.set_meta("carry_from_parent",true)
			entry.body.set_meta("semantic_kind","loose_crate")
			_bands(entry.mesh)

func _paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = .95
	return paint

func _stone() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var rim := [Vector3(-.24,-.05,-.07),Vector3(-.10,.07,-.21),Vector3(.14,-.02,-.19),
		Vector3(.24,.035,.06),Vector3(.08,-.07,.21),Vector3(-.17,.03,.17)]
	for i in rim.size():
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i+1)%rim.size()]
		for p in [b,Vector3(.04,.18,.025),a,a,Vector3(-.04,-.18,0.),b]:
			tool.add_vertex(p)
	tool.generate_normals()
	var mesh := tool.commit()
	mesh.surface_set_material(0,_paint(Color("bdac98")))
	return mesh

func _bands(crate: MeshInstance3D) -> void:
	var trim := BoxMesh.new()
	trim.size = Vector3(.07,.695,.695)
	trim.material = _paint(Color("483733"))
	for x in [-.235,.235]:
		var band := MeshInstance3D.new()
		band.mesh = trim
		band.position.x = x
		crate.add_child(band)

func _spawn(resource: Mesh, at: Transform3D, kind: String) -> Item:
	var mesh := MeshInstance3D.new()
	mesh.mesh = resource
	mesh.name = "Loose"+kind
	mesh.transform = arena.global_transform.affine_inverse()*at
	var body := StaticBody3D.new()
	body.set_meta("arena_prop",true)
	body.collision_layer = 1 if kind == "Crate" else INSPECT
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = resource.get_aabb().size
	collider.position = resource.get_aabb().get_center()
	body.add_child(collider)
	mesh.add_child(body)
	arena.add_child(mesh)
	var item := Item.new(mesh,body,kind)
	loose.append(item)
	return item

func clear() -> void:
	cancel()
	for item in loose.duplicate():
		# A crate under F stays with its owner across rematches. Count it
		# against the same cap on re-entry until it has been set down.
		if is_instance_valid(item.mesh) and item.mesh == arena.body.street.get("_carried"): continue
		_remove(item)

func _remove(item: Item) -> void:
	loose.erase(item)
	if is_instance_valid(item.body): item.body.collision_layer = 0
	if is_instance_valid(item.mesh):
		item.mesh.hide()
		item.mesh.queue_free()

func _clear_pose() -> void:
	if _posing:
		_posing = false
		arena.object_pose("")

func _clear_lines() -> void:
	arena.strand.clear_visual()
	if _heaving:
		arena._auto_strand(0).clear_visual()
		if _air_heave: arena.body.combat_float = 0.

func cancel() -> void:
	_hover = null
	_displayed = null
	_glow.hide()
	if phase == Phase.IDLE: return
	if phase in [Phase.CAST,Phase.REEL,Phase.WINDUP]: _clear_lines()
	if phase in [Phase.REEL,Phase.WINDUP,Phase.FLIGHT]: _restore()
	phase = Phase.IDLE
	_zip_target = null
	_item = null
	_aim = Vector3.INF
	_clear_pose()

func _restore() -> void:
	# A newly disarmed weapon has no original resting surface. Drop it
	# under the grip on interruption, never leave a collider in midair.
	if _fresh_gun:
		_fresh_gun = false
		var owner := _item.gunner
		if is_instance_valid(owner) and owner.armed:
			_remove(_item)
			return
		if not _drop_rifle():
			# A floor may have streamed out or the fight moved to an edge.
			if is_instance_valid(owner):
				owner.armed = true
				owner.rounds = _rounds
				owner.rifle.show()
			_remove(_item)
			return
	if is_instance_valid(_item.mesh) and _item.mesh.is_inside_tree():
		_item.mesh.global_transform = _item.home
		_item.mesh.force_update_transform()
	if is_instance_valid(_item.body): _item.body.collision_layer = _item.layer
	if _borrowed: arena.body.street.return_prop()
	_borrowed = false

func _drop_rifle() -> bool:
	if not is_instance_valid(_item.mesh): return false
	var start := _item.home*_item.mesh.get_aabb().get_center()
	for origin in [start,arena.body.global_position+Vector3.UP]:
		for offset in [Vector3.ZERO,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			if _land(origin+offset): return true
	return false

func _ready() -> bool:
	return arena.active and not arena.blocked() and arena._can_attack() and not arena.health.busy() \
		and arena.web == arena.Web.NONE and not arena.pending and not arena.move and not arena.tether \
		and not arena.can_reconnect() and not arena.reel_queued and not arena.sweep_target \
		and not arena.rhythm.charging and not arena.finish.pending and not arena.air.grip \
		and not arena.melee_web.kind and not arena.body.combat_dodging and not arena.freeze

func _ray_end(eye: Vector3, view: Vector3, distance: float) -> Dictionary:
	return arena.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(eye,eye+view*distance,1|INSPECT,[arena.body.get_rid()]))

func _reticle() -> PackedVector3Array:
	var camera: Camera3D = arena.body.camera
	var pixel: Vector2 = camera.get_viewport().get_visible_rect().size*arena.RETICLE
	return PackedVector3Array([camera.project_ray_origin(pixel),camera.project_ray_normal(pixel)])

func _prop(body: StaticBody3D) -> Item:
	if not body or not body.collision_layer: return null
	for item in loose:
		if item.body == body: return item
	if body.get_meta("semantic_kind","") not in ["loose_crate","movable_planter"]: return null
	var mesh := body.get_parent() as MeshInstance3D
	if not mesh or not mesh.mesh or not mesh.is_visible_in_tree(): return null
	if not body.has_meta("carry_from_parent") and (not body.has_meta("carry_mesh") or body.get_meta("carry_mesh") != mesh): return null
	if not arena.body.street.has_method("borrow_prop"): return null
	return Item.new(mesh,body,"Crate" if body.get_meta("semantic_kind") == "loose_crate" else "Planter")

func _wrist(hand := left) -> Vector3:
	var hero = arena.body.hero
	return hero.wrist_position(hand) + arena.body.global_position-hero.global_position

func _visible(item: Item) -> bool:
	return is_instance_valid(item.mesh) and item.mesh.is_visible_in_tree() and not item.mesh.is_queued_for_deletion()

func _screen_distance(at: Vector3) -> float:
	var camera: Camera3D = arena.body.camera
	if camera.is_position_behind(at): return INF
	var uv := camera.unproject_position(at)/camera.get_viewport().get_visible_rect().size
	if not Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv): return INF
	return uv.distance_to(arena.RETICLE)

func _exposed(item: Item) -> bool:
	var camera: Camera3D = arena.body.camera
	var eye := camera.get_camera_transform().origin
	if _visible_point(eye,item.center(),item): return true
	# An enemy's forearm often covers the grip but leaves the barrel exposed.
	return not item.body and _visible_point(eye,item.gunner.muzzle(),item)

func _visible_point(eye: Vector3, to: Vector3, item: Item) -> bool:
	var hit := _ray_end(eye,to-eye,1.)
	if hit and hit.collider != item.body: return false
	if not item.body:
		# Stop at the near surface so the gunner's hand behind the grip
		# doesn't occlude the weapon it is holding.
		var gun := item.mesh
		var entry = gun.get_aabb().intersects_segment(gun.to_local(eye),gun.to_local(to))
		if entry != null: to = gun.to_global(entry)
	for who in arena.targets:
		if not who.dead and Hitbox.sweep(who.rig,eye,to,.005) >= 0: return false
	return true

func _linked(item: Item, hand := left, paired := false) -> bool:
	if not _visible(item): return false
	if not item.body:
		if not is_instance_valid(item.gunner) or item.gunner not in arena.targets or item.gunner.dead \
				or not item.gunner.armed or item.gunner.rifle != item.mesh: return false
	elif not is_instance_valid(item.body) or not item.body.collision_layer or item.body.is_queued_for_deletion(): return false
	elif item not in loose:
		var current := _prop(item.body)
		if not current or current.mesh != item.mesh or current.kind != item.kind: return false
	if paired:
		# The fitted crouch takes both hands below the standing wrist
		# cutoff. Check actual ownership, reach and cover for each line.
		if not arena.body.anchor.is_empty() or arena.body.hero.bone("LeftHand") < 0 \
				or arena.body.hero.bone("RightHand") < 0: return false
		var other := _wrist(not hand)
		if other.distance_squared_to(item.center()) > REACH*REACH: return false
		var obstruction := _ray_end(other,item.center()-other,1.)
		if obstruction and obstruction.collider != item.body: return false
	elif not MeleeWeb._available(arena,hand): return false
	var wrist := _wrist(hand)
	var delta := item.center()-wrist
	if delta.length_squared() > REACH*REACH: return false
	var hit := _ray_end(wrist,delta,1.)
	if hit and hit.collider != item.body: return false
	# Use the same oriented volume on selection, reel and flight.
	_sweep.shape.size = (item.size()-.012*Vector3.ONE).max(Vector3.ONE*.04)
	_sweep.transform = Transform3D(item.mesh.global_basis.orthonormalized(),item.center())
	var ignore: Array[RID] = [arena.body.get_rid()]
	if item.body: ignore.append(item.body.get_rid())
	_sweep.exclude = ignore
	return _blocked(item.center(),wrist) >= 1.

func _candidates() -> Array[Item]:
	var found: Array[Item] = loose.duplicate()
	for who in arena.targets:
		if who.dead or not who.get("armed") or not who.rifle.is_visible_in_tree(): continue
		var weapon := Item.new(who.rifle,null,"Rifle")
		weapon.gunner = who
		found.append(weapon)
	_nearby.transform.origin = arena.body.global_position+Vector3.UP
	var space: PhysicsDirectSpaceState3D = arena.get_world_3d().direct_space_state
	for result in space.intersect_shape(_nearby,48):
		var solid := result.collider as StaticBody3D
		if not solid or solid.has_meta("arena_prop"): continue
		var prop := _prop(solid)
		if prop: found.append(prop)
	return found

# Only the confirmed kick can start this cast. Keep P20's pose and clock,
# including hitstop. Never steal an F projectile or another gunner's weapon.
func zip_kick(who: Node) -> void:
	if phase != Phase.IDLE or who.dead or not arena.review.lines.connected: return
	var wrist := _wrist(true)
	var candidates: Array[Item] = []
	for prop in loose:
		if _visible(prop) and prop.center().distance_to(wrist) <= REACH:
			candidates.append(prop)
	candidates.sort_custom(func(a,b): return a.center().distance_squared_to(wrist) < b.center().distance_squared_to(wrist))
	if who.armed:
		var weapon := Item.new(who.rifle,null,"Rifle")
		weapon.gunner = who
		candidates.push_front(weapon)
	for item in candidates:
		if not _linked(item,true): continue
		_zip_target = weakref(who)
		_item = item
		_suit = arena.body.hero.index
		_heaving = false
		left = true
		_age = 0.
		_take = {"catch":ZIP_CATCH-arena.age,"release":ZIP_RELEASE-arena.age}
		_reach = wrist.distance_to(item.center())/arena.WEB_SPEED
		phase = Phase.CAST
		return

func step_zip(dt: float) -> void:
	if not _zip_target: return
	var who: Node = _zip_target.get_ref()
	if not who or who != arena.victim or who not in arena.targets or who.dead or who.is_queued_for_deletion() \
			or not who.is_visible_in_tree() or not arena._clear_to(who):
		cancel()
		return
	_age += dt
	_step_grip(dt)

func end_zip() -> void:
	if _zip_target: cancel()

func _air_debris(item: Item) -> bool:
	return not arena.body.grounded and not _heave_spent and item.kind in ["Crate","Rock"] and arena.body.anchor.is_empty()

func _pick_grip(item: Item) -> int:
	# Only G18 needs both hands. If a swing occupies one, use the next
	# quick throw on the free side. Inspecting a prop never advances F.
	var index: int = HEAVE if heave_only else ROTATION[_next]
	if index == HEAVE:
		if (arena.body.grounded or not _heave_spent) and _linked(item,false,true): return HEAVE
		if heave_only: return NO_GRIP
		index = ROTATION[_next+1]
	if _mirror: index ^= 1
	if _linked(item,Wield.is_left(index)): return index
	if _linked(item,not Wield.is_left(index)): return index ^ 1
	return NO_GRIP

func _advance_rotation() -> void:
	if heave_only: return
	if ROTATION[_next] == HEAVE and not _heaving: _next += 1
	_next += 1
	if _next == ROTATION.size():
		_next = 0
		_mirror = not _mirror

func refresh_choice() -> void:
	var previous := _hover
	_hover = null
	if phase != Phase.IDLE or not _ready() or not Wield.count(): return
	var airborne: bool = not arena.body.grounded
	if heave_only and (not airborne or _heave_spent): return
	var best := INF
	var seen := {}
	for item in _candidates():
		if not _visible(item) or seen.has(item.mesh): continue
		seen[item.mesh] = true
		var score := _screen_distance(item.center())
		var debris := _air_debris(item)
		if debris:
			# Keep automatic acquisition even when aiming past a crate at an enemy.
			score = -1. + minf(score,.65)*.24 + .1*item.center().distance_to(arena.body.global_position)/REACH
			if previous and previous.mesh == item.mesh: score -= .015
		else:
			if previous and previous.mesh == item.mesh: score -= .04
			if heave_only or score >= best or not _exposed(item): continue
		if score >= best: continue
		var index := _pick_grip(item)
		if index == NO_GRIP: continue
		if not debris: score += .15*item.center().distance_to(_wrist(Wield.is_left(index)))/REACH
		if score < best:
			best = score
			_hover = item
			_choice = index

func chosen_mesh() -> MeshInstance3D:
	return _hover.mesh if _hover and _visible(_hover) else null

func badge_position() -> Vector3:
	var mesh := chosen_mesh()
	if not mesh: return Vector3.INF
	var box := mesh.global_transform*mesh.get_aabb()
	return box.get_center()+Vector3.UP*box.size.y*.5

func quick_throw() -> bool:
	if phase != Phase.IDLE: return true
	# A jump can precede the first airborne physics selection or draw.
	if _displayed_grounded != arena.body.grounded or (not arena.body.grounded and not _displayed):
		_displayed = null
		refresh_choice()
	# Physics may have chosen a new candidate since the last rendered
	# frame. The displayed mesh and wrist still own this press.
	var candidate := _displayed if _displayed else _hover
	if not candidate: return false
	var index := _displayed_choice if _displayed else _choice
	_displayed = null
	_hover = null
	_glow.hide()
	_heaving = index == HEAVE
	_air_heave = _heaving and not arena.body.grounded
	left = not _heaving and Wield.is_left(index)
	if not _ready() or not _linked(candidate,left,_heaving): return true
	var debris := _air_debris(candidate)
	if _air_heave and _heave_spent: return true
	if not debris and (not is_finite(_screen_distance(candidate.center())) or not _exposed(candidate)): return true
	var heading: Vector3 = (-arena.body.camera.global_basis.z).slide(Vector3.UP).normalized()
	if heading.is_zero_approx(): heading = arena.body.facing
	if _heaving:
		Moves.play(arena.body.hero,HEAVE_MOVE,false,heading)
		_take = {"name":HEAVE_MOVE,"catch":36./30.,"release":Moves.impact_time(HEAVE_MOVE),"end":Moves.TAKES[HEAVE_MOVE][3]}
		# One bounded arc per jump. Traversal integrates gravity and
		# collisions throughout, including the descent after frame 48.
		if _air_heave:
			_heave_spent = true
			arena.body.combat_float = _take.release
			arena.body.velocity.y = 8.3
		var side := Vector3.UP.cross(heading)
		_spread = side*minf(candidate.size().x,candidate.size().z)*.28
		_reach = 4./30.
	else:
		_take = Wield.play(arena.body.hero,index,heading)
		if _take.is_empty(): return true
		_reach = minf(_take.catch*.45,_wrist().distance_to(candidate.center())/arena.WEB_SPEED)
	_advance_rotation()
	_item = candidate
	_suit = arena.body.hero.index
	phase = Phase.CAST
	_age = 0.
	_posing = true
	arena.object_pose(_take.name)
	draw()
	return true

func _catch() -> void:
	if not _item.body:
		var gun := _item.mesh
		var owner := _item.gunner
		_rounds = owner.rounds
		if not owner.disarm():
			cancel()
			return
		_item = _spawn(gun.mesh,gun.global_transform,"Rifle")
		_item.mesh.material_override = gun.material_override
		_item.gunner = owner
		_fresh_gun = true
	elif _item not in loose:
		if not arena.body.street.borrow_prop(_item.mesh):
			cancel()
			return
		_borrowed = true
	_item.home = _item.mesh.global_transform
	_item.layer = _item.body.collision_layer
	_item.body.collision_layer = 0
	phase = Phase.REEL

func _blocked(start: Vector3, end: Vector3) -> float:
	var space: PhysicsDirectSpaceState3D = arena.get_world_3d().direct_space_state
	_sweep.transform.origin = start
	_sweep.motion = Vector3.ZERO
	if not space.intersect_shape(_sweep,1).is_empty(): return 0.
	_sweep.motion = end-start
	var limits := space.cast_motion(_sweep)
	return limits[0] if limits.size() else 0.

func _empty(at: Vector3, size: Vector3) -> bool:
	# Henry's floor capsule has no collision layer. Reserve foot room
	# explicitly before turning a thrown crate back into a solid.
	for who in arena.targets:
		var delta: Vector3 = who.global_position-at
		if absf(delta.y) < size.y*.5+1. and delta.slide(Vector3.UP).length() < .35+maxf(size.x,size.z)*.5:
			return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = BoxShape3D.new()
	query.shape.size = size
	query.transform.origin = at
	query.collision_mask = 1|2|INSPECT
	return arena.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _floor(at: Vector3, extent: Vector3) -> Vector3:
	var height := INF
	for side in [Vector3.ZERO,Vector3(1,0,1),Vector3(-1,0,1),Vector3(1,0,-1),Vector3(-1,0,-1)]:
		var point: Vector3 = at+side*extent
		var hit: Dictionary = arena._ray(point+Vector3.UP*.45,point-Vector3.UP*2.8)
		if not hit or hit.normal.y < .93 or not Roof.over_deck(hit.position): return Vector3.INF
		if is_finite(height) and absf(hit.position.y-height) > .06: return Vector3.INF
		height = hit.position.y
	return Vector3(at.x,height,at.z)

func _aim_point() -> Vector3:
	var ray := _reticle()
	var hit := _ray_end(ray[0],ray[1],34.)
	var end: Vector3 = hit.position if hit else ray[0]+ray[1]*34.
	for who in arena.targets:
		if not who.dead and Hitbox.sweep(who.rig,ray[0],end,.025) >= 0:
			end = Hitbox.point
	return end

func assisted_aim(origin: Vector3, speed: float) -> Vector3:
	var camera: Camera3D = arena.body.camera
	var eye := camera.get_camera_transform().origin
	var best := INF
	var range_m := INF
	var target: Node
	for who in arena.targets:
		if who.dead or not who.is_visible_in_tree(): continue
		var core: Vector3 = who.core()
		var distance := origin.distance_to(core)
		if distance > 24.: continue
		var score := _screen_distance(core)
		if not is_finite(score) or score > best or (is_equal_approx(score,best) and distance >= range_m): continue
		if _ray_end(eye,core-eye,1.) or _ray_end(origin,core-origin,1.): continue
		best = score
		range_m = distance
		target = who
	if not target: return _aim_point()
	return _lead_point(target,origin,speed)

func _lead_point(target: Node, origin: Vector3, speed: float) -> Vector3:
	var velocity: Vector3 = (target.global_position-target.previous)/_step_seconds
	var core: Vector3 = target.core()
	var point := core
	# A second estimate accounts for travel toward or away from the hand.
	for pass_index in 2:
		var travel := origin.distance_to(point)/speed
		var lead := velocity*minf(travel,.65)
		# On long, slow throws favor the leading edge of the target's
		# reach. The total offset remains bounded even during a dash.
		if travel > .65:
			lead += (velocity*(travel-.65)).limit_length(.55)
		point = core+lead.limit_length(2.5)
	return point

func _heave_step() -> void:
	var body = arena.body
	var forward: Vector3 = body.hero.training_heading
	var side := Vector3.UP.cross(forward)
	var shoulder: Vector3 = body.global_position+side*1.5-forward*.75+Vector3.UP*.9
	var from := _item.center()
	var end: Vector3
	if _age < _take.catch:
		# Take up slack on the crouch, then haul the object outside
		# the turning body. Never snap it into a one-handed grip.
		var start := _item.home*_item.mesh.get_aabb().get_center()
		end = start.lerp(shoulder,smoothstep(10./30.,_take.catch,_age))
	else:
		phase = Phase.WINDUP
		var t := clampf(inverse_lerp(_take.catch,_take.release,_age),0.,1.)
		end = shoulder.bezier_interpolate(shoulder+Vector3.UP*2.,
			body.global_position+Vector3.UP*3.2-forward*1.25,
			body.global_position+Vector3.UP*2.15+forward*.95,t)
	if (_air_heave and body.grounded) or not body.anchor.is_empty() or arena._ray(_wrist(false),end-_spread) \
			or arena._ray(_wrist(true),end+_spread) or _blocked(from,end) < 1.:
		cancel()
		return
	_item.mesh.global_position += end-from
	if _age+1e-6 >= _take.release: _throw()

func _throw() -> void:
	_clear_lines()
	var speed := 21. if _heaving or _item.kind in ["Crate","Planter"] else 29.
	if _zip_target:
		var who: Node = _zip_target.get_ref()
		if _ray_end(_item.center(),who.core()-_item.center(),1.):
			cancel()
			return
		_aim = _lead_point(who,_item.center(),speed)
		_zip_target = null
		_age = 0.
	else:
		_aim = assisted_aim(_item.center(),speed)
	var delta := _aim-_item.center()
	var travel := clampf(delta.length()/speed,.025,1.65)
	_velocity = delta/travel-GRAVITY*travel*.5
	# Span stock to muzzle with overlapping spheres. A sideways rifle
	# can clip a moving shoulder even when its middle passes clear.
	_samples = PackedVector3Array([Vector3.ZERO])
	if _item.kind == "Rifle":
		for along in [-.4,-.2,.2,.4]:
			_samples.append(_item.mesh.global_basis.z*_item.mesh.get_aabb().size.z*along)
	phase = Phase.FLIGHT

func _flight(dt: float) -> void:
	var from := _item.center()
	var to := from+(_velocity+GRAVITY*dt*.5)*dt
	_velocity += GRAVITY*dt
	var limit := _blocked(from,to)
	var end := from.lerp(to,limit)
	var best := INF
	var victim: Node
	var zone := -1
	var at := Vector3.ZERO
	var bulky := _item.kind in ["Crate","Planter"]
	var radius := _item.size().y*.48 if bulky else (.12 if _item.kind == "Rifle" else .20)
	for who in arena.targets:
		if who.dead: continue
		var shift: Vector3 = who.global_position-who.previous
		for sample in _samples:
			var a := from+sample+shift
			var b := end+sample+shift*(1.-limit)
			var part := Hitbox.sweep(who.rig,a,b,radius)
			if part < 0: continue
			var t := clampf((Hitbox.point-a).dot(b-a)/maxf(.000001,a.distance_squared_to(b)),0.,1.)
			var offset := shift*(1.-limit*t)
			var point := Hitbox.point-offset
			if t >= best or arena._ray(from,point) or arena._ray(from,who.core()-offset): continue
			best = t
			at = point
			victim = who
			zone = Hitbox.PARTS[part][3]
	if victim:
		var power := 12. if bulky else (7. if _item.kind == "Rifle" else 9.)
		if _heaving: power = Moves.TAKES[HEAVE_MOVE][6]*.5
		var impulse := _velocity.normalized()*power+Vector3.UP*(power*.24)
		_finish_at(from.lerp(end,best))
		arena.object_impact(victim,at,impulse,roundi(power*2.),zone)
	elif limit < 1.: _finish_at(end)
	elif _age > 2.25+(_take.release if _heaving else 0.) or end.y < arena.SITE.y-5.: cancel()
	else: _item.mesh.global_position += end-from

func _land(at: Vector3) -> bool:
	var extent := (_item.mesh.global_transform*_item.mesh.get_aabb()).size*.5
	var floor_at := _floor(at,extent)
	if not floor_at.is_finite(): return false
	var rest := floor_at+Vector3.UP*(extent.y+.025)
	if not _empty(rest,extent*2.): return false
	_item.home = _item.mesh.global_transform
	_item.home.origin += rest-_item.center()
	return true

func _finish_at(at: Vector3) -> void:
	if not _borrowed and _land(at-_velocity.normalized()*.045): _fresh_gun = false
	_restore()
	_item = null
	_aim = Vector3.INF
	phase = Phase.FOLLOW if _posing else Phase.IDLE

func step(dt: float) -> void:
	if dt <= 0.: return
	if arena.body.grounded: _heave_spent = false
	_step_seconds = dt
	for i in range(loose.size()-1,-1,-1):
		var entry := loose[i]
		if not is_instance_valid(entry.mesh) or not is_instance_valid(entry.body) or (is_instance_valid(entry.gunner) and entry.gunner.armed):
			if _item == entry: cancel()
			_remove(entry)
	if phase == Phase.IDLE:
		refresh_choice()
		return
	if _suit != arena.body.hero.index or (_item and (not _visible(_item) or (phase >= Phase.REEL and not is_instance_valid(_item.body)))):
		cancel()
		return
	if _zip_target: return # Training samples the fitted wrist after advancing P20.
	_age += dt
	if _posing:
		arena.body.hero.player.advance(dt)
		if _age+1e-6 >= _take.end: _clear_pose()
	if phase == Phase.FOLLOW:
		if not _posing: phase = Phase.IDLE
		return
	if phase == Phase.FLIGHT: _flight(dt)
	else: _step_grip(dt)

func _step_grip(dt: float) -> void:
	if phase == Phase.CAST:
		if not _linked(_item,left,_heaving):
			cancel()
			return
		if _age < _reach: return
		_catch()
	if phase in [Phase.REEL,Phase.WINDUP]:
		if _heaving:
			_heave_step()
			return
		var from := _item.center()
		var grip := _wrist()
		var end := from.lerp(grip,dt/maxf(dt,_take.catch-_age+dt))
		if not MeleeWeb._available(arena,left) or arena._ray(grip,from) or _blocked(from,end) < 1.:
			cancel()
			return
		_item.mesh.global_position += end-from
		if phase == Phase.REEL and _age+1e-6 >= _take.catch:
			arena.strand.clear_visual()
			phase = Phase.WINDUP
		if _age+1e-6 >= _take.release: _throw()

func draw() -> void:
	if _hover and not _ready(): _hover = null
	_displayed = _hover
	_displayed_choice = _choice
	_displayed_grounded = arena.body.grounded
	_glow.visible = chosen_mesh() != null
	if _glow.visible:
		_glow.mesh = _hover.mesh.mesh
		_glow.global_transform = _hover.mesh.global_transform
	if phase in [Phase.CAST,Phase.REEL] or (_heaving and phase == Phase.WINDUP):
		if not is_instance_valid(_item.mesh): return
		var tip := _item.center()
		if _heaving:
			_draw_line(arena._auto_strand(0),true,tip+_spread)
			tip -= _spread
		_draw_line(arena.strand,left,tip)

func _draw_line(strand, hand: bool, tip: Vector3) -> void:
	var wrist: Vector3 = arena.body.hero.wrist_position(hand)
	if phase == Phase.CAST: tip = wrist.lerp(tip,clampf(_age/maxf(_reach,.001),.02,1.))
	strand.prepare_surface(wrist,tip)

func prompt() -> String:
	if not chosen_mesh(): return ""
	return "F  Web heave" if _choice == HEAVE else "F  Throw"
