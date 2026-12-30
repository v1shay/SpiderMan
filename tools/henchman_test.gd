extends SceneTree
## Henchmen on a bare physics roof, against a stand-in player.
## godot --headless --fixed-fps 60 --path game --script "$PWD/tools/henchman_test.gd"
const Henchman = preload("res://combat/henchman.gd")
const Squad = preload("res://combat/squad.gd")
const Catalog = preload("res://combat/catalog.gd")
const Moves = preload("res://combat/moves.gd")
const Rhythm = preload("res://combat/rhythm.gd")
const DashContact = preload("res://combat/dash_contact.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const DT := 1./60.
var failures := 0

class Player extends Node3D:
	var velocity := Vector3.ZERO
	var grounded := true
	var camera := Camera3D.new()

class Arena extends Node3D:
	var body := Player.new()
	var burst_mesh := BoxMesh.new()
	var easy := true
	var open := true
	var hits: Array = []
	func _ray(a: Vector3, b: Vector3) -> Dictionary:
		return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	func player_open() -> bool: return open
	func hurt(kind: String, amount: int, _way: Vector3, _at: Vector3, source = null) -> void: hits.append([kind, amount, source])

var arena: Arena
var squad: Squad
var men: Array = []
var wall: StaticBody3D

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func block(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	root.add_child(body)
	return body

func _initialize() -> void:
	call_deferred("run")

func tick(count: int, each := Callable()) -> void:
	for i in count:
		await physics_frame
		if each.is_valid(): each.call(i)
		arena.body.global_position += arena.body.velocity*DT
		squad.step(DT)
		for man in men: man.step(DT, arena.body.global_position)

func crew(places: Array, player: Vector3) -> void:
	for man in men: man.free()
	men.clear()
	squad.clear()
	arena.hits.clear()
	arena.open = true
	arena.body.velocity = Vector3.ZERO
	arena.body.grounded = true
	arena.body.global_position = player
	for at in places:
		var man := Henchman.new()
		man.squad = squad
		man.position = at
		root.add_child(man)
		man.setup(at, false)
		men.append(man)
		squad.members.append(man)

func run() -> void:
	seed(7)
	# A 30 m roof with a low wall across part of it.
	block(Vector3(0,-1,0), Vector3(30,2,30))
	wall = block(Vector3(-6,1.5,0), Vector3(8,3,.6))
	arena = Arena.new()
	root.add_child(arena)
	arena.add_child(arena.body)
	arena.body.add_child(arena.body.camera)
	squad = Squad.new()
	arena.add_child(squad)
	squad.setup(arena)
	await physics_frame
	squad.nav.setup(Vector3.ZERO)
	await tick(40)
	check(squad.nav.ready and squad.nav.open.size() > 500, "Roof mapped, %d cells" % squad.nav.open.size())
	check(not squad.nav.walkable(Vector3(14.6,0,0)) and not squad.nav.walkable(Vector3(-6,0,0)), "Edge and wall are closed")
	var around: PackedVector3Array = squad.nav.path(Vector3(-6,0,4), Vector3(-6,0,-4))
	check(around.size() >= 2, "Path goes round the wall")
	await _strikes()
	await _shots()
	await _mind()
	await _group()
	await _learning()
	_balance()
	_dash_contacts()
	_dash_order()
	await _dash_training()
	await _dash_landing()
	await _twip_push()
	await _broken_reels()
	print("Henchman checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _dash_contacts() -> void:
	var start := Vector3(3,.16,3)
	var end := Vector3(3,.16,-3)
	crew([Vector3(3,.02,1), Vector3(3,.02,-1), Vector3(-6,.02,-1)], start)
	var near: Henchman = men[0]
	var heavy: Henchman = men[1]
	heavy.set_heavy(true)
	for man in men: man.actor.advance(0.)
	var dash := DashContact.new()
	var first := dash.collect(1, start, end, [heavy,near], arena._ray)
	var again := dash.collect(1, start, end, [near,heavy], arena._ray)
	var next := dash.collect(2, start, end, [near,heavy], arena._ray)
	var covered := dash.collect(3, Vector3(-6,.16,3), Vector3(-6,.16,-3), men, arena._ray)
	var miss := dash.collect(4, start+Vector3.RIGHT*1.5, end+Vector3.RIGHT*1.5, men, arena._ray)
	check(first.size() == 2 and first[0].target == near and again.is_empty(), "one per body in travel order")
	check(next.size() == 2 and covered.is_empty() and miss.is_empty(), "rearmed with cover")
	check(first.size() == 2 and first[0].point.z > first[1].point.z and first[1].target == heavy, "distinct contact points")
	var baseline_ids := [near.get_instance_id(), heavy.get_instance_id()]
	for hz in [30,60,120]:
		var ids := []
		var slices := int(hz/5.)
		for i in slices:
			var a := start.lerp(end, float(i)/slices)
			var b := start.lerp(end, float(i+1)/slices)
			for hit in dash.collect(hz, a, b, men, arena._ray): ids.append(hit.target.get_instance_id())
		check(ids == baseline_ids, "same victims at each rate")
	near.previous = near.home + Vector3.LEFT*4.
	near.global_position = near.home + Vector3.RIGHT*4.
	var midpoint := Vector3(3,.16,-1)
	var moving := dash.collect(5, start, midpoint, [near], arena._ray)
	dash.set_motion_window(0., .5)
	var early := dash.collect(6, start, midpoint, [near], arena._ray)
	dash.set_motion_window(.5, 1.)
	var late := dash.collect(6, midpoint, Vector3(3,.16,-5), [near], arena._ray)
	check(early.is_empty() and late.is_empty(), "target movement is not replayed for each substep")
	dash.set_motion_window(.25, .75)
	check(dash.collect(6, start, midpoint, [near], arena._ray).size() == 1, "clipped target crossing")
	dash.reset()
	near.reset()
	var landing := dash.collect(7, Vector3(3,3,3), Vector3(3,0,1), men, arena._ray)
	check(moving.size() == 1 and landing.size() == 1, "physical crossing")
	check(moving.size() == 1 and absf(moving[0].point.x-3.) < .5, "contact stays on moving body at crossing")
	dash.reset()
	check(dash.collect(7, Vector3(3,.1,1), Vector3(3,3,1), [near], arena._ray).size() == 1, "reset permits a rising pass")
	if first.size() != 2: return
	for hit in first:
		DashContact.strike(hit.target, hit.part, end-start, start)
	check(near.health == 118. and is_equal_approx(near.velocity.y, 3.), "fresh 42 damage")
	check(is_equal_approx(heavy.velocity.slide(Vector3.UP).length(), 6.), "heavy resistance")
	check(near.velocity.z == -12. and near.memory.arm_dash == 1 and near.state == "fall", "dash direction, learning and knockdown")
	near.reset()
	near.primed = true
	var marked := DashContact.strike(near, 1, Vector3.UP, start)
	check(marked == 60 and not near.primed and near.velocity.z == -12., "single mark and outward fallback")
	check(DashContact.strike(near, 1, end-start, start) == 34, "stale body damage without speed bonus")
	near.reset()
	check(DashContact.strike(near, 0, end-start, start) == 63 and near.last_zone == Hitbox.HEAD, "dash head zone")
	near.memory.arm_dash = 5
	near.primed = true
	check(DashContact.strike(near, 1, end-start, start) == 0 and near.primed, "fully learned dash preserves mark")
	near.dead = true
	check(dash.collect(8, start, end, [near], arena._ray).is_empty(), "dead bodies are skipped")

func _dash_order() -> void:
	# The second man's body point is closer, but the first man's pose reaches
	# the dash sooner. Neither the selected zone nor list order decides entry.
	crew([Vector3(3,.02,0), Vector3(3.3,.02,.08)], Vector3.ZERO)
	men[1].rotation.y = PI
	for man in men: man.actor.advance(0.)
	var dash := DashContact.new()
	var start := Vector3(3,.16,3)
	var end := Vector3(3,.16,-3)
	var hits := dash.collect(1, start, end, [men[1],men[0]], arena._ray)
	check(hits.size() == 2 and hits[0].target == men[0] and hits[0].point.z < hits[1].point.z, "first contact precedes the closer damage point")
	if hits.size() != 2: return
	for hit in hits:
		dash.reset()
		var before := start.lerp(end, hit.t-.0001)
		var after := start.lerp(end, hit.t+.0001)
		check(dash.collect(2, start, before, [hit.target], arena._ray).is_empty() and
			dash.collect(2, start, after, [hit.target], arena._ray).size() == 1, "ordered fraction brackets capsule entry")

class DashPlayer extends CharacterBody3D:
	var combat_push := 0.
	var combat_scale := 1.
	signal dash_started
	signal dash_segment(id: int, start: Vector3, end: Vector3, from_age: float, to_age: float)
	signal dash_discarded
	var anchor := {}
	var dash_tick := Vector2(.12,.15)
	var dash_age := .15
	var grounded := false
	var reeling := false
	var combat_dodging := false
	var ui_pointer := false
	var preview_mode := false
	var facing := Vector3.FORWARD
	var hero = {"training_heading": Vector3.FORWARD}
	var camera := Camera3D.new()
	var combat_opening := preload("res://combat/opening.gd").new()

class TrainingHost extends Control:
	var player: DashPlayer
	var instruments := self
	var nyc := {"ready_for_play": true}
	var ready_for_play := true
	var paused := false
	var starter
	var quick_locker
	var browser_open := false
	var hud_enabled := false

func _training():
	# The exported strand textures are absent from this headless project.
	# Replace only the visual dependency and run the actual training script.
	var training := GDScript.new()
	training.source_code = FileAccess.get_file_as_string("res://combat/training.gd").replace(
		'const Silk = preload("res://web_rig.gd")', """class WebRig3D extends Node3D:
	var render_thin_strand := false
	var strand_scale := 1.
	func clear_visual(): pass
	func prepare_surface(_from, _to): pass
""").replace("Silk.new()", "WebRig3D.new()")
	check(training.reload() == OK, "headless training compiles")
	if not training.can_instantiate(): return null
	var roof = training.new()
	root.add_child(roof)
	roof.set_physics_process(false)
	roof.set_process(false)
	var player := DashPlayer.new()
	roof.add_child(player)
	player.add_child(player.camera)
	var host := TrainingHost.new()
	host.player = player
	roof.add_child(host)
	roof.setup(host)
	roof.active = true
	return roof

func _dash_training() -> void:
	var roof = _training()
	if not roof: return
	var player: DashPlayer = roof.body
	var host: TrainingHost = roof.host
	roof.squad.nav.setup(roof.SITE)
	var start: Vector3 = roof.SITE + Vector3(0,.16,3)
	var end: Vector3 = roof.SITE + Vector3(0,.16,-3)
	player.global_position = end
	for offset in [Vector3(-2,.02,0), Vector3(2,.02,0), Vector3(0,.02,-1.5), Vector3(-2,.02,-5)]:
		var man := Henchman.new()
		man.squad = roof.squad
		roof.add_child(man)
		man.setup(roof.SITE + offset, false)
		man.state = "stun"
		man.clock = 2.
		man.actor.advance(0.)
		roof.targets.append(man)
		roof.squad.members.append(man)
	var crossing: Henchman = roof.targets[0]
	var departed: Henchman = roof.targets[1]
	var stationary: Henchman = roof.targets[2]
	var replacement: Henchman = roof.targets[3]
	roof.move = "Barrage"
	roof.pending = KEY_T
	player.dash_started.emit()
	check(roof.move == "" and roof.pending == 0 and player.hero.training_heading == Vector3.ZERO, "launch cancels prior action")
	roof.active = false
	player.dash_segment.emit(1, start, end, .12, .15)
	check(roof._dash_pending.is_empty(), "inactive arena ignores launch")
	roof.active = true
	roof.health.state = "flinch"
	player.dash_segment.emit(1, start, end, .12, .15)
	check(roof._dash_pending.is_empty(), "flinch blocks launch")
	roof.health.state = ""
	host.paused = true
	player.dash_segment.emit(1, start, end, .12, .15)
	check(roof._dash_pending.is_empty(), "pause blocks launch")
	host.paused = false
	roof._physics_process(DT)
	check(roof.chain == 0 and stationary.health == 160., "inactive, flinching and paused gates")
	for interrupt in ["cancel", "teleport", "blocked", "skipped tick"]:
		player.dash_segment.emit(1, start, end, .12, .15)
		match interrupt:
			"skipped tick": await physics_frame
			"cancel": roof.cancel()
			"teleport": player.dash_discarded.emit()
			"blocked":
				host.paused = true
				roof._physics_process(DT)
				host.paused = false
		roof._physics_process(DT)
		check(roof.chain == 0 and stationary.health == 160., "discard queued segment on " + interrupt)
	# Traversal signals before training advances the targets. Last tick the
	# departed enemy crossed, this tick only the incoming one does.
	departed.global_position = crossing.global_position
	departed.velocity.x = 4./DT
	roof._physics_process(DT)
	await physics_frame
	departed.velocity.x = 0.
	crossing.velocity.x = 4./DT
	player.dash_segment.emit(1, start, end, .12, .15)
	check(roof.chain == 0 and departed.health == 160., "no sweep against last tick")
	roof._physics_process(DT)
	check(crossing.health == 118. and departed.health == 160., "current crossing hits and departed target misses")
	check(roof.chain == 2 and roof.total == 84 and roof.freeze == .09 and roof.struck == stationary, "ordered two-body credit and stop")
	check(player.combat_opening.assisted(), "dash engages the opening")
	await physics_frame
	player.grounded = true
	player.velocity = Vector3.FORWARD*28.
	player.dash_segment.emit(1, start, end, .12, .15)
	roof._physics_process(DT)
	check(roof.chain == 2 and not stationary.actor.is_playing() and player.velocity.z == -28., "hitstop holds once without braking the landing")
	await physics_frame
	replacement.velocity.x = 4./DT
	player.global_position = end + Vector3.FORWARD*4.
	player.dash_segment.emit(1, end, player.global_position, .12, .15)
	roof._physics_process(DT)
	check(roof.chain == 3 and roof.struck == replacement and roof.freeze == .09, "new crossing during hitstop replaces victim")
	check(stationary.actor.is_playing() and stationary.model.position == Vector3.ZERO, "previous victim resumed")
	roof._physics_process(.09)
	check(not roof.struck and replacement.actor.is_playing() and roof.caption == "ARM DASH", "replacement resumes and feedback survives")
	player.dash_segment.emit(2, start, end, .12, .15)
	roof._clear_crew()
	check(roof._dash_pending.is_empty() and not player.combat_opening.assisted(), "crew reset clears pending travel and opening")
	roof.free()

func _dash_landing() -> void:
	var player := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = .3
	shape.position.y = .3
	player.add_child(shape)
	var start := Vector3(3,1,3)
	var motion := Vector3(0,-2,-6)
	player.position = start
	root.add_child(player)
	await physics_frame
	var contact := player.move_and_collide(motion, false, .015)
	check(contact != null, "dash reaches roof")
	if contact:
		var segment := DashContact.clip(start, player.position, motion, contact, .12, .15)
		player.move_and_collide(contact.get_remainder().slide(contact.get_normal()))
		check(segment.end.z > -.1 and player.position.z < -2.9 and absf(segment.to_age-.135) < .001, "clip to landing before ground slide")
		crew([Vector3(3,.02,0),Vector3(3,.02,-2)], start)
		var hits := DashContact.new().collect(1, segment.start, segment.end, men, arena._ray)
		check(hits.size() == 1 and hits[0].target == men[0], "landing hits only along powered approach")
	var first := DashContact.clip(start, start+motion, motion, null, .08, .09)
	var last := DashContact.clip(start, start+motion, motion, null, .78, .80)
	check(first.start.is_equal_approx(start+motion*.5) and last.end.is_equal_approx(first.start), "both powered window edges clip travel")
	player.free()

func _strikes() -> void:
	for name in Henchman.STRIKES:
		for row in [["lands", 0., true], ["out of reach", 1.7, false], ["sidestepped", 0., false]]:
			var reach: float = Henchman.STRIKES[name][3]
			crew([Vector3(3,.02,0)], Vector3(3,0,reach+row[1]))
			var man = men[0]
			await tick(3)
			man.mind = Henchman.Mind.ATTACK
			squad.ask_brawl(man)
			man.rotation.y = 0.
			man._start_strike(name)
			await tick(70, func(_i):
				if row[0] == "sidestepped" and man.strike_age > Henchman.STRIKES[name][0]*.62: arena.body.velocity = Vector3(6.,0,0)
				if man.strike != name: man.cooldown = 9.
				if arena.hits: arena.open = false)
			check((arena.hits.size() == 1) == row[2], "%s %s: %s" % [name, row[0], arena.hits])

func _shot(player: Vector3, each: Callable, hard := false) -> Array:
	arena.easy = not hard
	crew([Vector3(3,.02,-8)], player)
	men[0].rotation.y = 0.
	men[0].mind = Henchman.Mind.SHOOT
	var box := [0, 0.]
	await tick(200, func(i):
		if box[0]: return
		each.call(men[0])
		if men[0].rounds < 4:
			box[1] += DT
			if box[1] > .4: box[0] = 1
		elif i == 199: box[0] = -1)
	return [box[0], arena.hits.size()]

func _shots() -> void:
	for hard in [false, true]:
		var still := await _shot(Vector3(3,0,6), func(_m): pass, hard)
		check(still == [1,1], "Standing still is hit %s" % [still])
		var straight := await _shot(Vector3(-5,0,6), func(_m): arena.body.velocity = Vector3(3.5,0,0), hard)
		check(straight == [1,1], "Running straight is hit %s" % [straight])
		var turned := await _shot(Vector3(0,0,6), func(m): arena.body.velocity = Vector3(-6. if m.gun in ["lock","fire"] or m.rounds < 4 else 3.,0,0), hard)
		check(turned == [1,0], "Turning after the lock is missed %s" % [turned])
		var stepped := await _shot(Vector3(3,0,6), func(m): arena.body.velocity = Vector3(2.15 if m.gun == "lock" and m.gun_time > .12 or m.rounds < 4 else 0.,0,0), hard)
		print("  walking aside 0.12 s after the lock, %s: %s" % ["hard" if hard else "easy", "missed" if stepped[1] == 0 else "hit"])
		var jumped := await _shot(Vector3(3,0,6), func(m): arena.body.velocity = Vector3(0,7. if m.gun == "lock" or m.rounds < 4 else 0.,0), hard)
		check(jumped == [1,0], "Jumping after the lock is missed %s" % [jumped])
	# Interrupted while aiming.
	crew([Vector3(3,.02,-8)], Vector3(3,0,6))
	men[0].mind = Henchman.Mind.SHOOT
	await tick(120, func(_i): if men[0].gun == "lock": men[0].hit(14, Vector3.BACK*3., "light"))
	check(arena.hits.is_empty() and squad.shooter == null or men[0].gun != "lock", "Hitting him cancels the shot")
	# Losing the firing role cannot transfer a bullet to another attacker.
	crew([Vector3(3,.02,-8)], Vector3(3,0,4))
	squad.ask_trigger(men[0])
	squad.fire(Vector3(3,1,-8), Vector3(3,1,4))
	squad.drop_trigger(men[0])
	await tick(10)
	check(arena.hits.size() == 1 and arena.hits[0][2] == men[0], "in-flight hit retains its shooter")
	# The bullet stops at a wall.
	arena.hits.clear()
	squad.fire(Vector3(-6,1,6), Vector3(-6,1,-6))
	arena.body.velocity = Vector3.ZERO
	arena.body.global_position = Vector3(-6,0,-6)
	men[0].dead = true
	await tick(20)
	check(arena.hits.is_empty(), "Wall stops the bullet")
	# Aiming up leans his chest and the rifle up.
	arena.easy = true

func _mind() -> void:
	# Hidden behind the wall and far away: he patrols, and does walk.
	crew([Vector3(-6,.02,9)], Vector3(-6,0,-9))
	var walked := [0.]
	await tick(900, func(_i): walked[0] += men[0].velocity.slide(Vector3.UP).length()*DT)
	check(men[0].mind == Henchman.Mind.PATROL or men[0].mind == Henchman.Mind.SHOOT, "Patrols unaware, %s" % men[0].thought)
	check(walked[0] > 2., "Walks his beat, %.1f m" % walked[0])
	# Behind his back, quiet and beyond earshot: not noticed. In front: noticed.
	crew([Vector3(5,.02,8)], Vector3(5,0,-4))
	men[0].rotation.y = 0.
	men[0].wait = 9.
	await tick(60)
	check(men[0].mind == Henchman.Mind.PATROL, "Cannot see behind him")
	men[0].rotation.y = PI
	await tick(60)
	check(men[0].mind == Henchman.Mind.SHOOT, "Sees what is in front of him, %s" % men[0].thought)
	# Vanish. Five seconds later he searches, and in the end gives up.
	arena.body.global_position = Vector3(0,-40,0)
	await tick(60*4)
	check(men[0].mind == Henchman.Mind.CHASE, "Goes to where he last saw him, %s" % men[0].thought)
	await tick(60*2)
	check(men[0].mind == Henchman.Mind.SEARCH, "Searches after five seconds, %s" % men[0].thought)
	await tick(60*17)
	check(men[0].mind == Henchman.Mind.PATROL, "Gives up, %s" % men[0].thought)
	# Low health sends him to cover once.
	crew([Vector3(3,.02,8)], Vector3(3,0,-6))
	men[0].rotation.y = PI
	await tick(30)
	men[0].health = 30.
	var saw := [false]
	await tick(600, func(_i): saw[0] = saw[0] or men[0].mind == Henchman.Mind.COVER)
	check(saw[0] and men[0].mind != Henchman.Mind.COVER, "Takes cover, then returns, %s" % men[0].thought)
	# Killed for good.
	men[0].hit(40, Vector3.BACK*4., "light")
	await tick(240)
	check(men[0].dead and men[0].state == "lie", "Stays down")

func _group() -> void:
	for hard in [false, true]:
		arena.easy = not hard
		crew([Vector3(3,.02,8), Vector3(6,.02,8), Vector3(0,.02,8), Vector3(9,.02,8)], Vector3(3,0,-3))
		for man in men: man.rotation.y = PI
		var seen := {"gun":0, "fist":0, "off":0, "near":INF, "flips":0, "minds":{}}
		var before := men.map(func(m): return m.mind)
		var dodge := func(i):
			# The stand-in wanders about in the middle of them.
			arena.body.velocity = Vector3(sin(i*.021), 0, cos(i*.017))*2.
			var p: Vector3 = arena.body.global_position
			if absf(p.x-3.) > 7. or absf(p.z) > 9.: arena.body.global_position = Vector3(clampf(p.x,-4.,10.), 0, clampf(p.z,-9.,9.))
			var guns := 0
			var fists := 0
			for k in men.size():
				var m = men[k]
				if m.gun in ["raise","aim","lock","fire"]: guns += 1
				if m.strike != "": fists += 1
				if m.global_position.y < -.3: seen.off += 1
				if m.mind != before[k]: seen.flips += 1
				before[k] = m.mind
				seen.minds[m.MIND_NAMES[m.mind]] = true
				for j in k: seen.near = minf(seen.near, m.global_position.distance_to(men[j].global_position))
			seen.gun = maxi(seen.gun, guns)
			seen.fist = maxi(seen.fist, fists)
		var start := Time.get_ticks_usec()
		await tick(60*40, dodge)
		print("  four men, 40 s, %s: hits %s, closest pair %.2f m, %d changes of mind, %.2f ms a tick" % ["hard" if hard else "easy", arena.hits.size(), seen.near, seen.flips, (Time.get_ticks_usec()-start)/2400000.])
		check(seen.gun <= 1, "One trigger at a time, %d" % seen.gun)
		check(seen.fist <= 1, "One brawler at a time, %d" % seen.fist)
		check(seen.off == 0, "Nobody walks off the roof")
		check(seen.near > .35, "Nobody stacks, %.2f" % seen.near)
		check(seen.flips < 4*40*1.2, "No dithering, %d" % seen.flips)
		check(arena.hits.size() > 4, "They do fight")
		var kinds := {}
		for hit in arena.hits: kinds[hit[0]] = kinds.get(hit[0], 0) + 1
		print("  ", kinds, seen.minds.keys())

func _learning() -> void:
	arena.easy = true
	crew([Vector3(3,.02,0)], Vector3(3,0,1.2))
	var man = men[0]
	var got := []
	var tap := Rhythm.key(0, 0, false)
	for i in 6: got.append(Henchman.STALE[man.watch(tap)])
	check(got == [1.,.8,.6,.4,.2,0.], "The same attack fades to nothing %s" % [got])
	check(man.watch(Rhythm.key(KEY_W, 0, false)) == 0, "A different attack works in full")
	check(man.watch(tap) == 4, "One change does not wipe his memory")
	check(man.watch(Rhythm.key(0, 1, false)) == 0, "A medium strike differs from a tap")
	check(man.watch(Rhythm.key(0, 2, false)) == 0, "A heavy strike differs from medium")
	check(man.watch(Rhythm.key(0, 3, false)) == 1, "Full charge repeats a heavy strike")
	check(man.watch(Rhythm.key(0, 3, true)) == 0, "A web follow-up is a different attack")
	var other := Henchman.new()
	check(other.memory.is_empty(), "Each man learns for himself")
	other.free()
	# First hit staggers, the second does not.
	man.reset()
	man.watch(tap)
	man.hit(20, Vector3.BACK*3., "light")
	check(man.state == "react", "The first hit staggers him")
	await tick(60)
	man.watch(tap)
	man.hit(16, Vector3.BACK*3., "light")
	check(man.state == "act", "The second does not stop him")
	# Third: he backs away. Fourth: he swings.
	for row in [[2, "backs away"], [3, "counters"]]:
		crew([Vector3(3,.02,0)], Vector3(3,0,1.3))
		man = men[0]
		man.mind = Henchman.Mind.ATTACK
		man.cooldown = 9.
		await tick(5)
		man.memory[tap] = row[0]
		man.watch(tap)
		var from: float = man.global_position.distance_to(arena.body.global_position)
		var swung := [false]
		await tick(24, func(_i): swung[0] = swung[0] or man.strike != "")
		var gained: float = man.global_position.distance_to(arena.body.global_position) - from
		check(gained > .7 if row[0] == 2 else swung[0], "%s, %.2f m, %s" % [row[1], gained, man.thought])
	man.memory[tap] = 5
	man.lull = 0.
	await tick(60*7)
	check(man.memory[tap] <= 2, "Disengaging lets him forget, %d" % man.memory[tap])
	man.restrain()
	man.hit(int(Henchman.HEALTH), Vector3.ZERO, "light")
	check(man.dead and man.bound == 0. and man.state != "stun", "Defeat ends Web Barrage restraint")

func _balance() -> void:
	var total := 0.
	for name in Henchman.STRIKES: total += Henchman.STRIKES[name][2]
	var blows := ceili(100./(total/Henchman.STRIKES.size()))
	check(blows >= 9 and blows <= 11, "About ten blows beat Spider-Man, %d" % blows)
	var counts := []
	for place in ["close", "mid", "far", "behind"]:
		for start in 6:
			var left := Henchman.HEALTH
			var hits := 0
			var last := ""
			while left > 0.:
				# Alternate a tap, a medium and a heavy body blow.
				var ms: int = [0, 210, 300][(start+hits)%3]
				var row := Catalog.options(place, Rhythm.tier(ms))
				last = row[(start+hits)%row.size()]
				var base := Moves.beat_power(last, Rhythm.power(Moves.TAKES[last][6], ms))
				left -= Moves.hit_count(last)*Moves.damage(base, 2., false)
				hits += 1
			counts.append(hits)
	print("  blows to beat Henry: ", counts)
	check(counts.min() >= 6 and counts.max() <= 9, "Seven or eight good hits beat Henry, %s" % [counts])

class TwipHero extends Node3D:
	var training_heading := Vector3.FORWARD
	var player := AnimationPlayer.new()
	var prepared := AnimationLibrary.new()
	var wrist := Vector3.ZERO
	var current := ""
	var current_venom := ""
	func _init() -> void:
		add_child(player)
		for move in ["Twip", "Yank"]:
			var clip := Animation.new()
			clip.length = Moves.TAKES[move][3]
			prepared.add_animation("training_" + move, clip)
		player.add_animation_library("motion", prepared)
	func wrist_position(_left: bool) -> Vector3:
		return wrist

func _twip_cast(roof, heavy: bool, release_ms: int) -> Henchman:
	roof._clear_crew()
	roof.rhythm.shot = 0.
	roof.body.global_position = roof.SITE + Vector3.BACK * 2.
	var man := Henchman.new()
	man.squad = roof.squad
	roof.add_child(man)
	man.setup(roof.SITE + Vector3.UP*.01, heavy)
	roof.targets.append(man)
	roof.squad.members.append(man)
	man.stun(1.)
	for i in 4:
		await physics_frame
		man.step(DT, roof.body.global_position)
	check(man.is_on_floor() and man.velocity.is_zero_approx(), "stationary web target")
	roof.body.hero.wrist = man.chest() + Vector3.BACK * 2.
	roof.focus = man
	var press := InputEventKey.new()
	press.keycode = KEY_T
	press.pressed = true
	roof.handle(press)
	roof.queued_part = -1
	if release_ms >= 0:
		# Key-up can arrive while the cast is still queued.
		roof._release_web(roof.web_pressed_at + release_ms)
	roof._request()
	return man

func _twip_shot(roof, heavy: bool, release_ms: int) -> Henchman:
	var man := await _twip_cast(roof, heavy, release_ms)
	roof._advance(roof.impact)
	roof._step_web(roof.web_flight)
	return man

func _twip_travel(roof, man: Henchman) -> float:
	var start := man.global_position
	while roof.freeze > 0.: roof._physics_process(DT)
	for i in 15:
		await physics_frame
		man.step(DT, roof.body.global_position)
	check(man.state == "react", "measure before AI recovery")
	return start.distance_to(man.global_position)

func _twip_push() -> void:
	var roof = _training()
	if not roof: return
	var floor_body := block(roof.SITE - Vector3.UP, Vector3(30,2,30))
	roof.body.grounded = true
	roof.body.hero = TwipHero.new()
	roof.body.add_child(roof.body.hero)
	var shot := Vector3(.001, 1., 0.).normalized()
	var diagonal := Vector3(1., 0., -1.)
	check(Rhythm.web_push(shot, Vector3.FORWARD*2., true).is_equal_approx(Vector3.FORWARD*6.), "body-relative close shove")
	check(Rhythm.web_push(shot, diagonal, true).normalized().is_equal_approx(diagonal.normalized()), "diagonal shove")
	check(Rhythm.web_push(shot, Vector3.FORWARD*3., true).is_equal_approx(Vector3.FORWARD*6.), "inclusive close range")
	check(Rhythm.web_push(shot, Vector3.ZERO, true).is_equal_approx(Vector3.RIGHT*6.), "flat shot fallback")
	check(Rhythm.web_push(shot, Vector3.FORWARD*3.01, true).is_equal_approx(Vector3.RIGHT*5.), "unchanged distant shot")
	check(Rhythm.web_push(shot, Vector3.FORWARD, false).is_equal_approx(Vector3.RIGHT*5.), "unchanged hold")

	var light := await _twip_shot(roof, false, 219)
	check(light.hits == 1 and light.last_damage == 5 and light.primed and roof.web == roof.Web.LOOSE, "one mark, one hit")
	check(light.velocity == Vector3.FORWARD*6. and roof.rhythm.shot == .65, "queued tap and cooldown")
	var light_m := await _twip_travel(roof, light)
	var heavy := await _twip_shot(roof, true, 219)
	check(heavy.velocity == Vector3.FORWARD*3., "heavy resistance once")
	var heavy_m := await _twip_travel(roof, heavy)
	print("  close Twip after 0.25 s: light %.3f m, heavy %.3f m" % [light_m, heavy_m])
	check(light_m > .65 and light_m <= 1.1 and heavy_m > .12 and heavy_m < light_m, "visible step")
	var held := await _twip_shot(roof, false, 220)
	check(held.velocity == Vector3.FORWARD*5. and roof.web == roof.Web.LINE, "queued 220 ms hold")
	var cover := block(roof.SITE + Vector3(0., 1., 1.), Vector3(2., 2., .2))
	var protected := await _twip_shot(roof, false, 100)
	check(protected.hits == 0 and not protected.primed and not roof.tether, "cover stops a close shot")
	cover.free()
	var bound := await _twip_cast(roof, false, 100)
	bound.restrain()
	roof._advance(roof.impact)
	roof._step_web(roof.web_flight)
	check(bound.hits == 1 and bound.primed and bound.velocity == Vector3.ZERO and not roof.tether, "bound at impact")

	# The intended target is distant. The hero steps sideways at wrist
	# release and keeps moving while the nearer body intercepts the shot.
	var near := await _twip_cast(roof, false, -1)
	var far := Henchman.new()
	far.squad = roof.squad
	roof.add_child(far)
	far.setup(near.global_position + Vector3.FORWARD*4., false)
	far.actor.advance(0.)
	roof.targets.push_front(far)
	roof.squad.members.append(far)
	roof.cast_target = far
	roof.body.global_position += Vector3.RIGHT
	roof._advance(roof.impact)
	roof.body.global_position += Vector3.RIGHT*2.
	roof._step_web(roof.web_flight)
	check(roof.tether == near and far.hits == 0, "nearest body intercepts")
	near.velocity += Vector3.UP
	roof._release_web(roof.web_pressed_at + 210)
	roof._step_web(DT)
	var outward := Vector3(-1., 0., -2.).normalized()
	check(near.velocity.is_equal_approx(outward*6. + Vector3.UP), "wrist release origin and additive correction")

	for weight in [false, true]:
		var early := await _twip_shot(roof, weight, -1)
		check(roof.web == roof.Web.LINE and roof.freeze > 0., "provisional line")
		roof._release_web(roof.web_pressed_at + 219)
		roof._physics_process(DT)
		roof._physics_process(DT)
		check(early.hits == 1 and is_equal_approx(early.velocity.length(), 3. if weight else 6.), "release during hitstop")
		check(early.primed and roof.web == roof.Web.LOOSE and not roof.tether, "provisional line released")

	# A real key-up during the stop must include queued and frozen wall time.
	var long_hold := await _twip_shot(roof, false, -1)
	roof.web_pressed_at = Time.get_ticks_msec() - 280
	var release := InputEventKey.new()
	release.keycode = KEY_T
	roof.handle(release)
	check(not roof.holding and roof.web_released_at - roof.web_pressed_at >= 280, "key-up latched in hitstop")
	while roof.freeze > 0.: roof._physics_process(DT)
	check(roof.web == roof.Web.LINE and long_hold.velocity == Vector3.FORWARD*5., "280 ms hold survives hitstop")
	roof._step_web(DT)
	check(roof.web == roof.Web.PULLING and long_hold.pulled and roof.pending == KEY_R and long_hold.hits == 1, "release reels and queues one strike")
	var anchor := await _twip_shot(roof, true, 220)
	var start: Vector3 = roof.body.global_position
	var press := InputEventKey.new()
	press.keycode = KEY_T
	press.pressed = true
	roof.handle(press)
	roof._step_web(DT)
	roof._step_web(DT)
	check(roof.web == roof.Web.PULLING and not anchor.pulled and roof.body.global_position.z < start.z, "second T zips to heavy")

	# A buffered strike commits to the provisional line before T comes up.
	var reeled := await _twip_shot(roof, false, -1)
	press.keycode = KEY_R
	roof.handle(press)
	press.pressed = false
	roof.handle(press)
	roof.handle(release)
	check(not roof.holding and roof._web_ms() < 220 and roof.pending == KEY_R, "strike queued before short T release")
	while roof.freeze > 0.: roof._physics_process(DT)
	roof._step_web(DT)
	check(reeled.pulled and roof.web == roof.Web.PULLING and reeled.hits == 1, "buffered reel survives tap during hitstop")

	for interrupt in ["bound", "dead", "cancel", "reel"]:
		var target := await _twip_shot(roof, false, -1)
		match interrupt:
			"bound": target.restrain()
			"dead": target.dead = true
			"cancel": roof.cancel()
			"reel": roof.pull_wanted = true
		roof._release_web(roof.web_pressed_at + 219)
		roof._step_web(DT)
		check(roof.web_delta == Vector3.ZERO and target.hits == 1, "clear pending shove on " + interrupt)
		if interrupt in ["bound", "reel"]:
			check(target.velocity == Vector3.ZERO, "no shove on " + interrupt)
		else:
			check(target.velocity == Vector3.FORWARD*5., "unchanged velocity on " + interrupt)
		if interrupt == "reel": check(target.pulled and roof.web == roof.Web.PULLING, "tap cannot break a reel")
	floor_body.free()
	roof.free()

func _broken_reels() -> void:
	var roof = _training()
	if not roof: return
	var floor_body := block(roof.SITE - Vector3.UP, Vector3(30,2,30))
	roof.body.grounded = true
	roof.body.hero = TwipHero.new()
	roof.body.add_child(roof.body.hero)
	for cause in ["bound", "dead", "cover", "expired", "cancel", "weight", "heavy", "charging"]:
		var man := await _twip_shot(roof, cause == "heavy", -1)
		roof.body.position.z += 3.
		var event := InputEventKey.new()
		event.pressed = true
		for key in [KEY_D, KEY_R]:
			event.keycode = key
			roof.handle(event)
		event.pressed = false
		if cause == "charging":
			man.mark = 0.
			roof._step_web(DT)
			roof.handle(event)
			check(not roof.pending and not roof.rhythm.charging and not roof.tether, "lost line cancels held grapple before release")
			continue
		roof.handle(event)
		roof._release_web(roof.web_pressed_at + 320)
		while roof.freeze > 0.: roof._physics_process(DT)
		check(roof.queued_target == man, "lock distant held target")
		roof._step_web(DT)
		roof._step_web(DT)
		check(roof.web == roof.Web.PULLING and (man.pulled or man.heavy) and roof.pending == KEY_R, "reel before "+cause)
		var barrier: StaticBody3D
		match cause:
			"bound": man.restrain()
			"dead": man.dead = true
			"cover": barrier = block(roof.SITE + Vector3(0,1.,2.), Vector3(3.,3.,.3))
			"expired": man.mark = 0.
			"weight", "heavy": man.set_heavy(not man.heavy)
			"cancel": roof.cancel()
		await physics_frame
		roof._step_web(DT)
		check(not roof.tether and not man.pulled and not roof.pending and man.hits == 1
			and roof.rhythm.stamina == 100., "abort without an extra hit or cost on "+cause)
		if barrier: barrier.free()
	floor_body.free()
	roof.free()
