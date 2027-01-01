extends RefCounted
## A reviewed clip owns its casts. Only the attack controller awards contact.
## Cast, attachment and release are source seconds. Reel speed is in world m/s.
const Hitbox = preload("res://combat/hitbox.gd")
const Target = preload("res://combat/target.gd")
const Spacing = preload("res://combat/body_spacing.gd")
const Roof = preload("res://combat/training_roof.gd")

# Keep capsule clearance and manual T's hold distance separate.
const REACH := .83

var strand_index := 0
var connected := false
var _arena: Node
var _who: Node
var _heavy := false
var _web := []
var _lines := {}
var _age := 0.
var _end := 0.
var _approach := Vector3.ZERO

# Keep moving while the wrist casts. Reserve room for the pull and
# the foot sweep even when the player arrives faster than the clip.
func carry_swing(travel: Vector3) -> void:
	var gap: Vector3 = (_who.global_position-_arena.body.global_position).slide(Vector3.UP)
	var speed := minf(travel.length(),maxf(0.,gap.length()-REACH)*.55/_web[0][1])
	_approach = travel.normalized().lerp(gap.normalized(),.65).normalized()*speed

func begin(arena: Node, who: Node, web: Array) -> bool:
	clear()
	if web.is_empty(): return true
	_arena = arena
	_who = who
	_web = web
	if not is_instance_valid(who): return _break()
	_heavy = who.heavy
	if not _valid() or not arena._clear_to(who): return _break()
	for cue in web:
		if not _free_hand(cue[3]): return _break()
		_end = maxf(_end,cue[2])
	return true

func finished() -> bool:
	return not _web.is_empty() and _age >= _end

# A bridge resets the source clock. Keep the original bone and patch
# and let the next clip set its own reel and release.
func carry(web: Array) -> bool:
	if not _valid() or _lines.size() != web.size(): return _break()
	_age = 0.
	_end = 0.
	_web = web
	for cue in web:
		var line: Dictionary = _lines.get(cue[3],{})
		if not line or line.part < 0 or not _free_hand(cue[3]): return _break()
		line.cue = cue
		line.carried = true
		_end = maxf(_end,cue[2])
	return true

func _valid() -> bool:
	return is_instance_valid(_who) and _who in _arena.targets and not _who.dead \
		and not _who.pulled and not _who.gripping and _who.bound <= 0. and _who.heavy == _heavy \
		and _who.state != "lie" and not (_who.downed() and _who.is_on_floor() and _who.velocity.y <= 0.) \
		and _who.global_position.distance_to(_arena.body.global_position) <= _arena.LINE_RANGE

func _free_hand(left: bool) -> bool:
	var body = _arena.body
	if not body.anchor.is_empty() and body.hero.web_left == left: return false
	if _arena.web in [_arena.Web.FLYING,_arena.Web.LINE,_arena.Web.PULLING] and _arena.cast_left == left: return false
	return body.hero.bone("LeftHand" if left else "RightHand") >= 0

func _wrist(left: bool) -> Vector3:
	var body = _arena.body
	return body.hero.wrist_position(left)+(body.global_position-body.hero.global_position)

func _cast(cue: Array) -> Dictionary:
	var left: bool = cue[3]
	var start := _wrist(left)
	# Offset the two aim points on a double cast. The real capsule struck,
	# including a guarding arm, determines the ultimate attachment.
	var goal: Vector3 = _who.chest()+_who.global_basis.x*(.075 if left else -.075)
	var index := 0
	for existing in _lines.values():
		if existing.index == 0: index = 1
	var silk = _arena._auto_strand(strand_index+index)
	var patch: MeshInstance3D = silk.get_node_or_null("ReviewPatch")
	if not patch:
		patch = Target.new_patch(true)
		patch.name = "ReviewPatch"
		patch.hide()
		silk.add_child(patch)
	return {"cue":cue, "index":index, "silk":silk, "patch":patch, "start":start,
		"goal":goal, "tip":start, "part":-1, "pose":Transform3D.IDENTITY}

func _attachment(line: Dictionary) -> Transform3D:
	var rig: Skeleton3D = _who.rig
	var joint := rig.global_transform*rig.get_bone_global_pose(Hitbox.PARTS[line.part][0])
	return joint*line.pose

