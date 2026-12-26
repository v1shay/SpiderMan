extends Node3D
const Network = preload("res://grind_network.gd")
const Sparks = preload("res://grind_sparks.gd")
const UP := Vector3.UP
const HEIGHT := Vector3.UP * Network.RADIUS
const REACH := 55.0
const AIM_CONE := .135
const TARGET_AREA := Rect2(.055, .06, .89, .88)
const CRUISE_SPEED := 40.0
const BOOST_CRUISE_SPEED := 54.0
const MAX_GRIND_SPEED := 58.0
var rails := Network.new()
var sparks := Sparks.new()
var active := false
var riding := false
var candidate := {}
var actor
var timer := 0.
var enabled := true
var age := 0.
var speed := 0.
var arc := 0.
var direction := 1
var span := -1
var points := PackedVector3Array()
var length := 0.
var visual_direction := Vector3.FORWARD
var along := Vector3.FORWARD
var entry := Vector3.ZERO
var incoming := Vector3.ZERO
var duration := 0.
var steer := 0.
var pose_weight := 0.
var throttle := 0.0
var _boost_held := false
var _spark_burst := false
var branch_turn := 0.0
var branch_time := 0.0
var at_terminal := false
var terminal_exit_speed := 0.0
var cooldown := 0.
var branches := 0
var handed := 1.
var contacts := PackedVector3Array()
var travel := 0.
var reel: WebRig3D
var _warming := false

func setup(player):
	actor = player
	top_level=true
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform=Transform3D.IDENTITY
	add_child(rails)
	rails.street = player.street
	enabled = player.street.city_art != null
	if enabled: rails.setup(player.street.full_city)
	add_child(sparks)
	reel = player.make_strand(player.web.display_material)
	reel.set_physics_process(false)
	reset()

func reset():
	active=false
	riding=false
	reel.clear_visual()
	pose_weight=0.
	contacts.clear()
	span=-1
	branches=0
	throttle=0.
	_boost_held = false
	_spark_burst = false
	branch_turn=0.
	branch_time=0.
	at_terminal=false
	terminal_exit_speed = 0.0
	candidate={}
	timer=0.
	cooldown=0.
	sparks.clear()

func prompt_point() -> Vector3:
	if not enabled or active or cooldown > 0.0 or candidate.is_empty():
		return Vector3.INF
	if rails.spans[candidate.index][1]==3:return Vector3.INF
	return Vector3(candidate.point) - HEIGHT

func seek(explicit_grind:=false):
	candidate={}
	var pos:Vector3=actor.global_position
	var cam:Camera3D=actor.camera
	var eye:=cam.global_position
	var sight:=-cam.global_basis.z
	var screen := cam.get_viewport().get_visible_rect().size
	var ranks: Array=[]
	for i:int in rails.nearby(pos):
		var path:PackedVector3Array=rails.spans[i][0]
		if rails.spans[i][1]==3 and (not explicit_grind or pos.y<path[0].y-.55):continue
		if path[path.size()/2].distance_squared_to(pos)>126.*126.:continue
		var score:=INF
		var index:=-1
		for j in range(1,path.size()-1):
			var p:=path[j]+HEIGHT
			var dist:=pos.distance_to(p)
			if dist>REACH:continue
			var offset:=p-eye
			var angle:=1.-offset.normalized().dot(sight)
			if angle>AIM_CONE or (dist>5. and (p-pos).dot(sight)<.5):continue
			var cost:=angle+.039*dist/REACH-.031*(1.-smoothstep(2.,7.,dist))
			if cost<score:
				score=cost
				index=j
		if index>=0:ranks.append([score,i,index])
	ranks.sort()
	for pick in ranks.slice(0,8):
		var path:PackedVector3Array=rails.spans[pick[1]][0]
		var j:int=pick[2]
		var p:=path[j]+HEIGHT
		if not TARGET_AREA.has_point(cam.unproject_position(p) / screen):continue
		if not actor.street.hit(eye,p+UP*.11).is_empty():continue
		if actor.test_move(actor.global_transform,p-pos):continue
		var dir:=(path[j+1]-path[j-1]).normalized()
		if rails.nyc_edges and not rails.exposed(p,dir):continue
		var heading:Vector3=actor.look
		if actor.velocity.length()>7.:
			heading=actor.velocity.normalized()+heading*.39
		var sign_dir:=1 if dir.dot(heading)>=0. else -1
		var remain:=p.distance_to(path[-1 if sign_dir>0 else 0])
		if rails.spans[pick[1]][1]!=3 and remain<3. and rails.nodes[path[-1 if sign_dir>0 else 0]].size()==1:continue
		candidate={"point":p,"index":pick[1],"step":j,"dir":sign_dir}
		return

