extends RefCounted
## Reuse the existing city props. These transforms apply to both their art and
## triangle collision, including collision-only chunks during browser streaming.
const P = preload("res://thread_profiles.gd")
const U = Vector3.UP
const TANK_SHIFTS = {
	Vector2i(447,68):Vector3(-1.999268,-.025101,.053963),
	Vector2i(636,814):Vector3(-3.445435,.012001,2.031921),
	Vector2i(1216,383):Vector3(3.754761,.012001,2.429504),
}
# Original base origin, boom rotation about the actual mast, truss extension.
const CRANES = {
	"0001":[Vector3(553.0608,-4.952,741.907),-90.,10.],
	"0002":[Vector3(940.8391,-4.952,513.2173),-45.,36.],
	"0003":[Vector3(-282.7972,-4.952,-455.4896),90.,12.],
	"0004":[Vector3(1250.936,-4.952,-59.73863),-90.,26.],
	"0005":[Vector3(-553.686,-4.952,-35.68263),-90.,24.],
	"0006":[Vector3(-252.7859,-4.952,697.0458),90.,14.],
}

static func shift(origin: Vector3) -> Vector3:
	var key := Vector2i(roundi(origin.x),roundi(origin.z))
	var rise := 10.4 if key in [Vector2i(636,814),Vector2i(1216,383)] else P.TANK_RISE
	return TANK_SHIFTS.get(key,Vector3.ZERO)+U*rise

static func remount(tx: Transform3D, crane: bool) -> Transform3D:
	if not crane:return tx.translated(shift(tx.origin))
	for row in CRANES.values():
		if tx.origin.distance_squared_to(row[0])>.1:continue
		var base := tx*Vector3(-11.0044,0,0)
		var basis := Basis(U,deg_to_rad(row[1]))*tx.basis
		return Transform3D(basis,base+basis.x*11.0044+U*row[2])
	return tx

static func update_records(records: Dictionary) -> void:
	for record: Dictionary in records.values():
		var tank: bool = record.get("kind","")=="water_tank"
		if not tank and record.get("asset","")!="tower-crane":continue
		var c: Array = record.center_m
		var center := Vector3(c[0],c[1],c[2])
		if tank:
			center += shift(center)
		else:
			var row: Array = CRANES[record.id.right(4)]
			var scale_y: float = record.size_m[1]/26.8104
			var mast: Vector3 = row[0]-Vector3(.507985,0,.861366)*11.0044*scale_y
			center = mast+(center-mast).rotated(U,deg_to_rad(row[1]))+U*row[2]
			var axis := Vector3(.507985,0,.861366).rotated(U,deg_to_rad(row[1])).abs()
			record.size_m[0] = (axis.x*38.1284+axis.z*4.55)*scale_y
			record.size_m[2] = (axis.z*38.1284+axis.x*4.55)*scale_y
		record.center_m = [center.x,center.y,center.z]

static func mount(chunk: Node3D) -> void:
	for node in chunk.get_children():
		if node is StaticBody3D:
			var id := str(node.get_meta("semantic_id",""))
			if not ("water_tank__" in id or "tower-crane" in id):continue
			node.transform = remount(node.transform,"tower-crane" in id)
		elif node is MeshInstance3D or node is MultiMeshInstance3D:
			var mesh: Mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh
			if not mesh:continue
			var crane := "tower-crane" in mesh.resource_path
			if not (crane or "framed-tank" in mesh.resource_path or "panel-tank" in mesh.resource_path):continue
			if node is MeshInstance3D:
				node.transform = remount(node.transform,crane)
				support(chunk,node.transform,crane)
			else:
				# Batch entries have separate world origins. Never edit shared buffers.
				var bank: MultiMesh = node.multimesh.duplicate()
				bank.custom_aabb = AABB()
				for i in bank.instance_count:
					var pose: Transform3D = node.transform*bank.get_instance_transform(i)
					pose = remount(pose,crane)
					support(chunk,pose,crane)
					bank.set_instance_transform(i,node.transform.affine_inverse()*pose)
				node.multimesh = bank

# Mount supports with the fixture itself, even if optional rooftop art has
# not finished streaming. The multimesh is shared only inside this instance.
static var tank_frames := {}
static func support(chunk: Node3D, pose: Transform3D, crane: bool) -> void:
	if crane:
		var height := roundi(pose.origin.y+4.952)
		if height<=0:return
		var truss := MultiMeshInstance3D.new()
		var bank := MultiMesh.new()
		bank.transform_format = MultiMesh.TRANSFORM_3D
		bank.mesh = preload("res://assets/thread/truss.res")
		bank.instance_count = height/2
		for i in bank.instance_count:
			bank.set_instance_transform(i,Transform3D(Basis.IDENTITY,U*(i*2.)))
		truss.multimesh = bank
		truss.transform = Transform3D(pose.basis.orthonormalized(),pose*Vector3(-11.0044,0,0)-U*height)
		chunk.add_child(truss)
		return
	if tank_frames.is_empty():
		for row in preload("res://assets/thread/lanes.res").get_meta("lanes"):
			if row[0]=="tank":
				tank_frames[Vector3i(Vector3(row[1]+U*row[3]*P.TANK_RISE).round())] = row
	var row: Array = tank_frames.get(Vector3i(pose.origin.round()),[])
	if row.is_empty():return
	var frame := MeshInstance3D.new()
	frame.mesh = preload("res://assets/thread/tank.res")
	frame.transform = Transform3D(Basis.looking_at(row[2],U).scaled_local(Vector3(1.,row[3],1.)),row[1])
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.lod_bias = .35
	chunk.add_child(frame)
