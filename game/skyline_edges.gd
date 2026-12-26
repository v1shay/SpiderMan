extends Node3D
## Stream exact exposed roof boundaries in a 200 m cell grid. No rail meshes.
var street
var live_profiles := false
var spans := []
var nodes := {}
var regions := {}
var data=preload("res://packet_reader.gd").new()
var last := Vector3.INF
var indexed_blocks := -1
var indices := []

func setup(_full:bool):
	for row in JSON.parse_string(FileAccess.get_file_as_string("res://semantic/ledges.json")):
		regions.get_or_add(Vector2i(row[0],row[1]),[]).append([int(row[2]),int(row[3])])
	

func refresh(_at:Vector3):
	# Retain the live path and its connected corners until the grind ends.
	pass

func nearby(at:Vector3):
	if indexed_blocks==data.blocks.size() and at.distance_squared_to(last)<12.*12.:return indices
	indexed_blocks=data.blocks.size()
	last=at
	nodes.clear()
	spans.clear()
	var cell:=Vector2i(floori(at.x/200.),floori(at.z/200.))
	for x in range(-1,2):
		for z in range(-1,2):
			for block in regions.get(cell+Vector2i(x,z),[]):
				if not data.blocks.has(block[0]):continue
				data.seek(block[0])
				var bytes:=data.get_buffer(block[1]*28)
				for j in range(0,bytes.size(),28):
					var a:=Vector3(bytes.decode_float(j+4),bytes.decode_float(j+8),bytes.decode_float(j+12))
					var b:=Vector3(bytes.decode_float(j+16),bytes.decode_float(j+20),bytes.decode_float(j+24))
					var length:=a.distance_to(b)
					if length<8. or length>132. or absf(a.y-b.y)>.025 or a.y<5.:continue
					if Geometry3D.get_closest_point_to_segment(at,a,b).distance_squared_to(at)>76.*76.:continue
					var path:=PackedVector3Array()
					var steps:=ceili(length/1.6)
					path.append(a)
					for n in range(1,steps):path.append(a.lerp(b,float(n)/steps))
					path.append(b)
					for end in [a,b]:nodes.get_or_add(end,[]).append(spans.size())
					spans.append([path,2,bytes.decode_u32(j)])
	indices=range(spans.size())
	return indices

func exposed(point:Vector3, tangent:Vector3) -> bool:
	# Exclude internal seams, stacked faces and party walls at capture.
	var across:=tangent.cross(Vector3.UP)*.48
	var supports:=0
	var drops:=0
	for probe in [point+across,point-across]:
		var ray:Dictionary=street.hit(probe+Vector3.UP*.85,probe-Vector3.UP*1.5)
		if ray.is_empty():drops+=1
		elif absf(ray.position.y-point.y)<.18:supports+=1
	return supports==1 and drops==1
