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
	var grounded := true
	var combat_float := 0.
	var camera := Camera3D.new()

class Arena extends Node3D:
	enum Web { NONE, LINE, PULLING, FLYING }
	const SITE := Vector3(-3174.,56.82,-3344.)
	const RETICLE := Vector2(.5,.45)
	const WEB_SPEED := 125.
	var active := true
	var targets := []
	var body := Body.new()
	var rhythm := Rhythm.new()
	var inputs := preload("res://combat/intent.gd").new()
	var melee_web := preload("res://combat/melee_web.gd").new()
	var finish := {"pending":null}
	var air := {"grip":null}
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
	var poses := []
	var hits := []
	func blocked(): return false
	func busy(): return false
	func can_reconnect(): return false
	func _can_attack(): return not body.street.carrying()
	func object_pose(what): poses.append(what)
	func object_impact(who,at,impulse,damage,zone): hits.append([who,at,impulse,damage,zone])
	func _auto_strand(_i): return self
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
		await _choices()
		_rotation()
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
		await _zip_kick()
		print("Throwable checks at ",hz," Hz, cumulative failures ",failures)
	quit(1 if failures else 0)

func _aim(at: Vector3) -> void:
	_point(roof.body.camera,at)

func _zip_kick() -> void:
	var deck := _box(Arena.SITE+Vector3.DOWN*.52,Vector3(40.,1.,40.))
	await physics_frame
	for mode in ["rifle","rock","empty","miss","cover","interrupt","lost","wall"]:
		var a = _link_roof()
		a.review_trial = preload("res://combat/review_trial.gd").new("pavitr")
		a.review_trial.index = a.review_trial.ids.find("P20")
		a.review_trial.focused = true
		a.body.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		a.body.add_capsule()
		var who: Partner = a.targets[0]
		who.mobile = mode in ["rifle","wall"]
		if mode in ["rock","empty"]: who.disarm()
		var objects: Objects = a.throwables
		if mode != "empty": objects.enter()
		await physics_frame
		a.body.grounded = false
		a.body.position.y += 1.2
		a.body.velocity.y = -1.
		_press_r(a,70)
		var wall: StaticBody3D
		var cast := false
		var caught := false
		var released := false
		for tick in ceili(4./dt):
			a._physics_process(dt)
			a.body.hero.rotation.y = atan2(a.forward.x,a.forward.z)
			a.review.draw()
			objects.draw()
			if mode == "miss" and who.hits == 1:
				who.position.z = a.SITE.z+7.
				who.previous = who.position
			if objects.phase == Objects.Phase.CAST and not cast:
				cast = true
				check(who.hits == 2 and a.move == "P20","only the landed kick casts")
				check(objects._item.mesh == (objects.loose[0].mesh if mode == "rock" else who.rifle),"P20 reaches for the original mesh")
				check(objects.quick_throw() and not a.object_action,"F cannot start a second throw")
				if mode == "cover":
					wall = _box(objects._wrist().lerp(objects._item.center(),.5),Vector3.ONE*.18)
					await physics_frame
			if objects.phase == Objects.Phase.REEL:
				check(a.strand.segment.size() == 2 and a.strand.segment[1].distance_to(objects._item.center()) < .002,"P20 web follows the load")
			if objects.phase == Objects.Phase.WINDUP and not caught:
				caught = true
				check(absf(a.age-2.) < dt and objects._item.center().distance_to(objects._wrist(true)) < .002,"frame 60 catches on the fitted left wrist")
				if mode == "interrupt": a.interrupt_sequence("outside hit")
				if mode == "lost": who.dead = true
			if objects.phase == Objects.Phase.FLIGHT and not released:
				released = true
				check(absf(a.body.hero.player.current_animation_position-2.2) < dt and a.strand.segment.is_empty(),"frame 66 releases without a pose swap")
				if mode == "wall":
					wall = _box(objects._item.center().lerp(who.core(),.5),Vector3(5.,4.,.035))
					await physics_frame
			if not a.move and not a.pending and objects.phase == Objects.Phase.IDLE: break
		check(cast == (mode not in ["empty","miss"]) and caught == (mode not in ["empty","miss","cover"]),"P20 ownership "+mode)
		check(released == (mode in ["rifle","rock","wall"]),"P20 release "+mode)
		var hit: bool = mode in ["rifle","rock"]
		check(who.hits == (3 if hit else (1 if mode == "miss" else 2)),"P20 contact count "+mode)
		if hit: check(who.last_contact.move == "Object throw","P20 damage comes from projectile contact")
		check(who.armed == (mode in ["miss","cover"]),"P20 disarm "+mode)
		var expected := 0 if mode == "empty" else (4 if mode in ["rifle","wall","interrupt","lost"] else 3)
		check(objects.loose.size() == expected and objects.loose.all(func(prop): return prop.body.collision_layer != 0),"P20 restores exactly one collider per prop "+mode)
		check(not a.move and not a.object_action and objects.phase == Objects.Phase.IDLE and a.strand.segment.is_empty(),"P20 cleanup "+mode)
		if wall: wall.free()
		a.free()
	deck.free()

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
	_aim(at)
	_step(dt)
	check(items._glow.visible and items.prompt() in ["F  Throw","F  Web heave"],"highlight before F")
	check(items.quick_throw() and items.phase == Objects.Phase.CAST,"F starts the cast")
	check(not roof.line.is_empty(),"strand starts on press")

