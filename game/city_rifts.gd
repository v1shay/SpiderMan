extends Node3D
## One warm district, one cached view and one pair of gates at a time.
var preview
var target_index=0
const GateShader = preload("res://shaders/city_rift.gdshader")
const RADIUS := 4.35
const CHEST := Vector3.UP * 1.21
const GATE_LAYER := 1 << 17
const STYLES := 12
enum State { WAIT, WARM, PAPER, CAPTURE, OPEN, EXIT, CLOSE }
var state := State.WAIT
var age := 0.
var clock := 0.
var delay := 0.
var warning := 0.
var design := -1
var destination := Vector3.ZERO
var forward := Vector3.FORWARD
var previous := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var game
var city
var rider
var stream
var view: SubViewport
var lens: Camera3D
var gate: MeshInstance3D
var paint: ShaderMaterial
var capture_frame := 0
var style := 0
var looks=[]
var bag: Array[int] = []
var tries := 0
var search_in := 0.
var lifetime := 0.
var axis := Vector3.FORWARD
var anchor := Vector3.ZERO

func setup(owner_game) -> void:
	game = owner_game
	city = game.city
	rider = game.player
	_clear_query.shape = _clear_box
	_clear_query.collision_mask = 1
	_clear_query.exclude = [rider.get_rid()]
	rider.actions.portal=self
	stream = city.skyline
	process_physics_priority = 8
	delay = rng.randf_range(2.,4.)

func _build() -> void:
	view = SubViewport.new()
	view.size = Vector2i.ONE * 768
	view.world_3d = city.get_world_3d()
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.positional_shadow_atlas_size = 0
	add_child(view)
	lens = Camera3D.new()
	lens.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	rider.camera.cull_mask &= ~(1<<16)
	lens.cull_mask = (rider.camera.cull_mask & ~GATE_LAYER) | (1<<16)
	# The portal looks from a different position. Always use its own
	# geometry and exclude the gameplay camera's depth packing pass.
	if "districts_view" in game and game.districts_view:
		var district=game.districts_view
		lens.cull_mask=(lens.cull_mask | district.FAR | district.HIDDEN) & ~district.PACK
	lens.fov = 74.
	lens.far = 1150.
	view.add_child(lens)
	preview=preload("res://city_print.gd").new()
	preview.setup(lens,1<<16,game.visual)
	gate = MeshInstance3D.new()
	gate.layers = GATE_LAYER
	gate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE * RADIUS * 3.8
	gate.mesh = plane
	paint = ShaderMaterial.new()
	paint.shader = GateShader
	paint.render_priority = 4
	paint.set_shader_parameter("window",view.get_texture())
	gate.material_override = paint
	gate.hide()
	add_child(gate)

# All clearance tests run serially on the physics thread.
var _clear_box:=BoxShape3D.new()
var _clear_query:=PhysicsShapeQueryParameters3D.new()
func _clear(at: Vector3, dir: Vector3, length: float, radius: float) -> bool:
	var box := _clear_box
	box.size = Vector3(radius*2.,radius*2.,length)
	var query := _clear_query
	query.transform = Transform3D(Basis.looking_at(dir,Vector3.RIGHT if absf(dir.y)>.97 else Vector3.UP),at+dir*length*.5)

	return city.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func gate_clear(at:Vector3,dir:Vector3)->bool:
	var extent=RADIUS*1.9
	for x in [-1.,0.,1.]:
		for z in [-1.,0.,1.]:
			var p=at+Vector3(x,0,z)*extent
			if not stream.ready_cell(p):return false
			if not city.hit(Vector3(p.x,1100.,p.z),p-Vector3.UP*extent,4).is_empty():return false
	return _clear(at-dir*2.,dir,4.,extent)

