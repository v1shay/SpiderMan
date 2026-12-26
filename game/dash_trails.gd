extends MeshInstance3D
## World-space ignition sparks. Particles continue on their own path after ejection.
const TINT := [Color("6935ff"),Color("00beff"),Color("ff7320"),Color("428cff"),Color("ffe300"),Color("ae4dff")]
const LIMIT := 360
var history := [[],[],[],[]]
const LIFE := .29
var particles := ImmediateMesh.new()
var glow := ShaderMaterial.new()
var last := -1.
var sparks: Array[Vector4] = []
var speeds: Array[Vector4] = []
var rng := RandomNumberGenerator.new()
var carry := 0.
var style_id := -1

func _ready():
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	mesh = particles
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.shader = preload("res://shaders/dash_light.gdshader")
	glow.render_priority = 1
	material_override = glow
	hide()

func clear():
	for path in history: path.clear()
	sparks.clear()
	speeds.clear()
	carry = 0.
	particles.clear_surfaces()
	last = -1.
	hide()

func pair_vertex(p: Vector3, x: float, y: float, a: float):
	particles.surface_set_color(Color(1,1,1,clampf(a,0.,1.)))
	particles.surface_set_uv(Vector2(x,y))
	particles.surface_add_vertex(p)

func quad(a: Vector3,b: Vector3,x: Vector3,y: Vector3,s: float,t: float,alpha: float,tail: float):
	pair_vertex(a-x,-1.,s,alpha)
	pair_vertex(a+x,1.,s,alpha)
	pair_vertex(b-y,-1.,t,tail)
	pair_vertex(b-y,-1.,t,tail)
	pair_vertex(b+y,1.,t,tail)
	pair_vertex(a+x,1.,s,alpha)

func emit(tip: Vector3, previous: Vector3, age: float, elapsed: float, v: Vector3, count: int, flash: float):
	var jet := -v.normalized()
	if jet.is_zero_approx(): jet = Vector3.BACK
	var right := jet.cross(Vector3.UP if absf(jet.y)<.99 else Vector3.RIGHT).normalized()
	var up := right.cross(jet)
	for j in mini(count,LIMIT-sparks.size()):
		var f := rng.randf()
		var theta := rng.randf()*TAU
		var scatter := (right*cos(theta)+up*sin(theta))*rng.randf_range(.45,1.)
		var start := tip.lerp(previous,f)+scatter*.04
		var speed := jet*rng.randf_range(3.,11.)+scatter*rng.randf_range(1.5,6.+flash*7.)
		sparks.append(Vector4(start.x,start.y,start.z,age-f*elapsed))
		speeds.append(Vector4(speed.x,speed.y,speed.z,rng.randf_range(.075,.19)))

func draw_tips(points: PackedVector3Array, age: float, dt: float, camera: Camera3D, style: int, velocity: Vector3, sockets: PackedVector3Array):
	if age < last or dt > .18 or style != style_id: clear()
	if age < .13 or age == last: return
	var elapsed := age-last if last >= 0. else dt
	last = age
	if style != style_id:
		style_id = style
		glow.set_shader_parameter("fuel",TINT[style])
		glow.set_shader_parameter("ripple",[3.,5.,8.,11.,14.,2.][style])
	glow.set_shader_parameter("clock",age)
	if style == 5:
		draw_tendrils(points,age,camera,sockets)
		return
	var power := smoothstep(.13,.23,age)*(1.-smoothstep(.96,1.2,age))
	var flash := 1.-smoothstep(.24,.57,age)
	var load := smoothstep(18.,82.,velocity.length())
	var eye := camera.global_position
	carry += elapsed*(130.+flash*420.+80.*load)*power
	var count := int(carry)
	carry -= count
	particles.clear_surfaces()
	particles.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	for i in 4:
		var path: Array = history[i]
		var tip := points[i]
		if age < 1.10:
			if not path.is_empty():
				var old: Vector4 = path[0]
				emit(tip,Vector3(old.x,old.y,old.z),age,elapsed,velocity,count,flash)
			path.push_front(Vector4(tip.x,tip.y,tip.z,age))
		while path.size()>1 and age-path.back().w > LIFE: path.pop_back()
		particles.surface_set_uv2(Vector2(1.,0.))
		var radius := .25+flash*.32
		quad(tip-up*radius,tip+up*radius,right*radius,right*radius,-1.,1.,power,power)
		particles.surface_set_uv2(Vector2(0.,float(i)*8.))
		var prev := Vector3.ZERO
		for k in range(1,path.size()):
			var a := Vector3(path[k-1].x,path[k-1].y,path[k-1].z)
			var b := Vector3(path[k].x,path[k].y,path[k].z)
			var axis := (b-a).cross(eye-a).normalized()
			if axis.is_zero_approx(): axis = right
			if prev.dot(axis)<0.: axis = -axis
			if k==1: prev=axis
			var s := age-float(path[k-1].w)
			var t := age-float(path[k].w)
			var w := .132+.125*flash+.033*load
			var x := prev*w*(.64+smoothstep(0.,.085,s))
			var y := axis*w*(.64+smoothstep(0.,.085,t))
			var start := power*(1.-smoothstep(.04,LIFE,s))*smoothstep(1.1,2.5,a.distance_to(eye))
			var end := power*(1.-smoothstep(.04,LIFE,t))*smoothstep(1.1,2.5,b.distance_to(eye))
			quad(a,b,x,y,s,t,start,end)
			prev = axis
	particles.surface_set_uv2(Vector2(2.,0.))
	for j in range(sparks.size()-1,-1,-1):
		var o := sparks[j]
		var v := speeds[j]
		var t := age-o.w
		if t >= v.w:
			sparks[j] = sparks.back()
			speeds[j] = speeds.back()
			sparks.pop_back()
			speeds.pop_back()
			continue
		var speed := Vector3(v.x,v.y,v.z)
		var p := Vector3(o.x,o.y,o.z)+speed*t+Vector3.DOWN*(6.*t*t)
		var f := (1.-t/v.w)*smoothstep(1.1,2.4,p.distance_to(eye))
		var side := (eye-p).cross(speed).normalized()*(.009+.016*f)
		if f <= 0.: continue
		quad(p,p-speed*.012,side,side*.16,1.,0.,f,minf(1.,f*.42))
	particles.surface_end()
	show()

