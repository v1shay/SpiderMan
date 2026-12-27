extends RefCounted
## Live selector after the hardware-decoded films. Only the empty set is a still.
## These camera and pelvis marks are from the last rendered frame of each movie.
const PHASE = .34
const KICK = {
	"Head": Quaternion(-0.0936846, 0.24577458, -0.120481335, 0.9572369),
	"Hips": Quaternion(0.012575929, 0.41593558, 0.13836616, 0.89871806),
	"LeftArm": Quaternion(-0.100618124, 0.0060958187, 0.18843034, -0.9768996),
	"LeftFoot": Quaternion(0.26222372, 0.01486357, 0.018575296, 0.9647138),
	"LeftForeArm": Quaternion(-0.12577505, 0.0427114, -0.8320537, -0.53855646),
	"LeftHand": Quaternion(0.18992019, -0.13576812, -0.036855977, -0.9716681),
	"LeftHandIndex1": Quaternion(0.54214525, -0.0032219267, -0.098645784, 0.83446825),
	"LeftHandIndex2": Quaternion(0.75056154, -3.944527e-06, -0.13956861, 0.6458932),
	"LeftHandIndex3": Quaternion(0.4569849, -0.00032610877, -0.08516164, 0.8853882),
	"LeftHandMiddle1": Quaternion(0.4988972, -3.4716344e-05, -0.088803984, 0.86209947),
	"LeftHandMiddle2": Quaternion(0.7516959, -6.2996396e-06, -0.13384593, 0.6457853),
	"LeftHandMiddle3": Quaternion(0.4576491, -3.2615695e-05, -0.08151534, 0.8853885),
	"LeftHandPinky1": Quaternion(0.4906342, 0.00050439924, -0.12901936, 0.8617609),
	"LeftHandPinky2": Quaternion(0.7792802, 0.028323574, -0.14948682, 0.6079259),
	"LeftHandPinky3": Quaternion(0.4539616, -4.158509e-05, -0.10003481, 0.885388),
	"LeftHandRing1": Quaternion(0.4981666, -0.008080204, -0.0934812, 0.8619896),
	"LeftHandRing2": Quaternion(0.748979, 9.29341e-08, -0.14782798, 0.64589274),
	"LeftHandRing3": Quaternion(0.4560483, -1.4926354e-05, -0.09002681, 0.88538986),
	"LeftHandThumb1": Quaternion(-0.17588101, -0.08470057, -0.21568786, -0.9567499),
	"LeftHandThumb2": Quaternion(-0.026202042, 0.007497809, 0.20911655, -0.9775109),
	"LeftHandThumb3": Quaternion(-0.02394066, -0.062305097, -0.27905157, 0.9579537),
	"LeftLeg": Quaternion(-0.09301259, -0.009112061, 0.007745978, 0.9955932),
	"LeftShoulder": Quaternion(-0.55960107, -0.42699814, 0.5741738, -0.41814324),
	"LeftToeBase": Quaternion(0.25020054, -0.047112226, 0.015167255, 0.96692824),
	"LeftUpLeg": Quaternion(0.046894327, 0.61008114, 0.75336665, -0.24091634),
	"Neck": Quaternion(0.24226001, 0.045884937, -0.056941018, 0.96745145),
	"RightArm": Quaternion(0.25336307, -0.037212927, -0.16652071, 0.95220447),
	"RightFoot": Quaternion(0.116774395, -0.20824212, 0.14550348, 0.96011865),
	"RightForeArm": Quaternion(0.13390674, 0.037306488, -0.8785598, 0.45695707),
	"RightHand": Quaternion(0.08687562, -0.0871472, -0.011744615, 0.9923307),
	"RightHandIndex1": Quaternion(0.33716023, 0.0029707067, 0.06101315, 0.9394635),
	"RightHandIndex2": Quaternion(0.66708803, -1.5779935e-05, 0.12288111, 0.73477465),
	"RightHandIndex3": Quaternion(0.463361, 5.518711e-05, 0.08537875, 0.88204706),
	"RightHandMiddle1": Quaternion(0.33736175, -0.00012028369, 0.05990167, 0.9394673),
	"RightHandMiddle2": Quaternion(0.6678793, -6.442462e-06, 0.11850167, 0.7347752),
	"RightHandMiddle3": Quaternion(0.46391025, 2.5680136e-05, 0.08231796, 0.8820493),
	"RightHandPinky1": Quaternion(0.33589935, 0.02140794, 0.06761987, 0.9392235),
	"RightHandPinky2": Quaternion(0.66173834, 4.6875983e-05, 0.14901926, 0.7347759),
	"RightHandPinky3": Quaternion(0.45964098, -1.5433374e-05, 0.10353796, 0.88204885),
	"RightHandRing1": Quaternion(0.3367326, 0.0094642, 0.06334836, 0.9394193),
	"RightHandRing2": Quaternion(0.6653181, 6.5685e-06, 0.13211699, 0.7347768),
	"RightHandRing3": Quaternion(0.46212828, 1.665802e-05, 0.09177317, 0.8820517),
	"RightHandThumb1": Quaternion(0.15285686, -0.081459805, -0.18240714, 0.96784645),
	"RightHandThumb2": Quaternion(0.024849497, -0.0033167074, 0.17858121, 0.98360574),
	"RightHandThumb3": Quaternion(-0.022815423, -0.0082893055, 0.2652829, 0.96386504),
	"RightLeg": Quaternion(-0.884551, 0.021019654, -0.041654453, 0.46410424),
	"RightShoulder": Quaternion(0.5477856, -0.4505973, 0.49668714, 0.50019497),
	"RightToeBase": Quaternion(0.27944702, 0.047283042, -0.015358809, 0.9588732),
	"RightUpLeg": Quaternion(-0.081049815, 0.5185195, 0.81101674, 0.2584964),
	"Spine": Quaternion(0.08629036, 0.1863949, -0.08494887, 0.9749844),
	"Spine1": Quaternion(0.07477863, 0.19776502, -0.01088528, 0.97733253),
	"Spine2": Quaternion(0.045393437, 0.08023417, -0.047006093, 0.9946318)
}

