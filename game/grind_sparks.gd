extends MultiMeshInstance3D
const LIMIT := 112
const EMBER := Color("ff8c26")
const HOT_CORE := Color("fff1b0")
# Composite the transparent sparks after the comic pass samples the opaque scene.
const SPARK_RENDER_PRIORITY := 3
var pool: Array = []
var rng:=RandomNumberGenerator.new()
var fraction:=0.
var previous:=Vector3.INF
var flare := 0.0

var flash:=MeshInstance3D.new()
var debris:=MultiMeshInstance3D.new()
var leaves:=[]
var leafy:=false
var tint:=Color("ffac37")
const LEAF_LIMIT:=48

func surface(garden:bool,color:Color):
	leafy=garden
	tint=color
	flash.mesh.material.set_shader_parameter("tint",color)

func prepare_leaves():
	var mesh:=ArrayMesh.new()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(-.54,0.,0.),Vector3(-.1,.065,-.27),
		Vector3(.53,.04,0.),Vector3(-.1,.1,.27),Vector3(-.07,-.06,0.)])
	arrays[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,4,1,2,4,2,3,4,3,0,4])
	arrays[Mesh.ARRAY_COLOR]=PackedColorArray([Color(.3,.45,.2),Color.WHITE,Color.WHITE,Color(.68,.84,.5),Color(.48,.6,.33)])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,mat)
	debris.multimesh=MultiMesh.new()
	debris.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	debris.multimesh.use_colors=true
	debris.multimesh.mesh=mesh
	debris.multimesh.instance_count=LEAF_LIMIT
	debris.multimesh.visible_instance_count=0
	debris.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(debris)

func flutter(dt:float):
	for i in range(leaves.size()-1,-1,-1):
		var leaf:Array=leaves[i]
		leaf[2]+=dt
		if leaf[2]>=leaf[3]:
			leaves.remove_at(i)
			continue
		var angle:float=leaf[2]*13.+leaf[4]
		var t:float=leaf[2]/leaf[3]
		leaf[1].y-=dt*8.4
		leaf[0]+=dt*(leaf[1]+Vector3(sin(angle),.32*cos(angle),cos(angle)))
		var size:float=leaf[5]*(1.-smoothstep(.62,1.,t))
		var basis:=Basis.from_euler(Vector3(angle,angle*.69,sin(angle)*1.25))*size
		debris.multimesh.set_instance_transform(i,Transform3D(basis,leaf[0]))
		debris.multimesh.set_instance_color(i,leaf[6])
	debris.multimesh.visible_instance_count=leaves.size()

func _ready():
	prepare_leaves()
	var shape:=QuadMesh.new()
	shape.size=Vector2.ONE*.74
	var shine:=ShaderMaterial.new()
	shine.shader=preload("res://grind_flash.gdshader")
	shine.render_priority = SPARK_RENDER_PRIORITY
	shape.material=shine
	flash.mesh=shape
	flash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flash)
	flash.hide()
	var mesh := ArrayMesh.new()
	var vertices := []
	vertices.resize(Mesh.ARRAY_MAX)
	# An elongated ember with a narrow tail and a pointed leading edge.
	vertices[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3.DOWN * .68, Vector3.UP * .32, Vector3(.5, .10, 0),
		Vector3(0, .10, .5), Vector3(-.5, .10, 0), Vector3(0, .10, -.5)])
	vertices[Mesh.ARRAY_INDEX] = PackedInt32Array([
		1, 2, 3, 1, 3, 4, 1, 4, 5, 1, 5, 2,
		0, 3, 2, 0, 4, 3, 0, 5, 4, 0, 2, 5])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, vertices)
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = SPARK_RENDER_PRIORITY
	mesh.surface_set_material(0, mat)
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=mesh
	multimesh.instance_count=LIMIT
	multimesh.visible_instance_count=0
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func clear():
	pool.clear()
	leaves.clear()
	leafy=false
	if debris.multimesh:debris.multimesh.visible_instance_count=0
	flash.hide()
	previous=Vector3.INF
	fraction=0.
	flare = 0.0
	if multimesh:multimesh.visible_instance_count=0

