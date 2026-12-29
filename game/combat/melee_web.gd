extends RefCounted
## Short-lived physical lines owned by one striking animation. T, traversal and
## Barrage each keep their own rig, hit state and lifetime.
const Hitbox = preload("res://combat/hitbox.gd")
const Moves = preload("res://combat/moves.gd")
const Target = preload("res://combat/target.gd")
const ZIP := "Chest zip punch"
const KICK := "Reel kick"
const TRIP := "Web trip"
const PENDULUM := "Pendulum kick"
const INTERRUPT := "Wrist interrupt"
const PAIR := "Double pull"
const DRAG := "Launch and drag"
const ORBIT := "Orbit strike"
const WALL := "Wall restraint"
const TWIN := "Twin-line drive"
const RANGE := 12.
const SEPARATION := 1.25
const ARC := 2.85
const WRIST_HEIGHT := .32
const RETRACT := .14

var kind: String:
	get: return _kind
var target: Node:
	get: return _target
var attached: bool:
	get: return _attached
var released: bool:
	get: return _released
var waiting: bool:
	get: return _waiting

var _kind := ""
var _arena: Node
var _target: Node
var _other: Node
var _body: CharacterBody3D
var _lines := []
var _patches: Array[MeshInstance3D] = []
var _retract := 0.
var _attached := false
var _released := false
var _waiting := false
var _time := 0.
var _distance := 0.
var _long := false
var _action := 0
var _pivot := Vector3.ZERO
var _swing := false
var _wall := {}
var _direction := Vector3.ZERO
var _radial := Vector3.ZERO
var _angle := 0.
var _side := 1.
var _windup := ""
var _landed := false
var _paired := false
var _slot := 0
var _plain := 0
var _owed := 0
var _random := RandomNumberGenerator.new()
var _manual_route := false

static func _available(arena: Node, left: bool) -> bool:
	var body = arena.body
	if not body.anchor.is_empty() and body.hero.web_left == left: return false
	if arena.web in [arena.Web.LINE,arena.Web.PULLING,arena.Web.FLYING] and arena.cast_left == left: return false
	var label := "LeftHand" if left else "RightHand"
	return body.hero.bone(label) >= 0 and body.hero.wrist_position(left).y-body.hero.global_position.y > WRIST_HEIGHT

static func _valid(arena: Node, who: Node) -> bool:
	return is_instance_valid(who) and who in arena.targets and not who.dead and not who.pulled and who.bound <= 0. \
		and who.global_position.distance_squared_to(arena.body.global_position) <= RANGE*RANGE

static func distant(arena: Node) -> Node:
	if not arena.body.grounded or not (_available(arena,true) or _available(arena,false)): return null
	# The over-shoulder reticle can miss a body directly in the strike lane,
	# particularly as the camera eases back after a previous attack. Preserve
	# precise T aim, but allow R to use the same forward intent as a lunge.
	var best: Node
	var score := INF
	var reach := 3.4 if arena.easy else 2.8
	for who in arena.targets:
		if not _valid(arena,who) or who.downed(): continue
		var to: Vector3 = who.global_position-arena.body.global_position
		if absf(to.y) > .85 or to.slide(Vector3.UP).length() <= reach: continue
		var along: float = to.dot(arena.queued_aim)
		if along < .86*to.length(): continue
		var lateral: float = to.slide(Vector3.UP).cross(arena.queued_aim).length()
		if who != arena.focus:
			if lateral > .55+along*(.15 if arena.easy else .10): continue
			var view: Vector3 = -arena.body.camera.global_basis.z
			if absf(view.y) > .52: continue
		if not arena._clear_to(who): continue
		if who == arena.focus: return who
		var cost := lateral+along*.06
		if cost < score:
			best = who
			score = cost
	return best

static func moving(who: Node) -> bool:
	return not who.downed() and who.velocity.slide(Vector3.UP).length_squared() > .75*.75