func set_span(index:int,way:int):
	span=index
	direction=way
	points=rails.spans[span][0]
	length=0.
	for i in range(1,points.size()):length+=points[i].distance_to(points[i-1])

func begin(boost: bool):
	set_span(candidate.index,candidate.dir)
	arc=0.
	for i in range(1,candidate.step+1):arc+=points[i].distance_to(points[i-1])
	entry=actor.global_position
	incoming=actor.velocity
	along=(points[candidate.step+1]-points[candidate.step-1]).normalized()*direction
	speed=maxf(14.,incoming.length())
	var dist:=entry.distance_to(candidate.point)
	var reel_speed := minf(90.0, 33.0 + speed * .58 + (14.0 if boost else 0.0))
	duration = clampf(dist / reel_speed, .095, 1.23)
	actor._rail_depart()
	actor.hero.web_left=false
	visual_direction=along
	actor.grounded=false
	actor._air_from_swing=false
	actor._airtime=0.
	actor._air_jump_available=true
	actor._move_intent=Vector3.ZERO
	actor.aim_pick={}
	actor.hero.play_motion(actor.web_moves.reel_motion(dist,smoothstep(4.,60.,speed)),1.,true)
	actor.phase="Rail catch"
	handed=1. if (actor.camera.global_basis.x.dot(along)>=0.) else -1.
	active=true
	riding=false
	branches=0
	steer=0.
	throttle = float(boost)
	_boost_held = boost
	_spark_burst = false
	branch_turn = 0.0
	branch_time = 0.0
	at_terminal = false
	terminal_exit_speed = 0.0
	travel=0.
	age=0.
	pose_weight=0.

func contact(dt:float)->bool:
	var pos:Vector3=actor.position
	var v:Vector3=actor.velocity
	var flat:=v.slide(UP)
	if pos.y<4.9 or flat.length()<1.85 or v.y>1. or not actor.anchor.is_empty():return false
	for i in rails.nearby(pos):
		var path:PackedVector3Array=rails.spans[i][0]
		if absf(pos.y-path[0].y)>absf(path[-1].y-path[0].y)+3.+absf(v.y*dt):continue
		var coarse:=Geometry3D.get_closest_point_to_segment(pos,path[0],path[-1])
		if coarse.distance_squared_to(pos)>64.:continue
		var nearest:=INF
		var run:=0.
		var offset:=0.
		var q:=Vector3.ZERO
		var axis:=Vector3.ZERO
		var step_index:=1
		for k in range(1,path.size()):
			var point:=Geometry3D.get_closest_point_to_segment(pos-HEIGHT,path[k-1],path[k])
			var d:=point.distance_squared_to(pos-HEIGHT)
			if d<nearest:
				nearest=d
				offset=run+path[k-1].distance_to(point)
				q=point+HEIGHT
				axis=(path[k]-path[k-1]).normalized()
				step_index=mini(k,path.size()-2)
			run+=path[k-1].distance_to(path[k])
		var y:=pos.y-q.y
		if y<-.12 or y>maxf(.17,-v.y*dt+.08):continue
		if absf(flat.normalized().dot(axis))<.86:continue
		if (q-pos).slide(UP).length_squared()>.21:continue
		var way:=1 if flat.dot(axis)>0. else -1
		if rails.spans[i][1]!=3 and q.distance_to(path[-1 if way>0 else 0])<2.5:continue
		if not rails.exposed(q,axis) or actor.test_move(actor.global_transform,q-pos):continue
		candidate={"point":q,"index":i,"dir":way,"step":step_index}
		begin(false)
		arc=offset
		along=axis*way
		actor.position=q
		riding=true
		actor.phase="Grinding"
		actor.cue.emit("skim",.6)
		return true
	return false

