extends "res://../tools/arm_strike_test.gd"
## Exercise the real body clips, equipped skeletons and Henry's capsules.
## Isolate the tip budget from attacks that can also connect with a fist.
const Iron = preload("res://combat/iron_arms.gd")
const BodyBank = preload("res://combat/reviewed.res")
const Review = preload("res://combat/review_i.gd")
const GAPS := {
	"I02":1.45, "I11":.85, "I12":1., "I13":1., "I14":.85,
	"I16":1.30, "I17":1.15, "I18":1.15, "I21":1.15, "I22":1.,
	"I24":1., "I26":1.15, "I28":1.,
}

class Probe extends Node:
	var body
	var targets: Array
	var victim
	var contact := false
	var hits := []
	func _ray(a: Vector3, b: Vector3) -> Dictionary:
		return get_parent()._ray(a,b)
	func _land(dummy, part: int, point: Vector3) -> void:
		contact = true
		hits.append([dummy,part,point])

var times := {}

func run() -> void:
	var original := Engine.physics_ticks_per_second
	for style in Harness.STYLES.size():
		var scene := _scene(Harness.STYLES[style])
		var roof = _equipped(scene,style)
		_add_partner(roof,roof.body.position+Vector3.BACK*1.45)
		var probe := Probe.new()
		roof.add_child(probe)
		probe.body = roof.body
		probe.targets = [roof.targets[1],roof.targets[0]]
		probe.victim = roof.targets[0]
		var hero: Striker = roof.body.hero
		hero.training_heading = Vector3.BACK
		var ids := Review.DATA.keys()
		ids.append("I31")
		for id in ids:
			var original_clip := BodyBank.get_animation(id)
			var span := Vector3(0.,original_clip.length,original_clip.length)
			var clip := Moves.Motion.retarget_span(hero,original_clip,span,false)
			hero.prepared.add_animation(id,clip)
		for hz in [60,120]:
			Engine.physics_ticks_per_second = hz
			for id in ids: _clip(probe,id,hz)
			await _interruptions(probe,hz)
			_real_strike(scene,style,hz)
		roof.free()
	Engine.physics_ticks_per_second = original
	print("Iron tip contacts in source seconds ",times)
	print("Iron arm checks ",samples," visible tips, ",failures," failures")
	quit(1 if failures else 0)

func _start(probe: Probe, id: String, gap: float) -> Iron:
	var hero: Striker = probe.body.hero
	hero.player.play("motion/"+id,0.)
	hero.player.seek(0.,true)
	probe.victim.position = probe.body.position+Vector3.BACK*gap
	probe.victim.previous = probe.victim.position
	probe.contact = false
	probe.hits.clear()
	var iron := Iron.new()
	check(iron.begin(probe,id) and iron.valid(probe),"mounted "+id)
	return iron

func _clip(probe: Probe, id: String, hz: int) -> void:
	var iron := _start(probe,id,GAPS.get(id,1.45))
	var kit: Harness = probe.body.harness
	var label := "%s %s %d" % [Harness.STYLES[kit.selected],id,hz]
	var data: Dictionary = Review.DATA.get(id,{})
	var beats: Array = data.get("tips",[])
	var step := 1./hz
	var duration := BodyBank.get_animation(id).length
	var hit_times := []
	var beat := -1
	for tick in range(1,roundi(duration*hz)+1):
		var age := minf(tick*step,duration)
		probe.body.hero.player.seek(age,true)
		var active := id == "I31"
		for index in beats:
			if absf(age-data.beats[index][0]) <= .025:
				active = true
				beat = index
		# Reopen the arena budget every tick. Four independent tips
		# must still land at most once for each authored beat.
		probe.contact = false
		iron.step(probe,age,step,beat,active)
		if probe.contact: hit_times.append(snappedf(age,.001))
		for i in 4:
			var point := kit.joints.to_global(kit.joints.get_bone_global_pose(kit.tips[i]).origin)
			check(point.is_finite() and point.distance_to(iron.tips[i]) < .001,label+" tip follows mesh")
			samples += 1
		if id == "I02" and tick == hz/2:
			var first: Vector3 = iron.tips[0]-probe.body.position
			var other: Vector3 = iron.tips[1]-probe.body.position
			check(first.z > 1.55 and other.z < .95 and first.y < other.y,label+" diagonal thrust")
	check(hit_times.size() == beats.size(),label+" expected "+str(beats)+" got "+str(hit_times))
	for hit in probe.hits: check(hit[0] == probe.victim,label+" ignores closer bystander")
	if not times.has(hz): times[hz] = {}
	if not hit_times.is_empty() and not times[hz].has(id): times[hz][id] = hit_times
	iron.clear()
	check(kit.strike_points.is_empty() and not kit.arms.visible,label+" release")
	for joint in kit.roots:
		check(kit.joints.get_bone_pose_scale(joint).is_equal_approx(Vector3.ONE),label+" restored scale")

