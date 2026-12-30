extends "res://../tools/rooftop_test.gd"
const Spacing = preload("res://combat/body_spacing.gd")

func run() -> void:
	var roof = _link_roof()
	var body: CharacterBody3D = roof.body
	body.add_capsule()
	var who: Partner = roof.targets[0]
	var origin: Vector3 = body.position
	await physics_frame
	roof._carry(Vector3.BACK*4.)
	check(who.position.z-body.position.z >= .624,"a lunging fighter cannot pass through a standing opponent")
	var before := body.position
	roof._carry(Vector3.RIGHT*.75)
	check(body.position.distance_to(before) > .74,"tangential movement stays free")
	body.position = origin+Vector3.BACK*2.
	body.velocity = Vector3(3.,1.,50.)
	who.previous = who.position+Vector3.BACK*.5
	Spacing.separate(roof,origin)
	check(who.position.z-body.position.z >= .624 and body.velocity.is_equal_approx(Vector3(3.,1.,0.)), "relative traversal sweep stops only closing speed")
	who.dead = true
	check(Spacing.travel(roof,origin,Vector3.BACK*3.) == Vector3.BACK*3.,"defeated opponents do not block")
	who.dead = false
	check(Spacing.travel(roof,origin+Vector3.UP*2.,Vector3.BACK*3.) == Vector3.BACK*3.,"clear overhead passage")
	roof.air.grip = who
	_add_partner(roof,origin+Vector3.BACK*2.5)
	var travel := Spacing.travel(roof,origin,Vector3.BACK*4.)
	check(travel.z > 1.8 and travel.z < 1.9,"a synchronized partner is exempt but a bystander blocks")
	roof.air.grip = null
	# Offset the fitted skeleton while keeping the roots well apart, as on
	# a committed lean. The live torso must also clear the other body.
	body.position = origin
	var chest: Vector3 = roof._joint("Spine2")
	body.hero.model.global_position += who.core()-chest-Vector3.BACK*.12
	Spacing.pose(roof)
	check(body.position.z < origin.z-.1,"animated torso overlap pushes the player back")
	roof.free()
	var fighter = _link_roof()
	fighter.body.add_capsule()
	fighter._carry(Vector3.BACK*2.)
	_press_r(fighter)
	for i in 60:
		fighter._physics_process(DT)
		if fighter.targets[0].hits: break
	check(fighter.targets[0].hits == 1,"the striking limb still lands at close range")
	fighter.free()
	print("Body spacing checks completed with %d failures"%failures)
	quit(1 if failures else 0)
