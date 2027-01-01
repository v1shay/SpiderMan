extends RefCounted
## Two real opponents replace the authored scenery. Frames are from S12
## and S05 at 30 Hz. I19 ends with both lines taut, so its last turn
## closes on the two bodies. I23 throws one into the other after detaching.
const Hitbox = preload("res://combat/hitbox.gd")
const Target = preload("res://combat/target.gd")
const CUES := {
	"B13":{"left":[7,8], "right":[7,8], "lift":14, "release":90, "hit":90},
	"I19":{"left":[9,10], "right":[5,6], "lift":16, "release":56, "hit":56},
	"I23":{"left":[8,10], "right":[13,15], "lift":21, "release":25, "hit":38},
}
const REACH := 7.5
const COLLISION_DAMAGE := 14
var _arena: Node
var _id := ""
var _cue: Dictionary
var _pair := []
var _hits := []
var _held := [false,false]
var _lines := []
var _starts := []
var _positions := []
var _origin := Vector3.ZERO
var _forward := Vector3.ZERO
var _angle := 0.
var _frame := 0.
var _done := false

func clear() -> void:
	_drop_lines()
	for i in _pair.size():
		var who = _pair[i]
		if _held[i] and is_instance_valid(who) and who.gripping and who.hits == _hits[i]:
			who.gripping = false
			who.clock = minf(who.clock,.12)
			who.actor.speed_scale = who.Reactions.RATE
		_held[i] = false
	_pair.clear()
	_hits.clear()
	_starts.clear()
	_positions.clear()
	_arena = null
	_id = ""
	_frame = 0.
	_done = false

func _fail() -> bool:
	clear()
	return false

func _drop_lines() -> void:
	for line in _lines:
		if is_instance_valid(line.silk):
			line.silk.clear_visual()
			line.patch.hide()
	_lines.clear()

func _available(arena: Node, who: Node, held: bool) -> bool:
	if not is_instance_valid(who) or who not in arena.targets or who.dead or who.heavy or who.bound > 0.:
		return false
	if not who.is_visible_in_tree() or who.pulled or who.gripping != held or who.ground_bounce: return false
	if who.downed() and not (_id == "I19" and who.state == "fall" and not who.is_on_floor()
			and who.global_position.y > who.home.y+.3): return false
	return who.global_position.distance_squared_to(arena.body.global_position) <= REACH*REACH

func _hands_free(arena: Node) -> bool:
	return arena.body.anchor.is_empty() and arena.web not in [arena.Web.FLYING, arena.Web.LINE, arena.Web.PULLING] \
		and arena.body.hero.bone("LeftHand") >= 0 and arena.body.hero.bone("RightHand") >= 0

func can_start(arena: Node, who: Node, id: String) -> bool:
	if _arena: return false
	return _choose(arena,who,id) != null

func _choose(arena: Node, who: Node, id: String) -> Node:
	if not CUES.has(id) or not _hands_free(arena) or (id == "I19" and arena.body.grounded): return null
	_id = id
	_cue = CUES[id]
	if not _available(arena,who,false) or not arena._clear_to(who) or not who.has_grip_space(): return null
	for other in arena.targets:
		if other == who or not _available(arena,other,false): continue
		if id == "B13" and arena.finish.second and arena.finish.second != other: continue
		if not arena._clear_to(other) or not other.has_grip_space(): continue
		if _layout(arena,who,other) and _room(arena,who,other): return other
	return null

func begin(arena: Node, who: Node, id: String) -> bool:
	clear()
	var other := _choose(arena,who,id)
	if not other: return false
	_arena = arena
	_pair = [who,other]
	_hits = [who.hits,other.hits]
	_positions = _starts.duplicate()
	# Allocate in order. I19 shoots from the right wrist first.
	for i in 2:
		var left := i == 0
		var times: Array = _cue.left if left else _cue.right
		var silk = arena._auto_strand(i)
		var patch: MeshInstance3D = silk.get_node_or_null("ReviewPatch")
		if not patch:
			patch = Target.new_patch(true)
			patch.name = "ReviewPatch"
			patch.hide()
			silk.add_child(patch)
		_lines.append({"silk":silk, "patch":patch, "left":left, "cast":times[0],
			"attach":times[1], "target":1 if id == "I23" else i, "part":-1, "pose":Transform3D.IDENTITY,
			"start":Vector3.INF, "goal":Vector3.INF, "tip":Vector3.INF})
	return true

func _layout(arena: Node, who: Node, other: Node) -> bool:
	_origin = arena.body.global_position
	_starts = [who.global_position,other.global_position]
	var a: Vector3 = (_starts[0]-_origin).slide(Vector3.UP)
	var b: Vector3 = (_starts[1]-_origin).slide(Vector3.UP)
	if minf(a.length(),b.length()) < .62 or a.distance_to(b) < .62: return false
	_forward = a.normalized()
	_angle = a.signed_angle_to(b,Vector3.UP)
	return true

