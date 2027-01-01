extends RefCounted
## I26 alternates sectors around the player on the ten authored casts.
const Web = preload("res://combat/review_web.gd")
const Clip = preload("res://combat/review_gs.gd")
const Iron = preload("res://combat/review_i.gd")
const CUES = Iron.DATA.I26.web
const BEATS = Iron.DATA.I26.beats
const WAVES := [[0,2,4,6,8,9], [1,2,3,5,7,9]]
var lanes := {}
var rate := 1.
var beat := 0
var previous := -1.

# Check before buffering U and again before replacing a live move.
func targets_for(a) -> Dictionary:
	if not a.body.grounded or not a.body.anchor.is_empty() or not a.review.allows(a,"I"): return {}
	if not a.review.arms.ready(a,"I26"): return {}
	var directions := {}
	var surrounded := false
	for who in a.targets:
		if who.dead or who.gripping or who.pulled or who.bound > 0. or who.downed() or not a._in_volley(who): continue
		var direction: Vector3 = (who.global_position-a.body.global_position).slide(Vector3.UP).normalized()
		if direction.is_zero_approx(): continue
		for other in directions:
			if direction.dot(directions[other]) <= .25: surrounded = true
		directions[who] = direction
	return directions if surrounded else {}

func begin(a, directions: Dictionary) -> bool:
	if directions.is_empty() or not a.review.begin_iron(a,"I26"): return false
	var ring := directions.keys()
	var facing: Vector3 = a.forward
	ring.sort_custom(func(x,y):
		return fposmod(facing.signed_angle_to(directions[x],Vector3.UP),TAU) < fposmod(facing.signed_angle_to(directions[y],Vector3.UP),TAU))
	for i in ring.size():
		var web := Web.new()
		web.strand_index = i
		lanes[ring[i]] = web
	rate = Clip.BANK.get_animation("I26").length/a.duration
	Clip.play(a.body.hero,"I26",facing,false,rate)
	a.rotation_bank.record_external("I26")
	return true

func step(a, dt: float) -> void:
	var elapsed: float = a.age*rate
	a._brake(dt)
	# Each lane has its own cast origin, collision test and release. A miss
	# on one side cannot cancel a shot on the other side or authorize a hit.
	for who in lanes:
		var line: Web = lanes[who]
		if not is_instance_valid(who) or who not in a.targets or who.dead or not a._in_volley(who):
			line.clear()
			continue
		if beat < BEATS.size()-1 and beat in WAVES[line.strand_index%2]:
			var chosen := _cue(beat,line.strand_index)
			if previous < chosen[0] and elapsed >= chosen[0]:
				if not line.begin(a,who,[chosen]): continue
		if not line.step(a,elapsed,dt): continue
		if beat < BEATS.size()-1 and elapsed >= BEATS[beat][0] and line.attached_at(BEATS[beat][0]):
			_hit(a,who,beat,who.chest())
		if line.finished(): line.clear()
	previous = elapsed
	if beat < BEATS.size()-1 and elapsed >= BEATS[beat][0]: beat += 1
	var tip := BEATS.size()-1
	var sweeping: bool = elapsed >= BEATS[tip][0]-.035 and elapsed-dt*rate <= BEATS[tip][0]+.075
	a.review.arms.step(a,elapsed,dt,tip,sweeping,_tip_hit.bind(a))

func _cue(index: int, lane: int) -> Array:
	var result := []
	for cue in CUES:
		if cue[1] != BEATS[index][0]: continue
		result = cue
		if cue[3] == (lane%2 == 1): break
	return result

func _tip_hit(who, _part: int, point: Vector3, a) -> void:
	if who in lanes and a._in_volley(who): _hit(a,who,BEATS.size()-1,point)

func _hit(a, who, index: int, point: Vector3) -> void:
	who.hit(8,Vector3.ZERO,"web",a.Hitbox.BODY,"I26",index,false,point)
	a._opening_hit(who)
	if who not in a.caught: a.caught.append(who)
	a.chain += 1
	a.total += 8
	a.caption = "360 WEB VOLLEY"
	a.combo_left = a.LINK_TIME
	if a.review_trial: a.review_trial.hits["I26"] = true

func draw() -> void:
	for web in lanes.values(): web.draw()

func clear() -> void:
	for web in lanes.values(): web.clear()
	lanes.clear()
	beat = 0
	previous = -1.
