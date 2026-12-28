extends SceneTree
## From the repository root, with a Godot 4 debug/editor executable:
## godot --headless --path game --script "$PWD/tools/combat_test.gd"
const Dodge = preload("res://combat/dodge.gd")
const Rhythm = preload("res://combat/rhythm.gd")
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
	var model: Node3D
	var rig: Skeleton3D
	var motion_neutral := []
	var actor := AnimationPlayer.new()
	var player := actor
	var prepared := AnimationLibrary.new()
	var training_heading := Vector3.ZERO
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
	_pools()
	_links()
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
	check(o.catch_scale() == .38, "first real catch")
	o.release()
	check(o.catch_scale() == .5, "second catch")
	o.release()
	o.update(.1, true, 8.)
	check(not o.assisted() and o.catch_scale() == 1., "escape")
	check(is_equal_approx(tap.y, 8.4) and is_equal_approx(full.y, 23.1), "jump lift")
	check(running.slide(Vector3.UP).is_equal_approx(incoming + .6 * (normal.slide(Vector3.UP) - incoming)), "added drive")
	check(normal.is_equal_approx(Vector3.FORWARD * 29. + Vector3.UP * 34.36), "normal running launch")
	check(is_equal_approx(running.y, .7 * normal.y), "running lift")
	for limit in ["time", "distance"]:
		o.reset()
		o.update(0., true, 15.)
		o.attach(false)
		o.update(7.99 if limit == "time" else 0., false, 22.)
		var before := o.assisted() and o.line_scale() == .38
		o.update(.01 if limit == "time" else 0., false, 22. if limit == "time" else 22.01)
		var after := o.assisted() or o.line_scale() != 1.
		check(before and not after, "opening expiry")
		o.update(.1, true, 8.)
		check(not o.assisted(), "spent until crew replacement")
	o.reset()
	o.attach(false)
	o.update(.1, true, 8.)
	check(o.line_scale() == 1., "existing line unchanged")
	o.detach()
	o.attach(true)
	check(o.line_scale() == 1., "pole unchanged")
	o.detach()
	o.attach(false)
	check(o.line_scale() == .38, "only fresh web catches count")
	o.detach()
	var menu := [true]
	o.blocked = func(): return menu[0]
	o.suspend()
	check(not o.assisted(), "menu suspends assist")
	menu[0] = false
	o.attach(false)
	check(o.line_scale() == .5, "held web on first tick back, before training updates")
	o.update(.1, false, 19.)
	check(o.catch_scale() == .5, "menu and lost sight preserve remaining catch")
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
	check(o.line_scale() == .5, "second line retains reduced push")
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
	meter.ultimate = Rhythm.BARRAGE_WAIT
	meter.tick(29.)
	check(meter.ultimate == 1., "Barrage waits thirty seconds")
	meter.tick(1.)
	check(meter.ultimate == 0., "Barrage ready")

# Stand in for the traversal systems and host while running the real input,
# physics, target selection, playback and contact code on the striker rig.
class LinkPlayer extends CharacterBody3D:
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
	var hero: Striker
	var camera := Camera3D.new()
	var combat_opening := Opening.new()
	var grounded := true
	var combat_dodging := false
	var reeling := false
	var preview_mode := false
	var ui_pointer := false
	var dash_age := 2.
	var facing := Vector3.BACK
	var _move_intent := Vector3.ZERO
	var anchor := {}
	var wall_run := {"active": false}
	var grind := wall_run
	var thread_gap := wall_run
	var sling := wall_run
	var pole := wall_run
	var facade := wall_run
	var flow := {"wings": wall_run}
	var actions := {"skim": false, "goal": false}
	var flair := {"move": -1}
	var access := self
	var web_moves := self
	var street := self
	func active() -> bool: return false
	func pulling() -> bool: return false
	func zipping() -> bool: return false
	func carrying() -> bool: return false

# Keep the practice partner within reach for all beats of a long take.
class Partner extends Henchman:
	func step(_dt: float, _player_pos: Vector3) -> void:
		previous = global_position

func _link_roof():
	# As in henchman_test, the exported strand textures are unavailable here.
	var training := GDScript.new()
	training.source_code = FileAccess.get_file_as_string("res://combat/training.gd").replace(
		'const Silk = preload("res://web_rig.gd")', """class WebRig3D extends Node3D:
	var render_thin_strand := false
	var strand_scale := 1.
	func clear_visual(): pass
	func prepare_surface(_from, _to): pass
""").replace("Silk.new()", "WebRig3D.new()")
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

