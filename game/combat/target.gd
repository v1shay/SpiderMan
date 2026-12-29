extends CharacterBody3D
## Henry. His body capsule only stands him on the roof. Strikes and webs are
## tested against hitbox.gd. Neither enters the city's collision layers.
const Reactions = preload("res://combat/reactions.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const HENRY = preload("res://combat/henry.scn")
const WEB = preload("res://combat/silk.res")
const WEB_TIME := 5.
const HOLD := .95
const REEL_REACH := 1.45
# Shared, so the shaders compiled behind the opening survive leaving the roof.
static var skin := _skin()
static var patch := _silk()
static var wrap := _wrap_material()
static var glare := _glare()
static var patch_mesh := _patch_mesh()
static var cast_mesh := _patch_mesh(true)
static var cast_material := _silk(true)
var model: Node3D
var rig: Skeleton3D
var actor: AnimationPlayer
var mesh: MeshInstance3D
var splat: BoneAttachment3D
var web_disc: MeshInstance3D
var home: Vector3
var heavy := false
var state := "guard"
var clock := 0.
var mark := 0.
var bound := 0.
var restraint: RefCounted
var primed := false
var pop := 0.
var web_size := 1.
var web_spin := Basis.IDENTITY
var flash := 0.
var glow := 0.
var shudder := 0.
var last_damage := 0
var last_zone := Hitbox.BODY
var hits := 0
var previous: Vector3
var pulled := false
var pull_age := 0.
var pull_approach := Vector3.ZERO
var idle := 0.
var dead := false
var ground_bounce := false
var last_contact := {}
var performance := AnimationLibrary.new()
var air_hold := 0.
var fall_length := 1.
var stun_lead := 0.
var gripping := false
var grip_bone := -1
var grip_offset := Vector3.ZERO
var grip_age := 0.
var grip_release := 0.

static func _picture(path: String) -> ImageTexture:
	var image := Image.new()
	image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

static func _skin() -> StandardMaterial3D:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_texture = _picture("res://combat/henry_color.webp")
	cloth.normal_enabled = true
	cloth.normal_texture = _picture("res://combat/henry_normal.webp")
	cloth.roughness = .8
	return cloth

static func _silk(feather := false) -> StandardMaterial3D:
	var silk := StandardMaterial3D.new()
	silk.vertex_color_use_as_albedo = feather
	silk.albedo_texture = WEB
	silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# The original web is black on transparent. Light the strands while
	# retaining the texture's alpha, so they read against dark clothing.
	silk.emission_enabled = true
	silk.emission = Color(.85, .96, 1.)
	silk.emission_energy_multiplier = 1.5
	silk.cull_mode = BaseMaterial3D.CULL_DISABLED
	return silk

static func _wrap_material() -> StandardMaterial3D:
	var silk := _silk()
	silk.uv1_scale = Vector3(6.,6.,1.)
	silk.grow = true
	silk.grow_amount = .012
	return silk

static func _glare() -> StandardMaterial3D:
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.albedo_color = Color(1., .96, .86, .34)
	white.grow = true
	white.grow_amount = .008
	return white

## A web disc bent backwards at the rim, so it wraps whatever it lands on.
static func _patch_mesh(feather := false) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 16 if feather else 6
	for y in steps + 1:
		for x in steps + 1:
			var uv := Vector2(x, y) / steps
			var p := uv - Vector2(.5, .5)
			if feather:
				tool.set_color(Color(Color.WHITE,1.-smoothstep(.32,.50,p.length())))
			tool.set_uv(uv)
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(p.x*.8, -p.y*.8, .05 - p.length_squared()*.62))
	for y in steps:
		for x in steps:
			var i := y*(steps+1) + x
			for k in [i, i+1, i+steps+1, i+1, i+steps+2, i+steps+1]: tool.add_index(k)
	return tool.commit()

func setup(at: Vector3, weighty: bool) -> void:
	home = at
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.76
	capsule.radius = .31
	shape.shape = capsule
	shape.position.y = .88
	add_child(shape)
	model = HENRY.instantiate()
	add_child(model)
	rig = model.get_node("Turn/Skeleton3D")
	mesh = rig.get_node("Body")
	mesh.material_override = skin
	actor = model.get_node("Actor")
	actor.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	actor.add_animation_library("pair",Reactions.henry)
	actor.add_animation_library("response",performance)
	splat = BoneAttachment3D.new()
	rig.add_child(splat)
	web_disc = new_patch()
	splat.add_child(web_disc)
	set_heavy(weighty)
	reset()

