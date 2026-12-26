extends SceneTree
## From the repository root, with a Godot 4 debug/editor executable:
## godot --headless --path game --script "$PWD/tools/combat_test.gd"
const Moves = preload("res://combat/moves.gd")
const Target = preload("res://combat/target.gd")
const Clips = preload("res://combat/clips.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	Clips.hold(root)
	var chain := ["Jab", "Cross", "Power hook", "Jab"]
	for i in chain.size():
		check(Moves.strike("front", 0, "", i, "") == chain[i], "Neutral chain %d" % i)
	var directions := {KEY_A:"Hook", KEY_D:"Hook", KEY_S:"Push kick", KEY_W:"Uppercut"}
	for key in directions:
		check(Moves.strike("front", key, "legs", 0, "") == directions[key], "Fresh direction %s" % key)
	var zones := {"legs":"Sweep", "chest":"Drive", "chin":"Uppercut"}
	for zone in zones:
		check(Moves.strike("front", 0, zone, 1, "Jab") == zones[zone], zone)
	var entries := {"pull":"Intercept", "side":"Roundhouse", "swing":"Swing kick", "above":"Overhead", "below":"Rising blow"}
	for approach in entries:
		check(Moves.strike(approach, KEY_W, "chest", 1, "Jab") == entries[approach], approach)
	check(Moves.damage(25, -12., false) == 25, "Retreat has no bonus")
	check(Moves.damage(25, 18., false) == 33, "Closing speed")
	check(Moves.damage(25, 36., false) == 40 and Moves.damage(25, 100., true) == 58, "Momentum cap plus one tag")
	check(Moves.contact_point(Vector3(-2,1,0), Vector3(2,1,0)).is_finite(), "Fast pass through target")
	check(not Moves.contact_point(Vector3(-2,1,.6), Vector3(2,1,.6)).is_finite(), "Fast miss")
	check(not Moves.contact_point(Vector3(0,3,0), Vector3(0,2.5,0)).is_finite(), "Overhead miss")

	var dummy := Target.new()
	root.add_child(dummy)
	dummy.setup(Vector3.ZERO, false)
	check(dummy.rig != null and dummy.actor != null, "Spot body loads")
	check(Clips.animation("spot", "_idle") != null, "Spot idle")
	check(Clips.animation("spot", "_hit") != null, "Spot hit")
	check(Clips.animation("pavitr", "CombatIdle") != null, "Pavitr idle")
	check(Clips.animation("homemade", "atk-01") != null, "Homemade jab")
	check(Clips.animation("gwen", "atk01") != null, "Gwen hook")
	for move in Moves.TAKES:
		var take: Array = Moves.TAKES[move]
		var source: Animation = Clips.animation(take[0], take[1])
		check(source != null and source.length + .001 >= take[3], move + " source length")
		if take[7]:
			check(take[2] < take[5] and take[5] < take[3], move + " contact")
			check(dummy.bone(take[6]) >= 0, move + " contact bone")
		check(Moves.fit(dummy, move).get_track_count() >= 15, move + " retarget")
	dummy.hit(22, Vector3.FORWARD * 11., false)
	var light := dummy.velocity.length()
	dummy.heavy = true
	dummy.hit(22, Vector3.FORWARD * 11., false)
	check(dummy.velocity.length() < light, "Heavy resistance")
	dummy.pulled = true
	dummy.release_pull()
	check(dummy.velocity.is_zero_approx() and not dummy.pulled, "Cancel pull")
	dummy.restrain()
	dummy.hit(25, Vector3.UP * 9., true)
	dummy.step(1.99, Vector3.ONE)
	check(dummy.velocity.is_zero_approx() and dummy.mesh.material_overlay != null, "Visible restraint")
	dummy.fixed = true
	dummy.step(.02, Vector3.ONE)
	check(dummy.bound == 0. and dummy.mesh.material_overlay == null, "Release restraint")
	dummy.hit(25, Vector3.UP * 9., true)
	check(dummy.velocity.is_zero_approx(), "Fixed target stays planted")
	dummy.free()
	print("Combat checks completed with %d failures" % failures)
	quit(1 if failures else 0)
