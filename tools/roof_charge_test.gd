extends "res://../tools/combat_test.gd"
## Real capsule motion, moving fitted targets, roof support and training signals.
const Charge = preload("res://combat/roof_charge.gd")
const Roof = preload("res://combat/training_roof.gd")
const Contact = preload("res://combat/dash_contact.gd")
var sling_script := GDScript.new()
var hits := 0

func run() -> void:
	sling_script.source_code = FileAccess.get_file_as_string("res://slingshot.gd").replace("WebRig3D", "Node")
	check(sling_script.reload() == OK, "sling compiles with headless strands")
	_edges()
	for hz in [60, 120]:
		Engine.physics_ticks_per_second = hz
		await physics_frame
		var slab := _box(Vector3(-3174., Charge.DECK-1., -3344.), Vector3(120., 2., 120.))
		await physics_frame
		for kind in ["arm", "sling"]:
			for distance: float in [.65, 1.25, 5., 12., 26., 38.]:
				_approach(kind, distance, 1./hz)
			_blocked(kind, 1./hz)
		_aim_and_pins()
		_first_victim()
		slab.free()
		await physics_frame
		var roof = _link_roof()
		check(not Charge.supported(roof.body, roof.SITE), "no floor below the lane")
		roof.free()
	print("Roof charge checks completed with %d moving and stationary hits, %d failures" % [hits, failures])
	quit(1 if failures else 0)

func _edges() -> void:
	var center := Roof.CORNER+Roof.U*Roof.SIZE.x*.5+Roof.V*Roof.SIZE.y*.5
	for axis in [Roof.U, Roof.V, -Roof.U, -Roof.V]:
		var half: float = (Roof.SIZE.x if absf(axis.dot(Roof.U)) > .9 else Roof.SIZE.y)*.5
		var at := Vector3(center.x, Charge.DECK, center.y)
		var outward := Vector3(axis.x, 0., axis.y)
		var travel := Charge.limit(at+outward*(half-3.), outward*12., Roof.over_deck)
		check(absf(travel.length()-2.25) < .01, "margin on rotated edge")
		var near := at+outward*(half-.4)
		check(Charge.limit(near, outward, Roof.over_deck).is_zero_approx(), "no outward boost")
		check(Charge.limit(near, -outward, Roof.over_deck).is_equal_approx(-outward), "free inward recovery")
	check(Contact.clip(Vector3.ZERO,Vector3.BACK,Vector3.BACK,null,0.,.04).is_empty(), "city startup window")
	check(not Contact.clip(Vector3.ZERO,Vector3.BACK,Vector3.BACK,null,0.,.04,0.,.32).is_empty(), "powered sweep from first tick")

func _approach(kind: String, distance: float, dt: float) -> void:
	var roof = _link_roof()
	var body: LinkPlayer = roof.body
	body.add_capsule()
	body.collision_layer = 2
	var charge := body.combat_opening.charge
	var enemy: Partner = roof.targets[0]
	var heading := Vector3(Roof.V.x,0.,Roof.V.y)
	var side := heading.cross(Vector3.UP)
	body.position = roof.SITE-heading*4.+Vector3.UP*(1.1 if kind == "arm" else .015)
	body.look = heading.rotated(Vector3.UP, 1.22)
	enemy.position = roof.SITE+heading*(distance-4.)
	enemy.previous = enemy.position
	body.combat_opening.update(0.,true,4.)
	body.combat_opening.release()
	body.combat_opening.release()
	var label := "%s %.2fm %dHz" % [kind, distance, roundi(1./dt)]
	check(charge.available() and charge.acquire.call() == enemy, label+" broad aim after web assists")
	body.dash_started.emit()
	charge.begin(body,kind,enemy,1.)
	var peak := 0.
	var descending := false
	for tick in 240:
		body.dash_tick = Vector2(charge.age,charge.age+dt)
		var segment := charge.advance(body,dt)
		peak = maxf(peak,body.position.y-Charge.DECK)
		enemy.previous = enemy.position
		if distance >= 5.: enemy.position += side*dt*3.5
		if not segment.is_empty():
			descending = segment.end.y < segment.start.y
			body.dash_segment.emit(1,segment.start,segment.end,segment.from_age,segment.to_age)
			roof._resolve_dash_segments()
		if not charge.kind or charge.age >= charge.duration: break
	check(roof.chain == 1 and roof.freeze > 0. and enemy.last_damage > 0, label+" once with impact")
	if roof.chain == 1: hits += 1
	check(roof.caption.begins_with("SLINGSHOT" if kind == "sling" else "ARM DASH"), label+" caption")
	check((enemy.position-body.position).dot(heading) > 0., label+" in front")
	check(not charge.kind and body.horizontal(body.velocity).is_zero_approx(), label+" no carry")
	if distance <= 5.: check(peak > 2. and descending, label+" descending slam")
	if distance >= 12.: check(peak < 1.6, label+" low rush")
	check(charge.available(), label+" next launch ready")
	roof.free()