func _find_entry() -> bool:
	var start: Vector3 = rider.global_position+CHEST
	var look: Vector3 = -rider.camera.global_basis.z
	var speed: float = rider.velocity.length()
	var lead := look.lerp(rider.velocity.normalized(),.28 if speed>12. else 0.)
	lead.y = clampf(lead.y,-.38,.38)
	var dir := lead.normalized().rotated(Vector3.UP,rng.randf_range(-.105,.105))
	var distance := rng.randf_range(28.,38.) + minf(68.,speed*1.08)
	var at := start + dir*distance
	at.y = maxf(at.y,maxf(11.,start.y+6. if rider.grounded else -INF))
	dir = (at-start).normalized()
	if not city.contains_play_position(at) or not rider.camera.is_position_in_frustum(at): return false
	if look.dot((at-rider.camera.global_position).normalized()) < .83: return false
	if not city.hit(rider.camera.global_position,at).is_empty(): return false
	if not _clear(start+dir*1.3+Vector3.UP*.27,dir,start.distance_to(at)-1.3,.53): return false
	if not gate_clear(at,dir): return false
	axis = dir
	global_position = at
	global_basis = Basis.looking_at(axis)
	return true

func _capture() -> void:
	if not view: _build()
	if bag.is_empty():
		for i in STYLES: bag.append(i)
		for i in range(STYLES-1,0,-1):
			var k := rng.randi_range(0,i)
			var v := bag[i]
			bag[i] = bag[k]
			bag[k] = v
		if bag.back()==design: bag.reverse()
	design = bag.pop_back()
	if looks.is_empty():
		looks=range(game.print_pass.IDS.size())
		for j in range(looks.size()-1,0,-1):
			var slot=rng.randi_range(0,j)
			var swap=looks[j]
			looks[j]=looks[slot]
			looks[slot]=swap
	if looks.back()==game.print_pass.mode and looks.size()>1:looks.reverse()
	style=looks.pop_back()
	if style==game.print_pass.mode:style=(style+1)%game.print_pass.IDS.size()
	if game.print_pass.IDS[style]==5:
		state=State.PAPER
		var loaded=await preview.ensure_paper()
		if state!=State.PAPER:return
		if not loaded:
			_reset()
			return
	preview.apply(style)
	paint.set_shader_parameter("design",design)
	paint.set_shader_parameter("style",game.print_pass.IDS[style])
	paint.set_shader_parameter("quiet",false)
	paint.set_shader_parameter("outgoing",false)
	lens.global_position = destination-forward*4.5+Vector3.UP
	lens.look_at(destination+forward*32.-Vector3.UP*10.)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	capture_frame = Engine.get_process_frames()
	state = State.CAPTURE
	clock = 0.

func _reset() -> void:
	if rider.web_moves.zip_target.has("portal"):rider.web_moves.cancel_zip()
	if gate: gate.hide()
	stream.reserve(Vector3.INF)
	game.visual.runtime.detail.reserve_exit(Vector3.INF)
	game.visual.window_tiles.pin(Vector2.INF)
	state = State.WAIT
	delay = rng.randf_range(9.,18.)
	clock = 0.
	warning = 0.

static func crosses(a: Vector3,b: Vector3,normal: Vector3) -> bool:
	var z := a.dot(normal)
	var end := b.dot(normal)
	if z*end>0. or absf(z-end)<.00001 or a.distance_squared_to(b)>225.: return false
	var hit := a.lerp(b,z/(z-end))
	return hit.length_squared() < RADIUS*RADIUS

func prepare(index,pick=[]):
	arrival=pick
	target_index=index
	var row=game.stops[game.districts[index]].views[0]
	if pick:
		for view in game.stops[game.districts[index]].views:
			if view[0]==pick[0] and view[2]==pick[1]:
				row=view
				break
	destination=Vector3(row[0],row[1]+24.,row[2])
	forward=Vector3(cos(row[3]),0,-sin(row[3]))
	stream.reserve(destination)
	game.visual.runtime.detail.reserve_exit(destination)
	game.visual.window_tiles.pin(Vector2(destination.x,destination.z))
	state=State.WARM
	clock=0.
func safe():
	return gate_clear(destination,forward) and _clear(destination-forward*10.,forward,68.,6.)
func busy():
	return rider.pole.active or rider.facade.active or rider.thread_gap.active or rider.grind.active or rider.sling.active or not rider.actions.goal.is_empty()
