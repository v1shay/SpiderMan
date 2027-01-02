extends Node3D
# Build the local effects index incrementally, after control passes to gameplay.
var pending:Array=[]
var indexed:=false
var vents:=PackedVector3Array()
var trees:={}
var leaf_time:=1.
var leaf_at:=Vector3.ZERO
const Hang = preload("res://hang_dismount.gd")
const UP = Vector3.UP
var player
var link:=0.
var refresh:=false
var pin := Vector3.INF
var hanging := false
var hang
var age := 0.
var probe := 0.
var lift := 0.
var nearby:Array[Vector3]=[]
var last := Vector3.INF
var skim := 0.
var reach36 := 0.
var plane36 := INF
var landed36 := false
var start := Vector3.ZERO
var goal := Vector3.ZERO
var duration := .4
var from_pose: Array[Quaternion] = []
var heading := Basis.IDENTITY
var outlet := Vector3.INF
var cooldown := 0.
var last_vent:=Vector3.INF
var draft_time:=0.
var draft_speed:=0.
var draft_rise:=0.
const DRAFT_LENGTH:=.96

func draft_weight()->float:
	return smoothstep(0.,.62,draft_time)

func apply_draft():
	if draft_time<=0.:return
	var v:Vector3=player.velocity
	var flat:=v.slide(UP)
	var heading:Vector3=flat.normalized() if flat.length_squared()>.01 else player.look
	var weight:=draft_weight()
	# Enforce lift after flight trim and gravity, before the collision sweep.
	player.velocity=heading*maxf(flat.length(),draft_speed*weight)+UP*maxf(v.y,draft_rise*weight)

var wings=preload("res://web_wings.gd").new()
var fx=preload("res://air_effects.gd").new()
func setup(owner_body):
	player = owner_body
	top_level = true
	# Hero joints already use the interpolated player transform.
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	add_child(fx)
	add_child(wings)
	wings.prepare(player.camera)
	wings.reset()
func track_exit(dt:float,held:bool):
	var p=player
	link=maxf(0.,link-dt)
	if p.grind.active or p.thread_gap.active or p.web_moves.zipping() or p.web_moves.pulling() or p.wall_run.active or p.access.active():
		link=.38
		refresh=true
	elif link>0. and held and not p.grounded and p.anchor.is_empty() and p.dash_age>=1.22:
		p._swing_consumed=false
	elif link<=0.:
		refresh=false

func reset():
	wings.reset()
	leaf_time=1.
	link=0.
	refresh=false
	if hang and hang.active:hang.stop()
	hanging=false
	pin=Vector3.INF
	outlet=Vector3.INF
	last=Vector3.INF
	skim=0.
	reach36=0.
	plane36=INF
	landed36=false
	lift=0.
	cooldown=0.
	last_vent=Vector3.INF
	draft_time=0.
	if fx:fx.reset()

func find_pin() -> Vector3:
	var p=player
	if wings.active or p.grounded or not p._free_airborne() or p.velocity.length()>35. or p.dash_age<1.22:return Vector3.INF
	var aim: Vector3 = -p.camera.global_basis.z
	if aim.y < .18:return Vector3.INF
	var eye: Vector3 = p.camera.global_position
	var hit: Dictionary = p.street.hit(eye,eye+aim*34.)
	if not hit or hit.normal.y > -.55:return Vector3.INF
	var target: Vector3 = hit.position
	var shift: Vector3 = target-UP*4.8-p.global_position
	if shift.length()>21. or target.y-p.global_position.y<3.6:return Vector3.INF
	if shift.length()>.02 and p._sweep_room(p.global_transform,shift)<.999:return Vector3.INF
	if p.street.hit(target-UP*.2,target-UP*5.).size()>0:return Vector3.INF
	return target