func _links() -> void:
	check(not Links.ready(.18,.12,.40,0,true,true,false) and Links.ready(.20,.12,.40,0,true,true,false), "light link")
	for tier in 4:
		var threshold: float = .12 + .28*[.25,.30,.40,.45][tier]
		check(not Links.ready(threshold-.001,.12,.40,tier,true,true,false) and Links.ready(threshold+.001,.12,.40,tier,true,true,false), "tier %d recovery" % tier)
	check(not Links.ready(.30,.12,.40,0,false,true,false) and not Links.ready(.30,.12,.40,0,true,false,false), "respect remaining beats and misses")
	check(not Links.ready(.30,.12,.40,0,true,true,true), "stale hit")
	for row in [["Cross","mid",1,"Body one-two"], ["Body one-two","close",2,"Power hook"],
			["Straight","up",0,"Uppercut"], ["Uppercut","juggle",0,"Flip kick"],
			["Body one-two","back",1,"Side kick"], ["Side kick","down",2,"Palm slam"],
			["Cross jab","hook",1,"Double hook"], ["Double hook","far",2,"Turning heel"]]:
		check(row[3] in Links.preferred(row[0],row[1],row[2]), "route "+row[3])
	check(Links.preferred("Cross","hook",1).is_empty() and Links.preferred("Cross","close",2).is_empty(), "respect family and charge")
	_buffered_strikes()
	_link_routes()
	_link_gates()

func _link_gates() -> void:
	var roof = _link_roof()
	if not roof: return
	_press_r(roof)
	for tick in 40:
		roof._physics_process(.01)
		if roof._ready_for_next(): break
	check(roof.move == "Cross" and roof._ready_for_next() and not roof._can_dodge(), "only melee takes the early cancel")
	for tick in 5: roof._physics_process(.01)
	check(roof._can_dodge(), "original dodge window")
	roof.cancel()
	roof.rhythm = Rhythm.new()
	roof.tether = roof.targets[0]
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
	roof.tether = roof.targets[0]
	roof.tether.set_heavy(true)
	roof._start_pull()
	_press_r(roof)
	roof._physics_process(1./60.)
	check(roof.move == "Split kicks" and roof.web == roof.Web.PULLING, "heavy zip starts a two-beat attack")
	_press_r(roof)
	roof._physics_process(1./60.)
	check(roof.move == "Split kicks" and roof.pending == KEY_R and roof.rhythm.stamina == 95., "zip arrival cannot cancel a strike before contact")
	for tick in 45:
		roof._physics_process(1./60.)
		if roof.move != "Split kicks": break
	check(roof.targets[0].hits == 2 and not roof.pending and roof.rhythm.stamina == 90., "zip finishes both beats before follow-up")
	roof.free()

func _buffered_strikes() -> void:
	for scenario in ["link", "cancel", "exhausted", "expired", "whiff"]:
		var roof = _link_roof()
		if not roof: return
		roof.rotations.ground2 = Moves.pool("close",2).find("Triple wheel")
		_press_r(roof, 340)
		roof._physics_process(.01)
		check(roof.move == "Triple wheel" and roof.rhythm.stamina == 82., "one heavy start")
		for tick in 60:
			if roof.age >= .42: break
			roof._physics_process(.01)
		var partner: Henchman = roof.targets[0]
		check(roof.beat == 2 and partner.hits == 2 and not roof._ready_for_next(), "both early beats before buffer")
		if scenario == "whiff": partner.position += Vector3.RIGHT*5.
		roof.rhythm.stamina = 0. if scenario == "exhausted" else 100.
		roof.rhythm.rest = 2.
		_press_r(roof)
		if scenario == "expired": roof.duration += .4
		var starts := 0
		var idle_between := false
		var refused := false
		var elapsed := 0.
		for tick in 70:
			if roof.freeze > 0. and roof.move == "Triple wheel" and partner.hits == 3:
				# A 100 ms stop plus 240 ms of motion to the heavy link.
				roof.freeze = .10
				if scenario == "cancel": roof.body.dash_started.emit()
				else:
					roof._physics_process(.10)
					elapsed += .10
			roof._physics_process(.01)
			elapsed += .01
			if starts == 0 and roof.move == "": idle_between = true
			if roof.rhythm.exhaustion > 0.: refused = true
			if roof.move != "" and roof.age == 0.:
				starts += 1
				check(partner.hits == 3 and is_equal_approx(elapsed,.34), "Triple wheel completes before link at %.2f" % elapsed)
				check(roof.previous_tip.is_equal_approx(roof._joint(roof.limb)), "seed new limb")
		if scenario == "link":
			check(starts == 1 and roof.rhythm.stamina == 95. and not idle_between and not roof.pending, "one buffered light")
		else:
			check(starts == 0 and not roof.pending, "no ghost on "+scenario)
			if scenario == "exhausted": check(refused and roof.rhythm.stamina == 0., "no payment on exhaustion")
			if scenario == "whiff": check(partner.hits == 2 and idle_between, "final miss takes full recovery")
		roof.free()