func update(dt:float, foot:=Vector3.INF, along:=Vector3.ZERO, speed:=0.0, boosting:=false, burst:=false):
	var power := smoothstep(10.0, 58.0, speed)
	flare = 1.0 if burst else move_toward(flare, 0.0, dt * 5.5)
	flash.visible=foot.is_finite() and not leafy
	if foot.is_finite():
		flash.position=foot + Vector3.UP * .13
		if flash.visible:
			flash.mesh.material.set_shader_parameter("intensity",
				lerpf(.62, 1.30, power) + (.25 if boosting else 0.0) + flare * .90)
		if not previous.is_finite():previous=foot
		var side:=along.cross(Vector3.UP).normalized()
		var rate := lerpf(40.0, 105.0, power) if leafy else lerpf(108.0, 482.0, power)
		if boosting:
			rate += 40.0 if leafy else 225.0
		fraction += minf(dt, .05) * rate
		var trail_count := int(fraction)
		fraction -= trail_count
		var burst_count := 0
		if burst:
			burst_count = roundi(lerpf(6.0, 13.0, power) if leafy else lerpf(14.0, 24.0, power))
		var particles := leaves if leafy else pool
		var limit := LEAF_LIMIT if leafy else LIMIT
		# Guarantee room for the press even if the trail has filled the pool.
		for i in maxi(0, particles.size() + burst_count - limit):
			particles.pop_front()
		var count := mini(trail_count + burst_count, limit - particles.size())
		for i in count:
			var kicked := i < burst_count
			var origin := foot if kicked else foot.lerp(previous, float(i - burst_count) / maxi(1, count - burst_count))
			if leafy:
				var lift := 2.4 if kicked else 0.0
				var spin:=side*rng.randf_range(-3.8,3.8)+Vector3.UP*(rng.randf_range(1.,4.3)+lift)+along*speed*rng.randf_range(.07,.32)
				var shade:=tint if rng.randf()<.49 else Color.from_hsv(rng.randf_range(.18,.36),.82,rng.randf_range(.58,1.))
				leaves.append([origin,spin,0.,rng.randf_range(.33,.57),rng.randf_range(0.,TAU),rng.randf_range(.084,.188),shade])
				continue
			var outward := side * (-1.0 if i % 2 == 0 else 1.0)
			var spread := lerpf(.76, 1.26, power) + (.62 if kicked else 0.0)
			origin += outward * rng.randf_range(.115, .24) + Vector3.UP * rng.randf_range(.04, .13)
			var v := outward * rng.randf_range(3.5, 10.0) * spread
			v.y = rng.randf_range(2.8, 9.0) * spread
			v += along * rng.randf_range(-3.0, speed * .44)
			var width := rng.randf_range(.020, .038) * lerpf(.86, 1.27, power) * (1.30 if kicked else 1.0)
			var lifetime := rng.randf_range(.10, .20) + (.045 if kicked else 0.0)
			pool.append([origin, v, 0.0, lifetime, v - along * speed * .91, width, tint])
	previous=foot
	if not leaves.is_empty():flutter(dt)
	if pool.is_empty():
		multimesh.visible_instance_count=0
		return
	var step := minf(dt, .05)
	for i in range(pool.size()-1,-1,-1):
		var p:Array=pool[i]
		p[2] += step
		if p[2]>=p[3]:pool.remove_at(i)
	multimesh.visible_instance_count=pool.size()
	for i in pool.size():
		var p:Array=pool[i]
		var t:float=p[2]/p[3]
		p[1].y -= 18.0 * step
		p[0] += p[1] * step
		var dir:Vector3=p[4].normalized()
		var cross:=dir.cross(Vector3.UP).normalized()
		var width:float=p[5]*(1.-t*.84)
		var len := clampf(p[4].length() * .014, .11, .78) * (1.0 - .66 * t)
		var basis:=Basis(cross*width,dir*len,cross.cross(dir)*width)
		multimesh.set_instance_transform(i,Transform3D(basis,p[0]))
		var core := EMBER.lerp(p[6], .38).lerp(HOT_CORE, .43 * (1.0 - t))
		multimesh.set_instance_color(i, Color(core, 1.0 - smoothstep(.35, 1.0, t)))
