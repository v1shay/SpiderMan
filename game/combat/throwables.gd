extends RefCounted
## One provisional T, one wrist and at most one object in motion. Idle props
## use their own static colliders. Only a committed pull disables a collider.
const Hitbox = preload("res://combat/hitbox.gd")
const Roof = preload("res://combat/training_roof.gd")
const MeleeWeb = preload("res://combat/melee_web.gd")
const REACH := 12.
const INSPECT := 8
const GRAVITY := Vector3.DOWN*17.
const RATE := preload("res://combat/rhythm.gd").COMBAT_RATE
const CATCH := 12./30./RATE
const RELEASE := 8./30./RATE
const FINISH := 18./30./RATE
enum Phase { IDLE, PRESS, CAST, REEL, HOLD, WINDUP, FLIGHT, FOLLOW }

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
	get: return phase != Phase.IDLE and (phase != Phase.FLIGHT or _posing)
var provisional: bool:
	get: return phase == Phase.PRESS
var phase := Phase.IDLE
var _item: Item
var _hover: Item
var markers := PackedVector3Array()
var _glow: MeshInstance3D
var _started := 0
var _age := 0.
var _aim := Vector3.INF
var _velocity := Vector3.ZERO
var _posing := false
var _borrowed := false
var _fresh_gun := false
var _sweep := PhysicsShapeQueryParameters3D.new()
var _samples := PackedVector3Array()
var _suit := -1
var _reach := 0.

func setup(owner) -> void:
	arena = owner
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
		arena.object_pose("clear")

func cancel() -> void:
	markers.clear()
	_hover = null
	_glow.hide()
	if phase == Phase.IDLE: return
	if phase in [Phase.CAST,Phase.REEL,Phase.HOLD,Phase.WINDUP]: arena.strand.clear_visual()
	if phase in [Phase.REEL,Phase.HOLD,Phase.WINDUP,Phase.FLIGHT]: _restore()
	phase = Phase.IDLE
	_item = null
	_aim = Vector3.INF
	_clear_pose()

func _restore() -> void:
	# A newly disarmed weapon has no original resting surface. Drop it
	# under the grip on interruption, never leave a collider in midair.
	if _fresh_gun:
		_fresh_gun = false
		if not is_instance_valid(_item.mesh) or not _land(_item.home*_item.mesh.get_aabb().get_center()):
			_remove(_item)
			return
	if is_instance_valid(_item.mesh) and _item.mesh.is_inside_tree():
		_item.mesh.global_transform = _item.home
		_item.mesh.force_update_transform()
	if is_instance_valid(_item.body): _item.body.collision_layer = _item.layer
	if _borrowed: arena.body.street.return_prop()
	_borrowed = false

func _ready() -> bool:
	return arena.active and not arena.blocked() and arena._can_attack() and not arena.health.busy() \
		and arena.web == arena.Web.NONE and not arena.pending and not arena.move and not arena.tether \
		and not arena.can_reconnect() and not arena.reel_queued and not arena.sweep_target \
		and not arena.rhythm.charging and arena.rhythm.shot <= 0. \
		and not arena.melee_web.kind and not arena.body.combat_dodging and not arena.freeze \
		and not (arena.combat_time-arena.inputs.last <= 1.15 and arena.inputs.suffix([KEY_R,KEY_R]))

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

func _wrist() -> Vector3:
	var hero = arena.body.hero
	return hero.wrist_position(left) + arena.body.global_position-hero.global_position

func _linked(item: Item) -> bool:
	if not is_instance_valid(item.mesh) or not item.mesh.is_visible_in_tree() or item.mesh.is_queued_for_deletion(): return false
	if item.body == null:
		if not is_instance_valid(item.gunner) or item.gunner not in arena.targets or item.gunner.dead or not item.gunner.armed: return false
	elif not is_instance_valid(item.body) or not item.body.collision_layer: return false
	if not MeleeWeb._available(arena,left): return false
	var delta := item.center()-_wrist()
	if delta.length() > REACH: return false
	var hit := _ray_end(_wrist(),delta,1.)
	return not hit or hit.collider == item.body