func _until(seconds: float) -> void:
	_step(ceilf((seconds-items._age)/dt)*dt)

func _rock() -> void:
	var rock := items.loose[0]
	var start := rock.mesh.global_transform
	var surface := rock.mesh.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
	for i in points.size():
		check(points[i].dot(normals[i]) > 0.,"stone faces point out")
	roof.body.position.x += 20.
	_aim(rock.center())
	_step(dt)
	check(not items._glow.visible and not items.quick_throw(),"outside 12 m reach")
	roof.body.position = roof.SITE
	_aim(rock.center()+Vector3.RIGHT*.55)
	items.refresh_choice()
	check(items.chosen_mesh() == rock.mesh and items.badge_position().y > rock.center().y,"off-reticle F above rock")
	rock.mesh.hide()
	check(items.quick_throw() and not items.active and not items.chosen_mesh(),"stale F cancels without switching")
	rock.mesh.show()
	roof.web = Arena.Web.LINE
	_step(dt)
	check(not items.quick_throw(),"body tether priority")
	roof.web = Arena.Web.NONE
	roof.pending = KEY_T
	_step(dt)
	check(not items.quick_throw(),"second T queues reel")
	roof.pending = 0
	roof.inputs.push(KEY_R,0,1.)
	roof.inputs.push(KEY_R,0,1.)
	roof.rhythm.shot = .7
	_press(rock.center())
	check(items.quick_throw() and items._item == rock,"one object after repeated F and RR recovery")
	_until(items._reach)
	check(items.phase == Objects.Phase.REEL and not rock.body.collision_layer and not roof.line.is_empty(),"web pulls physical rock")
	items.cancel()
	check(rock.body.collision_layer != 0 and rock.mesh.global_transform == start and roof.line.is_empty(),"cancel restores mesh and collision")
	check(roof.rhythm.shot > .5,"F leaves T cooldown alone")
	roof.inputs.clear()
	roof.body.anchor = {"held":true}
	roof.body.hero.web_left = true
	_aim(rock.center())
	_step(dt)
	check(items.quick_throw() and items.active and not items.left,"swing retains its wrist")
	items.cancel()
	roof.body.anchor = {}
	_press(rock.center())
	_until(items._take.catch)
	check(items._item.center().distance_to(items._wrist()) < .002,"catch at moving wrist")
	roof.body.hero.index += 1
	_step(dt)
	check(not items.active and roof.line.is_empty() and rock.mesh.global_transform == start,"suit change restores object")
	roof.body.hero.index -= 1