# Only a dedicated swing kick tracks a moving target in flight. Every
# slice still has to clear scenery, other people and the real hitbox.
func _fly(line: Dictionary, age: float) -> bool:
	var t := clampf(inverse_lerp(line.cue[0],line.cue[1],age),0.,1.)
	if _arena.body.combat_opening.kicking:
		line.goal = _who.chest()+_who.global_basis.x*(.075 if line.cue[3] else -.075)
	var tip: Vector3 = line.start.lerp(line.goal,t)
	if not _arena.squad.sight(line.tip,tip): return false
	var part := Hitbox.sweep(_who.rig,line.tip,tip,.055)
	var end := Hitbox.point if part >= 0 else tip
	for other in _arena.targets:
		if other != _who and not other.dead and Hitbox.sweep(other.rig,line.tip,end,.055) >= 0: return false
	line.tip = tip
	if part < 0: return t < 1.
	line.part = part
	line.pose = _who.patch_pose(part,end,line.goal-line.start,0.)
	return true

func step(arena: Node, age: float, dt: float, keep_last := false) -> bool:
	if _web.is_empty() or _age >= _end: return true
	if arena != _arena or not _valid(): return _break()
	var driver: Array = []
	if not arena._clear_to(_who): return _break()
	if not _approach.is_zero_approx() and age > _age:
		var attach: float = _web[0][1]
		var elapsed := dt*(minf(age,attach)-_age)/(age-_age)
		if not _move_clear(arena.body,_approach*elapsed,false): return _break()
		arena._face(_who)
		if age >= attach: _approach = Vector3.ZERO
	for cue in _web:
		if age < cue[0] or _age >= cue[2]: continue
		var left: bool = cue[3]
		if not _free_hand(left): return _break()
		if not _lines.has(left): _lines[left] = _cast(cue)
		var line: Dictionary = _lines[left]
		if line.part < 0 and not _fly(line,age): return _break()
		var end: Vector3 = _attachment(line).origin if line.part >= 0 else line.tip
		if not arena.squad.sight(_wrist(left),end): return _break()
		if age >= cue[1]:
			connected = true
			# Paired wrists draw independently, with just one reel per tick.
			if cue[4] != "shot" and driver.is_empty(): driver = cue
		if age >= cue[2] and not (keep_last and cue[2] == _end): _release(left)
	if not driver.is_empty() and age > _age and dt > 0.:
		var start := maxf(driver[1],_age)
		var finish := minf(driver[2],age)
		var elapsed := dt*(finish-start)/(age-_age)
		if not _reel(driver,start,finish,elapsed): return _break()
	_age = age
	return true

func _reel(cue: Array, start: float, finish: float, dt: float) -> bool:
	var body: CharacterBody3D = _arena.body
	var pulling: bool = cue[4] == "pull" and not _heavy
	var mover: CharacterBody3D = _who if pulling else body
	var anchor: CharacterBody3D = body if pulling else _who
	var from := mover.global_position
	var offset := from-anchor.global_position
	var flat := offset.slide(Vector3.UP)
	# The mechanical claws meet the torso farther out than a fist.
	var reach := 1. if _arena.get("move") == "I12" else REACH
	var target := flat.normalized()*minf(flat.length(),reach)
	# On the deck the two capsules rest at slightly different heights.
	# A horizontal reel must not push the lighter capsule into the floor.
	if pulling and body.grounded and _who.is_on_floor(): target.y = offset.y
	var phase := inverse_lerp(cue[1],cue[2],finish)
	var tension := smoothstep(0.,.18,phase)
	var speed: float = _arena.REEL_SPEED*tension
	if body.combat_opening.kicking:
		# Close the remaining gap on the strike clock. The lifted arc ends
		# before contact so neither a fast entry nor a jump sails overhead.
		var due: float = cue[2]-.04
		var portion := clampf((finish-start)/maxf(.001,due-start),0.,1.)
		var gap := .69 if _arena.move == "H16" else REACH
		target = flat.lerp(flat.normalized()*gap,portion)
		var progress := clampf(inverse_lerp(cue[1],due,finish),0.,1.)
		var before := clampf(inverse_lerp(cue[1],due,start),0.,1.)
		var lift := .85 if cue[4] == "swing" else .45
		target.y = (offset.y-lift*sin(PI*before))*(1.-portion)+lift*sin(PI*progress)
		speed = 100.
	elif cue[4] == "swing":
		# Keep a tangential component around the moving anchor. The crest
		# clears a shoulder, then the line brings both roots back to level.
		var before := inverse_lerp(cue[1],cue[2],start)
		var turn := (smoothstep(0.,1.,phase)-smoothstep(0.,1.,before))*(1.15 if cue[3] else -1.15)
		var gap := .69 if _arena.get("move") == "H16" else REACH
		target = flat.rotated(Vector3.UP,turn).move_toward(Vector3.ZERO,minf(speed*dt,maxf(0.,flat.length()-gap)))
		target.y = .72*sin(PI*phase)
	var motion := (target-offset).limit_length(speed*dt)
	if flat.length() < Spacing.RADIUS+(.35 if _heavy else .31) and absf(offset.y+motion.y) < 1.4:
		if absf(offset.y+motion.y) < absf(offset.y): return false
	if not _move_clear(mover,motion,pulling): return false
	_arena._face(_who)
	return true