var m
var stealth: bool
var idle: Vector3
var screen: MeshInstance3D
var rim: DirectionalLight3D
var original_mask: int
var facing: Basis
var lens: Transform3D
var center: Vector3
var exit: Vector3

func _init(menu,film):
	m=menu
	stealth=film=="stealth"
	original_mask=m.eye.cull_mask
	if stealth:
		center=Vector3(211.23,106.81,-264.68)
		facing=Basis(Vector3.BACK,.63)*Basis(Vector3.UP,.06)
		lens=Transform3D(Basis(Vector3(-.991984,-.089068,-.089637),Vector3(-.075796,.986975,-.141901),Vector3(.101108,-.13397,-.985814)),Vector3(212.73,106.42,-268.58))
		exit=Vector3.LEFT.rotated(Vector3.UP,PI/8.)
	else:
		center=Vector3(174.,171.2,-262.96)
		facing=Basis(Vector3.UP,PI+1.32+.46)*Basis(Vector3.RIGHT,-.97)
		lens=Transform3D(Basis(Vector3(-.248174,0.,.968715),Vector3(.190638,.980445,.048839),Vector3(-.949772,.196794,-.243321)),Vector3(170.5635,172.1493,-264.3875))
		exit=Vector3.BACK
	m.key.global_position=center+(lens.origin-center).normalized()*1.4+Vector3.UP*.32
	m.key.layers |= 2
	m.key.light_energy=.75
	# The set camera excludes layer 1, including the city lights.
	rim = DirectionalLight3D.new()
	m.stage.add_child(rim)
	rim.layers = 2
	rim.light_cull_mask = 2
	rim.light_color = Color("99cfff")
	rim.light_energy = 1.12
	rim.global_basis = Basis.looking_at(lens.basis.z - lens.basis.x - Vector3.UP*.5)
	var path="/tmp/locker-set.jpg"
	if OS.has_feature("ios"):path=OS.get_executable_path().get_base_dir().path_join("City/"+film+"-set.jpg")
	if not FileAccess.file_exists(path):return
	var image=Image.load_from_file(path)
	if not image or image.is_empty():return
	screen=MeshInstance3D.new()
	screen.mesh=QuadMesh.new()
	screen.layers=2
	var texture = ImageTexture.create_from_image(image)
	if stealth:
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.disable_fog=true
		mat.albedo_texture=texture
		screen.material_override=mat
	else:
		screen.material_override=exit_material(texture,true,m.game._reduced)
	m.eye.add_child(screen)
	screen.position.z=-7. if stealth else -5.15

