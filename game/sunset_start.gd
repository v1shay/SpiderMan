extends RefCounted
## Alternate upright grip and side roll for the existing crane locker.
const Hero = preload("res://hero_pose.gd")
const Hang = preload("res://hang_dismount.gd")
const OPEN := .34
const GRIP := Vector3(.262,.522,-.113)
const PITCH := -.026
const FRAME := Basis(Vector3.UP,-.73)*Basis(Vector3.RIGHT,PITCH)
var hero: Hero
var hang: Hang
var eye: Camera3D
var menu
var support := Node3D.new()
var print_start := {}
var light_energy: float
var skyline: MultiMeshInstance3D
var hips: Vector3
var exit_direction: Vector3
var game
var merged_grade := false
var grade := ColorRect.new()
var saved := {}
var rim := DirectionalLight3D.new()
var anchor := GRIP
var framing := 1.

func _init(owner) -> void:
	menu = owner
	game = menu.game
	hero = menu.hero
	eye = menu.eye
	hang = menu.hang
	hips = menu.HIPS
	exit_direction = menu.exit_direction
	menu.stage.add_child(support)
	if not OS.has_feature("web"):_skyline()
	support.global_transform = Transform3D(FRAME,hips)
	# I-beam cross section. The inner flange is the palm and heel contact.
	var at := Vector3(.455,0.,-.172)
	_steel(at,Vector3(.084,8.,.141),"393347")
	for side in [-1.,1.]:
		_steel(at+Vector3(.046*side,0.,0.),Vector3(.018,8.,.195),"493e4a")
		_steel(at+Vector3(.046*side,0.,.099),Vector3(.011,8.,.009),"dd9641")
	# Folded rim of the grip stops at the knuckles.
	_steel(at+Vector3(-.043,.556,.114),Vector3(.031,.177,.035),"c47a32")
	for y in [-.23,.37,.775]:
		_steel(at+Vector3(0.,y,0.),Vector3(.118,.026,.204),"262538")
		for x in [-.052,.052]:
			_steel(at+Vector3(x,y,.105),Vector3(.013,.013,.012),"b07c53")
	# Lattice in two planes, behind the braced foot and the departing leg.
	var a := Vector3(.458,-.217,-.169)
	var b := Vector3(.967,-.19,-.174)
	var u := Vector3.UP*.982
	var back := Vector3(.065,0.,-.467)
	_steel(b+back,Vector3(.062,8.,.078),"3e3341")
	_steel(b,Vector3(.07,8.,.082),"342838")
	_strut(a,b,.043)
	_strut(a+u,b+u,.052)
	_strut(a,b+u*.82,.046)
	_strut(a,b-u*.69,.046)
	_strut(a+u,b+back+u*.62,.037)
	_strut(b+back,b+u,.03)
	_strut(a+u*.61,b+back+u,.035)
	_strut(a,b+back,.03)
	light_energy = menu.key.light_energy
	var city = game.city
	if not OS.has_feature("web"):saved = {"ambient":city._ambient.ambient_light_energy, "fog":city._ambient.fog_light_color,
		"density":city._ambient.fog_density,"fill":city._fill.light_energy}
	merged_grade = OS.has_feature("web") and not game.phone and game._present != null
	grade.material = ShaderMaterial.new()
	grade.material.shader = preload("res://sunset_flare.gdshader")
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(grade)
	menu.move_child(grade,0)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	support.add_child(rim)
	rim.light_color = Color("9cdbff") if menu.winter else Color("ffbe74")
	rim.light_cull_mask = 2
	rim.rotation_degrees = Vector3(-28.,151.,0.)
	menu.player.grind.rails.refresh(hips)
	if not OS.has_feature("web") and game.needs_screen_pass():
		for param in ["line_color","misregistration","paper_amount","grain","saturation","contrast"]:
			print_start[param] = game.city._print.get_shader_parameter(param)