func step(dt:float, controls:Dictionary) -> bool:
	if not enabled:return false
	var press:bool=controls.get("grind",false)
	var held:bool=controls.get("swing",false)
	var jump:bool=controls.get("jump",false)
	var boost: bool = controls.get("sprint", false)
	var move:Vector2=controls.get("move",Vector2.ZERO)
	cooldown=maxf(0.,cooldown-dt)
	if not active:
		if rails.nyc_edges and not press and not held and not jump and cooldown<=0. and not controls.get("dive",false) and contact(dt):return true
		timer-=dt
		if (rails.nyc_edges or not (press and controls.get("guided",false))) and (timer<=0. or press):
			seek(press and not controls.get("context",false) and not controls.get("guided",false))
			timer=.075
		if not press or cooldown>0. or candidate.is_empty():return false
		begin(boost)
		press=false
		jump=false
	steer=lerpf(steer,move.x,1.-exp(-15.*dt))
	throttle = move_toward(throttle, float(boost), dt * 4.0)
	if riding and boost and not _boost_held:
		_spark_burst = true
	_boost_held = boost
	branch_time = maxf(0.0, branch_time - dt)
	if absf(move.x) > .16:
		branch_turn = move.x
		branch_time = .28
	age+=dt
	if jump or press:
		leave(move.x,true)
		actor._swing_consumed = held
		return true
	if not riding:
		var t:=minf(1.,age/duration)
		var end:Vector3=candidate.point
		var delta:=end-entry
		var near:=entry+incoming.limit_length(delta.length()/duration)*duration/3.
		if near.y<entry.y and end.y>=entry.y:near.y=maxf(near.y,entry.y-minf(.25*actor._floor_distance,1.5))
		var far:=end-along*minf(delta.length()*.44,(speed+minf(13.,delta.length()*.38))*duration/3.)
		var to:=entry.bezier_interpolate(near,far,end,t)
		if actor.test_move(actor.global_transform,to-actor.global_position):
			leave(0.,false)
			return true
		actor.velocity=((to-actor.global_position)/dt).limit_length(actor.Arc.MAX_SPEED)
		actor.global_position=to
		if t<1.:return true
		riding=true
		age=0.
		var carry := smoothstep(4.0, 79.0, incoming.length())
		var catch_speed := lerpf(14.0, 42.0, carry) + minf(10.0, delta.length() * .31)
		var catch_boost := throttle * lerpf(11.0, 7.0, carry)
		speed = minf(MAX_GRIND_SPEED, catch_speed + catch_boost)
		_spark_burst = boost
		actor.velocity=along*speed
		actor.hero.play_motion("jump_charge",0.,true)
		actor.phase="Grinding"
		reel.clear_visual()
		return true
	if actor.hero.current!="jump_charge":actor.hero.play_motion("jump_charge",0.,true)
	var cruise := lerpf(CRUISE_SPEED, BOOST_CRUISE_SPEED, throttle)
	var drive := (lerpf(7.0, 26.0, throttle) + 5.0 * maxf(0.0, -move.y)) * (1.0 - smoothstep(cruise - 14.0, cruise, speed))
	# A fast catch can carry more than cruising speed for a beat. Ease off
	# that excess gradually, including when Shift is released mid-grind.
	var drag := 26.0 * smoothstep(0.0, 14.0, speed - cruise)
	if not at_terminal:
		speed = clampf(speed + dt * (drive - drag - 14.0 * along.y - 25.0 * maxf(0.0, move.y)), 9.0, MAX_GRIND_SPEED)
	var distance:=speed*dt
	while distance>.0001:
		var left:=length-arc if direction>0 else arc
		var advance:=minf(distance,minf(.85,maxf(0.,left)))
		var next_arc := arc + direction * advance
		var next:=sample(next_arc)+HEIGHT
		if actor.test_move(actor.global_transform,next-actor.global_position):
			leave(move.x,false)
			return true
		arc = next_arc
		distance -= advance
		travel += advance
		actor.global_position=next
		along=(sample(arc+.56)-sample(arc-.56)).normalized()*direction
		if left<=advance+.0001:
			if not connect_next(branch_turn if branch_time > 0.0 else 0.0):
				leave(move.x,false)
				return true
			branch_time = 0.0
	actor.velocity=along*speed
	actor.peak=maxf(actor.peak,speed)
	actor._airtime=0.
	actor._air_jump_available=true
	return true