## The hitbox lives in the skeleton's space, so it grows with the body.
func set_heavy(on: bool) -> void:
	heavy = on
	model.scale = Vector3.ONE * (1.12 if on else 1.)

func _enter(next: String, clip: String, time := INF, blend := .04) -> void:
	gripping = false
	stun_lead = 0.
	state = next
	actor.speed_scale = Reactions.RATE
	actor.stop(true)
	actor.play(clip, blend)
	clock = actor.current_animation_length if is_inf(time) else time
	if next == "fall": fall_length = clock

func reset() -> void:
	air_hold = 0.
	last_contact = {}
	ground_bounce = false
	global_position = home
	previous = home
	velocity = Vector3.ZERO
	pull_approach = Vector3.ZERO
	mark = 0.
	bound = 0.
	restraint = null
	primed = false
	last_damage = 0
	flash = 0.
	glow = 0.
	shudder = 0.
	idle = 0.
	pulled = false
	model.position = Vector3.ZERO
	_enter("guard", "Guard", 0.)
	_dress()
	reset_physics_interpolation()

func downed() -> bool:
	return state in ["fall", "lie"]

## The middle of his trunk in the current pose, wherever the clip has put it.
func core() -> Vector3:
	return rig.global_transform * ((rig.get_bone_global_pose(1).origin + rig.get_bone_global_pose(3).origin)*.5)

func chest() -> Vector3:
	return rig.global_transform * rig.get_bone_global_pose(3).origin

## Where a line is stuck. It follows the part that was hit.
func web_point() -> Vector3:
	return web_disc.global_position if mark > 0. else chest()

func _dress() -> void:
	mesh.material_overlay = wrap if bound > 0. else (glare if glow > 0. else null)
	splat.visible = mark > 0.

static func new_patch(feather := false) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	disc.mesh = cast_mesh if feather else patch_mesh
	disc.material_override = cast_material if feather else patch
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return disc

static func patch_size(part: int) -> float:
	return [.62, 1., .5, .62][Hitbox.PARTS[part][3]]

## Stick a web to the part that was hit, facing back along the shot.
func web(part: int, at: Vector3, shot: Vector3) -> void:
	mark = WEB_TIME
	primed = true
	pop = 0.
	splat.bone_idx = Hitbox.PARTS[part][0]
	web_size = patch_size(part)
	var pose := patch_pose(part,at,shot,randf()*TAU)
	web_spin = pose.basis
	web_disc.transform = pose.scaled_local(Vector3.ONE*.1)
	_dress()

# Return a bone-local surface pose. Automatic melee has its own disc and
# can use this placement without mutating the manual T mark or bonus.
func patch_pose(part: int, at: Vector3, shot: Vector3, spin: float) -> Transform3D:
	var row: Array = Hitbox.PARTS[part]
	var joint := rig.global_transform * rig.get_bone_global_pose(row[0])
	# Sweep returns the closest point, which can be inside the body.
	# Put the web on the near surface of the animated capsule.
	var back := -shot.normalized()
	if back.is_zero_approx(): back = global_basis.z
	var up := Vector3.UP if absf(back.y) < .98 else Vector3.RIGHT
	var facing := Basis.looking_at(-back, up).rotated(back, spin)
	var ends := Hitbox.ends(rig, part)
	var axis := Geometry3D.get_closest_point_to_segment(at, rig.to_global(ends[0]), rig.to_global(ends[1]))
	var radius: float = row[2]*rig.global_basis.get_scale().x
	var offset := (at-axis).slide(back).limit_length(radius*.85)
	at = axis + offset + back*sqrt(maxf(0., radius*radius-offset.length_squared()))
	return Transform3D(joint.basis.orthonormalized().inverse() * facing, joint.affine_inverse() * (at + back*.008))

func restrain(low := false, tie: RefCounted = null) -> void:
	restraint = tie
	bound = 2.
	stun(bound)
	if low: _enter("stun","Kneel",bound,.09)
	_dress()

func release_restraint(tie: RefCounted) -> void:
	# A later Barrage or a reset supersedes the original anchor.
	if restraint != tie: return
	restraint = null
	bound = 0.
	if state == "stun": clock = minf(clock,.1)
	_dress()

