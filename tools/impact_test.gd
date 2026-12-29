extends "res://../tools/rooftop_test.gd"
## Real-time impact, camera and input integration at both simulation rates.
class CameraPlayer extends LinkPlayer:
	var framing := preload("res://combat/impact_camera.gd").new()
	var yaw := 0.
	var pitch := 0.
	func frame_impact(point: Vector3, push: float) -> void:
		framing.frame(self,point,push)
	func camera_clearance(from: Vector3, to: Vector3) -> Vector3:
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = SphereShape3D.new()
		query.shape.radius = .4
		query.transform.origin = from
		query.motion = to-from
		query.collision_mask = 1
		return from.lerp(to,get_world_3d().direct_space_state.cast_motion(query)[0])

class Teleport:
	var ready_for_play := true
	func teleport(_where: Vector3, _heading: float) -> void: pass

var fixture := GDScript.new()

func run() -> void:
	# Reuse the export strand stub, with a wall clock independent of combat_time.
	var template = _link_roof()
	if not template:
		quit(1)
		return
	fixture.source_code = template.get_script().source_code.replace("int(10000+combat_time*1000.)","wall_ms")+"\nvar wall_ms := 10000\n"
	template.free()
	check(fixture.reload() == OK,"real-time input fixture")
	if failures:
		quit(1)
		return
	var saved := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		await _framing(1./hz)
		_impact_contacts(1./hz)
		_inputs(1./hz)
		_interruptions(1./hz)
	Engine.physics_ticks_per_second = saved
	print("Impact checks completed with %d failures"%failures)
	quit(1 if failures else 0)

func _fixture():
	var roof = fixture.new()
	root.add_child(roof)
	roof.set_process(false)
	roof.set_physics_process(false)
	var player := CameraPlayer.new()
	roof.add_child(player)
	player.position = roof.SITE
	player.add_child(player.camera)
	player.camera.position = Vector3(0.,2.,-4.6)
	player.camera.look_at(roof.SITE+Vector3(0.,1.5,1.4))
	player.camera.h_offset = .81
	player.hero = Striker.new(load(ProjectSettings.globalize_path("res://").path_join("../tools/fixtures/striker.scn")))
	player.add_child(player.hero)
	roof.setup(player)
	roof.squad.nav.ready = true
	roof.active = true
	_add_partner(roof,player.position+Vector3.BACK*1.25)
	return roof

func _framing(dt: float) -> void:
	var roof = _fixture()
	var body: CameraPlayer = roof.body
	var camera := body.camera
	var base := camera.global_transform
	var chest := body.position+Vector3.UP*1.21
	var who: Partner = roof.targets[0]
	var wall := _box(who.position+Vector3.UP+Vector3.BACK*.9,Vector3(8.,4.,.15))
	await physics_frame
	roof.finish.focus = 50
	who.broken = 2.
	roof.finish.reserve(who)
	check(roof._start_finish() and roof.finish.kind == "Wall restraint","wall finish committed")
	roof._accent(who,who.chest(),"launch")
	roof.cinematic.tick(.3)
	var remaining := ceili(who.health)
	roof.chain = 2
	roof.total = 18
	_press_r(roof,60)
	roof.finish.contact(who,Hitbox.BODY,who.chest())
	check(roof.chain == 3 and roof.total == 18+remaining,"include finisher in hit and damage totals")
	check(who.dead and roof.cinematic.kind == "finish" and roof.freeze < .04,"confirmed finish takes priority")
	for tick in roundi(.10/dt):
		roof._physics_process(dt)
		camera.global_transform = base
		body.framing.apply(body,chest)
	roof.impact_fx.draw(.1,camera)
	_press_r(roof,60)
	check(not roof.pending and not roof.rhythm.charging,"no buffered phantom strike after the final knockout")
	check(roof.impact_fx.wave.visible and roof.shake > 1.3,"shockwave and stronger shake")
	check(body.combat_push == .75 and camera.global_position != base.origin,"finisher angle on open lane")
	var turn := base.basis.z.slide(Vector3.UP).angle_to(camera.global_basis.z.slide(Vector3.UP))
	check(turn <= deg_to_rad(8.01),"bounded yaw")
	var size := camera.get_viewport().get_visible_rect().size
	for point in [chest,who.chest()]:
		check(Rect2(size*.08,size*.84).has_point(camera.unproject_position(point)),"both chests visible")
	roof.impact_fx.draw(.33,camera)
	check(not roof.impact_fx.wave.visible,"real-time ring recovery")
	camera.global_transform = base
	body.yaw += .1
	body.framing.apply(body,chest)
	check(body.combat_push == 0. and camera.global_transform == base,"manual camera wins")
	body.frame_impact(Vector3.ZERO,0.)
	# A low parapet blocks only the lower impact view. The original lane is clear.
	wall.position = body.position+Vector3(0.,-.98,-3.6)
	await physics_frame
	check(body.camera_clearance(chest,base.origin).is_equal_approx(base.origin),"normal camera remains clear")
	body.frame_impact(who.chest(),.75)
	body.framing.apply(body,chest)
	check(body.combat_push == 0. and camera.global_transform == base,"wall vetoes the shot")
	wall.free()
	roof.free()