# Sample the claw path by distance so the coils keep their pitch at any FPS.
func draw_tendrils(points: PackedVector3Array, age: float, camera: Camera3D, sockets: PackedVector3Array):
	particles.clear_surfaces()
	var strength := smoothstep(.13,.24,age)*(1.-smoothstep(.91,1.16,age))
	if strength <= 0.:
		hide()
		return
	var eye := camera.global_position
	var started := false
	for i in 4:
		var path: Array = history[i]
		path.push_front(points[i])
		if path.size() > 48: path.pop_back()
		if path.size() < 2: continue
		var spine := PackedVector3Array([points[i]])
		var length := 0.
		var reach := (2.65+.42*sin(i*3.7+age*6.))*strength
		for k in range(1,path.size()):
			var a: Vector3 = path[k-1]
			var b: Vector3 = path[k]
			var segment := a.distance_to(b)
			if segment < .001: continue
			while spine.size()*.09 <= minf(reach,length+segment):
				spine.append(a.lerp(b,(spine.size()*.09-length)/segment))
			length += segment
			if length >= reach: break
		if spine.size() < 2: continue
		if not started:
			particles.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			started = true
		var socket := i*5
		var tangent := (points[i]-sockets[socket+3]).normalized()
		# Integrate the changing direction to avoid a kink when the
		# arm points across the flight path during deployment.
		var curved := spine.duplicate()
		for k in range(1,spine.size()):
			var along := (spine[k]-spine[k-1]).normalized()
			curved[k] = curved[k-1]+tangent.lerp(along,smoothstep(0.,1.05,k*.09))*.09
		for strand in 4:
			var phase := i*2.39+strand*1.57
			particles.surface_set_uv2(Vector2(3.,phase))
			var prev := sockets[socket]
			var side := Vector3.ZERO
			var count := maxi(1,int((spine.size()-1)*(1.-strand*.10)))
			var radius := .049 if strand==0 else (.027 if strand==1 else .017)
			for k in range(-4,count+1):
				var u := maxf(0.,float(k)/count)
				var d := k*.09
				var theta := phase+d*(3.1+.32*strand)-age*11.
				var spread := (.022+strand*.052)*sin(u*2.55)*strength*smoothstep(0.,.34,u)
				var p: Vector3
				if k < 0:
					p = sockets[socket+5+k]
				else:
					# Bend progressively from the live bone tangent to the wake.
					p = curved[k]
				p += spread*(camera.global_basis.x*sin(theta)+camera.global_basis.y*cos(theta*.93))
				var axis := (p-prev).cross(eye-prev).normalized()
				if axis.is_zero_approx(): axis = camera.global_basis.x
				if side.dot(axis)<0.: axis = -axis
				if k == -4: side = axis*radius*strength*.55
				var next := axis*radius*strength*(1.-u)*(.97+.10*sin(theta*2.))
				quad(prev,p,side,next,d-.09,d,smoothstep(1.3,2.3,prev.distance_to(eye)),smoothstep(1.3,2.3,p.distance_to(eye)))
				prev = p
				side = next
	if started: particles.surface_end()
	visible = started