func begin_pull() -> void:
	if bound > 0.: return
	pulled = true
	pull_age = 0.
	velocity = Vector3.ZERO
	# The chest leads and the limbs trail behind the line.
	_enter("pulled", "Stagger", 9.)

func stun(time := .9) -> void:
	pulled = false
	velocity = Vector3.ZERO
	# A structure break on this contact keeps the opening recoil visible.
	if state == "react" and last_contact.get("response","") and clock > 0.:
		stun_lead = clock
		state = "stun"
		clock = time
	else:
		_enter("stun", "Stun", time, .12)

func release_pull() -> void:
	if not pulled: return
	pulled = false
	velocity = Vector3.ZERO
	_enter("guard", "Guard", 0., .15)

## Only accepted contacts reach this recipient. A confirmed follow-up
## extends this actor's performance even when another enemy intercepted it.
func hit(amount: int, impulse: Vector3, reaction: String, zone := Hitbox.BODY,
		move := "", beat := 0, mirrored := false, at := Vector3.INF) -> void:
	gripping = false
	air_hold = 0.
	stun_lead = 0.
	last_damage = amount
	last_zone = zone
	flash = .6
	glow = .07
	shudder = 1.
	idle = 0.
	hits += 1
	var mapped := Reactions.mapped(move,beat)
	var continuing: bool = mapped and beat > 0 and last_contact.get("move") == move and last_contact.beat < beat \
		and actor.assigned_animation == "response/chain" and actor.is_playing()
	var prior := state
	if bound <= 0.:
		pulled = false
		velocity = impulse * (.5 if heavy else 1.)
		var away := impulse.slide(Vector3.UP)
		# Keep the swept catch point fixed until the hand takes ownership.
		if away.length_squared() > .01 and not (move == "Reel catch" and downed()):
			rotation.y = atan2(-away.x, -away.z)
		if amount > 0 and downed() and reaction != "web" and not ground_bounce:
			velocity.y = maxf(velocity.y, 5.)
			reaction = "launch"
	var fall := bound <= 0. and (reaction in ["launch","down"] or (reaction == "heavy" and zone == Hitbox.HEAD))
	var key := Reactions.outgoing(move,beat,mirrored,fall)
	var instance: int = last_contact.instance if continuing else hits
	last_contact = Reactions.event(instance,self,move,beat,zone,prior,mirrored,at if at.is_finite() else chest(),key)
	if mapped:
		var take := Reactions.BANK.get_animation(key)
		clock = take.length
		state = "fall" if fall else "react"
		if fall: fall_length = clock
		actor.speed_scale = Reactions.RATE
		if continuing:
			Reactions.append_beat(performance.get_animation("chain"),actor.current_animation_position,take)
		else:
			var name := "pair/"+key
			if Reactions.OUTGOING[move].size() > 1:
				if performance.has_animation("chain"): performance.remove_animation("chain")
				# Godot caches the end on play(). Reserve the full sequence
				# before the first hit. Only the accepted tail drives clock.
				var chain: Animation = take.duplicate()
				chain.length = Reactions.OUTGOING[move].size()*1.12
				performance.add_animation("chain",chain)
				name = "response/chain"
			actor.play(name,.045)
			actor.seek(0.,true)
		_dress()
		return
	if bound > 0.:
		_dress()
		return
	match reaction:
		"launch": _enter("fall", "Fall")
		"down": _enter("fall", "Headshot" if zone == Hitbox.HEAD else "Fall")
		"heavy":
			if zone == Hitbox.HEAD: _enter("fall", "Headshot")
			elif zone == Hitbox.LEG: _enter("react", "Kneel", .55, .08)
			else: _enter("react", "Stagger")
		_:
			if zone == Hitbox.LEG: _enter("react", "Kneel", .38, .07)
			elif zone == Hitbox.HEAD: _enter("react", "Stagger")
			else: _enter("react", "Flinch 1" if hits % 2 else "Flinch 2")
	# Show the first beat of the reaction during the freeze, not the old pose.
	actor.advance(.05)
	_dress()

# Reserve headroom above the full capsule. Reject a ledge when any side
# would hang beyond support. The throw itself can leave the roof on release.
func has_grip_space(motion := Vector3.ZERO) -> bool:
	if collision_mask == 0 or not motion.is_finite(): return false
	var pose := global_transform
	pose.origin += motion
	if test_move(pose,Vector3.UP*.12,null,.001,true): return false
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = collision_mask
	for edge in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		query.from = pose.origin+edge*.32+Vector3.UP*.03
		query.to = query.from
		query.to.y = home.y-6.5
		if query.to.y >= query.from.y: return false
		var surface := space.intersect_ray(query)
		if not surface or surface.normal.y < .7: return false
	return true

