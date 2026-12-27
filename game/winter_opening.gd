extends "res://opening_shot.gd"
## A continuous midnight run down Lantern Avenue. World travel, animation,
## shutter and dolly share the same retimed clock.
const WEB_END=6.60
const END=7.19
# Optional breathing loop for web loads that outlast the swing.
const IDLE_TAIL=3.2
var recording_tail=false
const LAYER=1 << 16
const LANDING=Vector3(-7.,52.,32.)
# Push straight off the roof, accelerate under the first web, then
# let the orbit breathe only as the second swing clears the lights.
const CLOCK=[
	[0.,.12],[.26,.61],[.61,1.36],[1.31,3.17],[1.69,4.18],[2.12,5.25],
	[2.64,6.23],[2.94,6.75],[3.27,7.34],[3.86,8.87],[4.20,9.46],
	[4.62,9.78],[4.84,10.14],[5.18,10.94],[5.73,11.97],
	[6.06,12.56],[6.57,13.22],[7.19,13.7]]
const ROUTE=[
	[0.,-4.,45.52,-140.24],[.36,-4.03,45.42,-140.18],[.84,-3.64,47.,-137.25],
	[1.34,-2.85,47.88,-132.4],[2.36,.54,36.5,-117.],[3.01,1.75,19.5,-105.],
	[3.67,.4,7.2,-94.],[4.1,-1.1,4.85,-85.],[4.61,-3.31,7.5,-73.],
	[5.23,-5.58,14.67,-59.],[6.13,-6.03,22.12,-40.],[6.55,-5.04,22.6,-32.],
	[7.22,-3.,17.18,-19.],[7.88,-1.37,9.4,-7.5],[8.34,.35,7.26,.1],
	[8.91,2.4,10.26,8.3],[9.59,2.91,18.9,15.46],[10.36,1.07,31.93,21.19],
	[11.24,-3.5,45.51,27.66],[11.97,-6.61,51.8,31.42],[12.33,-7.07,52.14,31.96],
	[12.64,-7.,51.94,32.],[13.25,-7.,52.,32.]]
# Relative camera boom, vertical lens angle and bank. Sweep around the
# free shoulder twice. Keep a nonzero boom through each lateral crossing.
const BOOM=[
	[0.,-.44,.26,1.78,32.,-.035],[.63,-1.88,.36,2.14,32.,-.02],
	[1.25,-3.1,.25,.94,40.,-.125],[1.96,-2.98,1.4,-2.9,50.,-.19],
	[2.81,-1.2,4.93,-3.47,55.,-.105],[3.64,.89,1.81,-4.83,52.,.075],
	[4.23,1.7,-.81,-3.53,52.,.18],[4.95,1.39,-.53,-3.08,47.,.23],
	[5.71,-.55,1.46,-4.29,48.,.064],[6.46,-2.37,1.17,-3.87,47.,-.15],
	[7.32,-4.09,.79,-1.95,49.,-.23],[7.91,-3.87,-.09,1.85,51.,-.21],
	[8.61,-1.27,-.38,4.23,42.,-.16],[9.23,.56,.13,3.94,40.,-.115],
	[9.78,1.74,-.45,3.38,36.,.047],[10.57,3.54,-2.43,1.73,43.,.16],
	[11.09,1.42,-4.55,2.18,45.,.12],[11.52,-.76,-3.85,2.26,43.,.07],
	[12.13,-2.43,-.75,2.84,35.,.013],[12.7,-2.76,.2,2.35,25.,.01],
	[13.48,-2.82,.23,2.09,22.4,0.]]
