extends RefCounted
## Clip-specific casts for strikes without a live line and for solo playback.
## Use the fitted player's clock, including hitstop and slowed approaches.
const Home = preload("res://combat/review_h.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const SOLO := ["H10","H16","H17","H18","H20","H24","H25","H26","H27"]
# Cast, attach, release in seconds, then wrist and aim. The fist opens
# after frame 21, the vault grip lowers at 18, and the spiral unwinds at 85.
const CASTS := {
	"Swinging fist":[[0.,.05,21./30.,false,"swing"]],
	"Spring kick":[[0.,.04,.35,true,"swing"]],
	"Web vault":[[0.,.08,18./30.,true,"swing"]],
	"Web descent":[[0.,.06,34./30.,true,"zip"]],
	"Silk spiral":[[85./30.,89./30.,3.2,true,"zip"],[85./30.,89./30.,3.2,false,"zip"]],
}

var _id := ""
var _lines := {}

func clear() -> void:
	for line in _lines.values(): line.silk.clear_visual()
	_lines.clear()
	_id = ""

func _pin(a, wrist: Vector3, left: bool, swing: bool) -> Dictionary:
	var facing: Vector3 = a.body.hero.training_heading
	var side := facing.cross(Vector3.UP)*(1. if left else -1.)
	if swing:
		# Look for a real overhang or facade in the plane of the swing.
		for aim in [Vector3.UP,facing+Vector3.UP,side+Vector3.UP*.65]:
			var hit: Dictionary = a._ray(wrist,wrist+aim*100.)
			if hit and hit.position.y > wrist.y+1.: return {"point":hit.position}
	var who = a.victim
	if a.move == "Review":
		who = a.focus
		if not who and not a.targets.is_empty(): who = a.targets[0]
	if is_instance_valid(who) and not who.dead and who in a.targets and wrist.distance_to(who.chest()) <= a.LINE_RANGE:
		var aim: Vector3 = who.chest()+side*.10
		var part := Hitbox.sweep(who.rig,wrist,aim,.045)
		if part >= 0 and a.squad.sight(wrist,Hitbox.point):
			var pose: Transform3D = who.patch_pose(part,Hitbox.point,aim-wrist,0.)
			return {"who":who,"bone":Hitbox.PARTS[part][0],"offset":pose.origin}
	# A knockout can remove the opponent before the last two wrist casts.
	# Pin the outgoing tips to the deck on opposite sides of the landing.
	var end: Vector3 = a.body.global_position+facing*2.4+side*.8
	var deck: Dictionary = a._ray(end+Vector3.UP,end-Vector3.UP*6.)
	return {"point":deck.position} if deck else {}

func draw(a) -> void:
	var hero = a.body.hero
	var solo: bool = a.move == "Review"
	var id: String = hero.current.trim_prefix("training_").replace("_"," ") if solo else a.move
	if id != _id and _id: clear()
	if not CASTS.has(id) and not (solo and id in SOLO): return
	# Live tethers have their own sweep, retract and hand ownership.
	if not hero.player.is_playing() or a.melee_web.kind or a.manual_branch or a.reel_attack \
			or a.exchange.active or not a.body.anchor.is_empty() \
			or a.web in [a.Web.FLYING,a.Web.LINE,a.Web.PULLING]:
		clear()
		return
	var cues: Array = CASTS[id] if CASTS.has(id) else Home.DATA[id].web
	var at: float = hero.player.current_animation_position
	_id = id
	for cue in cues:
		var left: bool = cue[3] != (not solo and a.mirrored)
		if at < cue[0] or at >= cue[2]:
			if _lines.has(left) and _lines[left].cue == cue:
				_lines[left].silk.clear_visual()
				_lines.erase(left)
			continue
		if hero.bone("LeftHand" if left else "RightHand") < 0: continue
		var wrist: Vector3 = hero.wrist_position(left)
		if not _lines.has(left):
			var pin := _pin(a,wrist,left,cue[4] == "swing")
			if not pin: continue
			pin.silk = a._auto_strand(1 if left else 0)
			pin.cue = cue
			_lines[left] = pin
		var line: Dictionary = _lines[left]
		var tip: Vector3
		if line.has("who"):
			if not is_instance_valid(line.who) or line.who not in a.targets or line.who.dead:
				line.silk.clear_visual()
				continue
			var rig: Skeleton3D = line.who.rig
			tip = rig.global_transform*rig.get_bone_global_pose(line.bone)*line.offset
		else: tip = line.point
		if not a.squad.sight(wrist,tip.move_toward(wrist,.035)):
			line.silk.clear_visual()
			continue
		var fraction := clampf(inverse_lerp(cue[0],cue[1],at),0.,1.)
		line.silk.prepare_surface(wrist,wrist.lerp(tip,fraction))
