extends Control

## Freefall ends with a fade. Frame 1229 is the last unattenuated exposure.
## Hold the original plate over the matching live lens while the world warms up.
const Traversal = preload("res://traversal.gd")
const Hang = preload("res://hang_dismount.gd")
const Hero = preload("res://hero_pose.gd")
const LockerGrid = preload("res://locker_grid.gd")
const LockerTitle = preload("res://locker_title.gd")
static var CRANE := Vector3(-3366.,65.26848,-3600.)
static var HOOK := CRANE + Vector3(7.8,24.65,.58)
# Leave room for the entire camera boom behind the falling character.
static var ROOF := CRANE
const DECK := Vector3(8., .20, 7.)
static var HIPS := HOOK - Vector3.UP*3.51
static var EYE := CRANE + Vector3(7.69338989,20.32762146,2.80389404)
const ROTATION := Quaternion(.05178436,-.02351905,-.00630935,.99836135)
const LENS := 32.257698
const PEACE := .025 + .91 * (37.56666667-34.38)/(38.4-34.38)
const RELEASE := 1.08
static var STREET := Vector3(-3330.,.04,-3547.)
var game
var player: Traversal
var hero: Hero
var hang: Hang
var eye: Camera3D
var crane_mesh: MeshInstance3D
var stage := Node3D.new()
var key := OmniLight3D.new()
var grid := LockerGrid.new()
var panel := grid.panel
var logo := LockerTitle.new()
var plate := TextureRect.new()
var age := 0.
var departure := -1.
var busy := false
var queued_play := false
var original_lens: Vector2
var pose_mode: int
var simulated: bool
var air_y := 0.
var moved_air: Node3D
var exit_direction := Vector3.ZERO
var ballistic: RefCounted
var side_flip: RefCounted
var preview: TextureRect
const FILMS := ["fall","storm","rail","snow","glitch","ballistic","stealth"]
var cinema: ColorRect
var desktop_video: VideoStreamPlayer
var opening_film := _select_film()

static func locate_deck():
	var deck=JavaScriptBridge.get_interface("window").openingDeck
	CRANE=Vector3(deck[0],deck[1],deck[2])
	HOOK=CRANE+Vector3(7.8,24.65,.58)
	ROOF=CRANE
	HIPS=HOOK-Vector3.UP*3.51
	EYE=CRANE+Vector3(7.69338989,20.32762146,2.80389404)
	STREET=CRANE+Vector3(36.,.04-CRANE.y,53.)

static func _select_film() -> String:
	if OS.has_feature("ios"): return OS.get_environment("CITY_FILM")
	var args := OS.get_cmdline_user_args()
	for film in ["ballistic","stealth"]:
		if "--film="+film in args: return film
	if OS.has_feature("web"): return str(JavaScriptBridge.eval("document.documentElement.dataset.intro"))
	for flag in ["--stealth","--ballistic","--snow-title","--sunset-title","--glitch-title","--storm-title","--train-rescue","--snow-swing","--wide-locker"]:
		if flag in args: return ""
	if "--rotate" in args or (args.is_empty() and DisplayServer.get_name() != "headless" and OS.has_feature("pc")):
		return FILMS.pick_random()
	return ""

var film_cover := OS.has_feature("ios") or OS.has_feature("web")
var glitch_title := opening_film == "glitch" or "--glitch-title" in OS.get_cmdline_user_args()
var winter := opening_film == "snow" or "--snow-title" in OS.get_cmdline_user_args()
var alternate := winter or opening_film == "rail" or "--sunset-title" in OS.get_cmdline_user_args()

var rescue: RefCounted