# Distant stacks in a single draw, outside the playable block.
func _skyline() -> void:
	var boxes: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5191
	for band in 3:
		var depth := 289.+92.*band
		var x := -depth*.64
		while x < depth*.86:
			var span := rng.randf_range(6.5,14.)
			var height := rng.randf_range(134.,157.)+band*5.
			if rng.randf()<.17: height += rng.randf_range(8.,18.)
			var at := Vector3(x,-hips.y,-depth+rng.randf_range(-22.,22.))
			var main := absf(x/depth+.032)<.014 and band==1
			if main:
				height = 176.
				span = 12.
			var turn := Basis(Vector3.UP,rng.randf_range(-.46,-.07))
			boxes.append(Transform3D(turn*Basis.from_scale(Vector3(span,height,span*.93)),at+Vector3.UP*height*.5))
			for j in (4 if main else rng.randi_range(0,2)):
				span *= .72
				var crown := rng.randf_range(2.,5.)
				boxes.append(Transform3D(turn*Basis.from_scale(Vector3(span,crown,span)),at+Vector3.UP*(height+crown*.5)))
				height += crown
			if main or rng.randf()<.35:
				var mast := 6. if main else rng.randf_range(2.,8.)
				boxes.append(Transform3D(Basis.from_scale(Vector3(.38,mast,.38)),at+Vector3.UP*(height+mast*.5)))
			x += rng.randf_range(7.,15.)
	var blocks := MultiMesh.new()
	blocks.transform_format = MultiMesh.TRANSFORM_3D
	blocks.use_colors = true
	blocks.mesh = BoxMesh.new()
	blocks.instance_count = boxes.size()
	for j in boxes.size():
		blocks.set_instance_transform(j,boxes[j])
		blocks.set_instance_color(j,Color.WHITE*rng.randf_range(.12,.38))
	skyline = MultiMeshInstance3D.new()
	skyline.multimesh = blocks
	skyline.material_override = ShaderMaterial.new()
	skyline.material_override.shader = preload("res://sunset_skyline.gdshader")
	skyline.material_override.set_shader_parameter("winter",menu.winter)
	skyline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	menu.stage.add_child(skyline)
	skyline.global_transform = Transform3D(Basis(Vector3.UP,-.73),hips)

func _strut(a: Vector3,b: Vector3,width: float) -> void:
	var part := _steel((a+b)*.5,Vector3(width,width,a.distance_to(b)),"392f3a")
	part.basis = Basis.looking_at(b-a)

