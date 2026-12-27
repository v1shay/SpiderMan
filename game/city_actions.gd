extends RefCounted
## Context pulls, physical roof landings and jump transfers. No bodies are
## attached to ambient cars, so an ordinary swing can never snag a ride.
const U=Vector3.UP
const HULLS=[[0.872525095939635,2.42349982261657,[0.98,0.98,0.98,1.05,1.25,1.34,1.36,1.37,1.48,1.36,1.33,1.26,1.15,1.02,0.95,0.93,0.9,0.87,0.81]],[0.9889999628067,2.36445379257202,[1.68,1.85,1.86,2.33,2.33,2.33,2.33,2.33,1.85,1.84,1.82,2.0,1.71,1.55,1.4,1.25,1.19,1.11,1.01]],[0.9889999628067,2.42350006103515,[2.18,2.18,2.18,2.18,2.18,2.18,2.18,2.19,2.18,2.18,2.18,2.18,2.13,1.89,0.98,1.28,0.99,0.89,0.83]],[0.952403604984285,2.42350006103515,[2.08,2.09,2.09,2.09,2.09,2.09,2.09,2.09,2.09,2.09,2.08,2.06,2.0,1.97,1.63,1.39,1.16,1.07,0.95]],[0.989000022411345,2.34797191619873,[1.14,1.22,1.29,1.36,1.4,1.44,1.46,1.46,1.45,1.43,1.38,1.31,1.22,1.12,1.02,0.95,0.92,0.86,0.76]],[0.989000022411345,2.42350006103515,[1.09,1.1,1.16,1.26,1.34,1.41,1.45,1.46,1.47,1.47,1.43,1.37,1.26,1.13,1.02,1.01,0.99,0.95,0.88]],[0.919860541820525,2.42350006103515,[0.91,0.92,0.94,0.98,1.08,1.2,1.24,1.26,1.27,1.28,1.26,1.21,1.1,0.97,0.9,0.86,0.83,0.78,0.74]],[0.989000022411345,2.42350006103515,[1.44,1.76,1.78,1.79,1.79,1.79,1.79,1.78,1.77,1.76,1.75,1.7,1.56,1.38,1.25,1.23,1.21,1.18,1.13]],[0.989000022411345,2.42350006103515,[1.14,1.19,1.3,1.38,1.44,1.49,1.52,1.53,1.53,1.52,1.49,1.42,1.32,1.19,1.03,1.06,1.04,0.97,0.9]],[0.989000022411345,2.33790826797485,[1.05,1.1,1.2,1.28,1.35,1.4,1.43,1.45,1.45,1.44,1.4,1.3,1.17,1.03,1.02,1.0,0.96,0.93,0.87]],[0.9889999628067,2.08990740776062,[0.94,1.0,1.06,1.13,1.21,1.29,1.34,1.37,1.38,1.37,1.32,1.24,1.15,1.03,1.01,0.97,0.93,0.89,0.82]],[0.9318967461586,2.31241655349731,[0.84,0.86,0.88,0.97,1.09,1.26,1.29,1.29,1.29,1.28,1.16,0.98,0.87,0.92,0.93,0.94,0.94,0.9,0.86]],[0.989000022411345,2.1178457736969,[1.07,1.51,1.52,1.57,1.55,1.56,1.56,1.56,1.56,1.55,1.54,1.45,1.3,1.12,1.08,1.07,1.04,0.98,0.88]]]
const ROOF=[1.37,2.,2.19,2.09,1.46,1.47,1.28,1.78,1.54,1.45,1.39,1.29,1.55]
const OFFSET=[-.72,.56,0.,0.,-.44,-.32,0.,0.,0.,0.,0.,0.,0.]
var actor
var portal
var train
var traffic
var line
var goal={}
var best={}
var start:Vector3
var age=0.
var duration=0.
var arch=0.
var hold=false
var buffered=false
var jump_pending=false
var prior_id=""
var prior_point=Vector3.ZERO
var chain=0
var cooldown=0.
var phase=-1.
var vault_poll=0.
var skim=false
var surf_age=0.
var surf_travel=0.
var carve=0.
var surf_pose=preload("res://surf_pose.gd").new()
var surf_clip="fall"
var wake
var last_speed=0.
var rebound_lock=0.
var ride_count=0
var launched=0
var people


var water_material
var reactions=0


func setup(rider,silk):
	actor=rider
	line=actor.make_strand(silk)
	line.set_physics_process(false)

func reset():
	assist_id=""
	assist_cache.clear()
	grip_next=0
	goal={}
	best={}
	hold=false
	chain=0
	prior_id=""
	cooldown=0.
	vault_poll=0.
	phase=-1.
	landing_lock=0.
	landing_offset=Vector3.ZERO
	skim=false
	rebound_lock=0.
	if line:line.clear_visual()
	if wake:wake.hide()
	if water_material:water_material.set_shader_parameter("skim_origin",Vector4.ZERO)


