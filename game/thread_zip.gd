extends Node3D
const TrainingRoof = preload("res://combat/training_roof.gd")
## Bidirectional two-wrist zip. The capsule always owns movement, including at the exit.
const Sites = preload("res://thread_sites.gd")
const UP := Vector3.UP
const CLIPS = {
	"side": ["cmu_side_flip_90_08", 1.5, 2.055],
	"cast": ["individual_clips_braced_to_free_hang_9ad1ecce", .34, .69],
	"draw": ["individual_clips_swinging_2223b0ee", .25, .54],
	"twist": ["individual_clips_front_twist_flip_191f8a08", .47, 1.41],
	"pike": ["individual_clips_front_flip_232e1b7b", .54, 1.39],
	"tuck": ["venom/DodgeLeft", .10, .54],
	"wire": ["venom/WireAttack", .055, .71],
	"back": ["mixamo_swing_to_land_backflip_d0d498d3", .40, 1.31],
}
var actor
var sites: Array = []
var network := Sites.new()
var candidate := {}
var route := {}
var active := false
var trick := ""
var age := 0.0
var cooldown := 0.0
var next_scan := 0.0
var serial := 0
var lines: Array[WebRig3D] = []
var camera_mix := 0.0
var clip_phase := 0.0
var fire_at := 0.0
var approach := 0.0
var release := 0.0
var complete := 0.0
var last_trick := ""

var gardens=preload("res://gardens.gd").new()
var skyline := false
var vents := {}
var lift_count := 0
var lift_lock := 0.0

var opening_book={}
func build_skyline() -> void:
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://semantic/flight.json"))
	var contacts: Array = JSON.parse_string(FileAccess.get_file_as_string("res://semantic/pole_contacts.json"))
	opening_book=book
	for i in book.gates.size():
		var gate: Array = book.gates[i]
		var base := Vector3(gate[0],gate[1],gate[2])
		var pins := PackedVector3Array()
		for j in range(0,12,3):
			pins.append(Vector3(contacts[i][j],contacts[i][j+1],contacts[i][j+2]))
		var row := ["poles",base,Vector3(cos(gate[3]),0.,-sin(gate[3])),pins]
		sites.append(row)
		network.tiles.get_or_add(Sites.key(base),[]).append(row)
	for vent in book.vents:
		var top := Vector3(vent[0],vent[1],vent[2])
		if TrainingRoof.owns_vent(top): continue
		vents.get_or_add(Vector2i(floori(top.x/12.),floori(top.z/12.)),[]).append(top)

func updraft(dt:float) -> void:
	lift_lock=maxf(0.,lift_lock-dt)
	if lift_lock>0. or active or actor.grind.active or not actor.anchor.is_empty():return
	var p:Vector3=actor.global_position
	if TrainingRoof.over_deck(p): return
	var cell:=Vector2i(floori(p.x/12.),floori(p.z/12.))
	for x in range(-1,2):
		for z in range(-1,2):
			for top:Vector3 in vents.get(cell+Vector2i(x,z),[]):
				var offset:=p-top
				if offset.y<-.15 or offset.y>4.5 or offset.slide(UP).length_squared()>1.5625:continue
				if actor.test_move(actor.global_transform,UP*3.):continue
				actor._rail_depart()
				actor._air_from_swing=false
				actor.grounded=false
				actor._airtime=0.
				actor._air_jump_available=true
				actor._takeoff_time=.28
				actor._takeoff_clip="rise_open"
				actor._rise_clip="rise_reach"
				actor.velocity.y=maxf(actor.velocity.y,sqrt(2.*actor.G*maxf(8.,12.-offset.y)))
				actor.burst=.72
				actor.cue.emit("boost",.75)
				lift_lock=2.15
				lift_count+=1
				return

func enter_nyc():
	if skyline:return
	reset()
	skyline=true
	sites=[]
	network=Sites.new()
	build_skyline()
	gardens.install(self,actor.street.web_packs)
	for child in get_children():
		if child is Node3D and (not (child is WebRig3D) or not lines.has(child)):
			child.queue_free()
	if lines.is_empty():
		for i in 2:
			var line:WebRig3D=actor.make_strand(actor.web.display_material)
			line.set_physics_process(false)
			line.interpolate_visuals=false
			lines.append(line)

