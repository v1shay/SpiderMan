extends Node3D
## Whole-city collision stream. 64 m tiles store render triangles and instanced
## model references. Long triangles split around AABB midplanes so each point is
## within 29 m per axis of its assigned tile. A 2-cell collar covers a 68 m web.
var facades:=preload("res://facade_stream.gd").new()
var grips:=preload("res://city_grips.gd").new()
var curb:=preload("res://curb_collision.gd").new()
var curb_sockets:Array[Dictionary]=[]
var ladders:Array[Dictionary]=[]
var active: Dictionary={}
var triangles:int=0
var props:int=0
var models:int=0
var load_usec:int=0
var _world
var _file=preload("res://packet_reader.gd").new()
var _grid: PackedInt32Array
var _offset:=PackedInt32Array()
var _shapes: Dictionary={}
var _last:=Vector2i(-9999,-9999)
var _socket_center:=Vector3.INF
var _pending:Array[int]=[]
var _keys:Array
var cleared32:=FileAccess.get_file_as_bytes("res://clear32.bin").decompress_dynamic(400000,FileAccess.COMPRESSION_DEFLATE)
func cleared_detail(id:int)->bool:
	if id>=4000000:return true
	return id>=0 and (id>>3)<cleared32.size() and (cleared32[id>>3] & (1<<(id&7)))!=0

func stats() -> Dictionary:
	return {"curb_records":curb.count,"curb_surfaces":curb.surfaces,"curb_trunks":curb.trunks,"curb_sockets":curb_sockets.size(),"curb_triangles":curb.triangles,"facade_records":facades.count,"facade_surfaces":facades.surfaces,"facade_triangles":facades.triangles,"ladders":ladders.size(),"cells":active.size(),"triangles":triangles,"props":props,"models":models,"sockets":_world.sockets.size(),"load_usec":load_usec,"pending":_pending.size()}

func _shape(data:PackedVector3Array) -> ConcavePolygonShape3D:
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(data)
	return shape

func setup(world) -> void:
	_world=world
	add_child(grips)
	expected=FileAccess.get_file_as_bytes("res://physics/grid.bin")
	_offset.resize(1024*1024)
	_keys=JSON.parse_string(FileAccess.get_file_as_string("res://atlas/keys.json"))
	var catalog:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://atlas/props.json"))
	var f:=FileAccess.open("res://physics/shells.bin",FileAccess.READ)
	while f.get_position()<f.get_length():
		var id:=f.get_32()
		var count:=f.get_32()
		var elevated:=f.get_32()
		var top:=f.get_buffer(12).to_vector3_array()[0]
		# Keep shared concave shells close to physical scale, even when a source
		# mesh was authored in millimetres or hundreds of metres per unit.
		var dims:Array=catalog[_keys[id]]
		var unit:=3.0/maxf(dims[3],maxf(dims[4],dims[5]))
		_shapes[id]=[null,count,top*unit,elevated,unit,PackedByteArray()]
	models=_shapes.size()
	facades.setup(_keys,catalog)
	curb.setup(_keys)

func curb_hit(hit:Dictionary)->Dictionary:
	return curb.lookup(hit.get("collider"),hit.get("shape",-1))

func facade_hit(hit:Dictionary)->Dictionary:
	return facades.lookup(hit.get("collider"),hit.get("shape",-1))

func _body(parent:Node3D,web:bool,kind:String) -> StaticBody3D:
	var b:=StaticBody3D.new()
	b.collision_layer=5 if web else 1
	b.collision_mask=0
	b.set_meta("web_surface",web)
	b.set_meta("semantic_kind",kind)
	parent.add_child(b)
	return b

func _add(b:StaticBody3D,shape:Shape3D,t:=Transform3D.IDENTITY) -> void:
	var s:=CollisionShape3D.new()
	s.shape=shape
	s.transform=t
	b.add_child(s)