func car_point(car,idx:int)->Dictionary:
	var moving=car!=null
	var dir:Vector2
	var pos:Vector2
	var id:int
	var district:int
	var pace=0.
	if moving and traffic.bridges.cars.get(car.id)==car:
		var model_id=traffic.fleet.model_index(car.id,12,false)
		var basis=Basis.looking_at(car.heading,U)
		var roof=car.deck+car.heading*OFFSET[model_id]+basis.y*(deck_height(model_id,OFFSET[model_id])+.04)
		return {"point":roof,"label":"Ride","semantic_id":"bridge/"+str(car.id),
			"car":car,"axis":car.heading,"index":-1,"carry":car.heading*car.speed,"model":model_id}
	if moving:
		id=car.id
		var blend=clampf(traffic.remainder/traffic.STEP,0.,1.)
		pos=car.last.lerp(car.pos,blend)
		dir=car.before.lerp(car.dir,blend).normalized()
		pace=car.speed
		district=int(traffic.edges[car.lane+6])
	else:
		var a=traffic.parked
		pos=Vector2(a[idx].x,a[idx].y)
		dir=Vector2(a[idx].z,a[idx].w)
		id=idx
		district=traffic.zones39[idx]
	var model=traffic.fleet._moving.get(id,-1) if moving else -1
	if model<0:model=traffic.fleet.model_index(id,district,not moving)
	pos+=dir*OFFSET[model]
	return {"point":Vector3(pos.x,traffic.HEIGHT+deck_height(model,OFFSET[model])+.04,pos.y),
		"label":"Ride" if moving else "Car","semantic_id":("live/" if moving else "parked/")+str(id),
		"car":car,"axis":Vector3(dir.x,0.,dir.y),"index":idx,"carry":Vector3(dir.x,0,dir.y)*pace,"model":model}

func cars(at:Vector3,radius:float)->Array:
	var out=[]
	if is_instance_valid(train):
		for j in range(-2,3):
			var roof=train.roof(j)
			if at.distance_to(roof.point)<radius:out.append(roof)
	if not traffic:return out
	for bridge_car in traffic.bridges.cars.values():
		if bridge_car.deck.distance_squared_to(at)<radius*radius:out.append(car_point(bridge_car,-1))
	if at.y>radius+3.:return out
	var p=Vector2(at.x,at.z)
	var radius2=radius*radius
	for car in traffic.cars:
		if car.pos.distance_squared_to(p)<radius2:out.append(car_point(car,-1))
	var start:=0
	var positions:PackedVector3Array=traffic.stall_positions
	var indices:PackedInt32Array=traffic.display
	for group:Vector4 in traffic.stall_groups:
		var end:=mini(start+traffic.STALL_BLOCK,indices.size())
		if p.distance_squared_to(Vector2(group.x,group.z))<(radius+group.w)*(radius+group.w):
			for j in range(start,end):
				var stall:=positions[j]
				if p.distance_squared_to(Vector2(stall.x,stall.z))<radius2:out.append(car_point(null,indices[j]))
		start=end
	return out

func curve(a:Vector3,b:Vector3,lift:float,u:float,finish:=Vector3.ZERO)->Vector3:
	if not finish.is_zero_approx():
		var v=1.-u
		return a.lerp(b,u*(1.+u*v))+U*lift*4.*u*v*v-finish*u*u*v
	return a.lerp(b,u)+U*4.*lift*u*(1.-u)

func clear_path(at:Vector3,dest:Vector3,lift:float,finish:=Vector3.ZERO)->bool:
	var tr:Transform3D=actor.global_transform
	tr.origin=at
	var steps=clampi(ceili(at.distance_to(dest)/2.5),6,30)
	for k in range(1,steps+1):
		var pt=curve(at,dest,lift,float(k)/steps,finish)
		if actor.test_move(tr,pt-tr.origin,null,.008):return false
		tr.origin=pt
	return not actor.test_move(tr,U*.12,null,.008)

func plan(item:Dictionary)->Dictionary:
	var origin:Vector3=actor.position
	var goal_at:Vector3=item.point
	var dist=origin.distance_to(goal_at)
	if dist<1.45 or dist>73.:return {}
	var hits=actor.street.hit(origin+U*1.18,goal_at+U*.14)
	if hits and hits.position.distance_to(goal_at)>.85:return {}
	var pace=clampf(maxf(actor.velocity.length(),25.+dist*.48),25.,82.)
	var span=clampf(dist/pace,.24,1.32)
	var linking=road_car(goal) and road_car(item)
	if linking:
		# Short, low transfers. Estimate intercept before checking the swept path.
		for i in 3:
			span=clampf(origin.distance_to(goal_at+item.carry*span)/23.,.32,.69)
	var predicted=goal_at+item.get("carry",Vector3.ZERO)*span
	var finish=Vector3.ZERO
	if item.has("bar"):
		var pace_at_bar=clampf(6.4+actor.velocity.length()*.32,7.,26.)
		finish=(item.dir*.85-U*.53)*pace_at_bar*span
	var rise=clampf(1.05+dist*.091,1.1,6.8)
	if linking:
		if predicted.distance_to(origin)>16. or (predicted-origin).slide(U).dot((goal_at-origin).slide(U))<=0.:return {}
		rise=clampf(origin.distance_to(predicted)*.069,.36,.94)
	for lift in ([rise,.28] if linking else [rise,rise*1.84,.28]):
		if clear_path(origin,predicted,lift,finish):
			var pick=item.duplicate()
			pick.finish=finish
			pick.span=span
			pick.arch=lift
			return pick
	return {}

