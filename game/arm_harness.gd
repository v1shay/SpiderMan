extends Node3D
## Suit-bound dash and combat rig. Only the equipped kit is resident.
const STYLES := ["alabaster","ignition","aurum","gunmetal","voltage","tendril"]
var hero
var selected := -1
var arms: Node3D
var animator: AnimationPlayer
var request: HTTPRequest
var generation := 0
var joints: Skeleton3D
const END := 1.22
var roots: Array[int] = []
var tips: Array[int] = []
var trails
var active := false
var striking := false
# Shared with combat so a swap can invalidate history before the next tick.
var strike_points := PackedVector3Array()
const IRON = preload("res://combat/iron_arms.res")
const STRIKES = preload("res://combat/arm_strikes.res")

static func for_suit(tag: String) -> int:
	match tag:
		"miles", "stark", "homemade", "masked", "unmasked", "tasm2", "spiderman", "tasm1": return 1
		"hybrid", "iron_spider": return 2
		"peter", "street", "final_swing", "brand_new_day", "scarlet", "web_shadows", "zero": return 3
		"black_gold", "gold_unmasked": return 4
		"black_suited", "symbiote_blend", "symbiote_ps5", "ultimate_black": return 5
		_: return 0

func loaded() -> bool:
	return arms != null and request == null and arms.get_meta("kit") == selected


func _ready():
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 40
	set_process(false)

func select_style(id: int):
	if id >= 0 and selected == id and (loaded() or request):return
	generation += 1
	var token := generation
	if request:
		request.cancel_request()
		request.queue_free()
		request = null
	selected = id
	reset_visual()
	if id < 0:
		if arms: arms.queue_free()
		arms = null
		animator = null
		set_process(false)
		return
	var path := "arm_kits/%s.glb" % STYLES[id]
	var rig: Node3D
	if OS.has_feature("web"):
		request = HTTPRequest.new()
		add_child(request)
		request.timeout = 20.
		var binary := "arm_kits/%s.scn.bin" % STYLES[id]
		var url := str(JavaScriptBridge.eval("new URL(assetURL('"+binary+"'), document.baseURI).href"))
		var result: Array = []
		if request.request(url) == OK:
			result = await request.request_completed
			if token != generation: return
		request.queue_free()
		request = null
		if result.is_empty() or result[0] != HTTPRequest.RESULT_SUCCESS or result[1] != 200:
			push_warning("Cannot fetch " + binary)
			return
		# Browser /tmp is memory backed. Avoid importing glTF in the frame loop.
		var compressed: PackedByteArray = result[3]
		var data := compressed.decompress_dynamic(8388608, FileAccess.COMPRESSION_GZIP)
		if data.is_empty():return
		var temp := "/tmp/dash-%s.scn" % STYLES[id]
		var file := FileAccess.open(temp, FileAccess.WRITE)
		if not file:return
		file.store_buffer(data)
		file.close()
		var scene := ResourceLoader.load(temp, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		DirAccess.remove_absolute(temp)
		if scene:rig = scene.instantiate() as Node3D
	else:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file("res://"+path, state) != OK:return
		rig = doc.generate_scene(state) as Node3D
	if rig: _equip(rig,id)

func _equip(rig: Node3D, id: int) -> void:
	var anim := rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if not anim or not anim.has_animation("Guard") or not anim.has_animation("Reach"):
		rig.free()
		push_error("Missing accessory clips "+STYLES[id])
		return
	if arms:
		arms.hide()
		arms.queue_free()
	arms = rig
	add_child(arms)
	joints = arms.get_node("Skeleton3D")
	arms.set_meta("kit",id)
	arms.hide()
	roots.clear()
	tips.clear()
	for side in ["L_High_", "R_High_", "L_Low_", "R_Low_"]:
		roots.append(joints.find_bone(side + ("00" if id == 5 else "Socket")))
		tips.append(joints.find_bone(side + ("20" if id == 5 else "Tip")))
	animator = anim
	animator.add_animation_library("combat",STRIKES)
	animator.add_animation_library("iron",IRON)
	animator.play("Guard")
	animator.pause()
	if not trails:
		trails = preload("res://dash_trails.gd").new()
		add_child(trails)
	set_process(true)
	_prime_draw()

func _prime_draw() -> void:
	if DisplayServer.get_name() == "headless":return
	var token := generation
	await get_tree().process_frame
	if not is_inside_tree() or token != generation or active or striking:return
	var view := get_viewport()
	var camera := view.get_camera_3d()
	if not camera:return
	if view is SubViewport and view.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Submit the actual skinned material at subpixel size.
	# The harness is top-level. deploy() replaces this transform on use.
	var center := camera.global_transform * Vector3(0,0,-2)
	global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * .00001),center)
	arms.show()
	await RenderingServer.frame_post_draw
	if token == generation and not active and not striking:
		reset_visual()
		global_transform = Transform3D.IDENTITY

