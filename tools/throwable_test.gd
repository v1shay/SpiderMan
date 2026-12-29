extends "res://../tools/combat_test.gd"
## Physics fixture with the exported wrist rig, live Henry and actual F pickup.
const Objects = preload("res://combat/throwables.gd")

class Stream extends RefCounted:
	var pinned
	var moved := 0
	func pin(mesh): pinned = mesh
	func unpin(mesh):
		assert(mesh == pinned)
		pinned = null
	func remember_moved(mesh,_id):
		moved += 1
		unpin(mesh)

class Body extends CharacterBody3D:
	var hero
	var street
	var anchor := {}
	var combat_dodging := false
	var camera := Camera3D.new()

class Arena extends Node3D:
	enum Web { NONE, LINE, PULLING, FLYING }
	const SITE := Vector3(-3174.,56.82,-3344.)
	const RETICLE := Vector2(.5,.45)
	const WEB_SPEED := 125.
	const HOLD_MS := 220
	var active := true
	var targets := []
	var body := Body.new()
	var rhythm := Rhythm.new()
	var inputs := preload("res://combat/intent.gd").new()
	var melee_web := preload("res://combat/melee_web.gd").new()
	var combat_time := 1.
	var web := Web.NONE
	var pending := 0
	var move := ""
	var freeze := 0.
	var sweep_target
	var reel_queued := false
	var tether
	var strand := self
	var health := self
	var line := PackedVector3Array()
	var taps := 0
	var snapshots := 0
	var poses := []
	var hits := []
	func blocked(): return false
	func busy(): return false
	func can_reconnect(): return false
	func _can_attack(): return not body.street.carrying()
	func _snapshot_web(): snapshots += 1
	func _object_tap(): taps += 1
	func object_pose(what): poses.append(what)
	func object_impact(who,at,impulse,damage,zone): hits.append([who,at,impulse,damage,zone])
	func prepare_surface(a,b): line = PackedVector3Array([a,b])
	func clear_visual(): line.clear()
	func _ray(a,b): return body.street.hit(a,b)

# The exported city textures can't be preloaded by editor-only suites.
# Compile the exact carry methods without mounting any city assets.
func _street():
	var source := FileAccess.get_file_as_string("res://street.gd")
	var script := GDScript.new()
	script.source_code = """extends Node3D
const INSPECT_LAYER := 8
var stream
var semantics := {}
var _interactions
var _ray := PhysicsRayQueryParameters3D.new()
"""+source.substr(source.find("var _carried:"),source.find("var _reflection_meshes:")-source.find("var _carried:")) \
		+source.substr(source.find("func borrow_prop("),source.find("func update_carried_object(")-source.find("func borrow_prop(")) \
		+source.substr(source.find("func hit("),source.find("func ground(")-source.find("func hit("))
	check(script.reload() == OK,"street carry code compiles")
	var city = script.new()
	city.stream = Stream.new()
	return city

var roof: Arena
var items: Objects
var dt: float

func run() -> void:
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		dt = 1./hz
		roof = Arena.new()
		root.add_child(roof)
		roof.add_child(roof.body)
		roof.body.position = roof.SITE
		roof.body.add_child(roof.body.camera)
		roof.body.camera.position = Vector3.UP*1.42
		roof.body.hero = Striker.new(load(ProjectSettings.globalize_path("res://").path_join("../tools/fixtures/striker.scn")))
		roof.body.add_child(roof.body.hero)
		roof.body.street = _street()
		roof.add_child(roof.body.street)
		var deck := _box(roof.SITE+Vector3.DOWN*.25,Vector3(30.,.5,30.))
		await physics_frame
		items = Objects.new()
		items.setup(roof)
		items.enter()
		await physics_frame
		check(items.loose.size() == 3,"two supported rocks and a carryable crate")
		_rock()
		await _throws()
		await _rifle()
		await _carry()
		items.clear()
		deck.free()
		await physics_frame
		items.enter()
		check(items.loose.is_empty(),"missing deck cannot spawn unsupported props")
		roof.free()
		await _training()
		print("Throwable checks at ",hz," Hz, cumulative failures ",failures)
	quit(1 if failures else 0)