func begin(host) -> void:
	# Only the standalone preview uses the reference's panoramic viewport.
	# Switching poses with V in the regular game keeps its current aspect.
	if "--wide-locker" in OS.get_cmdline_user_args():
		get_window().content_scale_size = Vector2i(1728,728)
	game = host
	player = game.player
	hero = player.hero
	eye = player.camera
	hang = game.hang_dismount
	game.hud_enabled = false
	game._instrument_visibility(0.)
	game.reticle.hide()
	if not game.phone: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	simulated = player.simulated
	player.simulated = true
	player.set_process(false)
	exit_direction = Vector3(STREET.x - HIPS.x, 0., STREET.z - HIPS.z).normalized()
	player.respawn(false, HIPS, 0.)
	pose_mode = hero.physics_interpolation_mode
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	original_lens = Vector2(eye.near,eye.far)
	eye.near = .025
	eye.far = 1150. if game.nyc else original_lens.y if OS.has_feature("full_city_web") else 2800.
	var ink := eye.get_node_or_null("ComicInk")
	if ink: ink.hide()
	var args=OS.get_cmdline_user_args()
	var native_film := "" if film_cover else opening_film
	var cast := {"rail":"web_shadows","snow":"final_swing","glitch":"iron_spider","storm":"tasm1"}
	if native_film in cast: hero.choose(hero.CHARACTERS.find(cast[native_film]))
	if "--train-rescue" in args:hero.choose(hero.CHARACTERS.find("web_shadows"))
	_build_stage()
	_build_ui()
	if film_cover and opening_film in ["ballistic","stealth"]:
		ballistic=preload("res://film_locker.gd").new(self,opening_film)
		plate.hide()
		logo.hide()
	elif native_film=="stealth" or "--stealth" in args:
		game.city.set_atmosphere(5)
		hero.choose(hero.CHARACTERS.find("future_foundation"))
		ballistic=load("res://storm_opening.gd").new(self)
		plate.hide()
		logo.hide()
	elif native_film=="ballistic" or "--ballistic" in args:
		game.city.set_atmosphere(4)
		hero.choose(hero.CHARACTERS.find("battle_pass"))
		ballistic = load("res://ballistic_opening.gd").new(self)
		plate.hide()
		logo.hide()
	if alternate: plate.hide()
	_attach()
	tick(0.)
	if native_film=="snow" or winter and "--snow-swing" in OS.get_cmdline_user_args() and not OS.has_feature("web"):
		rescue = load("res://winter_opening.gd").new(self)
	elif native_film=="rail" or alternate and "--train-rescue" in OS.get_cmdline_user_args() and not OS.has_feature("web"):
		rescue = load("res://rail_opening.gd").new(self)

	elif native_film in ["fall","storm","glitch"]:
		var path := "res://tools/desktop_intro/"+native_film+".ogv"
		if not ResourceLoader.exists(path): return
		var stream := load(path) as VideoStream
		if not stream: return
		desktop_video = VideoStreamPlayer.new()
		desktop_video.expand = true
		desktop_video.mouse_filter = MOUSE_FILTER_IGNORE
		cinema=ColorRect.new()
		cinema.color=Color.BLACK
		add_child(cinema)
		cinema.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		var frame := AspectRatioContainer.new()
		frame.ratio=1.6 if glitch_title else 1440./618.
		cinema.add_child(frame)
		frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		frame.add_child(desktop_video)
		desktop_video.stream = stream
		desktop_video.finished.connect(_finish_video)
		desktop_video.play()
		if not desktop_video.is_playing(): _finish_video()

func _finish_video() -> void:
	if desktop_video:
		cinema.queue_free()
		desktop_video = null
		plate.hide()

func finish_rescue() -> void:
	rescue.close()
	rescue = null
	_hanging()

