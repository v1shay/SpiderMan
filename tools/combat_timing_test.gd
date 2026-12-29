extends "res://../tools/combat_test.gd"
## Run from the repository root with Godot 4.7 --headless --path game
## --script "$PWD/tools/combat_timing_test.gd". All times here are seconds.
const DodgeBake = preload("res://../tools/combat/bake_dodges.gd")
const EnemyBake = preload("res://../tools/combat/bake_fight.gd")
const BodyBake = preload("res://../tools/combat/bake_henry.gd")
const Finish = preload("res://combat/finish.gd")
const PairBake = preload("res://../tools/combat/bake_pairs.gd")
const Responses = preload("res://combat/reactions.gd")
const Kits = preload("res://combat/arm_strikes.res")
# Last source frame at 30 Hz, measured on the original FBXs and Henry GLB.
# The fitted resources for these three banks no longer contain the originals.
const DODGE_END := {
	"Dive roll":54, "Twist flip":66, "Backflip":175, "Back roll":138,
	"Cartwheel":87, "Low spin":67, "Side spring":99, "Duck under":84,
}
const ENEMY_END := {
	"Raise":26, "Fire":8, "Kneel aim":31, "Kneel fire":31, "Reload":110,
	"Watch":319, "Patrol":39, "Advance":43, "Charge":20, "Strafe left":31, "Strafe right":43,
	"Rifle butt":83, "Haymaker":33, "Jab":40, "Elbow":52, "Gut hook":72, "Front kick":65, "Headbutt":63,
	"Guard":64, "Run":16, "Back":16, "Rise":41, "Headshot":86, "Kneel":64,
}

