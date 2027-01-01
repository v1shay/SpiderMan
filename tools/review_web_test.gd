extends "res://../tools/rooftop_test.gd"
## Real fitted wrists, Henry capsules, world collisions and the roof's strand pool.
const Deck = preload("res://combat/training_roof.gd")
const ReviewWeb = preload("res://combat/review_web.gd")
const Pavitr = preload("res://combat/review_p.gd")
const Brand = preload("res://combat/review_b.gd")
const Iron = preload("res://combat/review_i.gd")
const Home = preload("res://combat/review_h.gd")
const Review = preload("res://combat/review_gs.gd")

func run() -> void:
	var old := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		await _profiles(hz)
		_motion(hz)
		await _breaks(hz)
	Engine.physics_ticks_per_second = old
	print("Reviewed web checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _profiles(hz: int) -> void:
	var roof = _moving_roof()
	var who: Partner = roof.targets[0]
	var hero: Striker = roof.body.hero
	roof.easy = false
	var web := ReviewWeb.new()
	var deck := _box(roof.SITE-Vector3.UP*.5,Vector3(30.,1.,30.))
	await physics_frame
	var profiles: Dictionary = Pavitr.DATA.duplicate()
	for bank in [Home.DATA,Brand.DATA,Iron.DATA]:
		for id in bank:
			if bank[id].has("web"): profiles[id] = bank[id]
	var total := 0
	for id in profiles:
		var profile: Dictionary = profiles[id]
		roof.body.position = roof.SITE
		hero.rotation.y = 0.
		roof.forward = Vector3.BACK
		who.position = roof.SITE+Vector3.BACK*(.88 if id == "P01" else 3.5)
		Review.play(hero,id,Vector3.BACK)
		var cues: Array = profile.get("web",[])
		check(web.begin(roof,who,cues),id+" start")
		var attachments := {}
		var hits := {}
		var prev := {}
		for i in ceili(Review.BANK.get_animation(id).length*hz)+1:
			var at := float(i)/hz
			if i: hero.player.advance(1./hz)
			if not web.step(roof,at,1./hz):
				check(false,"%s broke at %.3f"%[id,at])
				break
			hero.rotation.y = atan2(roof.forward.x,roof.forward.z)
			web.draw()
			for line in web._lines.values():
				if line.silk.segment.size() != 2: continue
				if line.patch.visible: attachments[[line.cue[0],line.cue[3]]] = true
				check(line.silk.segment[0].is_equal_approx(hero.wrist_position(line.cue[3])),id+" animated wrist")
			if not Pavitr.DATA.has(id): continue
			for beat in profile.beats:
				var tip := hero.joint(beat[1])
				var last: Vector3 = prev.get(beat[0],tip)
				prev[beat[0]] = tip
				if at < beat[0]-.035 or at > beat[0]+.075 or hits.has(beat[0]): continue
				var joint: String = beat[1].replace("Hand","ForeArm").replace("Foot","Leg")
				var radius: float = roof._strike_radius(beat[1])
				var skip := Hitbox.intent(tip.y-who.position.y,at-beat[0])
				if Hitbox.sweep(who.rig,last,tip,radius,skip) >= 0 or Hitbox.sweep(who.rig,hero.joint(joint),tip,radius,skip) >= 0:
					hits[beat[0]] = snappedf(at,.001)
		check(cues.is_empty() or (attachments.size() == cues.size() and web.connected),id+" attaches every cast")
		total += attachments.size()
		check(web._lines.is_empty(),id+" releases on time")
		check(not who.hits and not who.mark,id+" does not damage or prime")
		if Pavitr.DATA.has(id):
			check(hits.size() == profile.beats.size(),id+" all sweeps within reach")
			print(id," ",hz," Hz guard sweep times ",hits.values())
		web.clear()
	print(hz," Hz tested ",total," attachments on ",profiles.size()-1," web clips")
	deck.free()
	roof.free()

func _motion(hz: int) -> void:
	var roof = _moving_roof()
	var who: Partner = roof.targets[0]
	var web := ReviewWeb.new()
	var dt := 1./hz
	for mode in ["pull","heavy","zip","shot","swing"]:
		var path: String = "pull" if mode == "heavy" else mode
		who.heavy = mode == "heavy"
		var initial: Vector3 = roof.SITE+Vector3.BACK*5.
		who.position = initial
		roof.body.position = roof.SITE
		check(web.begin(roof,who,[[.05,.15,.65,true,path],[.05,.15,.65,false,path]]),mode+" cast")
		var high := 0.
		var side := 0.
		for i in ceili(.7*hz):
			var at := i*dt
			var before: Vector3 = who.position-roof.body.position
			if not web.step(roof,at,dt):
				check(false,mode+" lost line")
				break
			web.draw()
			if at < .15:
				check(not web.connected and who.position == initial and roof.body.position == roof.SITE,"no early movement")
			if at > .16 and at < .65:
				check(web.connected and web._lines.size() == 2,"twin attachment")
				for line in web._lines.values():
					check(line.patch.visible and line.silk.segment[1].is_equal_approx(line.patch.global_position),"patch endpoint")
			var offset: Vector3 = who.position-roof.body.position
			check(before.distance_to(offset) < roof.REEL_SPEED*dt+.001,"one capped reel for both wrists")
			high = maxf(high,roof.body.position.y-roof.SITE.y)
			side = maxf(side,absf(roof.body.position.x-roof.SITE.x))
		check(web.connected and web._lines.is_empty(),mode+" natural release")
		if mode == "swing": check(high > .5 and side > .5,"swing moves around and above")
		check((who.position == initial) == (mode != "pull"),mode+" pulls only light")
		check((roof.body.position == roof.SITE) == (mode in ["pull","shot"]),mode+" hero motion")
		if mode != "shot": check(absf(roof.body.position.distance_to(who.position)-ReviewWeb.REACH)<.01,mode+" arrival spacing")
		web.clear()
		check(not web.connected,"clear resets attachment")
		for silk in roof.auto_strands:
			check(silk.segment.is_empty() and not silk.get_node("ReviewPatch").visible,"clear hides visuals")
	roof.free()

func _breaks(hz: int) -> void:
	var roof = _moving_roof()
	var who: Partner = roof.targets[0]
	var web := ReviewWeb.new()
	var dt := 1./hz
	var start: Vector3 = roof.SITE
	var goal := start+Vector3.BACK*5.
	who.position = goal
	var cues: Array = Home.DATA.H20.web
	var attach: float = cues[0][1]
	check(cues[0][0] < cues[1][0] and cues[1][1] == attach,"twin zip casts in sequence and pulls together")
	check(web.begin(roof,who,cues) and web.step(roof,attach-dt,dt),"twin zip in flight")
	web.draw()
	check(web._lines.size() == 2 and not web.connected and roof.body.position == start,"both wrists visible before reel")
	check(web.step(roof,attach,dt) and web.connected,"both twin zip casts connect")
	web.draw()
	for line in web._lines.values(): check(line.patch.visible,"twin zip both attached")
	check(web.step(roof,attach+dt,dt) and roof.body.position.z > start.z,"twin zip reels after attachment")
	web.clear()
	roof.body.position = start
	roof.web = roof.Web.LINE
	roof.cast_left = true
	check(not web.begin(roof,who,cues) and roof.web == roof.Web.LINE,"manual T owns its wrist")
	roof.web = roof.Web.NONE
	who.state = "lie"
	check(not web.begin(roof,who,cues),"no standing zip to a downed target")
	who.state = "guard"
	check(web.begin(roof,who,cues) and web.step(roof,.05,dt),"shot leaves wrist")
	who.position.x += 2.
	check(not web.step(roof,attach+dt,dt) and not web.connected,"sidestep misses")
	who.position = goal
	check(web.begin(roof,who,cues) and web.step(roof,attach,dt),"zip attaches")
	web.draw()
	who.heavy = true
	check(not web.step(roof,attach+dt,dt) and not web.connected,"mass change interrupts the reel")
	who.heavy = false
	check(web.begin(roof,who,cues) and web.step(roof,attach,dt),"zip reattaches")
	web.draw()
	var wall := _box(start+Vector3(0.,1.,2.5),Vector3(3.,3.,.15))
	await physics_frame
	check(not web.step(roof,attach+dt,dt) and not web.connected,"wall severs line")
	check(not web.begin(roof,who,cues),"wall blocks start")
	wall.free()
	var ledge := _box(start+Vector3(0.,.18,2.5),Vector3(3.,.36,.15))
	await physics_frame
	check(web.begin(roof,who,cues),"low ledge leaves wrist visible")
	var broken := false
	for i in ceili(.6*hz):
		if not web.step(roof,float(i)/hz,dt):
			broken = true
			break
	check(broken and not web.connected and roof.body.position.z < start.z+2.5,"capsule stops at ledge")
	ledge.free()
	roof.body.position = start
	_add_partner(roof,start+Vector3.BACK*2.5)
	var guard: Partner = roof.targets.back()
	guard.position += roof.body.hero.wrist_position(false).lerp(who.chest(),.5)-guard.chest()
	check(web.begin(roof,who,cues) and not web.step(roof,attach,dt),"intervening guard blocks the cast")
	roof.targets.pop_back().free()
	check(web.begin(roof,who,cues) and web.step(roof,attach,dt),"recast")
	web.draw()
	var patch: Vector3 = web._lines[false].silk.segment[1]
	who.position += Vector3.RIGHT*.5
	web.draw()
	check(web._lines[false].silk.segment[1].distance_to(patch+Vector3.RIGHT*.5)<.001,"moving attachment")
	var held: Vector3 = roof.body.position
	check(web.step(roof,attach,dt) and roof.body.position == held,"no movement on paused source clock")
	who.bound = .3
	web.draw()
	who.bound = 0.
	check(not web.step(roof,attach+dt,dt) and not web.connected,"render cannot swallow interruption")
	who.position = goal
	check(web.begin(roof,who,cues) and web.step(roof,attach,dt),"cancel live cast")
	web.draw()
	web.clear()
	var cancelled: Vector3 = roof.body.position
	web.step(roof,.4,dt)
	check(roof.body.position == cancelled and not web.connected and web._lines.is_empty(),"interrupt stops all motion")
	var near_edge := Deck.CORNER+Deck.U*.38+Deck.V*12.
	roof.body.position = Vector3(near_edge.x,start.y,near_edge.y)
	who.position = roof.body.position-Vector3(Deck.U.x,0.,Deck.U.y)*4.
	check(web.begin(roof,who,cues),"clear line beyond deck")
	broken = false
	for i in ceili(.6*hz):
		if not web.step(roof,float(i)/hz,dt):
			broken = true
			break
	check(broken and Deck.over_deck(roof.body.position),"zip cannot exit deck")
	roof.free()