func _build_stage() -> void:
	var city = game.city
	city.set_atmosphere(city.Atmospheres.SNOW if winter else 2)
	if city.air_traffic:
		moved_air = city.air_traffic
		air_y = moved_air.position.y
		moved_air.position.y = air_y + 220.
	if not winter: city._sky_paint.set_shader_parameter("painting_strength",.97)
	city._ambient.fog_density *= .87
	if not winter: city._sun.light_energy *= .9/.82
	city._fill.light_energy = .32
	city.add_child(stage)
	# The existing rooftop supplies the tower and landing collision.
	var body := StaticBody3D.new()
	body.name = "Crane support"
	body.collision_layer |= city.WALL_LAYER
	body.set_meta("web_surface",true)
	body.set_meta("roof",true)
	stage.add_child(body)
	_solid(body,CRANE+Vector3.UP*.095,Vector3(8,.2,7))
	_box(CRANE+Vector3.UP*.095,Vector3(8,.2,7),Color("f59f41"))
	_box(CRANE+Vector3(-.1,.18,0),Vector3(7.5,.21,6.5),Color("282943"))
	_box(HOOK+Vector3.UP*.06,Vector3(.55,.24,.49),Color("e46b12"))
	crane_mesh = _prop(preload("res://assets/city_stream/meshes/0093_brooklyn_daylight_sourced_tower-crane.res"),CRANE)
	stage.add_child(key)
	# Only the portrait needs this light. Feeding it into city-wide
	# instanced bounds makes WebGL compile extra rail and traffic variants.
	key.light_cull_mask = 2
	key.omni_range = 4.
	key.light_energy = .42
	key.light_color = Color("d6ecff") if winter else Color("ffedda")
	key.global_position = HIPS + Vector3(.7,1.,1.8)