func _aim(at: Vector3) -> void:
	_point(roof.body.camera,at)

func _point(camera: Camera3D,at: Vector3) -> void:
	camera.look_at(at)
	var ray := camera.project_ray_normal(camera.get_viewport().get_visible_rect().size*Arena.RETICLE)
	camera.rotate_object_local(Vector3.RIGHT,-acos(clampf(ray.dot(-camera.global_basis.z),-1.,1.)))

func _step(seconds: float) -> void:
	for i in roundi(seconds/dt):
		roof.rhythm.tick(dt)
		items.step(dt)
		items.draw()

func _press(at: Vector3) -> void:
	roof.rhythm.shot = 0.
	_aim(at)
	_step(dt)
	check(items._glow.visible and items.prompt().begins_with("Hold T"),"highlight before T")
	check(items.handle_press(),"highlight claims T")

func _hold(at: Vector3) -> void:
	_press(at)
	items._started -= 220
	_step(dt)
	check(items.phase == Objects.Phase.CAST,"220 ms commits")

func _rock() -> void:
	var rock := items.loose[0]
	var start := rock.mesh.global_transform
	var surface := rock.mesh.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
	for i in points.size():
		check(points[i].dot(normals[i]) > 0.,"stone faces point out")
	roof.body.position.x += 14.
	_aim(rock.center())
	_step(dt)
	check(not items._glow.visible and not items.handle_press(),"outside 12 m reach")
	roof.body.position = roof.SITE
	_press(rock.center())
	check(items.handle_release(items._started+219) and roof.taps == 1 and not items.active,"219 ms yields one normal T")
	_hold(rock.center())
	_step(.2)
	check(items.phase == Objects.Phase.REEL and not rock.body.collision_layer and not roof.line.is_empty(),"web pulls physical rock")
	items.cancel()
	check(rock.body.collision_layer != 0 and rock.mesh.global_transform == start and roof.line.is_empty(),"cancel restores mesh and collision")
	_step(dt)
	check(roof.rhythm.shot > 0. and not items.handle_press(),"manual cooldown survives cancel")
	roof.rhythm.shot = 0.
	_step(dt)
	roof.web = Arena.Web.LINE
	check(not items.handle_press(),"body tether priority")
	roof.web = Arena.Web.NONE
	roof.pending = KEY_T
	check(not items.handle_press(),"second T queues reel")
	roof.pending = 0
	roof.inputs.push(KEY_R,0,1.)
	roof.inputs.push(KEY_R,0,1.)
	check(not items.handle_press(),"manual sweep priority")
	roof.inputs.clear()
	roof.body.anchor = {"held":true}
	roof.body.hero.web_left = true
	_hold(rock.center())
	check(not items.left,"swing retains its wrist")
	roof.body.anchor = {}
	_step(.5)
	roof.body.hero.index += 1
	_step(dt)
	check(not items.active and roof.line.is_empty() and rock.mesh.global_transform == start,"suit change ends hold")
	roof.body.hero.index -= 1

func _henry(at: Vector3) -> Henchman:
	var who := Henchman.new()
	roof.add_child(who)
	who.setup(at,false)
	who.rotation.y = PI
	who.actor.advance(0.)
	who.actor.pause()
	roof.targets.append(who)
	return who

