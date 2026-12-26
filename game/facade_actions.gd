extends RefCounted
## Approach from the climbable side. Only known ladder hardware can start a climb.
## Every reach, rung, mantle and release uses the normal player capsule.
const UP:=Vector3.UP
var actor
var available:=false
var perch:=""
var active:=false
var normal:=Vector3.FORWARD
var ladder:Dictionary={}
var route:=PackedVector3Array()
var leaving:=false
var cooldown:=0.
var poll:=0.
var age:=0.
var climbed:=0.
var landed:=false
var mantle_phase:=0.
var rung_sound:=-1

func reset():
	perch=""
	active=false
	available=false
	ladder={}
	route.clear()
	leaving=false
	cooldown=0.
	poll=0.
	age=0.
	climbed=0.
	landed=false

func rail_offset(row:Dictionary)->float:
	return .342+float(row.get("depth",.18))*.5

func path_clear(points:PackedVector3Array)->bool:
	var tx:Transform3D=actor.global_transform
	for p in points:
		var travel:=p-tx.origin
		if travel.length_squared()>.000001 and actor.test_move(tx,travel,null,.012):return false
		tx.origin=p
	return true

func find_ladder()->Dictionary:
	if actor.street.skyline.get("ladders")==null:return {}
	var best:=INF
	var pos:Vector3=actor.global_position
	var found:Dictionary={}
	for row in actor.street.skyline.ladders:
		var bottom:Vector3=row.bottom
		var top:Vector3=row.top
		if pos.y<bottom.y-1. or pos.y>top.y+.75:continue
		var delta:Vector3=(pos-bottom).slide(UP)
		if delta.length_squared()>3.24:continue
		var out:Vector3=row.out
		var depth:=delta.dot(out)
		var cross_dist:=absf(delta.dot(out.cross(UP)))
		if cross_dist>.82:continue
		var approach:=PackedVector3Array()
		var front:=bottom+out*rail_offset(row)
		var from_roof:=pos.y>=top.y-.25 and depth<.2
		if from_roof:
			if depth < -1.48 or actor.look.dot(out)<.35:continue
			var crest:=maxf(pos.y+.07,top.y+.16)
			approach.append(Vector3(pos.x,crest,pos.z))
			approach.append(Vector3(front.x,crest,front.z))
			approach.append(Vector3(front.x,top.y-.85,front.z))
		else:
			if depth<.18 or actor.look.dot(out)>-.3:continue
			front.y=clampf(pos.y,bottom.y+.04,top.y-.27)
			approach.append(front)
		var cost:=delta.length()+cross_dist*.75
		if cost<best and path_clear(approach):
			found={"ladder":row,"path":approach,"descending":from_roof}
			best=cost
	return found

func grab(data:Dictionary):
	actor._rail_depart()
	actor._air_from_swing=false
	actor._airtime=0.
	actor._air_jump_available=true
	actor._move_intent=Vector3.ZERO
	actor.grounded=false
	actor.aim_pick={}
	actor.grind.candidate={}
	actor.thread_gap.candidate={}
	actor.velocity=Vector3.ZERO
	ladder=data.ladder
	route=data.path
	normal=ladder.out
	actor.facing=-normal
	actor.hero.play_motion("idle_ready",0.,true)
	actor.cue.emit("catch",.26)
	if data.descending:
		# Face the wall while descending rather than burying the camera in it.
		actor.yaw=atan2(normal.x,normal.z)
		actor.pitch=.30
		actor._previous_look=-normal
	active=true
	leaving=false
	landed=false
	available=false
	age=0.
	climbed=0.
	rung_sound=-1

func drop(push:bool,turn:float=0.):
	active=false
	route.clear()
	cooldown=.28
	actor.velocity=Vector3.ZERO
	actor.grounded=false
	actor._airtime=0.
	actor._reattach=.05
	actor._air_jump_available=true
	actor._air_from_swing=false
	actor.hero.play_motion("fall",1.,true)
	actor.phase="Release"
	if push:
		var outward:=normal+normal.cross(UP)*turn*.6
		for scale:float in [1.,.67,.38]:
			var speed:Vector3=(outward*9.+UP*12.5)*scale
			if not actor._air_path_clear(speed,.32):continue
			actor.velocity=speed
			actor._takeoff_time=.25
			actor._takeoff_clip="rise_open"
			actor._rise_clip="rise_reach"
			actor.hero.play_motion("rise_open",1.,true)
			actor.phase="Ladder launch"
			actor.cue.emit("jump",.68)
			return

