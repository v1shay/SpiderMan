extends "res://../tools/combat_test.gd"
## godot --headless --path game --script "$PWD/tools/paired_reaction_test.gd"
const Reactions = preload("res://combat/reactions.gd")
const Health = preload("res://combat/player_health.gd")
const Finish = preload("res://combat/finish.gd")
const REPORT := "res://../tools/combat/reaction_pairs.json"
var body: LinkPlayer
var health := Health.new()
var accepted := 0
var cancelled := 0
var worst := 0.

func _slab(at: Vector3, size: Vector3) -> StaticBody3D:
	var deck := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = size
	deck.add_child(collision)
	deck.position = at
	root.add_child(deck)
	return deck

func cancel() -> void:
	cancelled += 1

func run() -> void:
	body = LinkPlayer.new()
	body.flow.draft_time = 0.
	root.add_child(body)
	body.add_child(body.camera)
	body.hero = Striker.new(load(ProjectSettings.globalize_path("res://").path_join("../tools/fixtures/striker.scn")))
	body.add_child(body.hero)
	body.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	health.setup(self)
	var man := Henchman.new()
	root.add_child(man)
	man.setup(Vector3.ZERO,false)
	man.actor.advance(0.)
	_check_report()
	_check_outgoing(man)
	_check_incoming()
	var floor_body := _slab(Vector3.DOWN*.5,Vector3(8.,1.,8.))
	await physics_frame
	_check_states(man)
	floor_body.free()
	# Clear the contact from the standing fixture before measuring flight.
	man.reset()
	man.step(1./60.,Vector3.ZERO)
	await _check_pacing(man)
	var deck := _slab(Vector3.DOWN*3.5,Vector3(12,1,12))
	var roof = _link_roof()
	if not roof:
		quit(1)
		return
	var site := _slab(roof.SITE+Vector3.DOWN*3.5,Vector3(12,1,12))
	roof.free()
	man.reset()
	var wall := _slab(Vector3(1.,.9,0.),Vector3(.2,2.,4.))
	var ceiling := _slab(Vector3(-1.,1.93,0.),Vector3(.8,.2,1.))
	await physics_frame
	check(man.has_grip_space(),"supported grip")
	check(not man.has_grip_space(Vector3.RIGHT*.9),"blocked grip")
	check(not man.has_grip_space(Vector3.LEFT),"low ceiling")
	check(not man.has_grip_space(Vector3.BACK*5.8),"unsupported edge")
	wall.free()
	ceiling.free()
	for hz in [60,120]:
		for heavy in [false,true]:
			for mirror in [false,true]: _check_grip(man,heavy,mirror,hz)
	_interruptions()
	deck.free()
	site.free()
	man.free()
	body.free()
	print("Paired reactions ",accepted," accepted events, worst grip gap ",worst," m, ",failures," failures")
	quit(int(failures > 0))

func _check_report() -> void:
	var path := ProjectSettings.globalize_path(REPORT)
	if not FileAccess.file_exists(path):
		check(false,"Missing pair audit")
		return
	var report: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var seen := {}
	var families := {}
	for row in report.victims:
		check(not seen.has(row.id) and row.reason and row.status != "verified","invalid or duplicate catalog record")
		seen[row.id] = row
		families[row.family] = true
	check(seen.size() == 146 and families.size() == 109,"Studio coverage")
	check(seen.N1923.candidate == "N1934" and seen.N1923.seconds != seen.N1923.attacker_seconds,"air throw timing gap")
	check(FileAccess.get_sha256("res://combat/paired_takes.res") == report.sha256["paired_takes.res"], "paired bank digest")
	seen.clear()
	for row in report.contacts:
		var id := "%s/%s/%d" % [row.attacker,row.move,row.beat]
		check(not seen.has(id) and row.has("impact") and row.onset == 0 and row.exit > 0. and row.joint != "",id)
		seen[id] = true
		var beat := int(row.beat)
		if row.attacker == "player":
			check(Reactions.outgoing(row.move,beat,false,false) == row.response,id+" response")
			if Moves.TAKES.has(row.move) and row.move not in ["Barrage","Twip","Object throw"]:
				check(absf(row.impact-Moves.impact_time(row.move,beat)) < .0001,id+" timing")
		else:
			check(row.attacker == "henry" and Reactions.incoming(row.move,false) == row.response,id+" role")
			if row.move != "Bullet":
				check(is_equal_approx(row.impact,Henchman.STRIKES[row.move][0]),id+" timing")
	var required := Reactions.INCOMING.size()
	for move in Reactions.OUTGOING: required += Reactions.OUTGOING[move].size()
	check(seen.size() == required and required > 100,"complete playable contact inventory")