func find(vehicles:bool)->Dictionary:
	var origin:Vector3=actor.position
	var street=actor.street
	var view:Vector3=-actor.camera.global_basis.z
	var eye:Vector3=actor.camera.global_position
	var rows=cars(origin,43.)
	if not vehicles:
		rows.append_array(street.sockets)
		rows.append_array(street.skyline.grips.low)
	var ranked=[]
	for row in rows:
		# Building edges and reticle hits can share an ID across a whole facade.
		if not vehicles and not row.has("car") and score(row.point)>.09:continue
		if row.semantic_id==prior_id and (row.has("car") or row.point.distance_squared_to(prior_point)<4.):continue
		if row.semantic_id==goal.get("semantic_id","") and (row.has("car") or row.point.distance_squared_to(goal.point)<4.):continue
		var off:Vector3=row.point-origin
		var d=off.length()
		if d<1.6 or d>72.:continue
		var to:Vector3=(row.point-eye).normalized()
		var align=view.dot(to)
		if align<(.83 if vehicles else .925) or off.dot(actor.look)<.4:continue
		var rank=78.*(1.-align)+d*(.135 if vehicles else .043)
		if row.get("aimed",false):rank-=1.45
		if row.has("car"):
			if score(row.point)>.042:continue
			rank+=.35
		ranked.append([rank,row])
	ranked.sort_custom(func(a,b):return a[0]<b[0])
	for k in mini(9,ranked.size()):
		var pick=plan(ranked[k][1])
		if not pick.is_empty():return pick
	return {}

func road_car(row:Dictionary)->bool:
	return row.has("car") and not row.has("train")

var car_transfer=false
var spring_contact=false
var reel_clip=""
func targeted()->bool:
	return not goal.has("train")

func begin(pick:Dictionary):
	car_transfer=hold and road_car(goal) and road_car(pick) and not pick.get("spring_contact",false)
	if not actor.anchor.is_empty():actor.detach(false)
	if not goal.is_empty():
		prior_id=goal.semantic_id
		prior_point=goal.point
	last_speed=maxf(actor.velocity.length(),last_speed*.85 if hold else 0.)
	landing_offset=Vector3.ZERO
	start=actor.position
	actor._rail_depart()
	actor._air_from_swing=false
	actor._air_jump_available=true
	actor.grounded=false
	actor.aim_pick={}
	actor._swing_consumed=true
	actor._release_age=1.
	skim=false
	goal=pick
	spring_contact=pick.get("spring_contact",false)
	actor.web_moves.caught_swing()
	age=0.
	duration=goal.span
	arch=goal.arch
	hold=false
	jump_pending=false
	buffered=false
	phase=0.
	actor.phase="Point pull"
	if targeted():
		actor.hero.web_left=false
		reel_clip=actor.web_moves.reel_motion(start.distance_to(goal.point),smoothstep(4.,60.,last_speed))
		actor.hero.play_motion("point_spring_step" if car_transfer else reel_clip,1.,true)
	elif chain>0:
		actor.hero.play_motion("rise_bound" if chain%2 else "run_jump",1.,true,1)
	else:actor.hero.play_motion("swing_reach",1.,true)
	actor.cue.emit("catch",.64)

func leave():
	landing_lock=.22
	prior_id=goal.get("semantic_id","")
	prior_point=goal.get("point",actor.position)
	goal={}
	hold=false
	cooldown=.12
	phase=-1.
	actor._reattach=.04
	actor._swing_consumed=false
	actor.grounded=false
	actor._airtime=.15
	line.clear_visual()
	actor.phase="Airborne"

func launch(move:=Vector2.ZERO):
	var n:Vector3=goal.get("normal",Vector3.ZERO)
	var travel:Vector3=actor.look
	if move.length()>.35:travel=(travel.cross(U)*move.x-travel*move.y).normalized()
	if n!=Vector3.ZERO:travel=(travel.slide(n)+n*1.1).slide(U).normalized()
	var carry:Vector3=goal.get("carry",Vector3.ZERO)
	var car=goal.has("car")
	var power=clampf(14.+last_speed*.69,17.,68.)
	actor.velocity=(travel*power+carry).limit_length(78.)+U*clampf(11.+last_speed*.2,12.,21.)
	if road_car(goal):
		actor.velocity=carry+travel*7.5+U*6.
	actor.facing=travel
	actor._rise_clip="rise_open"
	actor._takeoff_clip="point_spring_step" if car else "rise_reach"
	actor._takeoff_time=.32
	actor._air_jump_available=true
	actor.burst=.7
	actor.hero.play_motion(actor._takeoff_clip,1.18,true,1 if car else -1)
	actor.cue.emit("boost",.8)
	launched+=1
	leave()
	actor.phase="Point launch"

