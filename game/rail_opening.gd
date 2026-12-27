extends "res://opening_shot.gd"
# Lay the railway out relative to the real locker. Both scenes use the
# same player, camera and world coordinates all the way to the grip.
const LANDING=Vector3(-7.,52.,32.)
const RAIL_LAYER=1 << 16
const END=13.89
const WEB_END=13.30
# One clock for pose, dolly, web travel and train. Keep constant playback
# speed through the catch and stop so the time ramp cannot restart the cab.
const TIMING=[
	[0.,0.],[.32,.39],[.77,1.06],[1.03,1.42],[1.39,1.98],[1.94,3.01],
	[2.39,3.84],[2.84,4.5],[3.28,5.16],[3.78,5.88],[4.03,6.11],
	[4.54,7.14],[5.,8.06],[5.63,9.42],[6.16,10.25],
	[6.76,10.85],[7.58,11.67],[8.47,12.56],[9.48,13.57],
	[9.84,14.13],[10.07,14.42],[10.52,14.83],[10.82,15.34],
	[11.65,17.26],[12.32,18.03],[13.30,18.86],[13.89,19.08]]

# v = v0 * (1-u²)². Integrate it so position, velocity and acceleration
# all meet the stationary rail mark continuously. Both sets of webs have
# arrived before the load begins. The last metre takes the longest.
const BITE=11.54
const HALT=13.43
const SPEED=16.
func cab(t):
	var duration=HALT-BITE
	if t<=BITE:
		var lead=BITE-t
		return -SPEED*(duration*8./15.+lead)-.47*pow(maxf(0.,lead-1.18),2.)
	if t>=HALT:return 0.
	var u=(t-BITE)/duration
	return -SPEED*duration*(8./15.-u+2.*u*u*u/3.-pow(u,5.)/5.)

var glass
var lens_center
var reflection
var reflected_eye
var mirror
var original_glass

func prepare_lenses():
	for item in h.model.find_children("*","MeshInstance3D",true,false):
		if item.mesh.surface_get_material(0).resource_name!="WHITE":continue
		glass=item
		var bounds=AABB()
		var count=0
		for v in item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if v.x>.004:
				bounds=AABB(v,Vector3.ZERO) if count==0 else bounds.expand(v)
				count+=1
		lens_center=bounds.get_center()
		break
	if not glass:return
	reflection=SubViewport.new()
	reflection.size=Vector2i(624,416)
	reflection.world_3d=eye.get_world_3d()
	reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
	street.add_child(reflection)
	reflected_eye=Camera3D.new()
	reflection.add_child(reflected_eye)
	reflected_eye.far=110.
	reflected_eye.cull_mask=RAIL_LAYER
	reflected_eye.fov=43.
	mirror=ShaderMaterial.new()
	mirror.shader=preload("res://rail_lenses.gdshader")
	mirror.set_shader_parameter("train",reflection.get_texture())
	mirror.set_shader_parameter("center",lens_center)
	original_glass=glass.material_override

func reflect_train(t):
	if not glass:return
	if t<4.85 or t>=6.65:
		reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
		glass.material_override=original_glass
		return
	glass.material_override=mirror
	reflection.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var head=h.bone("Head")
	var world=rig.global_transform*rig.get_bone_global_pose(head)*rig.get_bone_global_rest(head).affine_inverse()
	var nose=origin+street.train.position+U*1.88
	reflected_eye.global_position=nose+Vector3(2.65,.89,5.75)
	reflected_eye.look_at(nose)
	mirror.set_shader_parameter("local_head",world.affine_inverse())
	mirror.set_shader_parameter("alert",.88*sm(5.24,5.61,t)-.39*sm(5.64,6.,t))
	mirror.set_shader_parameter("reveal",sm(5.18,5.81,t)*(1.-sm(6.03,6.6,t)))