func hang_step(dt:float,c:Dictionary)->bool:
	var p=player
	var requested:bool = c.get("hang",false) or (not p.scheme.enabled and c.get("zip",false) and pin.is_finite())
	if hanging:
		if p.hero.rig!=hang.rig or p.preview_mode:
			reset()
			return false
		age+=dt
		if c.get("jump",false) or c.get("swing",false) or c.get("zip",false) or c.get("context",false) or c.get("point_launch",false):
			hanging=false
			var pelvis:Vector3 = p.hero.global_position+UP*1.02
			p.velocity=p.look*(10. if c.get("jump",false) else 3.)-UP*3.
			p.hero.play_motion("fall",1.,true,0)
			p.hero.reset_web_pose()
			p._airtime=.25
			p._web_input_held=false
			if age>=duration:hang.begin_live_release(func():return player._free_airborne() and player.hero.current=="fall",pelvis)
			else:hang.stop()
			pin=Vector3.INF
			return not c.get("swing",false)
		var dest := start.lerp(goal,smoothstep(0.,duration,age))
		var diff:Vector3 = dest-p.global_position
		if diff.length()>.001 and p._sweep_room(p.global_transform,diff)<.999:
			reset()
			return false
		p.global_position=dest
		p.velocity=Vector3.ZERO
		p._camera_velocity=Vector3.ZERO
		p.phase="Inverted hang"
		return true
	probe-=dt
	if probe<=0. or requested:
		probe=.08
		pin=find_pin()
	if not requested or not pin.is_finite() or p.ui_pointer:return false
	if not hang:
		hang=Hang.new()
		add_child(hang)
	if hang.active:hang.stop()
	p.clear_flight()
	p.scheme.reset()
	p._air_from_swing=false
	p._swing_consumed=false
	p._jump_buffer=0.
	p.dash_ready=true
	fx.reset()
	hanging=true
	age=0.
	start=p.global_position
	goal=pin-UP*4.8
	duration=clampf(start.distance_to(goal)/24.,.45,.74)
	var h=p.hero
	heading=h.global_basis.orthonormalized()
	hang.live_yaw=heading.get_euler().y
	hang.rig=h.rig
	from_pose=hang.pose_rotations()
	hang.actor=h
	hang.variant="peace_sign"
	hang.active=true
	hang.release_at=Hang.RELEASE
	hang.touchdown_at=Hang.TOUCHDOWN
	hang.web_pin=pin
	hang.strand.show()
	hang.set_process(false)
	p.velocity=Vector3.ZERO
	return true

func render_hang(dt:float)->bool:
	if not hanging:return false
	var p=player
	var h=p.hero
	if h.rig!=hang.rig:
		reset()
		return false
	var turn:=smoothstep(.06,duration,age)
	var at:Vector3=p.get_global_transform_interpolated().origin
	hang.pose_air(.14+.045*sin(age*2.),0.)
	if turn<1.:hang.blend_rotations(from_pose,1.-turn)
	var hip:Vector3=h.rig.get_bone_global_pose(h.hips).origin
	var basis:Basis=heading*hang._recovery_basis(1.-turn,.038*sin(age*2.1)*turn)
	h.global_transform=Transform3D(basis,at+UP*lerpf(hip.y,1.02,turn)-basis*hip)
	hang.update_strand(0.)
	p._adjust_camera(dt,at)
	return true

func index_dressing():
	if indexed:return
	var records:Dictionary=player.street.semantics
	if pending.is_empty():
		if records.is_empty():return
		pending=records.keys()
	for i in mini(96,pending.size()):
		var row:Dictionary=records.get(pending.pop_back(),{})
		var model:String=row.get("asset","")
		if model not in ["tree_small_02","roof-duct","roof-chiller"]:continue
		var xyz:Array=row.center_m
		var center:=Vector3(xyz[0],xyz[1],xyz[2])
		if model=="tree_small_02":
			var cell:=Vector2i(floori(center.x/14.),floori(center.z/14.))
			if not trees.has(cell):trees[cell]=[]
			trees[cell].append(center)
		else:
			vents.append(center+UP*float(row.height_m)*.5)
			last=Vector3.INF
	indexed=pending.is_empty()