func dismount(upper:bool)->bool:
	var pos:Vector3=actor.global_position
	var lip:Vector3=ladder.top if upper else ladder.bottom
	var goal:Vector3=ladder.landing if upper else lip+normal*.88
	for lateral:float in [0.,.48,-.48]:
		var probe:=goal+normal.cross(UP)*lateral
		var hit:Dictionary=actor.street.hit(probe+UP*.48,probe-UP*1.15)
		if not hit or hit.normal.y<.93:continue
		var foot:Vector3=hit.position+UP*.056
		if upper and absf(foot.y-lip.y)>.36:continue
		var crest:=maxf(pos.y+.025,foot.y+.12)
		var plan:=PackedVector3Array([Vector3(pos.x,crest,pos.z),Vector3(foot.x,crest,foot.z),foot])
		if not path_clear(plan):continue
		route=plan
		leaving=true
		mantle_phase=0.
		actor.hero.play_motion("rise_bound" if upper else "land_soft",1.,true)
		actor.phase="Step over" if upper else "Step down"
		return true
	return false

func advance_to(dest:Vector3,dt:float)->bool:
	var motion:Vector3=dest-actor.global_position
	if motion.length_squared()>1e-8 and actor.move_and_collide(motion,false,.012):
		actor.velocity=Vector3.ZERO
		return false
	actor.velocity=motion/dt
	return true

func platform_name()->String:
	if not actor.grounded:return ""
	var foot:Vector3=actor.global_position
	var hit:Dictionary=actor.street.hit(foot+UP*.14,foot-UP*.24)
	if not hit or not hit.collider.has_meta("facade_tile"):return ""
	var fixture:Dictionary=actor.street.skyline.facades.lookup(hit.collider,hit.shape)
	match fixture.get("type",0):
		2:return "Fire escape"
		3:return "Platform"
	return ""

func step(dt:float,controls:Dictionary)->bool:
	var pressed:bool=controls.get("ladder",false)
	var move:Vector2=controls.get("move",Vector2.ZERO)
	cooldown-=dt
	poll-=dt
	if not active:
		if actor.preview_mode or actor.thread_gap.active or actor.grind.active or cooldown>0.:
			available=false
			return false
		if not pressed and poll>0.:return false
		poll=.14
		perch=platform_name()
		var pick:=find_ladder()
		available=not pick.is_empty()
		if not available:return false
		if not pressed:
			if controls.get("jump",false) or controls.get("swing",false) or not actor.anchor.is_empty() or actor.velocity.length()>13.:return false
			if pick.descending:
				if move.y<.55:return false
			elif move.y>-.55 or actor.look.dot(pick.ladder.out)>-.62:return false
		grab(pick)
	elif pressed or controls.get("jump",false):
		drop(controls.get("jump",false),move.x)
		return true
	age+=dt
	actor.facing=-normal
	var pos:Vector3=actor.global_position
	if not route.is_empty():
		if not leaving:actor.phase="Grab ladder"
		else:mantle_phase=minf(.88,mantle_phase+dt*1.12)
		var next:=pos.move_toward(route[0],dt*(3.4 if leaving else 4.6))
		if not advance_to(next,dt):
			drop(false)
			return true
		if next.distance_squared_to(route[0])<.000001:route.remove_at(0)
		if route.is_empty() and leaving:
			active=false
			landed=true
			cooldown=.24
			actor.velocity=Vector3.ZERO
			actor.grounded=true
			actor._coyote=.11
			actor.phase="Standing"
			actor.hero.play_motion("idle",1.,true)
			actor.cue.emit("land",.24)
		return true
	actor.velocity=Vector3.ZERO
	actor.phase="Ladder"
	if absf(move.y)<.1:return true
	var rate:=3.1 if controls.get("sprint",false) else 1.75
	var target:=clampf(pos.y-move.y*rate*dt,ladder.bottom.y+.04,ladder.top.y-.83)
	if not advance_to(Vector3(pos.x,target,pos.z),dt):
		actor.phase="Blocked"
		return true
	climbed+=absf(target-pos.y)
	actor.phase="Climbing" if move.y<0. else "Descending"
	var tick:=floori((target-ladder.bottom.y)/ladder.rung)
	if tick!=rung_sound:
		actor.cue.emit("step",.25)
		rung_sound=tick
	if (move.y<0. and target>=ladder.top.y-.831) or (move.y>0. and target<=ladder.bottom.y+.041):
		if not dismount(move.y<0.):actor.phase="Space to push off"
	return true

