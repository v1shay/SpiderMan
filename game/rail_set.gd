extends Node3D
## Local coordinates in metres. +Z is travel. The intact rails end at z=4.
var train := Node3D.new()
var deck := Node3D.new()
var blocks := []
var aircraft := []
var actors := []
var groups := {}
var fires := []
var sparks: MultiMeshInstance3D
var friction: MultiMesh
var fill := OmniLight3D.new()
var glow := OmniLight3D.new()
var rng := RandomNumberGenerator.new()
var blades := []
var wires := []
var released := [Vector3.INF,Vector3.INF]

const FIRE = preload("res://rail_fire.gdshader")
const BUILDINGS = ["0066_brooklyn_daylight_sourced_classic-brick","0070_brooklyn_daylight_sourced_apartment-ten",
	"0072_brooklyn_daylight_sourced_grab-walk-up-apa","0079_brooklyn_daylight_sourced_glass-ten",
	"0084_brooklyn_daylight_sourced_grab-office-towe","0078_brooklyn_daylight_sourced_mixed-tower"]

func surface(color,lit=false):
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = .41
	if lit:
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 2.5
	return mat

func box(base,xyz,size,tint,roll=0.):
	if not groups.has(base): groups[base]={}
	if not groups[base].has(tint): groups[base][tint]=[]
	groups[base][tint].append(Transform3D(Basis(Vector3.BACK,roll)*Basis.from_scale(size),xyz))

func batch(base,tint,count):
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = count
	var node = MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = surface(tint,tint in ["ffb839","fff2cb","ff4522"])
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(node)
	return mm

func build():
	rng.seed = 429
	add_child(train)
	add_child(deck)
	_street()
	_tracks()
	_cars()
	# The existing cab has a narrow coupling below the doors. Extend its
	# tread just enough to support both boot contacts.
	box(train,Vector3(0.,1.001,.146),Vector3(.824,.078,.316),"313041")
	box(train,Vector3(0.,1.043,.146),Vector3(.836,.018,.317),"79655e")
	for i in 14:
		box(train,Vector3((i-6.5)*.057,1.056,.15),Vector3(.014,.009,.287),"403e47")
	for parent in groups:
		for tint in groups[parent]:
			var items = groups[parent][tint]
			var mm = batch(parent,tint,items.size())
			for i in items.size(): mm.set_instance_transform(i,items[i])
	groups.clear()
	for i in 2:
		var heli = load("res://assets/city_rebuild/air/helicopter.glb").instantiate()
		add_child(heli)
		aircraft.append(heli)
		blades.append(heli.find_child("Main_Rotor",true,false))
	_make_wires(15)
	_effects()

func _make_wires(count):
	# Hero lines get the full wound-fibre mesh. The finer strands
	# use the same normal map and paired wrap masks as traversal.
	var silk = WebRig3D.silk_material()
	for i in count:
		var strand = preload("res://web_rig.tscn").instantiate() as WebRig3D
		strand.render_thin_strand = i not in [0,5,10]
		strand.display_material = silk
		strand.strand_scale = [.18,.24,.13,.095,.14][i%5]
		strand.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(strand)
		if not strand.render_thin_strand: strand.use_closeup_silk()
		strand.set_physics_process(false)
		wires.append(strand)
		strand.hide()