func _check_outgoing(man: Henchman) -> void:
	for move in Moves.TAKES:
		if Moves.TAKES[move][6]:
			check(Reactions.mapped(move,0) and Reactions.OUTGOING[move].size() == Moves.hit_count(move),move+" beat inventory")
	for style in Finish.MOVES: check(Reactions.mapped(Finish.MOVES[style],0),style)
	for move in Reactions.OUTGOING:
		for mirror in [false,true]:
			man.reset()
			man.set_heavy(mirror)
			var before := man.hits
			var instance := -1
			for beat in Reactions.OUTGOING[move].size():
				var at := man.chest()
				var prior := man.actor.current_animation_position
				var last: bool = beat+1 == Reactions.OUTGOING[move].size()
				var mode: String = Moves.TAKES[move][10] if last and Moves.TAKES.has(move) else "light"
				man.hit(1,Vector3.FORWARD,mode,Hitbox.BODY,move,beat,mirror,at)
				var key := Reactions.outgoing(move,beat,mirror,mode in ["launch","down"])
				var event := man.last_contact
				check(key and event.response == key and event.beat == beat and event.point == at and event.target == man.get_instance_id(),move+" actual contact")
				check(event.outcome == "paired" and man.hits == before+beat+1 and man.health == 159.-beat,move+" damage")
				if beat == 0:
					instance = event.instance
					check(is_zero_approx(man.actor.current_animation_position),move+" starts at contact")
				else:
					check(instance == event.instance and is_equal_approx(prior,man.actor.current_animation_position),move+" continuous reaction")
				var clip := man.actor.get_animation(man.actor.assigned_animation)
				var take := Reactions.BANK.get_animation(key)
				check(clip and take and clip.get_track_count() == 18,move+" tracks")
				for i in 6: man.step(1./60.,Vector3.ZERO)
				var sample := man.actor.current_animation_position
				check(is_equal_approx(sample,(prior if beat else 0.)+.1*Reactions.RATE),move+" single rate")
				check(clip.rotation_track_interpolate(10,sample).angle_to(take.rotation_track_interpolate(10,.1*Reactions.RATE)) < .01,move+" sampled head")
				check(man.rig.get_bone_pose_rotation(11).angle_to(clip.rotation_track_interpolate(10,sample)) < .01,move+" live pose")
				accepted += 1
			check(not Reactions.mapped(move,Reactions.OUTGOING[move].size()),move+" reject invalid beat")

func _check_incoming() -> void:
	var poses := {}
	for move in Henchman.STRIKES.keys()+["Bullet"]:
		var kind: String = "bullet" if move == "Bullet" else Henchman.STRIKES[move][4]
		for terminal in [false,true]:
			health.reset()
			if terminal: health.health = 1.
			var at := body.position+Vector3(.15,1.3,0.)
			var count := cancelled
			check(health.hurt(kind,10,Vector3.FORWARD,move,at),move+" accepted")
			var key := Reactions.incoming(move,terminal)
			check(key and health.last_contact.response == key and health.last_contact.point == at and cancelled == count+1,move+" fitted receipt")
			check(is_zero_approx(body.hero.player.current_animation_position), move+" synchronized onset")
			for i in 6: health.step(1./60.)
			check(is_equal_approx(body.hero.player.current_animation_position,.1*Reactions.RATE),move+" scaled once")
			var head := body.hero.rig.get_bone_pose_rotation(body.hero.bone("Head"))
			if not terminal:
				for other in poses: check(head.angle_to(poses[other]) > .002,move+" distinct from "+other)
				poses[move] = head
			else:
				check(health.state == "dead" and not health.hurt(kind,10,Vector3.LEFT,move),move+" terminal")
			health.grace = .3
			check(not health.hurt(kind,10,Vector3.LEFT,move) and cancelled == count+1,move+" immune")
			accepted += 1
	health.reset()
	health.hurt("bullet",12,Vector3.RIGHT)
	check(health.wounds == 1 and health.state == "down","shot")
	for i in 90: health.step(1./60.)
	check(health.state == "up","kip up")
	for i in 155: health.step(1./60.)
	check(health.open() and health.hurt("bullet",12,Vector3.RIGHT) and health.state == "dead","second shot")
	health.reset()