func _link_routes() -> void:
	for scenario in ["neutral", "direction", "interrupted", "expired", "different", "intercepted"]:
		var roof = _link_roof()
		if not roof: return
		_press_r(roof)
		roof._physics_process(.01)
		if scenario == "intercepted":
			_add_partner(roof, roof.targets[0].position)
			roof.targets.reverse()
		for tick in 20:
			roof._physics_process(.01)
			if roof.freeze > 0.: break
		check(roof.move == "Cross" and roof.chain == 1, "real opener contact")
		if scenario == "intercepted":
			check(roof.victim == roof.targets[1] and roof.targets[0].hits == 1, "second body intercepts opener")
			roof.targets[1].position += Vector3.RIGHT*6.
		roof.rotations.ground1 = 1
		if scenario == "interrupted": roof.cancel()
		if scenario == "expired":
			for tick in 130: roof._physics_process(.01)
		if scenario == "different":
			_add_partner(roof, roof.targets[0].position)
			roof.targets[0].position += Vector3.RIGHT*6.
		_press_r(roof, 180, KEY_A if scenario == "direction" else 0)
		roof.last_direction = KEY_S
		for tick in 40:
			roof._physics_process(.01)
			if roof.move != "Cross": break
		if scenario == "neutral":
			check(roof.move == "Body one-two" and roof.rhythm.stamina == 85., "confirmed preference before cursor")
			for tick in 50:
				roof._physics_process(.01)
				if roof.chain == 3: break
			_press_r(roof,340)
			for tick in 40:
				roof._physics_process(.01)
				if roof.move != "Body one-two": break
			check(roof.chain == 3 and roof.move == "Power hook" and roof.rhythm.stamina == 67., "real three-input route")
		elif scenario == "intercepted":
			check(roof.move == "Body one-two" and roof.victim == roof.targets[0], "route follows the body actually struck")
		elif scenario == "direction":
			check(roof.move == "Double hook" and roof.mirrored, "fresh direction snapshot beats preference")
		else:
			check(roof.move == "Drive", "clear preference on "+scenario)
		roof.free()

func _pools() -> void:
	var playable := {}
	var hashes := {}
	for source in Moves.STRIKES.get_animation_list():
		var clip := Moves.STRIKES.get_animation(source)
		if not clip.has_meta("sha256"): continue
		var digest: String = clip.get_meta("sha256")
		check(digest.length() == 64 and not hashes.has(digest), source+" has a distinct FBX")
		hashes[digest] = true
	check(hashes.size() >= 23, "All 23 additional FBX takes are present")
	for place in Moves.SETS:
		for level in 4:
			var pool: Array = Moves.pool(place, level)
			if place in ["close","mid","far"]:
				var unique := {}
				for name in pool: unique[Moves.TAKES[name][0]] = true
				check(unique.size() >= [20,24,28,32][level], "%s level %d has %d sources" % [place,level,unique.size()])
			var last := ""
			var seen := {}
			for press in pool.size()*2:
				var move := Moves.strike(place, level, press, last)
				check(move in pool and Moves.TAKES[move][6] > 0, "%s has %s" % [place, move])
				check(pool.size() == 1 or move != last, "%s repeats %s" % [place, move])
				seen[move] = true
				playable[move] = true
				last = move
			check(seen.size() == pool.size(), place + " plays its whole pool")
	for name in Moves.TAKES:
		if Moves.TAKES[name][6] and name != "Twip":
			check(playable.has(name), name+" can be selected in play")
	check(Moves.FOLLOW_UPS.size() >= 11, "At least eleven multi-contact attacks")
	for name in Moves.FOLLOW_UPS:
		var count := Moves.hit_count(name)
		check(absf(Moves.beat_power(name, 32)*count-40.) <= count*.5, name+" shares one damage budget")
	for key in Moves.DIRECTIONS:
		for level in 4:
			var first: String = Moves.pool(Moves.DIRECTIONS[key], level)[0]
			check(Moves.hit_count(first) >= 2, "Directional combo opener "+first)
		check(Moves.family("close",key) == Moves.DIRECTIONS[key], "Direction %s" % key)
		check(Moves.family("juggle",key) == "juggle", "Aerial context takes priority")
	check(Moves.spot(1., 0., false, false) == "close" and Moves.spot(2., 0., false, false) == "mid" and Moves.spot(3.5, 0., false, false) == "far", "Distance bands")
	check(Moves.spot(1., 1., true, true) == "below" and Moves.spot(1., 0., true, false) == "behind" and Moves.spot(1., 0., false, true) == "side", "Angles")
	check(Moves.damage(20, 0., false, 1.5) == 30 and Moves.damage(25, 100., true) == 58 and Moves.damage(25, -9., false) == 25, "Damage")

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
			check(Moves.impact_time(move) < .27, move + " starts fast enough")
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
				check(tip_at.distance_to(striker.joint(limb)) < .01, "%s tip is measured from the clip" % move)
				for place in Moves.SETS:
					if not Moves.SETS[place].any(func(pool): return move in pool): continue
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
	check(henry.bound == 2. and henry.velocity.is_zero_approx(), "Barrage holds through subsequent hits")
	henry.step(2.1, Vector3.ONE)
	check(henry.bound == 0., "Barrage releases")
	henry.restrain()
	henry.reset()
	check(henry.bound == 0., "Reset releases restraint")
