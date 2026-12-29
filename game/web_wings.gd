extends Node3D
const FABRIC=preload("res://web_wings.gdshader")
const UP=Vector3.UP
# Suit catalog order. Lace, conductive, segmented foil, symbiote, printed panels.
const CUT=[4,0,1,1,0,4,0,0,2,0,0,2,0,0,4,4,4,3,0,0,3,3,3,2,2,4,2]
const TRIM=["fc519e","d51a36","ff2234","26dcfc","ef2630","385697","e62822","f63042","f9bf4a","bc091f","de1825","ffd16c","ee1243","b3122b","43c5ee","152e8b","282367","929ebc","262638","e83619","916fde","a0afdd","673595","ffc84a","ffbb43","eb1422","80edff"]
const BASE=["fffaff","e3f6ff","fff1d8","2e3051","cbebff","efe4ce","d9edff","fbfbff","951531","81899e","d4dbe9","221c23","bddeff","dbeaff","9c1535","fb4354","d61c31","090818","ffffff","bdd8ff","130c29","060a17","0d061e","9d1722","111932","eafaff","203146"]
const FLIGHT_LIMIT:=148.
const OPEN_TIME := .64
const CLOSE_TIME := .48
var motion := "soar"
var caption := "Web wings"
var folding := false
var pullout := 0.
var pitch_lag := 0.
var style=preload("res://flight_style.gd").new()
var extension:=0.
var braking:=0.
var push_forward:=0.
var launch:=0.
var boost_cooldown:=0.
var boost_ready:=true
var surge:=0.
enum Entry { OPEN, GAINER, PIKE, BARREL }
var entry:=Entry.OPEN
var entry_side:=1.
var entry_duration:=.6
var fold_span:=1.
var sprinting:=false

func choose_entry(p,c:Dictionary):
	var v:Vector3=p.velocity
	var pace:=v.length()
	var stick:Vector2=c.get("move",Vector2.ZERO)
	var side:=clampf(stick.x-p._aim_rotation*.45,-1.,1.)
	entry=Entry.OPEN
	if not boost_ready or pace<28. or p._floor_distance<maxf(7.,-v.y*.45+4.):return
	entry_duration=lerpf(.66,.49,smoothstep(30.,86.,pace))
	entry_side=signf(side) if absf(side)>.08 else 1.
	if absf(side)>.36:
		entry=Entry.BARREL
	elif v.y< -12. or p.pitch>.36 or (pace>65. and v.y<7.):
		entry=Entry.PIKE
	else:
		entry=Entry.GAINER

func entry_phase()->float:
	return minf(1.,launch/entry_duration) if entry!=Entry.OPEN and active else 1.

enum Move { NONE, ROLL, CORKSCREW, REVERSAL, DIVE, TWIST, PULLUP }
var maneuver := Move.NONE
var speed_line := 0.
var duration_move := 1.
var reverse_window := 0.
var descent_window := 0.
var settle := 0.
var flip:=1.
var dive_ready:=false
var draft_pitch:=0.
var yaw_rate:=0.
var turn_lag:=0.
var tip_axes:=[Vector3.ZERO,Vector3.ZERO]
var air_load:=0.
var leg_lag:=0.
var active:=false
var amount:=0.
var armed:=0.
var queued:=false
var bank:=0.
var spin_time:=1.
var spin_sign:=0.
var latched:=0.
var carve_time:=0.
var pitch_pose:=0.
var thermal:=0.
var thermal_age:=2.
var roll_angle:=0.
var phase:=0.
var suit:=-1
var panels:Array[MeshInstance3D]=[]

# Accumulate actual camera travel so a flick and a smooth sweep work
# independently of mouse polling rate. Positive means screen right.
var sweep_angle:=0.
var sweep_idle:=0.
var sweep_latch:=0.
var queued_side:=0.
var queue_time:=0.

func clear_thermal() -> void:
	thermal = 0.
	thermal_age = 2.
	draft_pitch = 0.
	if caption == "Updraft": caption = "Web wings"

func clear_turn():
	sweep_angle=0.
	sweep_idle=0.
	sweep_latch=0.
	queued_side=0.
	queue_time=0.

func camera_turn(delta:float,dt:float)->float:
	queue_time=maxf(0.,queue_time-dt)
	if queue_time<=0.:queued_side=0.
	sweep_idle+=dt
	if absf(delta)>.025*dt:
		if delta*sweep_angle<0. and absf(delta)>.12*dt:
			sweep_angle=0.
		sweep_idle=0.
	sweep_angle=sweep_angle*exp(-dt*3.2)+delta
	if sweep_idle>.14:
		sweep_latch=0.
		sweep_angle=0.
	var direction:=signf(sweep_angle)
	if absf(sweep_angle)>=.20 and direction!=sweep_latch:
		sweep_latch=direction
		queued_side=direction
		# One pending turn, replaced by the newest deliberate sweep.
		queue_time=.46+maxf(0.,.58-launch)+duration_move*(1.-minf(spin_time,flip))
		if maneuver!=Move.NONE and direction*spin_sign<0.:
			reverse_window=queue_time
	return direction*smoothstep(.008,.23,absf(sweep_angle))

