extends RefCounted

# One animation player. The live bones drive the color pass and all attachment
# points. Only the fabric's skinning target samples the previous exposure.
const EFFECT = preload("res://shaders/verse_lead.gdshader")
var live: Skeleton3D
var fabric: Skeleton3D
var originals: Array[MeshInstance3D] = []
var paths: Array[NodePath] = []
var shells: Array[MeshInstance3D] = []
var last: Array[Transform3D] = []
var paint := ShaderMaterial.new()
var debt := 0.
var clock := 0.
var energy := 0.
var active := false

func clear() -> void:
	for i in originals.size():
		if is_instance_valid(originals[i]):
			originals[i].skeleton = paths[i]
		if is_instance_valid(shells[i]): shells[i].free()
	if is_instance_valid(fabric): fabric.free()
	originals.clear()
	paths.clear()
	shells.clear()
	live = null
	fabric = null
	debt = 0.
	energy = 0.
	active = false

func bind(rig: Skeleton3D, model: Node3D) -> void:
	clear()
	live = rig
	paint.shader = EFFECT
	paint.render_priority = 110
	fabric = Skeleton3D.new()
	live.add_child(fabric)
	last.resize(live.get_bone_count())
	for i in last.size():
		fabric.add_bone(live.get_bone_name(i))
	for i in last.size():
		fabric.set_bone_parent(i,live.get_bone_parent(i))
		fabric.set_bone_rest(i,live.get_bone_rest(i))
		last[i] = live.get_bone_pose(i)
		fabric.set_bone_pose(i,last[i])
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not part.mesh or not part.skin or part.get_node_or_null(part.skeleton) != live: continue
		var lead := MeshInstance3D.new()
		lead.mesh = part.mesh
		lead.skin = part.skin
		lead.layers = part.layers
		lead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lead.material_override = paint
		part.add_child(lead)
		lead.skeleton = lead.get_path_to(live)
		originals.append(part)
		paths.append(part.skeleton)
		shells.append(lead)
		part.skeleton = part.get_path_to(fabric)
	active = true

func tick(body, dt: float, enabled: bool, stepped: bool, pulse: float, ultimate := false) -> void:
	if not enabled:
		if fabric != null or not originals.is_empty(): clear()
		return
	if not body.verse_action():
		if active and is_instance_valid(live):
			for i in originals.size():
				originals[i].skeleton = paths[i]
				shells[i].hide()
		active = false
		return
	var hero = body.hero
	var model: Node3D = hero.model if hero.model.visible else hero.venom.native
	var rig: Skeleton3D = hero.rig if hero.model.visible else hero.venom.native_rig
	if not is_instance_valid(rig): return
	if not is_instance_valid(live) or live != rig: bind(rig,model)
	if not active:
		# Reuse the meshes, but never replay a pose from a previous swing.
		for i in last.size():
			last[i] = live.get_bone_pose(i)
			fabric.set_bone_pose(i,last[i])
		for i in originals.size():
			originals[i].skeleton = originals[i].get_path_to(fabric)
			shells[i].show()
		debt = 0.
		energy = 0.
		active = true
	clock += dt
	debt += dt
	var period := 1./12. if stepped else 1./24.
	var speed: float = body.velocity.length()
	var target := maxf(pulse,smoothstep(1.,32.,speed)*.75)
	energy = maxf(target,energy-dt*2.)
	paint.set_shader_parameter("ultimate",ultimate)
	paint.set_shader_parameter("energy",energy)
	paint.set_shader_parameter("clock_time",clock)
	# Retain root motion and collision timing. Cap the visual separation even
	# during a dive, and avoid displacing hands while on a web.
	var drift: Vector3 = -body.velocity.limit_length(30.)*(.001 if not body.anchor.is_empty() else .003)
	fabric.global_position = live.global_position + drift
	if debt >= period:
		debt = fmod(debt,period)
		for i in last.size():
			var pose := live.get_bone_pose(i)
			fabric.set_bone_pose(i,pose if dt > .10 else last[i])
			last[i] = pose