func _solid(body: StaticBody3D, center: Vector3, extent: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = extent
	collider.shape = shape
	collider.position = center
	body.add_child(collider)

func _prop(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	result.mesh = mesh
	stage.add_child(result)
	result.global_position = at
	return result

func _box(at: Vector3, extent: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = extent
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	_prop(mesh,at)

func _build_ui() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel.phone = game.phone
	grid.setup(false)
	for control in [grid,logo,plate]:
		add_child(control)
		control.mouse_filter = MOUSE_FILTER_IGNORE
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# The browser already holds the current film over the live pose.
	if OS.has_feature("full_city_web"):
		plate.hide()
	else:
		plate.texture = load("res://assets/signal/peace.res")
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var unit := minf(size.y/705.,size.x/1530.)
	grid.size = panel.size*minf(unit,size.y*.90/panel.size.y)
	grid.position = Vector2(size.x*.04,(size.y-grid.size.y)*.5)
	if alternate:
		grid.size = panel.size*minf(unit,size.y*.702/panel.size.y)
		grid.position.y = size.y*.26
	if game.phone:
		grid.size = panel.size*minf(size.x*.73/panel.size.x,size.y*.92/panel.size.y)
		grid.position = Vector2(size.x*.063,(size.y-grid.size.y)*.5)
		if size.y>size.x:
			grid.size = panel.size*minf(size.x*.78/panel.size.x,size.y*.52/panel.size.y)
			grid.position = Vector2((size.x-grid.size.x)*.5,size.y*.9-grid.size.y)
	logo.size.x = minf(size.y*1.02,size.x*.46)
	logo.size.y = logo.size.x/logo.texture.get_size().aspect()
	logo.position = Vector2(size.x*.56,size.y*.164)-logo.size*.5
	# The curved title extends farther left than the narrow film wordmarks.
	logo.position.x = maxf(logo.position.x,grid.position.x+grid.size.x+size.x*.018)
	if alternate:
		# Keep the same mark and scan, clear of the higher upright pose.
		logo.size.x = minf(size.y*.72,size.x*.39)
		logo.size.y = logo.size.x/logo.texture.get_size().aspect()
		var wide := smoothstep(1.68,2.12,size.aspect())
		logo.position = Vector2(size.x*lerpf(.264,.459,wide),size.y*.133)-logo.size*.5

	if game.phone:
		if size.y>size.x:
			logo.size.x = size.x*.58
			logo.size.y = logo.size.x/logo.texture.get_size().aspect()
			logo.position = Vector2(size.x*.5,size.y*.068)-logo.size*.5
		else:
			var right := grid.position.x+grid.size.x
			logo.size.x = minf(logo.size.x,(size.x-right)*.73)
			logo.size.y = logo.size.x/logo.texture.get_size().aspect()
			logo.position = Vector2(right+(size.x-right)*.5,size.y*.145)-logo.size*.5

func _attach() -> void:
	# The starting pose is independent of the signal animation.
	grid.material.set_shader_parameter("calm_reveal",game._reduced)
	logo.material.set_shader_parameter("calm_reveal",game._reduced)
	for part: MeshInstance3D in hero.model.find_children("*", "MeshInstance3D", true, false):
		part.set_layer_mask_value(2, true)
	panel.selected = hero.index
	if ballistic:
		ballistic.attach()
		grid.refresh()
		return
	if alternate:
		hang.stop()
		if side_flip == null:
			side_flip = preload("res://sunset_start.gd").new(self)
		side_flip.attach()
	else:
		if side_flip != null:
			side_flip.close()
			side_flip = null
		hang.start(hero,eye,HOOK-Vector3.UP*5.6,"peace_sign")
		hang.set_process(false)
		hang.web_pin = HOOK
	grid.refresh()

signal play_requested
var play_when_ready := false

func street_prepared() -> void:
	if not play_when_ready:return
	play_when_ready=false
	panel.message=""
	grid.refresh()
	var enter:=InputEventKey.new()
	enter.keycode=KEY_ENTER
	enter.pressed=true
	handle_input(enter)

func handle_input(event: InputEvent) -> void:
	if play_when_ready: return
	if departure >= 0.: return
	if busy:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER] and panel.editing<0:
			queued_play=true
		return
	if desktop_video:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]:
			_finish_video()
		return
	if ballistic:
		if ballistic.blocked(event): return
	if rescue:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]:
			finish_rescue()
		return
	if event is InputEventMouseButton and age < .55 and not film_cover: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		restore_city()
		alternate = not alternate
		_layout()
		plate.hide()
		_attach()
		_hanging()
		return
	var pick := grid.pick(event)
	if pick>=0 or pick==grid.Suits.PLAY:restore_city()
	if pick == grid.Suits.PLAY:
		if game.preparing_street:
			play_when_ready=true
			play_requested.emit()
			panel.message="" if OS.has_feature("web") else "PREPARING CITY"
			grid.refresh()
			return
		if preview:
			if panel.selected != hero.index:
				busy = true
				await game.select_character(panel.selected)
				busy = false
				if panel.selected != hero.index:
					panel.message = "UNAVAILABLE · RETRY"
					grid.refresh()
					return
				_attach()
				_hanging()
			preview.queue_free()
			preview = null
			game._phone_display.show()
			game._world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		panel.pressed = true
		grid.refresh()
		if OS.has_feature("web") and not game.phone:player.prepare_dash()
		if game.nyc:game.nyc.expand_street34()
		if OS.has_feature("web"):JavaScriptBridge.eval("performance.mark('crane-launch')")
		departure = 0.
		if opening_film == "ballistic" and OS.has_feature("web"):
			JavaScriptBridge.eval("document.documentElement.dataset.gameScene = 'departing'")
		if game.city.stream and game.city.web_packs:
			game.city.stream.leave_approach()
			game.city.web_packs.pause_mounts(RELEASE + .78)
		game.set_pointer_capture(true)
	elif pick >= 0 and preview:
		if pick != panel.selected and _set_plate("fall-"+grid.Suits.TAGS[pick]):
			panel.selected = pick
			grid.scan(pick)
			grid.refresh()
	elif pick >= 0 and pick != hero.index:
		play_when_ready=false
		busy = true
		grid.loading(pick)
		await game.select_character(pick)
		panel.message = "" if hero.index == pick else "UNAVAILABLE · RETRY"
		_attach()
		grid.scan(hero.index)
		_hanging()
		busy = false
		if queued_play:
			queued_play=false
			if hero.index==pick:
				var play=InputEventKey.new()
				play.keycode=KEY_ENTER
				play.pressed=true
				handle_input(play)