func _choices() -> void:
	var rock := items.loose[0]
	var other := items.loose[1]
	var start := other.mesh.global_transform
	other.mesh.global_position = rock.center()+Vector3(.48,0.,.48)
	await physics_frame
	_aim(rock.center())
	_step(dt)
	check(items.chosen_mesh() == rock.mesh,"first of two near props")
	var mid := rock.center().lerp(other.center(),.5)
	_aim(mid.lerp(other.center(),.08))
	_step(dt)
	check(items.chosen_mesh() == rock.mesh,"small camera jitter keeps the badge")
	_aim(other.center())
	items.refresh_choice()
	check(items.chosen_mesh() == other.mesh,"physics has a new candidate before the next draw")
	check(items.quick_throw() and items._item == rock,"F keeps the displayed mesh even if aim moves")
	items.cancel()
	other.mesh.global_transform = start
	var wall := _box(roof.SITE+Vector3(-1.3,.92,1.3),Vector3(2.2,1.84,.12))
	roof.body.camera.position.y = 4.8
	await physics_frame
	_aim(rock.center())
	_step(dt)
	check(items.chosen_mesh() != rock.mesh,"camera alone cannot reach through wrist cover")
	wall.free()
	roof.body.camera.position.y = 1.42
	await physics_frame

func _show_debris(enabled: bool) -> void:
	for prop in items.loose:
		if prop.kind in ["Crate","Rock"]: prop.mesh.visible = enabled

func _rotation() -> void:
	var crate := items.loose[2]
	var planter := items._spawn(crate.mesh.mesh,Transform3D(Basis.IDENTITY,roof.SITE+Vector3(-4.,.37,-4.)),"Planter")
	planter.body.collision_layer = 1
	var seen := {}
	var slowest := 0.
	var previous_source := -1
	for i in Objects.Wield.count():
		# This test isolates the 12 quick grips. Exercise the whole sequence below.
		if Objects.ROTATION[items._next] == Objects.HEAVE: items._next += 1
		roof.body.grounded = i % 2 == 0
		_show_debris(roof.body.grounded)
		var prop := crate if roof.body.grounded else planter
		_press(prop.center())
		var take := items._take
		check(not seen.has(take.name) and take.left == items.left,"unseen take uses its own wrist")
		check(previous_source != items._choice >> 1,"new source before a mirror")
		previous_source = items._choice >> 1
		seen[take.name] = true
		_until(take.catch)
		check(items.phase == Objects.Phase.WINDUP and prop.center().distance_to(items._wrist()) < .002,"prop tracks catch "+take.name)
		_until(take.release)
		slowest = maxf(slowest,items._age)
		check(items.phase == Objects.Phase.FLIGHT and items._age <= .45+dt,"prop released "+take.name)
		items.cancel()
		check(not items.active and prop.body.collision_layer == 1,"interrupt restores prop "+take.name)
	_show_debris(true)
	items._remove(planter)
	roof.body.grounded = true
	print("Wield takes ",seen.size()," slowest release ",slowest," s")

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
	items._next = 0 # Quick-throw timing and obstruction cases.
	var target := _henry(roof.SITE+Vector3.BACK*6.)
	target.disarm()
	var rock := items.loose[0]
	_press(rock.center())
	_aim(target.chest())
	_until(items._take.release-dt)
	check(items.phase == Objects.Phase.WINDUP and roof.line.is_empty(),"caught at the wrist without early release")
	_step(dt)
	check(items.phase == Objects.Phase.FLIGHT and roof.line.is_empty() and items._age <= .45+dt,"automatic release within budget")
	_aim(roof.SITE+Vector3.LEFT*5.)
	_step(.24)
	check(roof.hits.size() == 1 and roof.hits[0][0] == target,"turned shot hits once")
	if items._age < items._take.end: check(items.phase == Objects.Phase.FOLLOW and items.active,"early impact keeps follow-through")
	_until(items._take.end+dt)
	check(not items.active and "hold" not in roof.poses,"full recovery without hold")
	var second := items.loose[1]
	_press(second.center())
	_aim(target.chest())
	_until(items._take.release)
	var wall := _box(roof.SITE+Vector3.BACK*3.+Vector3.UP*1.5,Vector3(4.,3.,.035))
	await physics_frame
	_step(2.)
	check(roof.hits.size() == 1 and second.body.collision_layer != 0 and second.center().z < wall.position.z,"thin cover intercepts swept throw")
	wall.free()
	await physics_frame
	_press(second.center())
	_until(items._reach)
	var blocker := _box((second.center()+items._wrist())*.5,Vector3.ONE*.65)
	await physics_frame
	_step(dt)
	check(not items.active and roof.line.is_empty() and second.body.collision_layer != 0,"broken pull returns object")
	blocker.free()
	await physics_frame
	items.enter()
	await physics_frame
	_press(items.loose[0].center())
	_aim(roof.SITE+Vector3(28.,12.,0.))
	_step(2.6)
	check(roof.hits.size() == 1 and not items.active and items.loose[0].body.collision_layer != 0,"edge miss expires without damage")
	await _aim_matrix(target)

