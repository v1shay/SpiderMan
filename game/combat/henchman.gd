extends "res://combat/target.gd"
## Henry with a mind of his own. target.gd still owns his body: falling, flinching,
## webs and pulls. This adds eyes and ears, a state machine and his attacks.
##
##   PATROL  walks between posts and stands guard
##   SHOOT   raises, tracks, locks, fires, sidesteps, reloads
##   CHASE   runs to a clear shot, or into arm's reach
##   ATTACK  circles and strikes
##   SEARCH  goes to where the player vanished and looks around
##   COVER   hurt, so he breaks the line of sight and steadies himself
const TAKES = preload("res://combat/henry_takes.res")
const RIFLE = preload("res://combat/rifle.res")
enum Mind { PATROL, SHOOT, CHASE, ATTACK, SEARCH, COVER }
const MIND_NAMES = ["PATROL", "SHOOT", "CHASE", "ATTACK", "SEARCH", "COVER"]
# Take, contact time, striking joint, damage, reach from his middle, push.
# Joints are indices in henry.scn. -1 is the stock of the rifle.
const CONTACT_EARLY := .06
const CONTACT_LATE := .12
const STRIKES = {
	"Rifle butt": [.62, -1, 13, 1.35, "heavy"],
	"Front kick": [.54, 14, 11, 1.45, "heavy"],
	"Haymaker": [.38, 9, 12, 1.20, "heavy"],
	"Jab": [.30, 6, 8, 1.20, "light"],
	"Gut hook": [.47, 6, 10, 1.10, "light"],
	"Elbow": [.38, 8, 10, .95, "light"],
	"Headbutt": [.43, 11, 11, .85, "light"],
}
# From farthest to closest. He picks from the first row he is inside.
const BY_RANGE = [
	[1.05, ["Elbow", "Headbutt", "Gut hook", "Haymaker"]],
	[1.60, ["Haymaker", "Gut hook", "Jab", "Rifle butt"]],
	[2.15, ["Front kick", "Rifle butt"]],
]
const TWO_HANDED = ["Raise", "Fire", "Kneel aim", "Kneel fire", "Reload", "Watch", "Patrol", "Advance", "Strafe left", "Strafe right", "Rifle butt"]
# How much of an attack still works once he has seen it 0, 1, 2 ... times running.
const STALE = [1., .8, .6, .4, .2, 0.]
const FORGET := 2.
const HEALTH := 160.
const CLOSE := 7.
# With a friend covering him, he comes in from farther out.
const COVERED := 15.
const ARM := 2.15
const EYES := 38.
const EARS := 5.
const MAGAZINE := 4
const MUZZLE := Vector3(0., .015, -.63)
static var steel := _steel()
var squad
var health := HEALTH
var mind := Mind.PATROL
var thought := "On guard"
var clip := ""
# Shooting: "", raise, aim, lock, fire, pause, reload
var gun := ""
var gun_time := 0.
var kneeling := false
var rounds := MAGAZINE
var aim := Vector3.ZERO
# Melee
var strike := ""
var last_strike := ""
var strike_age := 0.
var struck_player := false
var tip := Vector3.INF
var cooldown := 0.
# What he has learned. Each attack the player relies on climbs from 0 to 5.
var memory := {}
var lull := 0.
var level := 0
var answer := ""
var answer_in := 0.
var evade := 0.
# How fast he catches on. 1 is a hired gun. A smarter villain is higher.
var wits := 1.
# Senses
var glance := 0.
var sees := false
var unseen := INF
var last_seen := Vector3.ZERO
# Feet
var route := PackedVector3Array()
var goal := Vector3.INF
var reroute := 0.
var stride := Vector3.ZERO
var side := 1.
var side_time := 0.
var wait := 0.
var timer := 0.
var fled := false
# Rifle in his own space
var armed := true
var structure := 60
var broken := 0.
var rifle: MeshInstance3D
var to_self := Transform3D.IDENTITY
var slung := 0.
var tilt := 0.
var hands := Transform3D.IDENTITY
var in_hand := Transform3D(Basis.IDENTITY, Vector3.ZERO)

static func _steel() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = .55
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint

func setup(at: Vector3, weighty: bool) -> void:
	rifle = MeshInstance3D.new()
	rifle.mesh = RIFLE
	rifle.material_override = steel
	super(at, weighty)
	add_child(rifle)
	actor.add_animation_library("fight", TAKES)
	actor.mixer_applied.connect(_hold_rifle)
	side = 1. if randf() < .5 else -1.
	glance = randf()*.12
	wait = randf_range(.5, 3.)
	_play("Watch", .1)

func reset_structure() -> void:
	structure = 90 if heavy else 60
	broken = 0.

func set_heavy(on: bool) -> void:
	super(on)
	reset_structure()
	to_self = Transform3D(Basis.from_scale(model.scale), Vector3.ZERO) * (model.get_node("Turn") as Node3D).transform

func disarm() -> bool:
	if not armed: return false
	armed = false
	rifle.hide()
	_drop_everything()
	gun_time = 0.
	strike_age = 0.
	tip = Vector3.INF
	rounds = 0
	cooldown = .45
	mind = Mind.CHASE
	return true

func reset() -> void:
	reset_structure()
	armed = true
	rifle.show()
	health = HEALTH
	dead = false
	mind = Mind.PATROL
	rounds = MAGAZINE
	unseen = INF
	sees = false
	fled = false
	memory.clear()
	level = 0
	answer = ""
	evade = 0.
	clip = ""
	_drop_everything()
	show()
	super()

func _enter(next: String, name: String, time := INF, blend := .04) -> void:
	clip = name
	super(next, name, time, blend)

func _play(name: String, blend := .18, rate := 1., restart := false) -> void:
	state = "act"
	if clip != name or restart:
		if restart: actor.stop(true)
		clip = name
		actor.play("fight/" + name if TAKES.has_animation(name) else name, blend)
	actor.speed_scale = rate if STRIKES.has(name) else rate*Reactions.RATE

func _drop_everything() -> void:
	gun = ""
	strike = ""
	kneeling = false
	stride = Vector3.ZERO
	route.clear()
	goal = Vector3.INF
	if squad:
		squad.drop_trigger(self)
		squad.drop_brawl(self)

func hard() -> bool:
	return squad != null and not squad.arena.easy

func menace() -> float:
	match gun:
		"raise": return .35
		"aim": return .62
		"lock", "fire": return 1.
	return 0.

# ---- What happens to him ----

func hit(amount: int, impulse: Vector3, reaction: String, zone := Hitbox.BODY,
		move := "", beat := 0, mirrored := false, at := Vector3.INF) -> void:
	if dead: return
	if Reactions.mapped(move,beat): clip = ""
	health = maxf(0., health-amount)
	if health <= 0.:
		bound = 0.
		dead = true
		_drop_everything()
		super(amount, impulse, "launch" if reaction == "launch" else "down", zone, move, beat, mirrored, at)
		thought = "Down"
		return
	if squad: squad.alert(self, squad.arena.body.global_position)
	last_seen = squad.arena.body.global_position if squad else global_position
	unseen = minf(unseen, 1.)
	if mind in [Mind.PATROL, Mind.SEARCH]: mind = Mind.CHASE
	# Keep repeat resistance even when an authored response interrupts him.
	if level > 0 and reaction != "web" and not downed() and not pulled and state != "stun":
		if Reactions.mapped(move,beat):
			var resisted := velocity + impulse.slide(Vector3.UP)*.25
			_drop_everything()
			super(amount,impulse,reaction,zone,move,beat,mirrored,at)
			velocity = resisted
			return
		last_damage = amount
		last_zone = zone
		flash = .6
		glow = .07 if amount > 0 else 0.
		hits += 1
		velocity += impulse.slide(Vector3.UP)*.25
		_dress()
		return
	_drop_everything()
	super(amount, impulse, reaction, zone, move, beat, mirrored, at)

## The player has started an attack at him. `key` is what the player chose, not the
## clip that came out, so a new animation does not fool him. Returns how stale it is.
func watch(key: String) -> int:
	level = mini(5, floori(memory.get(key, 0)*wits))
	for other in memory:
		if other != key: memory[other] = maxi(0, memory[other]-1)
	memory[key] = mini(5, memory.get(key, 0)+1)
	lull = 0.
	# The first repeat only hurts less. Then he backs off, hits back, and at last
	# steps round it.
	answer = ["", "", "back", "counter", "slip", "slip"][level]
	answer_in = .06
	return level