func foliage(at:Vector3,dt:float):
	leaf_time+=dt
	if leaf_time<.64 or trees.is_empty() or player.grounded or player.velocity.length_squared()<441.:return
	var cell:=Vector2i(floori(at.x/14.),floori(at.z/14.))
	for x in range(cell.x-1,cell.x+2):
		for z in range(cell.y-1,cell.y+2):
			var key:=Vector2i(x,z)
			if not trees.has(key):continue
			for point:Vector3 in trees[key]:
				if point.distance_squared_to(at)<30.:
					leaf_at=point+UP
					leaf_time=0.
					return

# At most two roof probes per physics step, only in newly entered blocks.
const CHILLER="res://assets/city_stream/meshes/0101_brooklyn_daylight_sourced_roof-chiller.res"
var scanned:Dictionary={}
var blocks:Array[Vector2i]=[]
var block:=Vector2i(9999,9999)
var unit:Mesh

func fill_roofs(pos:Vector3):
	var city=player.street
	if not city.full_city or not indexed:return
	var cell:=Vector2i(roundi(pos.x/44.),roundi(pos.z/44.))
	if cell!=block:
		block=cell
		blocks.clear()
		for ring in range(5,-1,-1):
			for x in range(-ring,ring+1):
				for z in range(-ring,ring+1):
					var key:=cell+Vector2i(x,z)
					if maxi(absi(x),absi(z))==ring and not scanned.has(key):blocks.append(key)
	for n in mini(2,blocks.size()):
		var key:Vector2i=blocks.pop_back()
		scanned[key]=true
		var at:=Vector3(key.x*44.-12.,0.,key.y*44.-7.)
		var roof:Dictionary=city.hit(at+UP*340.,at+UP*15.)
		if not roof or not roof.collider.get_meta("roof",false) or roof.normal.y<.99:continue
		at=roof.position
		if pos.distance_squared_to(at)<36.:
			scanned.erase(key)
			continue
		var clear:=true
		for other in vents:
			if other.distance_squared_to(at)<30.*30.:
				clear=false
				break
		if not clear:continue
		for offset in [Vector3(-3,0,-2),Vector3(3,0,-2),Vector3(-3,0,2),Vector3(3,0,2)]:
			var pad:Dictionary=city.hit(at+offset+UP*5.,at+offset-UP*.2)
			if not pad or absf(pad.position.y-at.y)>.08 or pad.normal.y<.99:
				clear=false
				break
		if not clear:continue
		# Reject roofs with props between the footprint corners.
		if city.hit(at+UP*1.1-Vector3.RIGHT*1.2,at+UP*1.1+Vector3.RIGHT*1.2):continue
		if city.hit(at+UP*1.1-Vector3.BACK,at+UP*1.1+Vector3.BACK):continue
		if not unit:
			if not ResourceLoader.exists(CHILLER):return
			unit=load(CHILLER)
		var size:=unit.get_aabb().size
		var body=city.solid_box("RoofChiller",at+UP*size.y*.5,size)
		var art:=MeshInstance3D.new()
		art.mesh=unit
		art.position=-unit.get_aabb().get_center()
		art.visibility_range_end=230.
		body.add_child(art)
		city._record(art,body,"rooftop_equipment","roof-chiller",AABB(at-Vector3(size.x,0,size.z)*.5,size),["stand","perch"])
		vents.append(at+UP*size.y)
		last=Vector3.INF