func sample(at:float)->Vector3:
	if at<=0.:return points[0]
	if at>=length:return points[-1]
	for i in range(1,points.size()):
		var size:=points[i].distance_to(points[i-1])
		if at<=size:return points[i-1].lerp(points[i],at/size)
		at-=size
	return points[-1]

func connect_next(turn:float)->bool:
	if rails.spans[span][1]==3:return false
	var end:=points[-1 if direction>0 else 0]
	var on_roof: bool = rails.spans[span][1] == 2
	var best := -INF
	var chosen:=-1
	var way:=1
	var desired:=along.rotated(UP,-turn*1.14)
	for i:int in rails.nodes[end]:
		if i==span:continue
		var path:PackedVector3Array=rails.spans[i][0]
		var step_dir:=1 if path[0]==end else -1
		var next:=((path[1] if step_dir==1 else path[-2])-end).normalized()
		var score:=next.dot(desired)
		# On the elevated circuit, reserve descents for a deliberate turn.
		if on_roof and rails.spans[i][1] != 2 and (absf(turn) < .42 or score < .45):
			continue
		if next.dot(along) < -.18:
			score -= .6
		if score>best:
			best=score
			chosen=i
			way=step_dir
	if chosen<0:return false
	set_span(chosen,way)
	arc=0. if way==1 else length
	along = (points[1] - points[0]).normalized() if way == 1 else (points[-2] - points[-1]).normalized()
	branches+=1
	return true

func leave(turn:float,boost:bool):
	var side:=along.cross(UP).normalized()
	var heading:=along.slide(UP).normalized()
	var pace := maxf(speed, terminal_exit_speed) if riding else maxf(10.0, incoming.length())
	var up:=(17.5 if boost else 12.)+minf(9.,pace*.17)+maxf(0.,along.y)*pace*.4
	var exit:=heading*(pace+(5. if boost else 2.))+side*turn*(11.+.35*pace)+UP*up
	actor.velocity=safe_launch(exit.limit_length(actor.Arc.MAX_SPEED),turn)
	actor.clear_flight()
	actor._air_from_swing=false
	actor._takeoff_time = 0.0
	actor._air_from_rail = true
	actor._airtime=0.
	actor._air_jump_available=true
	actor._swing_consumed=false
	actor._reattach=.045
	actor.phase="Rail launch"
	actor.hero.play_motion("fall", 1.0, true, actor.hero.active_fall_source())
	detach_from_rail()

func detach_from_rail() -> void:
	active=false
	riding=false
	candidate={}
	timer=0.
	cooldown=.16
	_spark_burst = false
	reel.clear_visual()