func _init(host):
	street=preload("res://rail_set.gd").new()
	menu=host
	eye=menu.eye
	far_plane=eye.far
	near_plane=eye.near
	original_mask=eye.cull_mask
	origin=menu.HIPS-LANDING
	h=menu.hero
	hang=menu.hang
	rig=h.rig
	menu.game.city.add_child(street)
	street.global_position=origin
	street.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	street.build()
	for strand in street.wires: strand.set_cinematic_suit(h.index)
	var district=preload("res://opening_facades.gd").new(2,menu.game.city._sun.global_basis.z)
	for block in street.blocks:district.finish(block)
	for lamp in [menu.game.city._sun,menu.game.city._fill]:
		light_layers[lamp]=lamp.layers
		lamp.layers |= RAIL_LAYER
	for part in street.find_children("*","VisualInstance3D",true,false):
		part.layers=RAIL_LAYER
	eye.cull_mask=RAIL_LAYER|2
	original_grade=menu.side_flip.grade.material
	grade=ShaderMaterial.new()
	menu.side_flip.grade.material=grade
	menu.side_flip.grade.material.shader=preload("res://rail_grade.gdshader")
	menu.logo.hide()
	menu.grid.hide()
	menu.plate.hide()
	if h.LABELS[h.index]=="Peter": prepare_lenses()
	for key in ["RunJump","JumpAttackDescLand","SuperRunJump","WireSwing","WireAttack","SuperLand","Stand"]:
		sample_attack(key,0.)
	advance(0.)

func close():
	menu.side_flip.grade.material=original_grade
	reflect_train(END)
	eye.cull_mask=original_mask
	for lamp in light_layers: lamp.layers=light_layers[lamp]
	street.hide()
	street.queue_free()
	eye.far=far_plane
	eye.near=near_plane
	menu.stage.show()
	menu.grid.show()
	menu.logo.show()
	menu.update_locker(0.)
	h.show()

func advance(dt):
	clock=minf(END,clock+dt)
	var t=ch(TIMING,clock)
	# Develop the real title over the last part of the landing. Keep its
	# reveal clock, idle breath and sheen running across the handoff.
	menu.age=maxf(0.,clock-(END-1.25))
	if menu.age>0.:
		menu.grid.show()
		menu.logo.show()
		menu.update_locker(dt)
	for wire in street.wires:wire.hide()
	# The lens is pitched into clear sky as the rider clears the rooftops.
	# From here the live skyline and crane can enter from below.
	# Keep sub-centimetre depth separation on the track and roof surfaces.
	# Only use the macro near plane while the lens fills the frame.
	eye.near=lerpf(.19,near_plane,maxf(sm(5.18,5.81,t)*(1.-sm(6.12,6.7,t)),sm(16.,16.55,t)))
	if t>=16.56:
		eye.cull_mask=original_mask & ~RAIL_LAYER
		eye.far=far_plane
	else:
		eye.far=335.
		eye.cull_mask=RAIL_LAYER|2
	h.global_position=origin
	var z=cab(t)
	if t<16.56:street.update(t,z)
	if t<6.06: approach(t)
	elif t<11.19: chase(t,z)
	elif t<13.64: brakes(t,z)
	else: escape(t)
	if t<6.84:reflect_train(t)
	var settle=sm(16.18,18.86,t)
	var sun=Vector2(.73+.18*sm(7.4,13.,t),.127)
	var final_sun=Vector2(.71+.16/menu.size.aspect(),.079)
	grade.set_shader_parameter("source",sun.lerp(final_sun,settle))
	grade.set_shader_parameter("rush",.24+.7*sm(2.5,3.6,t)-.94*sm(3.8,4.6,t)+sm(6.2,8.93,t)-sm(10.,11.,t)+sm(13.7,14.33,t)-.65*sm(14.33,14.62,t)+.64*sm(14.88,16.,t))
	grade.set_shader_parameter("strength",1.1-.96*sm(4.8,5.84,t)+.26*sm(6.1,8.3,t)+.81*sm(13.,14.5,t))
	grade.set_shader_parameter("settle",settle)
	return clock>=END

# Enter low on the first cap, compress on the second, then clear the
# third in a long bound. Horizontal travel continues through each plant.
const APPROACH=[
	[0.,-10.,19.43,-166.31],[.16,-10.,19.34,-166.06],[.32,-9.96,19.87,-165.36],
	[.74,-9.04,23.69,-158.84],[1.17,-8.09,21.19,-151.71],
	[1.26,-8.,20.81,-151.05],[1.36,-8.,20.74,-150.70],[1.51,-7.91,21.25,-149.97],
	[2.02,-7.05,25.72,-140.78],[2.47,-5.86,23.55,-132.46],
	[3.16,-4.27,15.67,-120.39],[3.57,-4.53,13.12,-114.81],
	[4.01,-6.43,15.44,-108.53],[4.30,-8.64,16.94,-104.92],
	[4.49,-9.23,16.56,-103.68],[4.61,-9.32,16.34,-103.45],[4.86,-9.32,16.37,-103.45],
	[5.34,-9.32,16.31,-103.45],[6.2,-9.32,16.306,-103.45]]

