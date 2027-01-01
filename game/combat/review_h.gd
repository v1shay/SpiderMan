extends RefCounted
## Seconds from each original S04 take. Use the entire fitted clip, including
## recovery. Each beat opens one sweep, even on a two-foot or two-palm strike.
## Web entries are [cast, attach, release, left wrist, mode].
const DATA := {
	"H03": {"name":"Hook and axe kick", "reaction":"down",
		"beats":[[11./30.,"LeftHand","gut"],[25./30.,"RightFoot","heel"]]},
	"H14": {"name":"Flip kick", "reaction":"launch",
		"beats":[[25./30.,"LeftFoot","rise"]]},
	"H17": {"name":"Spring kick", "reaction":"heavy",
		"beats":[[3./30.,"RightHand","gut"],[12./30.,"RightFoot","boot"]],
		"web":[[0.,.05,.55,false,"shot"],[0.,.05,.55,true,"shot"]]},
	"H29": {"name":"Rolling kicks", "reaction":"heavy",
		"beats":[[29./30.,"RightFoot","boot"],[33./30.,"LeftFoot","heel"]]},
	"H30": {"name":"Spin chain", "reaction":"heavy",
		"beats":[[41./30.,"LeftHand","hook"],[67./30.,"RightHand","cross"],
			[77./30.,"LeftHand","gut"],[84./30.,"RightHand","hook"],[93./30.,"RightHand","smash"]]},
	"H01": {"name":"Cross and jab", "reaction":"light",
		"beats":[[.12,"RightHand","cross"],[.30,"LeftHand","jab"]]},
	"H02": {"name":"Turning side kick", "reaction":"light",
		"beats":[[.40,"RightFoot","boot"]]},
	"H10": {"name":"Swinging somersault", "reaction":"heavy",
		"beats":[[.58,"RightFoot","rise"],[1.50,"LeftFoot","boot"]],
		"web":[[.90,1.12,1.56,false,"swing"]]},
	"H15": {"name":"Plunging combination", "reaction":"down",
		"beats":[[.20,"LeftHand","cross"],[.64,"RightFoot","boot"],
			[.92,"RightFoot","heel"],[1.32,"RightHand","smash"]]},
	"H16": {"name":"Rising swing kick", "reaction":"launch",
		"beats":[[.63,"LeftFoot","rise"]],
		"web":[[.12,.24,.64,false,"swing"]]},
	# H18 starts inverted, already reaching for the line. Its source strand
	# is hidden. The wrists close, pass overhead and part after the kick.
	"H18": {"name":"Switch kick", "reaction":"heavy",
		"beats":[[.44,"RightFoot","boot"]],
		"web":[[.00,.08,.44,false,"swing"]]},
	# The right arm extends first. Take up both lines together, before
	# the elbows draw back, so the first cast never reels on its own.
	"H20": {"name":"Twin zip kick", "reaction":"down",
		"beats":[[.60,"LeftFoot","boot"]],
		"web":[[.04,.16,.60,false,"zip"],[.10,.16,.60,true,"zip"]]},
	# H21 and H22 are untethered. The alternate branch fires in H23.
	"H21": {"name":"Vault and flip", "reaction":"launch",
		"beats":[[.14,"LeftHand","rise"],[.44,"RightFoot","rise"]]},
	"H22": {"name":"Diving palms", "reaction":"down",
		"beats":[[.26,"RightHand","smash"]]},
	"H23": {"name":"Dive cast", "reaction":"light", "beats":[],
		"web":[[.04,.16,.20,false,"zip"]]},
	"H24": {"name":"Zip descent", "reaction":"down",
		"beats":[[.14,"LeftFoot","boot"]],
		"web":[[.00,.04,.16,false,"zip"]]},
	# H25 shares H16's opening lift and H15's airborne strikes. The two
	# outbound strands at the end set up H27 across the short H26 bridge.
	"H25": {"name":"Swing combination", "reaction":"heavy",
		"beats":[[1.08,"LeftHand","cross"],[1.52,"RightFoot","boot"],[1.80,"RightFoot","heel"]],
		"web":[[.12,.20,.44,false,"swing"],[2.04,2.08,2.44,false,"zip"],[2.04,2.08,2.44,true,"zip"]]},
	"H26": {"name":"Air transition", "reaction":"light", "beats":[],
		"web":[[0.,.02,.08,false,"shot"],[0.,.02,.08,true,"shot"]]},
	"H27": {"name":"Diving cross", "reaction":"down",
		"beats":[[.43,"LeftHand","smash"],[.50,"RightHand","cross"]],
		"web":[[.00,.02,.20,false,"zip"],[.00,.02,.20,true,"zip"]]},
	"H28": {"name":"Crossed web pull", "reaction":"down",
		"beats":[[1.14,"LeftFoot","rise"],[1.78,"RightHand","smash"]],
		"web":[[.24,.36,1.80,true,"pull"],[.44,.52,1.76,false,"pull"]]},
}