func reset_moves():
	clear_turn()
	style.clear()
	extension=0.
	braking=0.
	push_forward=0.
	maneuver=Move.NONE
	speed_line=0.
	reverse_window=0.
	descent_window=0.
	settle=0.
	latched=0.
	carve_time=0.

func reset():
	entry=Entry.OPEN
	sprinting=false
	boost_cooldown=0.
	boost_ready=true
	surge=0.
	reset_moves()
	draft_pitch=0.
	motion = "soar"
	folding = false
	pullout = 0.
	pitch_lag = 0.
	phase = 0.
	flip=1.
	dive_ready=false
	yaw_rate=0.
	turn_lag=0.
	tip_axes.fill(Vector3.ZERO)
	launch=0.
	air_load=0.
	leg_lag=0.
	active=false
	queued=false
	armed=0.
	amount=0.
	bank=0.
	spin_time=1.
	spin_sign=0.
	latched=0.
	carve_time=0.
	pitch_pose=0.
	thermal=0.
	thermal_age=2.
	roll_angle=0.
	hide()

func input_step(p,dt:float,c:Dictionary,held:bool,look_delta:=0.)->bool:
	boost_cooldown=0. if p.grounded else maxf(0.,boost_cooldown-dt)
	armed=maxf(0.,armed-dt)
	var blocked:bool=p.grounded or p.preview_mode or p.wall_run.active or p.access.active() or p.grind.active or p.thread_gap.active or p.web_moves.pulling() or p.web_moves.zipping() or not p.anchor.is_empty() or p.sling.active or p.flow.hanging
	var cancel:bool=blocked or held or c.get("context",false) or c.get("zip",false) or c.get("point_launch",false) or c.get("trick",false) or c.get("grind",false) or c.get("thread_gap",false)
	if cancel:
		folding=false
		active=false
		armed=0.
		queued=false
	var consumed:=false
	if not cancel and not p.ui_pointer and c.get("jump",false) and p._coyote<=0.:
		if active or queued:
			fold_span=smoothstep(.62,1.,entry_phase())
			folding=active
			active=false
			queued=false
			consumed=true
		elif armed>0.:
			queued=true
			armed=0.
			consumed=true
		elif p.dash_ready or p._free_airborne():
			armed=.55
	# The vault can finish delivering thrust during the opening pose.
	if queued:
		boost_ready=boost_cooldown<=0.
		draft_pitch=0.
		choose_entry(p,c)
		if entry==Entry.BARREL:latched=entry_side
		if boost_ready:boost_cooldown=1.65
		reset_moves()
		dive_ready=false
		flip=1.
		yaw_rate=0.
		tip_axes.fill(Vector3.ZERO)
		queued=false
		active=true
		folding=false
		pitch_pose=0.
		pitch_lag=0.
		pullout=0.
		thermal=0.
		thermal_age=2.
		spin_time=1.
		spin_sign=0.
		air_load=0.
		leg_lag=0.
		motion="rise_tuck"
		launch=0.
		p.clear_flight()
		p._air_from_swing=false
		p._air_flip_time=0.
		p._takeoff_time=0.
		p._jump_buffer=0.
		if p.flair.move>=0:p.flair.stop()
	if not active:surge=0.
	if active and p.velocity.y<0. and p._floor_distance<.86:active=false
	# The flight controls respond immediately. The cloth follows the arms.
	var duration := OPEN_TIME if active else (CLOSE_TIME if folding else .24)
	amount=move_toward(amount,float(active),dt/duration)
	if amount<=0.:folding=false
	var input:Vector2=c.get("move",Vector2.ZERO)
	var turn:=0.
	if active and absf(input.x)<.1:
		var sweep:=camera_turn(look_delta,dt)
		turn=clampf(-p._aim_rotation*.42,-1.,1.)
		if absf(sweep)>absf(turn):turn=sweep
		if queued_side!=0.:turn=queued_side
	else:
		clear_turn()
		if active:turn=clampf(p._air_steer-p._aim_rotation*.28,-1.,1.)
	bank=lerpf(bank,turn,1.-exp(-dt*10.))
	turn_lag=lerpf(turn_lag,bank,1.-exp(-dt*4.6))
	# A sustained hard steer commits once. Reversing direction arms the opposite roll.
	if not active:
		spin_time=minf(1.,spin_time+dt/.52) if folding else 1.
		flip=minf(1.,flip+dt/.72) if folding else 1.
		latched=0.
		carve_time=0.
		return consumed
	sprinting=c.get("sprint",false)
	push_forward=lerpf(push_forward,maxf(0.,-input.y),1.-exp(-dt*8.))
	braking=lerpf(braking,smoothstep(.26,.93,input.y),1.-exp(-dt*8.))
	advance_moves(p,dt,turn,input.x)
	var available:=maneuver==Move.NONE and launch>.50 and entry_phase()>=1.
	extension=move_toward(extension,float(available),dt*(4. if available else 12.))
	if available:
		var steering:=clampf(turn-yaw_rate*.20,-1.,1.)
		style.advance(p,self,dt,steering,braking>.34)
	elif extension<=0. and style.path>=0:
		style.clear()
	return consumed

