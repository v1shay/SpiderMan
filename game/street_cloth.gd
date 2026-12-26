extends RefCounted

# A low resolution spring net rides on the skinned garment. Simulate offsets
# in the animated chest frame so flips, banking and gravity share one frame.
const FABRIC = preload("res://street_cloth.gdshader")
const COLS := 9
const ROWS := 5
const COUNT := COLS * ROWS
const STEP := 1.0 / 120.0
const LAYERS := {"Windbreaker": 1.0, "Hoodie": .84, "Drawcords": .36}
var materials: Array[ShaderMaterial] = []
var offset := PackedVector3Array()
var speed := PackedVector3Array()
var display := PackedVector3Array()
var outward := PackedVector3Array()
var chest: int
var neutral: Basis
var previous := Vector3.ZERO
var velocity := Vector3.ZERO
var last_frame := Basis.IDENTITY
var initialized := false
var travel := 0.0

func _init(hero) -> void:
	# Correct the sculpt's baked turn once in skin space. Keep animated head tracking intact.
	for part in hero.rig.find_children("*","MeshInstance3D",true,false):
		if not part.skin: continue
		var skin: Skin = part.skin.duplicate()
		for i in skin.get_bind_count():
			var joint := str(skin.get_bind_name(i))
			if joint.is_empty() and skin.get_bind_bone(i)>=0:
				joint = str(hero.rig.get_bone_name(skin.get_bind_bone(i)))
			var amount := 1.0 if "Head" in joint or "Eye" in joint else (.32 if "Neck" in joint else 0.)
			if amount:
				var correction := Basis(Vector3.UP, -.78*amount)*Basis(Vector3.BACK,.13*amount)
				skin.set_bind_pose(i,Transform3D(correction,Vector3.ZERO)*skin.get_bind_pose(i))
		part.skin = skin
	chest = hero.bone("Spine1")
	neutral = Basis(hero.motion_neutral[chest]).transposed()
	offset.resize(COUNT)
	speed.resize(COUNT)
	display.resize(COUNT)
	for col in COLS:
		var angle := (float(col) / (COLS-1) - .5) * 5.05
		outward.append(Vector3(sin(angle),0.,-cos(angle)))
	for layer: String in LAYERS:
		var panel := hero.rig.get_node(layer) as MeshInstance3D
		var source := panel.get_active_material(0) as StandardMaterial3D
		var mat := ShaderMaterial.new()
		mat.shader = FABRIC
		mat.set_shader_parameter("fabric",source.albedo_texture)
		mat.set_shader_parameter("weave",source.normal_texture)
		mat.set_shader_parameter("response",LAYERS[layer])
		mat.set_shader_parameter("offsets",display)
		panel.material_override = mat
		panel.extra_cull_margin = .35
		materials.append(mat)

func reset() -> void:
	initialized = false
	offset.fill(Vector3.ZERO)
	speed.fill(Vector3.ZERO)
	velocity = Vector3.ZERO
	travel = 0.
	_publish(Basis.IDENTITY)

func _publish(frame: Basis) -> void:
	for i in COUNT:
		display[i] = frame * offset[i]
	for mat in materials:
		mat.set_shader_parameter("offsets",display)

func advance(hero, dt: float) -> void:
	var frame: Basis = hero.rig.get_bone_global_pose(chest).basis.orthonormalized() * neutral
	var world: Basis = hero.rig.global_basis.orthonormalized() * frame
	var origin: Vector3 = hero.global_position
	var displacement := origin - previous
	previous = origin
	# Cut inertia on respawn, a paused frame or a new character.
	if not initialized or dt <= 0. or dt > .125 or displacement.length() > 110.*dt + .25:
		reset()
		last_frame = world
		initialized = true
		return
	var inv := world.transposed()
	var turn := (inv * last_frame).get_rotation_quaternion()
	last_frame = world
	var spin := (turn.get_axis() * wrapf(turn.get_angle(), -PI, PI) / dt).limit_length(7.)
	var prev_velocity := velocity
	velocity = velocity.lerp(displacement / dt, 1. - exp(-24.*dt))
	var air := -(inv * velocity).limit_length(48.)
	var inertia := (inv * (prev_velocity - velocity) / dt).limit_length(64.)
	# The fitted drape already contains upright gravity.
	var gravity := (inv * Vector3.DOWN - Vector3.DOWN) * 9.81
	var steps := ceili(dt / STEP)
	var h := dt / steps
	for sub in steps:
		_integrate(h, air, inertia + gravity, spin)
	_publish(frame)

func _integrate(h: float, air: Vector3, accel: Vector3, spin: Vector3) -> void:
	var flow := air.length()
	travel += h * flow
	var pressure := 1. - exp(-flow * flow / 310.)
	var wind := air.normalized() * pressure
	for col in COLS:
		var normal := outward[col]
		var side := signf(normal.x)
		var open := pow(absf(col - 4.) * .25, 3.)
		# The front edges can peel away from the torso. The middle of the
		# back receives drag and lift but is sheltered from crosswind.
		var lift := maxf(0.,-wind.z) * open
		var drag := wind * (17. + 13.*open)
		drag.x += side * 35. * lift
		drag.y += (12. + 5.*open) * pressure
		drag += normal * pressure * (4.5 + 9.*absf(wind.y))
		var phase := travel * .88 + col * 1.31
		for row in range(1, ROWS):
			var k := row*COLS + col
			var depth := float(row) / (ROWS-1)
			var d := offset[k]
			var pull := offset[k-COLS] - d
			if row < ROWS-1:
				pull += offset[k+COLS] - d
			if col > 0:
				pull += offset[k-1] - d
			if col < COLS-1:
				pull += offset[k+1] - d
			var flutter := sin(phase - row*.86) + .49*sin(phase*1.67 + row*.73)
			var force := drag + (normal + Vector3.UP*.64)*flutter*pressure*7.
			force += accel*.44 + spin.cross(normal*.18 - Vector3.UP*depth*.29) * 9.
			# Stiffer at the yoke. Coupling spreads a tug to adjacent panels.
			force *= depth * depth
			force += pull*68. - d*(290. - 186.*depth)
			speed[k] += (force - speed[k]*12.) * h
	for k in range(COLS,COUNT):
		var normal := outward[k%COLS]
		var d := offset[k] + speed[k]*h
		var depth := float(k / COLS) / (ROWS-1)
		# Keep the fabric outside the fitted torso and limit stretch relative
		# to the preceding row. Remove projected velocity at contact.
		d += normal * maxf(0., -normal.dot(d) - .009*depth)
		d.y = clampf(d.y,-.027*depth,.19*depth)
		var above := offset[k-COLS]
		d = above + (d-above).limit_length(.105)
		d = d.limit_length(.305*depth)
		speed[k] = (d-offset[k])/h
		offset[k] = d