func _respond(dt: float) -> void:
	lull += dt
	if lull > FORGET:
		lull = 0.
		for key in memory: memory[key] = maxi(0, memory[key]-1)
	evade = maxf(0., evade-dt)
	if answer == "" or state != "act" or strike != "" or gun in ["lock", "fire"]: return
	answer_in -= dt
	if answer_in > 0.: return
	match answer:
		"back":
			thought = "Seen that one. Backing off"
			_stop_gun()
			evade = .34
		"slip":
			thought = "Knew that was coming"
			_stop_gun()
			evade = .30
			cooldown = 0.
			squad.opening = maxf(squad.opening, .6)
		"counter":
			if squad.ask_brawl(self):
				thought = "Reading him. Hit back"
				_stop_gun()
				_think(Mind.ATTACK, thought)
				_start_strike("Jab")
	answer = ""

func begin_pull() -> void:
	_drop_everything()
	super()

func stun(time := .9) -> void:
	_drop_everything()
	super(time)

func _get_up() -> void:
	if not dead: super()

func _striding() -> bool:
	return state == "act" and not stride.is_zero_approx()

## Off the roof. Nobody comes back from that one.
func _lost() -> bool:
	return global_position.y < home.y - 4.

func _gone() -> void:
	if not dead:
		dead = true
		health = 0.
		thought = "Fell"
	_drop_everything()
	hide()
	velocity = Vector3.ZERO

func step(dt: float, player_pos: Vector3) -> void:
	if not visible: return
	_respond(dt)
	cooldown = maxf(0., cooldown-dt)
	super(dt, player_pos)
	if state == "guard" and broken > 0. and not dead: stun(broken)

# ---- Senses ----

func eyes() -> Vector3:
	return global_position + Vector3.UP*(1.05 if kneeling else 1.6)

func _sense(dt: float) -> void:
	glance -= dt
	unseen += dt
	if glance > 0.:
		if sees:
			unseen = 0.
			last_seen = squad.arena.body.global_position
		return
	glance = .12
	var chest: Vector3 = squad.player_chest()
	var gap := chest - eyes()
	var far := gap.length()
	# On guard he sees a 120 degree cone. Once alarmed he keeps looking about.
	var cone := .5 if mind == Mind.PATROL else -.2
	var facing := gap.slide(Vector3.UP).normalized().dot(global_basis.z) > cone
	var pace: float = squad.arena.body.velocity.length()
	var heard := far < EARS or (far < 14. and pace > 6.)
	sees = far < EYES and (facing or far < EARS) and squad.sight(eyes(), chest)
	if sees:
		if unseen > .5: squad.alert(self, chest)
		unseen = 0.
		last_seen = squad.arena.body.global_position
	elif heard: tell(squad.arena.body.global_position)

## A noise, or a friend's shout. He turns and goes to look.
func tell(at: Vector3) -> void:
	last_seen = at
	if mind == Mind.PATROL and not dead:
		_think(Mind.SEARCH, "Heard something")
		timer = 9.

# ---- Brain ----

func _think(next: Mind, why: String) -> void:
	thought = why
	if mind == next: return
	mind = next
	route.clear()
	goal = Vector3.INF
	timer = 0.
	wait = 0.
	if next != Mind.SHOOT and next != Mind.COVER: _stop_gun()
	if next != Mind.ATTACK and next != Mind.CHASE and strike == "": squad.drop_brawl(self)