func advance_moves(p,dt:float,turn:float,lateral:float):
	var v:Vector3=p.velocity
	var speed:=v.length()
	var tight:=smoothstep(102.,139.,speed)*(1.-smoothstep(.08,.6,absf(bank)))*(1.-maxf(0.,pitch_pose))
	speed_line=lerpf(speed_line,tight,1.-exp(-dt*6.))
	# A committed rotation owns one clock. Buffer the exit direction,
	# never queue a second move just because a key remains held.
	settle=maxf(0.,settle-dt)
	reverse_window=maxf(0.,reverse_window-dt)
	descent_window=maxf(0.,descent_window-dt)
	if absf(turn_lag)>.36 and turn*turn_lag<-.10:reverse_window=.44
	if v.y < -23. and p.pitch>.32:descent_window=.42
	if absf(turn)<.32 and entry_phase()>=1.:latched=0.
	if p.pitch<.26 and launch>.38:dive_ready=true
	if maneuver!=Move.NONE:
		spin_time=minf(1.,spin_time+dt/duration_move)
		flip=minf(1.,flip+dt/duration_move)
		if spin_time>=1. and flip>=1.:
			maneuver=Move.NONE
			settle=.13
		return
	if launch<.58 or entry_phase()<1. or settle>0. or p.flow.lift>.15 or p._floor_distance<3. or speed<22.:
		carve_time=0.
		return
	var hard:=absf(turn)>.77 and (queued_side!=0. or signf(turn)!=latched)
	carve_time=carve_time+dt if hard else 0.
	var vertical:=false
	if descent_window>0. and p.pitch<-.68 and speed>46.:
		maneuver=Move.PULLUP
		vertical=true
	elif dive_ready and draft_pitch==0. and p.pitch>.64:
		# A diagonal dive can begin before steering inertia changes the heading.
		if absf(lateral)>.34:turn=lateral
		maneuver=Move.TWIST if speed>44. and absf(turn)>.34 else Move.DIVE
		vertical=true
	elif hard and reverse_window>0. and speed>32.:
		maneuver=Move.REVERSAL
	elif (queued_side!=0. or carve_time>.20) and speed>29.:
		# Mouse flicks commit immediately. Held steering has already accelerated
		# for a fifth of a second by the time its carve resolves.
		var screw_speed:=67. if queued_side!=0. else 83.
		maneuver=Move.CORKSCREW if speed>screw_speed else Move.ROLL
	else:
		return
	if vertical:
		dive_ready=false
		descent_window=0.
		var clearance:=maxf(14.,-v.y*.9+7.)
		if not p.street.hit(p.global_position,p.global_position-UP*clearance).is_empty():
			maneuver=Move.NONE
			return
		flip=0.
	else:
		spin_time=0.
	spin_sign=signf(turn) if absf(turn)>.05 else 1.
	latched=signf(turn)
	queued_side=0.
	queue_time=0.
	reverse_window=0.
	carve_time=0.
	duration_move=lerpf(1.08,.76,smoothstep(26.,78.,speed)) if vertical else lerpf(.87,.61,smoothstep(30.,75.,speed))
	if maneuver==Move.REVERSAL:duration_move=.72

func sample_phase()->float:
	if entry_phase()<1.:return lerpf(.06,.95,entry_phase())
	if not active or maneuver==Move.NONE:return -1.
	return lerpf(.08,.92,minf(flip,spin_time))

func select_motion() -> void:
	# Separate enter and leave thresholds keep small camera corrections
	# from restarting a take on consecutive frames.
	if folding:
		motion="dive_recover"
		caption="Wing fold"
	elif entry_phase()<1.:
		match entry:
			Entry.GAINER:
				motion="air_flip_tuck"
				caption="Wing gainer"
			Entry.PIKE:
				motion="front_tuck"
				caption="Wing pike"
			Entry.BARREL:
				motion="corkscrew_mirror" if entry_side>0. else "corkscrew"
				caption="Wing barrel"
	elif launch<.17:
		motion="rise_tuck"
		caption="Wing gather"
	elif maneuver==Move.REVERSAL:
		motion="side_flip_mirror" if spin_sign>0. else "side_flip"
		caption="Switchback"
	elif maneuver==Move.CORKSCREW:
		motion="corkscrew_mirror" if spin_sign>0. else "corkscrew"
		caption="Corkscrew"
	elif maneuver==Move.PULLUP:
		motion="air_flip_tuck"
		caption="Pull-up backflip"
	elif maneuver==Move.TWIST:
		motion="front_twist"
		caption="Twisting dive"
	elif maneuver==Move.DIVE:
		motion="front_tuck"
		caption="Dive flip"
	elif maneuver==Move.ROLL:
		motion="aerial_evade_mirror" if spin_sign>0. else "aerial_evade"
		caption="Wing roll"
	elif launch<.60:
		motion="rise_open"
		caption="Wing deploy"
	elif thermal>.12:
		motion="rise_open"
		caption="Updraft"
	elif pullout>.16:
		motion="dive_recover"
		caption="Pull up"
	elif braking>.34:
		motion="rise_open"
		caption="Air brake"
	elif pitch_pose<(-.18 if caption=="Wing dive" else -.30):
		motion="dive_track"
		caption="Wing dive"
	elif speed_line>(.40 if caption=="Speed tuck" else .65):
		motion="dive_track"
		caption="Speed tuck"
	elif pitch_pose>(.16 if caption=="Wing climb" else .32):
		motion="rise_reach"
		caption="Wing climb"
	elif absf(bank)>(.22 if caption=="Wing carve" else .43):
		motion="rise_bound"
		caption="Wing carve"
	else:
		motion="soar"
		caption="Web wings"

