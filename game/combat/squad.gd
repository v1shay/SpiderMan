extends Node3D
## What the henchmen share: one trigger, one brawler, what they know about where
## the player is, and every bullet in the air. `arena` is training.gd.
const Nav = preload("res://combat/nav.gd")
const BULLET_SPEED := 90.
const BULLET_LIFE := .7
const BULLET_RADIUS := .05
# The player's capsule in traversal.gd, as a segment and a radius.
const BODY_LOW := .32
const BODY_HIGH := 1.34
const BODY_RADIUS := .30
var arena
var nav := Nav.new()
var members: Array = []
var shooter
var brawler
var trigger_rest := 0.
var bullets: Array[Dictionary] = []
var tracers: Array[MeshInstance3D] = []
var beam: MeshInstance3D
var flash: MeshInstance3D
var flash_age := INF
# 0 is calm, 1 is a rifle locked on. The spider-sense lines read this.
var threat := 0.
# Seconds left in which the player has swung and missed.
var opening := 0.
static var streak := _glow(Color(1., .82, .42))
static var warning := _glow(Color(1., .16, .22, .5))
static var rod := _rod()

static func _glow(color: Color) -> StandardMaterial3D:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = color
	return glow

static func _rod() -> BoxMesh:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	return box

func _piece(material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = rod
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.top_level = true
	node.hide()
	add_child(node)
	return node

func setup(owner_arena) -> void:
	arena = owner_arena
	for i in 4: tracers.append(_piece(streak))
	beam = _piece(warning)
	flash = _piece(null)
	flash.mesh = arena.burst_mesh

func clear() -> void:
	members.clear()
	bullets.clear()
	shooter = null
	brawler = null
	threat = 0.
	opening = 0.
	trigger_rest = 0.
	for node in tracers: node.hide()
	beam.hide()
	flash.hide()

func player_chest() -> Vector3:
	return arena.body.global_position + Vector3.UP*1.05

func sight(from: Vector3, to: Vector3) -> bool:
	return arena._ray(from, to).is_empty()

## Someone has seen the player. Friends close enough to hear the shout look too.
func alert(from, at: Vector3) -> void:
	for ally in members:
		if ally != from and ally.global_position.distance_to(from.global_position) < 26.: ally.tell(at)

func ask_trigger(who) -> bool:
	if not who.armed: return false
	if shooter == who: return true
	if shooter != null or trigger_rest > 0. or not arena.player_open(): return false
	shooter = who
	return true

func drop_trigger(who, rest := .7) -> void:
	if shooter != who: return
	shooter = null
	trigger_rest = rest
	beam.hide()

func ask_brawl(who) -> bool:
	if brawler == who: return true
	if brawler != null: return false
	brawler = who
	return true

## In a group, the closest man on his feet is the one who goes in.
func nearest(who) -> bool:
	if members.size() < 2: return false
	var at: Vector3 = arena.body.global_position
	for ally in members:
		if ally != who and ally.state == "act" and ally.global_position.distance_to(at) < who.global_position.distance_to(at) - .5: return false
	return true

func drop_brawl(who) -> void:
	if brawler == who: brawler = null

func leave(who) -> void:
	drop_trigger(who)
	drop_brawl(who)
	members.erase(who)

## True when another henchman stands in the line of fire.
func friend_in_line(who, from: Vector3, to: Vector3) -> bool:
	for ally in members:
		if ally == who: continue
		var chest: Vector3 = ally.global_position + Vector3.UP
		if Geometry3D.get_closest_point_to_segment(chest, from, to).distance_to(chest) < .75: return true
	return false

## Push apart, so a group never stacks into one body.
func spacing(who) -> Vector3:
	var push := Vector3.ZERO
	for ally in members:
		if ally == who: continue
		var away: Vector3 = (who.global_position-ally.global_position).slide(Vector3.UP)
		var gap := away.length()
		if gap < 2.4: push += (away/gap if gap > .01 else Vector3.RIGHT)*(1.-gap/2.4)
	return push

func fire(from: Vector3, at: Vector3) -> void:
	var way := (at-from).normalized()
	bullets.append({"at": from, "way": way, "age": 0., "shooter": shooter})
	flash.global_position = from + way*.08
	flash_age = 0.

func show_beam(from: Vector3, to: Vector3, locked: bool) -> void:
	_stretch(beam, from, to, .022 if locked else .008)
	beam.transparency = 0. if locked else .55

func _stretch(node: MeshInstance3D, from: Vector3, to: Vector3, width: float) -> void:
	var span := to-from
	if span.length_squared() < .0001:
		node.hide()
		return
	var facing := Basis.looking_at(span, Vector3.UP if absf(span.normalized().y) < .98 else Vector3.RIGHT)
	node.global_transform = Transform3D(facing.scaled_local(Vector3(width, width, span.length())), (from+to)*.5)
	node.show()

func step(dt: float) -> void:
	trigger_rest = maxf(0., trigger_rest-dt)
	opening = maxf(0., opening-dt)
	nav.scan(_floor)
	var wanted := 0.
	if shooter != null: wanted = shooter.menace()
	threat = move_toward(threat, wanted, dt*(9. if wanted > threat else 4.))
	if shooter == null or shooter.gun not in ["aim", "lock"]: beam.hide()
	_fly(dt)

func _floor(at: Vector3) -> float:
	var hit: Dictionary = arena._ray(at + Vector3.UP*9., at - Vector3.UP*2.)
	return hit.position.y if hit and hit.normal.y > .9 else INF

func _fly(dt: float) -> void:
	var feet: Vector3 = arena.body.global_position
	var carried: Vector3 = arena.body.velocity*dt
	for i in range(bullets.size()-1, -1, -1):
		var shot := bullets[i]
		var from: Vector3 = shot.at
		var to: Vector3 = from + shot.way*BULLET_SPEED*dt
		shot.age += dt
		shot.at = to
		var wall: Dictionary = arena._ray(from, to)
		var stop: Vector3 = wall.position if wall else to
		# Test in the player's frame, so a fast swing cannot pass between ticks.
		var pair := Geometry3D.get_closest_points_between_segments(from+carried, stop, feet+Vector3.UP*BODY_LOW, feet+Vector3.UP*BODY_HIGH)
		if pair[0].distance_to(pair[1]) < BODY_RADIUS + BULLET_RADIUS:
			bullets.remove_at(i)
			arena.hurt("bullet", 50, shot.way, pair[1], shot.shooter)
		elif wall or shot.age > BULLET_LIFE:
			bullets.remove_at(i)

func _process(dt: float) -> void:
	for i in tracers.size():
		if i < bullets.size():
			var shot := bullets[i]
			_stretch(tracers[i], shot.at - shot.way*minf(3.2, shot.age*BULLET_SPEED), shot.at, .035)
		else: tracers[i].hide()
	flash_age += dt
	flash.visible = flash_age < .07
	if flash.visible:
		var view: Basis = arena.body.camera.global_basis
		flash.global_basis = view.rotated(view.z, flash_age*40.).scaled(Vector3.ONE*(.30-flash_age*2.))