# Warm the pose, never the menu state. A browser reveal can arrive at
# any await, and tick() treats a nonnegative departure as a Play request.
func sample_departure(phase: float) -> void:
	var saved := departure
	departure = RELEASE * phase
	_hanging()
	departure = saved

func reveal_menu() -> void:
	if departure >= 0.: return
	show()
	grid.show()
	if not ballistic: logo.show()
	# Give the scan a visible first frame even when Skip beats the warmup.
	if ballistic: age = maxf(age,.45)
	update_locker(0.)
	_hanging()

# Keep the frozen city in its own native-resolution viewport. Only
# portrait geometry, the hanging line, and the crane need fresh draws.
const PORTRAIT_LAYER:=1<<18
var backdrop:SubViewport
var plate_lens:Camera3D
var restore_layers:Dictionary={}
var city_mask:=0
var captured_model:Node
var captured_alt:=false
var valid_for:=0.
var captured_weather:=-1
var captured_sky:=-1
var parked:SubViewport
func restore_city(keep:=false):
	if parked and not keep:
		parked.queue_free()
		parked=null
	if not backdrop:return
	game._present.set_shader_parameter("portrait",false)
	game._present.set_shader_parameter("back_city",null)
	eye.cull_mask=city_mask
	game._world_view.transparent_bg=false
	for part in restore_layers:
		if is_instance_valid(part):part.layers=restore_layers[part]
	restore_layers.clear()
	if keep:parked=backdrop
	else:backdrop.queue_free()
	backdrop=null
	valid_for=0.

func cache_city(dt:float):
	if not OS.has_feature("web") or game.phone or not game.nyc or game.preparing_street or game.nyc.print_pass.visible or busy or departure>=0. or not game._present:
		restore_city()
		return
	var extent:Vector2i=game._world_view.size
	var atlas=game.nyc.atlas
	if backdrop:
		if extent!=backdrop.size or captured_alt!=alternate or captured_model!=hero.model or captured_weather!=atlas.weather or captured_sky!=atlas.current or absf(plate_lens.fov-eye.fov)>.002 or plate_lens.global_position.distance_squared_to(eye.global_position)>.000121 or plate_lens.global_basis.z.dot(eye.global_basis.z)<.999999:
			restore_city(not alternate and age>=.48 and age<1.95)
		return
	if age>=.48 and age<1.95 and not alternate:return
	valid_for+=dt
	if valid_for<.10:return
	# The portal camera is dormant while the locker owns input.
	city_mask=eye.cull_mask
	captured_model=hero.model
	captured_sky=atlas.current
	captured_weather=atlas.weather
	captured_alt=alternate
	for root in [hero.model,hang.strand,stage]:
		for part in root.find_children("*","VisualInstance3D",true,false):
			if part is GeometryInstance3D or part is Light3D:
				restore_layers[part]=part.layers
				part.layers=PORTRAIT_LAYER | (part.layers&2)
	var sun=game.nyc.sun
	restore_layers[sun]=sun.layers
	sun.layers|=PORTRAIT_LAYER
	if parked:
		backdrop=parked
		parked=null
	else:
		backdrop=SubViewport.new()
		game._world_view.add_child(backdrop)
		plate_lens=Camera3D.new()
		backdrop.add_child(plate_lens)
	backdrop.size=extent
	backdrop.gui_disable_input=true
	backdrop.render_target_update_mode=SubViewport.UPDATE_ONCE
	plate_lens.cull_mask=city_mask&~(PORTRAIT_LAYER|2)
	plate_lens.fov=eye.fov
	plate_lens.near=eye.near
	plate_lens.far=eye.far
	plate_lens.keep_aspect=eye.keep_aspect
	plate_lens.global_transform=eye.global_transform
	eye.cull_mask=PORTRAIT_LAYER
	game._world_view.transparent_bg=true
	game._present.set_shader_parameter("back_city",backdrop.get_texture())
	game._present.set_shader_parameter("portrait",true)
	JavaScriptBridge.eval("performance.mark('locker-cache')")