func _move_clear(mover: CharacterBody3D, motion: Vector3, pulling: bool) -> bool:
	if motion.length_squared() < .00000001: return true
	var from := mover.global_position
	if Roof.over_deck(from):
		var edge := from+motion+motion.slide(Vector3.UP).normalized()*.32
		if not Roof.over_deck(edge): return false
	if pulling:
		for other in _arena.targets:
			if other == mover or other.dead: continue
			if not Spacing.clip(from-other.global_position,motion,.68).is_equal_approx(motion): return false
	elif not Spacing.travel(_arena,from,motion).is_equal_approx(motion):
		return false
	var hit := mover.move_and_collide(motion)
	# The capsule's safe margin can stop a descent just above the deck.
	# Accept only a completed landing, never a ledge or a wall.
	if hit and (hit.get_normal().y < .9 or hit.get_remainder().length() > .002): return false
	return true

func draw() -> void:
	if _lines.is_empty(): return
	if not _valid():
		# Mark the target lost so the next step interrupts the attack,
		# even if the target recovers between render and physics ticks.
		_who = null
		connected = false
		for left in _lines.keys(): _release(left)
		return
	for left in _lines:
		var line: Dictionary = _lines[left]
		var wrist: Vector3 = _arena.body.hero.wrist_position(left)
		var tip: Vector3 = line.tip
		if line.part >= 0:
			var pose := _attachment(line)
			tip = pose.origin
			line.patch.global_transform = pose.scaled_local(Vector3.ONE*Target.patch_size(line.part)*.78)
		if not _arena.squad.sight(wrist,tip):
			line.patch.hide()
			line.silk.clear_visual()
			continue
		var carried: bool = line.get("carried",false)
		line.patch.visible = line.part >= 0 and (carried or _age >= line.cue[1])
		var slack := 0. if carried else 1.-smoothstep(line.cue[0],line.cue[1]+.035,_age)
		var bow := Vector3.UP*minf(.45,wrist.distance_to(tip)*.28)*slack
		var middle := wrist.lerp(tip,.5)+bow
		if slack > 0. and (not _arena.squad.sight(wrist,middle) or not _arena.squad.sight(middle,tip)):
			bow = Vector3.ZERO
		var points := PackedVector3Array()
		points.resize(line.silk.PARTICLE_COUNT)
		for i in points.size():
			var t := float(i)/(points.size()-1)
			points[i] = wrist.lerp(tip,t)+bow*(4.*t*(1.-t))
		line.silk.draw_curve(points)

func _release(left: bool) -> void:
	var line: Dictionary = _lines[left]
	if is_instance_valid(line.silk):
		line.silk.clear_visual()
		line.patch.hide()
	_lines.erase(left)

func _break() -> bool:
	clear()
	return false

func clear() -> void:
	for left in _lines.keys(): _release(left)
	_approach = Vector3.ZERO
	connected = false
	_arena = null
	_who = null
	_web = []
	_age = 0.
	_end = 0.

# A paired volley consumes a single beat. An earlier successful cast
# cannot authorize damage for this one.
func attached_at(at: float) -> bool:
	for line in _lines.values():
		if line.part >= 0 and is_equal_approx(line.cue[1],at) and _age >= line.cue[1]: return true
	return false