func reset_visual():
	end_strike()
	if active: joints.reset_bone_poses()
	active = false
	if arms: arms.hide()
	if trails: trails.clear()

func strike_ready() -> bool:
	return loaded() and not active and is_visible_in_tree() and hero.is_visible_in_tree() \
		and roots.size() == 4 and not (-1 in roots or -1 in tips)

func end_strike() -> void:
	if not striking: return
	striking = false
	strike_points.clear()
	arms.hide()
	joints.reset_bone_poses()
	trails.clear()

func strike_reach(move: String) -> float:
	return STRIKES.get_animation(STYLES[selected]+" "+move).get_meta("reach")

func sample_strike(move: String, phase: float) -> PackedVector3Array:
	if not strike_ready(): return PackedVector3Array()
	var frame := _pose_kit("combat/"+STYLES[selected]+" "+move,clampf(phase,0.,1.))
	# The sockets follow Spine2. Articulate out from them in strike space.
	var turn := (global_basis.inverse()*frame).get_rotation_quaternion()
	return _sample_tips(turn)

func sample_iron(id: String, age: float) -> PackedVector3Array:
	if not strike_ready(): return PackedVector3Array()
	var key: String = STYLES[selected]+" "+id
	if not IRON.has_animation(key): return PackedVector3Array()
	_pose_kit("iron/"+key,clampf(age,0.,IRON.get_animation(key).length))
	# These keys already follow the chest. Undo just the kit's rear-facing
	# mount and this suit's neutral spine axes, preserving every body roll.
	var neutral := preload("res://venom_motion.gd").neutral(hero,hero.bone("Spine2"))
	return _sample_tips(Quaternion(Vector3.UP,PI)*neutral.inverse())

func _pose_kit(key: String, at: float) -> Basis:
	if not striking:
		# The previous dash may have left a different scale at every joint.
		joints.reset_bone_poses()
		trails.clear()
		striking = true
	animator.play(key,0.)
	animator.seek(at,true)
	animator.pause()
	align_back()
	# Traversal renders the interpolated body at the next idle tick. Use
	# the current physics position and strike yaw even on catch-up ticks.
	var heading: Vector3 = hero.training_heading
	var frame: Basis = hero.global_basis.orthonormalized()
	if not heading.is_zero_approx():
		frame = Basis.looking_at(-heading,Vector3.UP)
		var correction: Basis = frame*hero.global_basis.orthonormalized().inverse()
		global_transform = Transform3D(correction*global_basis,
			get_parent().global_position+correction*(global_position-hero.global_position))
	return frame

func _sample_tips(turn: Quaternion) -> PackedVector3Array:
	var points := PackedVector3Array()
	for socket in roots:
		joints.set_bone_pose_rotation(socket,turn*joints.get_bone_pose_rotation(socket))
	joints.force_update_all_bone_transforms()
	arms.show()
	for tip in tips:
		points.append(joints.to_global(joints.get_bone_global_pose(tip).origin))
	strike_points = points
	return points