const Roof = preload("res://combat/training_roof.gd")
const SWAP := &"_review_h18"
const SWAP_SECONDS := .24
const STEPS := 12

# Opposite halves of an arc clear each other's capsules. Only own horizontal
# travel, so launch gravity, hitstop and landing stay on their normal clocks.
var partner: CharacterBody3D
var hits: int
var center: Vector3
var radial: Vector3
var phase := 0.

static func _eligible(arena: Node, who: Node) -> bool:
	return is_instance_valid(who) and who in arena.targets and not who.dead and not who.heavy \
		and not who.pulled and not who.gripping and who.bound <= 0. and arena.body.anchor.is_empty() \
		and arena._clear_to(who)

static func _support(arena: Node, point: Vector3) -> bool:
	if not Roof.over_deck(point): return false
	var floor_hit: Dictionary = arena._ray(point+Vector3.UP*.18,Vector3(point.x,arena.SITE.y-.35,point.z))
	return not floor_hit.is_empty() and floor_hit.normal.y >= .75 and absf(floor_hit.position.y-arena.SITE.y) < .32

func _clear(arena: Node, actor: CharacterBody3D, start: Vector3, end: Vector3, landing: bool) -> bool:
	var pose := actor.global_transform
	pose.origin = start
	if actor.test_move(pose,end-start) or not _support(arena,end): return false
	for other in arena.targets:
		if other == partner or other.dead: continue
		var foot: Vector3 = other.global_position.slide(Vector3.UP)
		var near := Geometry3D.get_closest_point_to_segment(foot,start.slide(Vector3.UP),end.slide(Vector3.UP))
		if near.distance_squared_to(foot) < .68*.68: return false
	if landing:
		for edge in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			if not _support(arena,end+edge*.32): return false
		pose.origin = end
		var drop: float = end.y-arena.SITE.y-.04
		if drop > 0. and actor.test_move(pose,Vector3.DOWN*drop): return false
	return true

func _point(actor: CharacterBody3D, t: float) -> Vector3:
	var offset := radial.rotated(Vector3.UP,PI*t)
	# Add space for the chord between successive samples at close range.
	offset += offset.normalized()*.09*sin(PI*t)
	var point := center-offset if actor == partner else center+offset
	point.y = actor.global_position.y
	return point

# Begin only after the kick connected. Check both complete paths before
# displacing either fighter, then recheck each segment against live bodies.
static func swap(arena: Node, who: Node) -> bool:
	if arena.has_meta(SWAP) or not _eligible(arena,who): return false
	var delta: Vector3 = arena.body.global_position-who.global_position
	var gap := delta.slide(Vector3.UP).length()
	if gap < .62 or gap > 2. or absf(delta.y) > 1.5: return false
	var path := new()
	path.partner = who
	path.hits = who.hits
	path.center = (arena.body.global_position+who.global_position)*.5
	path.radial = delta.slide(Vector3.UP)*.5
	for actor in [arena.body,who]:
		var previous: Vector3 = actor.global_position
		for i in range(1,STEPS+1):
			var next := path._point(actor,float(i)/STEPS)
			if not path._clear(arena,actor,previous,next,i == STEPS): return false
			previous = next
	arena.set_meta(SWAP,path)
	for actor in [arena.body,who]:
		actor.velocity = Vector3.UP*actor.velocity.y
	return true

static func cancel_swap(arena: Node) -> void:
	if arena.has_meta(SWAP): arena.remove_meta(SWAP)

static func step_swap(arena: Node, delta_source_seconds: float) -> bool:
	if not arena.has_meta(SWAP): return false
	var path = arena.get_meta(SWAP)
	if not is_instance_valid(path.partner) or not _eligible(arena,path.partner) or path.partner.hits != path.hits:
		cancel_swap(arena)
		return false
	var who: CharacterBody3D = path.partner
	var finish := minf(1.,path.phase+delta_source_seconds/SWAP_SECONDS)
	var actors := [arena.body,who]
	while path.phase < finish:
		var t := minf(finish,path.phase+1./STEPS)
		for actor in actors:
			if actor.global_position.distance_to(path._point(actor,path.phase)) > .25 \
					or not path._clear(arena,actor,actor.global_position,path._point(actor,t),t == 1.):
				cancel_swap(arena)
				return false
		for actor in actors:
			actor.velocity = Vector3.UP*actor.velocity.y
			if actor.move_and_collide(path._point(actor,t)-actor.global_position):
				cancel_swap(arena)
				return false
		path.phase = t
	arena._face(who)
	if finish >= 1.: cancel_swap(arena)
	return true