func _throws() -> void:
	var target := _henry(roof.SITE+Vector3.BACK*6.)
	target.disarm()
	var rock := items.loose[0]
	_hold(rock.center())
	_step(.15)
	_aim(target.chest())
	items.handle_release()
	var aim := items._aim
	_aim(roof.SITE+Vector3.LEFT*5.)
	_step(Objects.CATCH-.18)
	check(items.phase == Objects.Phase.REEL and items._aim == aim,"early release waits for catch and locks 3D aim")
	_step(.06)
	check(items.phase == Objects.Phase.WINDUP,"frame 12 catch starts requested throw")
	_step(Objects.RELEASE-.065)
	check(items.phase == Objects.Phase.WINDUP,"no release before throw frame 8")
	_step(.06)
	check(items.phase == Objects.Phase.FLIGHT and roof.line.is_empty(),"frame 8 releases projectile")
	_step(.25)
	check(items.phase == Objects.Phase.FOLLOW and items.active,"fast impact keeps follow-through")
	_step(.3)
	check(roof.hits.size() == 1 and roof.hits[0][0] == target and not items.active,"turned shot hits once")
	var second := items.loose[1]
	_hold(second.center())
	_step(Objects.CATCH+.06)
	check(items.phase == Objects.Phase.HOLD,"hold after catch")
	_aim(target.chest())
	items.handle_release()
	var wall := _box(roof.SITE+Vector3.BACK*3.+Vector3.UP*1.5,Vector3(4.,3.,.035))
	await physics_frame
	_step(1.)
	check(roof.hits.size() == 1 and second.body.collision_layer != 0 and second.center().z < wall.position.z,"thin cover intercepts swept throw")
	wall.free()
	await physics_frame
	_hold(second.center())
	_step(.2)
	var blocker := _box((second.center()+items._wrist())*.5,Vector3.ONE*.65)
	await physics_frame
	_step(dt)
	check(not items.active and roof.line.is_empty() and second.body.collision_layer != 0,"broken pull returns object")
	blocker.free()
	await physics_frame
	_hold(second.center())
	_step(.5)
	_aim(target.chest())
	items.handle_release()
	_step(.31)
	for i in roundi(.35/dt):
		target.previous = target.position
		target.position.x += dt*.6
		_step(dt)
	_step(.6)
	check(roof.hits.size() == 2,"moving Henry can intercept")
	target.previous = target.position
	items.enter()
	await physics_frame
	_hold(items.loose[0].center())
	_step(.5)
	_aim(roof.SITE+Vector3(28.,12.,0.))
	items.handle_release()
	_step(2.6)
	check(roof.hits.size() == 2 and not items.active and items.loose[0].body.collision_layer != 0,"edge miss expires without damage")

func _rifle() -> void:
	var gunner := _henry(roof.SITE+Vector3(5.,0.,1.))
	var squad := preload("res://combat/squad.gd").new()
	roof.add_child(squad)
	squad.set_process(false)
	squad.beam = MeshInstance3D.new()
	squad.add_child(squad.beam)
	gunner.squad = squad
	for state in ["aim","reload","lock"]:
		gunner.reset()
		gunner.gun = state
		gunner.gun_time = .31
		gunner.strike = "Rifle butt"
		squad.shooter = gunner
		squad.brawler = gunner
		gunner.actor.play("fight/Reload" if state == "reload" else "fight/Raise")
		gunner.actor.seek(.31,true)
		gunner.actor.pause()
		_step(dt)
		_aim(gunner.core())
		_step(dt)
		check(not items._glow.visible and not items.handle_press(),"body aim leaves weapon alone")
		var gun := gunner.rifle
		var grip := gun.global_transform
		var muzzle := gunner.muzzle()
		_hold(muzzle)
		if state == "aim":
			var shield := _box((items._wrist()+muzzle)*.5,Vector3(.06,3.,3.))
			await physics_frame
			_step(.2)
			check(gunner.armed and gun.visible and not items.active,"blocked cast leaves gun in hand")
			shield.free()
			await physics_frame
			_hold(muzzle)
		if state == "lock":
			check(gunner.disarm(),"automatic interrupt wins race")
			_step(.2)
			check(not items.active and items.loose.size() == 3,"no duplicate weapon after simultaneous disarm")
			break
		_step(.12)
		check(not gunner.armed and not gun.visible and gunner.gun == "" and gunner.strike == "" and not squad.shooter and not squad.brawler,"disarm interrupts "+state)
		check(items._item and items._item.home == grip and not gunner.disarm(),"one live grip transfer")
		_step(.4)
		_aim(roof.targets[0].chest())
		var before := roof.hits.size()
		items.handle_release()
		_step(1.)
		check(roof.hits.size() == before+1 and roof.hits[-1][0] == roof.targets[0],"rifle hits second enemy")
		check(gunner._choose(2.) != "Rifle butt","unarmed attack choice")