const DOLLY=[
	[0.,3.25,1.15,9.3,39.,-.052],[.59,1.4,.1,5.91,37.,.021],[1.25,.72,.5,4.08,40.,.052],
	[1.93,2.31,-.32,4.06,46.,-.06],[2.4,3.31,.59,3.18,48.,-.05],[3.09,3.68,.79,1.75,55.,.125],
	[3.68,2.8,-1.,2.7,52.,.15],[4.42,1.85,.34,2.45,39.,-.071],[4.98,1.01,.36,1.92,31.,-.035],
	[5.49,.54,.18,1.25,25.,.011],[5.89,.062,.024,.292,24.,.0],[6.06,.056,.025,.26,23.,.0],
	[6.37,.76,.39,.54,40.,-.06],[6.82,1.68,1.49,-.68,54.,-.096],
	[7.35,1.28,1.63,-2.14,54.,-.036],[7.8,.34,1.19,-2.98,47.,.036],
	[8.44,.21,.97,-3.64,43.,.02],[9.37,1.27,1.12,-4.31,53.,.05],
	[9.81,-.37,1.87,-4.84,51.,.14],[10.36,-3.61,1.01,-.73,55.,.13],
	[10.73,-2.14,.26,3.31,47.,-.051],[10.99,-1.15,-.10,3.06,43.,-.063],
	[11.16,-.76,.08,2.78,44.,-.039],[11.54,.26,.08,2.76,39.,.015],[11.94,.93,.16,2.35,37.,.041],
	[12.27,.08,.05,2.28,35.,.01],
	[12.91,-1.39,.086,2.42,37.,-.046],[13.43,-3.82,.86,5.17,44.,-.066],
	[13.64,-2.,-.461,6.221,42.,-.04],[14.14,-.19,.52,4.94,42.,-.068],
	[14.47,.69,.19,4.08,38.,-.117],[14.7,1.58,-.016,3.83,36.8,-.167],
	[15.05,2.71,-.51,2.98,39.,-.237],[15.51,3.51,-.96,2.6,47.,-.26],[15.96,2.7,-2.65,1.6,51.,-.238],
	[16.53,.61,-4.7,1.18,32.,-.13],[16.91,-.26,-3.33,1.89,40.,.031],
	[17.51,-2.75,-.81,3.48,41.,.062],[18.03,-2.86,.11,3.31,32.,.017],
	[19.08,-2.82,.23,2.09,22.4,0.]]

func approach(t):
	var pos=path(APPROACH,t)
	venom("JumpAttackDescLand",.677+.117*sm(.09,.37,t),PI-.13)
	gaze(PI-.1,.12,.01,.91)
	if t>.14: transition("RunJump",.17+.54*prog(.21,1.19,t),PI-.13,sm(.14,.43,t),.11,-.08)
	if t>.9: transition("JumpAttackDescLand",.59+.115*sm(1.02,1.42,t),PI-.09,sm(.9,1.26,t))
	if t>1.34: transition("SuperRunJump",.19+.33*prog(1.36,2.72,t),PI-.19,sm(1.34,1.66,t),.19,-.16)
	if t>1.68:
		# Fold the trailing knee at the crest and extend through the dive.
		var fold=sm(1.68,1.98,t)*(1.-sm(2.16,2.62,t))
		var inv=rig.global_basis.inverse()
		h.aim_leg(true,inv*Vector3(.4,.18,.82),inv*Vector3(.08,-.91,-.47),.74*fold)
		h.aim_leg(false,inv*Vector3(-.22,-.68,-.86),inv*Vector3(.1,-.15,-1.),.83*fold)
	if t>2.34:transition("WireSwing",.056+.66*prog(2.48,4.33,t),PI-.36+.82*sm(3.39,4.23,t),sm(2.34,2.94,t),-.14,-.22)
	if t>4.04:
		var old=take_pose()
		perch(t)
		mix_in(old,1.-sm(4.04,4.51,t))
	align(pos)
	# Settle the soles onto the exact copper cap heights before pushing off.
	var touch=1.-sm(.23,.36,t)
	var deck=19.
	if t>.9:
		touch=sm(1.06,1.24,t)*(1.-sm(1.39,1.57,t))
		deck=20.4
	if t>4.:
		touch=sm(4.31,4.56,t)
		deck=16.
	if touch>0.:
		var low=minf(minf(bone("LeftFoot").y,bone("RightFoot").y)-.075,minf(bone("LeftToeBase").y,bone("RightToeBase").y)-.037)
		pos.y+=(deck-low)*touch
		align(pos)
	var hold=sm(2.67,2.98,t)*(1.-sm(3.93,4.16,t))
	if hold>0.:
		var pin=Vector3(11.86,29.,-114.)
		h.align_grip(true,origin+pin,.84,hold*.92)
		web(true,pin,hold)
	photograph(t,pos)