var edge=DirectionalLight3D.new()
var bounce=OmniLight3D.new()
var snow
var crane_mask: int
func _init(host):
	menu=host
	h=menu.hero
	hang=menu.hang
	rig=h.rig
	eye=menu.eye
	origin=menu.HIPS-LANDING
	original_mask=eye.cull_mask
	near_plane=eye.near
	far_plane=eye.far
	var city=menu.game.city
	snow=city.snowfall
	snow.film=true
	street=preload("res://winter_square.gd").new()
	city.add_child(street)
	street.global_position=origin
	street.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	street.build()
	for strand in street.wires: strand.set_cinematic_suit(h.index)
	street.add_child(edge)
	edge.light_color=Color("9acfff")
	edge.light_cull_mask=2
	edge.rotation_degrees=Vector3(-32.,152.,0.)
	street.add_child(bounce)
	bounce.light_color=Color("ffb363")
	bounce.light_cull_mask=2
	bounce.omni_range=8.
	for part in street.find_children("*","VisualInstance3D",true,false): part.layers=LAYER
	for lamp in [city._sun,city._fill]:
		light_layers[lamp]=lamp.layers
		lamp.layers |= LAYER
	original_grade=menu.side_flip.grade.material
	grade=ShaderMaterial.new()
	grade.shader=preload("res://shaders/winter_grade.gdshader")
	menu.side_flip.grade.material=grade
	menu.logo.hide()
	menu.grid.hide()
	menu.plate.hide()
	menu.stage.hide()
	crane_mask=menu.crane_mesh.layers
	menu.crane_mesh.layers |= LAYER
	advance(0.)

func close():
	menu.side_flip.grade.material=original_grade
	snow.film=false
	menu.crane_mesh.layers=crane_mask
	eye.cull_mask=original_mask
	eye.near=near_plane
	eye.far=far_plane
	for lamp in light_layers: lamp.layers=light_layers[lamp]
	street.hide()
	street.queue_free()
	menu.stage.show()
	menu.grid.show()
	menu.logo.show()
	menu.update_locker(0.)