var previous=Vector3.ZERO
var landing_lock=0.
var landing_offset=Vector3.ZERO

# Same screen-space arbitration as Streamlined. Compare visible choices
# on press, including the existing thread and grind controllers.
func score(p:Vector3)->float:
	var cam=actor.camera
	var v:Vector3=cam.global_basis.transposed()*(p-cam.global_position)
	if v.z>=-.2:return INF
	return Vector2(v.x,v.y).length()/(-v.z*2.*tan(deg_to_rad(cam.fov)*.5))

var grip_next=0
var grip_view=Vector3.ZERO
var grip_from=Vector3.INF
# Screen offsets are fractions of viewport height, consistent with Streamlined.
var assist_id=""
var assist_cache={}
var assist_gate=Vector3.INF

func margin(kind:String,d:float)->float:
	if kind=="portal":
		if d>110.:return 0.
		return lerpf(.26,.06,smoothstep(32.,90.,d))
	if d>50.:return 0.
	return lerpf(.235,.042,smoothstep(10.,40.,d))

func assisted(kind:String,contact:Vector3,commit:bool,requested:String="")->Dictionary:
	if actor.pole.active or actor.grind.active or actor.thread_gap.active or actor.facade.active or (goal and not hold):return {}
	var cam:Camera3D=actor.camera
	var eye=cam.global_position
	var ray=-cam.global_basis.z
	var gate=Vector3.INF
	if is_instance_valid(portal) and portal.state==portal.State.OPEN and portal.clock>.3:
		gate=portal.global_position
	var now=Time.get_ticks_msec()
	var choices=[]
	if not commit and gate==assist_gate and now<grip_next and ray.dot(grip_view)>.9996 and eye.distance_squared_to(grip_from)<.64:
		choices=assist_cache.values()
	else:
		assist_cache.clear()
		assist_gate=gate
		grip_next=now+55 if requested=="" else 0
		grip_view=ray
		grip_from=eye
		var options=[]
		var view_basis:=cam.global_basis.transposed()
		var half_height:=tan(deg_to_rad(cam.fov)*.5)
		var rider:Vector3=actor.position
		for bar in actor.street.skyline.grips.bars:
			if requested!="" and bar[2]!=requested:continue
			var pivot:Vector3=bar[0]
			var dist:=pivot.distance_to(rider)
			if dist<1.5 or dist>50.:continue
			var v:Vector3=view_basis*(pivot-eye)
			if v.z>=-.2:continue
			var offset:=Vector2(v.x,v.y).length()/(-v.z*2.*half_height)
			if offset>margin("pole",dist)+(.022 if bar[2]==assist_id else 0.):continue
			if not cam.is_position_in_frustum(pivot):continue
			options.append([offset+dist*.0009-(.015 if bar[2]==assist_id else 0.),bar])
		options.sort_custom(func(a,b):return a[0]<b[0])
		for i in mini(options.size(),7):
			var bar=options[i][1]
			var pivot:Vector3=bar[0]
			var axis:Vector3=bar[1]
			var dir=axis.cross(U).normalized()
			var approach=(pivot-actor.position).slide(U).normalized()
			if dir.dot(approach)+.32*dir.dot(actor.look)+1.5*dir.dot(actor.velocity.normalized())*smoothstep(6.,23.,actor.velocity.length())<0.:dir=-dir
			if actor.street.hit(eye,pivot) or not actor.pole._clear(actor,pivot,dir):continue
			var row=plan({"point":pivot-U*1.94-dir*.56,"label":"Swing","semantic_id":bar[2],"bar":pivot,"dir":dir})
			if row:
				assist_cache[bar[2]]=row
				break
		if requested in ["","rift"] and gate.is_finite() and cam.is_position_in_frustum(gate) and score(gate)<=margin("portal",gate.distance_to(actor.position))+.022 and not actor.street.hit(eye,gate):
			if not actor.street.hit(actor.position+portal.CHEST,gate):
				assist_cache["rift"]={"portal":true,"semantic_id":"rift","pin":gate}
		choices=assist_cache.values()
	var winner={}
	var best_cost=INF
	var other=score(contact) if contact.is_finite() else INF
	for row in choices:
		var is_gate=row.has("portal")
		var pin:Vector3=row.pin if is_gate else row.bar
		var dist=actor.position.distance_to(pin)
		var width=margin("portal" if is_gate else "pole",dist)
		var off=score(pin)
		var sticky=row.semantic_id==assist_id
		if width<=0. or off>width+(.022 if sticky else 0.):continue
		var cost=off-.26*width-(.014 if sticky else 0.)
		if is_gate:cost-=minf(.038,portal.RADIUS/maxf(1.,dist)*.3)
		# A zip socket or ledge at the same grip is one target.
		var shared=not is_gate and kind in ["zip","point_launch","grind"] and pin.distance_squared_to(contact)<.16
		if shared:cost-=.025
		elif kind in ["thread_gap","grind","point_launch","hang","car"]:
			if other<.038 and off+.012>=other:continue
			if cost+.016>=other:continue
		elif kind=="zip" and not is_gate and other<.025 and off>.076:continue
		if cost<best_cost:
			winner=row
			best_cost=cost
	assist_id=winner.get("semantic_id","")
	return winner

