extends RefCounted

# The cast, recoil and compression share the physics clock. A held charge
# leaves the capsule planted and both pins fixed in world space.
const REACH := 155.
const CONTACT := .24
const FULL := 1.58
const UP := Vector3.UP
var lines: Array[WebRig3D] = []
var single_left := true
var combat_only := false
var pins := PackedVector3Array()
var heading := Vector3.FORWARD
var age := 0.0
var camera_mix := 0.0
var notice := 0.0
var release := INF
var active: bool:
	get: return not pins.is_empty() and not releasing()
var power: float:
	get: return smoothstep(CONTACT, FULL, age)

var owner37
func setup(player, silk: StandardMaterial3D) -> void:
	owner37=player
	for i in 2:
		var line: WebRig3D = player.make_strand(silk, .84)
		line.set_physics_process(false)
		line.interpolate_visuals = false
		lines.append(line)

func releasing() -> bool:
	return release < INF

func tick(dt: float) -> void:
	notice = maxf(0., notice - dt)
	if releasing():
		release += dt
		if release > .35:
			reset()

func reset() -> void:
	combat_only = false
	release = INF
	age = 0.0
	notice = 0.0
	pins.clear()
	for line in lines:
		line.clear_visual()

func launch_velocity(direction: Vector3, charge: float) -> Vector3:
	return direction * lerpf(26., 66., charge) + UP * lerpf(12., 27., charge)

# Threading portals often have both posts on one physics body. Shoot into
# each post independently and require different shapes on the same landmark.
func _posts(player, origin: Vector3) -> bool:
	var network = player.thread_gap.network
	if network.tiles.is_empty():
		return false
	var best := INF
	for site: Array in network.nearby(origin, 2):
		var kind: String = site[0]
		if kind in ["alley", "jib", "crane", "turbine"]:
			continue
		var center: Vector3 = site[1]
		var delta := center - origin
		var flat := delta.slide(UP)
		var dist := flat.length()
		if dist < 2. or dist > REACH or absf(delta.y) > 5. + .38 * dist:
			continue
		var course := flat / dist
		var alignment := course.dot(player.look)
		var axis: Vector3 = site[2]
		if alignment < .69 or absf(axis.dot(course)) < .66:
			continue
		var score := (1. - alignment) * 110. + dist * .27 + absf(delta.y)
		if score >= best:
			continue
		var shape: Vector4 = player.thread_gap.Sites.profile(site)
		var side := axis.cross(UP) * signf(axis.dot(course))
		var height := shape.z * (.56 if kind == "uplink" else .90)
		var pair := PackedVector3Array()
		var first := -1
		for sign_x: float in [-1., 1.]:
			var post := center + side * shape.y * sign_x + UP * height
			var hit: Dictionary = player.street.hit(origin, post)
			if not hit or hit.shape == first or origin.distance_to(hit.position) > REACH:
				break
			if hit.collider.get_meta("semantic_id", "") != "thread/%s/%s" % [kind, center]:
				break
			first = hit.shape
			pair.append(hit.position)
		if pair.size() != 2:
			continue
		var flight := launch_velocity(course, 1.)
		if not player._air_path_clear(flight, clampf((dist + shape.x) / flight.dot(course), .25, .82)):
			continue
		best = score
		heading = course
		pins = pair
	return not pins.is_empty()

# The skyline cast may have no usable gap on the flat training slab.
# Brace against actual visible roof hits. Near an edge, try shorter lanes.
func acquire_roof(player: Node3D, target: Node3D) -> bool:
	reset()
	var at := player.global_position
	var origin: Vector3 = at+player.CHEST
	heading = (target.global_position-at).slide(UP).normalized()
	if heading.is_zero_approx(): heading = player.look
	var side := heading.cross(UP)
	for sign_x: float in [-1., 1.]:
		for ahead: float in [5., 2.5, .75]:
			var goal := at+heading*ahead+side*2.*sign_x
			var surface: Dictionary = player.street.hit(goal+UP*1.5, goal-UP*.75)
			if surface.is_empty(): continue
			var point: Vector3 = surface.position
			var hit: Dictionary = player.street.hit(origin, point+origin.direction_to(point)*.12)
			if hit.is_empty() or point.distance_to(hit.position) > .08: continue
			single_left = sign_x < 0.
			pins.append(hit.position)
			break
	combat_only = not pins.is_empty()
	return combat_only