func _aim_matrix(target: Henchman) -> void:
	# Use real release and flight. Reset the same test mesh after each
	# impact so a previous landing never changes the next clear lane.
	var origin := roof.SITE+Vector3(.3,1.35,0.)
	_aim(roof.SITE+Vector3(0.,1.,10.))
	for item in [items.loose[0],items.loose[2]]:
		var home: Transform3D = item.mesh.global_transform
		var stationary_hits := 0
		var lateral_hits := 0
		var late_evasion_hits := 0
		var covered_hits := 0
		var wall := _box(roof.SITE+Vector3(0.,2.,2.),Vector3(9.,4.,.04))
		wall.collision_layer = 0
		await physics_frame
		for mode in ["still","left","right","evade","cover"]:
			for distance in [4.,8.,12.,16.,20.]:
				for offset in [-1.5,-.5,.5,1.5]:
					target.position = roof.SITE+Vector3(offset,0.,distance)
					var speed := -3. if mode == "left" else (3. if mode == "right" else 0.)
					target.previous = target.position-Vector3.RIGHT*speed*dt
					item.mesh.global_transform = home
					check(items._linked(item),"clear release volume")
					items._item = item
					items._catch()
					item.mesh.global_position += origin-item.center()
					items._age = 0.
					var before := roof.hits.size()
					items._throw()
					if mode == "cover": wall.collision_layer = 1
					if mode == "evade": speed = 8.
					for tick in ceili(1.5/dt):
						target.previous = target.position
						target.position.x += speed*dt
						items.step(dt)
						if items.phase != Objects.Phase.FLIGHT: break
					items.cancel()
					wall.collision_layer = 0
					var hits := roof.hits.size()-before
					check(hits <= 1,"single impact per flight")
					match mode:
						"still": stationary_hits += hits
						"left","right": lateral_hits += hits
						"evade": late_evasion_hits += hits
						"cover": covered_hits += hits
		print(item.kind," stationary ",stationary_hits,"/20 lateral ",lateral_hits,"/40 cover ",covered_hits," evasion ",late_evasion_hits)
		check(stationary_hits == 20 and lateral_hits >= 36,"assisted clear lanes")
		check(covered_hits == 0 and late_evasion_hits == 0,"physical misses")
		item.mesh.global_transform = home
		wall.free()
	roof.targets.erase(target)
	check(items.assisted_aim(origin,29.).is_equal_approx(items._aim_point()),"empty view follows aim")
	target.position = roof.SITE+Vector3.BACK*6.
	target.previous = target.position
	roof.targets.append(target)