func departure_clear(speed:Vector3)->bool:
	var a:Vector3=destination
	for i in range(1,5):
		var t:=i*.16
		var b:Vector3=destination+speed*t+Vector3.DOWN*(.5*rider.Arc.AIR_GRAVITY*t*t)
		if not stream.ready_cell(b):return false
		var step:=b-a
		if step.length_squared()>.00001 and not _clear(a,step.normalized(),step.length()+.25,2.):return false
		a=b
	return true
func _enter():
	if not safe():
		_reset()
		return
	var v:Vector3=rider.velocity
	var h=Vector2(v.x,v.z).length()
	if not departure_clear(forward*h+Vector3.UP*v.y):
		_reset()
		return
	announce()
	game.district_index=target_index
	if rider.web_moves.zip_target.has("portal"):
		city.skyline.update_at(destination-CHEST,true)
		rider.cross_portal(destination-CHEST,forward)
		rider.hero.play_motion(rider.web_moves.clip,rider.web_moves.rate)
	else:
		game.teleport(destination-CHEST,atan2(-forward.x,-forward.z),true)
	rider.velocity=forward*h+Vector3.UP*v.y
	rider.grounded=false
	global_position=destination
	global_basis=Basis.looking_at(forward)
	paint.set_shader_parameter("outgoing",true)
	game.print_pass.apply(style)
	state=State.EXIT
	clock=0.
	warning=0.
func _physics_process(dt):
	if game.paused or not game.ready_for_play:return
	clock+=dt
	search_in-=dt
	var chest:Vector3=rider.global_position+CHEST
	match state:
		State.WAIT:
			if clock>=delay:
				choose_exit()
		State.WARM:
			if clock>15.:
				_reset()
				return
			var art_ready=game.visual.runtime.detail.warm_exit()
			if not art_ready or not stream.warm_exit():return
			if not game.visual.window_tiles.ready_at(Vector2(destination.x,destination.z)):return
			if not safe():
				destination.y+=12.
				if clock>6.:_reset()
				return
			_capture()
		State.CAPTURE:
			if clock>10.:
				_reset()
				return
			if Engine.get_process_frames()<=capture_frame+1 or search_in>0. or busy():return
			search_in=.15
			if not _find_entry() or not safe():return
			previous=chest
			state=State.OPEN
			clock=0.
			gate.show()
		State.OPEN:
			if search_in<=0.:
				search_in=.3
				if not gate_clear(global_position,axis):
					_reset()
					return
			warning=1.-smoothstep(.45,1.45,clock)
			if crosses(previous-global_position,chest-global_position,axis) and not busy():
				_enter()
			elif not rider.web_moves.zip_target.has("portal") and (clock>24. or chest.distance_to(global_position)>155.):
				state=State.CLOSE
				clock=0.
			previous=chest
		State.EXIT,State.CLOSE:
			if clock>.87:_reset()
	if state<State.OPEN:return
	var amount=smoothstep(0.,.34,clock) if state==State.OPEN else 1.-smoothstep(.18,.87,clock)
	gate.scale=Vector3.ONE*maxf(.003,amount)
	age+=dt
	paint.set_shader_parameter("age",age)
	paint.set_shader_parameter("amount",amount)

var recent=[]
var arrival=[]
func nearest_region(p:Vector3):
	var best=INF
	var result=[]
	for row in rider.grind.rails.route_data[1]:
		var d=Vector2(row[0]-p.x,row[1]-p.z).length_squared()
		if d<best:
			best=d
			result=row
	return int(result[2])

func choose_exit():
	var db=rider.grind.rails.route_data
	var current=nearest_region(rider.global_position)
	var options=[]
	for i in db[2].size():
		if i!=current and not i in recent:options.append(i)
	if options.is_empty():
		recent.clear()
		return choose_exit()
	var to=options[rng.randi_range(0,options.size()-1)]
	var choices=[]
	for row in db[1]:
		if int(row[2])==to:choices.append(row)
	var pick=choices[rng.randi_range(0,choices.size()-1)]
	prepare(game.districts.find(pick[3]),pick)

func announce():
	if not arrival:return
	var db=rider.grind.rails.route_data
	var from=nearest_region(rider.global_position)
	for area in [from,int(arrival[2])]:
		recent.erase(area)
		recent.append(area)
	while recent.size()>4:recent.pop_front()
	game.portal_arrival(arrival,db[2][int(arrival[2])])