func _street():
	box(self,Vector3(0,-14,-74),Vector3(47,.35,360),"383441")
	for end in [-1.,1.]:
		for i in range(-7,8):
			var height=rng.randf_range(26.,109.)
			var tower=MeshInstance3D.new()
			tower.mesh=load("res://assets/city_stream/meshes/"+BUILDINGS[rng.randi_range(3,5)]+".res")
			add_child(tower)
			blocks.append(tower)
			tower.scale=Vector3(19.,height,21.)/tower.mesh.get_aabb().size
			tower.position=Vector3(i*20.,-14.,(-252. if end<0. else 145.)+rng.randf_range(0.,12.))
			tower.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rng.seed=429
	for side in [-1.,1.]:
		box(self,Vector3(side*10.,-13.8,-74),Vector3(3.,.46,360),"898589")
		for i in 68:
			var z=-225.+i*5.
			box(self,Vector3(side*4.5,-13.79,z),Vector3(.11,.04,2.5),"dddabb")
			box(self,Vector3(side*.16,-13.79,z),Vector3(.11,.04,5.),"f5b653")
		for i in 22:
			var x=side*(2.6 if i%3 else 6.5)
			var z=-185.+i*12.+rng.randf_range(0.,3.)
			var color=["ebb12b","713338","acada8","2b374a"][i%4]
			box(self,Vector3(x,-13.3,z),Vector3(1.9,.72,4.6),color)
			box(self,Vector3(x,-12.75,z),Vector3(1.65,.56,2.63),"24222f")
			box(self,Vector3(x,-12.46,z),Vector3(1.63,.09,2.54),color)
			for s in [-1.,1.]:
				box(self,Vector3(x+.68*s,-13.27,z+side*2.32),Vector3(.43,.17,.07),"fff2cb")
		for row in 2:
			for i in 15:
				var z=-215.+23.*i+row*6.
				var index=(i+int(side)+2)%4 if row==0 else (4+i%2)
				var item=MeshInstance3D.new()
				item.mesh=load("res://assets/city_stream/meshes/"+BUILDINGS[index]+".res")
				var bounds=item.mesh.get_aabb()
				var high=rng.randf_range(28.,45.) if not row else rng.randf_range(50.,96.)
				if z < -86. and side<0. and row==0: high=24.
				var width=15.+row*13.
				add_child(item)
				blocks.append(item)
				item.rotation.y=-side*PI*.5
				item.scale=Vector3(22.75,high,width)/bounds.size
				item.position=Vector3(side*((11.8 if not row else 30.)+width*.5),-13.8,z)
				item.lod_bias=64.
				item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Concrete piers along the approach and a narrow copper cap for the landing.
	for p in [Vector3(-10.,19.,-166.),Vector3(-8.,20.4,-151.),Vector3(-9.95,16.,-104.14)]:
		box(self,p-Vector3.UP*14.,Vector3(2.2,27.75,2.2),"6b4b45")
		box(self,p-Vector3.UP*.173,Vector3(2.64,.154,2.64),"4c4141")
		box(self,p-Vector3.UP*.043,Vector3(2.68,.086,2.68),"c38c59")
		for j in [-1.,1.]:
			box(self,p+Vector3(j*.9,-14.,1.1),Vector3(.11,27.5,.1),"ae7750")

func _tracks():
	for pair in [[self,4.,228],[deck,10.,10],[self,59.,33]]:
		var parent=pair[0]
		var end=pair[1]
		var length=pair[2]
		var z=end-length*.5
		for s in [-1.,1.]:
			box(parent,Vector3(s*1.32,-.54,z),Vector3(.32,.71,length),"513933")
			box(parent,Vector3(s*1.32,-.88,z),Vector3(.47,.086,length),"322c35")
			box(parent,Vector3(s*.78,-.045,z),Vector3(.12,.18,length),"675c57")
			box(parent,Vector3(s*.78,.047,z),Vector3(.17,.024,length),"cebfab")
			box(parent,Vector3(s*1.95,-.21,z),Vector3(.39,.18,length),"7d7366")
		for i in int(length/.59):
			box(parent,Vector3(0.,-.17,end-.59*i),Vector3(3.73,.18,.26),"41353a")
	for i in 18:
		var z=-1.-i*13.
		box(self,Vector3(0,-1.14,z),Vector3(5.,.57,.69),"41353a")
		for s in [-1.,1.]:
			box(self,Vector3(s*1.64,-7.53,z),Vector3(.53,12.8,.66),"513933")
			box(self,Vector3(s*.83,-2.4,z),Vector3(.26,2.95,.3),"41353a",s*.63)

