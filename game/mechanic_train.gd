extends Node3D
# Browser version of the Midtown practice viaduct. Two instanced draws cover
# the whole structure and train, with the same carriage pitch and roof height.
const LOCATION=Vector3(-3818.716,10.,-4552.673)
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var clock=0.
var velocity=Vector3.ZERO
var vehicle_center=Vector3.ZERO
var body=StaticBody3D.new()
var cars=MultiMeshInstance3D.new()
var parts=[]
var unit=BoxMesh.new()
func piece(p,s,c):
	parts.append([Transform3D(Basis.from_scale(s),p),Color(c)])
func draw_set(inst):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=unit
	mm.instance_count=parts.size()
	for k in parts.size():
		mm.set_instance_transform(k,parts[k][0])
		mm.set_instance_color(k,parts[k][1])
	inst.multimesh=mm
	add_child(inst)
	parts.clear()
func solid(p,s):
	var collider=CollisionShape3D.new()
	collider.shape=BoxShape3D.new()
	collider.shape.size=s
	collider.position=p
	body.add_child(collider)
static var paint:StandardMaterial3D
static func carriage_material():
	if paint:return paint
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.metallic=.34
	mat.roughness=.45
	paint=mat
	return paint
func _ready():
	position=LOCATION
	rotation.y=-.506
	unit.material=carriage_material()
	body.set_meta("semantic_kind","architecture")
	body.set_meta("web_surface",true)
	body.collision_layer=5
	add_child(body)
	piece(-U*.6,Vector3(210,.68,4),"506277")
	solid(-U*.46,Vector3(210.,.98,4.))
	for i in range(-110,111):
		piece(X*i*.9-U*.2,Vector3(.29,.18,3.85),"253044")
		if i%10==0:
			var at=X*i*.9-U*5.5
			var sz=Vector3(.9,10,1.46)
			piece(at,sz,"506277")
			solid(at,sz)
			piece(at+U*4.25,Vector3(1.25,.6,3.8),"46576d")
	for side in [-1.,1.]:
		piece(Z*side*.85-U*.05,Vector3(205,.16,.16),"c4d5dd")
		piece(X*side*102.+U*.26,Vector3(.22,.65,2.6),"c54428")
	draw_set(MultiMeshInstance3D.new())
	for k in range(-2,3):
		var p=X*k*14.7
		piece(p+U*1.58,Vector3(14.3,2.84,2.84),"8899a4")
		piece(p+U*3.08,Vector3(14.21,.2,2.63),"c4d5dd")
		for z in [-1.,1.]:
			var side=p+Z*z*1.43
			piece(side+U*1.99,Vector3(14.26,1.24,.04),"172431")
			piece(side+U*1.23,Vector3(14.28,.21,.06),"1467a8")
			for i in range(-6,7):
				var at=side+X*i*1.025+Z*z*.045
				if i%4==0:
					for j in [-1.,1.]:
						piece(at+U*1.43+X*j*.246,Vector3(.478,2.31,.055),"c4d5dd")
						piece(at+U*1.9+X*j*.246+Z*z*.04,Vector3(.33,.81,.055),"233949")
				else:
					piece(at+U*1.99,Vector3(.89,.94,.04),"315062")
					piece(at+U*2.23+Z*z*.025,Vector3(.89,.025,.02),"c4d5dd")
			for j in 5:piece(side+U*(.47+.12*j),Vector3(14.27,.031,.08),"c4d5dd")
			piece(side+U*2.98,Vector3(14.12,.23,.13),"c4d5dd")
		for i in [-1.,1.]:
			piece(p+X*i*7.16+U*2.,Vector3(.055,.94,2.28),"253449")
			for j in [-1.,1.]:piece(p+X*i*7.16+U*1.20+Z*j*.91,Vector3(.055,.19,.28),"ffe3ab")
			piece(p+X*i*5.45+U*3.195,Vector3(2.75,.03,1.8),"506277")
			for j in 14:piece(p+X*(i*5.45-.99+.15*j)+U*3.215,Vector3(.06,.01,1.55),"172431")
	draw_set(cars)
	advance(0.)
func advance(dt):
	clock+=dt
	var phase_time=clock*.22-.92
	cars.position=X*60.*sin(phase_time)
	vehicle_center=to_global(cars.position)
	velocity=global_basis.x*13.2*cos(phase_time)
func roof(index):
	return {"point":vehicle_center+global_basis.x*14.7*index+U*3.225,"semantic_id":"train/%d"%index,
		"label":"Train","carry":velocity,"train":index,"car":null}