func fly(p,dt:float):
	var v:Vector3=p.velocity
	var flat:=v.slide(UP)
	var speed:=flat.length()
	var heading:Vector3=flat/speed if speed>.2 else p.look
	var target:Vector3=p.look.rotated(UP,-p._air_steer*1.05)
	var turn:=heading.signed_angle_to(target,UP)
	var rate:=lerpf(3.95,2.95,smoothstep(20.,115.,speed))+.68*sin(PI*spin_time)
	# Roll into the turn before the flight path catches up, with faster countersteer.
	if maneuver==Move.REVERSAL:rate+=1.65*sin(PI*spin_time)
	var command:=clampf(turn*9.,-rate,rate)
	yaw_rate=lerpf(yaw_rate,command,1.-exp(-dt*(26. if command*yaw_rate<=0. else 17.)))
	# Stop on the selected heading even when mouse input ends abruptly.
	var step_angle:=yaw_rate*dt
	if step_angle*turn>=0. and absf(step_angle)>=absf(turn):
		heading=target
		yaw_rate=0.
	else:
		heading=heading.rotated(UP,step_angle)
	# Aim is animation intent even when a stall or dive delays the trajectory.
	var draft:float=p.flow.draft_weight()
	# Looking down to line up a vent must not restart a dive on exit.
	if draft_pitch>0. and (p.pitch<.22 or p.pitch>draft_pitch+.12):draft_pitch=0.
	var dive:=smoothstep(.22,.80,p.pitch)*(1.-draft) if draft_pitch==0. else 0.
	var climb:=smoothstep(.09,.46,-p.pitch)
	var pressure:=smoothstep(5.,19.,speed)
	pitch_pose=lerpf(pitch_pose,climb-dive,1.-exp(-dt*11.))
	pitch_lag=lerpf(pitch_lag,pitch_pose,1.-exp(-dt*3.2))
	var rebound:=smoothstep(.12,.53,pitch_pose-pitch_lag)*smoothstep(.05,.42,-pitch_lag)
	pullout=maxf(rebound,move_toward(pullout,0.,dt*1.9))

	thermal_age+=dt
	thermal=sin(PI*smoothstep(0.,.94,thermal_age))
	# At cruise the wings support the full weight. Level aim holds height.
	# Pulling out of a dive spends speed, but holding up keeps climbing.
	var pull:=climb*smoothstep(18.,46.,speed)*smoothstep(0.,18.,-v.y)
	var ascent:=climb*lerpf(12.,32.,smoothstep(18.,70.,speed))
	ascent+=climb*pullout*9.*smoothstep(42.,68.,speed)
	# Let the catch finish before level-flight trim damps the climb.
	var opening:=smoothstep(0.,.17,launch)
	var catch_time:=.10 if entry==Entry.OPEN else entry_duration*.61
	var impulse:=smoothstep(catch_time,catch_time+.29,launch+dt)-smoothstep(catch_time,catch_time+.29,launch)
	launch+=dt
	var load_factor:=pressure*(1.-dive)*(1.-braking) if boost_ready else 0.
	surge=smoothstep(0.,.24,launch-catch_time)*(1.-smoothstep(.32,.78,launch-catch_time))*load_factor
	var target_y:=maxf(ascent,30.*surge)-dive*lerpf(35.,57.,smoothstep(15.,70.,speed))
	target_y=maxf(target_y,p.flow.draft_rise*draft) if draft>0. else target_y
	var response:=lerpf(5.4,7.2,pull)
	var steering:=clampf((target_y-v.y)*response,-95.,96.+pull*48.+surge*40.)
	var kick:=impulse*load_factor*clampf(25.-v.y*.65,0.,40.)
	var vertical:float=v.y+(pressure*opening*(p.G+steering)-p.G)*dt+kick
	# Cruise assists slow entries. Above cruise, coast on carried speed.
	var cruise:=(122. if sprinting else 96.+16.*push_forward)-29.*climb
	var drive:=clampf((cruise-speed)*2.,0.,lerpf(10.,55.,pressure))*(1.-braking)*(1.-.78*climb)
	drive*=1.-dive*smoothstep(104.,122.,speed)
	var drag:=maxf(0.,speed-cruise)*(.085+climb*.48)
	var turn_load:=minf(1.,absf(yaw_rate)/rate)
	var accel:=drive-drag-speed*.066*turn_load*turn_load-climb*pressure*5.
	# Dive thrust tapers before terminal speed. Redirect some of the
	# downward kinetic energy into the exit instead of discarding it.
	accel+=dive*(11.+.29*maxf(0.,-v.y))*(1.-smoothstep(105.,123.,speed))
	var recovery:=maxf(0.,pow(minf(v.y,0.),2.)-pow(minf(vertical,0.),2.))
	var carry:=.90*recovery*pressure*(1.-braking)*(1.-smoothstep(126.,141.,speed))
	var lift_weight:=minf(1.,amount*OPEN_TIME/.364)
	# Spend horizontal speed on the pull-up. No free lift from cycling controls.
	if active:
		# Air brake trades pace for a short flare and falls away near stall.
		accel-=braking*minf(49.,speed*.89)
		vertical+=dt*braking*pressure*10.
	if maneuver==Move.PULLUP and active:
		var exchange:=sin(PI*flip)*minf(1.,speed/48.)
		vertical+=dt*19.*exchange
		accel-=14.*exchange
	if maneuver==Move.REVERSAL:accel-=8.*sin(PI*spin_time)
	var burst:=impulse*load_factor*clampf(119.-speed,0.,38.)
	var pace:=maxf(0.,speed+accel*dt*lift_weight+burst)
	p.velocity=(heading*sqrt(pace*pace+carry*lift_weight)+UP*vertical).limit_length(FLIGHT_LIMIT)

