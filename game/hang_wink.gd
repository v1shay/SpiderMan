extends RefCounted

var lens: MeshInstance3D
var original: ArrayMesh

func bind(model: Node3D) -> void:
	restore()
	for item in model.find_children("*", "MeshInstance3D", true, false):
		var instance := item as MeshInstance3D
		var mesh := instance.mesh as ArrayMesh
		if mesh == null or mesh.get_surface_count() != 1:
			continue
		var material := mesh.surface_get_material(0)
		if material == null or material.resource_name != "WHITE":
			continue
		var arrays := mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var narrow := vertices.duplicate()
		var bounds := AABB()
		var points := 0
		for vertex in vertices:
			if vertex.x > .004:
				bounds = AABB(vertex, Vector3.ZERO) if points == 0 else bounds.expand(vertex)
				points += 1
		if points == 0:
			return
		var center := bounds.get_center()
		var lid := center.y - bounds.size.y * .12
		for i in narrow.size():
			if narrow[i].x > .004:
				narrow[i].y = lid + (narrow[i].y - center.y) * .12
				narrow[i].x = lerpf(center.x, narrow[i].x, .94)
		var expressive := ArrayMesh.new()
		expressive.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		expressive.add_blend_shape(&"Wink")
		var skin_flags := mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		expressive.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [shape_arrays(arrays, narrow)], {}, skin_flags)
		expressive.surface_set_material(0, material)
		add_black_backing(expressive, arrays, skin_flags)
		original = mesh
		lens = instance
		lens.mesh = expressive
		return

func shape_arrays(surface: Array, vertices: PackedVector3Array) -> Array:
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = vertices
	shape[Mesh.ARRAY_NORMAL] = surface[Mesh.ARRAY_NORMAL]
	shape[Mesh.ARRAY_TANGENT] = surface[Mesh.ARRAY_TANGENT]
	return shape

func add_black_backing(mesh: ArrayMesh, source: Array, skin_flags: int) -> void:
	var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX].duplicate()
	var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var source_indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var eye_indices := PackedInt32Array()
	for i in range(0, source_indices.size(), 3):
		var a := source_indices[i]
		var b := source_indices[i + 1]
		var c := source_indices[i + 2]
		if minf(vertices[a].x, minf(vertices[b].x, vertices[c].x)) > .004:
			eye_indices.append_array(PackedInt32Array([a, b, c]))
	if eye_indices.is_empty():
		return
	for i in vertices.size():
		vertices[i] -= normals[i] * .0007
	var backing := source.duplicate()
	backing[Mesh.ARRAY_VERTEX] = vertices
	backing[Mesh.ARRAY_INDEX] = eye_indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, backing, [shape_arrays(backing, vertices)], {}, skin_flags)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color("#14121c")
	black.roughness = .87
	mesh.surface_set_material(1, black)

func set_closure(amount: float) -> void:
	if is_instance_valid(lens):
		lens.set_blend_shape_value(0, amount)

func restore() -> void:
	if is_instance_valid(lens):
		lens.mesh = original
	lens = null
	original = null
