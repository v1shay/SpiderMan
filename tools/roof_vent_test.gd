extends SceneTree
## Exercise the production vent solvers without loading the exported city materials.
const TOP := Vector3(-3176.55444,63.46939,-3333.28394)
const CONTROL := Vector3(-3098.81958,23.90777,-3300.98364)
const NEIGHBOR := Vector3(-3152.02881,48.56388,-3330.21289)
const DT := 1./60.
var failures := 0

class Player extends CharacterBody3D:
	signal cue(kind: String, strength: float)
	const G := 20.8
	var street := self
	var thread_gap
	var grind := {"active":false}
	var anchor := {}
	var grounded := true
	var look := Vector3.FORWARD
	var _air_from_swing := false
	var _airtime := 0.
	var _air_jump_available := false
	var _takeoff_time := 0.
	var _takeoff_clip := ""
	var _rise_clip := ""
	var burst := 0.
	var dash_age := 2.
	var pitch := .45
	var _manual_descent := false
	func _rail_depart(): pass
	func _free_airborne(): return not grounded
	func _release_combo_active(): return false
	func hit(_a,_b): return {}

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var zip := GDScript.new()
	zip.source_code = FileAccess.get_file_as_string("res://thread_zip.gd").replace("WebRig3D","Node3D")
	check(zip.reload() == OK, "ground solver loads")
	var p := Player.new()
	root.add_child(p)
	p.thread_gap = zip.new()
	p.add_child(p.thread_gap)
	p.thread_gap.actor = p
	p.thread_gap.skyline = true
	var flow := GDScript.new()
	flow.source_code = FileAccess.get_file_as_string("res://air_flow.gd").replace(
		'const Hang = preload("res://hang_dismount.gd")', """class Hang:
	const RELEASE = 0.
	const TOUCHDOWN = 0.
""")
	check(flow.reload() == OK, "air solver loads")
	var air = flow.new()
	p.add_child(air)
	air.add_child(air.wings)
	air.add_child(air.fx)
	air.player = p
	var vents: Dictionary = p.thread_gap.vents
	for top in [TOP, CONTROL, NEIGHBOR,Vector3(-3165.92181,56.81733,-3350.26397)]:
		vents.get_or_add(Vector2i(floori(top.x/12.),floori(top.z/12.)),[]).append(top)
	var cues := []
	p.cue.connect(func(kind,_strength): cues.append(kind))
	for feet in [TOP,Vector3(-3166.28409,56.81733,-3349.60727)]:
		p.position = feet
		p.thread_gap.updraft(DT)
		check(p.grounded and p.velocity == Vector3.ZERO and cues.is_empty(),"no grounded launch at %s" % feet)
	p.position = CONTROL
	p.thread_gap.updraft(DT)
	check(not p.grounded and p.velocity.y > 0. and cues == ["boost"],"ground control launches")
	p.position = CONTROL + Vector3.UP*3.
	air.wings.active = true
	air.air_step(DT)
	check(air.draft_time > 0. and p.velocity.y >= 36., "air control launches")
	for point in [TOP+Vector3.UP*3., TOP+Vector3.UP*34., Vector3(-3152.98343,64,-3330.73953)]:
		if point.z > -3331.:
			p.position = Vector3(-3152.67697,64,-3330.57046)
			air.air_step(DT)
			check(air.draft_time > 0., "neighbor works outside the lip")
		p.position = point
		var incoming := Vector3(8,7,-5)
		p.velocity = incoming
		air.air_step(DT)
		air.apply_draft()
		check(air.draft_time == 0. and air.lift == 0. and p.velocity == incoming, "no continuing lift at %s" % point)
		check(TOP not in air.nearby and air.wings.thermal_age >= 2. and air.wings.draft_pitch == 0., "no column, pitch or thermal")
	p.free()
	print("Vent checks completed with %d failures" % failures)
	quit(1 if failures else 0)
