extends SceneTree
## From the repository root, with a Godot 4 debug/editor executable:
## godot --headless --path game --script "$PWD/tools/combat_test.gd"
const ArmStrikes = preload("res://combat/arm_strikes.gd")
const AirCombat = preload("res://combat/air_combat.gd")
const Dodge = preload("res://combat/dodge.gd")
const Rhythm = preload("res://combat/rhythm.gd")
const Rotation = preload("res://combat/rotation.gd")
const Catalog = preload("res://combat/catalog.gd")
const Moves = preload("res://combat/moves.gd")
const Target = preload("res://combat/target.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const Opening = preload("res://combat/opening.gd")
const ChargeJump = preload("res://charge_jump.gd")
const Links = preload("res://combat/links.gd")
const Henchman = preload("res://combat/henchman.gd")
var failures := 0

## A Mixamo body standing in for the player's suit.
class Striker extends Node3D:
	var index := 0
	var model: Node3D
	var rig: Skeleton3D
	var motion_neutral := []
	var actor := AnimationPlayer.new()
	var player := actor
	var prepared := AnimationLibrary.new()
	var training_heading := Vector3.ZERO
	var web_left := false
	var current := ""
	var current_venom := ""
	func _init(scene: PackedScene) -> void:
		model = scene.instantiate()
		add_child(model)
		rig = model.find_children("*","Skeleton3D",true,false)[0]
		model.add_child(actor)
		actor.add_animation_library("", AnimationLibrary.new())
		actor.add_animation_library("motion", prepared)
	func bone(label: String) -> int: return rig.find_bone("mixamorig8_" + label)
	func joint(label: String) -> Vector3: return rig.to_global(rig.get_bone_global_pose(bone(label)).origin)
	func wrist_position(left: bool) -> Vector3: return joint("LeftHand" if left else "RightHand")

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func pose(henry: Target, clip: String, part := 0.) -> void:
	henry.actor.play(clip)
	henry.actor.seek(henry.actor.current_animation_length*part, true)
	henry.rig.force_update_all_bone_transforms()

func run() -> void:
	var henry := Target.new()
	root.add_child(henry)
	henry.setup(Vector3.ZERO, false)
	_hitbox(henry)
	_opening()
	_rhythm()
	_arm_heavies()
	_studio_bank()
	await _warm_takes()
	_tier_ownership()
	await _motion_cycle()
	_pools()
	_rotation_session()
	_studio_beats()
	_links()
	_air_attacks()
	await _landed_rebounds()
	await _grapples()
	await _stalled_reels()
	await _late_throw()
	_reel_arrivals()
	_contacts(henry)
	_states(henry)
	henry.free()
	print("Combat checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _opening() -> void:
	var o := Opening.new()
	var jump := ChargeJump.new()
	var incoming := Vector3.FORWARD * 8.
	var tap := jump.launch(0., "", Vector3.ZERO, Vector3.ZERO, Vector3.FORWARD, true)
	var full := jump.launch(1., "", Vector3.ZERO, Vector3.ZERO, Vector3.FORWARD, true)
	check(is_equal_approx(jump.turn_end, .76 * full.y / ChargeJump.Arc.AIR_GRAVITY), "short vertical turn")
	var normal := jump.launch(1., "", incoming, Vector3.FORWARD, Vector3.FORWARD)
	var running := jump.launch(1., "", incoming, Vector3.FORWARD, Vector3.FORWARD, true)
	o.update(.1, false, 8.)
	check(o.catch_scale() == 1., "flyover")
	o.update(.1, true, 15.)
	o.update(.1, false, 16.)
	check(o.catch_scale() == .2, "first real catch")
	o.attach(false)
	check(o.edge_factor(0.,true) == 0. and o.edge_factor(4.,true) == 1. and o.edge_factor(0.,false) == 1., "ease only toward a drop")
	o.release()
	check(o.catch_scale() == .4, "second catch")
	o.attach(false)
	o.steer_exit(.19,true)
	check(o.release_scale() == .4, "brief outward turn")
	o.steer_exit(.01,true)
	check(o.release_scale() == 1., "deliberate second release")
	o.release()
	o.update(.1, true, 8.)
	check(not o.assisted() and o.catch_scale() == 1., "escape")
	check(is_equal_approx(tap.y, 7.2) and is_equal_approx(full.y, 19.8), "jump lift")
	check(running.slide(Vector3.UP).is_equal_approx(incoming + .45 * (normal.slide(Vector3.UP) - incoming)), "added drive")
	check(normal.is_equal_approx(Vector3.FORWARD * 29. + Vector3.UP * 34.36), "normal running launch")
	check(is_equal_approx(running.y, .6 * normal.y), "running lift")
	for limit in ["time", "distance"]:
		o.reset()
		o.update(0., true, 15.)
		o.attach(false)
		o.update(7.99 if limit == "time" else 0., false, 22.)
		var before := o.assisted() and o.line_scale() == .2
		o.update(.01 if limit == "time" else 0., false, 22. if limit == "time" else 22.01)
		var after := o.assisted() or o.line_scale() != 1.
		check(before and after == (limit == "time"), "only separation ends protection")
		o.update(.1, true, 8.)
		check(o.assisted() == (limit == "time"), "no eight-second timeout")
	o.reset()
	o.attach(false)
	o.update(.1, true, 8.)
	check(o.line_scale() == 1., "existing line unchanged")
	o.detach()
	o.attach(true)
	check(o.line_scale() == 1., "pole unchanged")
	o.detach()
	o.attach(false)
	check(o.line_scale() == .2, "only fresh web catches count")
	o.detach()
	var menu := [true]
	o.blocked = func(): return menu[0]
	o.suspend()
	check(not o.assisted(), "menu suspends assist")
	menu[0] = false
	o.attach(false)
	check(o.line_scale() == .4, "held web on first tick back, before training updates")
	o.update(.1, false, 19.)
	check(o.catch_scale() == .4, "menu and lost sight preserve remaining catch")
	o.update(.1, false, INF)
	check(not o.assisted(), "no living opponents")
	var fast_pass := Opening.new()
	var grounded_alert := Opening.new()
	fast_pass.update_alert(.3, true, 15., false, 12.)
	grounded_alert.update_alert(.01, true, 15., true, 12.)
	check(not fast_pass.assisted() and grounded_alert.assisted(), "flight versus encounter")
	fast_pass.update_alert(.24, true, 15., false, 11.99)
	check(not fast_pass.assisted(), "brief slow pass")
	fast_pass.update_alert(.01, true, 15., false, 11.99)
	check(fast_pass.assisted(), "slow aerial encounter")
	o.reset()
	o.update_alert(.25, false, 15., false, 8.)
	check(not o.assisted(), "nearby patrol")
	o.update_alert(.01, true, 15., false, 8.)
	check(o.assisted(), "alert after slow approach")
	o.attach(false)
	o.detach()
	o.attach(false)
	check(o.line_scale() == .4, "second line retains reduced push")
	o.detach()
	o.attach(false)
	check(o.line_scale() == 1. and not o.assisted(), "third line at full speed")
	o.reset()
	o.update(.1, true, 15.01)
	check(not o.assisted(), "hit beyond opening range")

func _hitbox(henry: Target) -> void:
	pose(henry, "Guard")
	var front := func(y: float, x := 0., r := .05): return Hitbox.sweep(henry.rig, Vector3(x,y,2), Vector3(x,y,-2), r)
	var zone := func(part: int): return Hitbox.PARTS[part][3] if part >= 0 else -1
	var head: Vector3 = henry.rig.global_transform * henry.rig.get_bone_global_pose(11).origin
	check(zone.call(Hitbox.sweep(henry.rig, head+Vector3(0,.08,2), head+Vector3(0,.08,-2), .02)) == Hitbox.HEAD, "Head shot")
	check(zone.call(Hitbox.sweep(henry.rig, henry.chest()+Vector3(0,.05,-2), henry.chest()+Vector3(0,.05,0), .02)) == Hitbox.BODY, "Body from behind")
	for joint in [13, 16]:
		var knee: Vector3 = henry.rig.global_transform * henry.rig.get_bone_global_pose(joint).origin
		check(zone.call(Hitbox.sweep(henry.rig, knee+Vector3(2,0,0), knee-Vector3(2,0,0), .02)) == Hitbox.LEG, "Leg shot")
	check(front.call(2.15) < 0, "Over his head")
	check(front.call(1.2, .75) < 0 and front.call(1.2, -.75) < 0, "Past his shoulders")
	check(Hitbox.sweep(henry.rig, Vector3(0,1.2,3), Vector3(0,1.2,.9), .05) < 0, "Short of him")
	check(Hitbox.sweep(henry.rig, Vector3(-9,1.2,0), Vector3(9,1.2,0), .05) >= 0, "Fast swing cannot tunnel")
	pose(henry, "Fall", 1.)
	check(front.call(1.3) < 0, "Standing height is empty once he is down")
	check(Hitbox.sweep(henry.rig, Vector3(0,2,-.35), Vector3(0,.1,-.35), .05) >= 0, "Lying body can be hit")
	pose(henry, "Guard")
	henry.set_heavy(true)
	check(Hitbox.sweep(henry.rig, Vector3(0,1.93,2), Vector3(0,1.93,-2), .05) >= 0 , "Heavy hitbox grows with him")
	henry.set_heavy(false)
	for row in [["near", Vector3(0,1.2,1), Vector3(0,1.2,0)], ["far", Vector3(9,1,9), Vector3(9,1,8)]]:
		var start := Time.get_ticks_usec()
		for i in 5000: Hitbox.sweep(henry.rig, row[1], row[2], .1)
		print("Hitbox query, %s: %.2f us" % [row[0], (Time.get_ticks_usec()-start)/5000.])

func _rhythm() -> void:
	var meter := Rhythm.new()
	for pair in [[0,0],[119,0],[120,1],[299,1],[300,2],[499,2],[500,3],[9999,3]]:
		check(Rhythm.tier(pair[0]) == pair[1], "Charge boundary %s" % pair[0])
	for base in [12,20,32]:
		check(Rhythm.power(base,0) < Rhythm.power(base,120) and Rhythm.power(base,299) < Rhythm.power(base,300) and Rhythm.power(base,300) < Rhythm.power(base,500), "Power increases with commitment")
	check(Rhythm.key(KEY_A,0,false) != Rhythm.key(KEY_D,0,false), "Opposite hooks are distinct")
	check(Rhythm.key(0,2,false) == Rhythm.key(0,3,false), "Full and heavy share fatigue")
	check(Rhythm.key(0,0,false) != Rhythm.key(0,0,true), "A line follow-up is distinct")
	for i in 5: check(meter.spend(3), "Heavy stamina")
	check(not meter.spend(2) and meter.stamina == 10., "Refuse exhausted heavy")
	meter.shot = Rhythm.SHOT_WAIT
	meter.tick(.5)
	check(meter.shot > 0. and meter.stamina == 10., "Wait before regen and new web")
	meter.tick(.31)
	check(meter.shot == 0. and meter.stamina > 10., "Web ready, stamina regenerates")
	meter.tick(5.)
	check(meter.stamina == 100., "Stamina cap")
	meter.ultimate = Rhythm.VOLLEY_WAIT
	meter.tick(29.)
	check(meter.ultimate == 1., "Arm volley waits thirty seconds")
	meter.tick(1.)
	check(meter.ultimate == 0., "Arm volley ready")

# Stand in for the traversal systems and host while running the real input,
# physics, target selection, playback and contact code on the striker rig.
class LinkPlayer extends CharacterBody3D:
	const CHEST := Vector3.UP*1.21
	signal dash_started
	signal dash_segment(id: int, start: Vector3, end: Vector3, from_age: float, to_age: float)
	signal dash_discarded
	var player := self
	var instruments := self
	var nyc := {"ready_for_play": true}
	var ready_for_play := true
	var paused := false
	var browser_open := false
	var starter
	var quick_locker
	var hud_enabled := false
	var harness
	var hero: Striker
	var camera := Camera3D.new()
	var combat_opening := Opening.new()
	var grounded := true
	var _coyote := 0.
	var combat_dodging := false
	var combat_pursuit: Callable
	var combat_float := 0.
	var combat_push := 0.
	func frame_impact(_point: Vector3, push: float) -> void: combat_push = push
	var combat_scale := 1.
	var follow_clear := true
	func combat_follow(_point: Vector3) -> bool:
		if not follow_clear: return false
		combat_rebound(Vector3.UP*8.)
		return true
	func combat_air_hit() -> void: combat_float = .18
	var reeling := false
	var dazed := 0.
	var preview_mode := false
	var ui_pointer := false
	var dash_tick := Vector2.ZERO
	var dash_age := 2.
	var dash_bank := 0.
	var vault := "forward"
	var look := Vector3.BACK
	var facing := Vector3.BACK
	var _move_intent := Vector3.ZERO
	var anchor := {}
	var rope_time := 0.
	func detach(_jump: bool) -> void:
		anchor.clear()
		combat_opening.detach()
	var _air_from_swing := false
	var wall_run := {"active": false}
	var grind := wall_run
	var thread_gap := wall_run
	var sling := wall_run
	var pole := wall_run
	var facade := wall_run
	var flow := {"wings": {"active":false, "queued":false, "amount":0.}}
	var actions := {"skim": false, "goal": false}
	var flair := {"move": -1}
	var access := self
	var web_moves := self
	var street := self
	func horizontal(value: Vector3) -> Vector3: return value.slide(Vector3.UP)
	func knock(push: Vector3, _time: float) -> void: velocity = push
	func combat_rebound(launch: Vector3) -> void:
		velocity = launch
		grounded = false
		_coyote = 0.
	func active() -> bool: return false
	func pulling() -> bool: return false
	func zipping() -> bool: return false
	func carrying() -> bool: return false
	func hit(start: Vector3, end: Vector3) -> Dictionary:
		var query := PhysicsRayQueryParameters3D.create(start, end, 1, [get_rid()])
		return get_world_3d().direct_space_state.intersect_ray(query)
	func add_capsule() -> void:
		var collider := CollisionShape3D.new()
		collider.shape = CapsuleShape3D.new()
		collider.shape.radius = .3
		collider.shape.height = 1.8
		collider.position.y = .9
		add_child(collider)
	func step_vertical() -> void:
		# Like Traversal._integrate, a grounded step replaces vertical speed.
		velocity.y = -1.9 if grounded else velocity.y - 20.8/60.
		move_and_slide()
		grounded = is_on_floor()
		if grounded: _coyote = .11

# Keep the practice partner within reach for all beats of a long take.
class Partner extends Henchman:
	var mobile := false
	func step(dt: float, player_pos: Vector3) -> void:
		if mobile: super(dt, player_pos)
		else: previous = global_position

func _link_roof():
	# As in henchman_test, the exported strand textures are unavailable here.
	var training := GDScript.new()
	training.source_code = FileAccess.get_file_as_string("res://combat/training.gd").replace(
		'const Silk = preload("res://web_rig.gd")', """class WebRig3D extends Node3D:
	const PARTICLE_COUNT := 25
	var render_thin_strand := false
	var strand_scale := 1.
	var segment := PackedVector3Array()
	var curve := PackedVector3Array()
	func clear_visual():
		segment.clear()
		curve.clear()
	func draw_curve(points):
		curve = points
		prepare_surface(points[0],points[-1])
	func prepare_surface(start, end): segment = PackedVector3Array([start,end])
""").replace("Silk.new()", "WebRig3D.new()")
	# Simulated input must not cross a charge threshold while the test thread sleeps.
	training.source_code = training.source_code.replace("Time.get_ticks_msec()", "int(10000+combat_time*1000.)")
	check(training.reload() == OK, "training compiles for link tests")
	if not training.can_instantiate(): return null
	var roof = training.new()
	root.add_child(roof)
	roof.set_process(false)
	roof.set_physics_process(false)
	var player := LinkPlayer.new()
	roof.add_child(player)
	player.position = roof.SITE
	player.add_child(player.camera)
	player.camera.rotation.y = PI
	player.camera.position = Vector3.UP
	player.hero = Striker.new(load(ProjectSettings.globalize_path("res://").path_join("../tools/fixtures/striker.scn")))
	player.add_child(player.hero)
	roof.setup(player)
	roof.squad.nav.ready = true
	roof.active = true
	_add_partner(roof, player.position + Vector3.BACK*1.25)
	return roof

func _add_partner(roof, at: Vector3) -> void:
	var partner := Partner.new()
	roof.add_child(partner)
	partner.setup(at, false)
	partner.rotation.y = PI
	partner.actor.advance(0.)
	roof.targets.append(partner)

func _press_r(roof, ms := 0, direction := 0) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	if direction:
		event.keycode = direction
		roof.handle(event)
	event.keycode = KEY_R
	roof.handle(event)
	roof.rhythm.pressed_at -= ms
	event.pressed = false
	roof.handle(event)

func _arm_heavies() -> void:
	check(ArmStrikes.eligible("close",2,1.75,true,true) and ArmStrikes.eligible("close",3,1.,true,true), "heavy and full")
	check(not ArmStrikes.eligible("close",1,1.,true,true) and not ArmStrikes.eligible("close",2,1.,false,true), "ordinary fallback")
	for row in [["hook",1.,true],["mid",1.76,true],["close",1.751,true],["close",1.,false],["pull",1.,true]]:
		check(not ArmStrikes.eligible(row[0], 2, row[1], true, row[2]), "only neutral grounded close")
	var arms := ArmStrikes.new()
	var bank := Rotation.new(7)
	var picks := []
	for i in range(1,13):
		var name := arms.choose(bank)
		if name:
			picks.append([i,name])
		else:
			name = bank.pick("close", 2, Catalog.candidates("close", 2), [])
		check(bank.recent[-1] == Moves.source_id(name) and bank.turn == i, "one source record")
	check(picks == [[1,"Arm cross"],[2,"Arm smash"],[3,"Arm cross"],[5,"Arm smash"],[6,"Arm cross"],[7,"Arm smash"],[9,"Arm cross"],[10,"Arm smash"],[11,"Arm cross"]], "arm cadence")
	check(bank.buckets.ground2.used.size() == 3, "arm starts preserve ordinary rotation")
	print("Equipped heavies ", picks)
	var slots := 0
	var steady := ArmStrikes.new()
	var stream := Rotation.new(7)
	for i in 120:
		if steady.choose(stream): slots += 1
		else: stream.record_external("Front thrust")
	check(slots == 90, "90 arm opportunities per 120 eligible starts")
	arms = ArmStrikes.new()
	bank.record_external("Swinging fist")
	check(not arms.choose(bank), "defer matching source")
	bank.record_external("Drive hook")
	check(arms.choose(bank) == "Arm cross", "resume deferred pattern")
	check(Moves.source_id("Arm smash") == Moves.source_id("Double palm"), "shared smash source")

func _air_attacks() -> void:
	check(AirCombat.family("pull", KEY_A, false, true, false) == "throw", "side throw")
	check(AirCombat.family("zip", KEY_S, true, true, true) == "", "heavy resists")
	check(AirCombat.family("pull", KEY_D, false, false, false) == "", "stun alone cannot throw")
	check(AirCombat.family("pull", 0, true, true, false) == "", "plain pull")
	check(AirCombat.family("above", 0, true, false, false) == "", "ordinary fall")
	check(AirCombat.family("close", KEY_W, false, false, false) == "", "ground direction unchanged")
	# Initial feet height, vertical speed, horizontal gap and target height.
	for row in [[KEY_W,.15,7.8,1.6,0.,"rise"], [KEY_W,1.3,3.9,1.55,0.,"rise"],
			[KEY_W,1.3,1.,1.35,1.55,"rise"], [KEY_S,1.65,-.3,2.25,0.,"dive"],
			[KEY_S,1.4,-3.,2.2,0.,"dive"], [KEY_W,3.2,1.,1.3,0.,"miss"], [KEY_S,1.,-1.,7.,0.,"miss"]]:
		for trial in (2 if row[5] == "miss" else 6):
			var easy := trial % 2 == 0
			var roof = _link_roof()
			if not roof: return
			var player: LinkPlayer = roof.body
			var target: Partner = roof.targets[0]
			roof.easy = easy
			target.position = roof.SITE + Vector3(0.,row[4],row[3])
			player.grounded = false
			player.position.y += row[1]
			player.velocity.y = row[2]
			player.velocity.z = .566 if row[0] == KEY_W else -.55
			# Walk all three eligible sources, including the low apex cuts.
			var group := AirCombat.rising_group(row[4]-row[1]) if row[0] == KEY_W else "dive"
			for previous in int(trial/2):
				roof.rotation_bank.pick(group, 0, [Catalog.candidates(group, 0)[previous]], [])
			_press_r(roof, 40, row[0])
			roof._physics_process(1./60.)
			var label := "air %s easy %s %s" % [row, easy, roof.move]
			check(not target.hits and roof.rhythm.stamina == 95., label+" windup")
			check(roof.place == ("rise" if row[0] == KEY_W else "dive") and roof.move in Catalog.AIRBORNE, label+" selection")
			for tick in 30:
				player.velocity.y -= 20.8/60.
				player.position += player.velocity/60.
				var before := player.velocity
				roof._physics_process(1./60.)
				if target.hits: break
				check(player.velocity.is_equal_approx(before), label+" no free lift")
				if not roof.move: break
			if row[5] == "miss": check(not target.hits, label+" whiff")
			else:
				check(target.hits == 1 and target.last_damage > 0, label+" physical contact")
				if row[5] == "rise": check(player.velocity.y >= 5. and target.velocity.y > 6., label+" launch")
				else: check(player.velocity.y > 0. and target.velocity.y < 0., label+" rebound")
			roof.free()

func _held_line(roof) -> void:
	roof.tether = roof.targets[0]
	roof.cast_target = roof.tether
	roof.web = roof.Web.LINE
	roof.line_left = 1.6
	roof.web_pressed_at = 0
	roof.web_released_at = 320
	roof.tether.mark = 4.

func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var block := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = size
	block.add_child(collider)
	block.position = at
	root.add_child(block)
	return block

func _landed_rebounds() -> void:
	for action in ["rise", "dive", "airzip"]:
		for miss in [false, true]:
			var roof = _link_roof()
			if not roof: return
			var floor_body := _box(roof.SITE + Vector3.DOWN, Vector3(24.,2.,24.))
			var player: LinkPlayer = roof.body
			var target: Partner = roof.targets[0]
			player.add_capsule()
			player.hero.actor.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			player.grounded = false
			# Leave enough descent for the zip to touch down before the kick.
			player.position.y += .38 if action == "airzip" else .4
			player.velocity.y = -6.
			if action == "airzip":
				target.set_heavy(true)
				_held_line(roof)
			_press_r(roof, 45, {"rise":KEY_W, "dive":KEY_S, "airzip":0}[action])
			var started := false
			var landed := false
			var label := "%s after landing (miss %s)" % [action, miss]
			for tick in 60:
				await physics_frame
				player.step_vertical()
				if started and player.grounded: landed = true
				roof._physics_process(1./60.)
				if landed and not target.hits:
					check(player.grounded and player.velocity.y <= 0., label+" no lift without contact")
				if not started and roof.place == action:
					started = true
					check(not player.grounded, label+" starts airborne")
					if miss: target.position.x += 6.
				if target.hits or (started and not roof.move): break
			check(started and landed and target.hits == int(not miss), label+" contact")
			var at := player.position
			if not miss: check(not player.grounded and player._coyote == 0., label+" leaves ground")
			await physics_frame
			player.step_vertical()
			if miss: check(player.grounded and player.position.y <= at.y+.001, label+" no lift")
			else: check(player.position.y > at.y+.04, label+" upward displacement")
			floor_body.free()
			roof.free()

func _stalled_reels() -> void:
	for heavy in [false, true]:
		var roof = _link_roof()
		if not roof: return
		var player: LinkPlayer = roof.body
		var target: Partner = roof.targets[0]
		player.add_capsule()
		player.hero.actor.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		target.set_heavy(heavy)
		target.mobile = not heavy
		target.position.z += 4.
		_add_partner(roof, roof.SITE + Vector3.BACK*1.22)
		var bystander: Partner = roof.targets[1]
		var floor_body := _box(roof.SITE + Vector3.DOWN, Vector3(24.,2.,24.))
		# Block the moving capsule below the sight ray.
		var barrier := _box(roof.SITE + Vector3(0.,.35,.65 if heavy else 4.6), Vector3(3.,.7,.2))
		_held_line(roof)
		_press_r(roof, 45)
		var label := "stalled "+("zip" if heavy else "pull")
		var least_stamina := 100.
		for tick in 195:
			await physics_frame
			var pulling: bool = roof.web == roof.Web.PULLING
			roof._physics_process(1./60.)
			least_stamina = minf(least_stamina, roof.rhythm.stamina)
			if pulling and roof.web != roof.Web.PULLING:
				check(not roof.pending and not roof.move, label+" cancels on timeout")
			if tick == 132:
				check(roof.pending == KEY_R and roof.web == roof.Web.PULLING and roof._clear_to(target)
					and player.position.distance_to(target.position) > 4., label+" held before timeout")
		check(not roof.pending and not roof.tether and not target.pulled and target.state != "stun", label+" released")
		check(least_stamina == 100., label+" no stamina debit")
		check(not target.hits and not bystander.hits, label+" no stray hit")
		barrier.free()
		floor_body.free()
		roof.free()

func _late_throw() -> void:
	# A low obstacle holds the target outside the usual stun gap but
	# inside throwing range. The pull expires during the throw's windup.
	var roof = _link_roof()
	if not roof: return
	var player: LinkPlayer = roof.body
	var target: Partner = roof.targets[0]
	player.add_capsule()
	player.hero.actor.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	target.mobile = true
	target.position = roof.SITE + Vector3.BACK*5.2
	var floor_body := _box(roof.SITE + Vector3.DOWN, Vector3(24.,2.,24.))
	var barrier := _box(roof.SITE + Vector3(0.,.35,.79), Vector3(3.,.7,.2))
	_held_line(roof)
	roof._start_pull()
	for tick in 180:
		await physics_frame
		if tick == 153:
			var distance := player.position.distance_to(target.position)
			check(target.pulled and distance > 1.1 and distance < 1.3, "light stalled in throwing range")
			_press_r(roof, 45, KEY_A)
		roof._physics_process(1./60.)
		if tick == 153:
			check(roof.place == "throw" and roof.rhythm.stamina == 95., "late throw starts once")
		if target.hits: break
	check(target.hits == 1, "reachable throw survives the pull timeout")
	barrier.free()
	floor_body.free()
	roof.free()

func _reel_arrivals() -> void:
	for heavy in [false, true]:
		for strike in [false, true]:
			var roof = _link_roof()
			if not roof: return
			var target: Partner = roof.targets[0]
			target.set_heavy(heavy)
			target.mobile = not heavy
			target.position = roof.SITE + Vector3.BACK*Target.HOLD
			_held_line(roof)
			roof._start_pull()
			if strike: _press_r(roof, 45, KEY_A)
			roof._physics_process(1./60.)
			if strike:
				check(roof.victim == target and roof.place == ("zip" if heavy else "throw")
					and not roof.pending and roof.rhythm.stamina == 95., "close reel keeps queued attack")
			else:
				check(not roof.tether and target.state == "stun" and roof.rhythm.stamina == 100., "close reel stun")
			roof.free()

func _grapples() -> void:
	var floor_body := _box(Vector3.ZERO, Vector3(24.,2.,24.))
	for row in [[KEY_A,45,"throw"],[KEY_D,45,"throw"],[KEY_S,170,"slam"],[0,45,"airzip"],
			[KEY_A,45,"zip"],[KEY_D,45,"zip"],[KEY_A,45,"throw",.95],[0,45,"pull"],
			[KEY_D,340,"cancel"],[KEY_S,500,"lost"],[0,45,"cover"],[KEY_D,45,"resist"]]:
		var roof = _link_roof()
		if not roof: return
		floor_body.position = roof.SITE + Vector3.DOWN
		var player: LinkPlayer = roof.body
		var target: Partner = roof.targets[0]
		var barrier: StaticBody3D
		var heavy: bool = row[2] in ["zip","airzip","cover"]
		target.set_heavy(heavy)
		target.position = roof.SITE + Vector3.BACK*(row[3] if row.size() > 3 else 5.2)
		target.mobile = not heavy
		_held_line(roof)
		player.hero.actor.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		target.primed = true
		if row[2] in ["airzip","cover"]:
			player.grounded = false
			player.position.y += 1.6
		_press_r(roof, row[1], row[0])
		var cost: float = Rhythm.COST[Rhythm.tier(row[1])]
		var start := false
		for tick in 65:
			await physics_frame
			var before := player.position
			if not player.grounded:
				player.velocity.y -= 20.8/60.
				player.position += player.velocity/60.
				if player.position.y < roof.SITE.y:
					player.position.y = roof.SITE.y
					player.velocity.y = 0.
					player.grounded = true
			roof._physics_process(1./60.)
			check(player.position.distance_to(before) < .5, "bounded zip")
			if target.hits: break
			if start or not roof.move or roof.move == "Yank": continue
			start = true
			check(roof.rhythm.stamina == 100.-cost and not target.hits, "one debit at arrival "+row[2])
			if row[2] == "cancel": roof.cancel()
			elif row[2] == "lost": target.mark = 0.
			elif row[2] == "resist": target.set_heavy(true)
			elif row[2] == "cover":
				barrier = _box(player.position.lerp(target.position,.5) + Vector3.UP, Vector3(3.,3.,.12))
			else:
				check(roof.place == row[2], "line selection "+row[2])
				if row[2] == "airzip": check(roof.move in Catalog.AIRBORNE, "aerial wire strike opener")
		if barrier:
			check(player.velocity.z == 0. and player.velocity.y <= 0., "no wire recoil through cover")
			barrier.free()
		if row[2] in ["cancel","lost","cover","resist"]:
			check(start and not target.hits and not roof.tether and not roof.pending, "clean interruption "+row[2])
		else:
			check(start and target.hits == 1 and not target.primed and not roof.tether, "contact releases "+row[2])
			match row[2]:
				"throw":
					var sign_x := 1. if row[0] == KEY_A else -1.
					check(target.velocity.x*sign_x > 6. and target.velocity.y > 0., "throw direction")
					var at := target.position
					for tick in 42:
						await physics_frame
						roof._physics_process(1./60.)
					check((target.position.x-at.x)*sign_x > .9, "physical lateral travel")
				"slam": check(target.velocity.y < -5. and target.state == "fall", "downward slam")
				"airzip": check(player.velocity.z < 0. and player.velocity.y > 0., "wire recoil")
				"zip": check(roof.move == "Split kicks" and is_zero_approx(target.velocity.x), "heavy ignores side input")
		roof.free()
	floor_body.free()

func _links() -> void:
	check(Links.TRIP_ROUTES == [[["Leg sweep","stand"],["Palm slam","down"]]], "retain C13 without C12")
	check(not Links.ready(.39,.40,true,true,false) and Links.ready(.40,.40,true,true,false), "link waits for the authored exit")
	check(not Links.ready(.4,.40,false,true,false) and not Links.ready(.4,.40,true,false,false), "respect remaining beats and misses")
	check(not Links.ready(.4,.40,true,true,true), "stale hit")
	for row in [["Cross","mid",0,"Body one-two"], ["Body one-two","close",1,"Haymaker"],
			["Lead snap","up",0,"Uppercut"], ["Uppercut","juggle",1,"Flip kick"],
			["Body one-two","back",1,"Side kick"], ["Side kick","down",2,"Palm slam"],
			["Cross jab","hook",0,"Double hook"], ["Double hook","far",2,"Turning heel"]]:
		check(row[3] in Links.preferred(row[0],row[1],row[2]), "route "+row[3])
	check(Links.preferred("Cross","hook",1).is_empty() and Links.preferred("Cross","close",2).is_empty(), "respect family and charge")
	var original_hz := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		_buffered_strikes(hz)
		_link_routes(hz)
	Engine.physics_ticks_per_second = original_hz
	_link_gates()

func _link_gates() -> void:
	var roof = _link_roof()
	if not roof: return
	_press_r(roof)
	for tick in 120:
		roof._physics_process(.01)
		if roof._ready_for_next(): break
	check(roof.last_strike == "Body one-two" and roof.targets[0].hits == 2 and roof._ready_for_next() and roof._can_dodge(), "dodge can interrupt a linked attack")
	for tick in 5: roof._physics_process(.01)
	check(roof._can_dodge(), "original dodge window")
	roof.free()

	roof = _link_roof()
	if not roof: return
	_held_line(roof)
	roof.tether.position = roof.body.position + Vector3.BACK*4.
	roof._start_pull()
	_press_r(roof)
	for tick in 30: roof._physics_process(1./60.)
	check(roof.pending == KEY_R and roof.move == "Yank", "R survives half a second reeling")
	roof.tether.position = roof.body.position + Vector3.BACK*1.25
	roof._physics_process(1./60.)
	check(roof.move == "Cross jab" and not roof.pending and roof.rhythm.stamina == 95., "one pulled light on arrival")
	roof.free()

	roof = _link_roof()
	if not roof: return
	_held_line(roof)
	roof.tether.set_heavy(true)
	roof._start_pull()
	_press_r(roof)
	roof._physics_process(1./60.)
	check(roof.move == "Split kicks" and roof.web == roof.Web.PULLING, "heavy zip starts a two-beat attack")
	_press_r(roof)
	roof._physics_process(1./60.)
	check(roof.move == "Split kicks" and roof.pending == KEY_R and roof.rhythm.stamina == 95., "zip arrival cannot cancel a strike before contact")
	var balance: float
	for tick in 105:
		balance = roof.rhythm.stamina
		roof._physics_process(1./60.)
		if roof.move != "Split kicks": break
	check(roof.targets[0].hits == 2 and not roof.pending and is_equal_approx(roof.rhythm.stamina,minf(100.,balance+25./60.)-5.) and roof.level == 0, "zip finishes both beats before follow-up")
	roof.free()

func _buffered_strikes(hz: int) -> void:
	var dt := 1./hz
	for scenario in ["link", "cancel", "exhausted", "extended", "whiff"]:
		var roof = _link_roof()
		if not roof: return
		var warmup := Catalog.options("close", 2).find("Triple wheel")
		for pick in warmup:
			roof.rotation_bank.pick("close", 2, Catalog.candidates("close", 2), [])
		_press_r(roof, 340)
		roof._physics_process(dt)
		check(roof.move == "Triple wheel" and roof.rhythm.stamina == 82., "one heavy start")
		for tick in hz:
			if roof.age >= .42: break
			roof._physics_process(dt)
		var partner: Henchman = roof.targets[0]
		check(roof.beat == 2 and partner.hits == 2 and not roof._ready_for_next(), "both early beats before buffer")
		if scenario == "whiff": partner.position += Vector3.RIGHT*5.
		roof.rhythm.stamina = 0. if scenario == "exhausted" else 100.
		roof.rhythm.rest = 2.
		_press_r(roof)
		var left: float = roof.body.hero.player.current_animation_length/roof.rate-roof.age
		if scenario == "extended": roof.duration += .4
		var starts := 0
		var idle_between := false
		var refused := false
		var buffered_at: float = roof.combat_time
		var stopped := false
		# Keep watching for duplicate starts for 200 ms of combat time after
		# the clip ends. The real-time bound only protects against a stuck clock.
		for tick in 3*hz:
			if roof.freeze > 0. and roof.move == "Triple wheel" and partner.hits == 3:
				stopped = true
				roof.freeze = .10
				if scenario == "cancel": roof.body.dash_started.emit()
				else:
					var frozen_at: float = roof.combat_time
					roof._physics_process(.10)
					check(roof.combat_time == frozen_at and roof.freeze == 0., "hitstop preserves recovery")
			roof._physics_process(dt)
			var elapsed: float = roof.combat_time-buffered_at
			if starts == 0 and roof.move == "":
				if not idle_between and scenario == "whiff":
					check(elapsed >= left-.0001, "miss preserves Triple wheel recovery")
				idle_between = true
			if roof.rhythm.exhaustion > 0.: refused = true
			if roof.move != "" and roof.age == 0. and not roof.sequence.automatic:
				starts += 1
				check(partner.hits == 3 and elapsed >= left-.0001 and elapsed <= left+dt+.0001, "link on first tick after Triple wheel at %.4f" % elapsed)
				check(roof.previous_tip.is_equal_approx(roof._joint(roof.limb)), "seed new limb")
			if elapsed >= left+.20: break
		check(roof.combat_time-buffered_at >= left+.20 and stopped == (scenario != "whiff"), "complete buffer observation "+scenario)
		check(roof.rotation_bank.turn == warmup+1+starts+int(roof.sequence.automatic), "one record per requested or earned start")
		if scenario in ["link","extended"]:
			check(starts == 1 and roof.rhythm.stamina == 95. and not idle_between and not roof.pending, "one buffered light")
		else:
			check(starts == 0 and not roof.pending, "no ghost on "+scenario)
			if scenario == "exhausted": check(refused and roof.rhythm.stamina == 0., "no payment on exhaustion")
			if scenario == "whiff": check(partner.hits == 2 and idle_between, "final miss takes full recovery")
		roof.free()

# Uppercut is the sole Light W launcher after retiring Vaulting fist.
# Inspect the actual link request even when the fallback has the same name.
class LinkRotation extends Rotation:
	var requested := []
	func pick(group: String, level: int, eligible: Array, preferred: Array) -> String:
		requested = preferred.duplicate()
		return super.pick(group,level,eligible,preferred)

func _link_routes(hz: int) -> void:
	var dt := 1./hz
	for scenario in ["neutral", "direction", "interrupted", "expired", "different", "intercepted"]:
		var roof = _link_roof()
		if not roof: return
		roof.rotation_bank = LinkRotation.new()
		# Lead snap requests the W link only against the opponent hit.
		for i in 3:
			roof.rotation_bank.pick("close", 0, Catalog.options("close", 0), [])
		# Bring Uppercut outside the eight-strike recency window. It is
		# available, but newer than the unused directional alternatives.
		for prior in ["Uppercut","Low jab","Gut hook","Toe strike","Turning palm",
				"Long cross","Drive","Hook","Snap kick"]:
			roof.rotation_bank.record_external(prior)
		_press_r(roof)
		roof._physics_process(dt)
		if scenario == "intercepted":
			_add_partner(roof, roof.targets[0].position)
			roof.targets.reverse()
		for tick in ceili(.2*hz):
			roof._physics_process(dt)
			if roof.freeze > 0.: break
		check(roof.move == "Lead snap" and roof.chain == 1, "real opener contact")
		if scenario == "intercepted":
			check(roof.victim == roof.targets[1] and roof.targets[0].hits == 1, "second body intercepts opener")
			roof.targets[1].position += Vector3.RIGHT*6.
		if scenario == "interrupted": roof.cancel()
		if scenario == "expired":
			for tick in ceili(1.3*hz): roof._physics_process(dt)
		if scenario == "different":
			_add_partner(roof, roof.targets[0].position)
			roof.targets[0].position += Vector3.RIGHT*6.
		_press_r(roof, 40, KEY_A if scenario == "direction" else KEY_W)
		roof.last_direction = KEY_S
		for tick in ceili(.4*hz):
			roof._physics_process(dt)
			if roof.move != "Lead snap": break
		if scenario == "neutral":
			check(roof.move == "Uppercut" and roof.rotation_bank.requested == ["Uppercut"] and roof.rhythm.stamina == 90., "confirmed preference before older cuts")
			var started_at: float = roof.combat_time
			var clip_time: float = roof.body.hero.player.current_animation_length/roof.rate
			for tick in ceili(.5*hz):
				roof._physics_process(dt)
				if roof.chain == 2: break
			_press_r(roof,180)
			var before: float
			var regen_wait: float
			for tick in ceili(1.35*hz):
				before = roof.rhythm.stamina
				regen_wait = roof.rhythm.rest
				roof._physics_process(dt)
				if roof.move != "Uppercut": break
			var regen := 25.*maxf(0.,dt*roof.cinematic.scale-regen_wait)
			var played: float = roof.combat_time-started_at
			check(played >= clip_time-.0001 and played <= clip_time+dt+.0001, "launch keeps full Uppercut recovery")
			check(roof.chain == 2 and roof.move == "Flip kick" and is_equal_approx(roof.rhythm.stamina,before+regen-10.), "real three-input route")
		elif scenario == "intercepted":
			check(roof.move == "Uppercut" and roof.victim == roof.targets[0], "route follows the body actually struck")
		elif scenario == "direction":
			check(roof.move in Catalog.options("hook",0) and roof.limb.begins_with("Left"), "fresh direction snapshot beats preference")
		else:
			check(roof.move == "Uppercut" and roof.rotation_bank.requested.is_empty(), "clear preference on "+scenario)
		roof.free()

# Use real input and hitstop. A second contact that passes against Guard
# in isolation can still miss a partner bent over by the opening hit.
func _studio_beats() -> void:
	for row in [["Inverted pair", "close", 340, 0], ["Rolling chop", "close", 40, 0],
			["Drive hook", "close", 180, 0],
			["Descending cross", "close", 340, 0], ["Dive and kick", "back", 340, KEY_S]]:
		for easy in [true, false]:
			var roof = _link_roof()
			if not roof: return
			roof.easy = easy
			var tier := Rhythm.tier(row[2])
			var pool := Catalog.candidates(row[1], tier)
			var earlier := {}
			for i in pool.find(row[0]): earlier[Moves.source_id(pool[i])] = true
			for i in earlier.size(): roof.rotation_bank.pick(row[1], tier, pool, [])
			_press_r(roof, row[2], row[3])
			roof._physics_process(1./60.)
			check(roof.move == row[0], "selected "+row[0])
			var final_hit: float = Moves.impact_time(roof.move, Moves.hit_count(roof.move)-1)/roof.rate
			check(roof.duration >= final_hit+Rhythm.RECOVERY[tier] and roof.duration >= Moves.TAKES[roof.move][3]/roof.rate-.0001, "full recovery for "+roof.move)
			for tick in 120:
				roof._physics_process(1./60.)
				if not roof.move: break
			check(roof.targets[0].hits == Moves.hit_count(row[0]), "all live beats of "+row[0])
			roof.free()

func _studio_bank() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../tools/combat/extra_takes.json")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var hashes := {}
	for row in manifest.takes:
		var id: String = row.motion_id
		var clip := Moves.STUDIO.get_animation(id)
		if id == "N3933":
			check(clip != null and not Moves.TAKES.has(row.name) and Moves.source_id("H21") == id,"vault source retained only for the full take")
			hashes[row.sha256] = true
			continue
		check(clip != null and Moves.source_id(row.name) == id, "Studio source "+id)
		if not clip: continue
		for key in ["motion_id", "source", "sha256", "first", "last"]:
			check(clip.get_meta(key) == row[key], id+" baked "+key)
		check(row.sha256.length() == 64 and not hashes.has(row.sha256), id+" unique CDN digest")
		hashes[row.sha256] = true
		var take: Array = Moves.TAKES[row.name]
		check(take[1] == 0 and take[2] == row.last-row.first and is_equal_approx(take[3], row.seconds), id+" cut")
		check(take[6] == row.damage and take[10] == row.finish, id+" damage and reaction")
		check(Moves.hit_count(row.name) == row.beats.size(), id+" all authored beats")
		for beat in row.beats.size():
			var at: float = (row.beats[beat][0]-row.first)*row.seconds/(row.last-row.first)
			check(is_equal_approx(at, Moves.impact_time(row.name, beat)) and Moves.limb_of(row.name, false, beat) == row.beats[beat][1], id+" beat offset")
		for pair in row.groups:
			var group: String = "close" if pair[0] == "ground" else pair[0]
			var level: int = pair[1] if group in Catalog.TECHNIQUES else Catalog.home(row.name)
			check(row.name in Catalog.candidates(group, level), id+" registered "+group)
	check(hashes.size() == Moves.STUDIO.get_animation_list().size(), "only approved spans")

func _warm_takes() -> void:
	var roof = _link_roof()
	if not roof: return
	var start := Engine.get_process_frames()
	await roof._warm_takes()
	var elapsed := Engine.get_process_frames()-start
	var prepared: AnimationLibrary = roof.body.hero.prepared
	for move in Moves.TAKES:
		var key := "training_"+str(move).replace(" ", "_")
		check(prepared.has_animation(key), move+" prepared")
		if Catalog.home(move) < 0: continue
		var clip := prepared.get_animation(key)
		check(clip.has_meta("strike_profile") and not prepared.has_animation(key+"_left"), move+" fitted once, mirror on demand")
		var fitted := Catalog.profile(roof.body.hero, move, false)
		check(is_same(fitted, clip.get_meta("strike_profile")), move+" reuses suit metadata")
		check(fitted.contacts.size() == Moves.hit_count(move) and is_equal_approx(fitted.recovery.x, fitted.contacts[-1].at)
			and is_equal_approx(fitted.recovery.y, clip.length), move+" complete contact and recovery span")
		for pair in [[fitted.entry, 0., 1./30.], [fitted.exit, clip.length, -1./30.]]:
			var frame: Dictionary = pair[0]
			check(frame.facing.is_finite() and is_finite(frame.angular_velocity), move+" fitted hips")
			var at := Moves.tip(roof.body.hero, clip, "LeftFoot", pair[1])
			var inward := Moves.tip(roof.body.hero, clip, "LeftFoot", pair[1]+pair[2])
			check(frame.positions.LeftFoot.is_equal_approx(at) and frame.velocities.LeftFoot.is_equal_approx((inward-at)/pair[2]), move+" fitted velocity")
	print("Warm takes ", prepared.get_animation_list().size(), " in ", elapsed, " frames")
	check(elapsed <= ceili(Moves.TAKES.size()/2.), "batch warm takes")
	roof.free()

func _tier_ownership() -> void:
	var names := {}
	var sources := {}
	var multi := 0
	var overlap := {}
	for move in Moves.TAKES:
		if not Moves.TAKES[move][6] or move == "Twip" or move in ArmStrikes.PATTERNS or move in Moves.SPECIAL_ATTACKS or move in Moves.REVIEW_ACTIONS or move in Moves.reviewed: continue
		var level := Catalog.home(move)
		check(level in [0,1,2], move+" has a standalone home")
		var source := Moves.source_id(move)
		if sources.get(source, level) != level: overlap[source] = true
		names[move] = level
		sources[source] = level
		if Moves.hit_count(move) > 1: multi += 1
	var neutral_counts := []
	var full_singles := Catalog.options("close", 3)
	for level in 3:
		var neutral := Catalog.options("close", level)
		neutral_counts.append(neutral.size())
		for group in ["mid", "far"]:
			check(Catalog.options(group, level) == neutral, "one standing cycle across distance")
		for move in neutral:
			var source := Moves.source_id(move)
			if sources[source] != level: overlap[source] = true
	var home_cross_jab := Catalog.home("Cross jab")
	var home_turning_heel := Catalog.home("Turning heel")
	check(names.size() == 64 and sources.size() == 56 and multi == 11, "ordinary inventory")
	for id in ["N3984","N3988","N3989","N3926","N6241","N3886","N6251"]:
		check(not Moves.STUDIO.has_animation(id) and not sources.has(id), "retired Studio take "+id)
	for id in ["homemade_skill03_04","scissor_kick_72b7b7f3","goalkeeper_drop_kick_df1bb868","Kicking","spot_skill03_03","gwen_skill05_01"]:
		check(not Moves.STRIKES.has_animation(id) and not sources.has(id), "retired player strike "+id)
	for id in ["Lead_Jab","Punching","Right_Hook","Hook_Punch"]:
		check(not Moves.TECHNIQUE.has_animation(id) and not sources.has(id), "retired player technique "+id)
	check(not Moves.SPECIAL.has_animation("Pivot counter") and not Moves.TECHNIQUE.has_animation("Spin_In_Place"), "retired special takes")
	check(Moves.STRIKES.has_animation("gwen_skill03_02") or Moves.EXTRA.has_animation("gwen_skill03_02") or Moves.BANK.has_animation("gwen_skill03_02"), "shared sweep and windmill source")
	for take in Moves.TAKES.values():
		check(take.slice(0,3) != ["gwen_skill03_02",19,50], "retired wheel pair edit")
	check(overlap.is_empty(), "%d sources overlap standalone tiers" % overlap.size())
	check(home_cross_jab == 0 and home_turning_heel == 2, "Cross jab Light, Turning heel Heavy")
	check(neutral_counts == [15,13,13], "standing cycles %s" % [neutral_counts])
	check(Catalog.options("down",0) == ["Floor press","Falling palm"], "distinct Light contacts against a downed opponent")
	check(full_singles.is_empty(), "Full has no singles")
	for group in Catalog.CONTEXT.keys() + Catalog.TECHNIQUES.keys():
		check(Catalog.options(group, 3).is_empty(), "no fourth pool for "+group)
	for level in 3:
		check(names.values().count(level) == [22,22,20][level] and sources.values().count(level) == [18,19,19][level], "name and source allocation %d" % level)

func _motion_cycle() -> void:
	var selector := Rotation.new(7)
	var eligible := Catalog.options("close", 0)
	var last := ""
	for round_index in 2:
		var cycle := {}
		for i in eligible.size():
			var next := Moves.source_id(selector.pick("close", 0, eligible, []))
			check(last != next, "no adjacent repeat across round %d" % round_index)
			last = next
			cycle[next] = true
		check(cycle.size() == eligible.size(), "exhaust the standing cycle exactly once")
	var blocked: String = eligible[0]
	var invalid_picks := 0
	var restored_seen := false
	for i in eligible.size()*4:
		var low := i%2 == 1
		var choices := Catalog.options("down" if low else "mid", 0).duplicate()
		if i < eligible.size(): choices.erase(blocked)
		var picked := selector.pick("down" if low else "mid", 0, choices, [])
		if picked not in choices: invalid_picks += 1
		if i >= eligible.size() and picked == blocked: restored_seen = true
	check(invalid_picks == 0 and restored_seen, "deferred strike rejoins compatible choices")
	var limbs := []
	for direction in [KEY_A, KEY_D]:
		var roof = _link_roof()
		if not roof: return
		_press_r(roof, 40, direction)
		roof._physics_process(1./60.)
		limbs.append(roof.limb)
		roof.free()
	check(limbs == ["LeftHand", "RightHand"], "A/D use opposite contact limbs")
	# A thin obstacle intersects the opening fist but leaves the centre
	# sightline and Cross jab clear. The same actor then drops and stands.
	var arena = _link_roof()
	if not arena: return
	arena.rotation_bank = Rotation.new(7)
	var partner: Partner = arena.targets[0]
	var obstacle := _box(arena.SITE+Vector3(0.,1.08,.86), Vector3(1.,.038,.05))
	await physics_frame
	var starts := []
	for low in [false, true, false, false]:
		partner.actor.stop()
		partner.state = "lie" if low else "guard"
		pose(partner, "Fall" if low else "Guard", 1. if low else 0.)
		_press_r(arena, 40)
		arena._physics_process(1./60.)
		starts.append(arena.move)
		check(arena.victim == partner, "retain lock while filtering strikes")
		var legal: Dictionary = arena._eligible(["Body one-two", "High snap", "Floor press"], "close", 0)
		if low: check(legal.keys() == ["Floor press"], "exclude high strikes over a prone target")
		elif is_instance_valid(obstacle): check(not legal.has("Body one-two"), "blocked fist is deferred")
		else: check(legal.has("Body one-two"), "unblocked fist is eligible again")
		arena.cancel()
		if low:
			obstacle.free()
			await physics_frame
	check(starts == ["Cross jab", "Floor press", "Silk hook", "Body one-two"], "physical cycle %s" % [starts])
	# Long cross is closer, but starts on the wrong planted foot. Between
	# compatible plants, Snap kick is a closer join than High snap.
	var striker: Striker = arena.body.hero
	var previous := Catalog.profile(striker, "Lead snap", false)
	var profiles := {}
	for name in ["Long cross", "High snap", "Snap kick"]:
		profiles[name] = Catalog.profile(striker, name, false)
	var matched := Rotation.new(7)
	matched.match_pose(previous, profiles, Basis.IDENTITY)
	check(matched.pick("close", 0, profiles.keys(), []) == "Snap kick", "fitted plant then limb distance")
	var linked := Rotation.new(7)
	linked.record_external("Snap kick")
	linked.record_external("Lead snap")
	linked.match_pose(previous, profiles, Basis.IDENTITY)
	check(linked.pick("close", 0, profiles.keys(), []) == "Snap kick", "best fitted transition before recent history from other contexts")
	arena.body.anchor = {"point": Vector3.UP*4.}
	striker.web_left = true
	var free: Dictionary = arena._eligible(["Falling palm","High snap"], "swing", 0)
	check(free.keys() == ["High snap"], "a held swing wrist stays occupied")
	var rig := striker.rig
	rig.set_bone_name(striker.bone("LeftHand"), "Unavailable")
	check(Catalog.profile(striker, "Lead snap", true).is_empty(), "missing fitted limb is ineligible")
	arena.free()

func _pools() -> void:
	var playable := {}
	var hashes := {}
	for source in Moves.STRIKES.get_animation_list():
		var clip := Moves.STRIKES.get_animation(source)
		if not clip.has_meta("sha256"): continue
		var digest: String = clip.get_meta("sha256")
		check(digest.length() == 64 and not hashes.has(digest), source+" has a distinct FBX")
		hashes[digest] = true
	check(hashes.size() == 20, "All 20 additional FBX takes are present")
	var sources := {}
	var additions := {}
	for place in ["close","mid","far"] + Catalog.CONTEXT.keys() + Catalog.TECHNIQUES.keys():
		var repeats := []
		for level in 3:
			var pool := Catalog.candidates(place, level)
			var unique := {}
			for name in pool:
				if place not in Catalog.TECHNIQUES:
					check(Catalog.home(name) == level, name+" standalone home in "+place)
				var id := Moves.source_id(name)
				unique[id] = true
				sources[id] = true
				if Moves.STUDIO.has_animation(Moves.TAKES[name][0]):
					additions[id] = true
					check(Moves.impact_time(name) > .035 and Moves.impact_time(name, Moves.hit_count(name)-1) < Moves.TAKES[name][3], name+" contacts in fitted span")
			var floor_count := 3 if place in Moves.DIRECTIONS.values() or place in Catalog.TECHNIQUES else 1
			if place in ["close","mid","far"]: floor_count = [15,13,13][level]
			check(unique.size() >= floor_count, "%s level %d has %d sources" % [place,level,unique.size()])
			var rotation := Rotation.new(7)
			var seen := {}
			var cycle := {}
			var last := ""
			var first_repeat := 0
			for press in unique.size()*maxi(4, pool.size()-unique.size()+1):
				# A preferred cut cannot monopolize a source with several edits.
				var move := rotation.pick(place, level, pool, [pool[0]])
				var id := Moves.source_id(move)
				check(move in pool and Moves.TAKES[move][6] > 0, "%s has %s" % [place, move])
				check(unique.size() == 1 or id != last, "%s repeats %s" % [place, move])
				if first_repeat == 0 and cycle.has(id): first_repeat = press+1
				if cycle.size() == unique.size(): cycle.clear()
				check(not cycle.has(id), "%s exhausts sources before recycling %s" % [place, id])
				cycle[id] = true
				seen[move] = true
				playable[move] = true
				last = id
			check(first_repeat == unique.size()+1, "first repeat in "+place)
			repeats.append(first_repeat)
			check(seen.size() == pool.size(), place+" has no starved cuts")
		print("First repeated source (1-based) ", place, " ", repeats)
	print("Playable ", playable.size(), " moves, ", sources.size(), " sources, ", additions.size(), " new")
	check(sources.size()-additions.size() == 42 and playable.size()-additions.size() == 50, "original sources and edits")
	check(additions.size() == 14 and sources.size() == 56 and Moves.FOLLOW_UPS.keys().filter(func(id): return id not in Moves.reviewed).size() == 17, "playable expansion")
	check(Moves.source_id("Cross") == Moves.source_id("Cross jab"), "one take")
	var arms := ArmStrikes.new()
	var bank := Rotation.new(7)
	for i in 5:
		var special := arms.choose(bank)
		if special:
			check(sources.has(Moves.source_id(special)), "arm pattern uses existing source")
			playable[special] = true
	for name in Moves.TAKES:
		if Moves.TAKES[name][6] and name != "Twip":
			check(playable.has(name) or (name in Moves.reviewed and Moves.REVIEWED.has_animation(name)) or (name in Moves.REVIEW_ACTIONS and Moves.GWEN.has_animation(Moves.TAKES[name][0])) or (name in Moves.SPECIAL_ATTACKS and Moves.SPECIAL.has_animation(name)), name+" can be selected in play")
	for name in Moves.FOLLOW_UPS:
		var count := Moves.hit_count(name)
		check(absf(Moves.beat_power(name, 32)*count-40.) <= count*.5, name+" shares one damage budget")
	for key in Moves.DIRECTIONS:
		for level in 3:
			var first := Rotation.new(7).pick(Moves.DIRECTIONS[key], level, Catalog.candidates(Moves.DIRECTIONS[key], level), [])
			check(Catalog.home(first) == level and first == Catalog.options(Moves.DIRECTIONS[key], level)[0], "Directional opener "+first)
		check(Moves.family("close",key) == Moves.DIRECTIONS[key], "Direction %s" % key)
		check(Moves.family("juggle",key) == "juggle", "Aerial context takes priority")
	check(Moves.spot(1., 0., false, false) == "close" and Moves.spot(2., 0., false, false) == "mid" and Moves.spot(3.5, 0., false, false) == "far", "Distance bands")
	check(Moves.spot(1., 1., true, true) == "below" and Moves.spot(1., 0., true, false) == "behind" and Moves.spot(1., 0., false, true) == "side", "Angles")
	check(Moves.damage(20, 0., false, 1.5) == 30 and Moves.damage(25, 100., true) == 58 and Moves.damage(25, -9., false) == 25, "Damage")

func _rotation_session() -> void:
	var roof = _link_roof()
	if not roof: return
	roof.rotation_bank = Rotation.new(7)
	var pair := ["Body one-two", "Cross jab"]
	var before: String = roof.rotation_bank.pick("close", 0, pair, [])
	roof._clear_crew()
	check(roof.rotation_bank.pick("mid", 0, pair, [before]) != before, "crew and range retain progress")
	check(roof.rotation_bank.pick("down", 0, ["Floor press"], []) == "Floor press", "singleton fallback")
	var selector := Rotation.new(7)
	pair = ["Rising kick", "Inverted pair"]
	check(selector.pick("up", 2, pair, []) == "Rising kick", "authored opener")
	selector.pick("juggle", 2, ["Inverted pair"], [])
	check(selector.pick("up", 2, pair, []) == "Rising kick", "defer sole unused repeat")
	check(selector.pick("up", 2, pair, []) == "Inverted pair", "keep deferred source")
	for group in ["close","mid","far"]:
		selector.pick(group, 1, ["Drive hook", "Armada", "Side kick"], [])
	check(selector.buckets.ground1.used.size() == 3, "one ground bucket across range")
	var contexts := ["close","hook","up","juggle","catch","back","down","pull","zip","swing","above","below","side","behind"]
	roof.rotation_bank = Rotation.new(7)
	var history := PackedStringArray()
	var seen := {}
	var seen_moves := {}
	var legal_moves := {}
	var last := ""
	var repeats := 0
	var first_source := 0
	var repeated_window := ""
	var first_sequence := 0
	var sources := {}
	for i in 1800:
		if i and i%60 == 0: roof._clear_crew()
		var group: String = contexts[i%contexts.size()]
		var level := floori(float(i)/contexts.size())%3
		var pool := Catalog.candidates(group, level)
		for option in pool: legal_moves[option] = true
		var move: String = roof.rotation_bank.pick(group, level, pool, Links.preferred(last, group, level))
		var id := Moves.source_id(move)
		check(move in pool, "legal mixed selection")
		if last and Moves.source_id(last) == id: repeats += 1
		if not first_source and sources.has(id): first_source = i+1
		sources[id] = true
		seen_moves[move] = true
		last = move
		history.append(id)
		if history.size() == 4:
			var sequence := ",".join(history)
			if not first_sequence and seen.has(sequence):
				first_sequence = i+1
				repeated_window = sequence
			seen[sequence] = true
			history.remove_at(0)
	print("Mixed 1800 draws: ", seen_moves.size(), " moves, first repeated source ", first_source,
		", first repeated sequence ends at ", first_sequence, " (", repeated_window, "), adjacent repeats ", repeats,
		", unique windows ", seen.size(), "/1797 = ", seen.size()/1797.)
	check(repeats == 0 and seen.size()/1797. >= .95, "mixed session")
	check(seen_moves.size() == legal_moves.size(), "no starved cuts")
	for i in 64: roof.rotation_bank.pick("close", 0, Catalog.candidates("close", 0), [])
	check(roof.rotation_bank.windows.size() == 1800 and roof.rotation_bank.sequences.size() <= 1800 and roof.rotation_bank.triples.size() <= 1800, "bounded sequence history")
	roof.free()

func _dodges(striker: Striker) -> void:
	var input := Dodge.new()
	check(not input.press(KEY_W, 0), "First tap moves")
	check(not input.press(KEY_W, 50), "Holding a key cannot dodge")
	input.release(KEY_W)
	check(not input.press(KEY_D, 120), "Changing direction cannot dodge")
	input.release(KEY_D)
	check(not input.press(KEY_D, 380), "Late press starts another pair")
	input.release(KEY_D)
	check(input.press(KEY_D, 600), "Same key twice dodges")
	input.release(KEY_D)
	check(not input.press(KEY_D, 700), "A triple tap triggers only once")
	input.release(KEY_D)
	input.clear_tap()
	check(not input.press(KEY_D, 750), "Cancelled tap cannot trigger later")
	check(not Dodge.evades(0.) and Dodge.evades(.15) and not Dodge.evades(.32), "Dodge has exposed start and recovery")
	var seen := {}
	var directions := {KEY_W: Vector3.FORWARD, KEY_S: Vector3.BACK, KEY_A: Vector3.LEFT, KEY_D: Vector3.RIGHT}
	for key in directions:
		for i in 2:
			var row := input.choose(key, Vector3.FORWARD)
			var name: String = row[0]
			check(input.travel.normalized().is_equal_approx(directions[key]), name+" moves in the pressed direction")
			var original := Dodge.BANK.get_animation(name)
			var hash: String = original.get_meta("sha256")
			check(hash.length() == 64 and not seen.has(hash), name+" has a distinct CDN take")
			seen[hash] = true
			var clip := Moves.fit(striker, name, row[1])
			check(clip.get_track_count() == 23, name+" binds the whole body")
			for t in clip.get_track_count():
				if clip.track_get_type(t) != Animation.TYPE_POSITION_3D: continue
				var first := clip.position_track_interpolate(t, 0.)
				var middle := clip.position_track_interpolate(t, clip.length*.5)
				check(first.slide(Vector3.UP).is_equal_approx(middle.slide(Vector3.UP)), name+" has no duplicate horizontal root travel")
			for hz in [30, 60, 120]:
				var distance := 0.
				var dt := 1./float(hz)
				for k in ceili(clip.length*hz):
					distance += Dodge.progress((k+1)*dt/clip.length)-Dodge.progress(k*dt/clip.length)
				check(is_equal_approx(distance, 1.), name+" completes its travel at %d Hz"%hz)
	check(seen.size() == 8, "Eight dodge sources")

## Every strike in every pool must meet the real capsules from its authored reach.
func _contacts(henry: Target) -> void:
	var striker := Striker.new(load(ProjectSettings.globalize_path("res://").path_join("../tools/fixtures/striker.scn")))
	root.add_child(striker)
	_dodges(striker)
	for mirror in [false, true]:
		for move in Moves.TAKES:
			var take: Array = Moves.TAKES[move]
			var source: Animation = Moves.source(take)
			check(source.length + .001 >= maxf(take[1], take[2])/30., move + " source length")
			if not take[6] or move == "Twip": continue
			check(Moves.impact_time(move) > .035, move+" has windup before the sweep")
			# Actual accessory sweeps run against all six scenes in arm_strike_test.
			if move in ArmStrikes.PATTERNS: continue
			var bank: AnimationLibrary = striker.actor.get_animation_library("")
			if bank.has_animation(move): bank.remove_animation(move)
			bank.add_animation(move, Moves.fit(striker, move, mirror))
			striker.actor.play(move)
			var previous := -1.
			for beat in Moves.hit_count(move):
				var at := Moves.impact_time(move, beat)
				check(at > previous and at < take[3], move+" contact order")
				previous = at
				var limb := Moves.limb_of(move, mirror, beat)
				striker.position = Vector3.ZERO
				striker.actor.seek(at, true)
				striker.rig.force_update_all_bone_transforms()
				var tip_at := Moves.tip(striker, bank.get_animation(move), limb, at)
				var fitted: Dictionary = Catalog.profile(striker, move, mirror).contacts[beat]
				check(fitted.limb == limb and fitted.tip.is_equal_approx(tip_at) and is_equal_approx(fitted.reach, tip_at.z), move+" projected reach")
				check(tip_at.distance_to(striker.joint(limb)) < .01, "%s tip is measured from the clip" % move)
				for place in ["close","mid","far"] + Catalog.CONTEXT.keys() + Catalog.TECHNIQUES.keys():
					if not [0,1,2].any(func(level): return move in Catalog.candidates(place,level)): continue
					var down: bool = place == "down"
					# A dragged body is bent over, so test the pull against that pose too.
					pose(henry, {"down":"Fall", "catch":"Fall", "juggle":"Fall", "pull":"Stagger"}.get(place, "Guard"), {"down":1., "catch":.4, "juggle":.2, "pull":.35}.get(place, 0.))
					henry.rotation.y = 0. if place == "behind" else PI
					# Stand where the game's lunge would put the player.
					var loose: bool = place in ["down","catch","juggle"]
					var aim := henry.core()
					striker.position = Vector3(aim.x-tip_at.x, 0., aim.z-tip_at.z-(.05 if loose else .1))
					if place in ["catch","juggle"]: striker.position.y = aim.y - tip_at.y
					elif place in ["above","swing","zip"]: striker.position.y = clampf(tip_at.y,.7,1.4) - tip_at.y
					elif place == "below": striker.position.y = -.5
					var fist := .13 if limb.ends_with("Foot") else .10
					var spot := striker.position
					for row in [["easy", .12, 0.], ["hard", .07, 0.], ["out of range", .12, 1.9 if place == "down" else 1.]]:
						striker.position = spot + Vector3.FORWARD*row[2]
						var met := _swing(henry, striker, move, limb, fist + row[1], loose, beat)
						if row[2]: check(met < 0, "%s hits him from a metre too far, %s" % [move, place])
						else: check(met >= 0, "%s misses him from %s%s on %s" % [move, place, " mirrored" if mirror else "", row[0]])
						if row[0] == "hard" and not mirror: print("  %-15s %-7s %s" % [move, place, Hitbox.NAMES[Hitbox.PARTS[met][3]] if met >= 0 else "MISS"])
	henry.rotation.y = 0.
	striker.free()

## The game's own contact window, one physics tick at a time.
func _swing(henry: Target, striker: Striker, move: String, limb: String, size: float, loose: bool, beat: int) -> int:
	var old := Vector3.INF
	var late := -.035
	while late < .075:
		striker.actor.seek(Moves.impact_time(move, beat)+late, true)
		striker.rig.force_update_all_bone_transforms()
		var tip := striker.joint(limb)
		var skip := 0 if loose else Hitbox.intent(tip.y, late)
		var met := Hitbox.sweep(henry.rig, old, tip, size, skip) if old.is_finite() else -1
		if met < 0: met = Hitbox.sweep(henry.rig, striker.joint(limb.replace("Hand","ForeArm").replace("Foot","Leg")), tip, size, skip)
		if met >= 0: return met
		old = tip
		late += 1./60.
	return -1

func _states(henry: Target) -> void:
	for row in [["light",Hitbox.BODY,"react"],["light",Hitbox.LEG,"react"],["heavy",Hitbox.HEAD,"fall"],["web",Hitbox.ARM,"react"],["down",Hitbox.BODY,"fall"],["launch",Hitbox.LEG,"fall"]]:
		henry.reset()
		henry.hit(22, Vector3.FORWARD * 8., row[0], row[1])
		check(henry.state == row[2] and henry.velocity.length() > 5., "%s reaction" % [row])
		check(henry.global_basis.z.dot(Vector3.BACK) > .99, "%s faces the blow" % [row])
	henry.reset()
	henry.hit(22, Vector3.FORWARD * 8., "heavy", Hitbox.HEAD)
	check(henry.actor.current_animation == "Headshot", "His own headshot take")
	henry.reset()
	henry.set_heavy(true)
	henry.hit(22, Vector3.FORWARD * 11., "heavy")
	check(henry.velocity.length() < 6., "Heavy resistance")
	henry.set_heavy(false)
	henry.reset()
	for part in Hitbox.PARTS.size():
		var span := Hitbox.ends(henry.rig, part)
		var at: Vector3 = henry.rig.global_transform * ((span[0]+span[1])*.5)
		henry.web(part, at, Vector3.FORWARD)
		henry.splat.force_update_transform()
		var offset := henry.web_disc.position - (henry.rig.global_transform * henry.rig.get_bone_global_pose(Hitbox.PARTS[part][0])).affine_inverse()*at
		check(offset.length() >= Hitbox.PARTS[part][2], "Web reaches the capsule surface on part %d" % part)
		check(henry.primed and henry.splat.visible and henry.splat.bone_idx == Hitbox.PARTS[part][0], "Web sticks to part %d" % part)
	henry.begin_pull()
	henry.step(.1, Vector3(0, 0, 8))
	check(henry.pulled and henry.velocity.z > 5., "Pull travels toward the player")
	henry.stun()
	check(henry.state == "stun" and henry.velocity.is_zero_approx(), "Arrives stunned")
	henry.step(Target.WEB_TIME, Vector3.ONE)
	check(not henry.splat.visible and not henry.primed, "Web expires")

	henry.restrain()
	henry.hit(12, Vector3.RIGHT * 10., "heavy")
	check(henry.bound == 2. and henry.velocity.is_zero_approx(), "Arm volley holds through subsequent hits")
	henry.step(2.1, Vector3.ONE)
	check(henry.bound == 0., "Arm volley releases")
	henry.restrain()
	henry.reset()
	check(henry.bound == 0., "Reset releases restraint")
