extends Node3D
## Local grip index. Bar geometry is visual only. PoleSwing checks the swept
## volume before attaching, and the original body still owns collisions.
const U=Vector3.UP
var shafts=[]
var pairs=[]
var bars=[]
var lamps=[]
var low=[]
var bins={}
var batches=[]
var cache={}
var visible_ids={}
func _ready():
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	for tree in [false,true,true]:
		var rod=CylinderMesh.new()
		rod.height=1.
		rod.radial_segments=10
		rod.top_radius=.042 if not tree else .048
		rod.bottom_radius=.042 if not tree else (.11 if batches.size()==1 else .155)
		if batches.size()==2:rod.top_radius=.11
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("405260" if not tree else "574431")
		mat.metallic=.46 if not tree else 0.
		rod.material=mat
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=rod
		mm.instance_count=768
		mm.visible_instance_count=0
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=mm
		add_child(inst)
		batches.append(mm)

func _grip(world,id:String,stem:Vector3,axis:Vector3,tree:bool,rise:=0.):
	var group=int(tree)
	var batch:MultiMesh=batches[group]
	var slot=batch.visible_instance_count
	if slot>=batch.instance_count:return
	visible_ids[id]=true
	if not cache.has(id):
		# Find the real stem surface at the intended height. Reject an
		# axis through another wall, even on a shared building tile.
		var hit=world.hit(stem+axis*1.1,stem-axis*.76)
		var data=[]
		if hit and hit.position.distance_to(stem)<.88:
			var start:Vector3=hit.position-axis*.07
			var a:Vector3=start+(axis*.38+U*rise if tree else Vector3.ZERO)
			var b:Vector3=a+axis*2.26
			if not world.hit(a+axis*.18,b+axis*.19):
				data=[a,b,start]
		cache[id]=data
	var row=cache[id]
	if row.is_empty():return
	var center:Vector3=row[0].lerp(row[1],.58)
	world.swing_bars.add_bar(id,center,axis,1.88)
	bars.append([center,axis,id])
	if tree:
		var diff:Vector3=row[0]-row[2]
		var fork:MultiMesh=batches[2]
		fork.set_instance_transform(slot,Transform3D(Basis(Quaternion(U,diff.normalized())).scaled_local(Vector3(1,diff.length(),1)),row[0].lerp(row[2],.5)))
		fork.visible_instance_count=slot+1
	batch.set_instance_transform(slot,Transform3D(Basis(Quaternion(U,axis)).scaled_local(Vector3(1,2.26,1)),row[0].lerp(row[1],.5)))
	batch.visible_instance_count=slot+1

func _shaft(base:Vector3,height:float):
	if height<3.4:return
	var tile=Vector2i(floori(base.x/16.),floori(base.z/16.))
	var top=base+U*minf(4.25,height*.79)
	shafts.append(top)
	for i in range(-1,2):
		for j in range(-1,2):
			for other:Vector3 in bins.get(tile+Vector2i(i,j),[]):
				var delta=(top-other).slide(U)
				var dist=delta.length_squared()
				if dist<8.4 or dist>235. or absf(top.y-other.y)>1.55:continue
				var mid=(top+other)*.5
				var axis=delta.cross(U).normalized()
				pairs.append(["poles",mid-U*3.65,axis,PackedVector3Array([top,other,top,other])])
	bins.get_or_add(tile,[]).append(top)

func refresh(s,pos:Vector3):
	var world=s._world
	world.swing_bars=world.Interactions.new()
	shafts.clear()
	pairs.clear()
	low.clear()
	bars.clear()
	lamps.clear()
	bins.clear()
	visible_ids.clear()
	for batch in batches:batch.visible_instance_count=0
	for cell in s.active.values():
		for row in cell[3]:
			if not row.has("stem") or row.stem.distance_squared_to(pos)>4900.:continue
			var h:float=row.point.y-row.stem.y
			_shaft(row.stem,h)
			if h>3.55:_grip(world,row.semantic_id,row.stem+U*(h*.72),row.arm,false)
	for tile in s.curb._tiles.values():
		var r:PackedFloat32Array=tile[1]
		for j in range(0,r.size(),8):
			var p=Vector3(r[j],r[j+1],r[j+2])
			if p.distance_squared_to(pos)>4900.:continue
			var kind=int(r[j+6])
			if kind==7:continue
			var k=int(r[j+5])
			var tree=kind==1
			var shell=s.curb._models[2*k+int(tree)]
			var rot=Basis(U,r[j+3])
			var scale_3=r[j+4]
			var top:Vector3=p+rot*(shell[3]*scale_3)
			var id="curb/%d"%(tile[0]+j/8)
			if not tree:low.append({"point":top,"label":s.curb.KINDS[kind],"semantic_id":id})
			if kind>3:continue
			var h=top.y-p.y
			var stem:Vector3=p+rot*(shell[4]*scale_3)
			if not tree:_shaft(stem,h)
			if h<(2.95 if tree else 3.35):continue
			if kind==2:
				var end:Vector3=p+rot*(shell[6]*scale_3)
				var arm:Vector3=end-stem
				if arm.length()>1.45:
					var base=stem+U*(shell[5]*scale_3)
					var axis=arm.normalized()
					var center=base+arm*.67
					if k==149:
						lamps.append(PackedVector3Array([base-arm*.96,base,base+arm*.96]))
						var opposite=id+"/opposite"
						var mirror=base-arm*.67
						world.swing_bars.add_bar(opposite,mirror,axis,arm.length())
						bars.append([mirror,axis,opposite])
					else:
						lamps.append(PackedVector3Array([base+arm*.10,base+arm*.52,base+arm*.97]))
					world.swing_bars.add_bar(id,center,axis,arm.length())
					bars.append([center,axis,id])
				continue
			var height=clampf(h*.52,2.84,5.8) if tree else minf(h*.74,6.4)
			var socket_h=minf(height,shell[5]*scale_3*.77) if tree else height
			_grip(world,id,stem+U*socket_h,rot.x,tree,height-socket_h)
			if tree:
				_grip(world,id+"/fork",stem+U*socket_h,-rot.x,true,height-socket_h+.23)
	for tile in s.facades._active.values():
		var r:PackedFloat32Array=tile[1]
		for j in range(0,r.size(),12):
			if int(r[j+9])!=4:continue
			var p=Vector3(r[j],r[j+1],r[j+2])
			if p.distance_squared_to(pos)>4900.:continue
			var key=int(r[j+7])
			var size:Vector3=s.facades._models[key][4]*Vector3(r[j+4],r[j+5],r[j+6])
			if p.y+size.y<3.25:continue
			var axis=Vector3(sin(r[j+10]),0.,cos(r[j+10]))
			_grip(world,"facade/%d"%(tile[0]+j/12),p+U*(size.y*.9),axis,false)
	for id in cache.keys():
		if not visible_ids.has(id):cache.erase(id)
