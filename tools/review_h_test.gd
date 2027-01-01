extends "res://../tools/combat_test.gd"
## Measure fitted reach independently of route selection, then exercise the
## H18 recovery with actual capsule sweeps and layer-one rooftop collision.
const H = preload("res://combat/review_h.gd")
const Bank = preload("res://combat/reviewed.res")
const Motion = preload("res://venom_motion.gd")
const Responses = preload("res://combat/reactions.gd")
const Spacing = preload("res://combat/body_spacing.gd")

func run() -> void:
	var original := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		var roof = _link_roof()
		roof.body.add_capsule()
		roof.body.collision_layer = 2
		roof.easy = false
		_profiles(roof,1./hz)
		await _exchange(roof,1./hz)
		roof.free()
		await physics_frame
	Engine.physics_ticks_per_second = original
	print("H review checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _profiles(roof: Node, dt: float) -> void:
	var hero: Striker = roof.body.hero
	var who: Partner = roof.targets[0]
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../tasks/animation-handoff.json"))
	var expected := []
	for row in manifest.takes:
		if row.source != "H" or row.status != "Use" or row.id in ["H33","H04","H38"]: continue
		expected.append(row.id)
		var source := Bank.get_animation(row.id)
		check(source.get_meta("source_name") == row.source_name and is_equal_approx(source.length,row.duration_s),row.id+" whole take")
		check(is_equal_approx(source.track_get_key_time(0,source.track_get_key_count(0)-1),source.length),row.id+" final key")
		var clip := Motion.retarget_span(hero,source,Vector3(0.,source.length,source.length),false)
		var profile: Dictionary = H.DATA[row.id]
		check(profile.beats.is_empty() == (row.id in ["H23","H26"]),row.id+" damaging or bridge")
		var previous := -1.
		for beat in profile.beats:
			check(beat[0] > previous and beat[0] < clip.length,row.id+" contact order")
			previous = beat[0]
			for suffix in [""," left"," down"," down left"]:
				check(Responses.BANK.has_animation(beat[2]+suffix),row.id+" paired reaction "+beat[2]+suffix)
			_reach(roof,who,clip,beat,dt,row.id)
		var hands := {true:0.,false:0.}
		for cue in profile.get("web",[]):
			check(cue[0] >= hands[cue[3]] and cue[0] < cue[1] and cue[1] < cue[2] and cue[2] <= clip.length+.00001,row.id+" web timing")
			hands[cue[3]] = cue[2]
	expected.sort()
	var actual := H.DATA.keys()
	actual.sort()
	check(expected == actual,"only approved H attacks and bridges")
	check(H.DATA.H20.web.size() == 2 and not H.DATA.H20.web[0][3] and H.DATA.H20.web[1][3],"right then left zip")
	check(H.DATA.H28.web[0][4] == "pull" and H.DATA.H28.web[1][4] == "pull","double pull")
	who.position = who.home

func _reach(roof: Node, who: Partner, clip: Animation, beat: Array, dt: float, id: String) -> void:
	var at: float = beat[0]
	var limb: String = beat[1]
	var hero: Striker = roof.body.hero
	var tip := Moves.tip(hero,clip,limb,at)
	# Fit lateral approach within the same bounds as a regular lunge.
	var gap := Vector3(clampf(tip.x,-.36,.36),0.,maxf(.65,tip.z+.08))
	var size: float = roof._strike_radius(limb)
	var hit := false
	var last := Moves.tip(hero,clip,limb,at-.04)
	for i in range(1,ceili(.10/dt)+1):
		var end := Moves.tip(hero,clip,limb,minf(at-.04+dt*i,clip.length))
		who.position = roof.body.position+gap
		if Hitbox.sweep(who.rig,hero.global_position+last,hero.global_position+end,size) >= 0: hit = true
		who.position.z += 2.
		check(Hitbox.sweep(who.rig,hero.global_position+last,hero.global_position+end,size) < 0,id+" out of reach")
		last = end
	check(hit,"%s %s at %.3f has a live sweep, tip %s" % [id,limb,at,tip])

func _exchange(roof: Node, dt: float) -> void:
	var body: CharacterBody3D = roof.body
	var who: Partner = roof.targets[0]
	var start: Vector3 = roof.SITE+Vector3.UP*1.4
	var end := start+Vector3.BACK*1.25
	body.position = start
	who.position = end
	check(not H.swap(roof,who),"no exchange over a drop")
	# Both roots have support, but one landing capsule would overhang.
	var lip := _box(roof.SITE-Vector3.UP*.5-Vector3.BACK*1.6,Vector3(12.,1.,6.))
	await physics_frame
	check(not H.swap(roof,who),"outer edge of player landing is unsupported")
	body.position = end
	who.position = start
	check(not H.swap(roof,who),"outer edge of opponent landing is unsupported")
	lip.free()
	body.position = start
	who.position = end
	var deck := _box(roof.SITE-Vector3.UP*.5,Vector3(12.,1.,12.))
	await physics_frame
	who.heavy = true
	check(not H.swap(roof,who),"heavy stays planted")
	who.heavy = false
	var wall := _box(start.lerp(end,.5)+Vector3.RIGHT*.82,Vector3(.2,4.,.2))
	await physics_frame
	check(not H.swap(roof,who),"side wall blocks a swept arc")
	wall.free()
	await physics_frame
	_add_partner(roof,start.lerp(end,.5)+Vector3.LEFT*.88)
	check(not H.swap(roof,who),"bystander in opposite arc")
	var other: Partner = roof.targets.pop_back()
	other.free()
	check(body.position == start and who.position == end,"rejected swap leaves both in place")
	for height in [0.,1.4]:
		start.y = roof.SITE.y+height
		end.y = start.y
		body.position = start
		who.position = end
		who.velocity = Vector3(1.,3.,2.)
		check(H.swap(roof,who),"clear exchange begins")
		check(not H.swap(roof,who),"cannot restart a live exchange")
		check(body.position == start and who.position == end,"no instant swap")
		for tick in ceili(H.SWAP_SECONDS/dt):
			var before := body.position
			who.previous = who.position
			check(H.step_swap(roof,dt),"step %d" % tick)
			Spacing.separate(roof,before)
			check(body.position.distance_to(before) < 11.*dt and who.position.distance_to(who.previous) < 11.*dt,"continuous movement")
			check(body.position.distance_to(who.position) >= .62 and who.velocity.y == 3.,"separated and vertical impulse preserved")
		check(body.position.distance_to(end) < .002 and who.position.distance_to(start) < .002,"exchanged both positions")
		check(not H.step_swap(roof,dt),"no repeat after recovery")
	check(H.swap(roof,who) and H.step_swap(roof,dt),"start another arc")
	H.cancel_swap(roof)
	var stopped := body.position
	check(not H.step_swap(roof,dt) and body.position == stopped,"interruption cancels exchange")
	check(H.swap(roof,who),"fresh exchange after interruption")
	who.hits += 1
	check(not H.step_swap(roof,dt) and body.position == stopped,"another hit cancels exchange")
	body.position = start
	who.position = end
	check(H.swap(roof,who) and H.step_swap(roof,dt),"clear lane before late obstruction")
	wall = _box(start.lerp(end,.5)+Vector3.RIGHT*.82,Vector3(.2,4.,.2))
	await physics_frame
	var blocked := false
	for tick in ceili(H.SWAP_SECONDS/dt):
		var before := body.position
		var target_before := who.position
		if not H.step_swap(roof,dt):
			blocked = true
			check(before == body.position and target_before == who.position,"no partial step into a wall")
			break
	check(blocked and body.position.z < end.z-.5,"late wall stops the arc")
	wall.free()
	await physics_frame
	body.position = start
	who.position = end
	check(H.swap(roof,who),"fresh exchange before target removal")
	roof.targets.erase(who)
	who.free()
	check(not H.step_swap(roof,dt),"lost target clears exchange")
	_add_partner(roof,end)
	who = roof.targets[0]
	stopped = body.position
	check(H.swap(roof,who),"fresh exchange before losing floor")
	deck.free()
	await physics_frame
	check(not H.step_swap(roof,dt) and body.position == stopped,"lost floor stops both actors")