# Two-link solve for both arms and legs. Pin each hand and opposite foot to the
# measured rung grid for the stance half of the cycle, then reach two rungs.
func solve(h,chain:Array,goal:Vector3,bend:Vector3,weight:float):
	var rig:Skeleton3D=h.rig
	var a:=rig.get_bone_global_pose(chain[0]).origin
	var b:=rig.get_bone_global_pose(chain[1]).origin
	var c:=rig.get_bone_global_pose(chain[2]).origin
	var len1:=a.distance_to(b)
	var len2:=b.distance_to(c)
	var offset:=rig.to_local(goal)-a
	var axis:=offset.normalized()
	var reach:=clampf(offset.length(),absf(len1-len2)+.002,len1+len2-.002)
	var along:=(len1*len1-len2*len2+reach*reach)/(2.*reach)
	var joint:=a+axis*along+bend.slide(axis).normalized()*sqrt(maxf(0.,len1*len1-along*along))
	h.aim_joint(chain[0],h.limb_direction(chain[0],chain[1]),joint-a,weight)
	h.aim_joint(chain[1],h.limb_direction(chain[1],chain[2]),a+axis*reach-joint,weight)

func pose(render_position:Vector3):
	if leaving:return
	var h=actor.hero
	var up:float=ladder.bottom.y+ladder.first_rung
	var pitch:float=ladder.rung
	var stride:float=(render_position.y-up)/pitch
	var weight:=smoothstep(0.,.2,age)
	var side_axis:=normal.cross(UP)
	# Shift over the loaded foot without moving the capsule or rung targets.
	h.global_position+=side_axis*(sin(stride*PI)*.027*weight)
	h.rotation.y=lerp_angle(h.rotation.y,atan2(-normal.x,-normal.z),weight)
	h.rotate_joint(h.bone("Spine"),Vector3.RIGHT,.14*weight)
	h.rotate_joint(h.bone("Spine2"),UP,sin(stride*PI)*.08*weight)
	for left in [true,false]:
		var side:=1. if left else -1.
		var prefix:="Left" if left else "Right"
		for hand in [true,false]:
			var parity:=0. if hand==left else 1.
			var desired:=stride+((1.61 if hand else .06)/pitch)
			var cycle:float=(desired-parity+.5)*.5
			var progress:=smoothstep(.5,1.,fposmod(cycle,1.))
			var y:=up+(floorf(cycle)*2.+parity+progress*2.)*pitch
			var goal:Vector3=ladder.bottom+side_axis*side*(.20 if hand else .145)
			goal+=normal*((.06 if hand else .14)+sin(progress*PI)*.085)
			goal.y=clampf(y,up,ladder.top.y-.04)+(.0 if hand else .10)
			if hand:
				solve(h,[h.bone(prefix+"Arm"),h.bone(prefix+"ForeArm"),h.bone(prefix+"Hand")],goal,Vector3(side,-.6,-.65),weight)
				if h.bone(prefix+"HandMiddle1")>=0 and h.bone(prefix+"HandPinky1")>=0 and h.bone(prefix+"HandIndex1")>=0:
					h.preview_wrist(prefix,Vector3(0,.29,1.),Vector3.DOWN,weight,1.15,1.02-.52*sin(PI*progress),.08)
			else:
				solve(h,[h.bone(prefix+"UpLeg"),h.bone(prefix+"Leg"),h.bone(prefix+"Foot")],goal,Vector3(side*.65,0,1.),weight)
				var foot:int=h.bone(prefix+"Foot")
				var toe:int=h.bone(prefix+"ToeBase")
				if toe>=0:h.aim_joint(foot,h.limb_direction(foot,toe),Vector3(.09*side,-.38,1.),weight)
