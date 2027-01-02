extends RefCounted
# Packet IDs are shared by full and coarse versions. Only swap a complete
# detailed packet, including the final sector upload, into the visible scene.
var tiles: Dictionary={}
var originals: Dictionary={}
var cube:=BoxMesh.new()
var mid:=ShaderMaterial.new()
var mat:=ShaderMaterial.new()
var elapsed:=0.
var last:=Vector3.INF
var facing:=Vector3.ZERO
var focal:=0.
var clock:=0.
var base_near:=0.


func full(id,node):
	originals[id]=node
	if tiles.has(id):tiles[id].visible=false

func drop(id):
	originals.erase(id)
	if tiles.has(id):tiles[id].visible=true

func install(city,msg):
	var id:String=msg.id
	if id=="street_coverage":
		var bytes:=JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data)
		if bytes.size()==4194304:
			var map:=ImageTexture.create_from_image(Image.create_from_data(2048,2048,false,Image.FORMAT_R8,bytes))
			for m in [city.ground,city.lawns,city.skim_material]:m.set_shader_parameter(id,map)
		return
	if msg.data==null:
		if originals.has(id):originals[id].show()
		if tiles.has(id):
			tiles[id].queue_free()
			tiles.erase(id)
		return
	var buf:=JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data).to_float32_array()
	if buf.size()<16:return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=cube
	mm.instance_count=buf.size()>>4
	mm.buffer=buf
	var node:MultiMeshInstance3D=tiles.get(id)
	if not node:
		node=MultiMeshInstance3D.new()
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override=mat
		tiles[id]=node
		city.add_child(node)
	node.multimesh=mm
	if city.districts_view:city.districts_view.watch(node,mm.get_aabb())
	node.visible=not originals.has(id)

func tick(city,dt:float):
	elapsed+=dt
	if elapsed<=0.:return
	var eye:Camera3D=city.camera
	# Reserve precision for the centimetre-spaced street surfaces. A pulled-in
	# camera needs its original clearance by the hero and nearby walls.
	if base_near==0.:base_near=eye.near
	var distance:=eye.global_position.distance_to(city.player.global_position+Vector3.UP*1.2)
	var room:=smoothstep(2.8,6.,distance)
	var altitude:=smoothstep(6.,65.,eye.global_position.y)
	var safe:=lerpf(base_near,lerpf(.32,1.25,altitude),room)
	var next:=minf(safe,move_toward(eye.near,safe,dt*3.))
	if absf(eye.near-next)>.002:eye.near=next
	if eye.far<9300.:
		eye.far=9300.
	clock-=dt
	var dirty:=false
	for j in 3:
		var msg=city.link.nextSky()
		if msg==null:break
		install(city,msg)
		dirty=true
	if clock>0. and not dirty:return
	clock=.12
	var p:=eye.global_position
	var dir:=-eye.global_basis.z
	var size:=Vector2(eye.get_window().size)
	var px:=clampf(.5*size.y/tan(deg_to_rad(eye.fov*.5)),480.,1080.)
	if p.distance_squared_to(last)>48.*48. or dir.dot(facing)<.963 or absf(px-focal)>80.:
		var half:=atan(size.x*.5/px)
		city.link.sky(p.x,p.z,dir.x,dir.z,px,cos(half+.52))
		last=p
		facing=dir
		focal=px
	var sky=city.atlas
	for surface in [mat,mid]:
		surface.set_shader_parameter("key_tint",Vector3(sky.city_light.r,sky.city_light.g,sky.city_light.b))
		surface.set_shader_parameter("horizon",Vector3(sky.horizon.r,sky.horizon.g,sky.horizon.b))
		surface.set_shader_parameter("night",sky.night)
		surface.set_shader_parameter("snow",sky.snow)
	for id in originals:
		if not tiles.has(id):continue
		var tile=tiles[id]
		var bounds:AABB=tile.get_aabb()
		var delta:Vector3=p-p.clamp(bounds.position,bounds.end)
		var threshold:=clampf(px*.45,330.,490.)+(0. if tile.visible else 35.)
		if bounds.end.y>265.:threshold+=130.
		var detailed:=delta.length_squared()<threshold*threshold
		if tile.visible==detailed:
			originals[id].visible=detailed
			tile.visible=not detailed
			if city.districts_view:city.districts_view.dirty=true