func run() -> void:
	var roof = _link_roof()
	if not roof:
		quit(1)
		return
	_inventory(roof.body.hero, roof.targets[0])
	roof.free()
	var original_hz := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		for mode in ["standalone", "buffered", "automatic", "interrupt", "reel", "hammer"]:
			_trace(mode, hz)
	Engine.physics_ticks_per_second = original_hz
	print("Combat timing checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _inventory(hero, partner) -> void:
	var project := ProjectSettings.globalize_path("res://").path_join("..")
	var path := project.path_join("tools/combat/extra_takes.json")
	var gameplay: AnimationLibrary = load(project.path_join("engine/resources/libraries/venom_gameplay.res"))
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var studio := {}
	for row in manifest.takes:
		studio[row.motion_id] = row
		var baked := Moves.STUDIO.get_animation(row.motion_id)
		var length: float = baked.get_meta("source_seconds",0.)
		check(absf(length-row.duration) <= .034, row.name+" neutral source length")
		if row.rig == "venom_gameplay":
			check(row.first == 0 and row.last == ceili(30.*length-.0001), row.name+" missing start or recovery")
			_compare_gameplay(row,baked,gameplay.get_animation(row.key))
	var ordinary := 0
	var patterns := 0
	var beats := 0
	print("Bank | action | source | source seconds | saved frames | fitted frames in source | fitted seconds | contact seconds")
	for move in Moves.TAKES:
		var row: Array = Moves.TAKES[move]
		var source := Moves.source(row)
		var clip := Moves.fit(hero, move)
		var base: float = source.get_meta("first",0.)
		var last: float = source.get_meta("last",roundi(source.length*30.))
		var length: float = studio[row[0]].duration if row[0] in studio else source.length
		var bank := source.resource_path.get_file().split("::")[0]
		var events := []
		if move in ArmStrikes.PATTERNS:
			patterns += 1
			var cross: bool = move == "Arm cross"
			check(base+row[1] == (0 if cross else 6) and base+row[2] == (10 if cross else 13)
				and is_equal_approx(clip.length,.37 if cross else .56)
				and is_equal_approx(Moves.impact_time(move),.222 if cross else .16), move+" independent kit timing")
		elif row[6] and move != "Twip" and move not in Moves.SPECIAL_ATTACKS:
			ordinary += 1
			var rate: float = Rhythm.PLAYBACK[Catalog.home(move)]*Rhythm.COMBAT_RATE
			var speed: float = (row[2]-row[1])/30.*rate/clip.length
			check(speed <= 2., move+" exceeds double source speed at its ordinary tier")
			if move in ["Snap kick","High hammer","Heel thrust","Toe strike","Inside crescent",
					"Side kick","Power roundhouse","Triple wheel"]:
				var feet := Moves.sample(hero,clip,["LeftFoot","RightFoot"],clip.length)
				for foot in feet:
					check(feet[foot].origin.y >= 0. and feet[foot].origin.y <= .17, move+" ends before plant")
				check(Moves.hit_count(move) == (3 if move == "Triple wheel" else 1), move+" recovery hits")
		if move in ["Object pull","Object throw"]:
			events.append("%.4f %s" % [Moves.impact_time(move),"gather" if move == "Object pull" else "release"])
		elif move == "Barrage":
			for pulse in 6: events.append("%.4f pulse" % (.16+.25*pulse))
		if row[6]:
			for beat in Moves.hit_count(move):
				var at := Moves.impact_time(move,beat)
				var limb := Moves.limb_of(move,false,beat)
				if move in ArmStrikes.PATTERNS: limb = "kit"
				elif row[0] in studio:
					var original: Array = studio[row[0]].beats[beat]
					check(limb == original[1] and is_equal_approx(base+row[1]+(row[2]-row[1])*at/clip.length,original[0]), move+" shifted contact")
				events.append("%.4f %s" % [at,limb])
				beats += 1
			check(_spans_final_beat(move,clip.length), move+" loses final beat")
		check(is_equal_approx(clip.length,row[3]) and maxf(row[1],row[2])/30. <= source.length+.0001, move+" outside bank")
		_compare_keys(hero,move,clip,source)
		if move in ["Swinging fist","Floor press"]:
			for frame in ceili(clip.length*120.)+1:
				var points := Moves.sample(hero,clip,["LeftHand","RightHand","LeftFoot","RightFoot","Head"],minf(frame/120.,clip.length))
				for joint in points:
					check(points[joint].origin.y >= 0., move+" crosses floor at "+joint)
		print("%s | %s | %s | %.4f | %s–%s | %s–%s | %.4f | %s" % [
			bank,move,row[0],length,base,last,base+row[1],base+row[2],clip.length,", ".join(events)])
	check(ordinary == 84 and patterns == 2, "attack coverage")
	var cut := Moves.fit(hero,"Cross jab")
	cut.length = Moves.impact_time("Cross jab",1)-.001
	check(not _spans_final_beat("Cross jab",cut.length), "detect a cut before beat two")
	print("Inventory ",ordinary," ordinary attacks, ",patterns," arm patterns, ",Moves.SPECIAL_ATTACKS.size(),
		" special attacks, ",beats," contacts including Twip")
	for move in DodgeBake.TAKES:
		var row: Array = DodgeBake.TAKES[move]
		var clip := Moves.fit(hero,move)
		_baked("dodge",move,row,DODGE_END[move],clip)
	check(Dodge.BANK.get_animation_list().size() == DODGE_END.size(), "all dodges")
	for move in EnemyBake.TAKES:
		_baked("enemy",move,EnemyBake.TAKES[move],ENEMY_END[move],Henchman.TAKES.get_animation(move))
	check(Henchman.STRIKES.size() == 7, "seven melee attacks")
	for move in BodyBake.OWN:
		_baked("body",move,BodyBake.OWN[move],ENEMY_END[move],partner.actor.get_animation(move))
	for move in BodyBake.LENT:
		var row: Array = BodyBake.LENT[move]
		_baked("reaction",move,row,roundi(Moves.BANK.get_animation(row[0]).length*30.),partner.actor.get_animation(move))
	for kind in Finish.MOVES:
		print("Finish | ",kind," | ",Finish.MOVES[kind]," | heavy Body one-two, grounded override Palm slam")
	for label in Responses.BANK.get_animation_list():
		var key := label.trim_prefix("hero ").split(" ")[0]
		var source: String = "homemade_die" if " down" in label else PairBake.KEYS[key][0]
		var end := roundi(30.*Moves.BANK.get_animation(source).length)
		var clip := Responses.BANK.get_animation(label)
		var peak: float = PairBake.KEYS[key][1]
		check(peak < clip.length and clip.get_track_count() > 0,label+" response peak before end")
		print("paired | %s | %s | %.4f | 0–%d | 0–%d | %.4f | %.4f recoil" % [
			label,source,end/30.,end,end,clip.length,peak])
	for key in Kits.get_animation_list():
		var clip := Kits.get_animation(key)
		check(is_equal_approx(clip.length,1.),key+" normalized accessory clip")
		print("kit | ",key," | Guard 1.50/3.00 + Reach 0.75/1.50 | fitted phase 0–1")
	print("Cast | Safety | Twip | release on rescue")
	print("Cast | zip_cast_over | suit-dependent source length unavailable | 1.30–1.80 s | .1800 | .1512 release")
	print("Cast | zip_cast_quick | WireAttack | .7778 | 4–15% | .1600 | .1344 release")

func _baked(bank: String, move: String, row: Array, end: int, clip: Animation) -> void:
	var last: int = end if row[2] < 0 else row[2]
	check(last <= end and is_equal_approx(clip.length,row[3]), move+" invalid saved span")
	var event := ""
	if bank == "enemy" and move in Henchman.STRIKES:
		var at: float = Henchman.STRIKES[move][0]
		check(at > 0. and at+Henchman.CONTACT_LATE < clip.length, move+" enemy sweep")
		event = "%.4f" % at
	print("%s | %s | %s | %.4f | %s–%s | %s–%s | %.4f | %s" % [
		bank,move,row[0],end/30.,row[1],last,row[1],last,clip.length,event])

func _spans_final_beat(move: String, visible: float) -> bool:
	return visible > Moves.impact_time(move,Moves.hit_count(move)-1)

# The full, independently packed traversal library provides a second reference
# for these six takes, including the non-integral final frame of WireAttack.
func _compare_gameplay(row: Dictionary, baked: Animation, original: Animation) -> void:
	check(is_equal_approx(original.length,baked.get_meta("source_seconds",0.)),row.name+" original length")
	check(baked.get_track_count() == original.get_track_count(),row.name+" source channels")
	for t in original.get_track_count():
		check(baked.track_get_key_count(t) == row.last+1, row.name+" missing source keys")
		for frame in baked.track_get_key_count(t):
			var at := minf(original.length,frame/30.)
			var actual = baked.track_get_key_value(t,frame)
			if original.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				check(absf(actual.dot(original.rotation_track_interpolate(t,at))) > .99999, row.name+" source rotation")
			else:
				var height := original.position_track_interpolate(t,at).y
				if row.has("floor_lift"):
					var offset := frame-int(row.floor_lift.start)
					if offset >= 0 and offset < row.floor_lift.heights.size():
						height += row.floor_lift.heights[offset]
				check(actual.distance_to(Vector3.UP*height) < .0001,row.name+" vertical offset")

# Independently map every fitted key back to its neutral source and rest basis.
# This catches an incorrect offset even when clip length and contacts look right.
func _compare_keys(hero, move: String, clip: Animation, source: Animation) -> void:
	var row: Array = Moves.TAKES[move]
	var checked := 0
	for t in source.get_track_count():
		var joint: int = hero.bone(source.track_get_path(t).get_subname(0))
		if joint < 0: continue
		var kind := source.track_get_type(t)
		var path := NodePath(str(hero.model.get_path_to(hero.rig))+":"+str(hero.rig.get_bone_name(joint)))
		var track := clip.find_track(path,kind)
		check(track >= 0, move+" missing "+str(path))
		if track < 0: continue
		var parent := Moves.Motion.neutral(hero,hero.rig.get_bone_parent(joint)).inverse()
		var child := Moves.Motion.neutral(hero,joint)
		var rest: Vector3 = hero.rig.get_bone_rest(joint).origin
		for key in clip.track_get_key_count(track):
			var phase := clip.track_get_key_time(track,key)/clip.length
			var at := lerpf(row[1],row[2],phase)/30.
			var actual = clip.track_get_key_value(track,key)
			if kind == Animation.TYPE_POSITION_3D:
				check(actual.distance_to(rest+source.position_track_interpolate(t,at)*rest.y) < .0001, move+" root")
			else:
				var expected := (parent*source.rotation_track_interpolate(t,at)*child).normalized()
				check(absf(actual.dot(expected)) > .99999, move+" rotation")
			checked += 1
	check(checked > 0, move+" has no fitted keys")

# Read the applied pose before another play() or stance can replace it in the same tick.
func _trace(mode: String, hz: int) -> void:
	var roof = _link_roof()
	roof.rotation_bank.random.seed = 6
	# Start on the same two-beat opener as the pre-extension reference.
	roof.rotation_bank.record_external("Silk hook")
	var player: AnimationPlayer = roof.body.hero.player
	var visible := {}
	player.mixer_applied.connect(func():
		var key := player.assigned_animation
		visible[key] = maxf(visible.get(key,0.), player.current_animation_position))
	var dt := 1./hz
	if mode == "reel":
		_held_line(roof)
		_press_r(roof,45,KEY_A)
	elif mode == "hammer":
		var pool := Catalog.candidates("close",1)
		for i in pool.find("High hammer"):
			roof.rotation_bank.pick("close",1,pool,[])
		_press_r(roof,180)
	else: _press_r(roof,500 if mode == "automatic" else 0)
	print("%d Hz | %s | R release 0.0000" % [hz,mode])
	var released := false
	var requested := false
	var starts := 0
	var previous := ""
	var hits := 0
	var key := ""
	for tick in 6*hz:
		roof._physics_process(dt)
		var now := (tick+1)*dt
		if mode == "reel" and not released and not roof.tether:
			released = true
			print("  line release %.4f | %s" % [now,previous])
			check(roof.targets[0].hits == 1, "line released on swept contact")
		if roof.targets[0].hits > hits:
			hits = roof.targets[0].hits
			print("  contact %.4f | hit %d | %s" % [now,hits,previous])
		if previous != roof.move:
			if previous:
				var seen: float = visible.get(key,0.)
				var total: float = Moves.TAKES[previous][3]
				var reason := "interrupt" if mode == "interrupt" else "end"
				if roof.move: reason = "automatic" if roof.sequence.automatic else "buffered"
				print("  exit %.4f | %s | %.4f/%.4f | %s" % [now,previous,seen,total,reason])
				if mode == "interrupt":
					check(seen < total and hits == 1, "dash cancels remaining beats")
				else:
					check(_spans_final_beat(previous,seen) and seen >= total-.0001, previous+" truncated "+reason)
			if not roof.move: break
			starts += 1
			previous = roof.move
			check(is_equal_approx(roof.rate,Rhythm.PLAYBACK[roof.level]*Rhythm.COMBAT_RATE)
				and is_equal_approx(player.speed_scale,roof.rate), previous+" rate applied once")
			key = player.assigned_animation
			print("%d Hz | %s | start %.4f | %s | rate %.4f" % [hz,mode,now,previous,roof.rate])
		if not requested and hits == 1 and mode in ["buffered","interrupt"]:
			requested = true
			if mode == "buffered": _press_r(roof)
			else: roof.body.dash_started.emit()
			print("  ",mode," input %.4f" % now)
	check(starts >= 1 and not roof.move and hits > 0, mode+" completes")
	if mode == "buffered": check(starts >= 2, "accepted follow-up survives recovery")
	if mode == "automatic": check(starts == 3 and hits == 4, "Full completes all three clips and four beats")
	if mode == "reel": check(released and previous == "Reel catch", "reel releases and settles")
	if mode == "hammer": check(previous == "High hammer" and hits == 1, "hammer lands once through recovery")
	roof.free()