func photograph(t,pos):
	var arm=path(DOLLY,t)
	var focus=pos+U*.14
	if t>4.51 and t<7.32:
		var head=h.bone("Head")
		var socket=rig.get_bone_global_pose(head)*rig.get_bone_global_rest(head).affine_inverse()
		var target=bone("Head")+(rig.global_basis*socket.basis)*Vector3(.013,.083,.079)
		focus=focus.lerp(target,sm(4.51,5.54,t)*(1.-sm(6.18,7.32,t)))
	var aim=focus
	if t>6.44 and t<10.58:
		# Orbit around the same shoulder. Follow his gaze from the cab to the
		# burning gap, then catch up with the dive before the wire attack.
		var cab=street.train.position+U*1.96
		var threat=cab.lerp(Vector3(0.,-.72,6.),sm(8.01,9.52,t))
		var toward=(threat-focus-arm).normalized()
		var pan=sm(6.61,7.44,t)*(1.-sm(9.62,10.43,t))
		aim=focus+arm+(-arm).slerp(toward*arm.length(),pan*.91)
	elif t>=11.:
		aim+=path([[11.,0.,0.,0.],[12.14,0.,-.02,0.],[12.82,0.,.02,.39],[13.37,0.,-.47,.54],
			[13.64,0.,-.388,.38],[14.,.35,-.09,0.],[14.58,.53,-.165,0.],
			[14.88,.52,-.164,0.],[15.8,-.05,-.14,0.],[16.5,0.,-.14,0.]],t)
	# Absorb the first impact and track the torso as the train compresses.
	var recoil=sm(10.94,11.075,t)*(1.-sm(11.075,11.37,t))
	arm+=Vector3(-.043,.061,-.175)*recoil
	aim.y+=.068*sm(11.27,11.87,t)*(1.-sm(12.1,12.56,t))
	var punch=sm(8.99,9.59,t)*(1.-sm(9.61,10.24,t))
	camera(focus+arm,aim,ch(DOLLY,t,4)-21.*punch,ch(DOLLY,t,5))

const PURSUIT=[
	[6.06,-9.32,16.51,-103.45],[7.59,-9.32,16.52,-103.45],[7.91,-8.75,16.72,-102.46],[8.39,-5.,19.8,-93.],
	[9.44,-3.1,7.1,-69.],[9.81,-2.95,4.5,-54.],[10.32,.4,6.61,-32.4],
	[10.59,.23,4.75,-25.94],[10.82,.07,2.68,-23.96],[11.19,0.,1.96,-18.76]]