func _lane(arena: Node, who: Node, other: Node, from: Vector3, to: Vector3) -> bool:
	# Henry bodies don't have a city collision layer. Block a third person
	# in the path explicitly instead of passing the held body through them.
	var player: Vector3 = arena.body.global_position
	var lane := Geometry3D.get_closest_points_between_segments(from,to,player-Vector3.UP*1.14,player+Vector3.UP*1.14)
	if lane[0].distance_to(lane[1]) < .61: return false
	for actor in arena.targets:
		if actor == who or actor == other or actor.dead: continue
		var foot: Vector3 = actor.global_position
		var pair := Geometry3D.get_closest_points_between_segments(from,to,foot-Vector3.UP*1.14,foot+Vector3.UP*1.14)
		if pair[0].distance_to(pair[1]) < (.66 if actor.heavy else .62): return false
	return true

# Sweep the same paths used at runtime, including overhead clearance and
# support at the edge of the deck. Repeat after the casts in case they moved.
func _room(arena: Node, who: Node, other: Node) -> bool:
	for i in range(1 if _id == "I23" else 0,2):
		var actor: CharacterBody3D = who if i == 0 else other
		var pose := actor.global_transform
		for f in range(_cue.lift+1,_cue.hit+1):
			var at := _point(i,f)
			if not _lane(arena,who,other,pose.origin,at) or actor.test_move(pose,at-pose.origin): return false
			if (f % 3 == 0 or f == _cue.hit) and not actor.has_grip_space(at-actor.global_position): return false
			pose.origin = at
	return true

func _point(i: int, f: float) -> Vector3:
	var start: Vector3 = _starts[i]
	if f <= _cue.lift: return start
	var offset := (start-_origin).slide(Vector3.UP)
	if _id == "I23":
		# Aim at the other opponent's position at release. The detached
		# projectile cannot change course if the intended victim dodges.
		var t := inverse_lerp(_cue.lift,_cue.hit,f)
		var target: Vector3 = _starts[0]-_origin
		# Offset the shoulders at contact. Stagger ends in a low crouch,
		# so raise the thrown trunk to meet the standing guard.
		target += (start-_starts[0]).slide(Vector3.UP).normalized()*.32
		var end := _forward.signed_angle_to(target.slide(Vector3.UP),Vector3.UP)
		var angle := lerp_angle(_angle,end,t)
		var reach := lerpf(offset.length(),target.slide(Vector3.UP).length(),t)
		var arc := _forward.rotated(Vector3.UP,angle)*reach
		arc.y = lerpf(start.y,_starts[0].y+.5,t)-_origin.y+1.65*sin(PI*t)
		return _origin+arc
	# Split the two lines to opposite sides, turn them together, then
	# pull inward on the last downswing. Keep the hero out of both sweeps.
	var air := _id == "I19"
	var split := 22. if air else 26.
	var gather := 50. if air else 84.
	var out := smoothstep(_cue.lift,split,f)
	var turn := clampf(inverse_lerp(split,gather,f),0.,1.)
	var close := smoothstep(gather,_cue.hit,f)
	var direction := -1. if _angle < 0. else 1.
	var side := -1. if i == 0 else 1.
	var angle := lerpf(0. if i == 0 else absf(_angle),side*PI*.5,out)
	var spin := TAU*turn*(2. if air else 3.)
	angle += spin - side*1.44*close
	var radius := lerpf(offset.length(),1.5,out)
	# In S05 the left line crests first (f24). S12 takes both lines
	# overhead together on frames 84–88, then snaps them downward.
	var height := .8-side*.55*sin(spin) if air else 1.3+side*.55*sin(spin)
	if not air: height += .9*smoothstep(80.,87.,f)
	var at := _origin+_forward.rotated(Vector3.UP,angle*direction)*radius
	var drop := close if air else smoothstep(87.,90.,f)
	at.y = lerpf(start.y,_origin.y+lerpf(height,.20,drop),out)
	return at

func _wrist(left: bool) -> Vector3:
	var hero = _arena.body.hero
	return hero.wrist_position(left)+(_arena.body.global_position-hero.global_position)

func _attachment(line: Dictionary) -> Transform3D:
	var rig: Skeleton3D = _pair[line.target].rig
	return rig.global_transform*rig.get_bone_global_pose(Hitbox.PARTS[line.part][0])*line.pose

