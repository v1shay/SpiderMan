extends "res://../tools/combat_test.gd"
## godot --headless --path game --script "$PWD/tools/review_gs_test.gd"
const Review = preload("res://combat/review_gs.gd")

func run() -> void:
	var hero := Striker.new(load(ProjectSettings.globalize_path("res://").path_join("../tools/fixtures/striker.scn")))
	root.add_child(hero)
	hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_previews(hero)
	check(Review.DODGE_KEY == KEY_S, "handspring retreats")
	for hz in [60, 120]:
		_shot(hero, false, hz)
		_shot(hero, true, hz)
		_landing(hero, "GS02", Review.GS_EXIT, hz)
		_landing(hero, "H33", Review.H_EXIT, hz)
	hero.free()
	print("Reviewed playback checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _previews(hero: Striker) -> void:
	for required in ["B01", "H26", "H33", "GS01", "GS02", "I31", "P02"]:
		check(Review.BANK.has_animation(required), required + " in reviewed bank")
	for id: String in Review.BANK.get_animation_list():
		hero.current_venom = "prior"
		Review.play(hero, id, Vector3.LEFT)
		var key: String = "training_" + id
		check(hero.current == key and hero.player.current_animation == "motion/" + key, id + " playback")
		check(hero.training_heading == Vector3.LEFT and not hero.current_venom, id + " owns the pose")
		var clip := hero.prepared.get_animation(key)
		var source := Review.BANK.get_animation(id)
		check(clip.loop_mode == Animation.LOOP_NONE and clip.get_track_count() == source.get_track_count(),
			id + " all tracks fitted for one pass")
		if id == "P12":
			check(is_equal_approx(source.length, 118./30.), "P12 source remains intact")
			check(is_equal_approx(clip.length, 94./30.), "P12 exits two frames after the last heel")
		else:
			check(is_equal_approx(clip.length, source.length), id + " keeps full length")
		if id == "H26":
			check(is_equal_approx(clip.length, .08), "H26 retains all 80 ms")
			var end := Review.Motion.retarget_span(hero, source, Vector3(.08, .08, .08), false)
			for t in clip.get_track_count():
				var k := clip.track_get_key_count(t) - 1
				check(is_equal_approx(clip.track_get_key_time(t, k), .08), "H26 exact final key")
				check(clip.track_get_key_value(t, k).is_equal_approx(end.track_get_key_value(t, 0)), "H26 final pose")
		hero.player.advance(.05)
		Review.play(hero, id, Vector3.RIGHT, false, 1.5)
		check(hero.prepared.get_animation(key) == clip and hero.player.current_animation_position == 0., id + " cached restart")
		check(hero.training_heading == Vector3.RIGHT and hero.player.speed_scale == 1.5, id + " new heading and rate")

func _shot(hero: Striker, mirror: bool, hz: int) -> void:
	var left := Review.SHOT_LEFT != mirror
	var side := "Left" if left else "Right"
	Review.play(hero, "GS01", Vector3.BACK, mirror, 2.4)
	check(hero.current == ("training_GS01_left" if mirror else "training_GS01"), "independent mirror cache")
	for tick in ceili(Review.SHOT_TIME * hz / 2.4):
		hero.player.advance(1. / hz)
	var wrist := hero.wrist_position(left)
	var aim := (wrist - hero.joint(side + "ForeArm")).normalized()
	print("GS01 ", hz, " Hz ", side, " wrist ", wrist, " direction ", aim)
	check(wrist.y > .9 and wrist.y < 1.6 and wrist.z > .38, "shot reaches forward at chest height")
	check(aim.z > .9 and absf(aim.y) < .3, "shot points downrange")
	check(wrist.z > hero.wrist_position(not left).z, "release from leading wrist")
	var target := Target.new()
	root.add_child(target)
	target.setup(Vector3.BACK * 3., false)
	target.actor.advance(0.)
	for heavy in [false, true]:
		target.set_heavy(heavy)
		var point := target.web_point()
		var shot := wrist.direction_to(point)
		print("GS01 heavy=", heavy, " chest ", point, " aim error ", rad_to_deg(aim.angle_to(shot)))
		check(aim.dot(shot) > .95, "forearm aligned with the line to a guard at 3 m")
		check(Hitbox.sweep(target.rig, wrist, point + shot * .18, .06) >= 0, "clear shot reaches guard")
	target.free()

func _landing(hero: Striker, id: String, at: float, hz: int) -> void:
	Review.play(hero, id, Vector3.BACK)
	var inverted := false
	for tick in ceili(at * hz):
		hero.player.advance(1. / hz)
		if hero.joint("Head").y < hero.joint("Hips").y: inverted = true
	var toes := Vector2(hero.joint("LeftToeBase").y, hero.joint("RightToeBase").y)
	print(id, " ", hz, " Hz counter at ", hero.player.current_animation_position, " toes ", toes)
	check(inverted and hero.joint("Head").y > hero.joint("Hips").y, id + " counter after inversion")
	check(minf(toes.x, toes.y) > -.04 and minf(toes.x, toes.y) < .055 and maxf(toes.x, toes.y) < .17,
		id + " planted counter")