func _free(dt: float, to_player: Vector3, grounded: bool) -> void:
	if not squad or dead: return
	stride = Vector3.ZERO
	if state != "act": clip = ""
	_sense(dt)
	if strike != "":
		_swing(dt, to_player)
		_move(dt, grounded)
		return
	if evade > 0.:
		# Out of the way: straight back, or around the side.
		var off := -to_player.slide(Vector3.UP).normalized()
		if level >= 4: off = (off*.4 + off.cross(Vector3.UP)*side).normalized()
		_face(squad.arena.body.global_position, 8.*dt)
		stride = off*4.6
		velocity.x = off.x*4.6
		velocity.z = off.z*4.6
		_play("Back", .08, 1.2)
		_move(dt, grounded)
		return
	var gap := to_player.slide(Vector3.UP).length()
	# Close distance on a rising player without swinging through their get-up.
	if squad.arena.has_method("recovering") and squad.arena.recovering() and gap < 5. and (squad.members.size() == 1 or squad.nearest(self)):
		_stop_gun()
		_think(Mind.CHASE,"Closing on recovery")
		_face(squad.arena.body.global_position,6.*dt)
		if gap > 1.05: _travel(squad.arena.body.global_position,2.5,"Advance",dt)
		_move(dt,grounded)
		return
	var fists: bool = absf(to_player.y) < 1.6 and squad.arena.body.grounded and squad.arena.player_open()
	# He missed and he is close. Take the free hit.
	if squad.opening > 0. and fists and gap < 2.2 and gun not in ["lock", "fire"] and squad.ask_brawl(self):
		squad.opening = 0.
		_think(Mind.ATTACK, "He missed. Hit him now")
		_stop_gun()
		_start_strike("Jab" if gap < 1.7 else "Front kick")
		return
	match mind:
		Mind.PATROL: _patrol(dt)
		Mind.SEARCH: _search(dt)
		Mind.COVER: _cover(dt, gap)
		_: _fight(dt, gap, fists)
	if strike == "": _move(dt, grounded)

func _patrol(dt: float) -> void:
	if unseen == 0.:
		_think(Mind.SHOOT, "Contact")
		return
	if wait > 0.:
		wait -= dt
		_play("Watch", .3)
		return
	if not goal.is_finite():
		if not squad.nav.ready: return
		goal = squad.nav.random_near(home, 13.)
		thought = "Walking to the next post"
	if _travel(goal, 1.25, "Patrol", dt):
		goal = Vector3.INF
		wait = randf_range(2., 5.)
		thought = "On guard"

func _search(dt: float) -> void:
	if unseen == 0.:
		_think(Mind.SHOOT, "Found him")
		return
	timer += dt
	if timer > 16.:
		_think(Mind.PATROL, "Lost him. Back to patrol")
		return
	if wait > 0.:
		wait -= dt
		_play("Watch", .25, 1.6)
		rotation.y += sin(timer*1.3)*dt*.9
		return
	if not goal.is_finite(): goal = last_seen
	if _travel(goal, 2.5, "Advance", dt):
		wait = 2.6
		thought = "Checking where he vanished"
		goal = squad.nav.random_near(last_seen, 8.)

func _fight(dt: float, gap: float, fists: bool) -> void:
	if unseen > 5.:
		_think(Mind.SEARCH, "Lost sight of him")
		return
	if armed and health < HEALTH*.3 and not fled:
		fled = true
		_think(Mind.COVER, "Hurt. Getting to cover")
		return
	# Up close one man brawls. The others keep their distance and their rifles.
	if fists and gap < (ARM+1.2 if mind == Mind.SHOOT and gun != "" else (COVERED if squad.nearest(self) else CLOSE)) and gun not in ["lock", "fire"] and squad.ask_brawl(self):
		_stop_gun()
		if gap > ARM:
			_think(Mind.CHASE, "Closing in")
			_travel(squad.arena.body.global_position, 4.4, "Charge", dt)
		else:
			_think(Mind.ATTACK, "In reach" if cooldown > 0. else thought)
			_brawl(dt, gap)
		return
	squad.drop_brawl(self)
	if not armed:
		_think(Mind.CHASE,"Closing unarmed")
		if gap > 2.2: _travel(last_seen,4.6,"Charge",dt)
		else: _sidestep(dt,1.2,-.4)
		return
	if gun == "" and (unseen > .5 or gap > 26.):
		_think(Mind.CHASE, "Finding a clear shot")
		_travel(last_seen, 4.4, "Charge", dt)
		return
	_think(Mind.SHOOT, thought)
	_shoot(dt, gap)

