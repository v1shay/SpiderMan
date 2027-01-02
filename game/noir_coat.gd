extends RefCounted

# Angle springs in the moving pelvis frame. Each chain inherits its parent's
# bend, with softer damping and a slower response towards the free edge.
var first: int
var rest_inverse: Basis
var angle := PackedVector3Array()
var rate := PackedVector3Array()
var previous_velocity := Vector3.ZERO
var previous_frame := Basis.IDENTITY
var initialized := false
var gust := FastNoiseLite.new()
var travel := 0.0
var inertia := Vector3.ZERO

func _init(rig: Skeleton3D, hips: int) -> void:
	first = rig.find_bone("Coat00")
	rest_inverse = rig.get_bone_global_rest(hips).basis.orthonormalized().transposed()
	angle.resize(9)
	rate.resize(9)
	gust.frequency = 1.0
	gust.fractal_octaves = 2

func advance(rig: Skeleton3D, hips: int, velocity: Vector3, dt: float, grounded: bool) -> void:
	if first < 0 or dt <= 0.: return
	var frame := (rig.global_basis * rig.get_bone_global_pose(hips).basis).orthonormalized() * rest_inverse
	if not initialized or dt > .15 or (velocity-previous_velocity).length_squared() > 10000.:
		previous_velocity = velocity
		previous_frame = frame
		inertia = Vector3.ZERO
		rate.fill(Vector3.ZERO)
		initialized = true
	var local := frame.transposed()
	var airflow := local * -velocity
	var gravity := local * Vector3.DOWN
	var acceleration := (previous_velocity - velocity) / maxf(dt,.001)
	var spin := (local * previous_frame.z).x / maxf(dt,.001)
	previous_frame = frame
	previous_velocity = velocity
	dt = minf(dt,.0667)
	inertia = inertia.lerp(acceleration.limit_length(95.),1.-exp(-15.*dt))
	var load_force := local * inertia
	var speed := velocity.length()
	var pressure := speed*speed / (speed*speed+280.)
	var wind := airflow / maxf(speed,1.)
	var lift := pressure * (.69 - .23*wind.z + .34*wind.y)
	if grounded: lift *= .62
	lift += .0025*load_force.y - .0018*load_force.z - .18*gravity.z
	var sway := clampf(.39*pressure*wind.x + .003*load_force.x + .16*gravity.x,-.4,.4)
	var twist := clampf(.045*spin + .23*pressure*wind.x,-.32,.32)
	travel += speed * dt * .13
	var steps := ceili(dt*120.)
	var h := dt/steps
	for col in 3:
		var side := float(col-1)
		for row in 3:
			var id := col*3+row
			var ripple := pressure * gust.get_noise_2d(travel-row*.38,side*.56)
			var bend := clampf(lift+side*twist*.62+ripple*(.08+.11*row),-.09,1.1)
			var target := Vector3(bend*(.24+.09*row),twist*.29,(sway+side*.085*pressure+ripple*.09)*.32)
			var omega := 24.-5.*row
			var v := rate[id]
			var a := angle[id]
			for step in steps:
				v += ((target-a)*omega*omega - v*(1.44-.15*row)*omega)*h
				a += v*h
			angle[id] = a
			rate[id] = v
			var q := Quaternion.from_euler(a)
			if row == 0: q = rig.get_bone_rest(first+id).basis.get_rotation_quaternion()*q
			rig.set_bone_pose_rotation(first+id,q.normalized())