func _steel(at: Vector3,extent: Vector3,tint: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = extent
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	support.add_child(part)
	return part

func _finish() -> void:
	if merged_grade: game._present.set_shader_parameter("rail_flare",Vector4.ZERO)
	grade.queue_free()
	rim.light_energy = 0.
	menu.key.light_energy = light_energy
	if game.nyc:return
	game.city._ambient.ambient_light_energy = saved.ambient
	game.city._fill.light_energy = saved.fill
	game.city._ambient.fog_light_color = saved.fog
	game.city._ambient.fog_density = saved.density

func close() -> void:
	_finish()
	support.queue_free()
	if skyline:skyline.queue_free()
	hero.rig.reset_bone_poses()

func attach() -> void:
	hang.actor = hero
	hang.rig = hero.rig
	hero.player.stop(true)
	hero.play_motion("fall",1.,true,0)
	hero.reset_web_pose()
	hero.player.seek(OPEN,true)
	hero.player.pause()
	hang.idle_hips = hero.rig.get_bone_global_pose(hero.hips).origin
	anchor = GRIP
	if hero.index != 1:
		var middle := hero.bone("LeftHandMiddle1")
		var palm := .106
		if middle >= 0:
			palm = hero.rig.get_bone_global_rest(middle).origin.distance_to(hero.rig.get_bone_global_rest(hero.left_hand).origin)
		anchor = Vector3(.418-palm,.546,-.038)
	var height := hero.rig.get_bone_global_rest(hero.bone("Head")).origin.y-hero.rig.get_bone_global_rest(hero.hips).origin.y
	framing = clampf(height/.564,1.,1.19)

func _face(joint: String, rotation: Basis) -> void:
	var id := hero.bone(joint)
	if id < 0: return
	var pose := hero.rig.get_bone_global_pose(id)
	pose.basis = rotation*Basis(hero.VenomMotion.neutral(hero,id))
	hero.rig.set_bone_global_pose(id,pose)

func _point(joint: String, tip: String, dir: Vector3) -> void:
	var index := hero.bone(joint)
	var end := hero.bone(tip)
	if mini(index,end) >= 0:
		hero.aim_joint(index,hero.limb_direction(index,end),dir,1.)

# Establish the flexion plane before aiming the shin. A shortest-path
# swing by itself can leave the kneecap facing into the thigh.
func _fold(thigh: Vector3, calf: Vector3) -> void:
	var forward := -calf.slide(thigh.normalized()).normalized()
	var across := forward.cross(thigh).normalized()
	var shin := -calf.normalized()
	_face("LeftUpLeg",Basis(thigh.normalized(),-1.56)*Basis(across,-thigh.normalized(),forward))
	_face("LeftLeg",Basis(across,shin,across.cross(shin)))

func _hand(left: bool, direction: Vector3, thumb: Vector3, flex: float) -> void:
	var prefix := "LeftHand" if left else "RightHand"
	var axis := direction.normalized()*(1. if left else -1.)
	var across := thumb.slide(axis).normalized()
	_face(prefix,Basis(axis,across.cross(axis),across))
	var thumb_root := hero.bone(prefix+"Thumb1")
	if thumb_root>=0:
		hero.rotate_joint(thumb_root,Vector3.FORWARD,-.39 if left else .05)
	var finger_number := 0
	for finger in ["Index","Middle","Ring","Pinky"]:
		var bend := flex*(.93+.038*finger_number if left else .68+.207*finger_number)
		for joint in [1,2,3]:
			var idx := hero.bone(prefix+finger+str(joint))
			if idx>=0: hero.rotate_joint(idx,across,bend*(1.32 if joint==2 else .81))
		finger_number += 1

func _portrait(weight: float) -> void:
	if hero.index!=1 or weight <= 0.: return
	# Give the compressed shoulder a round silhouette in this close lens.
	for side in ["Right","Left"]:
		for part in ["Arm","ForeArm","Hand"]:
			var id := hero.bone(side+part)
			var rest := hero.rig.get_bone_rest(id).basis.get_scale()
			var shape := Vector3(1.22,1.05,1.22)
			if part == "ForeArm": shape = Vector3(.96,1.,.96)
			if part == "Hand": shape = Vector3(.77,.77,.77)
			hero.rig.set_bone_pose_scale(id,rest*Vector3.ONE.lerp(shape,weight))
	for id in [hero.bone("LeftUpLeg"),hero.bone("LeftLeg"),hero.bone("LeftFoot")]:
		var scale := Vector3(1.2,1.0,1.2)
		if id == hero.bone("LeftLeg"): scale = Vector3(.97,.94,.97)
		if id == hero.bone("LeftFoot"): scale = Vector3(.83,.97,.83)
		hero.rig.set_bone_pose_scale(id,hero.rig.get_bone_rest(id).basis.get_scale()*Vector3.ONE.lerp(scale,weight))
	var head := hero.bone("Head")
	hero.rig.set_bone_pose_scale(head,hero.rig.get_bone_rest(head).basis.get_scale()*(1.+.065*weight))

func _hold(breath: float, crouch: float) -> void:
	var rig := hero.rig
	rig.reset_bone_poses()
	if not hero.motion_neutral.is_empty():
		for j in rig.get_bone_count(): rig.set_bone_pose_rotation(j,hero.neutral_rotation(j))
	# Face the hips towards the beam. Counter-rotate through the ribs,
	# keeping the near deltoid forward of the jaw.
	_face("Hips",Basis(Vector3.BACK,.57)*Basis(Vector3.UP,1.01))
	_face("Spine",Basis(Vector3.BACK,.58-.06*crouch)*Basis(Vector3.UP,.87))
	_face("Spine1",Basis(Vector3.BACK,.59-.09*crouch)*Basis(Vector3.RIGHT,.155+.02*breath)*Basis(Vector3.UP,.74))
	_face("Spine2",Basis(Vector3.BACK,.46-.09*crouch)*Basis(Vector3.RIGHT,.122+.078*crouch)*Basis(Vector3.UP,.61))
	_face("Neck",Basis(Vector3.BACK,.11)*Basis(Vector3.RIGHT,.38)*Basis(Vector3.UP,.54))
	_face("Head",Basis(Vector3.UP,-.35+.054*breath-.28*crouch)*Basis(Vector3.RIGHT,.335+.03*breath)*Basis(Vector3.BACK,.095))
	hero.align_grip(true, hips+FRAME*anchor,1.,1./.95,true,Vector3(.09,.035,-1.))
	_hand(true,Vector3(1.,.10,.55),Vector3(.03,-1.,.08),-1.02)
	_point("RightArm","RightForeArm",Vector3(-.13,-.99,.05))
	_point("RightForeArm","RightHand",Vector3(.386,-.93,.16))
	_hand(false,Vector3(.55,-.86,-.03),Vector3(.71,.37,.57),.67)
	_fold(Vector3(.475,.843,.65),Vector3(.094,-.76,-.85))
	_face("LeftFoot",Basis(Vector3.BACK,.54)*Basis(Vector3.UP,.865))
	hero.aim_leg(false,Vector3(.69,-.455,.61),Vector3(.81,-.56,.37),1.)

func sample(age: float, t: float) -> void:
	var rig := hero.rig
	var breath := sin(age*1.96)
	var crouch := smoothstep(.0,.13,t)
	var lift := maxf(0.,t-.13)/.87
	var open := smoothstep(.57,1.,t)
	var turn := smoothstep(.16,.965,t)
	var tuck := smoothstep(.16,.46,t)*(1.-smoothstep(.49,.83,t))
	var coast := smoothstep(.092,.966,t)
	var load := Vector3(.013*crouch,.005*breath-.039*crouch,.029*crouch)
	var target := hips + FRAME*(load*(1.-turn)+Vector3(-1.14*smoothstep(0.,.54,lift),0.,0.))
	target += Vector3.UP*(2.82*lift-3.24*lift*lift)+exit_direction*5.64*lift*lift
	hero.global_basis = FRAME
	hero.global_position = hips + FRAME*(load-rig.get_bone_global_rest(hero.hips).origin)
	_hold(breath,crouch)
	var side := smoothstep(.12,.415,t)
	if side>0.:
		var held := hang.pose_rotations()
		rig.reset_bone_poses()
		hero.aim_leg(true,Vector3(.27,.24,1.),Vector3(-.04,-.65,-.9),1.)
		hero.aim_leg(false,Vector3(-.29,-.09,1.),Vector3(.1,-.57,-1.),1.)
		for prefix in ["Left","Right"]:
			var signx := 1. if prefix=="Left" else -1.
			_point(prefix+"Arm",prefix+"ForeArm",Vector3(signx*(1.-.58*tuck),-.58,.39))
			_point(prefix+"ForeArm",prefix+"Hand",Vector3(signx*(.64-.91*tuck),-.84,.64))
		hang.blend_rotations(held,1.-side)
	if open>0.:
		var roll_pose := hang.pose_rotations()
		hero.player.seek(maxf(0.,OPEN-(1.-t)*menu.RELEASE),true)
		hang.blend_rotations(roll_pose,1.-open)
	_portrait(1.-smoothstep(.13,.48,t))
	menu.key.light_energy = lerpf(.69 if menu.winter else .09,light_energy,turn)
	var heading := Basis(Vector3.UP,atan2(exit_direction.x,exit_direction.z))
	hero.global_basis = FRAME.slerp(heading,coast)*Basis(Vector3.BACK,TAU*turn)*Basis(Vector3.RIGHT,.44*tuck)
	hero.global_position += target-rig.to_global(rig.get_bone_global_pose(hero.hips).origin)
	var yaw := lerpf(-.73,atan2(-exit_direction.x,-exit_direction.z)-TAU,coast)
	var arm := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,lerpf(PITCH,-.24,coast))
	var aspect: float = menu.size.x / maxf(1.,menu.size.y)
	var offset := Vector3(-.301*aspect,.151,0.)*framing
	var center := target+FRAME*offset*(1.-smoothstep(.0,.46,t))
	eye.global_position = center + arm.z * lerpf(3.42,4.36,coast)
	eye.global_basis = arm*Basis(Vector3.BACK,-.074*sin(PI*turn))
	eye.fov = lerpf(22.4*framing,52.5,coast)
	var fade := smoothstep(.12,.52,t)
	rim.light_energy = 1.88*(1.-fade)
	if OS.has_feature("web"):rim.visible=fade<1.
	if merged_grade:
		grade.visible = false
		var strength := 0. if menu.winter else 1.-smoothstep(.11,.42,t)
		game._present.set_shader_parameter("rail_flare",Vector4(.71+.16/aspect,.079,coast*1.15,strength))
	else:
		grade.visible = t < .42 and not menu.winter
		grade.material.set_shader_parameter("strength",1.-smoothstep(.11,.42,t))
		grade.material.set_shader_parameter("travel",coast*1.15)
		grade.material.set_shader_parameter("source",Vector2(.71+.16/aspect,.079))
	# Let the print grade develop as the camera crosses to the back.
	if not game.nyc and not print_start.is_empty() and t > .31:
		eye.get_node("ComicInk").visible = true
		var develop := smoothstep(.31,.99,t)
		for param in print_start:
			var value = print_start[param]
			if param == "line_color": value.a *= develop
			elif param in ["contrast","saturation"]: value = lerpf(1.,value,develop)
			else: value *= develop
			game.city._print.set_shader_parameter(param,value)

func release(pelvis: Vector3) -> void:
	_finish()
	menu.player.leave_hanging_start(pelvis - hero.global_basis*hang.idle_hips,exit_direction,OPEN)