func pins_visible(player: Node3D) -> bool:
	var origin: Vector3 = player.global_position+player.CHEST
	for point in pins:
		var hit: Dictionary = player.street.hit(origin, point+origin.direction_to(point)*.16)
		if hit.is_empty() or point.distance_to(hit.position) > .1: return false
	return not pins.is_empty()

func acquire(player) -> bool:
	reset()
	var origin: Vector3 = player.global_position + player.CHEST
	# A deliberate aim at one face takes priority over peripheral buildings.
	var ray_direction: Vector3 = player.look * cos(player.pitch) - UP * sin(player.pitch)
	var sight: Dictionary = player.street.hit(origin, origin + ray_direction * REACH)
	if sight and sight.collider.get_meta("web_surface",false) and absf(sight.normal.y) < .65:
		var delta: Vector3 = sight.position - origin
		if delta.length() > 3. and delta.y > 0. and _single(player,delta,sight.position):
			return true
	if _posts(player, origin):
		return true
	# Sample the visible surfaces once per press. Reusing the hits across
	# aim corrections bounds the work even when one whole side is open.
	var hits: Array[Dictionary] = []
	var side: Vector3 = player.look.cross(UP)
	for slope: float in [.42, .17, .78, .035, 1.25, -.06]:
		for spread: float in [.06, .11, .17, .21, .29, .37, .46, .56, .68, .79, .93, 1.09, 1.28, 1.48, 1.68]:
			for sign_x: float in [-1., 1.]:
				var ray: Vector3 = player.look * cos(spread) + side * sign_x * sin(spread) + UP * slope
				var hit: Dictionary = player.street.hit(origin, origin + ray.normalized() * REACH)
				if hit.is_empty() or not hit.collider.get_meta("web_surface", false) or absf(hit.normal.y) > .65:
					continue
				var delta: Vector3 = hit.position - origin
				var span := delta.length()
				if span < 2.:
					continue
				hits.append({"rid":hit.rid, "point":hit.position, "offset":delta,
					"cost":absf(span - 27.) * .31 + absf(slope - .42) * 12.})
	if hits.size() >= 2:
		var short_lanes: Array[Vector3] = []
		for angle: float in [0., .14, -.14, .28, -.28, .44, -.44, .63, -.63]:
			var forward: Vector3 = player.look.rotated(UP, angle)
			var velocity := launch_velocity(forward, 1.)
			if not player._air_path_clear(velocity, .29):
				continue
			if not player._air_path_clear(velocity, .80):
				short_lanes.append(forward)
			elif _pair(hits, forward):
				return true
		for forward in short_lanes:
			if _pair(hits, forward):
				return true
	# With no usable pair, prefer the nearest visible pin to the aim line.
	var best := INF
	var candidate := {}
	for hit in hits:
		var offset: Vector3 = hit.offset
		var alignment := ray_direction.dot(offset.normalized())
		if alignment < .64 or offset.y < .5: continue
		var score: float = (1.-alignment)*80. + hit.cost
		if score < best:
			best = score
			candidate = hit
	if candidate and _single(player,candidate.offset,candidate.point): return true
	notice = 1.35
	return false

func _single(player, delta: Vector3, point: Vector3) -> bool:
	var direction := delta.slide(UP).normalized()
	var course: Vector3 = player.look.slerp(direction,.32)
	if not player._air_path_clear(launch_velocity(course,1.),.35): return false
	single_left = delta.dot(player.look.cross(UP)) <= 0.
	heading = course
	pins = PackedVector3Array([point])
	return true

func _pair(hits: Array[Dictionary], forward: Vector3) -> bool:
	var across := forward.cross(UP)
	var left := {}
	var right := {}
	var alt_left := {}
	var alt_right := {}
	# Keep a runner-up from a distinct building on each side. A broad
	# façade crossing the reticle must not hide the second usable anchor.
	for hit in hits:
		var delta: Vector3 = hit.offset
		var ahead := delta.dot(forward)
		var lateral := delta.dot(across)
		if ahead < 1.5 or absf(lateral) < 1.1:
			continue
		var cost: float = hit.cost + absf(atan2(absf(lateral), ahead) - .37) * 24.
		hit.score = cost
		if lateral < 0.:
			if left.is_empty() or cost < left.score:
				if not left.is_empty() and hit.rid != left.rid:
					alt_left = left
				left = hit
			elif hit.rid != left.rid and (alt_left.is_empty() or cost < alt_left.score):
				alt_left = hit
		else:
			if right.is_empty() or cost < right.score:
				if not right.is_empty() and hit.rid != right.rid:
					alt_right = right
				right = hit
			elif hit.rid != right.rid and (alt_right.is_empty() or cost < alt_right.score):
				alt_right = hit
	if left.is_empty() or right.is_empty():
		return false
	if left.rid == right.rid:
		if alt_left.is_empty() and alt_right.is_empty():
			return false
		if alt_right.is_empty() or (not alt_left.is_empty() and alt_left.score + right.score < left.score + alt_right.score):
			left = alt_left
		else:
			right = alt_right
	pins = PackedVector3Array([left.point, right.point])
	heading = forward
	return true