static func shape_body(actor, t: float, vault: String = "forward"):
	var tuck := 1.-smoothstep(.04,.24,t)
	var spread := smoothstep(.64,1.10,t)
	var weight := smoothstep(0.,.095,t)*(1.-smoothstep(1.02,END,t))
	# Aim limbs in the sampled torso frame. The dive clip has already
	# rotated the hips before these skeleton-space targets are applied.
	var frame := Basis.IDENTITY
	if vault == "dive":
		var spine: Vector3 = actor.limb_direction(actor.hips, actor.bone("Head"))
		frame = Basis(Vector3.RIGHT, atan2(spine.z, spine.y))
	for left in [true,false]:
		var side := 1. if left else -1.
		var upper := Vector3(.24*side,-.91,-.5).lerp(Vector3(.84*side,.46,.25),tuck)
		var fore := Vector3(.04*side,-.98,-.22).lerp(Vector3(-.16*side,.93,.35),tuck)
		var reach := smoothstep(.08,.35,t)
		if vault=="wall" and left:
			upper=upper.lerp(Vector3(.36,.86,.42),reach)
			fore=fore.lerp(Vector3(-.08,.95,.30),reach)
		elif vault=="dive":
			upper=upper.lerp(Vector3(side*.28,.93,.25),reach)
			fore=fore.lerp(Vector3(-side*.23,.97,.07),reach)
		elif vault=="rise":
			spread=maxf(spread,reach)
		actor._zip_arm(left, frame * upper.lerp(Vector3(side,.21,-.28),spread),
				frame * fore.lerp(Vector3(side,-.25,.05),spread), weight)
		var bend := (.35 if left else .12)+.62*tuck
		actor.aim_leg(left, frame * Vector3(side*(.13+.5*tuck),-1.,bend),
				frame * Vector3(-.08*side,-1.,-bend-.15), weight*.88)
	actor.rotate_joint(actor.bone("Neck"),Vector3.RIGHT,-.45*weight)

# Spine2-local rear surface sampled on each bind mesh, less socket embed.
# Same index order as suit_catalog.gd. Keep the pad inside the skin on bends.
const BACK_DEPTH := [0.031, 0.089, 0.05, 0.104, 0.072, 0.078, 0.081, 0.104, 0.096, 0.067, 0.067, 0.067, 0.086, 0.104, 0.104, 0.089, 0.074, 0.104, 0.062, 0.072, 0.046, 0.057, 0.073, 0.04, 0.047, 0.052, 0.056]
const OPEN_HIGH := [58.,42.,13.,-28.,-68.,-115.]
const OPEN_LOW := [-8.,-12.,-24.,-48.,-75.,-115.]
const STREAM_HIGH := [48.,28.,-12.,-41.,-75.,-117.]
const STREAM_LOW := [-6.,-25.,-40.,-56.,-87.,-116.]
const DEPTH := [36.,17.,8.,12.,25.,47.]
const SWEPT := [42.,54.,66.,77.,88.,98.]
var travel := Vector3.ZERO

func align_back():
	var rig: Skeleton3D = hero.rig
	var chest := rig.global_transform * rig.get_bone_global_pose(hero.bone("Spine2"))
	global_transform = chest.orthonormalized().translated_local(Vector3(0,-.012,-BACK_DEPTH[hero.index]))
	# The harness faces out of the back, even when the body rolls.
	global_basis *= Basis(Vector3.UP,PI)

static func sample_curve(keys: Array, u: float) -> float:
	var k := mini(4,int(u))
	return lerpf(keys[k],keys[k+1],u-k)