static func _attacking(who: Node) -> String:
	if who.get("armed") and who.get("gun") in ["raise","aim","lock"]: return "rifle"
	var strike = who.get("strike")
	if not strike or who.struck_player: return ""
	var row: Array = who.STRIKES[strike]
	if who.strike_age >= row[0] or row[1] not in [-1,6,8,9]: return ""
	return strike

func choose(move: String, options: Array) -> String:
	var foot := Moves.limb_of(move,false).ends_with("Foot")
	for option in options:
		if option in [KICK,TRIP,PENDULUM] and not foot: continue
		if option == ZIP and foot: continue
		if option == TWIN and Moves.hit_count(move) != 1: continue
		return option
	return ""

# Only committed R-led starts draw. Put one plain turn at a random position
# in each five, keeping the very first tap eligible. A blocked opportunity
# remains due until a real wrist release, including across cancellations.
func start(arena: Node, on_line: bool) -> void:
	if not arena.sequence.automatic: _manual_route = false
	if on_line or arena.manual_branch or arena.web == arena.Web.PULLING: _manual_route = true
	if _manual_route or arena.place in ["finish","counter"]: return
	if _slot%5 == 0: _plain = _random.randi_range(1 if _slot == 0 else 0,4)
	if _slot%5 != _plain: _owed = mini(2,_owed+1)
	_slot += 1
	var who: Node = arena.victim
	if not _valid(arena,who): return
	var delta: Vector3 = who.global_position-arena.body.global_position
	var far: bool = arena.body.grounded and delta.slide(Vector3.UP).length() > (3.4 if arena.easy else 2.8)
	var sweep: bool = arena.move in ["Sweep","Leg sweep"] and moving(who)
	var dragging: bool = who.downed() and not who.is_on_floor() and who.global_position.y > who.home.y+.3 and arena.queued_direction == KEY_S
	if far:
		arena.lunge_left = 0.
		begin(ZIP,arena,who)
		return
	if arena.move == "Silk hook" and not _attacking(who) and begin(ZIP,arena,who): return
	if arena.move == "Web vault" and (begin(PENDULUM,arena,who) or begin(KICK,arena,who)): return
	if not _owed and not sweep and not dragging: return
	var options := []
	var other: Node
	if _attacking(who): options.append(INTERRUPT)
	if sweep: options.append(TRIP)
	if dragging: options.append(DRAG)
	if arena.place == "side" and arena.body.grounded: options.append(ORBIT)
	if arena.limb.ends_with("Foot") and (not arena.body.grounded or delta.length() > 1.6):
		options.append(PENDULUM)
	if arena.level >= 2 and arena.body.grounded:
		if not who.downed(): options.append(WALL)
		for candidate in arena.targets:
			if candidate == who or not _valid(arena,candidate) or candidate.downed(): continue
			if candidate.global_position.distance_to(who.global_position) > 3.8 or not arena._clear_to(candidate): continue
			other = candidate
			options.append(PAIR)
			break
		options.append(TWIN)
	options.append_array([KICK,ZIP])
	while not options.is_empty():
		var option := choose(arena.move,options)
		if not option: break
		if begin(option,arena,who,other if option == PAIR else null): return
		options.erase(option)

func clear() -> void:
	for line in _lines:
		line.silk.clear_visual()
		line.patch.hide()
	_lines.clear()
	_retract = 0.
	_kind = ""
	_arena = null
	_target = null
	_other = null
	_body = null
	_waiting = false
	_attached = false
	_released = false
	_landed = false
	_paired = false
	_time = 0.
	_distance = 0.
	_angle = 0.