func _check_states(man: Henchman) -> void:
	man.reset()
	man.set_heavy(false)
	man.level = 2
	man.hit(6,Vector3.BACK*8.,"light",Hitbox.ARM,"Cross")
	check(man.last_contact.response == "cross" and man.velocity.z == 2. and man.health == 154.,"repeat keeps resistance and recoil")
	man.hold(.02)
	man.resume()
	check(is_zero_approx(man.actor.current_animation_position),"hitstop")
	man.restrain()
	man.hit(5,Vector3.RIGHT*4.,"launch",Hitbox.LEG,"Rising kick")
	check(man.bound > 0. and man.velocity.is_zero_approx() and man.last_contact.response == "rise left","bound")
	man.hit(200,Vector3.FORWARD,"light",Hitbox.BODY,"Jab")
	check(man.dead and man.downed() and man.last_contact.response == "jab down left","lethal")
	var hits := man.hits
	man.hit(3,Vector3.ZERO,"light",Hitbox.BODY,"Cross")
	check(man.hits == hits,"dead immunity")
	man.reset()
	man.hit(1,Vector3.ZERO,"light",Hitbox.BODY,"Cross jab")
	var prior: int = man.last_contact.instance
	man.step(.05,Vector3.ZERO)
	man.hit(1,Vector3.ZERO,"light",Hitbox.BODY,"Cross jab")
	check(prior != man.last_contact.instance and is_zero_approx(man.actor.current_animation_position),"new attack restarts only on new opener")
	man.broken = 2.
	for i in 45: man.step(1./60.,Vector3.ZERO)
	check(man.state == "stun" and man.actor.assigned_animation == "Stun","break outlasts response")
	man.reset()
	man.hit(2,Vector3.ZERO,"light",Hitbox.LEG,"unknown")
	check(man.actor.assigned_animation == "Kneel" and man.last_contact.outcome == "fallback","record unpaired")

func _check_grip(man: Henchman, heavy: bool, mirror: bool, hz: int) -> void:
	man.reset()
	man.set_heavy(heavy)
	man.rotation.y = PI
	man._enter("fall","Fall",INF,0.)
	man.actor.seek(.38,true)
	var limb := Moves.limb_of("Reel catch",mirror)
	var age := Moves.impact_time("Reel catch")
	Moves.play(body.hero,"Reel catch",mirror,Vector3.BACK)
	for i in 15: body.hero.player.advance(age/15.)
	var hand := body.hero.joint(limb)
	man.position += hand-man.chest()+Vector3.BACK*.16
	var part := Hitbox.sweep(man.rig,hand,hand,.13)
	check(part >= 0,"fixture hand hits the live capsule")
	man.hit(5,Vector3.BACK,"light",Hitbox.BODY,"Reel catch",0,mirror,Hitbox.point)
	check(not man.begin_grip(hand+Vector3.UP*3.,age,age+.14),"reject unreachable hold")
	check(man.begin_grip(hand,age,age+.14),"confirm grip")
	if not man.gripping: return
	var release := age+.14
	while age < release:
		var dt := minf(release-age,1./hz)
		age += dt
		body.hero.player.advance(dt)
		hand = body.hero.joint(limb)
		var motion := man.grip_motion(hand,age)
		man.move_and_collide(motion.limit_length(14.*dt))
		worst = maxf(worst,hand.distance_to(man.grip_point()))
	check(worst <= .10001 and is_equal_approx(man.grip_age,release),"grip alignment at %d Hz" % hz)
	if mirror:
		man.hit(4,Vector3.LEFT,"light",Hitbox.BODY,"Cross")
		man.end_grip()
		check(not man.gripping and man.last_contact.move == "Cross","interrupted hold")
	else:
		man.end_grip()
		check(not man.gripping and man.actor.assigned_animation.begins_with("pair/catch down"),"release into tumble")

