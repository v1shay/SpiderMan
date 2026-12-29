extends "res://../tools/combat_test.gd"
## godot --headless --path game --script "$PWD/tools/special_moves_test.gd"
const JOINTS := ["Hips","Spine2","LeftHand","RightHand","LeftFoot","RightFoot"]
const COUNTERS := ["Slip counter","Pivot counter"]
const OBJECTS := ["Object pull","Object hold","Object throw"]
var sweeps := 0
var transitions := 0

func run() -> void:
	var striker := Striker.new(load(ProjectSettings.globalize_path("res://").path_join("../tools/fixtures/striker.scn")))
	root.add_child(striker)
	striker.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var henry := Target.new()
	root.add_child(henry)
	henry.setup(Vector3.ZERO, false)
	henry.rotation.y = PI
	pose(henry, "Guard")
	_bank(striker)
	for mirror in [false,true]:
		_grip(striker,mirror)
		for hz in [60,120]:
			for move in Moves.SPECIAL_ATTACKS:
				_contact(striker,henry,move,mirror,hz)
			_transitions(striker,mirror,hz)
	print("Special moves: %d sweeps, %d dodge exits, %d failures" % [sweeps,transitions,failures])
	striker.free()
	henry.free()
	quit(1 if failures else 0)

func _path(striker: Striker, move: String, mirror: bool) -> PackedVector3Array:
	var clip := Moves.fit(striker,move,mirror)
	var path := PackedVector3Array()
	for sample in 21:
		var points := Moves.sample(striker,clip,JOINTS,clip.length*sample/20.)
		for label in JOINTS: path.append(points[label].origin)
	return path

func _bank(striker: Striker) -> void:
	var digest := FileAccess.get_sha256("res://../tools/combat/bake_special_keys.gd")
	var paths := {}
	check(Moves.SPECIAL.get_animation_list().size() == 8, "five attacks and three gestures")
	for move in Moves.TAKES:
		if Moves.TAKES[move][6] == 0 or move in OBJECTS: continue
		paths[move] = [_path(striker,move,false),_path(striker,move,true)]
	for move in Moves.SPECIAL_ATTACKS + OBJECTS:
		var source := Moves.source(Moves.TAKES[move])
		check(source.get_meta("sha256") == digest and digest.length() == 64, move+" verified source")
		check(source.get_meta("version") == 1 and source.get_meta("family") == move, move+" versioned source")
		check(is_equal_approx(source.length,Moves.TAKES[move][3]) and Moves.TAKES[move][1] == 0, move+" full span")
		check(Catalog.home(move) < 0, move+" contextual only")
		var clip := Moves.fit(striker,move)
		for frame in Moves.TAKES[move][2]+1:
			var feet := Moves.sample(striker,clip,["LeftToeBase","RightToeBase"],frame/30.)
			check(minf(feet.LeftToeBase.origin.y, feet.RightToeBase.origin.y) >= 0., move+" floor clearance")
		if move in OBJECTS:
			check(not Moves.TAKES[move][6], move+" cannot deal melee damage")
			continue
		var closest := INF
		var name := ""
		var reference: PackedVector3Array = paths[move][0]
		for other in paths:
			if other == move: continue
			for side in 2:
				var candidate: PackedVector3Array = paths[other][side]
				var error := 0.
				for index in reference.size(): error += reference[index].distance_squared_to(candidate[index])
				var rms := sqrt(error/reference.size())
				if rms < closest:
					closest = rms
					name = other + (" mirrored" if side else "")
		print(move," closest to ",name," (",snappedf(closest,.001)," m RMS)")
		check(closest > .10, move+" independent of all attacks and reflections")