func _cover(dt: float, gap: float) -> void:
	if gap < 2.6 and squad.arena.body.grounded and gun == "":
		_think(Mind.CHASE, "Cornered")
		return
	timer += dt
	if gun != "":
		_shoot(dt, gap)
		if gun == "": _think(Mind.SHOOT, "Back in the fight")
		return
	if not goal.is_finite():
		goal = _shelter()
	if wait == 0. and not _travel(goal, 4.4, "Charge", dt) and timer < 7.: return
	wait += dt
	kneeling = true
	_play("Kneel aim", .3)
	_face(squad.player_chest(), 5.*dt)
	if gap > 6. and unseen == 0. and squad.ask_trigger(self):
		thought = "Firing from cover"
		_aim_from_here()
	elif wait > 3.:
		kneeling = false
		_think(Mind.CHASE, "Steady. Going back out")

## The nearest spot the player cannot see. On a bare roof, the farthest one.
func _shelter() -> Vector3:
	var chest: Vector3 = squad.player_chest()
	var best := -INF
	var found := global_position
	for i in 24:
		var spot: Vector3 = squad.nav.random_near(global_position, 16.)
		var away := spot.distance_to(chest)
		if away < 5.: continue
		var score := away*.4 - spot.distance_to(global_position)*.5
		if not squad.sight(spot + Vector3.UP, chest): score += 30.
		if score > best:
			best = score
			found = spot
	return found

# ---- Feet ----

func _face(at: Vector3, most: float) -> float:
	var flat := (at-global_position).slide(Vector3.UP)
	if flat.length() < .05: return 0.
	var want := atan2(flat.x, flat.z)
	rotation.y = rotate_toward(rotation.y, want, most)
	return absf(angle_difference(rotation.y, want))

## Walk a path to `to`. True on arrival. He slows down for the last stretch.
func _travel(to: Vector3, pace: float, how: String, dt: float) -> bool:
	reroute -= dt
	if route.is_empty() or reroute <= 0. or route[route.size()-1].distance_to(to) > 2.:
		route = squad.nav.path(global_position, to)
		reroute = .5
	while not route.is_empty() and (route[0]-global_position).slide(Vector3.UP).length() < (.35 if route.size() == 1 else .6): route.remove_at(0)
	if route.is_empty(): return true
	var flat := (route[0]-global_position).slide(Vector3.UP)
	var left := flat.length() if route.size() == 1 else INF
	stride = flat.normalized()*pace*clampf(left/1.1, .45, 1.)
	_face(route[0], 7.*dt)
	_play(how, .2, clampf(stride.length()/pace, .6, 1.))
	return false

## Step sideways around the player, turning back at an edge, a wall or a friend.
func _sidestep(dt: float, pace: float, drift := 0.) -> void:
	side_time -= dt
	var ahead: Vector3 = (squad.arena.body.global_position-global_position).slide(Vector3.UP).normalized()
	var right := ahead.cross(Vector3.UP)
	if side_time <= 0.:
		side_time = randf_range(.9, 2.2)
		if randf() < .5: side = -side
	stride = (right*side + ahead*drift).normalized()*pace
	if not squad.nav.walkable(global_position + stride.normalized()*.9):
		side = -side
		side_time = 1.2
		stride = Vector3.ZERO
	_play("Strafe right" if side > 0. else "Strafe left", .2, pace/1.3)

func _move(dt: float, grounded: bool) -> void:
	if stride.is_zero_approx() or not grounded: return
	var want: Vector3 = stride + squad.spacing(self)*1.6
	# Never step off, whatever the reason.
	if squad.nav.ready and not squad.nav.walkable(global_position + want.normalized()*.7) and squad.nav.walkable(global_position):
		want = Vector3.ZERO
	velocity.x = move_toward(velocity.x, want.x, 18.*dt)
	velocity.z = move_toward(velocity.z, want.z, 18.*dt)

# ---- Rifle ----

func muzzle() -> Vector3:
	return rifle.global_transform * MUZZLE

func _stop_gun() -> void:
	gun = ""
	kneeling = false
	squad.drop_trigger(self)

func _aim_from_here() -> void:
	gun = "raise"
	gun_time = 0.
	if kneeling: _play("Kneel aim", .2)
	else: _play("Raise", .15, 1., true)

