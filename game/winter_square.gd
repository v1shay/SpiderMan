extends "res://rail_set.gd"
## Offline lighting set for the winter opening. No scenery in here is
## instantiated or downloaded as a scene by the browser.
const TREE = Vector3(6.,0.,-20.)
const COLORS = ["ffb543","fff4cf","ff4d36","76caff","42f4cd","fc88c6","ffd488"]
var bulbs=[]
var walls=[]
var spruce=SurfaceTool.new()
var cars=[]

func lamp(p, size, color):
	bulbs.append([Transform3D(Basis.from_scale(Vector3.ONE*size),p),Color(color)])

func instances(entries,mesh,shader):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=entries.size()
	for i in entries.size():
		mm.set_instance_transform(i,entries[i][0])
		mm.set_instance_color(i,entries[i][1])
	var group=MultiMeshInstance3D.new()
	group.multimesh=mm
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.material_override=ShaderMaterial.new()
	group.material_override.shader=shader
	add_child(group)

func tower(p,w,d,height):
	var shade=rng.randf()
	# Keep the last few roofs below the skyline crossing. The upper
	# east parapet is the second anchor, so retain its full height.
	if p.z>=-21.:
		height=46. if p.x>0 and p.z==0. else minf(height,26.+shade*4.)
	for j in (1 if p.z== -147. or p.z>=-21. else rng.randi_range(1,3)):
		walls.append([Transform3D(Basis.from_scale(Vector3(w,height,d)),p+Vector3.UP*height*.5), Color(shade,.2,.3)])
		p.y+=height
		box(self,p,Vector3(w+.18,.18,d+.18),"c6d6e5")
		w*=.8
		d*=.83
		height=rng.randf_range(3.,8.)
	if rng.randf()<.38:
		box(self,p+Vector3.UP*2.,Vector3(.085,4.,.085),"121932")
		lamp(p+Vector3.UP*4.,.78,"ff4125")

func garland(a,b,sag,n,tint):
	for i in n:
		var f=float(i)/n
		lamp(a.lerp(b,f)-Vector3.UP*(4.*sag*f*(1.-f)),.32,tint if tint else COLORS[i%7])

func triangle(a,b,c,tint):
	spruce.set_color(Color(tint).darkened(.5))
	spruce.add_vertex(a)
	spruce.add_vertex(b)
	spruce.add_vertex(c)

func fir(center,height,lit):
	var size=height/23.
	for i in 53:
		var y=i/53.
		var span=6.1*pow(1.-y,.83)*(.92+.08*sin(i*1.71))
		for j in int(9.+span*5.):
			var angle=2.4*i+TAU*j/int(9.+span*5.)
			var dir=Vector3(cos(angle),0.,sin(angle))
			var wing=dir.cross(Vector3.UP)*.68
			var reach=span*rng.randf_range(.84,1.1)
			var tip=center+size*(Vector3.UP*(1.+y*21.6)+dir*reach)
			var base=tip+size*(Vector3.UP*2.-dir*(1.2+reach*.41))
			triangle(base,tip+size*wing,tip-size*wing,["0a342e","0e463b","173d3c","0d2327"][j%4])
			for k in 4:
				var tail=tip.lerp(base,k*.21)
				var twig=tail+size*(dir*.57+wing*rng.randf_range(-1.2,1.2)-Vector3.UP*rng.randf_range(.06,.66))
				triangle(tail+size*wing*.42,tail-size*wing*.42,twig,"819ea8" if rng.randf()<.22 else "174838")
			if lit:
				for k in 4:
					var p=tip+size*(wing*rng.randf_range(-1.,1.)+Vector3.UP*rng.randf_range(-.37,.78)+dir*.29)
					lamp(p,size*rng.randf_range(.23,.71),COLORS[rng.randi_range(0,6)] if k%2 else "ffac38")
	if lit:
		var peak=center+Vector3.UP*(height+1.32)
		for j in 12:
			var axis=Vector3(cos(j*PI/6.),sin(j*PI/6.),0.)
			for k in 18:lamp(peak+axis*k*(.092 if j%3==0 else .044),.48,"ffe6ac")
		lamp(peak,4.8,"ffcf68")
		for i in 520:
			var y=i/520.
			var angle=y*TAU*8.
			lamp(center+Vector3.UP*(1.+y*21.3)+Vector3(cos(angle),0.,sin(angle))*6.28*pow(1.-y,.84),.37,"ffd785")