func chase(t,z):

	perch(t)
	if t>7.72: transition("SuperRunJump",.238+.208*sm(7.74,8.79,t),PI-.41,sm(7.72,8.14,t),.4)
	if t>8.32: transition("WireSwing",.045+.67*prog(8.32,10.12,t),PI-.13,sm(8.32,8.81,t),-.175,-.24)
	if t>9.52: transition("WireAttack",.19+.55*prog(9.9,10.85,t),TAU,sm(9.52,10.09,t),-.23,.21)
	if t>10.28:
		var prev=take_pose()
		brace(t)
		mix_in(prev,1.-sm(10.28,10.91,t))
	var pos=path(PURSUIT,t)-U*.107*(1.-sm(7.75,8.09,t))
	# Sweep around the nose, lead with the left boot, then catch the cab.
	# Match longitudinal speed before the feet touch. Preserve the approach
	# arc in height while the outside shoulder comes around the car.
	var at=contact(t,z)
	pos.z=lerpf(pos.z,at.z,sm(9.56,10.54,t))
	pos=pos.lerp(at,sm(10.36,10.93,t))
	align(pos)
	if t>10.82: brake_lines(t)
	var hold=sm(8.49,8.82,t)*(1.-sm(9.42,9.69,t))
	var pin=Vector3(-11.85,27.,-56.)
	h.align_grip(false,origin+pin,.76,hold)
	web(false,pin,hold)
	var second=sm(10.04,10.24,t)*(1.-sm(10.42,10.69,t))
	web(true,Vector3(11.86,13.,-16.),second,1)
	photograph(t,pos)

# The hips yield on impact. Keep a low centre of mass through both casts,
# transfer the pull between shoulders, then sink into the final sustained draw.
const CONTACT=[
	[10.28,.32,4.87,1.51],[10.64,.12,3.62,.91],[10.9,.06,2.12,.45],
	[11.07,-.048,1.63,.245],[11.31,-.092,1.856,.297],
	[11.54,.064,1.891,.291],[11.84,.099,1.865,.246],
	[12.18,-.059,1.811,.263],[12.46,-.103,1.776,.296],
	[12.82,.036,1.735,.313],[13.13,.009,1.721,.307],
	[13.32,.005,1.764,.28],[13.49,0.,1.85,.265],[13.64,0.,1.72,.252]]


func contact(t,z):
	return path(CONTACT,t)+B*z

# Solve both legs to the moving sill. Plant a boot early on one side and
# keep each ankle fixed through the recoil instead of sinking with the hips.
func plant(left,root,side,w):
	var prefix="Left" if left else "Right"
	var hip=bone(prefix+"UpLeg")
	var knee=bone(prefix+"Leg")
	var ankle=bone(prefix+"Foot")
	var a=hip.distance_to(knee)
	var b=knee.distance_to(ankle)
	var delta=Vector3(side*.319,1.142,.117)-root-(hip-bone("Hips"))
	var d=clampf(delta.length(),.14,a+b-.003)
	var axis=delta.normalized()
	var x=(a*a-b*b+d*d)/(2.*d)
	var pole=Vector3(side*.34,.08,1.).slide(axis).normalized()
	var thigh=axis*x+pole*sqrt(maxf(.0,a*a-x*x))
	var inv=rig.global_basis.inverse()
	h.aim_leg(left,inv*thigh,inv*(axis*d-thigh),w)
	var foot=h.bone(prefix+"Foot")
	var toe=h.bone(prefix+"ToeBase")
	if toe>=0:h.aim_joint(foot,h.limb_direction(foot,toe),inv*Vector3(side*.29,-.54,.95),w)

# The lead wrist fires first. The second hand takes up the slack before
# the cab loads both lines. Keep the elbows behind the fists on each draw.
func strain(t):
	return sm(11.45,12.95,t)*(1.-sm(13.23,13.58,t))