func resolve(c,preview:=false,allow_assist:=true):
	if actor.facade.active or actor.grind.active or actor.thread_gap.active:return
	var pick=find(false)
	var cost=score(pick.point) if pick else .39
	var kind="pull"
	var gap=actor.thread_gap.candidate if preview else actor.thread_gap._find()
	if gap and score(gap.front+U)<minf(.185,cost+.072):
		cost=score(gap.front+U)-.072
		kind="thread_gap"
	if not preview:actor.grind.seek()
	var rail=actor.grind.candidate
	if rail and score(rail.point)<minf(.15,cost+.048):
		cost=score(rail.point)-.048
		kind="grind"
	var rival=kind
	var pin=Vector3.INF
	if kind=="thread_gap":pin=gap.front+U
	elif kind=="grind":pin=rail.point
	elif pick:
		pin=pick.point
		rival="car" if pick.has("car") else ("zip" if pick.get("semantic_id","")=="surface" else "point_launch")
	var chosen=assisted(rival,pin,not preview) if allow_assist else {}
	if chosen:
		c.selection=chosen
		return
	if kind=="pull":c["selection"]=pick
	else:c[kind]=true

func follow(c)->Dictionary:
	var move:Vector2=c.get("move",Vector2.ZERO)
	var f:Vector3=actor.look
	if move.length()>.35:f=(f.cross(U)*move.x-f*move.y).normalized()
	var origin:Vector3=actor.position
	var best_cost=INF
	var chosen={}
	var items=cars(origin,18.)
	if not goal.has("car"):
		items.append_array(actor.street.skyline.grips.low)
		items.append_array(actor.street.sockets)
	for row in items:
		if road_car(goal) and not road_car(row):continue
		if row.semantic_id==goal.get("semantic_id","") and (row.has("car") or row.point.distance_to(origin)<3.):continue
		var delta:Vector3=row.point-origin
		var flat=delta.slide(U)
		var distance=flat.length()
		if distance<1.65 or distance>(17.5 if row.has("train") else 13.) or absf(delta.y)>3.:continue
		var align=f.dot(flat.normalized())
		if align<(.51 if row.has("car") and move.length()<.35 else .72):continue
		var cost=distance+18.*(1.-align)+absf(delta.y)
		if cost>=best_cost:continue
		var path=plan(row)
		if path:
			best_cost=cost
			chosen=path
	return chosen

# Each vehicle profile is sampled from the full-detail triangles, rear to nose.
# Work in moving body space and sweep feet through the hood, cabin and trunk.
func deck_height(model:int,along:float)->float:
	var profile=HULLS[model][2]
	var sample=clampf(9.+10.*along/HULLS[model][1],0.,18.)
	var j=mini(17,int(sample))
	return lerpf(profile[j],profile[j+1],sample-j)

func deck_hit(row:Dictionary,a:Vector3,b:Vector3,dt:float)->Dictionary:
	var model:int=row.model
	var hull=HULLS[model]
	var axis:Vector3=row.axis
	var side=axis.cross(U)
	var base:Vector3=row.point-axis*OFFSET[model]-U*(deck_height(model,OFFSET[model])+.04)
	var origin:Vector3=a-base+row.carry*dt
	var delta:Vector3=b-base-origin
	var x=origin.dot(axis)
	var z=origin.dot(side)
	var dx=delta.dot(axis)
	var dz=delta.dot(side)
	var enter=0.
	var exit=1.
	for j in 2:
		var c=x if j==0 else z
		var d=dx if j==0 else dz
		var ext:float=hull[1-j]-(.10 if j==0 else .09)
		if absf(d)<.00001:
			if absf(c)>ext:return {}
		else:
			var first=(-ext-c)/d
			var last=(ext-c)/d
			enter=maxf(enter,minf(first,last))
			exit=minf(exit,maxf(first,last))
			if enter>exit:return {}
	var steps=clampi(ceili(absf(dx)*(exit-enter)/.095),1,64)
	var t=enter
	var old=origin.y+t*delta.y-deck_height(model,x+dx*t)-.04
	if old<-.085:return {}
	for k in range(1,steps+1):
		var u=lerpf(enter,exit,float(k)/steps)
		var gap=origin.y+u*delta.y-deck_height(model,x+dx*u)-.04
		if gap<=.015 and gap<old:
			var time=lerpf(t,u,clampf(old/(old-gap),0.,1.))
			var at=x+dx*time
			var target=base+axis*at+side*(z+dz*time)+U*(deck_height(model,at)+.04)
			return {"point":target,"t":time}
		old=gap
		t=u
	return {}