func tick(dt: float) -> void:
	if desktop_video: return
	if rescue:
		if rescue.advance(minf(dt,.05)): finish_rescue()
		return
	age += minf(dt,.05)
	if departure >= 0.:
		# Keep the complete authored orbit, pose and reveal on one timeline.
		var duration := .68 if OS.has_feature("web") else RELEASE
		departure = minf(RELEASE,departure + minf(dt,.05)*RELEASE/duration)
	if plate.visible:
		plate.modulate.a = 1.-smoothstep(.05,.48,age)
		plate.visible = age < .48
	update_locker(dt)
	if departure >= RELEASE:
		_control()
	else:
		_hanging()
		cache_city(dt)

func update_locker(dt: float) -> void:
	if ballistic:
		ballistic.ui(dt)
		return
	if grid.visible:
		var ui_age := age + (1.63 if film_cover else 0.)
		var reveal := minf(ui_age-.7,1.18-maxf(departure,0.)*3.25)
		logo.display(panel.selected,dt,reveal,game._reduced,departure >= 0.)
		logo.material.set_shader_parameter("sheen",smoothstep(0.,1.1,fposmod(maxf(age-1.55,0.),6.)))
		grid.display(minf(ui_age-.88,reveal),dt)
		if departure > .37:
			grid.hide()
			logo.hide()

func _hanging() -> void:
	_locker_pose()
	if game.phone and size.y>size.x:
		# Fit the moving pose above the grid and ease back onto the normal
		# departure camera before handing control to traversal.
		var amount := 1.-smoothstep(0.,RELEASE,departure)
		var pelvis := hero.rig.to_global(hero.rig.get_bone_global_pose(hero.hips).origin)
		var local := eye.to_local(pelvis)
		var distance := maxf(-local.z,3.6)
		var lens := 2.*atan(3.8/distance)
		eye.fov = lerpf(eye.fov,rad_to_deg(lens),amount)
		eye.global_position += eye.global_basis*Vector3(local.x,local.y-1.83,local.z+distance)*amount

	if ballistic and film_cover and ballistic.has_method("fit_set"): ballistic.fit_set()

func _locker_pose() -> void:
	if ballistic:
		ballistic.sample()
		return
	if side_flip:
		side_flip.sample(age,clampf(departure/RELEASE,0.,1.))
		return
	var pose := PEACE + .048*sin(age*1.6)*smoothstep(.3,1.6,age)
	hang.sample_pose(lerpf(pose,hang.release_at,smoothstep(.06,RELEASE,departure)))
	var pull := smoothstep(.48,1.94,age)
	var out := smoothstep(.0,RELEASE,departure)
	# Pull clear of the rig before circling, then settle behind the shoulders.
	var arc := sin(PI * out)
	var center := HIPS + Vector3(-.33,.148,0.)*(1.-out)
	var orbit := lerp_angle(0., atan2(-exit_direction.x,-exit_direction.z), out)
	var offset := Vector3(sin(orbit),0.,cos(orbit))*(lerpf(3.63,3.85,out) + .32 * arc)
	offset.y = lerpf(.47,.99,out) + .56 * arc
	eye.global_position = EYE.lerp(center+offset,maxf(pull,out))
	eye.global_basis = Basis(ROTATION).slerp(Basis.looking_at(-offset),maxf(pull,out))
	eye.rotate_object_local(Vector3.BACK, -.046 * arc)
	var lens := LENS
	if glitch_title and size.y>0.:
		var aspect := size.aspect()
		var cover := maxf(1.,aspect/1.6) if aspect<=2.1 else 1.
		lens = rad_to_deg(2.*atan(tan(deg_to_rad(LENS*.5))/cover))
	eye.fov = lerpf(lerpf(lens,36.,pull),50.,out)

func _release_pose(feet: Vector3, pelvis: Vector3) -> void:
	if ballistic:
		ballistic.release(pelvis)
	elif side_flip:
		side_flip.release(pelvis)
	else:
		player.leave_hanging_start(feet,exit_direction)
		hang.begin_live_release(player.is_recovering_from_crane, pelvis)