func brace(t):
	var load=strain(t)
	var shock=sm(10.84,11.06,t)*(1.-sm(11.07,11.33,t))
	var throw_left=sm(10.89,11.16,t)*(1.-sm(11.17,11.42,t))
	var throw_right=sm(11.18,11.42,t)*(1.-sm(11.44,11.78,t))
	# Load alternately against the anchored left and right shoulders. The
	# opposing rib cage and hip turns leave the boots planted on the step.
	var left_draw=sm(11.66,12.09,t)*(1.-sm(12.1,12.44,t))
	var right_draw=sm(12.14,12.54,t)*(1.-sm(12.55,12.9,t))
	var strain_twist=left_draw-right_draw
	var rebound=sm(11.42,11.72,t)*(1.-sm(11.78,12.12,t))
	var flex=sm(10.68,10.98,t)
	var twist=-.54*(1.-flex)+.42*throw_left-.47*throw_right-.39*strain_twist
	var roll=-.18*(1.-flex)+.12*shock+.14*(throw_left-throw_right)+.127*strain_twist
	var curve=lerpf(-.31,.205,flex)+.58*shock-.128*rebound+.76*load+.136*(left_draw+right_draw)
	var strain_ripple=load*(.014*sin(t*36.)+.008*sin(t*47.+.3))
	venom("Stand",.4,PI)
	var side=menu.side_flip
	for i in 6:
		var k=[.085,.36,.71,1.,1.,1.][i]
		var joint=["Hips","Spine","Spine1","Spine2","LeftShoulder","RightShoulder"][i]
		var counter=twist*(1.35*k-.35)
		var blade=0.
		if i>=4:
			var lead=left_draw if i==4 else right_draw
			blade=(1. if i==4 else -1.)*(.19*lead+.16*load-.11*rebound)
		side._face(joint,Basis(B,(roll+strain_ripple)*k)*Basis(U,counter+blade)*Basis(R,curve*k))
	for j in 2:
		var x=1.-2.*j
		var local=contact(t,0.)
		h.aim_leg(j==0,Vector3(x*.34,-.41,.87),Vector3(x*.1,-.95,-.59),1.)
		plant(j==0,local,x,sm(10.65+.07*j,10.945+.065*j,t))
		var beat=t-j*.226
		var cast=sm(11.045,11.22,beat)
		var gather=sm(10.71,11.04,beat)
		var caught=sm(11.31,11.59,beat)
		var pull=left_draw if j==0 else right_draw
		var release=sm(13.38,13.75,beat)
		var lockout=sm(12.75,13.15,t)*(1.-sm(13.2,13.56,t))
		var power=clampf(.48*load+.62*pull+.36*lockout,0.,1.)
		var arm=Vector3(.91,-.04,.21).lerp(Vector3(-.15,-.25,.58),gather)
		arm=arm.lerp(Vector3(1.,.15,-.065),cast)
		arm+=Vector3(-.04,-.17,-.13)*caught+Vector3(-.58,-.44,.75)*power
		arm+=Vector3(-.36,-.47,.37)*release
		var bend=Vector3(.18,-.47,-.19).lerp(Vector3(.61,-.72,-.47),gather)
		bend=bend.lerp(Vector3(.016,-.10,-.055),cast)
		bend+=Vector3(.37,-.08,-.59)*power+Vector3(.08,-.135,-.19)*release
		arm.x*=x
		bend.x*=x
		reach(j,arm,bend,1.)
		var wrist=(arm-bend).normalized()
		var direction=wrist.lerp(Vector3(x,.035,-.14),(.83-.45*power)*cast)
		side._hand(j==0,direction,Vector3(0.,.72,-.55),-x*(.94-.82*cast+1.02*caught))
		# Fold the thumb around the index knuckle when the line bites.
		var hand="LeftHand" if j==0 else "RightHand"
		var thumb=h.bone(hand+"Thumb1")
		var tip=h.bone(hand+"Thumb2")
		var thumb_end=h.bone(hand+"Thumb3")
		var index=h.bone(hand+"Index2")
		var middle=h.bone(hand+"Middle2")
		if mini(mini(thumb,tip),mini(thumb_end,mini(index,middle)))>=0:
			var lock=clampf(1.-cast+caught,0.,1.)
			h.aim_joint(thumb,h.limb_direction(thumb,tip),h.limb_direction(thumb,index),.49+.37*lock)
			h.aim_joint(tip,h.limb_direction(tip,thumb_end),h.limb_direction(tip,middle),.4+.48*lock)
		if cast>caught:
			for digit in ["Middle","Ring"]:
				var first=h.bone(("LeftHand" if j==0 else "RightHand")+digit+"1")
				if first>=0:h.rotate_joint(first,B,-x*.89*(cast-caught))
	var chin=.11+.8*shock-.16*rebound+1.23*load+.23*left_draw-.15*right_draw-.23*sm(13.18,13.55,t)
	gaze(PI+.83*twist+.18*(throw_left-throw_right),chin+strain_ripple,.68*roll,.985)

func brakes(t,z):
	brace(t)
	var pos=contact(t,z)
	align(pos)
	brake_lines(t)
	photograph(t,pos)

func brake_lines(t):
	for j in 2:
		var finger="LeftHandMiddle1" if j==0 else "RightHandMiddle1"
		var palm=bone(finger) if h.bone(finger)>=0 else h.wrist_position(j==0)-origin
		street.brake_bundle(j,palm,t)

