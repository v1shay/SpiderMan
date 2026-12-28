extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func _dump(node: Node, depth: int) -> void:
	var extra := ""
	if node is MeshInstance3D:
		extra = " MESH " + str((node as MeshInstance3D).get_aabb())
	print("  ".repeat(depth), node.get_class(), " ", node.name, extra)
	for child in node.get_children():
		_dump(child, depth + 1)

func run() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file("res://combat/clips/the-spot-across-the-spider-verse.glb", state)
	var model := doc.generate_scene(state) as Node3D
	root.add_child(model)
	_dump(model, 0)
	quit()