func setup(player, silk: StandardMaterial3D) -> void:
	actor = player
	top_level = true
	global_transform = Transform3D.IDENTITY
	if not player.street.full_city or player.street.city_art == null:
		return
	for i in 2:
		var line: WebRig3D = player.make_strand(silk)
		line.set_physics_process(false)
		line.interpolate_visuals = false
		lines.append(line)
	sites = network.build(self, player.street.web_packs)

func _physics_process(dt: float) -> void:
	if skyline:gardens.sync(actor.global_position)
	if not skyline and not sites.is_empty():
		network.sync(actor.global_position)
		network.spin(dt)

func reset() -> void:
	network.unlock(route)
	active = false
	candidate = {}
	route = {}
	camera_mix = 0.0
	cooldown = 0.0
	next_scan = 0.0
	for line in lines:
		line.clear_visual()

func prompt_point() -> Vector3:
	if active or cooldown > 0.0 or candidate.is_empty():
		return Vector3.INF
	return Vector3(candidate.front) + UP

func _find() -> Dictionary:
	var pos: Vector3 = actor.global_position
	var incoming: Vector3 = actor.velocity
	var aim: Vector3 = actor.look
	var best := INF
	var choice := {}
	if not skyline:network.sync(pos)
	var nearby=network.nearby(pos)
	if skyline:nearby.append_array(gardens.nearby(pos,2))
	if skyline:nearby.append_array(actor.street.skyline.grips.pairs)
	for site: Array in nearby:
		var offset: Vector3 = site[1] - pos
		var on_roof:bool=skyline and site[0]!="poles" and site[1].y>1.
		if offset.length_squared() > (108.0*108.0 if on_roof else 82.0*82.0):
			continue
		var axis: Vector3 = site[2]
		var along := axis * signf(axis.dot(offset))
		var shape: Vector4 = Vector4(1.,0.,3.65,2.) if site[0]=="poles" else Sites.profile(site)
		var side := along.cross(UP)
		var dist := offset.dot(along) - shape.x
		if dist < maxf(4.2, incoming.length() * .135) or dist > (92. if on_roof else 67.):
			continue
		var lateral := absf(offset.dot(side))
		var dy := offset.y + shape.w
		if lateral > minf(20.,dist*.72 + 1.) or dy > minf(31.,dist*1.42 + 1.) or dy < -minf(40.,dist*1.6 + 2.):
			continue
		if aim.dot(along) < .61 or incoming.dot(along) < -3.:
			continue
		var front: Vector3 = site[1] + UP * shape.w - along * shape.x
		var delta := front - pos
		var alignment := aim.dot(delta.slide(UP).normalized())
		if alignment < (.70 if on_roof else .76):
			continue
		var view := -actor.camera.global_basis.z as Vector3
		# An unmarked street gap should not steal a deliberately aimed landmark.
		if site[0]=="alley" and (view.dot(delta.normalized())<.87 or lateral>dist*.4):continue
		var score := 46.*(1.-view.dot(delta.normalized())) + lateral*.7 + absf(dy)*.17 + dist*.13
		if score >= best:
			continue
		var pins := PackedVector3Array()
		for sign_x in [-1.,1.]:
			var pin: Vector3 = front + side * shape.y * sign_x + UP*(shape.z-shape.w)
			if site[0]=="poles":
				var start_index:=0 if along.dot(axis)>0. else 2
				var socket:int=0 if (Vector3(site[3][start_index])-Vector3(site[1])).dot(side)*sign_x>0. else 1
				pin=site[3][start_index+socket]
			if site[0]=="jib":
				# Mast corner and the hook block are not symmetric about the lane.
				var is_mast: bool = side.dot(axis.cross(UP))*sign_x<0.
				var scale: float = site[3]
				var offset_x := -6.41 if is_mast else 7.2656
				var depth := .81 if is_mast else .18
				pin = site[1]+(axis.cross(UP)*offset_x+UP*16.16-along*depth)*scale
			pins.append(pin)
		var origin := pos + UP*1.24
		var clear := true
		for i in 2:
			var pin := pins[i]
			var hit: Dictionary = actor.street.hit(origin, pin)
			if skyline and hit and pin.distance_to(hit.position)<1.8:
				pins[i]=hit.position
				continue
			if hit and site[0]=="uplink" and pin.distance_to(hit.position)<2.2 and hit.collider.get_meta("semantic_id","")=="thread/uplink/%s" % site[1]:
				pins[i] = hit.position
				continue
			if hit and pin.distance_to(hit.position) > .62:
				clear = false
				break
		if not clear:
			continue
		# The pull supplies its own power. Low incoming speed should never
		# stretch the cast or leave the character hanging over the takeoff.
		var length_in := delta.length()
		var boost := clampf(42. + (length_in-14.)*.58,42.,78.)
		var pace := minf(96.,maxf(incoming.length()+4.,boost))
		var span := length_in/pace + .086*(1.-smoothstep(0.,40.,incoming.dot(along)))
		var min_span := .29 if site[0]=="turbine" else .16
		span = clampf(span,min_span,1.04)
		var thrust := delta.normalized()*minf(18.,length_in/span*.63)
		var carry := smoothstep(0.,24.,incoming.length())
		var lead := thrust.lerp(incoming.limit_length(pace),carry)*span/3.
		lead.y = clampf(lead.y, minf(0.,dy*.6), maxf(1.,dy*.65))
		# Keep the final curve horizontal so even steep entries clear the lintel.
		var runway := minf(dist*.49,span*pace/3.)
		var run := shape.x * 2. + 1.45
		var lift := clampf(pace*.27,9.5,17.)
		var plan := {"kind":site[0], "center":site[1], "axis":axis, "start":pos, "in_control":pos+lead, "front":front,
			"out_control":front-along*runway, "along":along, "pins":pins,
			"pace":pace, "span":span, "run":run, "lift":lift, "rise":maxf(6.,pace*.19)}
		plan.duration = span + (run+plan.rise)/pace
		# Finish the launch sooner in a tight alley. Validate the full
		# high-speed escape even if the following rise is shortened.
		if not _clear(plan):
			if plan.rise<=6.:continue
			plan.rise = 6.
			plan.duration = span + (run+plan.rise)/pace
			if not _clear(plan):continue
		if score < best:
			best = score
			choice = plan
	return choice

