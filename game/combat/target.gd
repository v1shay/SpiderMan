extends CharacterBody3D
## Separate training bodies never enter the city's collision or targeting layers.
const Moves = preload("res://combat/moves.gd")
const DUMMY = preload("res://combat/dummy.scn")
const WEB = preload("res://combat/silk.res")
# Shared, so the shader compiled behind the opening survives leaving the roof.
static var wrap := _silk()
var model: Node3D
var rig: Skeleton3D
var motion_neutral := []
var actor: AnimationPlayer
var mesh: MeshInstance3D
var home: Vector3
var fixed := false
var heavy := false
var mark := 0.
var bound := 0.
var flash := 0.
var last_damage := 0
var recovery := 0.
var previous: Vector3
var pulled := false
var incoming := Vector3.ZERO
var pull_approach := Vector3.ZERO
var elapsed := 0.

static func _silk() -> StandardMaterial3D:
	var silk := StandardMaterial3D.new()
	silk.albedo_texture = WEB
	silk.uv1_scale = Vector3(7.,7.,1.)
	silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# The original web is black on transparent. Light the strands while
	# retaining the texture's alpha, so they read against the orange suit.
	silk.emission_enabled = true
	silk.emission = Color(.85, .96, 1.)
	silk.grow = true
	silk.grow_amount = .016
	return silk

func bone(label: String) -> int:
	return rig.find_bone("mixamorig8_" + label)

func setup(at: Vector3, stationary: bool) -> void:
	home = at
	fixed = stationary
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.76
	capsule.radius = .31
	shape.shape = capsule
	shape.position.y = .88
	add_child(shape)
	model = DUMMY.instantiate()
	add_child(model)
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	mesh = model.find_children("*","MeshInstance3D",true,false)[0]
	var bank := AnimationLibrary.new()
	for move in ["Guard","Flinch","Stagger","Launch"]:
		var clip := Moves.fit(self, move)
		if move == "Guard": clip.loop_mode = Animation.LOOP_LINEAR
		bank.add_animation(move, clip)
	actor = AnimationPlayer.new()
	model.add_child(actor)
	actor.add_animation_library("", bank)
	reset()

func reset() -> void:
	global_position = home
	previous = home
	velocity = Vector3.ZERO
	incoming = Vector3.ZERO
	pull_approach = Vector3.ZERO
	mark = 0.
	last_damage = 0
	flash = 0.
	bound = 0.
	elapsed = 0.
	recovery = 0.
	pulled = false
	mesh.material_overlay = null
	actor.play("Guard")
	reset_physics_interpolation()

func restrain() -> void:
	bound = 2.
	pulled = false
	velocity = Vector3.ZERO
	mesh.material_overlay = wrap
	actor.pause()

func release_pull() -> void:
	if pulled:
		pulled = false
		velocity = Vector3.ZERO

func hit(amount: int, impulse: Vector3, lift: bool) -> void:
	last_damage = amount
	flash = .42
	if fixed or bound > 0.: return
	pulled = false
	velocity = impulse * (.28 if heavy else 1.)
	var reaction := "Launch" if lift else ("Stagger" if impulse.length() > 7. else "Flinch")
	actor.stop(true)
	actor.play(reaction, .04)
	recovery = actor.current_animation_length

func step(dt: float, player_pos: Vector3) -> void:
	previous = global_position
	# Keep the measured approach briefly through the intercept windup.
	# The target brakes at arm's length instead of passing through the hero.
	pull_approach = pull_approach.move_toward(Vector3.ZERO, dt*115.)
	flash = maxf(0., flash-dt)
	mark = maxf(0., mark-dt)
	if bound > 0.:
		bound = maxf(0., bound-dt)
		if bound == 0.:
			mesh.material_overlay = null
			actor.play()
		else:
			incoming = Vector3.ZERO
			return
	if recovery > 0.:
		recovery = maxf(0., recovery-dt)
		if recovery == 0.: actor.play("Guard", .1)
	var to_player := player_pos - global_position
	if recovery == 0. and bound == 0. and to_player.slide(Vector3.UP).length() > .2:
		rotation.y = atan2(to_player.x, to_player.z)
	if fixed: return
	if pulled and bound == 0.:
		var distance := to_player.length()
		velocity = to_player.normalized() * minf(23. if not heavy else 9., maxf(0.,distance-.87)/dt)
		if distance <= .92: pulled = false
	else:
		var drag := 16. if is_on_floor() else 3.
		velocity.x = move_toward(velocity.x, 0., drag * dt)
		velocity.z = move_toward(velocity.z, 0., drag * dt)
		velocity.y -= 22. * dt
	move_and_slide()
	incoming = (global_position - previous) / dt
	if pulled and incoming.length_squared() > pull_approach.length_squared():
		pull_approach = incoming
	elapsed += dt
	if flash > 0. or pulled or bound > 0.: elapsed = 0.
	if global_position.y < home.y - 4. or global_position.distance_to(home) > 24. or (elapsed > 4. and global_position.distance_to(home)>1.):
		reset()