func _shoot(dt: float, gap: float) -> void:
	if not armed: return
	var chest: Vector3 = squad.player_chest()
	gun_time += dt*(Reactions.RATE if gun in ["raise","fire","reload"] else 1.)
	if gun in ["raise", "aim", "lock"] and not squad.arena.player_open():
		_stop_gun()
		cooldown = .6
		thought = "Letting him get up"
		return
	if gun in ["raise", "aim"] and unseen > .35:
		_stop_gun()
		thought = "Lost the shot"
		return
	match gun:
		"":
			_face(chest, 5.*dt)
			if rounds == 0:
				gun = "reload"
				gun_time = 0.
				thought = "Reloading"
				_play("Reload", .2, 1., true)
			elif squad.friend_in_line(self, eyes(), chest):
				thought = "Friend in the way"
				# Keep going the same way until the line is clear.
				side_time = maxf(side_time, .3)
				_sidestep(dt, 2.2)
			elif cooldown == 0. and gap > 3. and squad.ask_trigger(self):
				kneeling = gap > 14. and randf() < .6
				thought = "Taking the shot"
				_aim_from_here()
			else:
				if squad.shooter != null: thought = "Flanking"
				_sidestep(dt, 1.3, .5 if gap > 15. else (-.7 if gap < 7. else 0.))
		"raise":
			_face(chest, 5.*dt)
			if squad.friend_in_line(self, eyes(), chest):
				_stop_gun()
				cooldown = .4
			elif gun_time > .5: _next("aim")
		"aim":
			# The aim runs ahead of him, so a straight line is the wrong answer.
			var wait_for := .30 if hard() else .42
			var ahead: Vector3 = squad.arena.body.velocity
			if squad.arena.body.grounded: ahead.y = 0.
			aim = chest + ahead*(wait_for + chest.distance_to(muzzle())/squad.BULLET_SPEED)
			var off := _face(aim, 6.*dt)
			squad.show_beam(muzzle(), aim, false)
			if squad.friend_in_line(self, muzzle(), aim):
				_stop_gun()
				thought = "Friend in the way"
			elif gun_time > (.55 if hard() else .95) and off < .12:
				thought = "Locked on"
				_next("lock")
		"lock":
			squad.show_beam(muzzle(), aim, true)
			if gun_time > (.30 if hard() else .42):
				squad.fire(muzzle(), aim)
				rounds -= 1
				_play("Kneel fire" if kneeling else "Fire", .03, 1., true)
				_next("fire")
		"fire":
			if gun_time > (.7 if kneeling else .32):
				_stop_gun()
				cooldown = randf_range(.5, 1.) if hard() else randf_range(.9, 1.7)
				thought = "Moving after the shot"
		"reload":
			_face(chest, 3.*dt)
			# The take walks in place, so back away with it.
			var back := -(chest-global_position).slide(Vector3.UP).normalized()
			if squad.nav.walkable(global_position + back): stride = back*.8
			if gun_time > 2.9:
				rounds = MAGAZINE
				gun = ""

func _next(stage: String) -> void:
	gun = stage
	gun_time = 0.

# ---- Fists ----

func _brawl(dt: float, gap: float) -> void:
	_face(squad.arena.body.global_position, 6.*dt)
	if cooldown > 0.:
		thought = "Circling"
		_sidestep(dt, 1.2, -.6 if gap < 1.5 else .35)
		return
	_start_strike(_choose(gap))

func _choose(gap: float) -> String:
	var pool: Array = BY_RANGE.back()[1]
	for row in BY_RANGE:
		if gap <= row[0]:
			pool = row[1]
			break
	if not armed: pool = pool.filter(func(name): return name != "Rifle butt")
	var picks := pool.filter(func(name): return name != last_strike and not (last_strike == "Jab" and name == "Headbutt"))
	return picks[randi() % picks.size()] if not picks.is_empty() else pool[0]

func _start_strike(name: String) -> void:
	strike = name
	strike_age = 0.
	struck_player = false
	tip = Vector3.INF
	thought = name
	_play(name, .10, (1. if hard() else .88)*Reactions.RATE, true)