# Check the requested trajectory against the live city too. A clear endpoint
# may face a distant tower at express speed, or the player may steer at a wall.
func safe_launch(requested:Vector3,turn:float)->Vector3:
	var time:=clampf(38./requested.length(),.42,.78)
	if actor._air_path_clear(requested,time):return requested
	var sign_turn:=1. if turn>=0. else -1.
	var flat:=requested.slide(UP)
	for angle:float in [.24,-.24,.49,-.49,.81,-.81]:
		var v:=flat.rotated(UP,-angle*sign_turn)+UP*requested.y
		if actor._air_path_clear(v,time):return v
	# In a narrow canyon trade horizontal speed for height.
	for scale:float in [.82,.55,.3,.12,0.]:
		var v:=along.slide(UP).normalized()*flat.length()*scale
		v.y=minf(36.,sqrt(maxf(0.,requested.length_squared()-v.length_squared())))
		if actor._air_path_clear(v,time):return v
	return UP*10.

func render(dt:float):
	rails.refresh(actor.global_position)
	if _warming:
		return
	if not active:
		sparks.update(dt)
		return
	var hero=actor.hero
	if not riding:
		var t:=minf(1.,age/duration)
		var pin:Vector3=candidate.point
		hero.shape_point_reel(minf(.97,t),false,(pin-entry).normalized().y)
		var start:Vector3=hero.hand_position()
		var end:=start.lerp(pin,smoothstep(0.,.24,t))
		if start.distance_squared_to(end) > .03 ** 2 and t < .96:
			reel.prepare_surface(start,end)
		else:
			reel.clear_visual()
		sparks.update(dt)
		return
	pose_weight=smoothstep(0.,clampf(.21-speed*.0014,.105,.20),age)
	var flow:=maxf(smoothstep(12.,MAX_GRIND_SPEED,speed), throttle * .74)
	var beat:=sin(travel*.36)
	var lean:=steer*.20+.045*sin(travel*.22)
	visual_direction=visual_direction.slerp(along,1.-exp(-32.*dt)).normalized()
	var slope:=asin(clampf(visual_direction.y,-.8,.8))
	var yaw:=atan2(visual_direction.x,visual_direction.z)
	hero.rotation.y=lerp_angle(hero.rotation.y,yaw,pose_weight)
	hero.rotation.x=lerpf(hero.rotation.x,-slope,pose_weight)
	hero.rotation.z*=1.-pose_weight
	pose(hero,flow,beat,lean)
	if speed > 1.0 and (pose_weight > .6 or _spark_burst):
		var rail_contact := sample(arc) + HEIGHT
		var foot: Vector3 = contacts[1 if handed > 0.0 else 0] if pose_weight > .6 else rail_contact
		var row: Array = rails.spans[span]
		if rails.live_profiles and row.size()>5:
			sparks.surface(row[5] >= 72, rails.art.impact_color(row, span, arc / length))
		if not sparks.leafy:
			foot.y = maxf(foot.y, rail_contact.y + .12)
		sparks.update(dt, foot, along, speed, _boost_held, _spark_burst)
		_spark_burst = false
	else:sparks.update(dt)

func warm_web_effects(eye: Transform3D) -> void:
	if not enabled:
		return
	_warming = true
	var sample := eye * Vector3(.12, -.35, -2.4)
	reel.prepare_surface(sample, eye * Vector3(-.13, .27, -2.7))
	sparks.flash.position = sample
	sparks.flash.show()
	sparks.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY.scaled(Vector3(.02, .1, .02)), sample))
	sparks.multimesh.set_instance_color(0, Color.WHITE)
	sparks.multimesh.visible_instance_count = 1
	sparks.debris.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * .1), sample))
	sparks.debris.multimesh.set_instance_color(0, Color.WHITE)
	sparks.debris.multimesh.visible_instance_count = 1

func clear_web_warmup() -> void:
	if not _warming:
		return
	reel.clear_visual()
	sparks.clear()
	_warming = false