func _rifle() -> void:
	items._next = 0
	var gunner := _henry(roof.SITE+Vector3(5.,0.,1.))
	var squad := preload("res://combat/squad.gd").new()
	roof.add_child(squad)
	squad.set_process(false)
	squad.beam = MeshInstance3D.new()
	squad.add_child(squad.beam)
	gunner.squad = squad
	for state in ["interrupt","aim","reload","lock"]:
		roof.body.grounded = state != "reload"
		_show_debris(roof.body.grounded)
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
		var gun := gunner.rifle
		var grip := gun.global_transform
		var muzzle := gunner.muzzle()
		if state == "interrupt":
			var screen := _box((roof.body.camera.global_position+muzzle)*.5,Vector3(.08,1.8,1.8))
			await physics_frame
			_aim(muzzle)
			_step(dt)
			check(items.chosen_mesh() != gun and gunner.armed,"covered rifle cannot be selected")
			screen.free()
			await physics_frame
		_press(muzzle)
		check(items._item and items._item.mesh == gun,"exposed rifle selected even with grip behind forearm")
		if not roof.body.grounded:
			check(items._take.release <= .45,"aimed aerial disarm uses the next quick throw")
		if state == "aim":
			var shield := _box((items._wrist()+muzzle)*.5,Vector3(.06,3.,3.))
			await physics_frame
			_step(.2)
			check(gunner.armed and gun.visible and not items.active,"blocked cast leaves gun in hand")
			shield.free()
			await physics_frame
			_press(muzzle)
		if state == "lock":
			check(gunner.disarm(),"automatic interrupt wins race")
			_step(.2)
			check(not items.active and items.loose.size() == 3,"no duplicate weapon after simultaneous disarm")
			break
		_until(items._reach)
		check(not gunner.armed and not gun.visible and gunner.gun == "" and gunner.strike == "" and not squad.shooter and not squad.brawler,"disarm interrupts "+state)
		check(items._item and items._item.home == grip and not gunner.disarm(),"one live grip transfer")
		if state == "interrupt":
			items.cancel()
			check(items.loose.size() == 4 and items.loose[-1].body.collision_layer and not gunner.armed,"interrupted disarm drops one gun")
			continue
		_aim(roof.targets[0].chest())
		var before := roof.hits.size()
		_step(2.)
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
	check(report.begins_with("Carrying") and not items.quick_throw(),"city carry excludes F throws")
	city.step_carry(1.)
	items.enter()
	check(items.loose.size() == 3 and items.loose.has(crate),"no duplicate when reentering with F")
	city.interact(roof.body.camera,roof.body.position)
	city.step_carry(1.)
	await physics_frame
	check(not city.carrying() and crate.body.collision_layer == 1 and not city.stream.moved,"set down restores arena ownership")
	_press(crate.center())
	_until(items._reach)
	check(items.active and not city.nearby_prop(roof.body.camera,roof.body.position),"F throw excludes city carry")
	_aim(roof.targets[0].chest())
	var before := roof.hits.size()
	_step(1.2)
	check(roof.hits.size() == before+1 and roof.hits[-1][3] > roof.hits[0][3],"crate lands a heavier single impact")
	_press(items.loose[1].center())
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
	check(not items._glow.visible and not items.quick_throw(),"fixed prop rejected")
	solid.set_meta("carry_mesh",mesh)
	var start := mesh.transform
	_press(mesh.position)
	_until(items._reach)
	check(city.stream.pinned == mesh and not solid.collision_layer and mesh.transform != start,"borrow original streamed crate")
	items.cancel()
	check(not city.stream.pinned and solid.collision_layer == 1 and mesh.transform == start,"cancel restores pin, collider and transform")
	solid.set_meta("semantic_kind","movable_planter")
	_press(mesh.position)
	check(items._item and items._item.kind == "Planter","movable planter borrows its own mesh")
	_step(.2)
	mesh.free()
	_step(dt)
	check(not city.stream.pinned and not items.active and roof.line.is_empty(),"retired tile leaves no ghost")

