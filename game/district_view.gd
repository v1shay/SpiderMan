extends Node
# Static world-space building sections only. The portal camera retains
# access to the originals. Nothing changes collision, traffic or streaming.
const FAR := 1 << 14
const PACK := 1 << 13
const HIDDEN := 1 << 12
const MAIN_ONLY := 1 << 17
const GUARD := 1.06
var city
var eye:Camera3D
var index
var parts:Dictionary={}
var nodes:Dictionary={}
var serial:=0
var buffer:SubViewport
var lens:Camera3D
var proxy:MeshInstance3D
var material:ShaderMaterial
var snapshot:=Transform3D.IDENTITY
var previous:=Vector3.INF
var previous_basis:=Basis.IDENTITY
var stable:=0.
var age:=0.
var dirty:=true
var cache:=false
var stats
var captures:=0
var version:=[]

func setup(runtime,with_cache:bool,diagnostics:bool):
	city=runtime
	index=JavaScriptBridge.get_interface("smv2District")
	eye=city.camera
	process_priority=99
	cache=with_cache
	eye.cull_mask &= ~(PACK|HIDDEN)
	if diagnostics:stats=JavaScriptBridge.get_interface("document").documentElement.dataset

func track(id,node:MeshInstance3D):
	if not parts.has(id):parts[id]=[]
	var box:=node.mesh.get_aabb()
	var p:=box.get_center()
	var h:=box.size*.5
	serial+=1
	parts[id].append(serial)
	nodes[serial]=node
	index.add(id,serial,p.x,p.y,p.z,h.x,h.y,h.z)

# Non-shadowing props use the same conservative wall tests as building packets.
# A hidden layer leaves the geometry intact for secondary cameras.
var prop_nodes:Dictionary={}
func watch(node:GeometryInstance3D,box:AABB):
	if node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:return
	var id:int=node.get_meta("prop_index",0)
	if id==0:
		serial+=1
		id=serial
		prop_nodes[id]=node
		node.set_meta("prop_index",id)
		node.tree_exiting.connect(unwatch.bind(id),CONNECT_ONE_SHOT)
	node.layers=1
	var c:=box.get_center()
	var h:=box.size*.5+Vector3.ONE
	index.registerProp(id,c.x,c.y,c.z,h.x,h.y,h.z)

func unwatch(id):
	prop_nodes.erase(id)
	index.forgetProp(id)

func drop(id):
	if not parts.has(id):return
	index.drop(id)
	for key in parts[id]:nodes.erase(key)
	parts.erase(id)
	dirty=true

func screen(layer:int,effect:Shader)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.layers=layer
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin=16384.
	node.mesh=QuadMesh.new()
	node.mesh.size=Vector2(2.,2.)
	node.material_override=ShaderMaterial.new()
	node.material_override.shader=effect
	return node

func allocate():
	buffer=SubViewport.new()
	buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
	buffer.world_3d=city.get_world_3d()
	buffer.positional_shadow_atlas_size=0
	buffer.canvas_cull_mask=0
	add_child(buffer)
	lens=Camera3D.new()
	# Store linear-exposure color and numeric depth. Applying ACES to
	# the packed channels mixes distance into the low byte and stripes roofs.
	lens.environment=city.world.duplicate()
	lens.environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	lens.environment.tonemap_exposure=1.
	lens.environment.adjustment_enabled=false
	lens.cull_mask=FAR|PACK
	lens.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Share the world's directional lighting with the snapshot camera.
	city.sun.layers |= FAR
	buffer.add_child(lens)
	lens.make_current()
	var pack=screen(PACK,preload("res://midtown/district_pack.gdshader"))
	lens.add_child(pack)
	pack.position.z=-1.
	proxy=screen(MAIN_ONLY,preload("res://midtown/district_project.gdshader"))
	eye.add_child(proxy)
	proxy.position.z=-1.
	material=proxy.material_override
	material.set_shader_parameter("district",buffer.get_texture())

func classify(p:Vector3):
	var changes:String=index.update(p.x,p.y,p.z)
	if changes.is_empty():return
	var values:=changes.split_floats(",")
	for j in range(0,values.size(),2):
		if values[j]<0:
			prop_nodes[-int(values[j])].layers=int(values[j+1])
			continue
		var node:MeshInstance3D=nodes[int(values[j])]
		node.layers=int(values[j+1])
		if node.layers!=HIDDEN:
			node.material_override=city.horizon_stream.mid if node.layers==FAR else city.clay
	dirty=true

func original():
	if proxy:proxy.visible=false
	if (eye.cull_mask & FAR)==0:eye.cull_mask |= FAR

func _process(dt):
	if not city.ready_for_play or city.paused:return
	var pose:=eye.get_camera_transform()
	var p:=pose.origin
	if not proxy or not proxy.visible or age>.45 or p!=previous or dirty:classify(p)
	var still:bool=previous.distance_to(p)<.75*dt and previous_basis.z.dot(pose.basis.z)>.99999
	previous=p
	previous_basis=pose.basis
	stable=stable+dt if still else 0.
	age+=dt
	if stats:
		stats.districtFar=str(index.far)
		stats.districtHidden=str(index.hidden)
		stats.districtCaptures=str(captures)+("/on" if proxy and proxy.visible else "/live")
	if not cache or stable<.35 or index.far<25 or index.hidden>index.far*.3 or city.atlas.flash>.01:
		original()
		return
	if dirty and age<.42:
		original()
		return
	var size:Vector2i=eye.get_viewport().size
	var state:Array=[size,eye.fov,city.atlas.weather,city.atlas.current,city.print_pass.mode]
	var moved:=p.distance_to(snapshot.origin)
	var angle:=snapshot.basis.get_rotation_quaternion().angle_to(pose.basis.get_rotation_quaternion())
	var refresh:bool=dirty or age>.48 or state!=version or moved>.18 or angle>.014
	if refresh and age<.32:
		stable=0.
		original()
		return
	if refresh:
		if not buffer:allocate()
		var extent:=Vector2i(2*roundi(size.x*.375),roundi(size.y*.75))
		buffer.size=Vector2i(extent.x*2,extent.y)
		var slope:=tan(deg_to_rad(eye.fov)*.5)*GUARD
		lens.fov=rad_to_deg(2.*atan(slope))
		lens.near=12.
		lens.far=eye.far
		for property in [&"ambient_light_color",&"ambient_light_energy",&"fog_light_color",&"fog_light_energy",&"fog_density",&"fog_height",&"fog_height_density"]:
			lens.environment.set(property,city.world.get(property))
		lens.global_transform=pose
		snapshot=pose
		version=state
		age=0.
		dirty=false
		captures+=1
		material.set_shader_parameter("slope",Vector2(slope*extent.x/extent.y,slope))
		buffer.render_target_update_mode=SubViewport.UPDATE_ONCE
	material.set_shader_parameter("to_snapshot",snapshot.affine_inverse()*pose)
	if (eye.cull_mask & FAR)!=0:eye.cull_mask &= ~FAR
	proxy.visible=true