func _at(plan: Dictionary, time: float) -> Vector3:
	var entry: Vector3 = plan.front
	if time < plan.span:
		var start: Vector3 = plan.start
		return start.bezier_interpolate(plan.in_control, plan.out_control, entry, time/plan.span)
	var z: float = (time-plan.span)*plan.pace
	var ascent: float = maxf(0.,z-plan.run)/plan.rise
	return entry + plan.along*z + UP*(.5*plan.lift*plan.rise/plan.pace)*ascent*ascent

func _clear(plan: Dictionary) -> bool:
	var tx: Transform3D = actor.global_transform
	for k in range(1,10):
		var dest := _at(plan, plan.span*k/9.)
		if actor.test_move(tx,dest-tx.origin):
			return false
		tx.origin = dest
	for k in range(5):
		var dest := _at(plan,plan.span + (plan.run + plan.rise*k*.25)/plan.pace)
		if actor.test_move(tx,dest-tx.origin):
			return false
		tx.origin = dest
	# Reserve an airborne escape, including the first moments after control returns.
	return not actor.test_move(tx,plan.along*maxf(5.,plan.pace*.13) + UP*plan.lift*.13)

func _choose() -> String:
	var room: float = complete - release
	var options: Array
	match route.kind:
		"crane": options = ["back","twist","pike"]
		"poles","turbine","bridge","uplink","alley","crown","foundry": options = ["side","twist","pike"]
		"lattice","solar","relay","jib","marquee","cinema","atrium","clock": options = ["pike","tuck","wire"]
		_: options = ["wire","tuck"]
	if room < .30:
		options = ["wire","tuck"]
	var index := serial % options.size()
	if route.kind in ["turbine","bridge","uplink"] and room >= .30 and absf(actor._air_steer) > .3:
		index = 0
	if options[index] == last_trick and absf(actor._air_steer) <= .3:
		index = (index+1)%options.size()
	serial += 1
	last_trick = options[index]
	return last_trick