func _blocked(kind: String, dt: float) -> void:
	var roof = _link_roof()
	var body: LinkPlayer = roof.body
	body.collision_layer = 2
	body.add_capsule()
	body.position.y += .02
	var charge := body.combat_opening.charge
	var enemy: Partner = roof.targets[0]
	enemy.position = roof.SITE+Vector3.BACK*9.
	enemy.previous = enemy.position
	charge.begin(body,kind,enemy,1.)
	var wall := _box(roof.SITE+Vector3(0.,2.,4.),Vector3(5.,7.,.2))
	check(charge.acquire.call() == null, "cover excludes aim")
	for tick in 120:
		body.dash_tick = Vector2(charge.age,charge.age+dt)
		var segment := charge.advance(body,dt)
		if not segment.is_empty():
			body.dash_segment.emit(1, segment.start, segment.end, segment.from_age, segment.to_age)
			roof._resolve_dash_segments()
		if charge.age >= charge.duration: break
	check(body.position.z < roof.SITE.z+3.7 and roof.total == 0, "wall stops travel and damage")
	wall.free()
	charge.begin(body,kind,enemy,1.)
	body.dash_segment.emit(2,body.position,enemy.position,body.dash_tick.x,body.dash_tick.y)
	body.dash_discarded.emit()
	roof._resolve_dash_segments()
	check(not charge.kind and not roof.total, "interruption discards pending hit")
	body.paused = true
	check(not charge.available(), "menu blocks launch")
	roof.free()

func _aim_and_pins() -> void:
	var roof = _link_roof()
	var body: LinkPlayer = roof.body
	var enemy: Partner = roof.targets[0]
	body.look = Vector3.BACK
	var sling = sling_script.new()
	check(sling.acquire_roof(body,enemy) and sling.pins.size() == 2 and sling.pins_visible(body), "two actual roof pins")
	var wall := _box(roof.SITE+Vector3(.9,1.,2.),Vector3(.1,4.,8.))
	check(not sling.pins_visible(body), "new obstruction invalidates a held pin")
	check(sling.acquire_roof(body,enemy) and sling.pins.size() == 1 and sling.pins_visible(body), "one exposed anchor")
	wall.free()
	sling.reset()
	check(not sling.combat_only and sling.pins.is_empty(), "retract pins")
	check(sling.launch_velocity(Vector3.BACK,1.) == Vector3(0.,27.,66.), "unchanged city launch")
	enemy.position = roof.SITE+Vector3(1.25,0.,.1)
	_add_partner(roof, roof.SITE+Vector3.BACK*20.)
	check(roof._charge_target() == roof.targets[1], "favor aligned distant opponent")
	roof.targets[1].dead = true
	check(roof._charge_target() == enemy, "wide fallback")
	roof.free()


func _first_victim() -> void:
	var roof = _link_roof()
	var body: LinkPlayer = roof.body
	var near: Partner = roof.targets[0]
	_add_partner(roof,roof.SITE+Vector3.BACK*1.95)
	var far: Partner = roof.targets[1]
	body.combat_opening.charge.begin(body,"sling",far,0.)
	var start := body.position
	body.position += Vector3.BACK*2.
	body.dash_tick = Vector2(0.,.04)
	body.dash_segment.emit(17,start,body.position,0.,.04)
	roof._resolve_dash_segments()
	check(near.last_damage == roundi(30.*Hitbox.SCALE[near.last_zone]) and far.last_damage == 0, "first exposed body only, minimum Y damage")
	check(body.position.z < near.position.z, "high-speed contact clips travel")
	check(Contact.strike(near,1,Vector3.BACK,start,"arm") == 42, "arm has separate stale key")
	check(Contact.strike(near,1,Vector3.BACK,start,"sling",1.) == 50, "full sling power")
	roof.free()
