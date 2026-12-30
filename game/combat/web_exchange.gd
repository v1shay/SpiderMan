extends RefCounted
## Contextual R actions. Travel belongs to the bodies, all poses to the existing
## motion banks. An exchange owns a single paid strike even with a long entry.
const Moves = preload("res://combat/moves.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const PASS := "Slide through"
const OUTSIDE := "Outside kick"
const CIRCLE := "Circle throw"
const SHOULDER := "Shoulder pull"
const TAUT := .15
const TURN := TAU*.88
var kind := ""
var active: bool:
	get: return not kind.is_empty()
var throwing: bool:
	get: return kind in [SHOULDER,CIRCLE]
var attached := false
var behind: Node
var _expires := 0.
var _turn := 0
var _side := 1.
var _arena
var _who
var _start := Vector3.ZERO
var _center := Vector3.ZERO
var _heading := Vector3.ZERO
var _clock := 0.
var _length := 0.
var _intro := false
var _hits := 0
var _silk: Node
var _second: Node
var _struck := {}
var _last_wrist := Vector3.ZERO
var _last_end := Vector3.ZERO
var impulse := Vector3.ZERO

func clear(reset_link := false) -> void:
	if is_instance_valid(_silk): _silk.clear_visual()
	if is_instance_valid(_second): _second.clear_visual()
	_second = null
	if is_instance_valid(_who) and attached and _who.hits == _hits:
		_who.gripping = false
		_who.clock = minf(_who.clock,.15)
	_silk = null
	_arena = null
	_who = null
	_struck.clear()
	attached = false
	_intro = false
	kind = ""
	impulse = Vector3.ZERO
	if reset_link: behind = null

# The camera can still face down the original lane when R is buffered on
# the way underneath. Steering or explicitly choosing a different target wins.
func rear_target(arena: Node) -> Node:
	if not is_instance_valid(behind) or arena.combat_time > _expires or behind not in arena.targets: return null
	if behind.dead or behind.bound > 0. or behind.pulled or behind.gripping: return null
	if arena.queued_direction or arena.body._move_intent.length_squared() > .02: return null
	if arena.queued_target and arena.queued_target != behind: return null
	if behind.position.distance_to(arena.body.position) > 2.65 or not arena._clear_to(behind): return null
	return behind

func select(arena: Node, who: Node, heave := false) -> String:
	var rear := rear_target(arena) == who
	behind = null
	if not who or who.dead or who.bound > 0. or who.pulled or who.downed() or who.gripping: return ""
	if not arena.body.grounded or not arena.body.anchor.is_empty() or not arena._clear_to(who): return ""
	var delta: Vector3 = who.global_position-arena.body.global_position
	var flat := delta.slide(Vector3.UP)
	if absf(delta.y) > .4 or flat.length() > 2.65 or flat.length() < .45: return ""
	_heading = flat.normalized()
	_side = 1. if _turn%2 == 0 else -1.
	var crowd := false
	for other in arena.targets:
		if other == who or other.dead or other.bound > 0.: continue
		if arena.body.global_position.distance_to(other.global_position) < 3.5 and arena._clear_to(other):
			crowd = true
			break
	# Use every safe linked opening. Save the outside path for a heavy
	# opponent so a light can always lead into a rear shoulder pull.
	if heave: kind = SHOULDER
	elif who.heavy: kind = OUTSIDE
	elif rear: kind = SHOULDER
	elif crowd: kind = CIRCLE
	else: kind = PASS
	_start = arena.body.global_position
	_center = who.global_position
	if not _clear_path(arena,who):
		kind = ""
		return ""
	if not rear: _turn += 1
	_arena = arena
	_who = who
	_hits = who.hits
	_clock = 0.
	_intro = true
	if heave: return "Web heave"
	return "Reel catch" if throwing else ("Intercept" if kind == OUTSIDE else "Turning palm")

func _point(t: float) -> Vector3:
	var gap := (_center-_start).slide(Vector3.UP).length()
	match kind:
		PASS: return _start+_heading*(gap+.92)*t
		OUTSIDE:
			var radial := -_heading.rotated(Vector3.UP,_side*t*2.85)
			return _start+_heading*gap+radial*lerpf(gap,1.07,t)
		SHOULDER:
			var arch := sin(PI*t)
			return _center-_heading*(gap+1.05)*t+_heading.cross(Vector3.UP)*.38*arch+Vector3.UP*(1.68*arch+.54*t)
		_:
			var radial := _heading.rotated(Vector3.UP,_side*t*TURN)
			return _center-_heading*gap+radial*lerpf(gap,1.72,minf(1.,4.*t))+Vector3.UP*(.5*sin(PI*t)+.23*t)

func _clear_path(arena: Node, who: Node) -> bool:
	var actor: CharacterBody3D = who if throwing else arena.body
	var pose := actor.global_transform
	for i in range(1,17):
		var next := _point(i/16.)
		if actor.test_move(pose,next-pose.origin): return false
		var floor_hit: Dictionary = arena._ray(next+Vector3.UP*.25,next-Vector3.UP*2.6)
		if not floor_hit or floor_hit.normal.y < .75 or absf(floor_hit.position.y-_start.y) > .32: return false
		if not throwing:
			for other in arena.targets:
				if other != who and not other.dead and other.global_position.distance_squared_to(next)<.36: return false
		pose.origin = next
	return true

func start() -> void:
	var hero = _arena.body.hero
	_silk = _arena._auto_strand(0)
	_arena.web_assist = kind.to_upper()
	_arena.caption = kind.to_upper()
	_arena.forward = _heading
	_arena.lunge_left = 0.
	_arena.approach = Vector3.ZERO
	# Use the suit's existing running slide. Some compact rigs only supply
	# the fitted evasive roll, which has its own complete contact span.
	if _arena.move == "Web heave":
		_second = _arena._auto_strand(1)
		hero.player.speed_scale = 1.
	elif kind == PASS and hero.has_method("prepare_motion") and hero.prepare_motion("duck_slide"):
		hero.training_heading = _heading
		hero.current = "duck_slide"
		hero.current_venom = ""
		hero.player.speed_scale = .49
		hero.player.play("motion/duck_slide",.045)
		hero.player.seek(0.,true)
	else:
		var entry: String = {PASS:"Duck under",OUTSIDE:"Cartwheel",SHOULDER:"Reel catch",CIRCLE:"Reel catch"}[kind]
		# Stretch Reel catch over the whole throw, including the release.
		var rate := .86
		if throwing: rate = Moves.TAKES[entry][3]/(1.79 if kind == SHOULDER else 1.75/.86)
		Moves.play(hero,entry,_side < 0.,_heading,false,rate)
	_length = hero.player.current_animation_length/hero.player.speed_scale

func _catch() -> bool:
	var wrist: Vector3 = _arena._joint("LeftHand")
	var aim: Vector3 = _who.chest()
	if _arena._ray(wrist,aim) or Hitbox.sweep(_who.rig,wrist,aim,.055) < 0: return false
	attached = true
	_last_wrist = wrist
	_last_end = aim
	_who.stun(_length+.35)
	if throwing or kind == PASS:
		_who.gripping = true
		if throwing:
			_who.actor.play("Fall",.12)
			_who.actor.speed_scale = _who.actor.current_animation_length/_length
	return true

func _sweep(wrist: Vector3, end: Vector3) -> void:
	var steps := maxi(1,ceili(maxf(_last_wrist.distance_to(wrist),_last_end.distance_to(end))/.06))
	for other in _arena.targets:
		if other == _who or other.dead or other in _struck or not _arena._clear_to(other): continue
		var part := Hitbox.sweep(other.rig,_last_end,end,.38)
		if part < 0:
			for i in range(1,steps+1):
				var t := float(i)/steps
				part = Hitbox.sweep(other.rig,_last_wrist.lerp(wrist,t),_last_end.lerp(end,t),.06)
				if part >= 0: break
		if part < 0 or _arena._ray(wrist,Hitbox.point): continue
		var at := Hitbox.point
		_struck[other] = true
		var push := (end-_last_end).slide(Vector3.UP).normalized()*6.
		_arena.interrupt_pair(other)
		other.hit(14,push,"down",Hitbox.PARTS[part][3],"Collision",0,false,at)
		_arena.chain += 1
		_arena.combo_left = _arena.LINK_TIME
		_arena.total += 14
	_last_wrist = wrist
	_last_end = end

func _turn_to(direction: Vector3) -> void:
	_arena.forward = direction
	_arena.body.hero.training_heading = direction
	_arena.body.hero.rotation.y = atan2(direction.x,direction.z)

func _travel(t: float) -> bool:
	var body: CharacterBody3D = _arena.body
	var actor: CharacterBody3D = _who if throwing else body
	var next := _point(t)
	if not throwing:
		var support: Dictionary = _arena._ray(next+Vector3.UP*.32,next-Vector3.UP*.32)
		if not support or support.normal.y < .75: return false
		# Ground snapping can change the starting height by millimetres.
		# Let traversal own the floor instead of driving back into it.
		next.y = body.global_position.y
		for other in _arena.targets:
			if other != _who and not other.dead and other.global_position.distance_squared_to(next)<.36: return false
		if kind == PASS:
			# The web lifts the opponent's feet as the sliding body passes.
			var lift := .94*sin(t*PI)
			var landing = _who.move_and_collide(_center+Vector3.UP*lift-_who.global_position)
			if landing and (landing.get_normal().y < .75 or lift > .04): return false
	if actor.move_and_collide(next-actor.global_position): return false
	if kind == PASS:
		_turn_to(_heading.rotated(Vector3.UP,PI*_side*smoothstep(.65,1.,t)))
	elif kind == OUTSIDE:
		_turn_to((_center-next).slide(Vector3.UP).normalized())
	elif kind == SHOULDER:
		_turn_to(_heading.rotated(Vector3.UP,PI*_side*smoothstep(.15,.86,t)))
	elif kind == CIRCLE:
		_turn_to((next-_start).slide(Vector3.UP).normalized())
		_sweep(_arena._joint("LeftHand"),_who.chest())
	return true

# True means the entry or throw owned the whole tick. No normal strike sweep,
# animation advance, charge debit or recovery cancellation on the same frame.
func step(dt: float) -> bool:
	if not _intro: return false
	if not is_instance_valid(_who) or _who.dead or _who.hits != _hits or _who.bound > 0. or not _arena.body.grounded or not _arena._clear_to(_who):
		_arena.interrupt_sequence("lost web")
		return true
	var release := _length-.10
	if kind == CIRCLE: release = _length*.85
	if kind == SHOULDER: release = _length*(48./72. if _second else .78)
	_arena.body.hero.player.advance(dt)
	_clock += dt
	_arena._brake(dt)
	if _clock < TAUT: return true
	if not attached and not _catch():
		_arena.interrupt_sequence("missed web")
		return true
	var t := smoothstep(.82 if _second else TAUT,release,_clock)
	if _who.gripping: _who.actor.advance(dt)
	if not _travel(t) or _arena._ray(_arena._joint("LeftHand"),_who.chest()) or (_second and _arena._ray(_arena._joint("RightHand"),_who.chest())):
		_arena.interrupt_sequence("blocked web")
		return true
	if throwing and _clock >= release:
		_intro = false
		attached = false
		_silk.clear_visual()
		_who.gripping = false
		var dir := (_point(1.)-_point(.98)).slide(Vector3.UP).normalized()
		impulse = dir*10.+Vector3.UP*3.
		_arena.age = _clock
		_arena.duration = _length
		_arena._land(_who,1,_who.chest())
	elif not throwing and _clock >= _length:
		_intro = false
		_who.gripping = false
		_arena._face(_who)
		_arena.lunge_left = .55
		Moves.play(_arena.body.hero,_arena.move,_arena.mirrored,_arena.forward,true,_arena.rate)
		_arena.previous_tip = _arena._joint(_arena.limb)
	return true

func contact(who: Node) -> void:
	if who == _who and kind in [PASS,OUTSIDE] and not who.dead:
		behind = who
		_expires = _arena.combat_time+1.15
	attached = false
	if _silk: _silk.clear_visual()
	if _second: _second.clear_visual()

func draw() -> void:
	if not _silk or not is_instance_valid(_who) or not _intro and not attached: return
	_draw_line(_silk,true)
	if _second: _draw_line(_second,false)

func _draw_line(silk: Node,left: bool) -> void:
	var wrist: Vector3 = _arena.body.hero.wrist_position(left)
	var end: Vector3 = _who.chest()
	var tip := wrist.lerp(end,smoothstep(0.,.08,_clock))
	var slack := (1.-smoothstep(.06,TAUT,_clock))*minf(.44,wrist.distance_to(tip)*.35)
	if slack <= .001:
		silk.prepare_surface(wrist,tip)
		return
	var points := PackedVector3Array()
	for i in silk.PARTICLE_COUNT:
		var t: float = i/float(silk.PARTICLE_COUNT-1)
		points.append(wrist.lerp(tip,t)+Vector3.DOWN*slack*4.*t*(1.-t))
	silk.draw_curve(points)