func touchdown(before,dt,c)->bool:
	if actor.web_moves.pulling() or actor.web_moves.zipping() or actor.web_moves.springing():return false
	if landing_lock>0. or actor.step_lock>0. or before.y>0. or not actor.anchor.is_empty() or c.get("swing",false):return false
	if previous.y<.42 or (actor.position.y>2.47 and not is_instance_valid(train) and traffic.bridges.cars.is_empty()):return false
	var chosen={}
	var target=Vector3.ZERO
	var first=INF
	for row in cars(actor.position,8.+before.length()*dt):
		var hit={}
		if row.has("train"):
			var height=row.point.y
			if previous.y<height-.04 or actor.position.y>height+.025:continue
			var t=clampf((previous.y-height)/maxf(.001,previous.y-actor.position.y),0.,1.)
			var offset=(previous.lerp(actor.position,t)-row.point+row.carry*(1.-t)*dt).slide(U)
			var dir:Vector3=train.global_basis.x
			if absf(offset.dot(dir))>6.95 or absf(offset.dot(dir.cross(U)))>1.36:continue
			hit={"point":row.point+offset,"t":t}
		else:
			hit=deck_hit(row,previous,actor.position,dt)
		if not hit or hit.t>=first:continue
		if actor.test_move(actor.global_transform,hit.point-actor.position):continue
		first=hit.t
		chosen=row
		target=hit.point
	if not chosen:return false
	begin(chosen.merged({"span":.1,"arch":0.}))
	landing_offset=target-chosen.point
	actor.position=target
	actor.velocity=chosen.carry
	var train_car=chosen.has("train")
	actor.phase="Train ride" if train_car else "Car roof"
	actor.hero.play_motion("soar" if train_car else "point_coil_load")
	hold=true
	ride_count+=1
	line.clear_visual()
	actor.cue.emit("land",.48)
	return true

func step(dt:float,c:Dictionary)->bool:
	cooldown=maxf(0.,cooldown-dt)
	rebound_lock=maxf(0.,rebound_lock-dt)
	if actor.facade.active or actor.thread_gap.active or actor.grind.active or actor.preview_mode:
		best={}
		return false
	landing_lock=maxf(0.,landing_lock-dt)
	var jump=c.get("jump",false)
	var pressed=c.has("selection") or c.get("point_launch",false) or c.get("zip",false)
	if c.get("thread_gap",false) or c.get("grind",false):
		if goal:leave()
		return false
	if (c.get("context",false) or c.get("direct_point",false)) and c.has("selection") and not c.selection.is_empty() and not c.selection.has("train"):
		c.selection=c.selection.merged({"spring_contact":true},true)
	if goal.is_empty():
		vault_poll-=dt
		if not pressed and not jump and actor.grounded and actor.position.y<.25 and c.get("move",Vector2.ZERO).y<-.6 and actor.velocity.slide(U).length()>1.6 and vault_poll<=0. and actor.step_lock<=0.:
			vault_poll=.045
			parked_vault()
		if cooldown<=0.:prior_id=""
		if not pressed:return false
		best=c.selection if c.has("selection") else find(false)
		if not best:return false
		chain=0
		begin(best)
		if c.get("point_launch",false) and not best.has("car"):jump=true
	else:
		if c.get("swing_pressed",false) or c.get("dive",false) or c.get("ladder",false):
			leave()
			return false
		if goal.has("train"):
			if not is_instance_valid(train):
				leave()
				return false
			goal.merge(train.roof(goal.train),true)
		if goal.get("car")!=null:
			if (traffic.bridges.cars.get(goal.car.id)!=goal.car if goal.semantic_id.begins_with("bridge/") else not traffic.cars.has(goal.car)):
				leave()
				return false
			var item=car_point(goal.car,-1)
			landing_offset=landing_offset.rotated(U,goal.axis.signed_angle_to(item.axis,U))
			goal.axis=item.axis
			goal.point=item.point
			goal.carry=item.carry
		if hold and not spring_contact and (jump or pressed or buffered):
			var next={}
			if pressed:next=c.selection if c.has("selection") else find(false)
			elif goal.has("train") or goal.has("car"):next=follow(c)
			buffered=false
			if next:
				chain+=1
				begin(next)
				jump=c.get("point_launch",false) and not next.has("car")
			elif road_car(goal):
				# Failed buffered transfers stay on the roof. A fresh jump can
				# still dismount, without applying the building-launch boost.
				jump=jump and not pressed
			else:jump=true
		elif not hold and jump and goal.has("car"):
			buffered=true
			jump=false
	jump_pending=jump_pending or jump
	age+=dt
	var u=clampf(age/duration,0.,1.)
	var dest:Vector3=goal.point
	if not hold:
		dest+=goal.get("carry",Vector3.ZERO)*maxf(0.,duration-age)
		var at=curve(start,dest,arch,u,goal.get("finish",Vector3.ZERO))
		var dir=(dest-start).slide(U).normalized()
		if goal.has("bar") and u>.48:
			dir=dir.rotated(U,dir.signed_angle_to(goal.dir,U)*smoothstep(.48,.96,u))
		if dir.length_squared()>.1:actor.facing=dir
		actor.velocity=(at-actor.position)/dt
		phase=.08+.81*u
		if targeted():
			if car_transfer and u<.32:
				phase=u/.32
			else:
				if actor.hero.current!=reel_clip:actor.hero.play_motion(reel_clip,1.,true)
				phase=minf(.97,inverse_lerp(.32,1.,u) if car_transfer else u)
		if actor.move_and_collide(at-actor.position,false,.006):
			actor.velocity=actor.velocity.slide(U).limit_length(12.)
			leave()
			return true
		if u<1.:return true
		if goal.has("bar"):
			dir=goal.dir
			var speed=clampf(last_speed,9.,72.)
			leave()
			actor.velocity=dir*speed
			if actor.pole.try_catch(actor,dt,prior_id):
				actor.pole.reel_rise=(dest-start).normalized().y
				actor.pole.held_entry=c.get("swing",false)
			return true
		hold=true
		age=0.
		line.clear_visual()
		actor.cue.emit("land",.52)
		if goal.has("car"):ride_count+=1
	actor.velocity=goal.get("carry",Vector3.ZERO)
	if actor.move_and_collide(goal.point+landing_offset-actor.position,false,.006):
		leave()
		return true
	if spring_contact:
		if age<.135:
			actor.phase="Point launch"
			actor.hero.play_motion("point_coil_load")
			phase=age/.135
			return true
		var move:Vector2=c.get("move",Vector2.ZERO)
		var heading:Vector3=actor.look.slide(U).normalized()
		if move.length()>.35:heading=(heading.cross(U)*move.x-heading*move.y).normalized()
		var carry:Vector3=goal.get("carry",Vector3.ZERO)
		leave()
		actor.web_moves.launch_contact(heading,last_speed,carry)
		actor.facing=heading
		actor._air_jump_available=true
		actor._reattach=.14
		actor.burst=.62
		actor.phase="Point launch"
		actor.hero.play_motion(actor.web_moves.clip,actor.web_moves.rate,true)
		launched+=1
		return true
	if jump_pending or goal.has("normal"):
		launch(c.get("move",Vector2.ZERO))
		return true
	actor.phase="Train ride" if goal.has("train") else ("Car roof" if road_car(goal) else "Point plant")
	if goal.has("train"):
		actor.hero.play_motion("soar")
		phase=.44+.055*sin(age*5.)
		return true
	if age<.135:
		phase=age/.135
		actor.hero.play_motion("point_coil_load")
		return true
	if not road_car(goal):
		# Return control to normal ground/air movement after a short plant.
		leave()
		return false
	actor.hero.play_motion("idle")
	phase=-1.
	return true