func _impact_contacts(dt: float) -> void:
	for ms in [60,180,340]:
		var roof = _fixture()
		var who: Partner = roof.targets[0]
		roof.rotation_bank.random.seed = 7
		if ms == 180: who.structure = 1
		_press_r(roof,ms)
		var peak := 0.
		for tick in roundi(2./dt):
			roof._physics_process(dt)
			peak = maxf(peak,roof.body.combat_push)
		check(who.hits > 0,"confirmed contact %d"%ms)
		if ms == 340:
			check(peak > 0. and roof.cinematic.kind in ["impact","launch"],"charged final impact framed")
		else:
			check(peak == 0.,"ordinary contact never reframes %d"%ms)
			if ms == 180: check(roof.cinematic.kind == "break","structure break without framing")
		roof.free()

func _inputs(dt: float) -> void:
	for code in [KEY_R,KEY_T]:
		var roof = _fixture()
		var who: Partner = roof.targets[0]
		roof._accent(who,who.chest(),"finish")
		for tick in roundi(.1/dt): roof._physics_process(dt)
		_key(roof,code,true)
		var ms := 120 if code == KEY_R else 220
		roof.wall_ms += ms
		roof.combat_time += roof.cinematic.tick(ms*.001)
		_key(roof,code,false)
		if code == KEY_R:
			check(roof.queued_ms == 120 and Rhythm.tier(roof.queued_ms) == 1,"real 120 ms Medium")
		else:
			roof.tether = who
			roof.cast_target = who
			roof.web = roof.Web.LINE
			roof._resolve_web_tap()
			check(roof._web_ms() == 220 and roof.web == roof.Web.LINE and roof.body.combat_push == 0.,"real 220 ms hold and aim override")
		roof.free()

func _interruptions(dt: float) -> void:
	for reason in ["exit","restart","hurt","pause","swing"]:
		var roof = _fixture()
		var who: Partner = roof.targets[0]
		roof._accent(who,who.chest(),"finish")
		for tick in roundi(.1/dt): roof._physics_process(dt)
		check(roof.body.combat_push > 0. and roof.body.combat_scale < .11,"active before "+reason)
		match reason:
			"exit": roof.leave()
			"restart":
				roof.host = {"nyc":Teleport.new()}
				roof.restart()
			"hurt": roof.hurt("light",1,Vector3.RIGHT,who.chest(),who)
			"pause":
				roof.body.paused = true
				roof._physics_process(dt)
			"swing": roof.interrupt_sequence("swing")
		check(roof.body.combat_push == 0. and roof.body.combat_scale == 1. and not roof.impact_fx.wave.visible,"restored after "+reason)
		roof.free()