static func _brace(seconds: float) -> float:
	var t := fposmod(seconds, 2.75)
	var yield_forward := smoothstep(0., 1.12, t)
	var pull_back := smoothstep(1.12, 1.94, t)
	var settle := smoothstep(1.94, 2.75, t)
	return yield_forward - 1.26 * pull_back + .26 * settle

# Keep the free hand behind the hip as the single web takes tension.
func _brace_single(hero, feet:Vector3, t:float) -> void:
	var load:=smoothstep(.09,.43,age)*(1.-smoothstep(0.,.14,t))
	if load<=0.:return
	var free:=not single_left
	var side:=heading.cross(UP).normalized()*(-1. if free else 1.)
	var basis:Basis=hero.rig.global_basis.inverse().orthonormalized()
	var press:=smoothstep(.14,1.35,age)*(1.-smoothstep(0.,.14,t))
	var hip:Vector3=hero.rig.to_global(hero.rig.get_bone_global_pose(hero.hips).origin)
	var head:int=hero.bone("Head")
	if head<0:return
	var neck:int=hero.bone("Neck")
	var trail:=feet-heading*.68+side*.39
	var hit:Dictionary=owner37.street.hit(trail+UP*.48,trail-UP*.42) if press>.001 else {}
	var supported:bool=not hit.is_empty() and hit.normal.y>.86
	var h:float=hit.position.y if supported else feet.y
	var seat:=feet-heading*.19+UP*.31
	hero.global_position+=(seat-hip)*press
	hero.aim_joint(hero.hips,hero.limb_direction(hero.hips,head),basis*(UP*.76-heading*.58+side*.12),press)
	var spine:int=hero.bone("Spine2")
	if spine>=0:
		var other:int=hero.left_upper if single_left else hero.right_upper
		var back_arm:int=hero.left_upper if free else hero.right_upper
		hero.aim_joint(spine,hero.limb_direction(other,back_arm),basis*(side*.72-heading*.49-UP*.56),press)
	if neck>=0:
		hero.aim_joint(neck,hero.limb_direction(neck,head),basis*(UP+heading*.35),press)
	var upper:int=hero.left_upper if free else hero.right_upper
	var shoulder:Vector3=hero.rig.to_global(hero.rig.get_bone_global_pose(upper).origin)
	var rear:=shoulder+(-heading*.74+side*.31-UP*.65).normalized()*.70
	trail.y=h+.071
	rear=rear.lerp(trail,press if supported else 0.)
	var direction:=(-heading+side*.21-UP*.38).normalized()
	hero.align_grip(free,rear,1.,load,true,basis*(side*.7+UP*.4-heading))
	# The general grip solver retains 5% of the source pose. Correct the
	# remaining wrist error only once braced against a real surface.
	if supported and press>.8:
		hero.align_grip(free,rear,1.,smoothstep(.8,1.,press),true,basis*(side*.7+UP*.4-heading))
		var gap:float=hero.wrist_position(free).y-trail.y
		hero.global_position.y-=clampf(gap,0.,.065)*smoothstep(.8,1.,press)
	for left in [false,true]:
		var lateral:=heading.cross(UP)*(-1. if left else 1.)
		var foot:=feet+heading*(.18 if left==free else .56)+lateral*.24
		hero.lock_web_foot(left,foot,heading+lateral*.22,press,basis*(UP+heading*.36+lateral*.55))
	hero.preview_wrist("Left" if free else "Right",basis*direction,basis*(-UP),load,1.45,.01,.72)
	# Keep the web arm on its own side of the chest through the draw.
	var pull:int=hero.left_upper if single_left else hero.right_upper
	var front:Vector3=hero.rig.to_global(hero.rig.get_bone_global_pose(pull).origin)
	var line:=front.direction_to(pins[0])
	hero.align_grip(single_left,front+line*(.64-.20*power)-side*.12-UP*.13,1.,load,true,basis*(-UP-side*.6))