func _cast(line: Dictionary) -> bool:
	if _frame < line.cast: return true
	var who = _pair[line.target]
	var wrist := _wrist(line.left)
	if not line.start.is_finite():
		line.start = wrist
		line.tip = wrist
		line.goal = who.chest()
	if line.part < 0:
		var t := clampf(inverse_lerp(line.cast,line.attach,_frame),0.,1.)
		var tip: Vector3 = line.start.lerp(line.goal,t)
		if _arena._ray(line.tip,tip): return false
		var part := Hitbox.sweep(who.rig,line.tip,tip,.055)
		var end := Hitbox.point if part >= 0 else tip
		for other in _arena.targets:
			if other != who and not other.dead and Hitbox.sweep(other.rig,line.tip,end,.055) >= 0: return false
		line.tip = tip
		if part < 0: return t < 1.
		line.part = part
		line.pose = who.patch_pose(part,end,line.goal-line.start,0.)
	if _arena._ray(wrist,_attachment(line).origin): return false
	if _frame >= line.attach and not _held[line.target]:
		who.stun(1.)
		who.gripping = true
		who.air_hold = 0.
		_held[line.target] = true
		_positions[line.target] = who.global_position
	return true

func _travel(dt: float) -> bool:
	for i in 2:
		if not _held[i]: continue
		var actor: CharacterBody3D = _pair[i]
		actor.actor.advance(dt)
		if _frame <= _cue.lift: continue
		var next := _point(i,minf(_frame,_cue.hit))
		var motion := next-actor.global_position
		if not _lane(_arena,_pair[0],_pair[1],actor.global_position,next): return false
		if not actor.has_grip_space(motion) or actor.test_move(actor.global_transform,motion): return false
		_positions[i] = next
	if _frame > _cue.lift:
		for i in 2:
			if not _held[i]: continue
			var actor: CharacterBody3D = _pair[i]
			if actor.move_and_collide(_positions[i]-actor.global_position): return false
	return true

func step(arena: Node, age: float, dt: float) -> bool:
	if arena != _arena: return _fail()
	if _done: return true
	if not _hands_free(arena) or (_id == "I19" and arena.body.grounded): return _fail()
	for i in 2:
		if not is_instance_valid(_pair[i]) or not _available(arena,_pair[i],_held[i]): return _fail()
		if _pair[i].hits != _hits[i]: return _fail()
		if _held[i] and _pair[i].global_position.distance_to(_positions[i]) > .02: return _fail()
	var previous := _frame
	_frame = age*30.
	for line in _lines:
		if not _cast(line): return _fail()
	if previous < _cue.lift and _frame >= _cue.lift:
		if not _layout(arena,_pair[0],_pair[1]) or not _room(arena,_pair[0],_pair[1]): return _fail()
		for i in 2:
			if not _held[i]: continue
			var actor: AnimationPlayer = _pair[i].actor
			actor.play("Stagger",.09)
			actor.speed_scale = actor.current_animation_length*_arena.rate*30./(_cue.hit-_cue.lift)
	if _id == "I23" and previous < _cue.release:
		_starts[0] = _pair[0].global_position
	if not _travel(dt): return _fail()
	for line in _lines:
		if line.part >= 0 and arena._ray(_wrist(line.left),_attachment(line).origin): return _fail()
	if _frame >= _cue.release: _drop_lines()
	if _frame < _cue.hit: return true
	return _impact()

func _impact() -> bool:
	var who = _pair[0]
	var other = _pair[1]
	# The two animated trunks must actually meet. A timer alone never
	# finishes a target or charges Focus. Land may reject a stale finish.
	if not _arena._clear_to(who) or not _arena._clear_to(other): return _fail()
	var part := Hitbox.sweep(other.rig,who.core(),who.chest(),.31)
	if part < 0 or _arena._ray(who.chest(),other.chest()): return _fail()
	var point := Hitbox.point
	_done = true
	_arena._land(who,1,who.chest())
	if who.hits == _hits[0]: return _fail()
	var away: Vector3 = (other.global_position-_origin).slide(Vector3.UP).normalized()
	other.hit(COLLISION_DAMAGE,away*6.,"down",Hitbox.PARTS[part][3],"Collision",0,false,point)
	_arena.chain += 1
	_arena.combo_left = _arena.LINK_TIME
	_arena.total += COLLISION_DAMAGE
	return true

func draw() -> void:
	for line in _lines:
		if not line.start.is_finite(): continue
		var who = _pair[line.target]
		line.patch.hide()
		if not is_instance_valid(who) or who.dead:
			line.silk.clear_visual()
			continue
		var wrist: Vector3 = _arena.body.hero.wrist_position(line.left)
		var end: Vector3 = line.tip
		if line.part >= 0:
			var pose := _attachment(line)
			end = pose.origin
			line.patch.global_transform = pose.scaled_local(Vector3.ONE*Target.patch_size(line.part)*.78)
		if _arena._ray(wrist,end):
			line.silk.clear_visual()
			continue
		line.patch.visible = line.part >= 0 and _frame >= line.attach
		line.silk.prepare_surface(wrist,end)