func _joint(index: int) -> Vector3:
	if index < 0: return rifle.global_transform * Vector3(0., 0., .22)
	return rig.global_transform * rig.get_bone_global_pose(index).origin

func _swing(dt: float, to_player: Vector3) -> void:
	var row: Array = STRIKES[strike]
	var rate := actor.speed_scale
	strike_age += dt*rate
	var lead: float = row[0] - strike_age
	var gap := to_player.slide(Vector3.UP).length()
	# He commits for the last part of the windup. Step aside after that and it misses.
	if lead > row[0]*.42:
		_face(squad.arena.body.global_position, 5.*dt)
	if lead > 0. and gap > row[3]*.8 and squad.nav.walkable(global_position + global_basis.z*.5):
		stride = global_basis.z*minf(1.8, (gap-row[3]*.8)/maxf(.05, lead))
	var now := _joint(row[1])
	if not struck_player and lead < CONTACT_EARLY and lead > -CONTACT_LATE and tip.is_finite():
		var feet: Vector3 = squad.arena.body.global_position
		var pair := Geometry3D.get_closest_points_between_segments(tip, now, feet+Vector3.UP*squad.BODY_LOW, feet+Vector3.UP*squad.BODY_HIGH)
		var radius: float = squad.BODY_RADIUS + (.22 if row[1] < 0 else .16)
		var hit: bool = pair[0].distance_to(pair[1]) < radius and squad.sight(chest(), pair[1])
		var arena = squad.arena
		if arena.has_method("perfect_evade") and arena.perfect_evade(self,tip,now,radius,hit):
			struck_player = true
			if not strike: return
		elif hit:
			struck_player = true
			arena.hurt(row[4], row[2], global_basis.z, pair[1], self)
			if not strike: return
	tip = now
	if strike_age >= TAKES.get_animation(strike).length:
		last_strike = strike
		strike = ""
		cooldown = randf_range(.25, .7) if hard() else randf_range(.6, 1.2)
		# A jab that lands is followed straight away by something heavier.
		if last_strike == "Jab" and struck_player: cooldown = .05
		squad.drop_brawl(self)

# ---- Holding the rifle ----

## Runs after every animation update. The rifle lies along his two hands, so it
## fits each take without a hand-placed grip.
func _hold_rifle() -> void:
	if not armed: return
	var want := 0.
	if gun in ["aim", "lock", "fire"] and squad:
		var gap := aim - (global_position + Vector3.UP*1.35)
		want = clampf(atan2(gap.y, gap.slide(Vector3.UP).length()), -.9, 1.)
	tilt = lerpf(tilt, want, .25)
	if absf(tilt) > .01:
		var chest_pose := rig.get_bone_global_pose(3)
		var parent := rig.get_bone_global_pose(rig.get_bone_parent(3)).basis.orthonormalized()
		# His rig is turned half round, so its own +X is his left.
		var bent := Basis(Vector3.RIGHT, tilt) * chest_pose.basis.orthonormalized()
		rig.set_bone_pose_rotation(3, (parent.inverse()*bent).get_rotation_quaternion())
	var right := to_self * rig.get_bone_global_pose(9)
	var left := to_self * rig.get_bone_global_pose(6)
	var along := left.origin - right.origin
	var held: Transform3D
	if clip in TWO_HANDED and along.length() > .12:
		held = Transform3D(Basis.looking_at(along, Vector3.UP if absf(along.normalized().y) < .97 else Vector3.BACK), right.origin)
		in_hand = right.orthonormalized().affine_inverse() * held
	else: held = right.orthonormalized() * in_hand
	var away := 1. if strike != "" and strike != "Rifle butt" else 0.
	slung = move_toward(slung, away, .12)
	if slung > 0.:
		# Flat across the pack, muzzle up, and leaning with his back.
		var spine := to_self * rig.get_bone_global_pose(3)
		var rest := to_self * rig.get_bone_global_rest(3)
		var strap := Transform3D(Basis(Vector3.BACK, .45)*Basis(Vector3.RIGHT, PI*.5), rest.origin + Vector3(.06, -.12, -.36))
		strap = (spine * rest.affine_inverse() * strap).orthonormalized()
		held = held.interpolate_with(strap, smoothstep(0., 1., slung))
	rifle.transform = held