## Bind only an actual swept hand contact to the nearest moving capsule.
## The controller owns collision sweeps, release impulses and interruptions.
func begin_grip(hand: Vector3, age: float, release: float) -> bool:
	if gripping or dead or bound > 0. or not downed() or release <= age or not hand.is_finite(): return false
	if last_contact.get("move") != "Reel catch": return false
	var gap := INF
	var anchor := Vector3.ZERO
	for part in range(1,7):
		var ends := Hitbox.ends(rig,part)
		var axis := Geometry3D.get_closest_point_to_segment(hand,rig.to_global(ends[0]),rig.to_global(ends[1]))
		var radius: float = Hitbox.PARTS[part][2]*rig.global_basis.get_scale().x
		var nearest := axis+(hand-axis).limit_length(radius)
		var distance := nearest.distance_to(hand)
		if distance < gap:
			gap = distance
			grip_bone = Hitbox.PARTS[part][0]
			anchor = nearest
	if gap > .1 or not has_grip_space(): return false
	grip_offset = (rig.global_transform*rig.get_bone_global_pose(grip_bone)).affine_inverse()*anchor
	grip_age = age
	grip_release = release
	gripping = true
	velocity = Vector3.ZERO
	# Blend from the captured tumbling pose, never from a second still
	# advancing launch. That would pull the shared hand away during capture.
	var key := "catch left" if last_contact.response.ends_with(" left") else "catch"
	var held: Animation = Reactions.BANK.get_animation(key).duplicate()
	for track in held.get_track_count():
		var bone := rig.find_bone(held.track_get_path(track).get_subname(0))
		var position_track := held.track_get_type(track) == Animation.TYPE_POSITION_3D
		for k in held.track_get_key_count(track):
			var weight := smoothstep(0.,.32,held.track_get_key_time(track,k))
			var pose: Variant = held.track_get_key_value(track,k)
			if position_track: pose = rig.get_bone_pose_position(bone).lerp(pose,weight)
			else: pose = rig.get_bone_pose_rotation(bone).slerp(pose,weight)
			held.track_set_key_value(track,k,pose)
	if performance.has_animation("grip"): performance.remove_animation("grip")
	performance.add_animation("grip",held)
	actor.stop(true)
	actor.play("response/grip",0.)
	actor.seek(0.,true)
	return true

func grip_point() -> Vector3:
	return rig.global_transform*rig.get_bone_global_pose(grip_bone)*grip_offset

func grip_motion(hand: Vector3, age: float) -> Vector3:
	if not gripping: return Vector3.ZERO
	var next := clampf(age,grip_age,grip_release)
	# Age is already the attacker's scaled clock. No second rate here.
	actor.advance((next-grip_age)/actor.speed_scale)
	grip_age = next
	var motion := hand-grip_point()
	if not has_grip_space(motion):
		end_grip()
		return Vector3.ZERO
	return motion

func end_grip() -> void:
	if not gripping: return
	gripping = false
	actor.play("pair/"+last_contact.response,.08)
	actor.seek(0.,true)
	clock = actor.current_animation_length

## During hitstop only the struck body moves: a tight shake in place.
func hold(dt: float) -> void:
	shudder = maxf(0., shudder - dt*5.)
	actor.pause()
	previous = global_position
	glow = maxf(0., glow-dt)
	_grow_web(dt)
	_dress()
	if gripping: return
	model.position = Vector3(randf_range(-1.,1.), randf_range(-.3,.3), randf_range(-1.,1.)) * .045 * shudder

func resume() -> void:
	model.position = Vector3.ZERO
	if not actor.is_playing(): actor.play()

## The web slaps on small, overshoots and settles.
func _grow_web(dt: float) -> void:
	if mark <= 0. or pop >= 1.: return
	pop = minf(1., pop + dt*6.)
	var size := web_size * (1. + .35*sin(pop*PI)) * smoothstep(-.1, .45, pop)
	web_disc.transform.basis = web_spin.scaled_local(Vector3.ONE*size)