func _pick() -> Item:
	if not _ready(): return null
	var ray := _reticle()
	var eye := ray[0]
	var view := ray[1]
	var depth := REACH+eye.distance_to(arena.body.global_position)+1.
	var hit := _ray_end(eye,view,depth)
	var best: Item
	if hit:
		depth = eye.distance_to(hit.position)
		best = _prop(hit.collider as StaticBody3D)
	# Test the actual rifle in grip space. A forearm or torso closer to
	# the reticle than its exposed surface still owns an ordinary T.
	for who in arena.targets:
		if who.dead: continue
		if who.get("armed") and who.rifle.is_visible_in_tree():
			var gun: MeshInstance3D = who.rifle
			var entry = gun.get_aabb().grow(.025).intersects_segment(gun.to_local(eye),gun.to_local(eye+view*depth))
			if entry != null:
				depth = eye.distance_to(gun.to_global(entry))
				best = Item.new(gun,null,"Rifle")
				best.gunner = who
	if not best: return null
	for who in arena.targets:
		if not who.dead and Hitbox.sweep(who.rig,eye,eye+view*depth,.005) >= 0: return null
	for hand in [true,false]:
		left = hand
		if _linked(best): return best
	return null

func handle_press() -> bool:
	if phase != Phase.IDLE: return active
	var candidate := _pick()
	if not candidate or not _hover or _hover.mesh != candidate.mesh: return false
	_item = candidate
	_hover = candidate
	arena._snapshot_web()
	_started = Time.get_ticks_msec()
	_suit = arena.body.hero.index
	phase = Phase.PRESS
	return true

func tap(now := Time.get_ticks_msec()) -> void:
	if not provisional: return
	if now-_started >= arena.HOLD_MS:
		_commit()
		return
	cancel()
	arena._object_tap()

func handle_release(now := Time.get_ticks_msec()) -> bool:
	if not active: return false
	if provisional:
		if now-_started < arena.HOLD_MS:
			tap(now)
			return true
		_commit()
	if phase in [Phase.CAST,Phase.REEL,Phase.HOLD,Phase.WINDUP] and not _aim.is_finite():
		_aim = _aim_point()
		if phase == Phase.HOLD: _windup()
	return true

func _commit() -> void:
	if not _ready() or not _linked(_item):
		cancel()
		return
	phase = Phase.CAST
	_age = 0.
	_hover = null
	_glow.hide()
	_reach = maxf(.065,_wrist().distance_to(_item.center())/arena.WEB_SPEED)
	arena.rhythm.shot = arena.rhythm.SHOT_WAIT
	_posing = true
	arena.object_pose("pull")

func _grip() -> Vector3:
	var camera: Camera3D = arena.body.camera
	var grip := _wrist()-camera.global_basis.z*(.20+_item.size().length()*.45)
	var extent := (_item.mesh.global_transform*_item.mesh.get_aabb()).size.y*.5
	grip.y = maxf(grip.y,arena.body.global_position.y+extent+.06)
	return grip

func _catch() -> void:
	var box := BoxShape3D.new()
	box.size = (_item.size()-.012*Vector3.ONE).max(Vector3.ONE*.04)
	_sweep.shape = box
	_sweep.transform = Transform3D(_item.mesh.global_basis.orthonormalized(),_item.center())
	var ignore: Array[RID] = [arena.body.get_rid()]
	if _item.body: ignore.append(_item.body.get_rid())
	_sweep.exclude = ignore
	if _blocked(_item.center(),_grip()) < 1.:
		cancel()
		return
	if not _item.body:
		var gun := _item.mesh
		var owner := _item.gunner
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

func _windup() -> void:
	phase = Phase.WINDUP
	_age = 0.
	arena.object_pose("throw")

