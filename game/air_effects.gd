extends Node3D
const WIND=preload("res://vent_air.gdshader")
var columns:Array[MeshInstance3D]=[]
var strokes:=ImmediateMesh.new()
var ink:=StandardMaterial3D.new()
var drawing:=false
var eye:=Vector3.ZERO
var time:=0.
var wake:=1.
var ground:=Vector3.ZERO

func _ready():
	var surface:=QuadMesh.new()
	surface.size=Vector2(15,25)
	ink.render_priority=6
	for i in 8:
		var wind:=MeshInstance3D.new()
		var mist:=ShaderMaterial.new()
		mist.shader=WIND
		mist.render_priority=4
		wind.mesh=surface
		wind.material_override=mist
		wind.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wind)
		columns.append(wind)
		wind.hide()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.vertex_color_use_as_albedo=true
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	var ribbon:=MeshInstance3D.new()
	ribbon.mesh=strokes
	ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ribbon)

func reset():
	for column in columns:column.hide()
	strokes.clear_surfaces()
	drawing=false
	wake=1.

func strip(a:Vector3,b:Vector3,w:float,col:Color):
	if col.a<.008 or a.distance_squared_to(b)<.000001:return
	if not drawing:
		drawing=true
		strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	var normal:=(b-a).cross(eye-a).normalized()*w
	strokes.surface_set_color(col)
	strokes.surface_add_vertex(a-normal)
	strokes.surface_add_vertex(a+normal)
	strokes.surface_add_vertex(b-normal*.72)
	strokes.surface_add_vertex(a+normal)
	strokes.surface_add_vertex(b+normal*.72)
	strokes.surface_add_vertex(b-normal*.72)

func advance(p,dt:float,at:Vector3,vent:Vector3,lift:float,skim:float):
	time+=dt
	eye=p.camera.global_position
	var motion:float=p.follow_camera.motion
	var used:=0
	if motion>0.:
		for point in p.flow.nearby:
			var spot:Vector3=point+Vector3.UP*12.2
			var distance:=eye.distance_to(spot)
			if distance>=175. or p.camera.is_position_behind(spot):continue
			var wind:=columns[used]
			wind.position=spot
			var facing:=(eye-spot).slide(Vector3.UP)
			if facing.length_squared()>.001:wind.basis=Basis.looking_at(facing.normalized())
			var mist:=wind.material_override as ShaderMaterial
			mist.set_shader_parameter("wind",lift if point==vent else 0.)
			mist.set_shader_parameter("fade",motion*smoothstep(1.5,11.,facing.length())*(1.-smoothstep(116.,175.,distance)))
			wind.show()
			used+=1
			if used==columns.size():break
	for j in range(used,columns.size()):columns[j].hide()
	if drawing:
		strokes.clear_surfaces()
		drawing=false
	if motion<=0.:return
	var v:Vector3=p.velocity
	var speed:=v.length()
	var pin:Vector3=p.anchor.get("point",Vector3.INF)
	var tag:String=p.hero.CHARACTERS[p.hero.index]
	var black:bool=p._uses_symbiote()
	var electric:=tag in ["miles","street","miles_alt","miles_jacket"]
	var metal:=tag in ["iron_spider","gold_unmasked","hybrid"]
	var comic:=tag in ["ultimate_1610","battle_pass","web_shadows"]
	var tint:=Color("c6efff")
	if p._uses_carnage():tint=Color("b5251c")
	elif black:tint=Color("100f22")
	elif electric:tint=Color("ffb435")
	elif metal:tint=Color("fff394")
	elif comic:tint=Color("ff425a")
	wake+=dt
	if skim>.85 and pin.is_finite():
		var palm:Vector3=p.hero.wrist_position(not p.hero.web_left)
		var back:=-v.slide(Vector3.UP).normalized()
		for j in 12:
			var life:=fposmod(time*6.+j*.618,1.)
			var spray:=back*(1.1+.11*j)+back.cross(Vector3.UP)*sin(j*4.)*.38
			var spark:=palm-Vector3.UP*.055+spray*life+Vector3.UP*.19*sin(life*PI)
			strip(spark,spark+spray*.09,.013,Color(Color("ffcb72") if j%2 else tint,(1.-life)*motion))
	if wake>.28 and speed>19. and (skim>.1 or (not p.grounded and p._floor_distance<.65)):
		var hit:Dictionary=p.street.hit(at+Vector3.UP,at-Vector3.UP)
		if hit and hit.normal.y>.84:
			ground=hit.position
			wake=0.
	if p.flow.leaf_time<.64:
		var u:float=p.flow.leaf_time/.64
		for i in 15:
			var az:=i*2.4+u*1.8
			var dir:=Vector3(sin(az),0,cos(az))
			var leaf:Vector3=p.flow.leaf_at+dir*(.8+u*(1.6+i*.14))+Vector3.UP*(sin(PI*u)*.96-u*u*1.45+.42*sin(i*7.+time*5.))
			var edge:=dir*.112+Vector3.UP*(.08*cos(i*5.+time*18.))
			strip(leaf-edge,leaf+edge,.046,Color(Color("bbd266") if i%3 else Color("edb447"),.9*(1.-u*u)))
	if wake<.45:
		var rain:bool=p.street.atmosphere_index==5
		for i in 12:
			var dir:=Vector3(cos(i*2.4),0,sin(i*2.4))
			var leaf:=ground+dir*(.28+wake*(2.+i*.32))+Vector3.UP*(.05+sin(wake*6.9)*(.22+i*.05))
			var tone:=Color("afeaff") if rain else Color("d1aa76") if i%3 else Color("fff4d2")
			strip(leaf,leaf+dir*.11+Vector3.UP*(.21 if rain else .065*cos(time*28.+i)),.012 if rain else .034,Color(tone,.65*(1.-wake/.45)))
	if drawing:strokes.surface_end()