func _interruptions(probe: Probe, hz: int) -> void:
	var kit: Harness = probe.body.harness
	var hero: Striker = probe.body.hero
	var step := 1./hz
	var scene := _scene(Harness.STYLES[kit.selected])
	var label := "%s %d " % [Harness.STYLES[kit.selected],hz]
	for mode in ["miss","blocked","freeze","swap","suit","generation","contact","cancel","hidden","dash"]:
		var iron := _start(probe,"I02",1.45)
		var wall: StaticBody3D
		var index := hero.index
		if mode == "miss":
			probe.victim.position.x += 3.
			probe.victim.previous = probe.victim.position
		if mode == "blocked":
			wall = _box(probe.body.position+Vector3(0,1.,.6),Vector3(4.,3.,.1))
			await physics_frame
		for tick in range(1,roundi(.7*hz)):
			var age := tick*step
			hero.player.seek(age,true)
			if tick == roundi(.4*hz):
				match mode:
					"swap":
						var selected := kit.selected
						kit.select_style(-1)
						kit.selected = selected
						kit._equip(scene.instantiate(),selected)
						kit.set_process(false)
					"suit": hero.index += 1
					"generation": kit.generation += 1
					"contact": probe.contact = true
					"cancel": iron.clear()
					"hidden": kit.hide()
					"dash":
						probe.body.grounded = false
						probe.body.dash_age = .2
						kit._process(step)
			iron.step(probe,age,step,0,mode != "freeze" and absf(age-.5) <= .035)
			if mode == "freeze" and tick == hz/2:
				var before := iron.tips
				probe.body.position.y += .2
				iron.step(probe,age,0.,0,true)
				check(absf(iron.tips[0].y-before[0].y-.2) < .001,label+"frozen mount follows body")
				probe.body.position.y -= .2
				iron.step(probe,age,step,0,true)
		check(probe.hits.is_empty(),label+"no stale damage "+mode)
		iron.clear()
		if mode == "dash":
			check(kit.active and kit.arms.visible,label+"dash keeps ownership")
			probe.body.grounded = true
			kit._process(step)
		if wall:
			wall.free()
			await physics_frame
		hero.index = index
		kit.show()
		check(not kit.striking and not kit.arms.visible,label+"clean "+mode)
	kit.request = HTTPRequest.new()
	check(not Iron.new().begin(probe,"I02"),label+"loading fallback")
	kit.request.free()
	kit.request = null
	check(not Iron.new().begin(probe,"I29"),label+"cut excluded")

# Reproduce a Heavy R through the request, damage and reaction path.
func _real_strike(scene: PackedScene, style: int, hz: int) -> void:
	var arena = _equipped(scene,style)
	arena.review_trial = preload("res://combat/review_trial.gd").new("iron")
	var victim: Partner = arena.targets[0]
	victim.position = arena.body.position + Vector3.BACK*1.45
	var label := "Heavy I02 %s %d" % [Harness.STYLES[style],hz]
	_press_r(arena,395)
	var impacts := []
	for tick in 2*hz:
		arena._physics_process(1./hz)
		if tick == 0: check(arena.move == "I02" and arena.review.arms.valid(arena),label+" selected")
		if victim.hits > impacts.size(): impacts.append(arena.age*arena.rate)
		if not arena.move: break
	check(victim.hits == 2 and arena.total > 0,label+" two impacts")
	for i in impacts.size():
		check(absf(impacts[i]-Moves.impact_time("I02",i)) < .04,label+" timing")
	check(not arena.review.arms.kit and not arena.body.harness.arms.visible,label+" clean recovery")
	arena.free()