# A travelling pendulum through the slow beat. The reach opens first,
# then the trailing foot crosses the body and the free arm sweeps back.
func swing_through(t):
	var side=menu.side_flip
	var u=prog(13.86,15.7,t)
	var open=sm(13.96,14.86,t)
	var tuck=sm(14.65,15.42,t)
	var wind=sin(PI*u)
	var roll=-.29-.42*wind+.51*tuck
	var yaw=.24+.87*u
	venom("WireSwing",.25+.44*u,PI-yaw,-.11+.38*tuck,roll)
	for i in 6:
		var k=[0.,.32,.67,1.,1.,1.][i]
		side._face(["Hips","Spine","Spine1","Spine2","LeftShoulder","RightShoulder"][i],Basis(U,(k-.5)*(.72-.81*u))*Basis(R,.45-.73*open+.62*tuck)*Basis(B,.17*(1.-k)))
	reach(0,Vector3(.31-.37*u,1.,.57-.66*u),Vector3(.06,-.06,-.26+.25*open),1.)
	reach(1,Vector3(-.93,.27-.99*u,-.66+1.18*u),Vector3(-.12,-.28+.22*wind,-.2),.98)
	side._hand(true,Vector3(.22,1.,0.),Vector3(-.17,0,-1.),-1.21)
	h.aim_leg(true,Vector3(.39-.51*u,-1.+.7*tuck,.45-.89*open+1.62*tuck),Vector3(.15,-.36-.58*open,-1.06+.91*open-.87*tuck),.98)
	h.aim_leg(false,Vector3(-.62+.4*u,-.87+.76*open,.07+1.12*open),Vector3(.24,-.71,-1.06+.29*tuck),.98)
	gaze(PI-.12-.69*u,.37-.36*open-.31*tuck,-.22+.26*u,.98)

const EXIT_PATH=[
	[13.64,0.,1.72,.252],[13.78,-.04,1.69,.377],[14.1,-.77,2.72,1.48],
	[14.48,-1.48,2.37,3.34],[14.77,-1.96,2.19,5.21],[15.28,-2.5,3.84,9.5],
	[15.91,-2.,10.6,14.],[16.51,-1.7,29.4,21.2],[17.06,-3.4,44.2,27.],
	[17.53,-6.83,51.1,31.22],[17.96,-7.09,52.192,31.956],
	[18.34,-7.04,51.96,32.01],[18.81,-7.,52.,32.]]

func escape(t):
	var pos=path(EXIT_PATH,t)
	brace(t)
	if t>13.65: transition("RunJump",.18+.33*sm(13.7,14.32,t),PI+.34,sm(13.65,13.97,t),.035,-.18)
	if t>13.91:
		var q=take_pose()
		swing_through(t)
		mix_in(q,1.-sm(13.91,14.43,t))
	if t>15.15: transition("WireSwing",.42+.41*sm(15.15,17.76,t),PI-.45*sm(16.73,17.73,t),sm(15.15,15.86,t),-.17)
	if t>17.12: transition("JumpAttackDescLand",.635+.053*sm(17.6,18.65,t),PI-.83,sm(17.12,17.88,t))
	align(pos)
	if t<14.43: brake_lines(t)
	var anchor=Vector3(10.7,36.,11.3)
	var grip=sm(13.99,14.41,t)*(1.-sm(15.72,16.43,t))
	h.align_grip(true,origin+anchor,1.,grip,true,rig.global_basis.inverse()*Vector3(1.,-.1,-.18))
	web(true,anchor,sm(13.94,14.15,t)*(1.-sm(16.1,16.46,t)),10)
	photograph(t,pos)
	if t>17.41:
		# Use the locker pose itself as the final joint and optical targets.
		var previous=take_pose()
		var lens=eye.global_transform
		var fov=eye.fov
		menu.side_flip.sample(menu.age,0.)
		var rest=bone("Hips")
		var ease=sm(17.41,18.77,t)
		mix_in(previous,1.-ease)
		menu.side_flip._portrait(ease)
		align(pos+(rest-LANDING)*ease)
		var dock=sm(17.53,19.07,t)
		eye.global_transform=lens.interpolate_with(eye.global_transform,dock)
		eye.fov=lerpf(fov,eye.fov,dock)