var contacts_dirty=false
var deck_traffic
func _load_tile(id:int) -> void:
	contacts_dirty=true
	if missing_tile(id) or curb.missing_tile(id) or facades.missing_tile(id):return
	var i:=_offset[id]-1
	if i>=0 and not _file.blocks.has(_grid[i+1]):return
	if facades.has_tile(id) and not facades._records.blocks.has(facades._grid[facades._index[id]]*48):return
	if curb.has_tile(id) and not curb._file.blocks.has(curb._grid[curb._offset[id]]*32):return
	var root:=Node3D.new()
	var anchors:Array[Dictionary]=[]
	facades.load_tile(id,root,anchors)
	curb.load_tile(id,root)
	if i<0:
		active[id]=[root,0,0,anchors]
		add_child(root)
		return
	var n:=_grid[i+2]+_grid[i+3]
	_file.seek(_grid[i+1])
	for j in 2:
		var size:=_grid[i+j+2]
		if size>0:
			var points:=_file.get_buffer(size*36).to_vector3_array()
			_add(_body(root,j==0,"building" if j==0 else "ground"),_shape(points))
	if _grid[i+4]>0:
		var corners:=_file.get_buffer(_grid[i+4]*12).to_vector3_array()
		for v in corners:
			anchors.append({"point":v+Vector3.UP*.09,"label":"Roof edge","type":"roof","semantic_id":"building/%s"%id})
	var np:=_grid[i+5]
	if np:
		var v:=_file.get_buffer(np*32).to_float32_array()
		var b:=_body(root,true,"rooftop")
		for j in range(0,v.size(),8):
			if cleared_detail(int(v[j+6])):continue
			var m:=int(v[j+5])
			var item:Array=shell33(m)
			var t:=Transform3D(Basis(Vector3.UP,v[j+3]).scaled(Vector3.ONE*(v[j+4]/item[4])),Vector3(v[j],v[j+1],v[j+2]))
			if deck_traffic and deck_traffic.on_deck(t.origin):continue
			# One owner and transform per prop. Physics can now reject distant
			# sections of a dense shell before doing any triangle casts.
			var owner:=b.create_shape_owner(b)
			b.shape_owner_set_transform(owner,t)
			for shape in item[0]:
				b.shape_owner_add_shape(owner,shape)
			n+=item[1]
			var top:Vector3=t*item[2]
			var h:=top.y-t.origin.y
			if h>=1.25:
				var pole:bool=h>3.2 and (item[3]!=0 or "pole" in _keys[m] or "antenna" in _keys[m] or "radio" in _keys[m] or "power" in _keys[m])
				anchors.append({"point":top+Vector3.UP*.09,"label":"Mast" if pole else "Rooftop","type":"pole" if pole else "roof","semantic_id":"prop/%d"%int(v[j+6])})
				if pole:
					anchors[-1].stem=t.origin
					anchors[-1].arm=t.basis.x.normalized()
	active[id]=[root,n,np,anchors]
	triangles+=n
	props+=np
	add_child(root)

func _refresh(pos:Vector3) -> void:
	_socket_center=pos
	_world.sockets.clear()
	facades.nearby_ladders(pos,ladders)
	curb.sockets(pos,curb_sockets)
	grips.refresh(self,pos)
	for cell in active.values():
		for a:Dictionary in cell[3]:
			if pos.distance_squared_to(a.point)<84.*84.:_world.sockets.append(a)

# The worker can finish the first batch before all three collision
# streams cover the spawn. Keep expected cells queued across arrivals.
# The forced scan at release remains the final safety check.
var _opening_tiles:Array[int]=[]
var _opening_center:=Vector2i.MAX
func stage_opening(pos:Vector3) -> bool:
	var here:=Vector2i(floori(pos.x/64.),floori(pos.z/64.))+Vector2i(512,512)
	if here!=_opening_center:
		_opening_center=here
		_opening_tiles.clear()
		for ring in 3:
			for x in range(-ring,ring+1):
				for z in range(-ring,ring+1):
					if maxi(absi(x),absi(z))!=ring:continue
					var id:=(here.x+x)*1024+here.y+z
					if id<0 or id>=_offset.size():continue
					if _offset[id] or facades.has_tile(id) or curb.has_tile(id) or missing_tile(id) or facades.missing_tile(id) or curb.missing_tile(id):
						_opening_tiles.append(id)
	# Skip waiting cells without losing their priority on the next frame.
	for i in _opening_tiles.size():
		var id:int=_opening_tiles[i]
		if not active.has(id):
			if missing_tile(id) or facades.missing_tile(id) or curb.missing_tile(id):continue
			_load_tile(id)
			if not active.has(id):continue
		_opening_tiles.remove_at(i)
		break
	return _opening_tiles.is_empty()

# The 7x7 window can turn over completely on a portal crossing. Keep
# distant bodies registered until their turn, then remove each tile and
# its lookup data together. Rebuild the list on moves and reservations.
var _retiring:Array[int]=[]
var _last_stream_frame:=-1
func _retire_distant(start:int) -> void:
	var count:=0
	while not _retiring.is_empty() and count<3:
		if count>0 and Time.get_ticks_usec()-start>=800:break
		var id:int=_retiring.pop_back()
		if reserved.has(id) or not active.has(id):continue
		var old:Array=active[id]
		triangles-=old[1]
		props-=old[2]
		remove_child(old[0])
		old[0].queue_free()
		facades.unload_tile(id)
		curb.unload_tile(id)
		active.erase(id)
		count+=1