func air_step(dt:float):
	var p=player
	var pos:Vector3=p.global_position
	if not p.thread_gap.skyline:
		index_dressing()
		fill_roofs(pos)
		foliage(pos,dt)
	cooldown=maxf(0.,cooldown-dt)
	if last.distance_squared_to(pos)>100.:
		last=pos
		nearby.clear()
		if p.thread_gap.skyline:
			var cell=Vector2i(floori(pos.x/12.),floori(pos.z/12.))
			for x in range(-2,3):
				for z in range(-2,3):
					nearby.append_array(p.thread_gap.vents.get(cell+Vector2i(x,z),[]))
		else:
			for vent:Vector3 in vents:
				if vent.distance_squared_to(pos)<40000.:nearby.append(vent)
		nearby.sort_custom(func(a:Vector3,b:Vector3):return a.distance_squared_to(pos)<b.distance_squared_to(pos))
	draft_time=maxf(0.,draft_time-dt)
	var eligible:bool=p._free_airborne() and (wings.active or (p.dash_age>=1.22 and not p._manual_descent and not p._release_combo_active()))
	if not eligible:draft_time=0.
	outlet=Vector3.INF
	var closest:=INF
	for vent in nearby:
		var d:=pos-vent
		var r:=d.x*d.x+d.z*d.z
		if d.y<-.12 or d.y>34. or r>121. or r>=closest:continue
		if cooldown>0. and vent==last_vent:continue
		closest=r
		outlet=vent
	if eligible and outlet.is_finite() and draft_time<.76:
		var head:=pos+UP*.5
		if p.street.hit(head,pos+UP*5.).is_empty() and p.street.hit(head,outlet+UP*.35).is_empty():
			last_vent=outlet
			cooldown=1.65
			draft_time=DRAFT_LENGTH
			var v:Vector3=p.velocity
			# Redirect incoming descent into forward pace, even on steep entries.
			draft_speed=minf(138. if wings.active else 82.,maxf(54.,v.length()+28.))
			draft_rise=lerpf(36.,48.,smoothstep(30.,110.,v.length()))
			p.burst=maxf(.65,p.burst)
			if wings.active:
				wings.thermal_age=0.
				wings.draft_pitch=p.pitch if p.pitch>.22 else 0.
			apply_draft()
	if draft_time>0.:outlet=last_vent
	lift=maxf(draft_weight(),lift*exp(-dt*6.))

func can_skim()->bool:
	var p=player
	return (not p.anchor.is_empty() and p.velocity.y > -11. and p.velocity.y<5. and p.velocity.length_squared()>225.
		and p._floor_distance<1.35 and p.web_moves.duck_clip().is_empty() and p._loop_axis.is_zero_approx())

