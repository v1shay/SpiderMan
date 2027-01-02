extends "res://thread_sites.gd"
const STYLES=["atrium","clock","exchange","foundry","solar","lattice","crown"]
const ROOFS=["atrium","clock","exchange","foundry","solar","crown","relay","steam"]
var roof_count:=0
var gardens={}
var stands={}
var count=0
var single={}
var canopy_material=ShaderMaterial.new()
# Immutable placement data stays packed. Only the current search window
# and any still-mounted sectors own decoded rows.
var ground39:PackedFloat32Array
var roof39:PackedFloat32Array
var index39:PackedInt32Array
var last_sector39:=Vector2i(2147483647,2147483647)
var single_keys39:={}
func install(parent,loader):
	host=parent
	packs=loader
	canopy_material.shader=preload("res://grove.gdshader")
	ground39=FileAccess.get_file_as_bytes("res://gardens.bin").decompress_dynamic(2000000,FileAccess.COMPRESSION_DEFLATE).to_float32_array()
	roof39=FileAccess.get_file_as_bytes("res://skyways32.bin").decompress_dynamic(1000000,FileAccess.COMPRESSION_DEFLATE).to_float32_array()
	index39=FileAccess.get_file_as_bytes("res://sectors39.bin").decompress_dynamic(2000000,FileAccess.COMPRESSION_DEFLATE).to_int32_array()
	count=ground39.size()/4
	roof_count=roof39.size()/5

func decode39(k:Vector2i):
	if tiles.has(k) or absi(k.x)>32767 or absi(k.y)>32767:return
	var code:=k.x*65536+k.y
	var lo:=0
	var hi:=index39[0]
	while lo<hi:
		var mid:=(lo+hi)>>1
		if index39[1+mid*2]<code:lo=mid+1
		else:hi=mid
	if lo==index39[0] or index39[1+lo*2]!=code:return
	var rows:=[]
	for offset in range(index39[2+lo*2],index39[4+lo*2]):
		var i:=index39[offset]
		if i>=0:
			var point:=Vector3(ground39[i],-.24,ground39[i+1])
			var angle:=ground39[i+2]
			var style:String=STYLES[int(ground39[i+3])%8]
			rows.append([style,point,Vector3(-sin(angle),0,-cos(angle))])
			if ground39[i+3]>=8.:
				var id:="thread/%s/%s" % [style,point]
				single[id]=true
				single_keys39.get_or_add(k,[]).append(id)
		else:
			var j:=-1-i
			var angle:=roof39[j+3]
			rows.append([ROOFS[int(roof39[j+4])],Vector3(roof39[j],roof39[j+1],roof39[j+2]),Vector3(-sin(angle),0,-cos(angle))])
	tiles[k]=rows

func window39(center:Vector2i):
	if center==last_sector39:return
	last_sector39=center
	for x in range(center.x-3,center.x+4):
		for z in range(center.y-3,center.y+4):
			decode39(Vector2i(x,z))

func trim39(center:Vector2i):
	for k:Vector2i in tiles.keys():
		if mounted.has(k) or (absi(k.x-center.x)<=3 and absi(k.y-center.y)<=3):continue
		for id in single_keys39.get(k,[]):single.erase(id)
		single_keys39.erase(k)
		tiles.erase(k)

var streaming_enabled:=true
func sync(eye:Vector3)->void:
	if not streaming_enabled:return
	if eye.distance_squared_to(last_eye)<100.:return
	var center:=key(eye)
	window39(center)
	super.sync(eye)
	trim39(center)

# Bake one vertex-coloured grove per style. Sector instances share the same mesh.
func grove(style):
	if gardens.has(style):return gardens[style]
	var bytes=FileAccess.get_file_as_bytes("res://grove40_"+style+".bin")
	var data=bytes_to_var(bytes.decompress_dynamic(2000000,FileAccess.COMPRESSION_DEFLATE))
	var geometry=ArrayMesh.new()
	geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data[1])
	geometry.surface_set_material(0,canopy_material)
	stands[style]=data[0]
	gardens[style]=geometry
	return geometry

func _solids(body: StaticBody3D,kind: String,stretch: float)->void:
	super._solids(body,kind,stretch)
	if body.position.y>1. or single.has(body.get_meta("semantic_id")):return
	var garden=MeshInstance3D.new()
	garden.mesh=grove(kind)
	garden.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(garden)
	for row in stands[kind]:
		var p=row[0]
		box(body,p+UP*.22,Vector3(6.,.55,6.),shapes)
		box(body,p+UP*row[1]*.5,Vector3(.52,row[1],.53),shapes)
		box(body,p+UP*.76-Vector3.RIGHT*signf(p.x)*2.8,Vector3(.92,.63,4.6),shapes)