func render():
	if not goal:return
	if hold:
		if not goal.has("train") and actor.hero.current=="point_coil_load":
			actor.hero.shape_point_plant(phase,goal.point+landing_offset,-actor.facing,actor.facing,false)
		return
	if targeted():
		if car_transfer and age/duration<.32:
			actor.hero.shape_point_spring(phase,false)
			return
		var pin:Vector3=goal.get("bar",goal.point)
		actor.hero.shape_point_reel(phase,false,(pin-start).normalized().y)
		if phase>.94:
			line.clear_visual()
			return
	elif chain>0:return
	var wrist=actor.hero.hand_position()
	line.draw_pull(wrist,goal.get("bar",goal.point),actor.facing.cross(U),clampf(age/.076,0.,1.),0.)

func floor_events(before:Vector3,dt:float,was_grounded:bool):
	var pos:Vector3=actor.position
	if people and actor.grounded and before.y< -8.:
		people.impact=pos
		people.impact_time=people.age
		reactions+=1
	if not was_grounded and actor.grounded and before.y<-1. and rebound_lock<=0.:
		var hit=actor.street.hit(pos+U*.22,pos-U*.31)
		if hit and hit.collider.has_meta("facade_tile"):
			var item=actor.street.skyline.facade_hit(hit)
			var label=item.get("model","")
			if ("awning" in label or "canopy" in label) and not actor.test_move(actor.global_transform,U*2.4):
				actor._rail_depart()
				actor.grounded=false
				actor._takeoff_clip="jump"
				actor._takeoff_time=.29
				actor._rise_clip="rise_tuck"
				actor._air_jump_available=true
				actor.velocity=before.slide(U)+U*clampf(10.-before.y*.52,12.,24.)
				rebound_lock=.65
				actor.cue.emit("jump",.8)
				actor.burst=.48
	if pos.y>-.34 or pos.y< -3. or actor.grounded or actor.velocity.y>1. or not actor.anchor.is_empty():
		skim=false
		return
	var flat:Vector3=actor.velocity.slide(U)
	if flat.length_squared()<1.:flat=actor.look*maxf(7.,minf(21.,-before.y*.45))
	# Shoreline, piers and underpasses must never be treated as open water.
	if actor.street.hit(pos+U*2.,pos-U*3.) or actor.test_move(actor.global_transform,U*(-.39-pos.y)):
		skim=false
		return
	if not skim:
		actor.cue.emit("skim",.69)
		surf_age=0.
		surf_travel=0.
		carve=0.
		surf_clip="fall"
		surf_pose.handed=1. if flat.dot(actor.look.cross(U))>=0. else -1.
	surf_age+=dt
	surf_travel+=flat.length()*dt
	skim=true
	actor.position.y=-.39
	actor.velocity=flat
	if flat.length()>27.:surf_clip="rise_open"
	elif flat.length()<21.:surf_clip="fall"
	actor._air_jump_available=true
	actor._air_from_swing=false
	actor._air_flip_time=0.