func build():
	rng.seed=1776
	for unused in [train,deck,fill,glow]: unused.free()
	_make_wires(1)
	for fiber in wires[0]._meshes:
		if fiber.material_override:
			fiber.material_override.emission_energy_multiplier=1.38
			fiber.material_override.emission=Color("bbc9dc")
	for side in [-1.,1.]:
		for row in 3:
			for i in 18:
				var z=-210.+21.*i
				var width=18.+6.*row
				var x=side*(15.+row*27.+width*.5)
				if z> -65. and z<23. and row==0:x+=side*7.
				tower(Vector3(x,-1.,z),width,20.65,rng.randf_range(36.,91.)+row*15.)
		for i in 10:
			tower(Vector3(i*19.-85.,-1.,side*169.-38.),18.7,17.,rng.randf_range(55.,120.))
		for i in 38:
			var p=Vector3(side*13.,0.,i*7.-167.)
			box(self,p+Vector3.UP*2.3,Vector3(.12,4.6,.12),"12283e")
			box(self,p+Vector3.UP*4.6,Vector3(.25,.48,.25),"fff2cb")
			lamp(p+Vector3.UP*4.62,2.68,"ffba63")
			if p.z< -62. or p.z>15.:
				garland(p+Vector3.UP*4.3,p+Vector3(0,4.3,7.),.68,18,"ffcf82")
		for i in 7:
			garland(Vector3(side*14.,9.,-63.+i*12.),Vector3(side*21.,17.,-58.+i*12.),1.9,30,"96caff")
		box(self,Vector3(side*15.,0.,-71.),Vector3(12.,.33,300.),"c0d4e8")
		for i in 120:
			box(self,Vector3(side*4.,.013,-208.+i*2.5),Vector3(.11,.016,1.4),"d1be8b")
	instances(walls,BoxMesh.new(),preload("res://shaders/december.gdshader"))
	box(self,Vector3(0,-.2,-58.),Vector3(70.,.4,338.),"323d4f")
	box(self,Vector3(0,.18,-25.),Vector3(36.,.32,63.),"cbdff3")
	box(self,Vector3(0,.36,-25.),Vector3(27.,.08,49.),"6987a6")
	tower(Vector3(-4.,-1.,-147.),16.,14.,45.89)
	box(self,Vector3(-4.,44.99,-147.),Vector3(16.5,.16,14.3),"d8edff")
	for i in 44:lamp(Vector3(-12.+i*.37,45.,-139.84),.55,"ffcf82")
	spruce.begin(Mesh.PRIMITIVE_TRIANGLES)
	fir(TREE,23.,true)
	for i in 13:
		for side in [-1.,1.]:
			var p=Vector3(16.*side,.24,-55.+i*5.)
			fir(p,rng.randf_range(3.,6.),false)
			for j in 38:
				var angle=j*1.7
				lamp(p+Vector3(cos(angle)*(1.-j*.022),j*.081+.54,sin(angle)*(1.-j*.022)),.4,"ffe2ac" if i%2 else "68bfff")
	var pine=MeshInstance3D.new()
	pine.mesh=spruce.commit()
	pine.material_override=StandardMaterial3D.new()
	pine.material_override.vertex_color_use_as_albedo=true
	pine.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	pine.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	add_child(pine)
	# Staggered lantern stalls and contrasting pools of light around the ice.
	for side in [-1.,1.]:
		for z in [-49.,-37.,-25.,-13.,-1.]:
			var stall=Vector3(side*12.,.44,z)
			box(self,stall+Vector3.UP*.43,Vector3(2.7,.86,4.8),"783934")
			box(self,stall+Vector3.UP*2.58,Vector3(3.1,.21,5.2),"882d27")
			box(self,stall+Vector3.UP*2.71,Vector3(3.15,.11,5.24),"d3e5f4")
			for x in [-1.21,1.21]:
				for dz in [-2.2,2.2]:box(self,stall+Vector3(x,1.59,dz),Vector3(.13,2.,.13),"5c3329")
			for k in 14:lamp(stall+Vector3(-side*1.52,2.37,k*.375-2.46),.57,"ffbf54")
			for k in 7:box(self,stall+Vector3(k*.37-1.,2.37,2.31),Vector3(.13,.16,.13),"ffb839")
			var pool=OmniLight3D.new()
			add_child(pool)
			pool.position=stall+Vector3.UP*1.75
			pool.light_cull_mask=1<<16
			pool.light_color=Color("ffa347")
			pool.light_energy=4.
			pool.omni_range=6.3
	for j in 7:
		for i in 32:
			lamp(Vector3(i*.79-12.,.46,-51.+j*.43),.35,"ffc98c")
	for i in 4:
		garland(Vector3(-15.,13.,-135.+i*8.),Vector3(15.,13.,-135.+i*8.),3.,75,"ffcc7e")
	for i in 12:
		var cab=MeshInstance3D.new()
		cab.mesh=load("res://assets/city_stream/meshes/0056_brooklyn_daylight_supplied_taxi.res")
		cab.scale=Vector3(1.9,1.52,4.4)/cab.mesh.get_aabb().size
		var at=Vector3((-1. if i%2 else 1.)*5.5,.8,-138.+i*5.5)
		cab.position=at-cab.mesh.get_aabb().get_center()*cab.scale
		add_child(cab)
		cars.append([cab,cab.position])
		var lamps=bulbs.size()
		for side in [-.6,.6]:
			lamp(at+Vector3(side,.12,2.22),1.45,"ff4536")
			lamp(at+Vector3(side,.1,-2.22),2.1,"ffeabb")
		instances(bulbs.slice(lamps),QuadMesh.new(),preload("res://shaders/holiday_lights.gdshader"))
		bulbs.resize(lamps)
		var lights=get_child(-1)
		lights.reparent(cab,true)
	instances(bulbs,QuadMesh.new(),preload("res://shaders/holiday_lights.gdshader"))
	for parent in groups:
		for tint in groups[parent]:
			var items=groups[parent][tint]
			var mm=batch(parent,tint,items.size())
			for i in items.size():mm.set_instance_transform(i,items[i])
	groups.clear()