func update_at(pos:Vector3,force:=false) -> void:
	var here:=Vector2i(floori(pos.x/64.),floori(pos.z/64.))+Vector2i(512,512)
	var start:=Time.get_ticks_usec()
	var changed:=here!=_last or force
	# Multiple physics ticks can run before one draw. Collision under
	# the player stays synchronous, but outer rings get one slice per draw.
	var frame:=Engine.get_process_frames()
	var can_stream:=frame!=_last_stream_frame
	if changed:
		_last=here
		_pending.clear()
		_retiring.clear()
		for id:int in active:
			var d:=Vector2i(id>>10,id&1023)-here
			if maxi(absi(d.x),absi(d.y))>3 and not reserved.has(id):
				_retiring.append(id)
		for ring in 4:
			for x in range(-ring,ring+1):
				for z in range(-ring,ring+1):
					if maxi(absi(x),absi(z))!=ring:continue
					var id:=(here.x+x)*1024+here.y+z
					if id<0 or id>=_offset.size() or (not _offset[id] and not facades.has_tile(id) and not curb.has_tile(id)) or active.has(id):continue
					if ring<=1 or (force and ring<=2):_load_tile(id)
					else:_pending.append(id)
		load_usec=Time.get_ticks_usec()-start
	elif can_stream and not _pending.is_empty():
		while not _pending.is_empty():
			var next_id=_pending.pop_front()
			if not active.has(next_id):_load_tile(next_id)
			if Time.get_ticks_usec()-start>=1200:break
		load_usec=Time.get_ticks_usec()-start
	if can_stream:
		_last_stream_frame=frame
		if not _retiring.is_empty():_retire_distant(start)
	if changed or pos.distance_squared_to(_socket_center)>100. or (_pending.is_empty() and contacts_dirty):
		_refresh(pos)
		contacts_dirty=false

var reserved={}
var warming:Array[int]=[]
func reserve(destination):
	reserved.clear()
	warming.clear()
	_last=Vector2i.MAX
	if destination==Vector3.INF:return
	var key=Vector2i(floori(destination.x/64.),floori(destination.z/64.))+Vector2i(512,512)
	for x in range(-2,3):
		for z in range(-2,3):
			var id=(key.x+x)*1024+key.y+z
			if id<0 or id>=_offset.size():continue
			if _offset[id] or facades.has_tile(id) or curb.has_tile(id) or missing_tile(id) or facades.missing_tile(id) or curb.missing_tile(id):
				reserved[id]=true
				if not active.has(id):warming.append(id)
func warm_exit():
	while warming.size():
		var id=warming.pop_back()
		if active.has(id):continue
		_load_tile(id)
		if not active.has(id):warming.push_front(id)
		return false
	return true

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

func ready_cell(pos:Vector3)->bool:
	var id=(floori(pos.x/64.)+512)*1024+floori(pos.z/64.)+512
	if id<0 or id>=_offset.size():return false
	if active.has(id):return true
	if missing_tile(id) or facades.missing_tile(id) or curb.missing_tile(id):return false
	if not _offset[id] and not facades.has_tile(id) and not curb.has_tile(id):return true
	_load_tile(id)
	return active.has(id)

func shell33(code:int):
	var item=_shapes.get(code)
	if item!=null and item[0]==null:
		if item[-1].is_empty():return null
		var points:PackedVector3Array=item[-1].to_vector3_array()
		item[-1]=PackedByteArray()
		points=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*item[4]),Vector3.ZERO)*points
		# Keep every original triangle, winding and vertex in packet order.
		# Bound the number of broad-phase entries even for very large vents.
		var parts:Array[ConcavePolygonShape3D]=[]
		# The power box grille is a frequent close camera contact.
		# Only give that shell a finer partition to bound broad-phase cost.
		var stride:=3*maxi(256,ceili(item[1]/16.0))
		if _keys[code]=="nyc0646_power_0fd0fd":
			stride=3*ceili(item[1]/32.0)
		if item[1]<=500:
			parts.append(_shape(points))
		else:
			for first in range(0,points.size(),stride):
				parts.append(_shape(points.slice(first,first+stride)))
		item[0]=parts
	return item