static func prepare_clip(hero, name_key: String) -> Animation:
	var key := "thread_" + name_key
	if hero.prepared.has_animation(key):
		return hero.prepared.get_animation(key)
	var source: Animation = hero.prepare_motion("preview/" + str(CLIPS[name_key][0]))
	if source == null:
		return null
	var clip := source.duplicate() as Animation
	clip.loop_mode = Animation.LOOP_NONE
	hero.prepared.add_animation(key, clip)
	return clip

func _motion(name_key: String, fraction: float) -> void:
	var hero = actor.hero
	var key := "thread_" + name_key
	var clip := prepare_clip(hero, name_key)
	if clip == null:
		hero.play_motion("rise_open")
		clip_phase = fraction
		return
	if hero.current != key:
		hero.play_motion(key,0.,true)
	var spec: Array = CLIPS[name_key]
	clip_phase = clampf(lerpf(spec[1], spec[2], clampf(fraction, 0.0, 1.0)) / clip.length, 0.0, 1.0)

func _start() -> void:
	route = candidate
	network.brake(route)
	network.track(route,0.)
	candidate = {}
	age = 0.
	active = true
	# Keep the movement clock intact. Compress all three beats together on
	# short entries so there is always a reach before the first visible silk.
	var span: float = route.span
	release = maxf(span * .65, span - .205)
	fire_at = minf(.205, release * .39)
	approach = fire_at + minf(.156, release * .29)
	complete = minf(route.duration,route.span+route.run/route.pace+.15)
	trick = _choose()
	actor._rail_depart()
	actor._air_from_swing = false
	actor._swing_consumed = false
	actor.aim_pick = {}
	actor.grounded = false
	actor._airtime = 0.
	actor._air_jump_available = true

func _finish(blocked: bool) -> void:
	network.unlock(route)
	active = false
	cooldown = .25
	actor._swing_consumed = false
	actor._reattach = .065 if not blocked else .12
	actor._target_timer = 0.
	actor.aim_pick = {}
	actor._airtime = maxf(actor._airtime,.15)
	actor._air_from_swing = false
	actor.grounded = false
	actor.phase = "Free flight" if blocked else "Thread exit"
	for line in lines:
		line.clear_visual()
	if not blocked:
		actor.velocity = route.along*route.pace + UP*route.lift
	actor.hero.play_motion("fall" if blocked else "rise_open",1.,true)

func step(dt: float, pressed: bool, eligible: bool, guided := false) -> bool:
	if (sites.is_empty() and not skyline) or actor.preview_mode:
		return false
	if not skyline:network.sync(actor.global_position)
	elif not pressed and eligible and actor.grounded:updraft(dt)
	else:lift_lock=maxf(0.,lift_lock-dt)
	cooldown = maxf(0.,cooldown-dt)
	next_scan -= dt
	if not active:
		if not eligible or cooldown>0. or actor.grind.active:
			candidate = {}
			return false
		if not (guided and pressed) and (pressed or next_scan<=0.):
			candidate = _find()
			next_scan = .075
		if not pressed or candidate.is_empty():
			return false
		_start()
	var prior := age
	age = minf(age+dt,route.duration)
	network.track(route,age)
	actor._airtime += dt
	actor.facing = route.along
	actor._course = route.along
	actor._requested_course = route.along
	var delta := _at(route,age)-Vector3(actor.global_position)
	var hit: KinematicCollision3D = actor.move_and_collide(delta,false,.015)
	if hit:
		actor.velocity = actor.velocity.slide(hit.get_normal())
		_finish(true)
		return true
	actor.velocity = delta/dt
	if prior < approach and age >= approach:
		actor.burst = .42
	if age < approach:
		_motion("cast",age/approach)
	elif age < release:
		var phase := (age-approach)/(release-approach)
		# Snap to the braced pose on long throws, then finish the yank at release.
		var brace := 1. - pow(1.-phase,3.)
		_motion("draw",lerpf(phase,brace,.7*smoothstep(.16,.4,release-approach)))
	else:
		_motion(trick,(age-release)/(complete-release))
	actor.phase = "Thread · " + str(route.kind).capitalize()
	if age >= route.duration:
		_finish(false)
	return true