func prepare(camera:Camera3D):
	if not panels.is_empty():return
	build()
	if DisplayServer.get_name()=="headless":return
	if OS.has_feature("web") and camera.get_viewport() is SubViewport:
		# When the film has time left, use a covered draw after locker setup.
		var covered = JavaScriptBridge.eval("(()=>{const v=document.getElementById('freefall');return !!v && !v.paused && v.duration-v.currentTime>2})()")
		if covered:
			var host = get_tree().current_scene
			if host and "ready_for_play" in host:
				while not host.ready_for_play:
					await get_tree().process_frame
					if not is_instance_valid(camera) or not is_instance_valid(host):return
				var world := camera.get_viewport() as SubViewport
				if world.render_target_update_mode == SubViewport.UPDATE_DISABLED:
					world.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Defer until the city viewport can actually submit the materials.
	# A post-draw signal alone also fires while the subviewport is disabled.
	var view := camera.get_viewport()
	while view is SubViewport and view.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		await get_tree().process_frame
		if not is_instance_valid(camera):return
	var samples:Array[MeshInstance3D]=[]
	for shader in [FABRIC,preload("res://vent_air.gdshader"),preload("res://shaders/dash_light.gdshader")]:
		var warm:=MeshInstance3D.new()
		var mat:=ShaderMaterial.new()
		mat.shader=shader
		if shader==FABRIC:
			mat.set_shader_parameter("shoulder",Vector3.UP*.01)
			mat.set_shader_parameter("elbow",Vector3(.01,.01,0))
			mat.set_shader_parameter("cuff",Vector3(.02,.01,0))
			mat.set_shader_parameter("unfold",.025)
		if shader==FABRIC:
			warm.mesh=panels[0].mesh
		else:
			var patch:=QuadMesh.new()
			patch.size=Vector2(.00001,.00001)
			warm.mesh=patch
		warm.material_override=mat
		warm.custom_aabb=AABB(-Vector3.ONE,Vector3.ONE*2.)
		warm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		warm.position=Vector3(0.,0.,-2.)
		camera.add_child(warm)
		samples.append(warm)
	await RenderingServer.frame_post_draw
	for sample in samples:
		if is_instance_valid(sample):sample.queue_free()

func build():
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(2.,2.)
	mesh.subdivide_width=23
	mesh.subdivide_depth=21
	for i in 2:
		var panel:=MeshInstance3D.new()
		panel.mesh=mesh
		panel.custom_aabb=AABB(Vector3.ONE*-5.,Vector3.ONE*10.)
		panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new()
		mat.shader=FABRIC
		mat.render_priority=5
		panel.material_override=mat
		add_child(panel)
		panels.append(panel)

func joint(h,id:int)->Vector3:
	return h.rig.to_global(h.rig.get_bone_global_pose(id).origin)