func _throw() -> void:
	arena.strand.clear_visual()
	var delta := _aim-_item.center()
	var speed := 21. if _item.kind in ["Crate","Planter"] else 29.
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
	if _age >= FINISH: _clear_pose()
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
		var impulse := _velocity.normalized()*power+Vector3.UP*(power*.24)
		_finish_at(from.lerp(end,best))
		arena.object_impact(victim,at,impulse,roundi(power*2.),zone)
	elif limit < 1.: _finish_at(end)
	elif _age > 2.25 or end.y < arena.SITE.y-5.: cancel()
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
	for i in range(loose.size()-1,-1,-1):
		var entry := loose[i]
		if not is_instance_valid(entry.mesh) or not is_instance_valid(entry.body) or (is_instance_valid(entry.gunner) and entry.gunner.armed):
			if _item == entry: cancel()
			_remove(entry)
	markers.clear()
	if phase == Phase.IDLE:
		_hover = _pick()
		if not _hover and _ready():
			# Only mark reachable loose items with a clear camera view.
			var eye: Vector3 = arena.body.camera.global_position
			for entry in loose:
				var at := entry.center()
				if not entry.body.collision_layer or arena.body.camera.is_position_behind(at): continue
				if at.distance_squared_to(arena.body.global_position) > REACH*REACH: continue
				var hit := _ray_end(eye,at-eye,1.)
				if not hit or hit.collider == entry.body:
					markers.append(at + Vector3.UP*(entry.size().y*.5+.16))
		return
	if phase == Phase.FOLLOW:
		_age += dt
		if _age >= FINISH or _suit != arena.body.hero.index: cancel()
		return
	if _suit != arena.body.hero.index or not is_instance_valid(_item.mesh) or not _item.mesh.is_visible_in_tree() \
			or (phase >= Phase.REEL and not is_instance_valid(_item.body)):
		cancel()
		return
	_age += dt
	match phase:
		Phase.PRESS:
			if Time.get_ticks_msec()-_started >= arena.HOLD_MS: _commit()
		Phase.CAST:
			if not _linked(_item): cancel()
			elif _age >= _reach: _catch()
		Phase.REEL,Phase.HOLD,Phase.WINDUP:
			var from := _item.center()
			var grip := _grip()
			var end := from.lerp(grip,dt/maxf(dt,CATCH-_age+dt)) if phase == Phase.REEL else grip
			if not MeleeWeb._available(arena,left) or arena._ray(_wrist(),from) or _blocked(from,end) < 1.:
				cancel()
				return
			_item.mesh.global_position += end-from
			if phase == Phase.WINDUP and _age >= RELEASE: _throw()
			elif phase == Phase.REEL and _age >= CATCH:
				phase = Phase.HOLD
				arena.object_pose("hold")
				if _aim.is_finite(): _windup()
		Phase.FLIGHT: _flight(dt)

func draw() -> void:
	_glow.visible = _hover != null and is_instance_valid(_hover.mesh) and _hover.mesh.is_visible_in_tree()
	if _glow.visible:
		_glow.mesh = _hover.mesh.mesh
		_glow.global_transform = _hover.mesh.global_transform
	if phase in [Phase.CAST,Phase.REEL,Phase.HOLD,Phase.WINDUP] and is_instance_valid(_item.mesh):
		var wrist: Vector3 = arena.body.hero.wrist_position(left)
		var tip := _item.center()
		if phase == Phase.CAST: tip = wrist.lerp(tip,clampf(_age/_reach,.02,1.))
		arena.strand.prepare_surface(wrist,tip)

func prompt() -> String:
	if phase in [Phase.CAST,Phase.REEL,Phase.HOLD,Phase.WINDUP]:
		return "Aim, then release T to throw" if not _aim.is_finite() else ""
	if _hover: return "Hold T to pull "+_hover.kind.to_lower()
	return ""