func steer_water(dt,wish,sprint):
	var flat:Vector3=actor.velocity.slide(U)
	var speed=flat.length()
	var heading=flat.normalized()
	var turn=0.
	if wish.length_squared()>.01:
		var angle=heading.signed_angle_to(wish.normalized(),U)
		var limit=lerpf(3.45,1.15,smoothstep(6.,54.,speed))
		turn=clampf(angle*2.,-1.,1.)
		heading=heading.rotated(U,clampf(angle,-dt*limit,dt*limit))
		var cruise=36. if sprint else 22.
		speed+=dt*(clampf(cruise-speed,0.,11.)*maxf(cos(angle),0.)-absf(turn)*4.-maxf(0.,-cos(angle))*11.-.62)
	else:speed-=dt*(1.8+speed*.039)
	carve=lerpf(carve,turn,1.-exp(-8.*dt))
	actor.velocity=heading*maxf(5.,speed)+U*(actor.velocity.y-actor.G*dt)

func surf_balance(hero):
	var flow=smoothstep(5.,48.,actor.velocity.length())
	var beat=sin(surf_travel*.32)
	surf_pose.age=surf_age
	surf_pose.travel=surf_travel
	surf_pose.pose_weight=smoothstep(0.,.16,surf_age)*(.83+.08*flow+.1*absf(carve))
	surf_pose.pose(hero,flow,beat,carve*.29+beat*.042)

func water_draw(dt):
	if actor.pole.active or actor.thread_gap.active or actor.facade.active or actor.grind.active:skim=false
	if water_material and (skim or (wake and wake.visible)):
		var d=actor.velocity.slide(U).normalized()
		var pos=actor.position
		water_material.set_shader_parameter("skim_origin",Vector4(pos.x,pos.z,d.x,d.z) if skim else Vector4.ZERO)
	if wake:wake.visible=skim and goal.is_empty() and actor.anchor.is_empty()
	if not skim or goal or not actor.anchor.is_empty():return
	if not wake:
		wake=MultiMeshInstance3D.new()
		wake.top_level=true
		wake.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		var drops=MultiMesh.new()
		drops.transform_format=MultiMesh.TRANSFORM_3D
		var bead=SphereMesh.new()
		bead.radius=.018
		bead.height=.036
		bead.radial_segments=6
		bead.rings=3
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("cef4ff")
		mat.roughness=.16
		bead.material=mat
		drops.mesh=bead
		drops.instance_count=240
		wake.multimesh=drops
		actor.add_child(wake)
	var v:Vector3=actor.velocity.slide(U)
	var forward=v.normalized()
	if forward.is_zero_approx():return
	wake.global_transform=Transform3D(Basis.looking_at(forward),actor.global_position)
	for i in 240:
		var life=fposmod(surf_age*2.75+i*.618,1.)
		var side=1. if i%2 else -1.
		var p=Vector3(side*(.12+life*(.45+(i%17)*.067))+carve*life*life*1.7,-.04+life*(1.-life)*(.86+(i%11)*.23)*clampf(v.length()/23.,.45,1.65),life*v.length()*.24)
		var size=(1.-life)*(.6+.1*(i%9))
		wake.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(size,size,size*2.4)),p))

func parked_vault():
	# An approach can clear the short side of a stationary
	# sedan. The full ballistic path must fit without hitting street props.
	if not traffic:return
	var v:Vector3=actor.velocity.slide(U)
	var ahead=v.normalized()
	v=ahead*maxf(6.2,v.length())
	for row in cars(actor.position,5.):
		if row.get("car")!=null or row.has("train") or ROOF[row.model]>1.62:continue
		var j=row.index
		var a=traffic.parked
		var axis=Vector3(a[j].z,0.,a[j].w)
		if absf(axis.dot(ahead))>.36:continue
		var offset=Vector3(a[j].x,actor.position.y,a[j].y)-actor.position
		var gap=ahead.dot(offset)
		if gap<2.65 or gap>3.8 or absf(offset.dot(ahead.cross(U)))>2.1:continue
		var lift=11.8
		var tr:Transform3D=actor.global_transform
		for k in range(1,17):
			var t=float(k)/16.*(gap+1.3)/v.length()
			var at=actor.position+v*t+U*(lift*t-.5*actor.G*t*t)
			if actor.test_move(tr,at-tr.origin,null,.012):return
			tr.origin=at
		actor.velocity=v
		actor._begin_step(lift)
		actor.hero.play_motion(actor._takeoff_clip,1.,true,1)
		return