func pose(h,flow:float,beat:float,lean:float):
	var w:=pose_weight
	var rig:Skeleton3D=h.rig
	var hip:int=h.hips
	var size:=rig.get_bone_global_rest(hip).origin.y
	var height:=size*(.720-.143*flow+.033*beat-.088*exp(-age*6.))
	var root:=Vector3(lean*.43,height,-.030)
	rig.set_bone_pose_position(hip,rig.get_bone_pose_position(hip).lerp(root,w))
	rig.set_bone_pose_rotation(hip,rig.get_bone_pose_rotation(hip).slerp(
		Quaternion(UP,-handed*1.04)*h.neutral_rotation(hip),w))
	h.rotate_joint(h.bone("Spine1"),UP,handed*.22*w)
	h.rotate_joint(h.bone("Spine"),Vector3.RIGHT,(.26+.27*flow+.06*beat)*w)
	h.rotate_joint(h.bone("Spine2"),Vector3.BACK,handed*(.235+.10*flow)*w)
	h.rotate_joint(h.bone("Head"),Vector3.RIGHT,-(.15+.27*flow)*w)
	h.rotate_joint(h.bone("Spine2"),Vector3.BACK,(-lean+.052*beat)*w)
	h.rotate_joint(h.bone("Head"),UP,handed*.75*w)
	contacts.clear()
	for left in [true,false]:
		var side:float=1. if left else -1.
		var front:=side*handed
		var prefix:String="Left" if left else "Right"
		var upper:int=h.bone(prefix+"UpLeg")
		var lower:int=h.bone(prefix+"Leg")
		var foot:int=h.bone(prefix+"Foot")
		var a:=rig.get_bone_global_pose(upper).origin
		var b:=rig.get_bone_global_pose(lower).origin
		var c:=rig.get_bone_global_pose(foot).origin
		var l1:=a.distance_to(b)
		var l2:=b.distance_to(c)
		var fwd:=Vector3(-handed*(.65-.18*front),0.,.71+.24*front).normalized()
		var sole:=Vector3(0.,0.,front*size*(.275+.065*flow))
		var goal:=sole+UP*size*.092-fwd*.043
		var axis:=(goal-a).normalized()
		var dist:=clampf(a.distance_to(goal),absf(l1-l2)+.005,l1+l2-.003)
		var run:=(l1*l1-l2*l2+dist*dist)/(2.*dist)
		var bend:=(fwd+Vector3.RIGHT*side*.24).slide(axis).normalized()
		var knee:=a+axis*run+bend*sqrt(maxf(0.,l1*l1-run*run))
		h.aim_leg(left,knee-a,goal-knee,w)
		var foot_basis:=rig.get_bone_global_rest(foot).basis.orthonormalized()
		if not h.motion_neutral.is_empty():foot_basis=Basis(h.motion_neutral[foot])
		var planted:=Basis(UP,atan2(fwd.x,fwd.z))*foot_basis
		var local:=rig.get_bone_global_pose(lower).basis.orthonormalized().transposed()*planted
		rig.set_bone_pose_rotation(foot,rig.get_bone_pose_rotation(foot).slerp(local.get_rotation_quaternion(),w))
		contacts.append(rig.to_global(rig.get_bone_global_pose(foot).origin+fwd*.043-UP*size*.092))
		var arm:int=h.bone(prefix+"Arm")
		var elbow:int=h.bone(prefix+"ForeArm")
		var wrist:int=h.bone(prefix+"Hand")
		var balance:=side*(lean*1.9+.17*beat)+.10*sin(travel*.21+side)
		h.aim_joint(arm,h.limb_direction(arm,elbow),Vector3(side*.48,-.49+balance-.18*front,front*.82-.19*flow),w*.94)
		h.aim_joint(elbow,h.limb_direction(elbow,wrist),Vector3(side*.29-handed*.29,-.44+balance+.26*flow+.31*front,front*.68-.31*flow),w*.91)