func begin(technique: String, arena: Node, who: Node, other: Node = null) -> bool:
	clear()
	if arena.manual_branch or arena.web == arena.Web.PULLING: return false
	if not _valid(arena,who) or who == arena.tether or not arena._clear_to(who): return false
	var left: bool = arena.limb != "LeftHand"
	if not _available(arena,left): left = not left
	if not _available(arena,left): return false
	if technique in [TWIN,PAIR] and not _available(arena,not left): return false
	var body: CharacterBody3D = arena.body
	var offset: Vector3 = who.global_position-body.global_position
	var flat := offset.slide(Vector3.UP)
	_direction = flat.normalized()
	_long = flat.length() > (3.4 if arena.easy else 2.8) and body.grounded
	if _long and (technique != ZIP or distant(arena) != who): return false
	match technique:
		TRIP:
			if not moving(who): return false
		INTERRUPT:
			_windup = _attacking(who)
			if not _windup: return false
		TWIN:
			if arena.level < 2 or (arena.move and Moves.hit_count(arena.move) != 1): return false
		PAIR:
			if not _valid(arena,other) or other == who or other == arena.tether or not arena._clear_to(other): return false
			var gap: Vector3 = other.global_position-who.global_position
			if gap.length() > 3.8 or gap.length() <= .62 or absf(gap.y) > .6 or not arena.squad.sight(who.chest(),other.chest()): return false
		DRAG:
			if not who.downed() or who.is_on_floor() or who.global_position.y <= who.home.y+.3: return false
		WALL:
			_wall = arena._ray(who.chest(),who.chest()+_direction*1.25)
			if not _wall or absf(_wall.normal.y) >= .3 or _wall.normal.dot(_direction) > -.6: return false
		ORBIT:
			if who.downed() or not body.grounded or flat.length() < .95 or flat.length() > 2.2: return false
			_radial = -flat
			_side = -1. if arena.swing_side else 1.
			var pose := body.global_transform
			for index in range(1,9):
				var destination: Vector3 = who.global_position+_radial.rotated(Vector3.UP,_side*ARC*index/8.)
				destination.y = pose.origin.y
				if body.test_move(pose,destination-pose.origin) or not arena.squad.sight(destination+Vector3.UP,who.chest()): return false
				pose.origin = destination
		PENDULUM:
			_swing = not body.anchor.is_empty()
			var center: Vector3 = body.global_position+Vector3.UP
			if _swing:
				_pivot = body.anchor.point
			else:
				var roof: Dictionary = arena._ray(center,center+Vector3.UP*RANGE)
				if not roof: return false
				_pivot = roof.position
			if _pivot.y-center.y < 1.35 or not arena.squad.sight(center,_pivot.move_toward(center,.035)): return false
			_radial = center-_pivot
		ZIP,KICK: pass
		_: return false
	_arena = arena
	_body = body
	_kind = technique
	_target = who
	_other = other
	_action += 1
	_waiting = _long or technique == ORBIT
	for i in (2 if technique in [PAIR,TWIN] else 1):
		var hand := left if i == 0 else not left
		var partner: Node = other if i == 1 and other else who
		var part := _aim_part(partner,hand)
		var aim := _point(partner,part)
		if not _sight(_wrist(hand),aim):
			clear()
			return false
		var silk = arena._auto_strand(i)
		if i >= _patches.size():
			var patch := Target.new_patch(true)
			patch.hide()
			silk.add_child(patch)
			_patches.append(patch)
		_lines.append({"silk":silk,"patch":_patches[i],"left":hand,"who":partner,"part":part,"goal":aim,"tip":_wrist(hand),"caught":false})
	return true

func _wrist(left: bool) -> Vector3:
	return _body.hero.wrist_position(left) + (_body.global_position-_body.hero.global_position)

func _aim_part(who: Node, left: bool) -> int:
	if kind == TRIP:
		var from := _wrist(left)
		return 8 if from.distance_squared_to(_point(who,8)) < from.distance_squared_to(_point(who,10)) else 10
	if kind == INTERRUPT:
		if _windup == "rifle" or _windup == "Rifle butt":
			return 4 if _wrist(left).distance_squared_to(_point(who,4)) < _wrist(left).distance_squared_to(_point(who,6)) else 6
		return 4 if who.STRIKES[_windup][1] == 6 else 6
	return 2 if kind == TWIN and not left else 1

