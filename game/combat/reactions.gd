extends RefCounted
## Local choreography. Each entry is keyed by the actual cut and contact
## number. Studio family similarity never authorizes a victim performance.
const Moves = preload("res://combat/moves.gd")
const Motion = preload("res://venom_motion.gd")
const RATE = preload("res://combat/rhythm.gd").COMBAT_RATE
const BANK = preload("res://combat/paired_takes.res")
const INCOMING := {
	"Rifle butt":"stock", "Front kick":"boot", "Haymaker":"hook",
	"Jab":"jab", "Gut hook":"gut", "Elbow":"elbow", "Headbutt":"butt", "Bullet":"shot",
}
const OUTGOING := {
	"Cross":["cross"], "Jab":["jab"], "Drive":["cross"], "Haymaker":["hook"],
	"Hook":["hook"], "Body hook":["gut"], "Uppercut":["rise"], "Rising kick":["rise"],
	"Rising blow":["rise"], "Flip kick":["heel"], "Push kick":["boot"], "Palm slam":["smash"],
	"Sweep":["knee"], "Windmill":["heel"], "Roundhouse":["heel"], "Cartwheel kick":["heel"],
	"Swing kick":["boot"], "Axe kick":["smash"], "Intercept":["boot"], "Quick lead":["jab"],
	"Low jab":["gut"], "Straight":["cross"], "Long cross":["cross"], "Power hook":["hook"],
	"Short hook":["hook"], "Leg sweep":["knee"], "Side kick":["boot"], "Leaping uppercut":["rise"],
	"Flying kick":["boot"], "Armada":["heel"], "Front thrust":["boot"], "Heel thrust":["boot"],
	"Turning heel":["heel"], "Overhead heel":["smash"], "Snap kick":["knee"], "High hammer":["heel"],
	"Ground hammer":["knee"], "Drop hammer":["smash"], "Reverse compass":["heel"],
	"Compass kick":["heel"], "Inside crescent":["heel"], "Toe strike":["gut"],
	"Outside crescent":["heel"], "Turning crescent":["heel"], "Triple wheel":["heel","knee","heel"],
	"Scissor pair":["knee","heel"], "Drop kick":["boot"], "Body one-two":["gut","cross"],
	"Lead snap":["jab"], "Gut hook":["gut"], "High kick":["heel"], "Power roundhouse":["heel"],
	"Flurry":["cross","jab","gut","hook"], "Double spin":["heel","boot"],
	"Flash punch":["jab"], "Split kicks":["boot","heel"], "Diving fist":["smash"],
	"Kick and palm":["boot","cross"], "Cross jab":["cross","jab"], "Drive hook":["cross","hook"],
	"Double hook":["hook","gut"], "Wheel pair":["knee","heel"], "High snap":["heel"],
	"Inverted pair":["jab","rise"], "Rolling chop":["smash","elbow"],
	"Turning palm":["hook"], "Falling palm":["smash"], "Floor wheel":["knee","heel","knee","heel"],
	"Rake and return":["hook","cross"], "Plunge":["smash"], "Spring kick":["rise"],
	"Vaulting fist":["rise"], "Double palm":["cross"], "Descending cross":["smash","cross"],
	"Somersault heel":["rise"], "Anvil":["smash"], "Body check":["gut"], "Skimming hook":["hook"],
	"Dive and kick":["smash","boot"], "Wire drive":["cross"], "Floor press":["smash"],
	"Wire boots":["boot"], "Reel catch":["catch"], "Swinging fist":["hook"],
	"Arm cross":["stock"], "Arm smash":["smash"], "Twip":["snare"], "Arm Dash":["boot"],
	"Barrage":["snare","jab","snare","jab","snare","catch"],
	"Silk hook":["hook"], "Web vault":["boot"], "Sling strike":["gut"],
	"Slip counter":["rise"], "Pivot counter":["heel"], "Object throw":["stock"], "Collision":["boot"],
}

static var henry := _henry_library()

static func _henry_library() -> AnimationLibrary:
	var fitted := AnimationLibrary.new()
	for key in BANK.get_animation_list():
		if not key.begins_with("hero "): fitted.add_animation(key,BANK.get_animation(key))
	return fitted

static func mapped(move: String, beat: int) -> bool:
	return OUTGOING.has(move) and beat >= 0 and beat < OUTGOING[move].size()

static func outgoing(move: String, beat: int, mirror: bool, fall: bool) -> String:
	if not mapped(move,beat): return ""
	var left := mirror
	if Moves.TAKES.has(move) and move != "Barrage":
		var limb := Moves.limb_of(move,mirror,beat)
		if limb: left = limb.begins_with("Left")
	elif move == "Barrage": left = (beat%2 == 1) != mirror
	return OUTGOING[move][beat] + (" down" if fall else "") + (" left" if left else "")

static func incoming(move: String, terminal: bool) -> String:
	if not INCOMING.has(move): return ""
	return "hero " + INCOMING[move] + (" down" if terminal or move == "Bullet" else "")

static func play_hero(hero, key: String, mirror: bool, heading: Vector3) -> void:
	var name := "training_pair_"+key.replace(" ","_")+("_left" if mirror else "")
	if not hero.prepared.has_animation(name):
		var clip := BANK.get_animation(key)
		hero.prepared.add_animation(name,Motion.retarget_span(hero,clip,Vector3(0.,clip.length,clip.length),mirror))
	hero.training_heading = heading
	hero.current = name
	hero.current_venom = ""
	hero.player.speed_scale = RATE
	hero.player.play("motion/"+name,.04)
	hero.player.seek(0.,true)

static func event(instance: int, target: Node, move: String, beat: int, zone: int,
		state: String, mirror: bool, point: Vector3, key: String, player := false) -> Dictionary:
	var source := move
	if not player and Moves.TAKES.has(move): source = Moves.source_id(move)
	return {"instance":instance, "source":source, "move":move, "beat":beat,
		"attacker":"henry" if player else "player", "recipient":"player" if player else "henry",
		"target":target.get_instance_id(), "zone":zone, "state":state, "mirrored":mirror,
		"point":point, "response":key, "outcome":"paired" if key else "fallback"}

# Only a confirmed beat may replace the recovery tail. Each Henry owns one
# private timeline, so an interceptor neither inherits nor mutates another's
# pose. All fitted Henry clips use the same ordered tracks.
static func append_beat(timeline: Animation, at: float, take: Animation) -> void:
	for t in take.get_track_count():
		var position := take.track_get_type(t) == Animation.TYPE_POSITION_3D
		var start: Variant = timeline.position_track_interpolate(t,at) if position else timeline.rotation_track_interpolate(t,at)
		var last := timeline.track_get_key_count(t)-1
		while last >= 0 and timeline.track_get_key_time(t,last) >= at:
			timeline.track_remove_key(t,last)
			last -= 1
		for k in take.track_get_key_count(t):
			var time := take.track_get_key_time(t,k)
			var weight := smoothstep(0.,.055,time)
			var pose: Variant = take.track_get_key_value(t,k)
			timeline.track_insert_key(t,at+time,start.lerp(pose,weight) if position else start.slerp(pose,weight))
