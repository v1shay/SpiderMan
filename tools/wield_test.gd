extends "res://../tools/combat_test.gd"
## godot --headless --path game --script "$PWD/tools/wield_test.gd"
const Wield = preload("res://combat/wield.gd")

func run() -> void:
	var base := ProjectSettings.globalize_path("res://").path_join("../tools")
	var striker := Striker.new(load(base.path_join("fixtures/striker.scn")))
	root.add_child(striker)
	striker.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_bank(base)
	_suit(striker)
	striker.free()
	# The standalone game/ tree only contains scripts. A combined resource
	# root also lets this suite check the shipped hero and its suit library.
	if ResourceLoader.exists("res://characters/peter.glb"):
		var peter = load("res://hero_pose.gd").new()
		root.add_child(peter)
		peter.choose(1)
		_suit(peter)
		peter.free()
	print("Wield: %d variants, %d failures" % [Wield.count(), failures])
	quit(1 if failures else 0)

func _bank(base: String) -> void:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("combat/wield.json")))
	check(Wield.count() == 12, "six one-handed throws, both sides")
	check(ResourceLoader.get_dependencies("res://combat/wield.res").is_empty(), "self-contained Wield bank")
	check(not Wield.BANK.has_animation("N6170"), "retired both WieldThrow grips")
	check(Wield.BANK.get_animation_list().size() == rows.size(), "every source listed")
	var seen := {}
	for row in rows:
		var clip := Wield.BANK.get_animation(row.id)
		check(row.take in ["WieldSwing", "WieldSwing2", "WieldStomp", "WieldFlySwing"], "Wield only")
		check(row.rig == "venom_moves" and row.sha256.length() == 64, row.id + " verified neutral rig")
		check(not seen.has(row.family) and not seen.has(row.sha256), row.id + " distinct source")
		seen[row.family] = true
		seen[row.sha256] = true
		for key in row:
			check(clip.get_meta(key) == row[key], row.id + " provenance " + key)
		check(absf(row.seconds - clip.length) < .00001, row.id + " full source duration")

func _suit(hero) -> void:
	var signatures := {}
	for hz in [60, 120]:
		Engine.physics_ticks_per_second = hz
		for i in Wield.count():
			var row := Wield.play(hero, i, Vector3.BACK)
			var zip := i >= Wield.ZIP
			var clip := Wield.source_for(i)
			var length := clip.length - (Wield.ZIP_START if zip else 0.)
			check(row.left == Wield.is_left(i) and row.left == (i % 2 == 1), row.name + " selection hand")
			check(hero.training_heading == Vector3.BACK and hero.current == row.name and hero.current_venom == "", row.name + " hero state")
			check(hero.player.current_animation == "motion/" + row.name, row.name + " installed")
			check(0. < row.catch and row.catch < row.release and row.release <= .45 and row.release < row.end, row.name + " event order")
			check(is_equal_approx(row.end * hero.player.speed_scale, length), row.name + " complete tail")
			var fitted: Animation = hero.prepared.get_animation(row.name)
			check(fitted.loop_mode == Animation.LOOP_NONE and is_equal_approx(fitted.length, length), row.name + " full span")
			_advance(hero, row, hz)
			if hz == 60:
				var signature := []
				for k in range(1, 10):
					signature.append(Moves.tip(hero, fitted, "RightHand", fitted.length * k / 10.).snapped(Vector3.ONE * .01))
				check(not signatures.has(signature), row.name + " distinct hand path")
				signatures[signature] = true
			var replay := Wield.play(hero, i, Vector3.BACK)
			check(replay == row and hero.prepared.get_animation(row.name) == fitted, row.name + " cached")
			check(is_zero_approx(hero.player.current_animation_position), row.name + " restarts")

func _advance(hero, row: Dictionary, hz: int) -> void:
	var dt := 1. / hz
	var caught := Vector3.ZERO
	var released := Vector3.ZERO
	var previous: Vector3 = hero.wrist_position(row.left)
	var forward := 0.
	var peak := 0.
	var tail := 0.
	var travel := 0.
	for tick in range(1, ceili(row.end * hz) + 1):
		hero.player.advance(dt)
		hero.rig.force_update_all_bone_transforms()
		var wrist: Vector3 = hero.wrist_position(row.left)
		if tick <= ceili(row.release * hz): peak = maxf(peak,wrist.y)
		check(wrist.is_finite(), row.name + " valid wrist")
		if tick * dt > .045:
			for label in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
				check(_joint(hero, label).y >= 0., row.name + " floor clearance after entry blend")
		if tick <= ceili(row.release * hz):
			check(wrist.y > .32, row.name + " usable web hand")
			if tick >= ceili(row.catch * hz):
				for label in ["Head", "Spine2", "Spine", "Hips"]:
					check(wrist.distance_to(_joint(hero, label)) > .35, row.name + " clear grip")
		if tick == ceili(row.catch * hz):
			caught = wrist
		if tick == ceili(row.release * hz):
			released = wrist
			forward = (wrist.z - previous.z) * hz
		if tick > ceili(row.release * hz):
			tail = maxf(tail, released.distance_to(wrist))
			travel += previous.distance_to(wrist)
		previous = wrist
	check(released.z > .30 and forward > 1., row.name + " outward release at %d Hz" % hz)
	var windup := released.z - caught.z > .35
	if "P20_throw" in row.name: windup = peak > caught.y+.25 and peak > released.y+.2
	# GS01 returns via a shallow curve with the hand still extended.
	var recovery := travel > .55 and tail > .2 if "GS01_throw" in row.name else tail > .35
	check(windup and recovery, row.name + " windup and follow-through")
	check(not hero.player.is_playing(), row.name + " finished")
	print("%s %d Hz %s catch %.3f release %.3f %s %.2f m/s end %.3f" % [hero.model.name, hz, row.name, row.catch, row.release, released.snapped(Vector3.ONE * .001), forward, row.end])

func _joint(hero, label: String) -> Vector3:
	return hero.rig.to_global(hero.rig.get_bone_global_pose(hero.bone(label)).origin)