func _point(who: Node, part: int) -> Vector3:
	if kind == PENDULUM: return _pivot
	var ends := Hitbox.ends(who.rig,part)
	var weight := .90 if kind in [TRIP,INTERRUPT] else .5
	return who.rig.to_global(ends[0].lerp(ends[1],weight))

func _sight(from: Vector3, to: Vector3) -> bool:
	return _arena.squad.sight(from,to.move_toward(from,.035) if kind == PENDULUM else to)

# Fix the ray at release. Recheck the swept tip against every moving body
# and cover, then follow the actual joint that caught it.
func _fly(line: Dictionary, dt: float) -> bool:
	var from: Vector3 = line.tip
	var to := from.move_toward(line.goal,dt*_arena.WEB_SPEED)
	var closest := INF
	var end := to
	var met: Node
	var part := -1
	for who in _arena.targets:
		if who.dead: continue
		var index := Hitbox.sweep(who.rig,from,to,.045)
		if index < 0: continue
		var along := from.distance_squared_to(Hitbox.point)
		if along >= closest: continue
		closest = along
		end = Hitbox.point
		met = who
		part = index
	if not _sight(from,end): return false
	line.tip = to
	if met:
		if met != line.who or kind == PENDULUM: return false
		if kind in [TRIP,INTERRUPT] and part != line.part: return false
		line.part = part
		line.caught = true
		line.pose = met.patch_pose(part,end,to-from,0.)
	elif to == line.goal:
		if kind != PENDULUM: return false
		line.caught = true
	return _sight(_wrist(line.left),_point(line.who,line.part) if line.caught else to)

func step(dt: float) -> void:
	if not kind: return
	# On impact physics has let go. Only the short tail of silk remains.
	if _retract > 0.:
		_retract -= dt
		if _retract <= 0.: clear()
		return
	_time += dt
	if _time > 1.1 or not _valid(_arena,target) or not _arena._clear_to(target):
		clear()
		return
	if kind == WALL:
		var behind: Dictionary = _arena._ray(target.chest(),target.chest()+_direction*1.25)
		if not behind or behind.collider != _wall.collider or behind.normal.dot(_direction) > -.6:
			clear()
			return
	if kind == PENDULUM:
		if _swing:
			if _body.anchor.is_empty() or _body.anchor.point.distance_to(_pivot) > .35:
				clear()
				return
			_pivot = _body.anchor.point
		else:
			var support: Dictionary = _arena._ray(_pivot-Vector3.UP*.08,_pivot+Vector3.UP*.08)
			if not support:
				clear()
				return
	var ready := true
	for line in _lines:
		if not _valid(_arena,line.who) or line.who == _arena.tether or not _available(_arena,line.left):
			clear()
			return
		var aim := _point(line.who,line.part)
		# Aim the free arm using the suit's existing grip solver, then blend
		# back before the earliest contact sample, even on a quick Light.
		var fade := minf(.085,_arena.impact-.035)
		if _body.hero.has_method("align_grip") and _arena.age < fade and not _landed:
			var weight := 1.-smoothstep(.016,fade,_arena.age)
			_body.hero.align_grip(line.left,aim,.9,weight)
		if not _released:
			line.tip = _wrist(line.left)
			line.goal = aim
			if not _sight(line.tip,aim):
				clear()
				return
		elif line.caught and not _sight(_wrist(line.left),aim):
			clear()
			return
		if not line.caught and not _fly(line,dt):
			clear()
			return
		ready = ready and line.caught
	if not _released: _owed = maxi(0,_owed-1)
	_released = true
	if not ready: return
	if not _attached:
		_attached = true
		match kind:
			INTERRUPT:
				if _attacking(target) != _windup:
					clear()
					return
				if target.get("armed") and target.has_method("disarm"): target.disarm()
				target.stun(.35)
			TRIP:
				if not moving(target):
					clear()
					return
				target.stun(.28)
			DRAG:
				# A descending hand catch already owns the release impulse.
				if _arena.place != "intercept": _drag()
			PENDULUM: _radial = _body.global_position+Vector3.UP-_pivot
	match kind:
		ZIP,KICK,TWIN: _reel(dt)
		PAIR: _pair(dt)
		ORBIT: _orbit(dt)
		PENDULUM: _pendulum(dt)
		WALL:
			if _landed: _pin(dt)
		DRAG:
			if _landed and not _arena.air.grip: clear()
	if kind and not _waiting and not _landed and _arena.age > _arena.impact+.075: clear()

