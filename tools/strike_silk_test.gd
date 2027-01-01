extends "res://../tools/rooftop_test.gd"
## Fitted wrist positions and rendered endpoints, including bridge frames.
const Trial = preload("res://combat/review_trial.gd")
const Clip = preload("res://combat/review_gs.gd")

func run() -> void:
	var deck := _box(Vector3(-3174.,56.30,-3344.),Vector3(40.,1.,40.))
	var ceiling := _box(Vector3(-3174.,64.,-3344.),Vector3(40.,1.,40.))
	await physics_frame
	var original := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		_visibility(hz)
		for id in ["Web descent","Silk spiral"]: _dive(id,hz)
		for id in ["H24","H25","H20","H17"]: _live(id,hz)
	Engine.physics_ticks_per_second = original
	deck.free()
	ceiling.free()
	print("Strike silk checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _hands(a, hands: Array, label: String) -> void:
	var seen := []
	for silk in a.auto_strands:
		if silk.segment.is_empty(): continue
		var left: bool = silk.segment[0].is_equal_approx(a.body.hero.wrist_position(true))
		check(silk.segment[0].is_equal_approx(a.body.hero.wrist_position(left)),label+" moving wrist")
		check(silk.segment[0].distance_to(silk.segment[1]) > .01,label+" visible length")
		check(left in hands and left not in seen,label+" wrong or duplicate wrist")
		seen.append(left)
	check(seen.size() == hands.size(),label+" line count "+str(seen))

func _visibility(hz: int) -> void:
	var a = _moving_roof()
	var hero: Striker = a.body.hero
	var who: Partner = a.targets[0]
	for row in [
		["Swinging fist",.28,[false]],["Swinging fist",.8,[]],
		["Spring kick",.15,[true]],["Web vault",.42,[true]],["Web vault",.7,[]],
		["Web descent",.32,[true]],["Silk spiral",2.72,[]],["Silk spiral",3.,[true,false]],
		["H10",1.2,[false]],["H16",.28,[false]],["H17",.31,[true,false]],
		["H18",.12,[false]],["H18",.60,[]],["H20",.07,[false]],["H20",.25,[true,false]],
		["H24",.09,[false]],["H25",.31,[false]],["H25",1.4,[]],["H25",2.22,[true,false]],
		["H26",.04,[true,false]],["H27",.12,[true,false]],["H27",.31,[]],
		["H21",.21,[]],["H28",.65,[]],["Swing kick",.2,[]]
	]:
		var id: String = row[0]
		if Clip.BANK.has_animation(id):
			a.move = "Review"
			Clip.play(hero,id,Vector3.BACK)
		else:
			a.move = id
			a.victim = who
			Moves.play(hero,id,false,Vector3.BACK)
		hero.player.seek(row[1],true)
		a.strike_silk.draw(a)
		_hands(a,row[2],id)
		a._finish_move()
		_hands(a,[],id+" cleanup")
	check(not who.hits and not who.mark and not a.review.lines.connected,"visuals do not grant attacks")
	a.move = "Web vault"
	a.victim = who
	Moves.play(hero,a.move,false,Vector3.BACK)
	hero.player.seek(.18,true)
	a.strike_silk.draw(a)
	var pin: Vector3 = a.auto_strands[1].segment[1]
	check(absf(pin.y-63.5)<.001,"vault pins the collision surface")
	for i in hz/4:
		hero.player.advance(1./hz)
		a.strike_silk.draw(a)
		_hands(a,[true],"vault")
		check(a.auto_strands[1].segment[1].is_equal_approx(pin),"fixed pin")
	a.body.anchor = {"point":pin}
	a.strike_silk.draw(a)
	_hands(a,[],"traversal priority")
	a.body.anchor.clear()
	a.web = a.Web.LINE
	a.strike_silk.draw(a)
	_hands(a,[],"manual T priority")
	a.web = a.Web.NONE
	a._finish_move()
	a.move = "Swinging fist"
	a.victim = who
	a.limb = "RightHand"
	a.impact = .24
	Moves.play(hero,a.move,false,Vector3.BACK)
	hero.player.seek(.13,true)
	check(a.melee_web.begin(a.MeleeWeb.ZIP,a,who),"existing melee zip")
	a.melee_web.step(.025)
	a.strike_silk.draw(a)
	a.melee_web.draw()
	_hands(a,[false],"single functional right cast")
	check(a.strike_silk._lines.is_empty(),"no supplemental zip")
	a.cancel()
	a.free()

func _live(id: String, hz: int) -> void:
	var a = _moving_roof()
	a.targets[0].mobile = false
	a.review_trial = Trial.new("homemade")
	a.review_trial.focused = true
	a.review_trial.index = a.review_trial.ids.find(id)
	a.body.grounded = false
	a.body.position.y += 1.2 if id in ["H20","H24"] else .35
	a.body.velocity.y = -1. if id in ["H20","H24"] else 2.
	_press_r(a,500 if id == "H25" else (180 if id == "H17" else 70))
	var saved := {}
	var samples := 0
	var dt := 1./hz
	for tick in hz*6:
		a._physics_process(dt)
		a.body.hero.rotation.y = atan2(a.forward.x,a.forward.z)
		a.strike_silk.draw(a)
		a.review.draw()
		if not a.move: break
		var source: String = a.review.bridge if a.review.bridge else a.move
		var lines: Dictionary = a.review.lines._lines
		if (source == "H25" and a.age >= 2.14) or (source == "H23" and a.age >= .17):
			for left in lines: saved[left] = lines[left].pose
		if source == "H26" or (source == "H27" and a.age < .19) or (source == "H24" and a.age < .15):
			_hands(a,[false] if id == "H24" else [false,true],source)
			for left in lines:
				check(lines[left].patch.visible and saved.get(left) == lines[left].pose,source+" keeps original patch")
			samples += 1
		if source in ["H20","H17"] and a.age > .17 and a.age < .48:
			_hands(a,[false,true],source)
			samples += 1
	check(samples >= 5,id+" sustained casts")
	check(a.review_trial.hits.has(id),id+" live contact")
	a.cancel()
	_hands(a,[],id+" cleanup")
	a.free()

func _dive(id: String, hz: int) -> void:
	var a = _moving_roof()
	var who: Partner = a.targets[0]
	who.disarm()
	who.stun(5.)
	who.position.z += 5.
	who.previous = who.position
	a.body.position.y += 1.05
	a.body.grounded = false
	a.gwen_trial = preload("res://combat/gwen_trial.gd").new()
	_press_r(a,60 if id == "Web descent" else 500)
	var samples := 0
	for tick in hz*5:
		_air_tick(a,1./hz)
		a._process(1./hz)
		if not a.move: break
		if id == "Web descent" and a.age > .08 and a.age < .50:
			_hands(a,[true],id)
			samples += 1
		if id == "Silk spiral" and a.age > 2.97 and a.age < 3.16:
			_hands(a,[true,false],id)
			samples += 1
	check(samples >= 8 and who.hits == 4,id+" sustained casts and full contact")
	_hands(a,[],id+" release")
	a.free()