func _control() -> void:
	# sample_pose sets a preview camera. Finish the actual orbit before
	# handing the view to traversal, even when the last step crossed RELEASE.
	_hanging()
	var pelvis := hero.rig.to_global(hero.rig.get_bone_global_pose(hero.hips).origin)
	var feet := pelvis - Vector3.UP * hang.idle_hips.y
	var view := eye.global_transform
	var fov := eye.fov
	# Keep the support while the player is on or near it. Retire it after
	# the opening when the camera has turned away and the route is clear.
	_retire_stage(stage, player)
	if is_instance_valid(moved_air):
		moved_air.position.y = air_y
	eye.near = original_lens.x
	eye.far = 1150. if game.nyc else original_lens.y
	var ink := eye.get_node_or_null("ComicInk")
	if ink: ink.visible = not game.nyc and game.needs_screen_pass()
	_release_pose(feet, pelvis)
	eye.global_transform = view
	eye.fov = fov
	hero.physics_interpolation_mode = pose_mode
	hero.reset_physics_interpolation()
	player.simulated = simulated
	player.set_process(true)
	game.hud_enabled = true
	game.reticle.show()
	game.status_seconds = 0.
	game.last_status = game.progress_label.text
	game.instruments.restart()
	if opening_film == "ballistic" or "--ballistic" in OS.get_cmdline_user_args():
		# Replace the shader warmup frame before the HUD first becomes visible.
		game.instruments.present(0.,hero.index,player.global_position,-eye.global_basis.z,player.velocity.length(),1.,-1)
		game.instruments.modulate.a = 0.
		game.instruments.create_tween().tween_property(game.instruments,"modulate:a",1.,.32)
	game._instrument_visibility(0.)
	if game.nyc:game.nyc.release_opening()
	game.starter = null
	if OS.has_feature("full_city_web") and not OS.has_feature("ios"):
		JavaScriptBridge.eval("document.documentElement.dataset.gameScene = 'game'")
	queue_free()

static func _retire_stage(support: Node3D, actor: Traversal) -> void:
	var tree := support.get_tree()
	await tree.create_timer(4.31).timeout
	while is_instance_valid(support) and is_instance_valid(actor):
		var offset := actor.global_position - ROOF
		var nearest := ROOF + offset.clamp(Vector3(-DECK.x*.5,-ROOF.y,-DECK.z*.5),Vector3(DECK.x*.5,0.,DECK.z*.5))
		if actor.global_position.distance_squared_to(nearest) > 24.**2 and actor.camera.is_position_behind(nearest):
			support.queue_free()
			return
		await tree.create_timer(.5).timeout

func _set_plate(name_tag: String) -> bool:
	var img := Image.load_from_file(OS.get_executable_path().get_base_dir().path_join("City/"+name_tag+".jpg"))
	if img == null or img.is_empty(): return false
	preview.texture = ImageTexture.create_from_image(img)
	return true

func preview_film() -> bool:
	preview = TextureRect.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if not _set_plate(OS.get_environment("CITY_PLATE")):
		preview.free()
		preview = null
		return false
	add_child(preview)
	move_child(preview,0)
	game._phone_display.hide()
	if OS.has_environment("SIMULATOR_UDID"):
		# The simulator rasterizes every pixel of the full noise shader on CPU.
		var scan := Shader.new()
		scan.code = """shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform bool straight_alpha;
uniform float pulse = 1.;
uniform vec4 tile;
uniform float elapsed;
void fragment() {
	vec4 c = texture(TEXTURE,UV);
	if (straight_alpha) c.rgb *= c.a;
	float head = 1.0 - smoothstep(0.,.05,abs(UV.x - (elapsed-.75)*3.5));
	c.rgb += vec3(.04,.38,.48)*c.a*head;
	COLOR = c;
}"""
		grid.material.shader = scan
		logo.material.shader = scan
		logo.material.set_shader_parameter("straight_alpha",true)
	preview.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return true
