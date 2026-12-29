extends RefCounted
## Support is sampled on the actual deck. A defeat can occur before the
## launch carries a body over the edge, so watch both active and beaten actors.
const TrainingRoof = preload("res://combat/training_roof.gd")
const ARREST := .30
const HANG := 5.
var arena
var entries := {}
var supported := {}

func owns(who: Node) -> bool:
	return entries.has(who)

func _floor_at(point: Vector3) -> Dictionary:
	var hit: Dictionary = arena._ray(point+Vector3.UP*.45,point-Vector3.UP*.60)
	return hit if hit and hit.normal.y > .7 else {}

func track(who: Node, feet: Vector3) -> void:
	if owns(who) or not who.visible: return
	if supported.has(who):
		var last: Vector3 = supported[who]
		if feet.distance_squared_to(last) < .0025: return
	var hit := _floor_at(feet)
	if hit: supported[who] = hit.position

func catch_fall(who: Node) -> bool:
	if owns(who) or not supported.has(who) or not who.visible: return false
	var lip: Vector3 = supported[who]
	var at: Vector3 = who.global_position
	if at.y > lip.y-.75 or who.velocity.y >= 0.: return false
	var outside := Vector3(at.x,lip.y,at.z)
	if outside.distance_to(lip) < .12 or _floor_at(outside) or not _floor_at(lip): return false
	# The raised deck also has internal edges. Check for a real landing
	# on the lower slab or in the recess, excluding the exterior shelf.
	var below: Dictionary = arena._ray(at,Vector3(at.x,50.65,at.z))
	if below and below.normal.y > .7 and TrainingRoof.over_deck(below.position): return false
	var out := (outside-lip).normalized()
	for i in 7:
		var probe := lip.lerp(outside,.5)
		if _floor_at(probe): lip = probe
		else: outside = probe
	var edge := lip+Vector3.UP*.06
	# The safety line must hang outside the wall, with real vertical space.
	var hang := edge+out*.68
	if not arena._ray(hang,hang-Vector3.UP*3.8).is_empty(): return false
	var drift: Vector3 = who.velocity.slide(Vector3.UP).limit_length(10.)
	arena.rescue_cast(at)
	var line = arena.rescue_strand()
	var wrist: Vector3 = arena.body.hero.wrist_position(arena.body.anchor.is_empty() and not arena.tether)
	entries[who] = {"edge":edge,"out":out,"at":at,"drift":drift,"time":0.,"line":line,"wrist":wrist}
	supported.erase(who)
	who.dead = true
	who.health = 0.
	who._drop_everything()
	who.release_pull()
	who.velocity = Vector3.ZERO
	who.collision_mask = 0
	who._enter("fall","Fall",INF)
	who.actor.speed_scale = .67
	return true

func step(dt: float) -> void:
	for who in entries.keys():
		var entry: Dictionary = entries[who]
		entry.time += dt
		var time: float = entry.time
		if time >= ARREST+HANG-.000001:
			_remove(who)
			continue
		var edge: Vector3 = entry.edge
		var out: Vector3 = entry.out
		var drift: Vector3 = entry.drift
		var swing := maxf(0.,time-ARREST)
		var motion := sin(swing*2.25)*exp(-swing*.65)
		var rest := edge+out*(1.05+.28*motion)+Vector3.DOWN*(3.25-.12*motion*motion)
		rest += drift.slide(out)*(.08*motion)
		var start: Vector3 = entry.at
		who.global_position = (start+drift*time).lerp(rest,smoothstep(0.,ARREST,time))
		if time >= ARREST and who.actor.speed_scale > 0.: who.actor.pause()
		if arena.move == "Safety" and time <= .12: entry.wrist = arena.body.hero.wrist_position(true)
		var source: Vector3 = entry.wrist.lerp(edge,smoothstep(.12,ARREST,time))
		var chest: Vector3 = who.chest()
		var tip := source.lerp(chest,smoothstep(0.,.07,time))
		entry.line.prepare_surface(source,tip.lerp(edge,smoothstep(HANG-.16,HANG,swing)))

func _remove(who: Node) -> void:
	var line = entries[who].line
	line.clear_visual()
	line.queue_free()
	who.hide()
	who.queue_free()
	entries.erase(who)

func clear() -> void:
	for who in entries.keys(): _remove(who)
	supported.clear()
