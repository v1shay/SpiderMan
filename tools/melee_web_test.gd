extends "res://../tools/rooftop_test.gd"
## Real R/T input, fitted clips, Henry hitboxes and swept world colliders.
const Webs = preload("res://combat/melee_web.gd")
const HOLDS := [60,180,350,60,60,500,180,350,60,550]

func run() -> void:
	await _manual_aim()
	_r_alone()
	_close_cast()
	for easy in [true,false]:
		_web_melee(false,easy)
		_web_melee(true,easy)
	await _approach()
	await _full_web_cycles()
	await _ownership()
	await _environment_actions()
	var original_hz := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		await _neutral_smash(1./hz)
		await _web_cadence(1./hz)
		await _surface_ties(1./hz)
	Engine.physics_ticks_per_second = original_hz
	_rifle()
	print("Melee web checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _visible(roof) -> int:
	roof._process(DT)
	var count := 0
	for silk in roof.auto_strands:
		if silk.segment.is_empty(): continue
		var from: Vector3 = silk.segment[0]
		var on_left := from.is_equal_approx(roof.body.hero.wrist_position(true))
		var on_right := from.is_equal_approx(roof.body.hero.wrist_position(false))
		check(on_left or on_right, "strand starts at an actual wrist")
		check(from.y > roof.body.hero.global_position.y+.3, "no grounded wrist")
		var owned: bool = roof.review.lines._lines.values().any(func(line): return line.silk == silk)
		owned = owned or roof.strike_silk._lines.values().any(func(line): return line.silk == silk)
		check((roof.melee_web.released or owned) and not roof.manual_branch and roof.web != roof.Web.PULLING, "automatic ownership")
		if from.distance_to(silk.segment[1]) > .02: count += 1
	return count

func _r_alone() -> void:
	for ms in [60,180,350,500]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		roof.rotation_bank.random.seed = 7
		var start := who.position
		_press_r(roof,ms)
		var cast := false
		var tug := false
		for tick in 60:
			roof._physics_process(DT)
			if _visible(roof): cast = true
			if who.hits: break
			if who.position.z < start.z-.01: tug = true
		check(cast and (ms != 60 or tug), "R alone casts before impact at %d ms" % ms)
		check(who.hits == 1 and roof.rhythm.shot == 0. and not who.primed and not who.mark, "R alone connects without a T mark %d" % ms)
		roof.cancel()
		check(not _visible(roof), "cancel retracts both lines")
		for patch in roof.melee_web._patches: check(not patch.visible,"cancel removes all automatic web patches")
		roof.free()

func _close_cast() -> void:
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	roof.rotation_bank.random.seed = 7
	_press_r(roof,60)
	var shown := 0
	var bowed := false
	var across_hit := false
	var contact_at := Vector3.INF
	var web = roof.melee_web
	var stuck := false
	for tick in 42:
		roof._physics_process(DT)
		if _visible(roof):
			shown += 1
			if web._patches[0].is_visible_in_tree(): stuck = true
			var curve: PackedVector3Array = roof.auto_strands[0].curve
			if curve.size() == 25 and curve[12].distance_to(curve[0].lerp(curve[24],.5)) > .3: bowed = true
			if who.hits:
				if not across_hit: contact_at = who.position
				across_hit = true
				check(not web.attached and who.position == contact_at,"retract never pulls again")
				check("WEB" in roof.caption,"label an actual R assist")
	check(bowed and across_hit and shown >= 11 and stuck,"close silk arcs out, sticks through contact and releases visibly")
	check(not _visible(roof) and not web.kind and not who.primed and who.mark == 0.,"visual release expires independently of T")
	check(not web._patches[0].visible,"the patch vanishes when its own line expires")
	roof.free()
	roof = _link_roof()
	who = roof.targets[0]
	web = roof.melee_web
	who.web(1,who.chest(),Vector3.BACK)
	var manual := who.web_disc.transform
	check(web.begin(Webs.ZIP,roof,who),"same target can be reeled with an independent T mark")
	web.step(DT)
	web.draw()
	check(web.attached and web._patches[0].visible and who.primed and who.web_disc.transform == manual,"auto patch and manual T mark coexist")
	web.clear()
	check(not web._patches[0].visible and who.splat.visible and who.primed,"manual mark survives clearing R silk")
	roof.free()

# Count distinct starts including Full suffixes, misses and explicit T-R.
# Stable opponents isolate the input mix from the crew's chase and mortality.
func _web_melee(mixed: bool, easy: bool) -> void:
	var roof = _link_roof()
	roof.easy = easy
	var who: Partner = roof.targets[0]
	roof.rotation_bank.random.seed = 7
	roof.melee_web._random.seed = 13
	var starts := 0
	var visible := 0
	var caught := 0
	var manual := 0
	var requests := 0
	var mark_grants := 0
	while starts < 100 and requests < 130:
		roof.cancel()
		roof.body.position = roof.SITE
		roof.body.grounded = true
		roof.body.velocity = Vector3.ZERO
		roof.body.hero.rotation = Vector3.ZERO
		roof.rhythm.stamina = 100.
		who.reset()
		who.hits = 0
		who.position = roof.SITE+Vector3.BACK*([1.3,3.,9.][requests%3] if mixed else 1.3)
		who.rotation.y = PI
		who.actor.advance(0.)
		var shot := mixed and requests%7 == 3
		if shot: who.position = roof.SITE+Vector3.BACK*1.3
		# _process offsets the camera over the shoulder. Re-aim the reticle
		# at each reset so hard mode has the same sightline as easy mode.
		var camera: Camera3D = roof.body.camera
		camera.rotation.y = PI+asin(camera.h_offset/who.position.distance_to(roof.body.position))
		camera.rotation.x = -atan(.1*tan(deg_to_rad(camera.fov)*.5))
		if shot:
			roof.focus = who
			_tap(roof,KEY_T)
			for tick in 30:
				roof._physics_process(DT)
				if who.mark > 0.: break
			check(who.mark > 0., "manual shot reaches partner")
		_press_r(roof,HOLDS[requests%10] if not shot else 60,[0,KEY_W,KEY_D,KEY_S,KEY_A][requests%5] if mixed and not shot else 0)
		requests += 1
		var shown := false
		var attached := false
		var turn: int = roof.rotation_bank.turn
		for tick in 270:
			roof._physics_process(DT)
			if shot and who.pulled: who.stun(.65)
			if turn != roof.rotation_bank.turn:
				if starts >= 100: break
				turn = roof.rotation_bank.turn
				starts += 1
				shown = false
				attached = false
				if shot: manual += 1
			if _visible(roof) and not shown:
				shown = true
				visible += 1
				check(not shot,"T-R never borrows a second line")
			if (roof.melee_web.attached or roof.review.lines.connected) and not attached:
				attached = true
				caught += 1
			if not shot and (who.mark > 0. or who.primed): mark_grants += 1
			if not roof.pending and not roof.move: break
	print("Mixed" if mixed else "Straight"," easy=",easy," starts=",starts," visible=",visible," attached=",caught," manual=",manual," automatic marks=",mark_grants)
	check(starts == 100 and visible >= 60 and caught >= 60 and not mark_grants, "real automatic attempts per route")
	check(not mixed or manual >= 8, "mixed sample includes T-directed strikes")
	roof.free()

func _manual_aim() -> void:
	for easy in [true,false]:
		var roof = _link_roof()
		roof.easy = easy
		var who: Partner = roof.targets[0]
		var camera: Camera3D = roof.body.camera
		camera.rotation.x = -atan(.1*tan(deg_to_rad(camera.fov)*.5))
		for speed in [0.,24.]:
			roof.body.velocity = Vector3.RIGHT*speed
			var old: float = .48 + 20.*(.062 if easy else .025) + speed/24.*2.6*(1. if easy else .65)
			for scale in [1.33,1.37]:
				roof.focus = null
				who.position = roof.SITE+Vector3(old*scale,0.,20.)
				roof._select_target()
				check((roof.focus == who) == (scale < 1.35),"35 percent assist at speed "+str(speed))
		roof.body.velocity = Vector3.ZERO
		who.position = roof.SITE+Vector3.BACK*46.1
		roof._select_target()
		check(not roof.focus,"target beyond T range")
		who.position.z -= .2
		var wall := _box(roof.SITE+Vector3(0.,1.,20.),Vector3(5.,4.,.4))
		await physics_frame
		roof._select_target()
		check(not roof.focus,"long T cannot aim through a wall")
		wall.free()
		await physics_frame
		roof._select_target()
		check(roof.focus == who,"acquire long T")
		_tap(roof,KEY_T)
		for tick in 80:
			roof._physics_process(DT)
			if who.mark: break
		check(who.mark > 0. and who.hits == 1 and roof.can_reconnect(),"long T lands and reconnects")
		_tap(roof,KEY_T)
		for tick in 10:
			roof._physics_process(DT)
			if roof.web == roof.Web.PULLING: break
		check(roof.tether == who and roof.web == roof.Web.PULLING,"long T-T retains the actual target")
		roof.free()

func _approach() -> void:
	var lane = _link_roof()
	var aimed: Partner = lane.targets[0]
	lane.easy = false
	lane.queued_aim = Vector3.BACK
	aimed.position = lane.SITE + Vector3(0.,0.,9.)
	check(not lane.focus and Webs.distant(lane) == aimed,"directly aimed R with an offset reticle")
	aimed.position.x += 2.
	check(not Webs.distant(lane),"no off-axis zip outside the hard lane")
	aimed.position.x -= 2.
	lane.body.camera.rotation.x = 1.
	check(not Webs.distant(lane),"looking overhead excludes aim fallback")
	lane.free()
	for row in [[9.,60],[9.,180],[9.,350],[9.,500],[12.,60],[12.1,60]]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		who.position.z = roof.SITE.z+row[0]
		roof.body.add_capsule()
		_press_r(roof,row[1])
		var starts := []
		var attached := false
		for tick in 155:
			var before: Vector3 = roof.body.position
			roof._physics_process(DT)
			if roof.move and roof.age == 0.: starts.append(roof.move)
			if roof.melee_web.attached: attached = true
			check(before.distance_to(roof.body.position) <= roof.REEL_SPEED*DT+.001, "bounded approach")
			if roof.melee_web.waiting: check(not who.hits, "no strike until arrival")
			if not roof.move: break
		if row[0] <= 12.:
			check(attached and who.hits and roof.body.position.distance_to(who.position) < 1.5, "swept zip %s" % [row])
			if row[1] == 500: check(starts == ["Cross","Body one-two","Haymaker"], "zip route %s" % [starts])
		else:
			check(not attached and not who.hits and roof.body.position == roof.SITE, "12.1 m stays out of reach")
		roof.free()
	for failure in ["cover","step","intercept","low obstacle","turn"]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		who.position.z = roof.SITE.z+9.
		roof.body.add_capsule()
		if failure == "turn": roof.body.camera.rotation.y = 0.
		_press_r(roof)
		roof._physics_process(DT)
		var block: StaticBody3D
		if failure == "cover":
			block = _box(roof.SITE+Vector3(0.,1.,3.),Vector3(3.,3.,.12))
			await physics_frame
		elif failure != "turn":
			roof._physics_process(DT)
			check(_visible(roof) == 1, "real flight before "+failure)
			match failure:
				"step": who.position.x += 2.
				"intercept": _add_partner(roof,roof.SITE+Vector3.BACK*5.)
				"low obstacle":
					block = _box(roof.SITE+Vector3(0.,.2,3.),Vector3(3.,.4,.12))
					await physics_frame
		for tick in 70: roof._physics_process(DT)
		check(not who.hits and not _visible(roof) and not roof.melee_web.kind, "clean miss "+failure)
		if failure == "low obstacle": check(roof.body.position.z-roof.SITE.z < 2.7, "capsule stops under clear sightline")
		else: check(roof.body.position == roof.SITE, "no phantom pull "+failure)
		if block: block.free()
		roof.free()

func _full_web_cycles() -> void:
	var zips := [
		["Cross","Body one-two","Haymaker"],
		["Lead snap","Uppercut","Flip kick"],
		["Long cross","Side kick","Palm slam"],
	]
	var trips := [["Leg sweep","Palm slam"]]
	for distant in [true,false]:
		var bank := Rotation.new(7)
		var openers := {}
		var expected := zips if distant else trips
		for i in expected.size():
			var roof = _link_roof()
			roof.rotation_bank = bank
			var who: Partner = roof.targets[0]
			if distant:
				who.position.z = roof.SITE.z + 9.
				roof.body.add_capsule()
			else:
				who.velocity.x = 2.
			_press_r(roof,500)
			var starts := []
			var attached := false
			var before := bank.turn
			roof.body.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			for tick in 270:
				# Let the launcher lift the partner into the final kick.
				if roof.move == "Uppercut" and who.state == "fall": who.mobile = true
				if who.mobile: await physics_frame
				_air_tick(roof,DT)
				if not roof.move and roof.sequence.remaining.is_empty(): break
				if roof.move and roof.age == 0.: starts.append(roof.move)
				if roof.melee_web.attached and roof.melee_web.kind == (Webs.ZIP if distant else Webs.TRIP):
					attached = true
			var contacts := 0
			for name in starts: contacts += Moves.hit_count(name)
			check(attached and starts in expected and who.hits == contacts, "complete Full web route and all contacts %s" % [starts])
			check(bank.turn-before == starts.size(), "one rotation entry per web attack")
			if starts: openers[Moves.source_id(starts[0])] = true
			roof.free()
		check(openers.size() == expected.size(), "Full web routes rotate compatible openers %s" % [openers])

func _ownership() -> void:
	for owner in ["T","swing","both"]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		who.position.x += 2.
		_add_partner(roof,roof.SITE+Vector3.BACK*2.1)
		var other: Partner = roof.targets[1]
		if owner != "swing": _held_line(roof)
		if owner != "T":
			roof.body.anchor = {"point":roof.SITE+Vector3.UP*5.}
			roof.body.hero.web_left = false
		var original = roof.tether
		roof.rhythm.shot = .5
		var web = roof.melee_web
		check(not web.begin(Webs.PAIR,roof,other,who),"double pull cannot borrow an occupied wrist "+owner)
		check(web.begin(Webs.KICK,roof,other) == (owner != "both"),"free hand "+owner)
		if owner != "both":
			web.step(DT)
			check(_visible(roof) == 1, "independent visible release "+owner)
			var line = roof.auto_strands[0]
			check(not line.segment.is_empty() and line.segment[0].is_equal_approx(roof.body.hero.wrist_position(owner == "swing")), "free wrist "+owner)
			var block := _box(roof.SITE+Vector3(0.,1.,1.3),Vector3(2.,3.,.1))
			await physics_frame
			var before := other.position
			web.step(DT)
			check(other.position == before and not web.attached and not _visible(roof), "immediate release behind cover "+owner)
			block.free()
		check(roof.tether == original and roof.rhythm.shot == .5 and not other.primed and not other.mark, "T untouched "+owner)
		check((not roof.body.anchor.is_empty()) == (owner != "T"), "swing untouched")
		if original: check(who.mark == 4. and roof.web == roof.Web.LINE, "held mark retained")
		roof.free()
	var plain = _link_roof()
	_press_r(plain)
	plain._physics_process(DT)
	# Block only the casting wrist. The physical strike still has a route.
	var wrist: Vector3 = plain.body.hero.wrist_position(false)
	var point: Vector3 = wrist.lerp(plain.targets[0].chest(),.22)
	var cover := _box(point,Vector3(.25,.26,.12))
	await physics_frame
	for tick in 35:
		plain._physics_process(DT)
		check(not _visible(plain), "no strand through wrist cover")
		if plain.targets[0].hits: break
	check(plain.targets[0].hits == 1,"plain light still connects")
	cover.free()
	plain.free()

func _environment_actions() -> void:
	var seen := {}
	for kind in [Webs.ZIP,Webs.KICK,Webs.TRIP,Webs.INTERRUPT,Webs.PENDULUM,Webs.ORBIT,Webs.TWIN,Webs.PAIR,Webs.WALL,Webs.DRAG]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		var web = roof.melee_web
		var box: StaticBody3D
		var ms := 60
		var forced := ""
		var direction := 0
		match kind:
			Webs.TRIP:
				check(not web.begin(kind,roof,who), "no stationary trip")
				who.velocity.x = 2.
				ms = 500
			Webs.INTERRUPT:
				check(not web.begin(kind,roof,who), "no invented windup")
				who._start_strike("Jab")
				who.strike_age = .31
				check(not web.begin(kind,roof,who), "cannot cancel a past impact")
				who.strike_age = .02
			Webs.PENDULUM:
				check(not web.begin(kind,roof,who), "no imagined overhead support")
				who.position.z = roof.SITE.z+2.6
				box = _box(roof.SITE+Vector3.UP*5.,Vector3(5.,.2,5.))
				await physics_frame
				roof.body.velocity.z = 4.
				forced = "Front thrust"
			Webs.ORBIT:
				roof.body.add_capsule()
				box = _box(roof.SITE+Vector3(-1.,1.,1.2),Vector3(.5,2.,1.))
				await physics_frame
				check(not web.begin(kind,roof,who), "blocked shoulder path")
				box.free()
				box = null
				await physics_frame
				forced = "Lead snap"
			Webs.TWIN:
				ms = 350
				forced = "Palm slam"
			Webs.PAIR:
				check(not web.begin(kind,roof,who),"pair requires two opponents")
				_add_partner(roof,who.position+Vector3.RIGHT*1.65)
				ms = 350
			Webs.WALL:
				check(not web.begin(kind,roof,who), "no imaginary backing wall")
				box = _box(roof.SITE+Vector3(0.,1.,2.1),Vector3(5.,2.,.12))
				await physics_frame
				ms = 350
			Webs.DRAG:
				check(not web.begin(kind,roof,who), "no drag on standing opponent")
				who.state = "fall"
				who.position.y += 1.
				who.velocity.y = 4.
				direction = KEY_S
			Webs.KICK: forced = "Front thrust"
		_press_r(roof,ms,direction)
		roof._physics_process(DT)
		if forced:
			roof.move = forced
			roof.victim = who
			roof._play_strike(who.position-roof.body.position,false,false)
			check(web.begin(kind,roof,who), "eligible "+kind)
		var moved := false
		var rises := false
		var collided := false
		var starts := [roof.move]
		var start := who.position
		for tick in 140:
			roof._physics_process(DT)
			var lines := _visible(roof)
			if web.attached and lines and web.kind == kind:
				seen[kind] = true
				if kind == Webs.TWIN: check(lines == 2, "one drive from both wrists")
			if kind == Webs.PAIR and not collided and who.position.distance_to(roof.targets[1].position) <= .63:
				collided = true
				var damage: int = roof.environment.SMASH_DAMAGE
				for partner in roof.targets:
					check(partner.health == partner.HEALTH-damage and partner.last_contact.move == "Collision", "double pull damages each body on collision")
				check(roof.total == 2*damage and roof.chain == 1,"one scored smash")
				if roof.get("environment"): check(roof.environment.collisions.size() == 1, "one swept collision event")
			if not who.hits:
				if who.position.z < start.z-.01: moved = true
				if kind == Webs.WALL: check(not who.bound, "no remote restraint")
				if kind == Webs.PENDULUM and roof.body.position.y > roof.SITE.y+.06:
					rises = true
					check(roof.body.velocity.length() >= 3.95, "retains tangent")
				if web.attached and kind == Webs.TRIP: check(who.velocity.is_zero_approx(), "trip cuts stride")
				if web.attached and kind == Webs.INTERRUPT:
					check(not who.strike and who.state == "stun", "interrupt before damage")
					if who.has_method("disarm"): check(not who.get("armed"), "armed opponent relinquishes rifle")
				if web.attached and kind == Webs.DRAG:
					check(who.velocity.y == -10., "downward release")
					if who.get("ground_bounce") != null: check(who.get("ground_bounce"), "arm one physical floor bounce")
			if roof.move and roof.age == 0.: starts.append(roof.move)
			if not roof.move: break
		match kind:
			Webs.TWIN: check(who.hits == 1, "one accelerated heavy contact")
			Webs.KICK: check(moved and who.hits == 1, "one reel kick")
			Webs.TRIP: check(starts == ["Leg sweep","Palm slam"], "trip follow-up %s" % [starts])
			Webs.ORBIT: check(who.hits and roof.body.position.z > who.position.z, "strike from behind")
			Webs.PENDULUM: check(rises and who.hits and roof.body.anchor.is_empty(), "pendulum arc and physical hit")
			Webs.PAIR: check(collided and who.hits+roof.targets[1].hits == 2+Moves.hit_count(starts[0]), "one impact per victim plus the authored strike")
			Webs.WALL: check(who.bound == 2. and who.position.z > start.z+.3, "restraint on actual wall impact")
		if box: box.free()
		roof.free()
	check(seen.size() == 10, "ten attached techniques %s" % [seen.keys()])

func _rifle() -> void:
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	# Older practice partners have no rifle ownership API.
	if who.has_method("disarm"):
		who.gun = "lock"
		_press_r(roof)
		for tick in 3: roof._physics_process(DT)
		check(not who.hits and not who.get("armed") and not who.gun and not who.rifle.visible, "catch the locked rifle before firing")
	roof.free()

# Isolate the opportunity rate from the separate four-in-five wrist rotation.
func _web_cadence(dt: float) -> void:
	for kind in [Webs.PAIR,Webs.WALL]:
		var roof = _link_roof()
		var web = roof.melee_web
		var deck := _box(roof.SITE-Vector3.UP,Vector3(12.,2.,12.))
		var wall: StaticBody3D
		roof.victim = roof.targets[0]
		if kind == Webs.PAIR: _add_partner(roof,roof.victim.position+Vector3.RIGHT*2.45)
		else: wall = _box(roof.SITE+Vector3(0.,1.,2.1),Vector3(5.,2.,.12))
		await physics_frame
		roof.move = "Cross jab"
		roof.limb = "RightHand"
		roof.impact = .2
		var starts := []
		for i in 6:
			web._owed = 1
			web.start(roof,false)
			for tick in ceili(.2/dt):
				web.step(dt)
				if web.attached or not web.kind: break
			if web.attached and web.kind == kind: starts.append(i+1)
			web.clear()
		check(starts == [1,2,4,5],"%s twice per three eligible starts %s"%[kind,starts])
		if wall: wall.free()
		deck.free()
		roof.free()

func _neutral_smash(dt: float) -> void:
	for outcome in ["hit","blocked","lost","cancel"]:
		var roof = _link_roof()
		var first: Partner = roof.targets[0]
		_add_partner(roof,first.position+Vector3.RIGHT*2.45)
		var second: Partner = roof.targets[1]
		first.mobile = true
		second.mobile = true
		var start := first.position
		var end := second.position
		var web = roof.melee_web
		var deck := _box(roof.SITE-Vector3.UP,Vector3(12.,2.,12.))
		await physics_frame
		_press_r(roof,60)
		roof._physics_process(dt)
		check(web.kind == Webs.PAIR and web.waiting,"neutral tap selects a double pull")
		var opened := false
		var tightened := false
		var block: StaticBody3D
		for tick in 40:
			var before := first.position
			roof._physics_process(dt)
			var count := _visible(roof)
			if not web.kind: break
			if not web.attached: continue
			check(count == 2 and web._lines[0].who != web._lines[1].who,"two wrists attach to different opponents")
			var slack := 0.
			for strand in roof.auto_strands:
				var points: PackedVector3Array = strand.curve
				if points.size() == 25: slack += points[12].distance_to(points[0].lerp(points[24],.5))
			if not opened and slack > .45:
				opened = true
				check(first.position.x == start.x and second.position.x == end.x and not first.hits and not second.hits,"slack precedes force")
				match outcome:
					"blocked":
						# Chest-height sight remains clear. Neither capsule may pass.
						block = _box(start.lerp(end,.5)+Vector3.UP*.14,Vector3(.12,.28,.9))
						await physics_frame
					"lost": second.dead = true
					"cancel": roof.cancel()
			if before.x != first.position.x:
				check(slack < .01 and before.distance_to(first.position) <= 20.*dt+.001,"taut bounded pull")
				tightened = true
			if first.hits: break
		check(opened,"both lines visibly loose before a smash")
		if outcome == "hit":
			check(tightened and first.position.distance_to(second.position) <= .625,"actual capsule contact")
			check(first.velocity.x < -4. and second.velocity.x > 4. and roof.freeze > 0.,"opposing recoil and hitstop")
			check(not roof.environment.web_smash(first,second,web._action) and first.hits == 1 and second.hits == 1,"no repeat debit")
		else:
			check(not first.hits and not second.hits and not roof.environment.collisions and not _visible(roof),"no phantom smash "+outcome)
		if block: block.free()
		deck.free()
		roof.free()

func _surface_ties(dt: float) -> void:
	for kind in [Webs.FLOOR,Webs.WALL,"Rock","Crate"]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		var web = roof.melee_web
		var technique: String = Webs.OBJECT if kind in ["Rock","Crate"] else kind
		check(not web.begin(technique,roof,who),"no imaginary anchor "+kind)
		var deck := _box(roof.SITE-Vector3.UP,Vector3(18.,2.,18.))
		var support := deck
		await physics_frame
		if kind == Webs.WALL:
			support = _box(roof.SITE+Vector3(0.,1.,2.1),Vector3(5.,2.,.12))
		elif technique == Webs.OBJECT:
			roof.throwables.enter()
			var item = roof.throwables.loose[0 if kind == "Rock" else 2]
			item.mesh.global_position = who.position+Vector3(1.3,item.size().y*.5+.025,0.)
			support = item.body
		await physics_frame
		# Use the ordinary tap path. A bare floor only becomes eligible
		# after several attacks, so let the selector take its normal turns.
		var caught := false
		for attempt in 7:
			roof.cancel()
			roof.body.position = roof.SITE
			roof.body.grounded = true
			roof.body.velocity = Vector3.ZERO
			who.reset()
			who.hits = 0
			who.mobile = true
			who.rotation.y = PI
			who.actor.advance(0.)
			_press_r(roof,60)
			for tick in ceili(1.2/dt):
				roof._physics_process(dt)
				if web.attached and web.kind == technique: caught = true
				if not who.hits: check(not who.bound,"no remote pin "+kind)
				if who.bound > 0. or not roof.move: break
			if who.bound: break
		check(caught and who.bound > 0. and roof.environment.restraints.has(who),"neutral restraint "+kind)
		if who.bound:
			var tie = roof.environment.restraints[who]
			check(tie.anchor.collider == support and tie.patch.is_visible_in_tree(),"splat on actual support "+kind)
			check(tie.line.segment[0].is_equal_approx(who.core()) and not who.primed and not who.mark,"attachment follows body without marking "+kind)
			roof.cancel()
			roof.environment.step(dt)
			check(who.bound > 0. and not tie.line.segment.is_empty(),"restraint outlives wrist "+kind)
			if kind == Webs.FLOOR:
				check(who.actor.assigned_animation == "Kneel","floor uses the existing low reaction")
				for tick in ceili(2.1/dt):
					who.step(dt,roof.body.position)
					roof.environment.step(dt)
					if not who.bound: break
			else:
				if kind == "Rock":
					support.get_parent().position.x += .1
				else:
					support.collision_layer = 0
				await physics_frame
				roof.environment.step(dt)
			check(not who.bound and not roof.environment.restraints and tie.line.segment.is_empty(),"pin expires or breaks with support "+kind)
		if kind == Webs.WALL: support.free()
		deck.free()
		roof.free()