func _carry() -> void:
	var city = roof.body.street
	items.enter()
	await physics_frame
	var crate := items.loose[2]
	roof.body.position = crate.center()+Vector3(-2.,-.36,0.)
	_aim(crate.center())
	var report: String = city.interact(roof.body.camera,roof.body.position)
	check(report.begins_with("Carrying") and not items.handle_press(),"F-held crate unavailable to T")
	city.step_carry(1.)
	items.enter()
	check(items.loose.size() == 3 and items.loose.has(crate),"no duplicate when reentering with F")
	city.interact(roof.body.camera,roof.body.position)
	city.step_carry(1.)
	await physics_frame
	check(not city.carrying() and crate.body.collision_layer == 1 and not city.stream.moved,"set down restores arena ownership")
	_hold(crate.center())
	_step(.5)
	check(items.active and not city.nearby_prop(roof.body.camera,roof.body.position),"T excludes F")
	_aim(roof.targets[0].chest())
	var before := roof.hits.size()
	items.handle_release()
	_step(1.2)
	check(roof.hits.size() == before+1 and roof.hits[-1][3] > roof.hits[0][3],"crate lands a heavier single impact")
	_hold(items.loose[1].center())
	_step(.2)
	items.clear()
	check(roof.line.is_empty() and not items.active,"leave mid-pull")
	await physics_frame
	roof.body.position = roof.SITE
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = Vector3.ONE*.58
	mesh.position = roof.SITE+Vector3(-2.,.32,-2.)
	roof.add_child(mesh)
	var solid := _box(mesh.position,mesh.mesh.size)
	solid.reparent(mesh)
	solid.set_meta("semantic_kind","loose_crate")
	await physics_frame
	_aim(mesh.position)
	roof.rhythm.shot = 0.
	_step(dt)
	check(not items._glow.visible and not items.handle_press(),"fixed prop rejected")
	solid.set_meta("carry_mesh",mesh)
	var start := mesh.transform
	_hold(mesh.position)
	_step(.2)
	check(city.stream.pinned == mesh and not solid.collision_layer and mesh.transform != start,"borrow original streamed crate")
	items.cancel()
	check(not city.stream.pinned and solid.collision_layer == 1 and mesh.transform == start,"cancel restores pin, collider and transform")
	_hold(mesh.position)
	_step(.2)
	mesh.free()
	_step(dt)
	check(not city.stream.pinned and not items.active and roof.line.is_empty(),"retired tile leaves no ghost")

func _t(training,down: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_T
	key.pressed = down
	training.handle(key)

func _training() -> void:
	var training = _link_roof()
	if not training: return
	var deck := _box(training.SITE+Vector3.DOWN*.25,Vector3(30.,.5,30.))
	var hero = training.body.hero
	var camera: Camera3D = training.body.camera
	camera.position = Vector3.UP*1.45
	var who: Partner = training.targets[0]
	who.position = training.SITE+Vector3.BACK*6.
	who.disarm()
	await physics_frame
	var objects: Objects = training.throwables
	objects.enter()
	await physics_frame
	var rock := objects.loose[0]
	for combo in ["tap","T-T","T-R","throw"]:
		training.cancel()
		training.rhythm.shot = 0.
		_point(camera,rock.center())
		training._physics_process(dt)
		objects.draw()
		_t(training,true)
		check(objects.provisional,"real T enters provisional hold")
		match combo:
			"tap":
				_t(training,false)
				check(training.pending == KEY_T and not training.holding,"quick release queues one shot")
			"T-T":
				_t(training,true)
				check(training.reel_queued and training.pending == KEY_T,"second T resumes normal reel")
			"T-R":
				_press_r(training,60)
				check(training.strike_after_cast and training.pending == KEY_T,"R during provisional T queues branch")
			"throw":
				objects._started -= 220
				for i in roundi(.7/dt):
					training._physics_process(dt)
					objects.draw()
				check(objects.phase == Objects.Phase.HOLD and training.object_action == "Object hold" and is_equal_approx(hero.player.speed_scale,Objects.RATE),"live wrist reaches authored hold")
				_point(camera,who.chest())
				_t(training,false)
				for i in roundi(1.2/dt):
					training._physics_process(dt)
					objects.draw()
				check(who.hits == 1 and training.total > 0 and not training.object_action and training.strand.segment.is_empty(),"real T throw lands once and releases pose")
	training.leave()
	check(objects.loose.is_empty(),"leave releases all encounter props")
	deck.free()
	training.free()
