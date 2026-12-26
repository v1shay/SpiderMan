extends RefCounted
## Physical wall fittings share 64 m visibility cells with architecture. Each tile
## owns one body, with per-shape record lookup for rays and character contacts.
const ROOT := "res://facades/"
const KINDS := ["","ladder","fire_escape","platform","sign","fixture","trim"]
const LABELS := ["","Ladder","Fire escape","Platform","Sign","Fixture","Trim"]
var _index:=PackedInt32Array()
var _grid:=PackedInt32Array()
var _records=preload("res://packet_reader.gd").new()
var _models:Dictionary={}
var _active:Dictionary={}
var _keys:Array
var models:=0
var count:=0
var surfaces:=0
var triangles:=0

func setup(keys:Array,catalog:Dictionary) -> void:
	if not FileAccess.file_exists(ROOT+"grid.bin"):return
	_keys=keys
	expected=FileAccess.get_file_as_bytes("res://facades/grid.bin")
	_index.resize(1024*1024)
	var f:=FileAccess.open(ROOT+"shells.bin",FileAccess.READ)
	while f.get_position()<f.get_length():
		var id:=f.get_32()
		var n:=f.get_32()
		f.get_32()
		var top:=f.get_buffer(12).to_vector3_array()[0]
		var dims:Array=catalog[_keys[id]]
		var size:=Vector3(dims[3],dims[4],dims[5])
		var unit:=3./maxf(size.x,maxf(size.y,size.z))
		_models[id]=[null,n,top,unit,size,PackedByteArray()]
	models=_models.size()

func has_tile(id:int)->bool:
	return not _index.is_empty() and _index[id]!=0

func load_tile(id:int,root:Node3D,anchors:Array[Dictionary]) -> void:
	if not has_tile(id):return
	var offset:=_index[id]-1
	var start:=_grid[offset+1]
	var total:=_grid[offset+2]
	_records.seek(start*48)
	var rows:=_records.get_buffer(total*48).to_float32_array()
	var body:=StaticBody3D.new()
	body.name="WallFittings"
	body.collision_layer=5
	body.collision_mask=0
	body.set_meta("web_surface",true)
	body.set_meta("semantic_kind","facade")
	body.set_meta("facade_tile",id)
	var placements:=PackedInt32Array()
	var climbs:Array[Dictionary]=[]
	var n:=0
	for j in range(0,rows.size(),12):
		var kind:=int(rows[j+9])
		if kind==6:continue # Paint and thin trim use the supporting wall.
		var key:=int(rows[j+7])
		var shell:Array=shell33(key)
		var p:=Vector3(rows[j],rows[j+1],rows[j+2])
		var b:=Basis(Vector3.UP,rows[j+3])
		var s:=Vector3(rows[j+4],rows[j+5],rows[j+6])
		var tr:=Transform3D(b.scaled_local(s/shell[3]),p)
		var owner:=body.create_shape_owner(body)
		body.shape_owner_set_transform(owner,tr)
		body.shape_owner_add_shape(owner,shell[0])
		n+=shell[1]
		placements.append(j/12)
		var top:Vector3=p+b*(shell[2]*s)
		var out:=Vector3(sin(rows[j+10]),0,cos(rows[j+10]))
		var size:Vector3=shell[4]*s
		if kind==1:
			var end:=p+Vector3.UP*size.y
			var depth:=absf(out.dot(b.x))*size.x+absf(out.dot(b.z))*size.z
			climbs.append({"bottom":p,"top":end,"out":out,"depth":depth,
				"rung":(.29 if key==504 else .21)*s.y,"first_rung":(.21 if key==504 else .15)*s.y,
				"landing":end-out*(.85+depth*.5),"semantic_id":"facade/%d"%(start+j/12),
				"record":start+j/12,"key":key,"building":int(rows[j+8])})
		if top.y>3.0 and maxf(size.x,size.y)>.55:
			anchors.append({"point":top+out*.07+Vector3.UP*.07,"label":LABELS[kind],
				"type":"wall","semantic_id":"facade/%d"%(start+j/12)})
	if placements.is_empty():body.free()
	else:root.add_child(body)
	_active[id]=[start,rows,placements,climbs,n]
	count+=total
	surfaces+=placements.size()
	triangles+=n

func unload_tile(id:int)->void:
	if not _active.has(id):return
	var tile:Array=_active[id]
	count-=tile[1].size()/12
	surfaces-=tile[2].size()
	triangles-=tile[4]
	_active.erase(id)

func nearby_ladders(pos:Vector3,dest:Array[Dictionary])->void:
	dest.clear()
	for tile in _active.values():
		for climb:Dictionary in tile[3]:
			if pos.distance_squared_to(climb.bottom)<84.*84.:dest.append(climb)

func lookup(body:Object,shape:int)->Dictionary:
	if not is_instance_valid(body) or not body.has_meta("facade_tile"):return {}
	var cell:int=body.get_meta("facade_tile")
	if not _active.has(cell):return {}
	var tile:Array=_active[cell]
	if shape<0 or shape>=tile[2].size():return {}
	var index:int=tile[2][shape]
	var rec:int=tile[0]+index
	var rows:PackedFloat32Array=tile[1]
	var j:=index*12
	var key:=int(rows[j+7])
	var kind:=int(rows[j+9])
	var base:=Vector3(rows[j],rows[j+1],rows[j+2])
	var normal:=Vector3(sin(rows[j+10]),0,cos(rows[j+10]))
	var size:Vector3=_models[key][4]*Vector3(rows[j+4],rows[j+5],rows[j+6])
	var data:={"semantic_id":"facade/%d"%rec,"record":rec,"key":key,"model":_keys[key],
		"building":int(rows[j+8]),"district":int(rows[j+11]),"kind":KINDS[kind],"type":kind,
		"origin":base,"out":normal,"size":size,"yaw":rows[j+3],"web_surface":true}
	if kind==1:
		for climb:Dictionary in tile[3]:
			if climb.record==rec:
				data.merge(climb)
				break
	return data

var expected:PackedByteArray
func missing_tile(id:int)->bool:
	return _index[id]==0 and (expected[id>>3] & (1<<(id&7)))!=0
var free38:Array[int]=[]
var refs38:Dictionary={}
func register_cell(header:PackedInt32Array):
	var cell:int=header[0]
	refs38[cell]=refs38.get(cell,0)+1
	if _index[cell]:return
	if free38.is_empty():
		_index[cell]=_grid.size()+1
		_grid.append_array(header)
	else:
		var slot:int=free38.pop_back()
		_index[cell]=slot+1
		for column in header.size():_grid[slot+column]=header[column]
func release_cell38(cell:int)->bool:
	if not refs38.has(cell):return false
	if refs38[cell]>1:
		refs38[cell]-=1
		return false
	refs38.erase(cell)
	free38.append(_index[cell]-1)
	_index[cell]=0
	return true

func shell33(code:int):
	var item=_models.get(code)
	if item!=null and item[0]==null:
		if item[-1].is_empty():return null
		var points:PackedVector3Array=item[-1].to_vector3_array()
		item[-1]=PackedByteArray()
		var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		shape.set_faces(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*item[3]),Vector3.ZERO)*points)
		item[0]=shape
	return item