func step(dt: float, player_pos: Vector3) -> void:
	previous = global_position
	if bound > 0.:
		bound = maxf(0.,bound-dt)
		_dress()
	pull_approach = pull_approach.move_toward(Vector3.ZERO, dt*60.)
	flash = maxf(0., flash-dt)
	if glow > 0. or mark > 0.:
		glow = maxf(0., glow-dt)
		mark = maxf(0., mark-dt)
		if mark == 0.: primed = false
		_grow_web(dt)
		_dress()
	if gripping or dt <= 0.: return
	idle += dt
	var grounded := is_on_floor()
	if state == "fall":
		var part := 1.-clock/maxf(.01,fall_length)
		actor.speed_scale = Reactions.RATE*(.3 if not grounded and part > .36 else 1.)
	# Sample once, before Henry sweeps his strike. His age and pose now use
	# the very same cinematic delta even on a multi-tick browser frame.
	if actor.is_playing(): actor.advance(dt)
	var rate := actor.speed_scale if state in ["rise","fall","react","lie"] else 1.
	clock = maxf(0., clock-dt*rate)
	var to_player := player_pos - global_position
	match state:
		"fall":
			if clock == 0. and grounded:
				state = "lie"
				clock = .15 if heavy else .35
		"lie":
			if clock == 0.: _get_up()
		"rise", "react", "stun":
			if clock == 0.:
				if bound > 0.: _enter("stun","Stun",bound,.12)
				else: _enter("guard", "Guard", 0., .16)
			elif state == "stun" and stun_lead > 0.:
				stun_lead = maxf(0.,stun_lead-dt*Reactions.RATE)
				if stun_lead == 0.: _enter("stun","Stun",clock,.12)
		"guard", "walk", "act": _free(dt, to_player, grounded)
	if pulled:
		pull_age += dt
		idle = 0.
		var gap := maxf(0., to_player.length() - HOLD)
		velocity = to_player.normalized() * minf(minf(26., 9.+pull_age*90.), gap/dt)
		rotation.y = atan2(to_player.x, to_player.z)
		# A low obstacle can stop the pull inside striking distance.
		# Keep a throw already winding up valid when the reel expires.
		if gap < .06 or (pull_age > 2.6 and to_player.length() < REEL_REACH):
			stun()
		elif pull_age > 2.6:
			release_pull()
	else:
		var drag := 15. if grounded else 2.
		if not _striding():
			velocity.x = move_toward(velocity.x, 0., drag * dt)
			velocity.z = move_toward(velocity.z, 0., drag * dt)
		if grounded and velocity.y <= 0.: air_hold = 0.
		var eased := minf(air_hold,dt)
		air_hold -= eased
		velocity.y -= 22.*(dt-.55*eased)
	var descending := velocity.y < 0.
	# move_and_slide integrates using the engine tick. Convert local velocity
	# for that call only, retaining collision response in arena units.
	var scale_time := dt/get_physics_process_delta_time()
	velocity *= scale_time
	move_and_slide()
	velocity /= scale_time
	if ground_bounce and is_on_floor() and descending:
		ground_bounce = false
		if not dead and not grounded:
			velocity.y = 4.
			_enter("fall","Fall",.4)
	var travelled := (global_position - previous) / dt
	if pulled and travelled.length_squared() > pull_approach.length_squared():
		pull_approach = travelled
	if _lost(): _gone()

## On his feet with nothing happening to him. henchman.gd puts a brain here.
func _free(dt: float, to_player: Vector3, grounded: bool) -> void:
	var out := (home - global_position).slide(Vector3.UP)
	if idle > 3. and grounded and out.length() > (.25 if state == "walk" else 1.):
		if state != "walk": _enter("walk", "Run", 0., .15)
		rotation.y = lerp_angle(rotation.y, atan2(out.x, out.z), 1.-exp(-9.*dt))
		velocity.x = out.normalized().x * 3.6
		velocity.z = out.normalized().z * 3.6
	elif state == "walk":
		_enter("guard", "Guard", 0., .15)
	elif to_player.slide(Vector3.UP).length() > .2:
		# A slow turn leaves time to get around behind him.
		rotation.y = rotate_toward(rotation.y, atan2(to_player.x, to_player.z), 2.4*dt)

func _get_up() -> void:
	_enter("rise", "Rise", INF, .28)

func _striding() -> bool:
	return state == "walk"

func _lost() -> bool:
	return global_position.y < home.y - 4. or global_position.distance_to(home) > 30.

func _gone() -> void:
	reset()