func _contact(striker: Striker, henry: Target, move: String, mirror: bool, hz: int) -> void:
	var profile := Catalog.profile(striker,move,mirror)
	if profile.is_empty():
		check(false,move+" missing fitted profile")
		return
	var contact: Dictionary = profile.contacts[0]
	var clip := striker.prepared.get_animation(Moves.prepare(striker,move,mirror))
	var impact := Moves.impact_time(move)
	var limb := Moves.limb_of(move,mirror)
	var tip := Moves.tip(striker,clip,limb,impact)
	check(contact.limb == limb and contact.tip.distance_to(tip) < .001, move+" fitted contact")
	check(absf(tip.z-Moves.TAKES[move][7]) < .015 and absf(tip.x) < .10, move+" authored reach")
	check(clip.length-impact > .24, move+" follow-through")
	var wrist := "RightHand" if mirror else "LeftHand"
	if move == "Silk hook" or move == "Sling strike":
		var cast := Moves.tip(striker,clip,wrist,.1 if move == "Silk hook" else 0.)
		check(cast.z > .6 and Moves.tip(striker,clip,wrist,impact).z < .15, move+" cast and draw")
	if move == "Web vault":
		check(Moves.tip(striker,clip,wrist,impact).y > 1.75, "overhead grip")
	var aim := henry.core()
	var start := Vector3(aim.x-tip.x,0.,aim.z-tip.z-.08)
	for easy in [false,true]:
		var radius := (.13 if limb.ends_with("Foot") else .10) + (.12 if easy else .07)
		# A lateral crossing reaches the measured contact plane at the beat.
		for speed in [0., 1.8, -1.8]:
			for far in [false,true]:
				striker.position = start + Vector3.FORWARD*float(far)
				striker.player.stop()
				Moves.play(striker,move,mirror,Vector3.BACK,false,Rhythm.COMBAT_RATE)
				var old := Vector3.INF
				var hit := -1
				var at := 0.
				var error := 0.
				for tick in hz:
					if at > impact+.075: break
					striker.player.advance(1./hz)
					striker.rig.force_update_all_bone_transforms()
					at = striker.player.current_animation_position
					henry.position.x = speed*(at-impact)/Rhythm.COMBAT_RATE
					var point := striker.joint(limb)
					if at >= impact-.035 and old.is_finite():
						error = maxf(error,point.distance_to(striker.position+Moves.tip(striker,clip,limb,at)))
						hit = Hitbox.sweep(henry.rig,old,point,radius,Hitbox.intent(point.y,at-impact))
						if hit >= 0: break
					old = point
				check(error < .005, move+" visible joint agrees with fitted path")
				check((hit >= 0) != far,"%s at %d Hz, mirrored %s, easy %s, distant %s, speed %.1f" % [move,hz,mirror,easy,far,speed])
				if not far and not mirror and not easy and hz == 60 and speed == 0.:
					print(move, " f", Moves.TAKES[move][4], " ",limb," ",tip," part ",hit)
				sweeps += 1
		henry.position = Vector3.ZERO
	striker.position = Vector3.ZERO

func _transitions(striker: Striker, mirror: bool, hz: int) -> void:
	for group in Dodge.OPTIONS.values():
		for dodge in group:
			for counter in COUNTERS:
				striker.player.stop()
				Moves.play(striker,dodge[0],dodge[1],Vector3.BACK,false,Rhythm.COMBAT_RATE)
				var exit_at: float = Moves.COUNTER_EXIT[dodge[0]]/Rhythm.COMBAT_RATE
				var elapsed := floorf(exit_at*hz)/hz
				striker.player.advance(elapsed)
				striker.rig.force_update_all_bone_transforms()
				var hip := striker.joint("Hips")
				var foot := minf(striker.joint("LeftFoot").y,striker.joint("RightFoot").y)
				check(foot < .18 and striker.joint("Head").y > hip.y+.12 and hip.y >= .5,dodge[0]+" balanced exit")
				Moves.play(striker,counter,mirror,Vector3.BACK,true,Rhythm.COMBAT_RATE*Rhythm.PLAYBACK[1])
				var clip := striker.prepared.get_animation(striker.current)
				var at := 0.
				for tick in hz:
					if at >= Moves.impact_time(counter): break
					striker.player.advance(1./hz)
					at = striker.player.current_animation_position
					striker.rig.force_update_all_bone_transforms()
					var next := striker.joint("Hips")
					check(next.distance_to(hip) < .10, dodge[0]+" hip step into "+counter)
					hip = next
				var limb := Moves.limb_of(counter,mirror)
				check(striker.joint(limb).distance_to(Moves.tip(striker,clip,limb,at)) < .005,dodge[0]+" fully blended by "+counter)
				transitions += 1

func _grip(striker: Striker, mirror: bool) -> void:
	var previous := {}
	for move in OBJECTS:
		var clip := striker.prepared.get_animation(Moves.prepare(striker,move,mirror))
		check((clip.loop_mode == Animation.LOOP_LINEAR) == (move == "Object hold"), move+" loop mode")
		var entry := Moves.sample(striker,clip,JOINTS,0.)
		for joint in previous:
			check(previous[joint].origin.distance_to(entry[joint].origin) < .003, move+" grip continuity")
		previous = Moves.sample(striker,clip,JOINTS,clip.length)
		if move == "Object pull":
			check(is_equal_approx(Moves.impact_time(move),clip.length), "catch after pull")
			continue
		var end := clip.length if move == "Object hold" else Moves.impact_time(move)
		var midpoint := Vector3.ZERO
		for frame in roundi(end*120.)+1:
			var hands := Moves.sample(striker,clip,["LeftHand","RightHand"],frame/120.)
			var left: Vector3 = hands.LeftHand.origin
			var right: Vector3 = hands.RightHand.origin
			check(absf(left.distance_to(right)-.36) < .05, move+" grip width")
			midpoint = (left+right)*.5
		if move == "Object throw":
			check(is_equal_approx(end,8./30.) and midpoint.z > .68 and midpoint.y > 1.35, "release from extended hands")
			print("Object release ",end," s ",midpoint)