func advance(dt):
	clock=minf(WEB_END+IDLE_TAIL if recording_tail else END,clock+dt)
	var t=ch(CLOCK,clock)
	var pos=path(ROUTE,t)
	menu.age=maxf(0.,clock-(END-1.25))
	if menu.age>0. and not recording_tail:
		menu.grid.show()
		menu.logo.show()
		menu.update_locker(dt)
	street.wires[0].hide()
	eye.near=.105
	eye.far=320.
	eye.cull_mask=LAYER|2
	if t>9.27:
		menu.stage.show()
	if t>11.24:
		eye.cull_mask=original_mask & ~LAYER
		eye.near=near_plane
		eye.far=far_plane
		menu.stage.show()
	h.global_position=origin
	venom("JumpAttackDescLand",.67+.036*sm(.09,.59,t),PI-.49)
	gaze(PI+.26-.49*sm(.015,.52,t),.24-.35*sm(.03,.56,t),-.09,.93)
	if t>.32:transition("RunJump",.173+.48*prog(.39,1.94,t),PI-.03,sm(.32,.77,t),.14,-.18)
	if t>1.24:transition("SuperRunJump",.31+.37*prog(1.24,3.19,t),PI+.14,sm(1.24,1.99,t),1.31*sm(1.26,2.38,t),-.27)
	if t>2.38:transition("WireSwing",.053+.69*prog(2.67,5.52,t),PI+.25,sm(2.38,3.14,t),-.14,-.29)
	if t>3.:
		var curl=sm(3.,3.93,t)*(1.-sm(4.17,4.83,t))
		var inv=rig.global_basis.inverse()
		h.aim_leg(true,inv*Vector3(.39,-.31,.93),inv*Vector3(-.1,-.81,-.91),curl*.92)
		h.aim_leg(false,inv*Vector3(-.27,-.96,.13),inv*Vector3(-.21,-.62,-.78),curl*.91)
		reach(0,Vector3(.77,-.4,-.88),Vector3(.07,-.26,.15),curl*.85)
	if t>4.92:transition("WireAttack",.055+.73*prog(4.92,7.44,t),PI+.2,sm(4.92,5.59,t),.06,.21)
	if t>6.85:transition("mirror/WireSwing",.033+.69*prog(6.88,10.99,t),PI-.38,sm(6.85,7.67,t),-.13,.27+.29*sm(8.,9.74,t))
	if t>8.59:
		var free=sm(8.59,9.56,t)*(1.-sm(9.85,10.66,t))
		reach(1,Vector3(-.96,-.36+.38*sm(9.22,9.96,t),-.31),Vector3(-.1,-.18,-.17),free)
		var tuck=sm(8.74,9.98,t)
		var inv=rig.global_basis.inverse()
		h.aim_leg(false,inv*Vector3(-.73,.13+tuck*.47,1.),inv*Vector3(.48,-.87,-.92),free)
		h.aim_leg(true,inv*Vector3(-.47,-1.,-.1+tuck*.69),inv*Vector3(-.24,-.83,-.86),free)
		gaze(PI-.23,.11,-.15,free*.84)
	if t>10.06:transition("SuperRunJump",.33+.43*prog(10.15,12.24,t),PI-.43,sm(10.06,10.95,t),-.36,.43)
	if t>11.25:transition("JumpAttackDescLand",.62+.07*sm(11.74,12.66,t),PI-.83,sm(11.25,12.15,t))
	align(pos)
	var first=t<6.18
	var w=sm(2.82,3.28,t)*(1.-sm(4.91,5.39,t)) if first else sm(7.04,7.69,t)*(1.-sm(9.91,10.45,t))
	if w>0.:
		var pin=Vector3(-14.94,37.,-83.) if first else Vector3(21.99,42.,2.7)
		h.align_grip(not first,origin+pin,.94,w,true,rig.global_basis.inverse()*Vector3(-1. if first else 1.,-.13,-.37))
		var hold=take_pose()
		menu.side_flip._hand(not first,(pin-pos).normalized(),Vector3(0.,0.,1.),1.29 if first else -1.29)
		mix_in(hold,1.-w)
		web(not first,pin,w)
	var arm=path(BOOM,t)
	var center=pos+U*(.14+.19*(1.-sm(.4,1.5,t)))
	var pan=sm(5.34,6.16,t)*(1.-sm(6.42,7.43,t))
	center+=Vector3(1.11,-.57,.22)*pan
	camera(pos+arm,center,ch(BOOM,t,4),ch(BOOM,t,5))
	var dock=sm(11.76,13.19,t)
	if t>11.58:
		var pose=take_pose()
		var lens=eye.global_transform
		var fov=eye.fov
		menu.side_flip.sample(menu.age,0.)
		var rest=bone("Hips")
		var ease=sm(11.58,12.98,t)
		mix_in(pose,1.-ease)
		menu.side_flip._portrait(ease)
		align(pos+(rest-LANDING)*ease)
		eye.global_transform=lens.interpolate_with(eye.global_transform,dock)
		eye.fov=lerpf(fov,eye.fov,dock)
	for car in street.cars:
		car[0].position=car[1]+Vector3.BACK*clampf((t-3.5)*4.,-11.,10.)
	edge.light_energy=.86*(1.-dock)
	bounce.position=pos+Vector3(2.26,.24,1.83)
	bounce.light_energy=(1.-dock)*(.42+1.73*sm(5.5,6.74,t)*(1.-sm(8.14,9.28,t)))
	snow.expose(eye,13.25+clock-WEB_END if recording_tail and clock>WEB_END else t,dt)
	menu.side_flip.grade.visible=clock<WEB_END
	grade.set_shader_parameter("strength",1.-dock)
	grade.set_shader_parameter("rush",sm(.41,2.82,t)-.83*sm(4.42,6.21,t)+.83*sm(6.62,8.19,t)-.81*sm(8.7,9.72,t)+.61*sm(9.96,10.92,t)-.8*sm(11.29,12.41,t))
	return clock>=END
