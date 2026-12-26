extends Node
## One transient material follows every skinned mesh, including detachable clothing.
const Hero = preload("res://hero_pose.gd")
var actor: Hero
var surfaces: Array[MeshInstance3D] = []
var overlays: Array[Material] = []
var shader := ShaderMaterial.new()
var age := 0.

func _ready() -> void:
	# Draw after the camera comic pass, which otherwise overwrites transparent overlays.
	shader.render_priority = 126
	shader.shader = preload("res://suit_scan.gdshader")
	set_process(false)

func start(hero: Hero) -> void:
	_restore()
	actor = hero
	for mesh: MeshInstance3D in actor.model.find_children("*","MeshInstance3D",true,false):
		surfaces.append(mesh)
		overlays.append(mesh.material_overlay)
		mesh.material_overlay = shader
	age = 0.
	set_process(true)
	_process(0.)

func _process(dt: float) -> void:
	age += minf(dt,.05)/.66
	if age >= 1. or not is_instance_valid(actor):
		_restore()
		return
	var at := actor.rig.to_global(actor.rig.get_bone_global_pose(actor.hips).origin)
	shader.set_shader_parameter("age",age)
	shader.set_shader_parameter("center_y",at.y)

func _restore() -> void:
	for i in surfaces.size():
		if is_instance_valid(surfaces[i]) and surfaces[i].material_overlay == shader:
			surfaces[i].material_overlay = overlays[i]
	surfaces.clear()
	overlays.clear()
	set_process(false)
