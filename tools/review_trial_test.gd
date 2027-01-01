extends "res://../tools/arm_strike_test.gd"
## Drive the same checklist, selection and live contact code as the web game.
const Trial = preload("res://combat/review_trial.gd")
var style_scene: PackedScene

func key(a, code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.pressed = down
	event.keycode = code
	a.handle(event)

func tap(a, code: int) -> void:
	key(a,code,true)
	key(a,code,false)

func run() -> void:
	var floor_body := _box(Vector3(-3174.,56.30,-3344.),Vector3(40.,1.,40.))
	await physics_frame
	style_scene = _scene("alabaster")
	var hz := roundi(1./root.get_process_delta_time()) if root.get_process_delta_time() > 0. else 60
	Engine.physics_ticks_per_second = hz
	var dt := 1./hz
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../tasks/animation-handoff.json"))
	var previewed := {}
	for code in Trial.SOURCES:
		var a = fixture(code)
		var trial: Trial = a.review_trial
		tap(a,KEY_6)
		check(not trial.expanded,"hide "+code)
		tap(a,KEY_8)
		check(trial.expanded and trial.index == trial.ids.size()-1,"wrap "+code)
		tap(a,KEY_9)
		for id in trial.ids:
			check(id == trial.selected(),"select "+id)
			tap(a,KEY_7)
			check(a.move == "Review","preview "+id)
			for tick in hz*8:
				a._physics_process(dt)
				if not a.move: break
			check(trial.latest == id and not a.move,"release "+id)
			check(not a.review.arms.kit and not a.targets[0].hits and not trial.hits,"safe "+id)
			previewed[id] = true
			tap(a,KEY_9)
		check(trial.seen.size() == trial.ids.size(),"complete "+code)
		a.free()
	for row in manifest.takes:
		check((row.status == "Use") == previewed.has(row.id),"whitelist "+row.id)
		check((row.status == "Use") == Trial.ROUTES.has(row.id),"role "+row.id)
	for code in Trial.SOURCES:
		for id in Trial.new(code).ids:
			if id not in Trial.ROUTES or id in ["I19","I23","I26","B13","H23","H26","H27","I31","H04","B20","H38","P02","P03","P04"]: continue
			var a = fixture(code)
			var who = a.targets[0]
			var trial: Trial = a.review_trial
			trial.index = trial.ids.find(id)
			trial.focused = true
			var route: String = Trial.ROUTES[id].to_lower()
			var ms := 500 if "full" in route else (340 if "heavy" in route else (180 if "medium" in route else 70))
			if id in Moves.AIR_REVIEW:
				a.body.grounded = false
				a.body.position.y += 1.2 if id in ["P20","H20","H24"] else .35
				a.body.velocity.y = -1. if id in ["P20","H20","H24","B18"] else 2.
			if id == "B10": who.position.y += .4
			if id == "I15":
				a.link_target = who
				a.combo_left = .7
			if id in ["GS01","P19","P12","B18"]:
				a.focus = who
				key(a,KEY_T,true)
				a.web_pressed_at -= 220 if id == "P12" else 80
				key(a,KEY_T,false)
				if id in ["P19","P12"]: tap(a,KEY_T)
				if id == "B18": _press_r(a,500)
			elif id in ["GS02","H33"]:
				tap(a,KEY_S)
				tap(a,KEY_S)
			elif id in ["B07","B08"]:
				a.health.hurt("light",120 if id == "B07" else 10,-a.body.facing)
			else: _press_r(a,ms)
			var stamps := []
			var side := Vector3.ZERO
			for tick in hz*11:
				a._physics_process(dt)
				a.body.hero.rotation.y = atan2(a.forward.x,a.forward.z)
				a.review.draw()
				if id == "H18" and who.hits > stamps.size(): side = (who.position-a.body.position).slide(Vector3.UP)
				if who.hits > stamps.size(): stamps.append([who.last_contact.get("move",a.move),snappedf(a.age,.001)])
				if not a.move and not a.pending and not a.review.follow and not a.health.busy() and a.web == a.Web.NONE: break
				if id == "B07" and trial.seen.has(id): break
			print(id," played ",trial.seen.keys()," hits ",stamps)
			check(trial.seen.has(id),"route "+id)
			if id in Moves.TAKES or id == "GS01": check(trial.hits.has(id),"live hit "+id)
			if id in Moves.TAKES:
				var count := stamps.filter(func(hit): return hit[0] == id).size()
				check(count == Moves.hit_count(id),id+" every authored contact against stationary guard")
			if id == "H18": check(side.dot(who.position-a.body.position) < 0.,"H18 trades places")
			if id == "H24": check(trial.seen.has("H23"),"cast bridge")
			if id == "H25": check(trial.seen.has("H26") and trial.hits.has("H27"),"swing bridge")
			a.cancel()
			check(not a.review.arms.kit and not a.review.bridge and not a.review.lines.connected and not a.tether,"cleanup "+id)
			a.free()
	_post_combo(dt)
	_web_edges(dt)
	floor_body.free()
	print("Review ",hz," Hz ",previewed.size()," checklist entries, ",failures," failures")
	quit(1 if failures else 0)

func fixture(code: String):
	var a = _equipped(style_scene,0) if code == "iron" else _link_roof()
	a.review_trial = Trial.new(code)
	a.body.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	a.body.add_capsule()
	return a

func _web_edges(dt: float) -> void:
	for stage in ["queued","flight","attached","pulling","manual","break"]:
		for ms in [219,220]:
			if ms == 219 and stage in ["pulling","break"]: continue
			var a = fixture("pavitr")
			var who = a.targets[0]
			who.position.z += 3.
			who.previous = who.position
			a.focus = who
			key(a,KEY_T,true)
			if stage != "queued":
				a._request()
				for tick in ceili(1./dt):
					a._advance(dt)
					a._step_web(dt)
					if a.web == (a.Web.FLYING if stage == "flight" else a.Web.LINE): break
			a.web_pressed_at -= ms
			key(a,KEY_T,false)
			if stage == "pulling": a._step_web(dt)
			if stage == "manual": _press_r(a,180)
			else: tap(a,KEY_T)
			if stage == "break": a._break_line()
			for tick in ceili(1.8/dt):
				a._physics_process(dt)
				if a.move in ["P12","P19"]: break
			var label: String = stage+" "+str(ms)
			if stage in ["break","manual"]:
				check(a.move not in ["P12","P19"] and not a.review.follow,label+" no stolen action")
			else:
				check(a.move == ("P12" if ms >= 220 else "P19"),label+" follow "+a.move)
				check(who.hits == 1 and not a.tether and not a.pending and not a.auto_reel_pending,label+" one projectile")
			a.cancel()
			a.free()

func _post_combo(dt: float) -> void:
	var a = fixture("iron")
	a.review_trial.index = a.review_trial.ids.find("I22")
	a.review_trial.focused = true
	_press_r(a,340)
	for tick in ceili(4./dt):
		a._physics_process(dt)
		if "I31" in a.review_trial.seen: break
	check("I31" in a.review_trial.seen and a.review.arms.take == "I31","I31 on confirmed knockdown")
	_press_r(a,60)
	a._physics_process(dt)
	check(a.review.arms.take != "I31","I31 yields to attack")
	a.free()
