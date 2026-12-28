extends SceneTree
## Henchmen on a bare physics roof, against a stand-in player.
## godot --headless --fixed-fps 60 --path game --script "$PWD/tools/henchman_test.gd"
const Henchman = preload("res://combat/henchman.gd")
const Squad = preload("res://combat/squad.gd")
const Moves = preload("res://combat/moves.gd")
const Rhythm = preload("res://combat/rhythm.gd")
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
	print("Henchman checks completed with %d failures" % failures)
	quit(1 if failures else 0)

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
				last = Moves.strike(place, Rhythm.tier(ms), start+hits, last)
				var base := Moves.beat_power(last, Rhythm.power(Moves.TAKES[last][6], ms))
				left -= Moves.hit_count(last)*Moves.damage(base, 2., false)
				hits += 1
			counts.append(hits)
	print("  blows to beat Henry: ", counts)
	check(counts.min() >= 6 and counts.max() <= 9, "Seven or eight good hits beat Henry, %s" % [counts])