func render(render_position: Vector3) -> void:
	var hero = actor.hero
	# Open the elbows, flick both wrists toward the pins, then fold the
	# legs against the chest under tension. The trick inherits the final pose.
	var grip := smoothstep(0., fire_at * .76, age)
	var throw_weight := smoothstep(fire_at * .46, fire_at * 1.08, age)
	var load := smoothstep(fire_at * .7, approach + .32 * (release - approach), age)
	var pull := smoothstep(maxf(approach, release - .172), release, age)
	var inverse: Basis = hero.rig.global_basis.inverse()
	var up := (inverse * UP).normalized()
	var forward: Vector3 = (inverse * route.along).normalized()
	var side: Vector3 = route.along.cross(UP)
	var drop := clampf((route.start.y - route.front.y) / maxf(route.start.distance_to(route.front), .01), -.68, .8)
	# Center the rotating body in the aperture without adding any rotation.
	var hips: Vector3 = hero.rig.to_global(hero.rig.get_bone_global_pose(hero.hips).origin)
	var torso: Vector3 = hero.rig.to_global(hero.rig.get_bone_global_pose(hero.bone("Spine2")).origin)
	var weight := smoothstep(0.,release,age)*(1.-smoothstep(minf(complete, route.duration-.06),route.duration,age))
	hero.global_position += (render_position+UP*.96-hips.lerp(torso,.35))*weight
	for i in 2:
		var pin: Vector3 = route.pins[i]
		if age < release:
			# Pull elbows back before releasing. Leave the airborne clip's joints alone.
			var upper: int = hero.left_upper if i==0 else hero.right_upper
			var lower: int = hero.left_lower if i==0 else hero.right_lower
			var hand: int = hero.left_hand if i==0 else hero.right_hand
			var shoulder: Vector3 = hero.rig.get_bone_global_pose(upper).origin
			var aim: Vector3 = (hero.rig.to_local(pin)-shoulder).normalized()
			var out := (inverse * side).normalized() * (-1. if i == 0 else 1.)
			var spread := out * .98 + forward * .14 - up * (.09 + drop * .32)
			var cock := out * .48 + forward * .65 + up * (.52 - drop * .55)
			var arm := spread.lerp(aim + out * .25, throw_weight)
			var forearm := cock.lerp(aim - out * .06, throw_weight)
			arm = arm.lerp(-forward * .62 + out * .48 - up * .56, pull)
			forearm = forearm.lerp(forward * .75 + out * .25 - up * .51, pull)
			var lead := .22 if i == 0 else -.24
			var thigh := (forward * (lead - drop * .55) - up * .8 + out * .18).lerp(
					forward * .82 + up * (.52 + lead * .35) + out * .43, load)
			var shin := (-forward * .74 - up * (.65 - lead)).lerp(
					-forward * .38 - up * .81 - out * .19, load)
			hero.aim_leg(i == 0, thigh, shin, grip * .91)
			hero.aim_joint(upper,hero.limb_direction(upper,lower),arm,grip)
			hero.aim_joint(lower,hero.limb_direction(lower,hand),forearm,grip)
		var wrist: Vector3 = hero.wrist_position(i==0)
		var outward: Vector3 = route.along.cross(UP)*(-1. if i==0 else 1.)
		var cast_time := smoothstep(fire_at, approach, age)
		var rewind := smoothstep(release,release+.07,age)
		lines[i].draw_pull(wrist,pin,outward,cast_time,rewind)