func _reel(dt: float) -> void:
	var delta: Vector3 = (target.global_position-_body.global_position).slide(Vector3.UP)
	if _long:
		if not _waiting: return
		var motion := delta.normalized()*minf(maxf(0.,delta.length()-SEPARATION),_arena.REEL_SPEED*dt)
		if _body.move_and_collide(motion):
			clear()
			return
		_arena._face(target)
		if delta.length()-motion.length() <= SEPARATION+.01:
			_waiting = false
			_arena.lunge_left = .65
			_arena.approach = delta.normalized()*_arena.REEL_SPEED
		return
	var drive: bool = target.heavy or kind == TWIN
	var speed := 20. if kind == TWIN else 4.
	var limit := .65 if kind == TWIN else (.36 if kind == KICK else .20)
	var travel := minf(limit-_distance,minf(speed*dt,delta.length()-.98))
	if travel <= .001: return
	var motion := delta.normalized()*travel
	var hit: KinematicCollision3D = _body.move_and_collide(motion) if drive else target.move_and_collide(-motion)
	if hit:
		clear()
		return
	_distance += travel

func _pair(dt: float) -> void:
	if _paired: return
	var gap: Vector3 = (_other.global_position-target.global_position).slide(Vector3.UP)
	if not _arena.squad.sight(target.chest(),_other.chest()):
		clear()
		return
	var motion := gap.normalized()*clampf((gap.length()-.58)*.5,0.,12.*dt)
	if target.test_move(target.global_transform,motion) or _other.test_move(_other.global_transform,-motion):
		clear()
		return
	if target.move_and_collide(motion) or _other.move_and_collide(-motion):
		clear()
		return
	if (target.global_position-_other.global_position).slide(Vector3.UP).length() > .62: return
	var environment = _arena.get("environment")
	if environment and environment.has_method("pair_contact"):
		environment.pair_contact(target,_other,_action)
	# Keep both wrist strands until the impact or miss window. The bodies
	# have already met and must never be pulled a second time.
	_paired = true

func _orbit(dt: float) -> void:
	if not _waiting: return
	_angle = minf(ARC,_angle+dt*19./_radial.length())
	var point: Vector3 = target.global_position+_radial.rotated(Vector3.UP,_angle*_side)
	var motion := (point-_body.global_position).slide(Vector3.UP)
	if motion.length() > _arena.REEL_SPEED*dt or _body.move_and_collide(motion):
		clear()
		return
	_arena._face(target)
	_body.hero.rotation.y = atan2(_arena.forward.x,_arena.forward.z)
	if _angle >= ARC:
		_waiting = false
		_arena.lunge_left = 1.5

func _pendulum(dt: float) -> void:
	var axis := _radial.cross(_direction).normalized()
	var tangent := axis.cross(_radial).normalized()
	var speed := maxf(0.,_body.velocity.dot(tangent))
	var gap: Vector3 = (target.global_position-_pivot-_radial+Vector3.UP).slide(Vector3.UP)
	var travel := clampf(gap.dot(_direction)-1.05,0.,maxf(speed,16.)*dt)
	if travel <= .001: return
	var turn := travel/_radial.length()
	var next := _radial.rotated(axis,turn)
	# Traversal may already have carried a moving swing along this arc.
	# Supply only the remaining travel, never reel an overshoot backwards.
	var motion: Vector3 = _pivot+next-Vector3.UP-_body.global_position
	if motion.dot(tangent) < 0.:
		_radial = _body.global_position+Vector3.UP-_pivot
		return
	if _body.move_and_collide(motion):
		clear()
		return
	_body.velocity = _body.velocity.slide(_radial.normalized()).rotated(axis,turn)
	_radial = next
	if _body.grounded and motion.y > .001: _body.combat_rebound(_body.velocity)
	_arena._face(target)