static func exit_material(texture: Texture2D, baked: bool, quiet: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ballistic_exit.gdshader")
	mat.set_shader_parameter("art",texture)
	mat.set_shader_parameter("baked_set",baked)
	mat.set_shader_parameter("quiet",quiet)
	return mat

# Integrate a smooth ramp from a held frame to 1x. Sample by absolute time
# because the loading warmup visits the last frame before returning to zero.
static func fall_phase(menu) -> float:
	var t := clampf(menu.departure/menu.RELEASE,0.,1.)
	var seconds: float = PHASE + menu.RELEASE*t*t*t*(1.-.5*t)
	return fposmod(seconds,maxf(.001,menu.hero.player.current_animation_length))

static func develop(menu, material: ShaderMaterial) -> void:
	var seconds := maxf(0.,menu.departure)
	if material: material.set_shader_parameter("elapsed",seconds)
	var amount := smoothstep(.54,menu.RELEASE,seconds)
	var ink = menu.eye.get_node_or_null("ComicInk")
	if ink:
		ink.visible = amount>0. and menu.game.needs_screen_pass()
		ink.material_override.set_shader_parameter("opening_mix",amount)
	if menu.game._effects_layer:
		menu.game._effects_layer.modulate.a = amount
		if menu.game._present and menu.game.fx == menu.game._present:
			menu.game.fx.set_shader_parameter("ink_opacity",amount if menu.game._vignette else 0.)

func blocked(event):
	return event is InputEventKey and event.keycode==KEY_V

func attach():
	var h=m.hero
	h.player.stop(true)
	h.play_motion("fall",1.,true,0)
	h.reset_web_pose()
	h.player.seek(PHASE,true)
	h.player.pause()
	idle=h.rig.get_bone_global_pose(h.hips).origin

func ui(dt):
	m.grid.visible=m.departure<.37
	m.grid.display(minf(m.age,1.18-maxf(m.departure,0.)*3.25),dt)

func sample():
	var h=m.hero
	var rig=h.rig
	var u=smoothstep(0.,1.,m.departure/m.RELEASE)
	rig.reset_bone_poses()
	h.player.seek(PHASE if stealth else fall_phase(m),true)
	if not stealth:
		develop(m,screen.material_override if screen else null)
		var fill = 1.-smoothstep(.16,.81,m.departure)
		m.key.light_energy = .75*fill
		rim.light_energy = 1.12*fill
	if stealth and u<1.:
		for name in KICK:
			var joint=h.bone(name)
			if joint>=0:rig.set_bone_pose_rotation(joint,KICK[name].slerp(rig.get_bone_pose_rotation(joint),u))
	var pivot=center+Vector3(-5.5*u*u,1.25*sin(PI*u)-.7*u,0.) if stealth else center
	if not stealth:
		# Ease into the same 12 m/s forward, 3.8 m/s down velocity as traversal.
		var t := clampf(m.departure/m.RELEASE,0.,1.)
		pivot += (exit*12.-Vector3.UP*3.8)*(m.RELEASE*.25*t*t*t*t)
	h.global_basis=facing.slerp(Basis.looking_at(-exit),u)
	h.global_position+=pivot-rig.to_global(rig.get_bone_global_pose(h.hips).origin)
	var offset=(lens.origin-center).slerp(Vector3.UP-exit*3.6,u)
	m.eye.global_position=pivot+offset
	var mark=lens.origin-lens.basis.z*lens.origin.distance_to(center)
	m.eye.look_at(pivot+(mark-center)*(1.-u))
	m.eye.rotate_object_local(Vector3.BACK,(-.09 if stealth else 0.)*(1.-u))
	m.eye.fov=lerpf(35. if stealth else 33.,50.,u)
	if screen:
		# Match the film's center crop without changing the gameplay viewport.
		var aspect: float = m.eye.get_viewport().get_visible_rect().size.aspect()
		var crop := clampf(aspect/1.6,1.,1.25)
		m.eye.fov = rad_to_deg(2.*atan(tan(deg_to_rad(m.eye.fov*.5))/lerpf(crop,1.,u)))
		if stealth: screen.transparency=smoothstep(0.,.32,u)
		else: screen.visible=m.departure<.69
		m.eye.cull_mask=2 if u<=0. else original_mask

func fit_set():
	if screen:
		var aspect: float = m.eye.get_viewport().get_visible_rect().size.aspect()
		screen.mesh.size = Vector2(1.6,1.) * maxf(1.,aspect/1.6) * (-2.004*screen.position.z) * tan(deg_to_rad(m.eye.fov*.5))

func release(pelvis):
	m.eye.cull_mask=original_mask
	if screen:screen.queue_free()
	if stealth:
		m.player.leave_hanging_start(pelvis-m.hero.global_basis*idle,exit,PHASE)
	else:
		m.player.leave_hanging_start(m.hero.global_position,exit,fall_phase(m))