func _cars():
	# Vintage Subway Car by vinish.dev, CC BY 4.0. The GLB faces +Z.
	# Set the cab face at z=0, with the wheel contact on the rail head.
	var model = load("res://assets/rail/vintage-subway-car.glb") as PackedScene
	for i in 4:
		var car = model.instantiate()
		train.add_child(car)
		car.position = Vector3(0,.058,-7.76-16.02*i)
		for part in car.find_children("*","MeshInstance3D",true,false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for slot in part.mesh.get_surface_count():
				var src = part.mesh.surface_get_material(slot)
				if src and src.resource_name.begins_with("Livery_Vintage"):
					var skin = src.duplicate()
					skin.albedo_color = Color("cbd4df")
					skin.metallic = .24
					part.set_surface_override_material(slot,skin)
	for k in [-1.,1.]:
		var npc=load("res://assets/city_avatars/"+("Business_Male_02" if k<0 else "Business_Female_02")+".glb").instantiate()
		train.add_child(npc)
		npc.position=Vector3(k*.85,1.061,-.74)
		npc.scale=Vector3.ONE*.922
		npc.rotation.y=-k*.21
		var anim=npc.find_child("AnimationPlayer",true,false)
		anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		anim.play("Idle")
		actors.append(anim)

func _effects():
	for i in 18:
		var plume=MeshInstance3D.new()
		add_child(plume)
		var smoke=i<7
		var radius=4.28 if smoke else 3.61
		plume.mesh=QuadMesh.new()
		plume.mesh.size=Vector2(radius,radius*1.38)
		plume.material_override=ShaderMaterial.new()
		plume.material_override.shader=FIRE
		plume.material_override.set_shader_parameter("smoke",float(smoke))
		plume.material_override.set_shader_parameter("seed",i*.876)
		plume.position=Vector3(rng.randf_range(1.95,3.42),rng.randf_range(-1.8,3.35)+(3.54 if smoke else .38),rng.randf_range(2.34,4.2))
		if i>=15: plume.position=Vector3(2.34,1.95+i-16.,3.98)
		fires.append(plume)
	add_child(glow)
	glow.light_color=Color("ff5b16")
	glow.omni_range=9.
	glow.position=Vector3(1.8,1.55,2.75)
	train.add_child(fill)
	fill.position=Vector3(1.,3.94,4.24)
	fill.light_color=Color("ffdfc7")
	fill.light_energy=1.29
	fill.omni_range=9.8
	var mm=batch(self,"ffb839",455)
	sparks=get_child(-1)
	mm.custom_aabb=AABB(Vector3(-9.,-10.,-9.),Vector3(20,22,24))
	friction=batch(train,"ffb839",154)
	friction.custom_aabb=AABB(Vector3(-5.,-2.,-10.),Vector3(10,5,11))

func wheel_sparks(t:float):
	# Eject from the bogies in cab space, retaining the train's motion.
	var effort=smoothstep(11.5,12.29,t)*(1.-smoothstep(12.56,13.42,t))
	friction.visible_instance_count=roundi(effort*friction.instance_count)
	for i in friction.visible_instance_count:
		var age=fposmod(t*(2.4+.67*sin(i*2.73))+i*.613,1.)
		var side=1. if i%2 else -1.
		var launch=Vector3(side*.80,.071,-1.33-3.05*(i%3)*.5)
		var travel=Vector3(side*(1.67+.94*sin(3.77*i)),1.82+sin(i*2.81),-3.3+.94*cos(i*1.92))
		var at=launch+travel*age-Vector3.UP*age*age*3.3
		var axis=(travel-Vector3.UP*age*6.6).normalized()
		var basis=Basis.looking_at(axis)*Basis.from_scale(Vector3(.008,.008,.18)*(1.-age))
		friction.set_instance_transform(i,Transform3D(basis,at))

func update(t: float,z: float):
	train.position.z=z
	wheel_sparks(t)
	for anim in actors: anim.seek(fposmod(t,anim.current_animation_length),true)
	var fall=smoothstep(9.14,10.48,t)
	deck.position=Vector3(.4*fall,-10.*fall*fall,4.+1.8*fall)
	deck.rotation=Vector3(.067+fall*1.2,.17*fall,-.28*fall)
	for i in 2:
		var side=1.-i*2.
		aircraft[i].position=Vector3((-9.35 if i else 1.35)+sin(t*1.14+i),4.73+.58*i+.32*sin(t*.86),-6.-7.*i+2.1*(t-14.))
		aircraft[i].rotation=Vector3(.14,-side*.54,.16*side)
		if blades[i]: blades[i].rotation.y=t*28.
	for i in fires.size():
		var plume=fires[i]
		plume.material_override.set_shader_parameter("clock",t)
		if i>=15:
			var blast=smoothstep(13.93,14.58,t)*(1.-smoothstep(14.92,15.5,t))
			plume.scale=Vector3.ONE*(.001+.82*blast)
			plume.position.x=2.34-.59*blast
	glow.light_energy=2.9+.41*sin(t*18.)
	sparks.visible=t>6.
	if not sparks.visible: return
	for i in sparks.multimesh.instance_count:
		var a=fposmod(t*1.17+i*3.731,1.)
		var dir=Vector3(cos(i*23.7)*6.-2.,sin(i*42.2)*5.+4.-9.*a,cos(i*19.)*4.)
		var at=Vector3(1.9,.16,3.28)+dir*a
		var b=Basis.looking_at(dir.normalized())*Basis.from_scale(Vector3(.006,.006,.014+.106*(1.-a)))
		sparks.multimesh.set_instance_transform(i,Transform3D(b,at))

func silk(index,a,b,fraction):
	var line = wires[index]
	line.show()
	line.draw_pull(to_global(a),to_global(b),Vector3.UP,fraction,0.)

# Uneven attachment clusters. Time, parent strand, branch knot and facade pin.
# Stagger the two throws, with the smaller threads peeling off the load line.
const CLUSTERS = [
	[[10.96,-1,0,3.62,-1.08],[11.065,0,1,4.95,.42],[11.14,0,9,2.94,-.65],
	 [11.21,1,11,5.79,.21],[11.41,0,0,1.15,1.65],[11.56,4,7,1.89,2.02],[11.78,0,15,3.97,-2.07]],
	[[11.09,-1,0,2.14,-.94],[11.18,0,2,1.24,-.32],[11.205,1,8,1.79,-1.34],
	 [11.22,0,0,4.67,1.95],[11.62,3,7,4.54,1.03],[11.76,0,12,2.39,-1.78],[11.92,3,14,5.91,.18]]
]

func brake_bundle(side: int, palm: Vector3, t: float) -> void:
	var dir=1.-side*2.
	var elapsed=t-13.54-.096*side
	if elapsed<=0. or not released[side].is_finite(): released[side]=palm
	if elapsed>.5: return
	var release=smoothstep(0.,.5,elapsed)
	var curves=[]
	for i in CLUSTERS[side].size():
		var row=CLUSTERS[side][i]
		var age=t-row[0]-.25-.096*side
		if age<=0.: break
		var phase=side*1.85+i*2.747
		var index=side*5+i if i<5 else 11+side*2+i-5
		var a=palm if i==0 else to_local(curves[row[1]][row[2]])
		var b=Vector3(dir*11.86,row[3],row[4]-23.3)
		b=b.lerp(Vector3(dir*11.86,CLUSTERS[side][0][3],CLUSTERS[side][0][4]-23.3),release)
		# The loose end recoils towards the wall after the hand lets go.
		if i==0 and elapsed>0.:
			a=released[side].lerp(b,release)+Vector3(0.,-3.3,1.2)*sin(PI*release)
		var cast=clampf(age/(.104+.047*cos(phase)),0.,1.)
		var tension=smoothstep(.094,.41,age)*(1.-smoothstep(13.21,13.72,t))
		# A strain pulse travels out from each pull instead of moving
		# the whole bundle as one rigid fan.
		var wave=exp(-6.*age)*.29+release*.76
		var sag=(.055+.21*(1.-tension))*(1.+.5*cos(phase))
		var points=PackedVector3Array()
		points.resize(WebRig3D.PARTICLE_COUNT)
		for k in points.size():
			var u=float(k)/WebRig3D.LAST
			var f=u*cast
			var belly=sin(PI*f)
			var phi=phase+f*13.-age*16.
			var ripple=wave*sin(phi)+.026*sin(phi*.49+phase)+.046*cos(phase+f*9.)
			var drift=sin(phase+f*7.-age*2.)*.068
			var lag=t-f*.31
			var pulse=lag-(12.03+.43*side)
			var load_wave=.146*exp(-pulse*pulse*37.)*sin(phase*.24+pulse*19.)
			var offset=Vector3(0.,-sag+ripple+load_wave,drift+wave*cos(phi)+.36*load_wave)
			var line=a.lerp(b,f)
			# As the cab passes the anchor the line rides over the corner.
			# Keep the first few samples in front of the glass. Secondary
			# strands stay attached at the exact parent knot.
			if absf(a.x)<1.73:
				var corner=clampf((1.76-absf(a.x))/maxf(.01,11.86-absf(a.x)),.001,.25)
				var edge=a.lerp(b,corner)
				edge.z=maxf(edge.z,train.position.z+.29)
				if f<corner:line=a.lerp(edge,f/corner)
				else:line=edge.lerp(b,(f-corner)/(1.-corner))
			points[k]=to_global(line+offset*belly)
		wires[index].show()
		wires[index].draw_curve(points)
		# Subsequent filaments share the exact knot in world space.
		curves.append(points)
