extends RefCounted
## Each shared shell uses the rendered mesh's actual horizontal AABB center
## and minimum Y. Canopies and low planting do not obstruct movement.
const ROOT:="res://curb/"
const KINDS:=["","trunk","streetlight","traffic","bench","bin","street_fixture","planting"]
var count:=0
var surfaces:=0
var triangles:=0
var trunks:=0
var models:=0
var _grid:=PackedInt32Array()
var _offset:=PackedInt32Array()
var _file=preload("res://packet_reader.gd").new()
var _models:Dictionary={}
var _tiles:Dictionary={}
var _keys:Array

func setup(keys:Array)->void:
	if not FileAccess.file_exists(ROOT+"shells.bin") or not FileAccess.file_exists(ROOT+"grid.bin"):return
	_keys=keys
	expected=FileAccess.get_file_as_bytes("res://curb/grid.bin")
	_offset.resize(1024*1024)
	var f:=FileAccess.open(ROOT+"shells.bin",FileAccess.READ)
	while f.get_position()<f.get_length():
		var key:=f.get_32()
		var n:=f.get_32()
		var tree:=f.get_32()
		var socket:=f.get_buffer(12).to_vector3_array()[0]
		var unit:=f.get_float()
		_models[2*key+tree]=[null,n,unit,socket,Vector3.ZERO,0.,Vector3.ZERO,PackedByteArray()]
	models=_models.size()

func has_tile(id:int)->bool:
	return not _offset.is_empty() and _offset[id]!=0

func load_tile(id:int,root:Node3D)->void:
	if not has_tile(id):return
	var j:=_offset[id]-1
	var start:=_grid[j+1]
	var total:=_grid[j+2]
	_file.seek(start*32)
	var rows:=_file.get_buffer(total*32).to_float32_array()
	var n:=0
	var trees:=0
	var anchors:Array[Dictionary]=[]
	var placements:=PackedInt32Array()
	var body:=StaticBody3D.new()
	body.name="Curb"
	body.collision_layer=1
	body.collision_mask=0
	# Curbs may be fallback web anchors, never generic facade-ray targets.
	body.set_meta("web_surface",false)
	body.set_meta("semantic_kind","curb")
	body.set_meta("curb_tile",id)
	for i in range(0,rows.size(),8):
		var kind:=int(rows[i+6])
		if kind==7:continue
		var k:=int(rows[i+5])
		var tree:=int(kind==1)
		var shell:Array=shell33(2*k+tree)
		var base:=Vector3(rows[i],rows[i+1],rows[i+2])
		var rot:=Basis(Vector3.UP,rows[i+3])
		var s:=rows[i+4]
		var owner:=body.create_shape_owner(body)
		if kind==2 and shell[6].distance_to(shell[4])*s>1.45:
			var post=CylinderShape3D.new()
			post.radius=.145
			post.height=shell[5]*s
			body.shape_owner_set_transform(owner,Transform3D(rot,base+rot*shell[4]*s+Vector3.UP*post.height*.5))
			body.shape_owner_add_shape(owner,post)
		else:
			body.shape_owner_set_transform(owner,Transform3D(rot.scaled(Vector3.ONE*(s/shell[2])),base))
			body.shape_owner_add_shape(owner,shell[0])
		placements.append(i/8)
		n+=shell[1]
		trees+=tree
		if kind==2 or kind==3:
			var point:Vector3=base+rot*(shell[3]*s)
			if point.y>3.3:
				anchors.append({"point":point+Vector3.UP*.065,"type":"pole",
					"label":"Lamppost" if kind==2 else "Traffic signal","semantic_id":"curb/%d"%(start+i/8)})
	if placements.is_empty():body.free()
	else:root.add_child(body)
	_tiles[id]=[start,rows,placements,anchors,n,trees]
	count+=total
	surfaces+=placements.size()
	triangles+=n
	trunks+=trees

func unload_tile(id:int)->void:
	if not _tiles.has(id):return
	var data:Array=_tiles[id]
	count-=data[1].size()/8
	surfaces-=data[2].size()
	triangles-=data[4]
	trunks-=data[5]
	_tiles.erase(id)

func sockets(pos:Vector3,dest:Array[Dictionary])->void:
	dest.clear()
	for data in _tiles.values():
		for anchor:Dictionary in data[3]:
			if pos.distance_squared_to(anchor.point)<84.*84.:dest.append(anchor)

func lookup(body:Object,shape:int)->Dictionary:
	if not is_instance_valid(body) or not body.has_meta("curb_tile"):return {}
	var id:int=body.get_meta("curb_tile")
	if not _tiles.has(id):return {}
	var tile:Array=_tiles[id]
	if shape<0 or shape>=tile[2].size():return {}
	var index:int=tile[2][shape]
	var record:int=tile[0]+index
	var a:PackedFloat32Array=tile[1]
	var j:=index*8
	var key:=int(a[j+5])
	var kind:=int(a[j+6])
	return {"semantic_id":"curb/%d"%record,"record":record,"key":key,"model":_keys[key],
		"origin":Vector3(a[j],a[j+1],a[j+2]),"yaw":a[j+3],"scale":a[j+4],
		"district":int(a[j+7]),"kind":KINDS[kind],"type":kind}

var expected:PackedByteArray
func missing_tile(id:int)->bool:
	return _offset[id]==0 and (expected[id>>3] & (1<<(id&7)))!=0
var free38:Array[int]=[]
var refs38:Dictionary={}
func register_cell(header:PackedInt32Array):
	var cell:int=header[0]
	refs38[cell]=refs38.get(cell,0)+1
	if _offset[cell]:return
	if free38.is_empty():
		_offset[cell]=_grid.size()+1
		_grid.append_array(header)
	else:
		var slot:int=free38.pop_back()
		_offset[cell]=slot+1
		for column in header.size():_grid[slot+column]=header[column]
func release_cell38(cell:int)->bool:
	if not refs38.has(cell):return false
	if refs38[cell]>1:
		refs38[cell]-=1
		return false
	refs38.erase(cell)
	free38.append(_offset[cell]-1)
	_offset[cell]=0
	return true

func shell33(code:int):
	var item=_models.get(code)
	if item!=null and item[0]==null:
		if item[-1].is_empty():return null
		var points:PackedVector3Array=item[-1].to_vector3_array()
		item[-1]=PackedByteArray()
		var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		shape.set_faces(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*item[2]),Vector3.ZERO)*points)
		item[0]=shape
		var socket:Vector3=item[3]
		var axis=Vector3.ZERO
		var peak=0.
		var sample_count=0
		for v in points:
			peak=maxf(peak,v.y)
			if v.y<socket.y*.26:
				axis+=v.slide(Vector3.UP)
				sample_count+=1
		axis/=maxi(1,sample_count)
		var tip=axis
		for v in points:
			if v.y>peak*.88 and v.slide(Vector3.UP).distance_squared_to(axis)>tip.distance_squared_to(axis):
				tip=v.slide(Vector3.UP)
		item[4]=axis
		item[5]=peak
		item[6]=tip
	return item