func _t(training,down: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_T
	key.pressed = down
	training.handle(key)

func _input_host(training):
	# Use the real input gates, count city fallbacks without loading the city.
	var source := FileAccess.get_file_as_string("res://playtest.gd")
	var script := GDScript.new()
	script.source_code = """extends Node
var training
var full_city := true
var ios_game := false
var ready_for_play := true
var paused := false
var starter
var quick_locker
var _hold_web_locker := false
var _pending_pickup := false
var interactions := 0
func _interact(): interactions += 1
func _set_overlay(_open,_settings): pass
"""+source.substr(source.find("func _input("),source.find("func set_pointer_capture(")-source.find("func _input(")) \
		+source.substr(source.find("func _inspect("),source.find("func _interact(")-source.find("func _inspect("))
	check(script.reload() == OK,"F input route compiles")
	var host = script.new()
	root.add_child(host)
	host.training = training
	return host

func _training() -> void:
	var training = _link_roof()
	if not training: return
	var deck := _box(training.SITE+Vector3.DOWN*.25,Vector3(30.,.5,30.))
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
	var host = _input_host(training)
	var key := InputEventKey.new()
	key.keycode = KEY_F
	key.pressed = true
	InputMap.add_action("inspect_city")
	InputMap.action_add_event("inspect_city",key)
	InputMap.add_action("pause")
	for combo in ["tap","T-T","T-R","stale","throw"]:
		training.cancel()
		training.rhythm.shot = 0.
		_point(camera,rock.center())
		training._physics_process(dt)
		objects.draw()
		check(objects.chosen_mesh() == rock.mesh,"training highlights a rock")
		if combo.begins_with("T") or combo == "tap": _t(training,true)
		check(not objects.active,"T never claims the object")
		match combo:
			"tap":
				_t(training,false)
				check(training.pending == KEY_T and not training.holding,"quick release queues one shot")
			"T-T":
				_t(training,true)
				check(training.reel_queued and training.pending == KEY_T,"second T resumes normal reel")
			"T-R":
				_press_r(training,60)
				check(training.strike_after_cast and training.pending == KEY_T,"R after T queues branch")
			"stale":
				key.echo = true
				host._input(key)
				key.echo = false
				check(not objects.active and not host.interactions,"F echo ignored")
				rock.mesh.hide()
				host._input(key)
				check(not objects.active and not host.interactions,"stale badge consumes F without carry")
				rock.mesh.show()
			"throw":
				host._input(key)
				host._input(key)
				check(objects.active and training.object_action != "" and not host.interactions,"real F starts one Wield take")
				_point(camera,who.chest())
				for i in roundi(1.4/dt):
					training._physics_process(dt)
					objects.draw()
				check(who.hits == 1 and training.total > 0 and not training.object_action and training.strand.segment.is_empty(),"real F throw lands once and releases pose")
	training.cancel()
	objects.enter()
	await physics_frame
	_point(camera,who.chest())
	training._physics_process(dt)
	objects.draw()
	check(objects.chosen_mesh() and training.focus == who,"enemy in sight with a competing F badge")
	for tap in 2:
		_t(training,true)
		_t(training,false)
	for i in ceili(1./dt):
		training._physics_process(dt)
		if training.web == training.Web.PULLING: break
	check(who.hits == 2 and who.pulled and not objects.active,"double T connects and reels despite F highlight")
	_heave(training,host,key,who)
	_rotation_hits(training,host,key,who)
	training.leave()
	host._input(key)
	check(host.interactions == 1,"F outside training still calls city inspect exactly once")
	InputMap.erase_action("inspect_city")
	InputMap.erase_action("pause")
	host.free()
	check(objects.loose.is_empty(),"leave releases all encounter props")
	deck.free()
	training.free()

func _heave(training,host,key,who: Partner) -> void:
	training.cancel()
	var objects: Objects = training.throwables
	var body: LinkPlayer = training.body
	for mode in ["interrupt","gunner","offscreen","far"]:
		objects._next = Objects.ROTATION.find(Objects.HEAVE) # Exercise G18 specifically.
		if mode == "gunner": who.reset()
		var prop := objects.loose[0 if mode == "offscreen" else 2]
		who.position = training.SITE+Vector3.BACK*(20. if mode == "far" else 8.)
		who.previous = who.position
		var before := who.hits
		var home: Transform3D = prop.mesh.global_transform
		var layer: int = prop.body.collision_layer
		body.position = training.SITE
		body.grounded = true
		for other in objects.loose:
			other.mesh.visible = mode not in ["offscreen","gunner"] or other == prop
		_point(body.camera,training.SITE+Vector3.FORWARD*5. if mode == "offscreen" else prop.center())
		if mode == "gunner": _point(body.camera,who.muzzle())
		training._physics_process(dt)
		objects.draw()
		if mode == "gunner": check(objects.chosen_mesh() == who.rifle,"rifle has the grounded F badge")
		if mode == "offscreen": check(not objects.chosen_mesh(),"no ground badge for the rock behind the camera")
		# Jump and press F before there is another draw.
		body.grounded = false
		body.velocity.y = 7.2
		host._input(key)
		check(training.object_action == "Web heave" and objects._item == prop and not host.interactions,"air F acquires real "+prop.kind+" on takeoff")
		if training.object_action != "Web heave": return
		if mode == "gunner": check(who.armed,"air F takes the crate instead of the aimed rifle")
		var silk = training._auto_strand(0)
		check(body.hero.current == "training_Web_heave" and body.combat_float > 0.,"G18 fitted with airtime")
		_point(body.camera,who.chest())
		for tick in roundi(1.6/dt)-1:
			body.velocity.y -= 20.8*.45*dt
			body.position.y += body.velocity.y*dt
			body.combat_float = maxf(0.,body.combat_float-dt)
			training._physics_process(dt)
			objects.draw()
			if tick == roundi(.9/dt)-1:
				check(not prop.body.collision_layer and prop.mesh.global_transform != home,"heave moves the real prop")
				check(training.strand.segment.size() == 2 and silk.segment.size() == 2,"two taut lines")
				if silk.segment.size() == 2 and training.strand.segment.size() == 2:
					check(silk.segment[0].distance_to(training.strand.segment[0]) > .1 and silk.segment[1].distance_to(training.strand.segment[1]) > .08,"separate wrists and anchors")
				if mode == "interrupt": break
		if mode == "interrupt":
			training.interrupt_sequence("outside hit")
			check(not objects.active and not body.combat_float and prop.mesh.global_transform == home and prop.body.collision_layer == layer,"interrupt restores crate and gravity")
			check(training.strand.segment.is_empty() and silk.segment.is_empty(),"interrupt clears both strands")
			_point(body.camera,prop.center())
			host._input(key)
			check(not body.combat_float and training.object_action.begins_with("training_Wield"),"repeated F keeps Wield without farming lift")
			training.cancel()
			continue
		check(objects.phase == Objects.Phase.WINDUP and prop.center().y > body.position.y+1.9 and body.position.y > training.SITE.y,"overhead swing holds through frame 47")
		training._physics_process(dt)
		objects.draw()
		check(objects.phase == Objects.Phase.FLIGHT and training.strand.segment.is_empty() and silk.segment.is_empty(),"frame 48 releases both lines")
		check(is_equal_approx(objects._age,1.6) and is_equal_approx(body.hero.player.current_animation_position,1.6),"release aligned with G18")
		if mode == "far": check(objects._velocity.y > 0.,"long heave launches on a ballistic arc")
		for tick in roundi(2./dt):
			training._physics_process(dt)
			if objects._age < 2.4-1e-6: check(training.object_action == "Web heave","heave keeps recovery")
			if objects.phase == Objects.Phase.IDLE: break
		check(who.hits == before+1 and not training.object_action and prop.body.collision_layer == layer,"one hit and full recovery")
		check(objects._age >= 2.4-1e-6 and not body.combat_float,"frame 72 exits cleanly")
		if mode == "far": check(objects._age > 2.45,"long flight continues past recovery")
		else: check(objects._age < 2.4+dt,"early impact exits on frame 72")
		print("G18 ",mode," release 1.6 s, end ",objects._age," s, hits ",who.hits-before)
		training.cancel()

func _rotation_hits(training,host,key,who: Partner) -> void:
	var objects: Objects = training.throwables
	var body: LinkPlayer = training.body
	var expected := ["training_WieldFlySwing","training_P20_throw","training_WieldSwing",
		"training_GS01_throw","training_WieldSwing2","training_WieldStomp","Web heave"]
	# Start after the previous G18, without restarting the cursor on landing.
	for mode in ["ground","air","mixed"]:
		for attempt in 7:
			training.cancel()
			who.reset()
			who.disarm()
			who.position = training.SITE+Vector3.BACK*7.
			who.previous = who.position
			var before := who.hits
			body.position = training.SITE
			body.velocity = Vector3.ZERO
			body.grounded = true
			_point(body.camera,objects.loose[0].center())
			training._physics_process(dt)
			objects.draw()
			if mode == "air" or (mode == "mixed" and attempt % 2 == 1):
				body.grounded = false
				body.velocity.y = 7.2
			host._input(key)
			var name: String = training.object_action.trim_suffix("_left").trim_suffix("_right")
			check(name == expected[attempt],mode+" F "+str(attempt)+" got "+name)
			if not objects.active: return
			check(objects._item.kind in ["Rock","Crate"],"F gets real debris")
			if body.grounded: check(not body.combat_float and not body.velocity.y,"ground F stays grounded")
			_point(body.camera,who.chest())
			for tick in ceili(5./dt):
				if not body.grounded:
					body.velocity.y -= 20.8*(.45 if body.combat_float > 0. else 1.)*dt
					body.position.y += body.velocity.y*dt
					body.combat_float = maxf(0.,body.combat_float-dt)
					if body.position.y <= training.SITE.y:
						body.grounded = true
						body.position.y = training.SITE.y
				training._physics_process(dt)
				if not objects.active: break
			check(who.hits == before+1 and not objects.active,mode+" debris hit once and recovered "+name)