func render(p,dt:float):
	if amount<=0. or p.grounded or p.preview_mode or p.access.active() or p.wall_run.active or p.web_moves.zipping() or p.web_moves.pulling() or p.grind.active or p.thread_gap.active:
		hide()
		return

	show()
	var h=p.hero
	var posing:=active or folding
	var progress:=entry_phase()
	var rotation:=smoothstep(.09,.94,progress)
	var tuck:=smoothstep(.04,.29,progress)*(1.-smoothstep(.58,.96,progress))
	var barrel:=tuck if entry==Entry.BARREL else 0.
	var reveal:=fold_span if folding else smoothstep(.62,1.,progress)
	var weight:=smoothstep(.02,.60,amount) if posing else 0.
	if progress<1.:weight=maxf(weight,smoothstep(0.,.18,progress))
	var gather_pose:=sin(PI*smoothstep(0.,.48,amount)) if active else 0.
	var closing:=sin(PI*smoothstep(.05,1.,amount)) if folding else 0.
	var fan:=smoothstep(.20,.92,amount)*reveal
	var catch_load:=sin(PI*smoothstep(.42,1.,amount))*reveal if active else 0.
	var speed:float=p.velocity.length()
	phase=fmod(phase+dt*(3.+.18*speed),TAU*40.)
	var forward:Vector3=p.velocity.slide(UP).normalized()
	if forward.is_zero_approx():forward=p.look
	var right:=forward.cross(UP)
	# Longer pressure waves shift weight across the hips. Feet follow the
	# chest with a delay and settle into a tighter line at diving speed.
	var cruise:=smoothstep(.65,1.,launch)*fan*(1.-absf(pitch_pose))*(1.-absf(bank))
	var wave:=sin(phase*.30)*.68+sin(phase*.175+.8)*.32
	var trim:=wave*cruise*(1.-thermal)*(1.-.8*speed_line)
	var flare:=catch_load+.85*pullout
	var loading:=clampf((p.velocity.y+6.)/22.,-1.,1.)
	air_load=lerpf(air_load,loading,1.-exp(-dt*10.))
	leg_lag=lerpf(leg_lag,air_load+flare,1.-exp(-dt*5.))
	var twist:=smoothstep(.0,1.,spin_time)
	var coil:=sin(PI*twist)
	var fold:=smoothstep(.04,.27,flip)*(1.-smoothstep(.62,.94,flip))
	var catch_air:=sin(PI*smoothstep(.65,1.,flip))
	var reverse:=coil if maneuver==Move.REVERSAL else 0.
	var screw:=coil if maneuver==Move.CORKSCREW else 0.
	var spring:=fold if maneuver==Move.PULLUP else 0.
	var spiral:=fold if maneuver==Move.TWIST else 0.
	var dart:=.67*speed_line*(1.-surge)*fan*(1.-maxf(coil,fold))*(1.-thermal)
	var lead:=bank-turn_lag
	var dive:=maxf(0.,-pitch_pose)
	var climb:=maxf(0.,pitch_pose)
	# Lead with the chest. The hips and feet finish the pitch change later.
	var intent:=fan*(1.-maxf(coil,fold))*(1.-thermal)
	var lift_pose:=climb*intent
	var drop_pose:=dive*intent
	var catch:=clampf(pitch_pose-pitch_lag,-1.,1.)*intent
	var slope:=atan2(p.velocity.y,maxf(12.,p.velocity.slide(UP).length()))
	var attack:=clampf(.13+.42*flare-.30*gather_pose-.30*closing+.045*cruise*sin(phase*.20)-.09*push_forward*cruise+slope*.44+.36*climb-.36*dive+.27*catch+.49*thermal,-1.32,1.06)
	# A full rotation takes the tucked forward pitch back into a prone dive.
	var somersault:=smoothstep(.05,.85,flip)
	attack=lerpf(attack,.12-.97*somersault,fold)-TAU*somersault+.24*catch_air
	if maneuver==Move.PULLUP:
		attack+=2.*TAU*somersault+.54*spring
	attack+=.52*reverse-.36*screw-.16*dart
	var influence:=extension*(1.-surge)*fan*(1.-maxf(coil,fold))
	var pose:Vector4=style.body*influence
	pose.x*=1.-.71*absf(pitch_pose)
	if flip>=1.:
		attack=clampf(attack+TAU+pose.x,-1.48,1.28)-TAU
	if progress<1.:
		attack=lerpf(attack,-TAU+.08,tuck)
		if entry!=Entry.BARREL:attack+=TAU*rotation*(1. if entry==Entry.GAINER else -1.)
	var nose:=forward.rotated(right,attack)
	roll_angle=bank*(.88-.44*coil)+spin_sign*TAU*twist
	if spin_time>=1.:roll_angle=bank*.88
	roll_angle-=.21*clampf(yaw_rate/2.5,-1.,1.)*(1.-coil)
	roll_angle+=.40*lead+.48*fold+.24*trim+.16*gather_pose-.18*closing
	if maneuver==Move.TWIST:roll_angle+=spin_sign*TAU*smoothstep(.18,.92,flip)
	# Lead the switchback with the chest across the flight path.
	roll_angle+=pose.y+.19*lift_pose*sin(.30*phase)+.32*catch
	if progress<1.:
		roll_angle*=1.-.8*tuck
		if entry==Entry.BARREL:roll_angle+=entry_side*TAU*rotation
	var yaw_cut:=spin_sign*(reverse*.54+screw*.36)+pose.z
	nose=nose.rotated(UP,yaw_cut)
	right=right.rotated(UP,yaw_cut).rotated(nose,roll_angle)
	var top:=right.cross(nose)
	var local:Basis=h.rig.global_basis.inverse().orthonormalized()
	var hip:=joint(h,h.hips)
	h.aim_joint(h.hips,local*(joint(h,h.bone("Head"))-hip),local*nose,weight)
	# Recover the live chest axis so retargeted rigs rotate with the sleeves.
	var shoulder_axis:Vector3=(joint(h,h.right_upper)-joint(h,h.left_upper)).slide(nose).normalized()
	var twist_error:=shoulder_axis.signed_angle_to(right,nose)
	h.rotate_joint(h.hips,local*nose,twist_error*weight)
	h.rotate_joint(h.bone("Spine2"),local*right,(.23*thermal+.24*climb-.09*dive-.53*fold+.18*flare-.35*closing+.09*trim+pose.w+.28*catch)*weight)
	h.rotate_joint(h.bone("Spine"),local*top,weight*(.20*trim-.34*lead-.21*bank))
	h.rotate_joint(h.bone("Neck"),local*right,(.42-.26*climb+.2*dive-.83*fold)*weight)
	h.rotate_joint(h.bone("Head"),local*top,-.34*bank*weight)
	for i in 2:
		var left:=i==0
		var side:float=-1. if left else 1.
		var out:=right*side
		var inside:=maxf(0.,side*bank)
		var gather:=maxf(0.,side*spin_sign)*coil+.48*maxf(0.,side*lead)
		var reach:=smoothstep(.17,.78,amount+side*.045*sin(PI*amount))
		var sweep:=.08+.64*inside+.78*gather+1.06*dive-.26*thermal-.36*climb+.17*side*trim
		sweep+=1.5*(1.-reach)+.85*closing-.30*flare
		var bow:=.09+.55*flare+.23*air_load-.40*side*bank+.31*thermal+.40*climb+.19*side*trim-.34*closing
		var bend:=.12+.61*gather+.35*inside+.34*thermal+.42*climb+.67*closing+.20*gather_pose
		var upper:=out+top*(bow+.39*catch_air)-nose*sweep
		var fore:=out*(1.-.72*gather)+top*(bow*.4-bend)-nose*(sweep+.18)
		upper=upper.lerp(out*.34-nose*.92-top*.24,1.-reach)
		fore=fore.lerp(out*.18+nose*.32-top*.86,1.-reach)
		upper=upper.lerp(out*.42-nose*.8-top*(.58+.23*side),fold)
		fore=fore.lerp(nose*.64-top*.76-out*.24,fold)
		var outside:=maxf(0.,-side*spin_sign)
		var inner:=maxf(0.,side*spin_sign)
		upper=upper.lerp(out*.41-nose*.94+top*.12,dart)
		fore=fore.lerp(out*.12-nose-top*.08,dart)
		upper=upper.lerp(out*.51+nose*(outside*1.65-.83)-top*.32,screw)
		fore=fore.lerp(out*.18+nose*(outside*1.9-.95),screw)
		upper=upper.lerp(out*.75+top*(outside-.42)-nose*.35,reverse)
		fore=fore.lerp(out*.44+top*.48+nose*(inner*1.6-.55),reverse)
		upper=upper.lerp(out*.53+top*.68+nose*.32,spring)
		fore=fore.lerp(nose*.85-out*.26,spring)
		# Reach through the diagonal with the outside arm and trail the
		# opposing leg. Keep the inside cuff furled through inversion.
		upper=upper.lerp(out*.74+nose*.72,spiral*outside)
		fore=fore.lerp(out*.33+nose*.95,spiral*outside)
		var arm_mix:float=style.arms*influence
		upper=upper.normalized().lerp(style.world(style.upper[i],out,top,nose),arm_mix)
		fore=fore.normalized().lerp(style.world(style.fore[i],out,top,nose),arm_mix)
		# Climb: high elbows, trailing wrists, then press the air down.
		# Dive: lead with one shoulder, fold both arms past the ribs.
		var stroke:=sin(phase*.30+.38*side)
		var rake:=side*bank
		upper=upper.lerp(out+top*(.36+.36*stroke-.46*rake)-nose*(.19+.56*catch),lift_pose)
		fore=fore.lerp(out*.71-top*(.54-.32*stroke)-nose*(.54+.22*side),lift_pose)
		upper=upper.lerp(out*(.96-.27*rake)-nose*.72+top*(.12+.17*side),drop_pose)
		fore=fore.lerp(out*.56-nose*.8+top*(.12-.21*side),drop_pose)
		# Catch high, press down through the lift, then streamline.
		var press:=smoothstep(.24,.54,launch-(.10 if entry==Entry.OPEN else entry_duration*.61))
		var stroke_weight:=surge*(1.-maxf(coil,fold))*(1.-climb)
		upper=upper.lerp(out+top*(.65-.98*press)-nose*(.1+.27*press),stroke_weight)
		fore=fore.lerp(out*.86-top*(.14+.46*press)-nose*(.12+.44*press),stroke_weight)
		# Wrap around the knees. The leading shoulder opens first on a barrel.
		var wrap:=tuck*(1.-.35*barrel*maxf(0.,side*entry_side))
		upper=upper.lerp(out*.32-nose*.64-top*.61,wrap)
		fore=fore.lerp(-out*.21-nose*.57-top*.72,wrap)
		var arm_weight:=maxf(tuck,smoothstep(.02,.34,amount)) if posing else 0.
		if arm_weight>0.:
			h._zip_arm(left,local*upper,local*fore,arm_weight*(.94+.06*fold))
			# Follow the bent forearm through the gather and tuck. An outward
			# wrist target here would bend the hand back against the elbow.
			var forearm:Vector3=h.limb_direction(h.left_lower if left else h.right_lower,h.left_hand if left else h.right_hand)
			var fingers:Vector3=(forearm-local*(nose*.13+top*.10)).normalized()
			h._dive_hand(left,fingers,local*(nose+top*(.34*side*bank-.16*leg_lag)),arm_weight)
		var scissor:=sin(phase*.30-1.1)*cruise
		var knee:=clampf(.34+.22*cruise+.19*side+.41*side*scissor+.28*leg_lag+.87*inside+.47*coil+.56*thermal+(.60+.28*side)*climb-.42*dive+.54*closing+.47*gather_pose,.025,1.58)
		var spread:=.19+.19*flare+.28*inside+.23*thermal-.17*dive+.17*catch_air+.10*side*trim
		knee=lerpf(knee,1.45-.49*side*cos(flip*PI*2.),fold)+.32*maxf(0.,-side*lead)
		knee=lerpf(knee,.04,dart)
		knee=lerpf(knee,.12+inner*1.30,reverse)
		knee=lerpf(knee,.05+outside*.48,screw)
		spread=lerpf(spread,.055,dart)
		var thigh:=-nose+out*spread-top*(.08+.78*knee)+nose*fold*1.49+right*(.54*lead+.18*scissor)
		thigh+=reverse*(out*.48+nose*inner*1.54)
		thigh=thigh.lerp(-nose+out*.48,spiral*inner)
		knee=lerpf(knee,.14,spiral*inner)
		var shin:=-nose*(1.-.7*knee)+top*knee+out*.08
		var leg_mix:float=style.legs*influence*(1.-.48*cruise)
		thigh=thigh.normalized().lerp(style.world(style.thigh[i],out,top,nose),leg_mix)
		shin=shin.normalized().lerp(style.world(style.shin[i],out,top,nose),leg_mix)
		var drive_knee:=clampf(.48+.31*side+.18*stroke+.31*catch,.08,1.)
		thigh=thigh.lerp(out*(.28+.17*drive_knee)-top*drive_knee-nose*(.93-.84*drive_knee),lift_pose)
		shin=shin.lerp(-nose*(1.-.62*drive_knee)+top*(.35+.77*drive_knee),lift_pose)
		var trail:=clampf(.5+.5*side-.65*catch,0.,1.)
		thigh=thigh.lerp(-nose+out*.14-top*(.05+.22*trail),drop_pose)
		shin=shin.lerp(-nose+top*(.08+.42*trail),drop_pose)
		var trail_leg:=barrel*maxf(0.,-side*entry_side)
		thigh=thigh.lerp(out*.21-top*.86+nose*(.74-1.7*trail_leg),tuck)
		shin=shin.lerp(-nose*.92+top*(.44-.4*trail_leg),tuck)
		h.aim_leg(left,local*thigh,local*shin,weight*(.82+.18*maxf(lift_pose,maxf(dart,maxf(fold,dive)))))
		var foot:int=h.bone("LeftFoot" if left else "RightFoot")
		var toe:int=h.bone("LeftToeBase" if left else "RightToeBase")
		if mini(foot,toe)>=0:h.aim_joint(foot,h.limb_direction(foot,toe),local*(-nose+top*(knee*.48-.35+.14*leg_lag)+out*(.15+.12*side*bank)),weight*.93)
		var shoulder:=joint(h,h.left_upper if left else h.right_upper)
		var elbow:=joint(h,h.left_lower if left else h.right_lower)
		var wrist:=joint(h,h.left_hand if left else h.right_hand)
		var rib:=hip.lerp(joint(h,h.bone("Spine")), .33)+out*clampf(hip.distance_to(shoulder)*.21,.075,.13)
		var panel:=panels[i]
		panel.global_position=rib
		var mat:=panel.material_override as ShaderMaterial
		if suit!=h.index:
			mat.set_shader_parameter("edge",Color(TRIM[h.index]))
			mat.set_shader_parameter("cloth",Color(BASE[h.index]))
			mat.set_shader_parameter("cut",CUT[h.index])
		mat.set_shader_parameter("shoulder",shoulder-rib)
		mat.set_shader_parameter("elbow",elbow-rib)
		mat.set_shader_parameter("cuff",elbow.lerp(wrist,.85)-rib)
		mat.set_shader_parameter("up",top)
		var aft:Vector3=-p.velocity.normalized()
		if aft.is_zero_approx():aft=-nose
		tip_axes[i]=tip_axes[i].lerp(aft-right*lead*.54,1.-exp(-dt*7.))
		mat.set_shader_parameter("aft",aft)
		mat.set_shader_parameter("tip_lag",tip_axes[i])
		mat.set_shader_parameter("unfold",reveal*smoothstep(.14,.99,amount+side*.04*sin(PI*amount))*(1.-fold+.76*outside*spiral)*(1.-.69*inner*reverse-.45*outside*screw))
		mat.set_shader_parameter("wind",phase)
		mat.set_shader_parameter("load_factor",smoothstep(9.,36.,speed)*p.follow_camera.motion*(1.-fold)*fan)
	if not posing:
		suit=h.index
		return
	for k in h._dive_digits.size():
		var id:int=h._dive_digits[k]
		h.rig.set_bone_pose_rotation(id,h.rig.get_bone_pose_rotation(id).slerp(h._dive_relaxed[k],weight))
	suit=h.index