func _drag() -> void:
	target.velocity.y = -10.
	if target.get("ground_bounce") != null: target.ground_bounce = true

func _pin(dt: float) -> void:
	var hit: KinematicCollision3D = target.move_and_collide(_direction*dt*10.)
	if not hit: return
	if hit.get_collider() == _wall.collider and hit.get_normal().dot(_direction) < -.6:
		target.restrain()
	clear()

func contact(who: Node) -> void:
	if _retract > 0.: return
	if attached and target == who and not who.dead:
		if kind == WALL or (kind == DRAG and _arena.place == "intercept"):
			_landed = true
			return
		if kind == PENDULUM:
			# Let traversal resume braking and steering as soon as the kick lands.
			clear()
			return
		# A genuine bounce may already have consumed the release. Never rearm it.
		if kind == DRAG and not target.is_on_floor():
			var pending = target.get("ground_bounce")
			if pending == null or pending: target.velocity.y = -10.
		_attached = false
		_retract = RETRACT
		return
	clear()

func draw() -> void:
	if not released: return
	var unwind := 1.-_retract/RETRACT if _retract > 0. else 0.
	for line in _lines:
		line.patch.hide()
		if not _available(_arena,line.left) or not _valid(_arena,line.who):
			line.silk.clear_visual()
			continue
		var end: Vector3 = _point(line.who,line.part) if line.caught else line.tip
		var wrist: Vector3 = _body.hero.wrist_position(line.left)
		if not _sight(wrist,end):
			line.silk.clear_visual()
			continue
		if line.caught and kind != PENDULUM:
			var rig: Skeleton3D = line.who.rig
			var joint := rig.global_transform * rig.get_bone_global_pose(Hitbox.PARTS[line.part][0])
			var pose: Transform3D = joint * line.pose
			var spread := .76+.18*sin(PI*minf(1.,_time/.12))
			line.patch.global_transform = pose.scaled_local(Vector3.ONE*Target.patch_size(line.part)*spread)
			line.patch.transparency = smoothstep(.35,1.,unwind)
			line.patch.show()
			end = pose.origin
		_draw_cast(line,wrist,end,unwind)

# A little slack clears the shoulder before the line pulls tight. The
# endpoints stay on the animated wrist and the swept contact until release.
func _draw_cast(line: Dictionary, wrist: Vector3, end: Vector3, unwind: float) -> void:
	var tip := end.lerp(wrist,smoothstep(.25,1.,unwind))
	var right := _direction.cross(Vector3.UP)
	var out := (right*(-1. if line.left else 1.)+Vector3.UP*.55).normalized()
	var slack := 1.-smoothstep(.025,.125,_time)
	var bow := out * minf(.63,wrist.distance_to(tip)*1.15) * maxf(slack,sin(PI*unwind))
	if bow.length_squared() < .0001:
		line.silk.prepare_surface(wrist,tip)
		return
	var middle := wrist.lerp(tip,.5)+bow
	if not _sight(wrist,middle) or not _sight(middle,tip):
		line.silk.prepare_surface(wrist,tip)
		return
	var points := PackedVector3Array()
	points.resize(line.silk.PARTICLE_COUNT)
	for i in points.size():
		var f := float(i)/(points.size()-1)
		points[i] = wrist.lerp(tip,f)+bow*(4.*f*(1.-f))
	line.silk.draw_curve(points)