func deploy(t: float, heading: Vector3, pace: float, bank: float):
	align_back()
	arms.show()
	var frame := global_basis.inverse()*Basis.looking_at(heading,Vector3.UP)*Basis(Vector3.BACK,-.31*bank)
	var load := smoothstep(15.,78.,pace)
	for i in 4:
		var side := -1. if i%2 == 0 else 1.
		var high := i < 2
		var origin := roots[i]
		var count := tips[i]-origin
		var previous := Quaternion.IDENTITY
		var last_scale := 1.
		# Socket first, claw last. Reverse order on return. Each child starts
		# exactly at the parent's endpoint, with its own extension and angle.
		for k in count:
			var f := k/float(count-1)
			var u := f*5.
			var local := t-(.021 if not high else 0.)+.009*side
			var out := smoothstep(.008+.125*f,.106+.154*f,local)
			var back := smoothstep(1.015-.069*f,1.185-.066*f,local)
			var extension := maxf(.004,out*(1.-back))
			var tension := smoothstep(.185+.042*f,.41+.05*f,local)*(1.-smoothstep(.56+.046*f,.94+.04*f,local))
			var flick := sin(PI*extension)
			var angle := lerpf(sample_curve(OPEN_HIGH if high else OPEN_LOW,u),sample_curve(STREAM_HIGH if high else STREAM_LOW,u),tension)
			var sweep := lerpf(sample_curve(DEPTH,u),sample_curve(SWEPT,u),tension)
			angle += 14.*flick*(1.-2.*f) + 7.*side*bank + 4.*sin(8.*local-3.*f)
			sweep += (1.-extension)*(.8-f)*72.+tension*load*4.+side*bank*12.
			if selected == 5:
				angle += 12.*sin(13.*local-9.*f+i)
				sweep += 9.*sin(17.*local-12.*f+i)
			var a := deg_to_rad(angle)
			var d := deg_to_rad(sweep)
			var direction := Vector3(side*cos(a)*cos(d),sin(a)*cos(d),sin(d))
			var axis := joints.get_bone_rest(origin+k+1).origin.normalized()
			# Swing from rest in the flight frame to avoid flips on steep dives.
			var absolute := frame.get_rotation_quaternion()*Quaternion(axis,direction)
			if k==0:
				absolute = absolute.slerp(Quaternion(axis,Vector3.BACK),.33)
			joints.set_bone_pose_rotation(origin+k,previous.inverse()*absolute)
			var length_scale := extension*(.81-.085*tension) if selected!=5 else extension*.86
			joints.set_bone_pose_scale(origin+k,Vector3.ONE*(length_scale/last_scale))
			last_scale = length_scale
			previous = absolute

func _process(dt):
	var rider = get_parent()
	if not is_instance_valid(hero) or not rider.is_processing() or rider.preview_mode: return
	var t: float = rider.dash_age
	if rider.flow.wings.active:t=maxf(t,.88+rider.flow.wings.amount*.5)
	if t >= END or rider.grounded or rider.wall_run.active or rider.access.active() or not loaded():
		if active: reset_visual()
		return
	end_strike()
	var v: Vector3 = rider.velocity
	var direction: Vector3 = rider.horizontal(v)
	if direction.length_squared()<4.: direction = rider.look*2.
	var reach := direction.length()*(.65 if rider.vault=="forward" else 1.95)
	direction.y = clampf(v.y,-reach,reach)
	direction = direction.normalized()
	travel = travel.slerp(direction,1.-exp(-14.*dt)).normalized() if active else direction
	active = true
	deploy(t,travel,v.length(),rider.dash_bank)
	var points := PackedVector3Array()
	for tip in tips:
		points.append(joints.to_global(joints.get_bone_global_pose(tip).origin))
	var sockets := PackedVector3Array()
	if selected == 5:
		# The modeled claw tapers to zero at joint 20. Embed the living
		# extension in the thick portion and follow the final articulations.
		for tip in tips:
			for bone in range(tip-5,tip):
				sockets.append(joints.to_global(joints.get_bone_global_pose(bone).origin))
	if rider.flow.wings.queued or rider.flow.wings.amount>0.:trails.clear()
	else:trails.draw_tips(points,t,dt,rider.camera,selected,v,sockets)