# Run the arena's actual contact and cancellation paths. The new recipient
# must win even if a held body was paused in the previous hitstop.
func _interruptions() -> void:
	for route in ["grip","finish"]:
		for player_hit in [false,true]:
			var roof = _link_roof()
			if not roof: return
			var who: Partner = roof.targets[0]
			_add_partner(roof,roof.body.position+Vector3.RIGHT)
			var other: Partner = roof.targets[1]
			other.strike = "Elbow"
			roof.victim = who
			roof.finish.focus = 80
			if route == "grip":
				who._enter("fall","Fall",INF,0.)
				who.actor.seek(.38,true)
				roof.body.grounded = false
				roof.place = "intercept"
				roof.move = "Reel catch"
				roof.limb = "LeftHand"
				roof.duration = Moves.TAKES[roof.move][3]
				Moves.play(roof.body.hero,roof.move,false,Vector3.BACK)
				roof.age = Moves.impact_time(roof.move)
				for i in 15: roof.body.hero.player.advance(roof.age/15.)
				var hand: Vector3 = roof._joint(roof.limb)
				who.position += hand-who.chest()+Vector3.BACK*.16
				who.hit(5,Vector3.BACK,"light",Hitbox.BODY,roof.move,0,false,hand)
				roof.air.catch_body(roof,who)
				check(roof.air.grip == who and who.gripping,"live grip confirmed")
			else:
				who.set_heavy(true)
				who.broken = 2.
				roof.place = "finish"
				check(roof.finish.commit(who,roof.finish.offer(who)),"reserve paid finish")
				roof.move = roof.finish.move_name()
				roof.finish.contact(who,Hitbox.BODY,who.chest())
				check(roof.finish.first_hit and who.last_contact.beat == 0,"first finish contact")
			var count := who.hits
			if player_hit:
				roof.hurt("light",10,Vector3.LEFT,roof.body.position+Vector3.UP,other)
				check(roof.health.last_contact.move == "Elbow" and who.hits == count,route+" outside player hit")
			else:
				roof.object_impact(who,who.chest(),Vector3.LEFT,12,Hitbox.BODY)
				check(who.last_contact.move == "Object throw" and who.hits == count+1,route+" outside target hit")
			check(not who.gripping and not roof.air.grip and not roof.move and not roof.finish.target,route+" release both")
			check(roof.finish.focus == 80 and not who.dead and roof.environment.throws.is_empty(),route+" no deferred cost or throw")
			roof.free()
	var roof = _link_roof()
	if not roof: return
	var source: Partner = roof.targets[0]
	source.strike = "Jab"
	roof.body.combat_dodging = true
	roof.age = .1
	roof.hurt("light",8,Vector3.LEFT,source.chest(),source)
	check(roof.health.last_contact.is_empty() and not roof.health.busy(),"evaded contact has no reaction")
	roof.free()

func _check_pacing(man: Henchman) -> void:
	var initial := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		await physics_frame
		for scale_time in [1.,.32]:
			man.reset()
			man.hit(5,Vector3.RIGHT*4.,"light",Hitbox.BODY,"Jab")
			var dt: float = scale_time/hz
			var distance := 0.
			var speed := 4.
			for tick in range(hz/10):
				await physics_frame
				speed -= 2.*dt
				distance += speed*dt
				man.step(dt,Vector3.ZERO)
			check(absf(man.position.x-distance) < .001,"cinematic displacement at %d Hz" % hz)
			check(absf(man.actor.current_animation_position-.1*Reactions.RATE*scale_time) < .0001,"cinematic pose at %d Hz" % hz)
	Engine.physics_ticks_per_second = initial
	await physics_frame