func shape(dt:float):
	var p=player
	var h=p.hero
	var v:Vector3=p.velocity
	# The fall clip and tracked dive own both arms. A candidate anchor
	# is only a targeting hint until the player actually casts.
	if lift>.001 and p._free_airborne() and h.current in ["fall","soar"] and p.dash_age>=1.22 and p.flair.move<0:
		h.rotate_joint(h.bone("Spine"),Vector3.RIGHT,-.22*lift)
		for side in ["Left","Right"]:
			h.rotate_joint(h.bone(side+"Leg"),Vector3.RIGHT,.38*lift)
	landed36=false
	if p.anchor.is_empty() or not p.web_moves.duck_clip().is_empty() or not p._loop_axis.is_zero_approx():
		skim=0.
		reach36=0.
		plane36=INF
		return
	var forecast:float=clampf(.14*maxf(0.,-v.y),0.,3.2)
	var check:bool=h.current in h.SWING_BODIES and v.slide(UP).length_squared()>225. and v.y<5. and p._floor_distance<1.6+forecast
	if not check and reach36<=0.:return
	var free:bool=not h.web_left
	var shoulder:int=h.left_upper if free else h.right_upper
	var joint:Vector3=h.rig.to_global(h.rig.get_bone_global_pose(shoulder).origin)
	var wanted:=0.
	var surface:=INF
	if check:
		var now:Dictionary=p.street.hit(joint,joint-UP*(3.4+forecast))
		if now and now.normal.y>.86:
			var clearance:float=p.global_position.y-now.position.y
			var future:float=clearance-forecast
			if clearance>=-.15 and future<1.15:
				# Require support along the trajectory before anticipating a
				# brush. Never project a roof across a gap.
				var lookahead:=v.slide(UP).limit_length(54.)*.14
				var probe:Vector3=now.position+lookahead
				var next:Dictionary=p.street.hit(probe+UP*.55,probe-UP*.55)
				var supported:bool=not next.is_empty() and next.normal.y>.86
				surface=now.position.y
				var direct:=1.-smoothstep(.28,1.05,clearance)
				var early:float=.62*(1.-smoothstep(.25,1.15,future)) if supported else 0.
				wanted=maxf(direct,early)
				landed36=clearance<.55
	if wanted>0.:
		if is_inf(plane36):plane36=surface
		plane36=move_toward(plane36,surface,dt*5.)
	reach36=move_toward(reach36,wanted,dt*(9. if wanted>reach36 else 6.))
	skim=smoothstep(0.,1.,reach36)
	if skim<=0.:
		plane36=INF
		return
	var ahead:=v.slide(UP).normalized()
	var across:=ahead.cross(UP)
	var pivot:Vector3=h.rig.to_global(h.rig.get_bone_global_pose(h.hips).origin)
	var local:Basis=h.rig.global_basis.inverse().orthonormalized()
	var favor:=-1. if free else 1.
	# A single hips-to-head vector leaves twist unconstrained. Solve the
	# shoulder plane and gaze in travel space before placing hands and feet.
	var up_axis:Vector3=(UP*.58+across*favor*.66+ahead*.28).normalized()
	var chest_frame:=Basis.looking_at(ahead,up_axis,true)
	var chest:int=h.bone("Spine2")
	var neck:int=h.bone("Neck")
	var head:int=h.bone("Head")
	_orient(h,h.hips,chest,local*chest_frame,skim)
	var eyes:=Basis.looking_at(ahead-UP*.09,UP.lerp(up_axis,.38),true)
	_orient(h,neck,head,local*eyes,skim*.42)
	_orient(h,head,head,local*eyes,skim*.84)
	joint=h.rig.to_global(h.rig.get_bone_global_pose(shoulder).origin)
	var target:=Vector3(joint.x,plane36+.085,joint.z)
	var lower:=minf(joint.y-target.y-.48,pivot.y-plane36-.34)
	h.global_position.y-=clampf(lower,-.25,.85)*skim
	pivot=h.rig.to_global(h.rig.get_bone_global_pose(h.hips).origin)
	for left in [false,true]:
		var sign_side:=1. if left else -1.
		var foot:=pivot+ahead*(.49 if left==free else .23)+across*sign_side*.24
		foot.y=plane36+(.23 if left==free else .41)
		h.lock_web_foot(left,foot,ahead,skim,local*(across*sign_side*.56+ahead*.7+UP))
	h.align_grip(free,target,1.,skim,true,local*(-ahead+across*.2))
	# Shorter rigs can hit full extension before the palm reaches
	# the road. Settle the remaining gap within the hip clearance.
	var gap:float=h.wrist_position(free).y-target.y
	var settle:=clampf(gap,0.,maxf(0.,pivot.y-plane36-.215))
	h.global_position.y-=settle*smoothstep(.68,1.,skim)
	var hand:int=h.left_hand if free else h.right_hand
	var finger:int=h.bone("LeftHandMiddle1" if free else "RightHandMiddle1")
	if finger>=0:
		h.aim_joint(hand,h.limb_direction(hand,finger),h.rig.global_basis.inverse()*(-ahead-UP*.5),skim)
	h.align_grip(h.web_left,p.anchor.point,p._line_load,skim)

func effects(dt:float,at:Vector3):
	fx.advance(player,dt,at,outlet,lift,skim if landed36 else 0.)

func _orient(h, pivot:int, tip:int, target:Basis, weight:float):
	if pivot<0 or tip<0:return
	var rest:Quaternion=h.VenomMotion.neutral(h,tip)
	var current:Quaternion=h.rig.get_bone_global_pose(tip).basis.orthonormalized().get_rotation_quaternion()
	var change:Quaternion=(target.get_rotation_quaternion()*rest*current.inverse()).normalized()
	if change.w<0.:change=-change
	if change.w<.999999:h.rotate_joint(pivot,change.get_axis(),change.get_angle()*weight)