func render(hero, feet: Vector3) -> void:
	var t := release if releasing() else 0.
	if pins.size() == 1:
		_brace_single(hero,feet,t)
		var chain := "LeftHand" if single_left else "RightHand"
		var wrist: int = hero.bone(chain)
		var knuckle: int = hero.bone(chain+"Middle1")
		var close := smoothstep(.07, CONTACT, age)*(1.-smoothstep(.0,.12,t))
		var grip: Vector3 = hero.wrist_position(single_left)
		if wrist >= 0 and knuckle >= 0:
			var local: Vector3 = hero.rig.to_local(pins[0])
			var aim: Vector3 = (local-hero.rig.get_bone_global_pose(wrist).origin).normalized()
			hero.aim_joint(wrist,hero.limb_direction(wrist,knuckle),aim,close*.55)
			_close_hand(hero,chain,wrist,knuckle,close,1. if single_left else -1.)
			grip = grip.lerp(hero.rig.to_global(hero.rig.get_bone_global_pose(knuckle).origin),.84*close)
		var side := heading.cross(UP) * (-1. if single_left else 1.)
		lines[0].draw_pull(grip,pins[0],side,smoothstep(.08,CONTACT,age),smoothstep(.04,.125,t))
		return
	var drive := smoothstep(.0, .135, t)
	var cast := smoothstep(.0, .13, age)
	var catch := smoothstep(CONTACT, .52, age)
	var pull := smoothstep(.53, FULL, age)
	# Slide the heels forward during the catch. Keep them in front on
	# release until the leg sweep takes over, without folding into a squat.
	var seat := .88 * smoothstep(.08, .60, age) + .12 * pull
	var load := seat * (1. - drive)
	var ease_out := 1. - smoothstep(.18, .34, t)
	# A held pull is a slow weight transfer. The web draws the torso
	# forward, the heels brace, then the hips and shoulders pull back.
	# Offset the beats so the pelvis leads the chest on the return.
	var beat := maxf(0., age - FULL)
	var legs := _brace(beat) * (1. - drive)
	var reach := _brace(maxf(0., beat - .14)) * (1. - drive)
	var basis: Basis = hero.rig.global_basis.inverse()
	var forward := (basis * heading).normalized()
	var across := heading.cross(UP)
	var side := (basis * across).normalized()
	var up := (basis * UP).normalized()
	# Settle behind the heels, counter-rotate the chest against the pull,
	# then extend the legs as speed builds. All targets are in rig space.
	var hip: Vector3 = hero.rig.to_global(hero.rig.get_bone_global_pose(hero.hips).origin)
	var drop := feet + UP * (.91 - .735 * load + legs * .019) - heading * (.34 * load - .043 * legs)
	hero.global_position += (drop - hip) * smoothstep(0., .35, age) * (1. - drive)
	var spine: int = hero.bone("Spine2")
	var spring := smoothstep(.018, .14, t)
	var chest := up * (1. - .54 * spring) + forward * (.12 - .46 * load + 1.08 * spring + .17 * reach)
	hero.aim_joint(hero.hips, hero.limb_direction(hero.hips, spine), chest, cast * ease_out)
	# Square the shoulder line independently of the charge clip's twist.
	hero.aim_joint(spine, hero.limb_direction(hero.left_upper, hero.right_upper), side + forward * (.035 * reach), cast * ease_out)
	var neck: int = hero.bone("Neck")
	var head: int = hero.bone("Head")
	if mini(neck, head) >= 0:
		hero.aim_joint(neck, hero.limb_direction(neck, head), up + forward * (.23 + .12 * reach), cast * ease_out)
		# Look through the gap even when the source pose looks over one shoulder.
		var rest: Basis = hero.rig.get_bone_global_rest(head).basis.orthonormalized()
		var current: Basis = hero.rig.get_bone_global_pose(head).basis.orthonormalized()
		var gaze := current * rest.transposed() * forward
		hero.aim_joint(head, gaze, forward + up * (.13 - .15 * reach), cast * ease_out)
	for i in 2:
		var left := i == 0
		var upper: int = hero.left_upper if left else hero.right_upper
		var lower: int = hero.left_lower if left else hero.right_lower
		var hand: int = hero.left_hand if left else hero.right_hand
		var shoulder: Vector3 = hero.rig.get_bone_global_pose(upper).origin
		var aim: Vector3 = (hero.rig.to_local(pins[i]) - shoulder).normalized()
		var sign_side := -1. if left else 1.
		var out := side * sign_side
		var lateral := across * sign_side
		# Feet out in front of the seated pelvis. An upward pole keeps the
		# knees above the heels even when the thighs approach horizontal.
		var sole := feet + lateral * (.17 + .06 * seat) + heading * (.20 + .365 * seat - sign_side * .042)
		hero.lock_web_foot(left, sole, heading + lateral * .17, smoothstep(.02, .34, age) * (1. - drive),
			up + out * (.22 + .80 * seat * seat) + forward * .36)
		var sweep := smoothstep(.018, .15, t)
		var knee := forward * (.68 if left else .16) + out * .17 - up * .81
		var shin := -forward * .83 - up * .6
		hero.aim_leg(left, knee.lerp(-up * .54 - forward, sweep),
			shin.lerp(-up * .52 - forward, sweep), drive * ease_out)
		# Hands start together above the shoulders. The elbows travel down
		# and back as the hips sit back, then sweep past the hips.
		var elbow := out * .49 + forward * (.66 - 1.07 * pull) - up * (.32 + .76 * pull)
		var fist := forward * (.42 + .26 * pull) + up * (.87 - .42 * pull) + out * (.51 * pull - .24)
		var arm := (aim + out * .10).lerp(elbow, catch)
		var forearm := aim.lerp(fist, catch)
		arm = arm.lerp(-forward * .86 - up * .62 + out * .21, drive)
		forearm = forearm.lerp(-forward * .56 - up * .81 + out * .12, drive)
		hero.aim_joint(upper, hero.limb_direction(upper, lower), arm, cast * ease_out)
		hero.aim_joint(lower, hero.limb_direction(lower, hand), forearm, cast * ease_out)
		# During the hold the fists travel together along the taut lines.
		# Solve the elbows from the wrists rather than animating them separately.
		var brace := smoothstep(.31, 1., pull) * (1. - drive)
		if brace > .001:
			var rest_grip := feet + lateral * .37 + UP * .446 - heading * .235
			var handle := rest_grip + rest_grip.direction_to(pins[i]) * (.14 * reach)
			hero.align_grip(left, handle, 1., brace, true, -up - forward * .54 + out * .29)
		var chain := "LeftHand" if left else "RightHand"
		var middle: int = hero.bone(chain + "Middle1")
		var grip: Vector3 = hero.wrist_position(left)
		if middle >= 0:
			var close := catch * (1. - drive)
			var palm := (forward * .57 + up * .72 + out * .12).normalized()
			hero.aim_joint(hand, hero.limb_direction(hand, middle), palm, close)
			if close > .001:
				_close_hand(hero, chain, hand, middle, close, sign_side)
			grip = grip.lerp(hero.rig.to_global(hero.rig.get_bone_global_pose(middle).origin), .80 * close)
		lines[i].draw_pull(grip, pins[i], lateral,
			smoothstep(.12, CONTACT, age), smoothstep(.04, .125, t))

func _close_hand(hero, chain: String, hand: int, middle: int, weight: float, side: float) -> void:
	var index: int = hero.bone(chain + "Index1")
	var pinky: int = hero.bone(chain + "Pinky1")
	if mini(index, pinky) < 0:
		return
	var along: Vector3 = hero.limb_direction(hand, middle)
	var across: Vector3 = hero.limb_direction(pinky, index)
	var palm := along.cross(across).normalized() * -side
	for finger: String in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
		var stem := chain + finger
		var knuckle: int = hero.bone(stem + "1")
		var tip: int = hero.bone(stem + "2")
		if mini(knuckle, tip) < 0:
			continue
		if finger == "Thumb":
			hero.aim_joint(knuckle, hero.limb_direction(knuckle, tip), along * .52 + palm * .58 - across * .46, weight)
		var axis: Vector3 = hero.limb_direction(knuckle, tip).cross(palm).normalized()
		for j in 3:
			var joint: int = hero.bone(stem + str(j + 1))
			if joint < 0:
				break
			var bend := .41 if finger == "Thumb" else (1.42 if j == 1 else 1.03)
			hero.rotate_joint(joint, axis, weight * bend)
