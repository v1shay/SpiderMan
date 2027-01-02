extends Node3D

const QuickLocker = preload("res://quick_locker.gd")
const SuitScan = preload("res://suit_scan.gd")
const CraneStart = preload("res://crane_start.gd")
const Atmospheres = preload("res://city_atmosphere.gd")
const Street = preload("res://street.gd")
const Traversal = preload("res://traversal.gd")
const Hero = preload("res://hero_pose.gd")
const HangDismount = preload("res://hang_dismount.gd")
const Effects = preload("res://edges.gdshader")
const AdaptiveResolution = preload("res://adaptive_resolution.gd")
const WebQuality = preload("res://web_quality.gd")

const ANIMATION_SETTINGS := "user://animation_settings.cfg"
const CHARACTER_SHORTCUTS := ["1", "2", "3", "9", "4", "6", "7", "−", "8", "0", "=", "", "", "5", "", "", "", "", "", "", "", "", "", "", "", "", ""]
const PRACTICE_SPOTS := [
	["Wall run", Vector3(-6.3889, 1.3929, -130.1061), 1.6011],
	["Thread turbine", Vector3(166.3722, 199.2252, 419.4363), -3.1119, "Press B"],
	["Bench hurdle", Vector3(342.1882, 2.7005, 70.1994), 0.0],
	["Standing mantle", Vector3(-263.4725, 81.5875, -175.2035), PI * .5],
	["Apartment ladder", Vector3(-541.3716, -4.8478, -477.0902), -1.03795685],
	["Barrier hurdle", Vector3(567.4413, -4.9, 752.4905), 0.0],
	["Crate hurdle", Vector3(-774.9597, -4.9, -204.9382), PI * .5],
	["Planter hurdle", Vector3(-846.7272, -4.9, -245.8898), 0.0],
	["Apartment balcony", Vector3(-99.9581, -.2152, -733.5289), 2.1036358],
]
const CREAM := Color("#fff1d8")
const GOLD := Color("#ffbf73")
const CYAN := Color("#91f5ec")
const MUTED := Color("#bac6d9")
const PANEL := Color("#151c2be9")

@export var full_city := false

var city: Street
var player: Traversal
var title_label: Label
var progress_label: Label
var speed_label: Label
var phase_label: Label
var performance_label: Label
var performance_detail: Label
var _frame_samples := PackedFloat32Array()
var _sample_begin := 0
var _last_frame := 0
var _render_scale_cooldown := 0
var _quality := WebQuality.new()
var _frame_clock: JavaScriptObject
var _work_start := 0
var _work_seconds := 0.
var _screen_quad: MeshInstance3D
var _present: ShaderMaterial
var _verse_lead := preload("res://verse_lead.gd").new()
var _marks := preload("res://comic_marks.gd").new()
var _effects_layer: ColorRect
var _settings_callback: JavaScriptObject
var _display_limit := 60
var _auto_ceiling := 60
var _cadence_slack := 0.
var _vignette := true
var _camera_amount := 1.
var _blur_amount := 1.
var _reduced := false
var _rotate_sky := true
var _reflections := true
var _paper := true
var _stepped := false
var _detail_bias := 0.
var _lens_offset := 0.
var _world_view: SubViewport
var _resolution: AdaptiveResolution
var _target_fps := 60
var _automatic_fps := false
var _over_budget := 0.
var _stable_seconds := 0.
var _retry_delay := 10.
var _range_pressure := 0.
var _applied_scale := 1.0
var _last_resize_msec := 0
var _hud_refresh := 0.0
var _practice_index := -1
var _practice_loading := false
var _clip_names: Dictionary[String, String] = {}
var aid_label: Label
var lookup_label: Label
var hints: Control
var card: PanelContainer
var reticle: Control
const TraversalPrompt = preload("res://traversal_prompt.gd")
const SpideySense = preload("res://spidey_sense.gd")
var spidey_sense: SpideySense
var nyc
var rifts: Node3D
var point_prompt: TraversalPrompt
var zip_prompt: TraversalPrompt
var thread_prompt: TraversalPrompt
var grind_prompt: TraversalPrompt
var sling_prompt: Label
var promo: Control
var menu: Control
var browser_panel: Control
var browser_count: Label
var character_picker: OptionButton
var animation_picker: OptionButton
var clip_picker: OptionButton
var replay_clip: Button
var hang_dismount: HangDismount
var search: LineEdit
var sky_picker: OptionButton
var fx: ShaderMaterial
var catalog: Array = []
var ready_for_play := false
var hud_enabled := true
const SignalHud = preload("res://signal_hud.gd")
var instruments: SignalHud
var starter: CraneStart
var quick_locker: QuickLocker
var suit_scan: SuitScan
var _hold_web_locker := false
var preparing_street := false
var _light_start := false
var phone := false
var ios_game := OS.has_feature("ios") and OS.has_feature("full_city_web")
var native_pad: CanvasLayer
var _world_display: TextureRect
var _phone_display: TextureRect
var _phone_input: JavaScriptObject
var _priming_locker := false
var _reveal_locker: JavaScriptObject
var _web_look: JavaScriptObject
var _inspect_in := 0.
var _pickup_hint := ""
var status_seconds := 0.0
var last_status := ""
var paused := false
var browser_open := false
var training_seconds := 0.0
var reticle_fade := 0.0
var wind_phase := 0.0
var _flow := Vector3.ZERO
var _focus := Vector2(.5, .5)
var web_character_loading := false
var _venom_catalog: Array[Dictionary] = []
var _gameplay_catalog: Array[Dictionary] = []

func _warm_native_locker() -> Array[Resource]:
	const Stream = preload("res://city_stream.gd")
	var paths := [Stream.ROOT + "skyline.scn", "res://libraries/peter.res",
		"res://characters/%s.glb" % Hero.CHARACTERS[1], "res://rail_art/styles.res",
		"res://assets/signal/peace.res"]
	for kind in preload("res://thread_sites.gd").PARTS:
		paths.append("res://assets/thread/%s.res" % kind)
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Stream.INDEX))
	var center := Stream.key_at(CraneStart.HIPS)
	for row: Array in index.cells:
		var offset := Vector2i(int(row[0]), int(row[1])) - center
		if absi(offset.x) <= 1 and absi(offset.y) <= 1:
			paths.append(Stream.ROOT + str(row[2]))
	var requests: Array[String] = []
	for path: String in paths:
		if ResourceLoader.load_threaded_request(path) == OK:
			requests.append(path)
	var resources: Array[Resource] = []
	for path in requests:
		resources.append(ResourceLoader.load_threaded_get(path))
	return resources

func _ready() -> void:
	if OS.has_feature("web"):CraneStart.locate_deck()
	if OS.has_feature("full_city_web"):
		full_city = true
		# A slow asset upload should not cascade into a burst of catch-up physics ticks.
		Engine.max_physics_steps_per_frame = 3
		# Limit drawing while the startup shaders and city assets are warming.
		Engine.max_fps = 0 if OS.has_feature("web") else 30
		if ios_game and OS.has_environment("CITY_FILM"):
			# AVPlayer owns the window until the selector has drawn. Let
			# UIKit submit its first frame before building the city.
			RenderingServer.render_loop_enabled = false
			var start_deadline := Time.get_ticks_msec()+350
			while not OS.has_environment("CITY_PLAYING") and Time.get_ticks_msec()<start_deadline:
				await get_tree().process_frame
		_make_world_view()
		# Let the browser paint the film between expensive single-threaded
		# setup phases. Never render a partially constructed world.
		_world_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		# The first post-draw can fire inside engine.start itself.
		if not ios_game:
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
	var open_locker := full_city and get_tree().current_scene == self and not "--skip-locker" in OS.get_cmdline_user_args()
	# Pin independent resources until their consumers take ownership in _ready.
	var warm: Array[Resource] = []
	if open_locker and not OS.has_feature("full_city_web") and not OS.has_feature("web"):
		warm = _warm_native_locker()
	install_controls()
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
	for entry: Dictionary in catalog:
		_clip_names[entry.id] = entry.name
	city = Street.new()
	city.full_city = full_city
	if open_locker or OS.has_feature("full_city_web"):
		city.browser_start = CraneStart.HIPS
	get_window().title = str(ProjectSettings.get_setting("application/config/name"))
	if full_city and not _world_view:
		get_viewport().scaling_3d_scale = 1.0
	var world_parent: Node = _world_view if _world_view != null else self
	world_parent.add_child(city)
	if city.web_packs:
		city.web_packs.loading_cover = true
		if not OS.has_feature("web") and not city.web_packs.defer_detail:
			city.web_packs.fetch("city-shared")
		if not ios_game: await RenderingServer.frame_post_draw
	await get_tree().physics_frame
	city.stage_course()
	if not ios_game: await get_tree().physics_frame
	# A wardrobe tag includes the edit style. Standalone shoots can still use the title flags.
	var intro_args := OS.get_cmdline_user_args()
	var wardrobe := "final_swing" if "--snow-title" in intro_args else ("tasm1" if "--storm-title" in intro_args else "")
	if ios_game:
		wardrobe = OS.get_environment("CITY_SUIT")
		if wardrobe.is_empty() and FileAccess.file_exists("user://last-suit"):
			wardrobe = FileAccess.get_file_as_string("user://last-suit")
	for arg in intro_args:
		if arg.begins_with("--suit=") and arg.trim_prefix("--suit=") in Hero.CHARACTERS:
			wardrobe = arg.trim_prefix("--suit=")
	# Build the opening rig once. Its pack is requested alongside the engine.
	if OS.has_feature("web"):
		wardrobe=str(JavaScriptBridge.eval("document.documentElement.dataset.filmSuit || ''"))
	var initial_suit := 1
	if OS.has_feature("web") and city.web_packs:
		city.web_packs.groups["character-peter"]=JavaScriptBridge.get_interface("window").peterPack
		if wardrobe not in Hero.CHARACTERS:wardrobe="peter"
	if (ios_game or city.web_packs) and wardrobe in Hero.CHARACTERS:
		var model_path := "res://characters/%s.glb" % wardrobe
		if ResourceLoader.exists(model_path) or (city.web_packs and await city.web_packs.fetch("character-"+wardrobe)):
			initial_suit = Hero.CHARACTERS.find(wardrobe)
	if OS.has_feature("web") and city.web_packs and initial_suit==1 and not ResourceLoader.exists("res://characters/peter.glb"):
		if not await city.web_packs.fetch("character-peter"):
			JavaScriptBridge.get_interface("window").smv2Failure("Opening suit unavailable. Check your connection and reload.")
			return
	player = Traversal.new()
	world_parent.add_child(player)
	player.configure(city, initial_suit)
	if city.mirror: city.mirror.track(player)
	var settings := ConfigFile.new()
	settings.load(ANIMATION_SETTINGS)
	_apply_animation_set(bool(settings.get_value("traversal", "venom_only", false)))
	hang_dismount = HangDismount.new()
	world_parent.add_child(hang_dismount)
	city.attach_print(player.camera)
	_screen_quad = player.camera.get_node("ComicInk")
	_build_hud()
	if full_city and wardrobe in Hero.CHARACTERS and player.hero.index != Hero.CHARACTERS.find(wardrobe):
		await select_character(Hero.CHARACTERS.find(wardrobe), false)
	if _resolution:
		_apply_quality()
		if phone: player.camera.far = 213.
	var web_beta := OS.has_feature("full_city_web")
	if web_beta:
		if not ios_game: await RenderingServer.frame_post_draw
		# The film hides these shader warmups. Keep the camera aspect while
		# avoiding full-screen fragment work until the first visible locker draw.
		if open_locker and not ios_game and _world_view.size.x > 640:
			_world_view.size = Vector2i(Vector2(_world_view.size) * (640. / _world_view.size.x))
		_world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if city.stream and city.web_packs and open_locker and not city.web_packs.defer_detail:
			city.stream.warm_approach(CraneStart.STREET, [])
		# Compile the actual first-swing materials on every tier. Deferring
		# these on low-end machines causes a large stall *during* the jump.
		if phone and not ios_game:
			# Reuse the initial city draw for the first visible strand and HUD.
			# Don't instantiate the desktop traffic/rail banks to warm them.
			var view := player.camera.global_transform
			instruments.restart()
			instruments.present(1.8, player.hero.index, player.global_position, -view.basis.z, 0., 1., -1)
			player.web.prepare_surface(view * Vector3(-.32,-.22,-1.2), view * Vector3(.34,.35,-2.6))
			await RenderingServer.frame_post_draw
			player.web.clear_visual()
		elif not phone and (not open_locker or ios_game):
			await _warm_web_rendering()
		if ios_game: RenderingServer.render_loop_enabled = true
		_hold_web_locker = open_locker
		if open_locker:
			start_locker()
			if OS.has_feature("web"):
				# The wardrobe only needs its live rig and UI. Give it a real
				# full-resolution draw before any city dependencies are requested.
				preparing_street=true
				_resize_world_view()
				starter.reveal_menu()
				starter.tick(.016)
				await RenderingServer.frame_post_draw
				# Commit the scan and cached UI viewports before parking the
				# renderer. Otherwise the last film frames pay for first use.
				await RenderingServer.frame_post_draw
				_publish_locker()
				JavaScriptBridge.get_interface("window").beginStreetPack39()
				JavaScriptBridge.get_interface("window").beginStreet34()
				var street_pack=JavaScriptBridge.get_interface("window").streetPack34
				city.web_packs.groups["street34"]=street_pack
				var page39=JavaScriptBridge.get_interface("window")
				city.web_packs.groups["gameplay"]=page39.gameplayBank
				city.web_packs.groups["contacts39"]=page39.contacts39
				city.web_packs.groups["population39"]=page39.population39
				# Keep streaming through early reveal. Only park the renderer under cover.
				if _hold_web_locker:
					RenderingServer.render_loop_enabled = false
					Engine.max_fps = 0
				var opening_groups := ["street34","contacts39"]
				city.web_packs.groups["print_paper"]=page39.printPaper
				if int(page39.smv2CityStyle)==4: opening_groups.append("print_paper")
				for group39 in opening_groups:
					await opening_checkpoint()
					if not await _mount_opening_pack(group39):return
					await get_tree().process_frame
				page39.beginMotionBank()
				player.thread_gap.gardens.streaming_enabled=false
				JavaScriptBridge.eval("performance.mark('locker-city-start')")
				await opening_checkpoint()
				await deploy_city()
				await opening_checkpoint()
				JavaScriptBridge.eval("performance.mark('locker-city-built')")
				# Only the small shader viewport needs a new scene per sample.
				if _hold_web_locker:
					_world_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
					_world_display.hide()
					starter.hide()
				RenderingServer.render_loop_enabled = true
				# Decode the street finish alongside shader preparation. It is
				# optional and never a dependency of the locker or Play.
				city.web_packs.groups["street_detail"]=page39.streetDetail
				nyc.stream_surface_detail()
				await nyc.prepare_opening()
				_world_display.show()
				starter.show()
				await opening_checkpoint()
				if _hold_web_locker:RenderingServer.render_loop_enabled=false
				if not await _mount_opening_pack("gameplay"):return
				await opening_checkpoint()
				player.hero.mount_gameplay()
				# Restore full pixels before the live departure.
				if _hold_web_locker and _world_view.size.x > 640:
					_world_display.hide()
					starter.hide()
					_world_view.size = Vector2i(Vector2(_world_view.size) * (640. / _world_view.size.x))
				RenderingServer.render_loop_enabled=true
				_world_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
				# Keep secondary models off the wire until the traversal bank is mounted.
				player.thread_gap.gardens.streaming_enabled=true
				if not phone: player.prepare_dash()
				city.web_packs.groups["fleet_detail"]=page39.fleetDetail
				city.web_packs.groups["terrain_detail"]=page39.terrainDetail
				await opening_checkpoint()
				JavaScriptBridge.eval("performance.mark('locker-motion-ready')")
			if ios_game:
				# Keep the scan finish but put its invisible lead-in behind AVPlayer.
				starter.update_locker(0.)
				if OS.has_environment("SIMULATOR_UDID") or OS.has_environment("CITY_SHORT_BUDGET"):
					if starter.preview_film():
						OS.set_environment("CITY_PREVIEW","1")
						_world_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
			if not phone and _hold_web_locker and not ios_game:
				await _warm_web_rendering()
			if not phone and (ios_game or _hold_web_locker):
				await _warm_departure()
			# Submit the actual locker at the selected size before signalling ready.
			if not ios_game:
				_resize_world_view()
				_world_display.show()
				starter.show()
			await RenderingServer.frame_post_draw
		if ios_game:
			native_pad = load("res://iphone_controls.gd").new()
			add_child(native_pad)
			native_pad.setup(self)
			# Match the film to an already-rendered locker. Hold the pose
			# without rendering underneath a hardware-decoded video.
			if OS.has_environment("CITY_FILM"):
				_world_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
				RenderingServer.render_loop_enabled = false
				OS.set_environment("CITY_LOCKER_READY","1")
				var deadline := Time.get_ticks_msec()+33000
				while not OS.has_environment("CITY_REVEALED") and Time.get_ticks_msec()<deadline:
					await get_tree().process_frame
				RenderingServer.render_loop_enabled = true
				if not starter or not starter.preview:
					_world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			ready_for_play = true
			_hold_web_locker = false
			if city.web_packs: city.web_packs.loading_cover = false
			Engine.max_fps = _frame_limit()
			if OS.get_environment("SMV2_PROBE") in ["1","play"] and starter:
				_probe_locker()
			return
		if not open_locker:_publish_locker()
		if _hold_web_locker and not starter.play_when_ready:
			_world_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
			RenderingServer.render_loop_enabled=false
		elif open_locker and OS.has_feature("web") and starter.play_when_ready:
			_hold_web_locker = false
			city.web_packs.loading_cover = false
			Engine.max_fps = _frame_limit()
			JavaScriptBridge.get_interface("window").smv2ReleaseLocker()
		preparing_street=false
		if starter:starter.street_prepared()
		if open_locker and nyc and OS.has_feature("web"):
			# Expand the horizon only once the departure is ready.
			JavaScriptBridge.eval("performance.mark('departure-ready');window.dispatchEvent(new Event('smv2-departure-ready'));window.expandHorizon76()")
		if not phone and not open_locker: player.prepare_dash()
		return
	ready_for_play = true
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if open_locker:
		start_locker()

func opening_checkpoint() -> void:
	if not _hold_web_locker:
		while not starter.play_when_ready and (starter.busy or _frame_clock.smv2Browsing()):
			await get_tree().process_frame
		if not starter.play_when_ready:return
		_hold_web_locker = true
		city.web_packs.loading_cover = true
		# Preserve the actual selected locker frame across offscreen warm-up.
		await RenderingServer.frame_post_draw
		_frame_clock.smv2HoldLocker()

func _mount_opening_pack(group: String) -> bool:
	for attempt in 4:
		if await city.web_packs.fetch(group):return true
		if attempt<3:await get_tree().create_timer(1.85).timeout
	RenderingServer.render_loop_enabled=true
	JavaScriptBridge.get_interface("window").smv2Failure("Could not mount "+group+". Check the connection and reload.")
	return false

func _locker_painted() -> void:
	JavaScriptBridge.eval("window.dispatchEvent(new Event('smv2-locker-painted'))")

func _publish_locker() -> void:
	_reveal_locker = JavaScriptBridge.create_callback(func(_args: Array) -> void:
		if not hud_enabled:instruments.hide()
		_priming_locker = not _args.is_empty() and _args[0] == true
		# The film can finish after the locker has already drawn underneath it.
		# Unlock input without repeating layout, posing or first-frame work.
		if not _hold_web_locker: return
		RenderingServer.render_loop_enabled = true
		_hold_web_locker = false
		_world_display.show()
		starter.reveal_menu()
		_resize_world_view()
		RenderingServer.frame_post_draw.connect(_locker_painted,CONNECT_ONE_SHOT)
		if city.web_packs: city.web_packs.loading_cover = false
		_world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		# Display calibration may complete between world creation and settings binding.
		_read_target(_frame_clock)
		Engine.max_fps = _frame_limit())
	_web_look = JavaScriptBridge.create_callback(func(args: Array) -> void:
		if ready_for_play and not starter and not paused and not player.ui_pointer:
			_steer_camera(Vector2(float(args[0]), float(args[1]))))
	var window := JavaScriptBridge.get_interface("window")
	window.smv2RevealLocker = _reveal_locker
	window.smv2Look = _web_look
	if phone:
		_phone_input = JavaScriptBridge.create_callback(_phone_event)
		window.smv2Touch = _phone_input
	ready_for_play = true
	if _hold_web_locker: RenderingServer.render_loop_enabled = false
	JavaScriptBridge.eval("window.dispatchEvent(new Event('smv2-ready'))")

func start_locker() -> void:
	if starter or not full_city: return
	starter = CraneStart.new()
	instruments.get_parent().add_child(starter)
	starter.begin(self)

func _warm_web_rendering() -> void:
	# Draw the portrait, strand and traffic shaders behind the loading overlay.
	var eye := player.camera.global_transform
	instruments.restart()
	instruments.present(1.8, player.hero.index, player.global_position, -eye.basis.z, 0., 1., -1)
	player.web.prepare_surface(eye * Vector3(-.32, -.22, -1.2), eye * Vector3(.34, .35, -2.6))
	player.grind.warm_web_effects(eye)
	if city.street_life and city.web_packs:
		await city.street_life.warm_web_rendering(eye)
	else:
		await RenderingServer.frame_post_draw
	player.web.clear_visual()
	player.grind.clear_web_warmup()

func _warm_departure() -> void:
	# Exercise the real unoccluded draw variants while the loading cover is
	# still up. An invisible mesh won't compile its WebGL programs.
	var eye := player.camera
	var ink := eye.get_node_or_null("ComicInk")
	if ink: ink.visible = nyc == null and needs_screen_pass()
	var rails = player.grind.rails
	var sample := MultiMeshInstance3D.new()
	var bank := MultiMesh.new()
	bank.transform_format = MultiMesh.TRANSFORM_3D
	bank.use_custom_data = true
	bank.mesh = rails.rod
	bank.instance_count = 1
	bank.set_instance_transform(0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.1),Vector3.ZERO))
	sample.multimesh = bank
	eye.add_child(sample)
	sample.position = Vector3(0.,0.,-2.)
	# Point down the opening route so the first draw of rooftop and
	# street materials doesn't interrupt the swing.
	eye.global_position = CraneStart.HIPS + Vector3(3.,-6.,-5.)
	eye.look_at(CraneStart.STREET + Vector3(0.,30.,0.))
	eye.fov = 83.
	await RenderingServer.frame_post_draw
	# A rail's final profile may still be in flight. Prime its exact
	# shader with a tiny valid path and texture array independently.
	var rail_material := ShaderMaterial.new()
	rail_material.shader = preload("res://rail_art/live.gdshader")
	var points := Image.create_empty(2, 1, false, Image.FORMAT_RGBAF)
	points.set_pixel(1, 0, Color(1.,0.,0.))
	rail_material.set_shader_parameter("rail_paths", ImageTexture.create_from_image(points))
	var texture := Texture2DArray.new()
	texture.create_from_images([Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)])
	for parameter in ["plate","grain","gloss"]:
		rail_material.set_shader_parameter(parameter, texture)
	bank.set_instance_custom_data(0, Color(0.,1.,0.,0.))
	sample.material_override = rail_material
	await RenderingServer.frame_post_draw
	sample.queue_free()
	# The orbit exposes road and instanced buildings under both the
	# portrait rim and the gameplay sun. Neither endpoint covers both.
	if nyc and not _hold_web_locker:
		if ink: ink.hide()
		starter._hanging()
		return
	if nyc and _hold_web_locker:
		# Approach paving may still be in the worker. Submit the actual
		# road materials in the main shadow viewport without waiting on tiles.
		var patches: Array[MeshInstance3D] = []
		for surface in nyc.materials:
			var patch := MeshInstance3D.new()
			patch.mesh = QuadMesh.new()
			patch.material_override = surface
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			patch.scale = Vector3.ONE * .04
			eye.add_child(patch)
			patch.position = Vector3(0.,0.,-2.)
			patches.append(patch)
		for phase in [.19, .36, .56]:
			if not _hold_web_locker:break
			starter.sample_departure(phase)
			await RenderingServer.frame_post_draw
		for patch in patches:patch.free()
		if not _hold_web_locker:
			if ink: ink.hide()
			starter._hanging()
			return
		# Submit actual HUD materials while covered. present() alone
		# updates the controls but a hidden CanvasItem never draws.
		player.hero.prepare_venom("idle")
		instruments.show()
	starter.sample_departure(1.)
	if city.mirror and (city.mirror.enabled or (nyc and _reflections and _quality.mode != WebQuality.POLY)):
		var mirror_was_enabled:bool=city.mirror.enabled
		city.mirror.enabled=true
		city.mirror.warm_departure(eye, CraneStart.STREET)
		city.mirror.enabled=mirror_was_enabled
	await RenderingServer.frame_post_draw
	if nyc and not hud_enabled:instruments.hide()
	if ink: ink.hide()
	starter._hanging()

func _make_world_view() -> void:
	# Let the control canvas follow the browser aspect without stretching the world.
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	# Keep the canvas and interface at display size while resizing the 3D scene.
	var browser := JavaScriptBridge.get_interface("window")
	_frame_clock = browser
	if browser:
		_tracker_callback = JavaScriptBridge.create_callback(_tracker_action)
		browser.smv2TrackerAction = _tracker_callback
	phone = ios_game or browser != null and browser.smv2Phone == true
	if phone:
		_reflections = false
		# Avoid a spiral of catch-up ticks after a slow WebKit frame.
		Engine.max_physics_steps_per_frame = 2
	if browser and browser.smv2Saver==true:_reflections=false
	_light_start = ios_game or browser != null and browser.smv2LightStart == true
	var preferred_width := 1600.0 if ios_game else 1280.0
	if ios_game and OS.has_environment("SIMULATOR_UDID"): preferred_width = 560.0
	native_render = OS.has_feature("web")
	if native_render:
		preferred_width = get_window().size.x
	if ios_game: _automatic_fps = true
	if browser and browser.smv2TargetFPS != null:
		_read_target(browser)
	var mode:int = WebQuality.POLY if ios_game else NYC_QUALITY[clampi(int(browser.smv2CityStyle),0,7)]
	_quality.reset(maxi(0, mode))
	_specialize_phone(_quality.mode == WebQuality.POLY)
	RenderingServer.global_shader_parameter_set("web_quality_mode", _quality.mode)
	get_tree().physics_frame.connect(_begin_work)
	get_tree().process_frame.connect(_begin_work)
	RenderingServer.frame_post_draw.connect(_end_work)
	_resolution = AdaptiveResolution.new(preferred_width / maxf(1.0, get_window().size.x), _target_fps, _cadence_slack)
	_world_view = SubViewport.new()
	_world_view.own_world_3d = true
	_world_view.gui_disable_input = true
	_world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_viewport().disable_3d = true
	_resize_world_view()
	add_child(_world_view)
	get_window().size_changed.connect(_resize_world_view)
	var display := TextureRect.new()
	_world_display = display
	if not phone and OS.has_feature("web"):
		JavaScriptBridge.eval("document.documentElement.dataset.direct233=1")
		RenderingServer.viewport_set_render_direct_to_screen(get_window().get_viewport_rid(),true)
	_present = ShaderMaterial.new()
	_present.shader = preload("res://shaders/web_present.gdshader")
	display.material = null if phone and mode == WebQuality.POLY else _present
	if phone: _phone_display = display
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.texture = _world_view.get_texture()

var native_render=false
var scene_tier:=0.
var applied_pressure:=0.
func _web_scale() -> float:
	if not _frame_clock or not ready_for_play or paused: return 1.
	var desired: Variant = _frame_clock.smv2WorldScale
	return clampf(float(desired), .25, 1.) if desired != null else 1.

func _resize_world_view() -> void:
	_refresh_pause_preview()
	var extent := get_window().size
	if extent.x < 2 or extent.y < 2: return
	if native_render:
		_world_view.scaling_3d_scale = 1.
		_resolution.scale = _web_scale()
	_applied_scale = snappedf(_resolution.scale, 1. / 64. if native_render else .03125)
	if _applied_scale != 1.:
		var pixels := Vector2(extent) * _applied_scale
		extent = Vector2i(maxi(8, roundi(pixels.x / 8.) * 8), maxi(8, roundi(pixels.y / 8.) * 8))
	if _world_view.size != extent:
		_world_view.size = extent
		_last_resize_msec = Time.get_ticks_msec()
	if native_render:
		# The regular performance report arrives a second late and skips the locker.
		var stats: JavaScriptObject = JavaScriptBridge.get_interface("document").documentElement.dataset
		stats.worldWidth = str(_world_view.size.x)
		stats.worldHeight = str(_world_view.size.y)
		stats.internalScale = str(_applied_scale * _world_view.scaling_3d_scale)

func _begin_work() -> void:
	if _work_start == 0:
		_work_start = Time.get_ticks_usec()

func _end_work() -> void:
	if _last_frame and player and player.camera:
		var view := player.camera.get_camera_transform()
		if view != _camera_sample:
			_camera_changes += 1
			_camera_sample = view
	if _work_start:
		_work_seconds = (Time.get_ticks_usec() - _work_start) * .000001
		_work_start = 0

func uses_ink() -> bool:
	return _quality.mode == WebQuality.COMIC or _quality.mode >= WebQuality.NOIR

func needs_screen_pass() -> bool:
	return uses_ink() or (_quality.mode == WebQuality.REALISM and _reflections)

func _read_target(browser: JavaScriptObject) -> void:
	_display_limit = int(browser.smv2Refresh)
	_auto_ceiling = int(browser.smv2TargetFPS)
	_target_fps = _auto_ceiling
	_automatic_fps = browser.smv2AutoFPS == true
	_update_cadence()

func _update_cadence() -> void:
	if phone:
		Engine.physics_ticks_per_second = 30 if _target_fps == 30 else 60
	# 45 on 60 Hz, for example, necessarily alternates one and two refreshes.
	# Count only delays beyond that pattern as rendering pressure.
	var slow := ceilf(float(_display_limit) / _target_fps) / _display_limit
	_cadence_slack = maxf(0., slow - 1. / _target_fps)

func _frame_limit() -> int:
	var browser := JavaScriptBridge.get_interface("window")
	if browser and browser.smv2PaceFrames and browser.smv2PaceFrames(_target_fps):
		return 0
	if browser and native_render and _automatic_fps:
		return 0
	return _target_fps

# Browser settings are HTML over a frozen scene. Keep the engine processing
# input and async requests, but redraw only for setting and size changes.
var _pause_preview_until := 0
func _refresh_pause_preview() -> void:
	if native_render and paused and not browser_open:
		RenderingServer.render_loop_enabled = true
		_pause_preview_until = Time.get_ticks_msec() + 300

func _settings_action(args: Array) -> void:
	_refresh_pause_preview()
	var key := str(args[0])
	var value := int(args[1])
	if key.begins_with("camTune"):
		player.follow_camera.tune(int(key.trim_prefix("camTune")),value)
		return
	var browser := JavaScriptBridge.get_interface("window")
	if nyc and _nyc_setting(key,value):return
	match key:
		"cameraProfile": player.follow_camera.choose_profile(value)
		"style":
			_quality.reset(NYC_QUALITY[clampi(value,0,7)])
			RenderingServer.global_shader_parameter_set("web_quality_mode", _quality.mode)
			_apply_quality()
		"fps":
			_read_target(browser)
			_quality.reset(_quality.mode)
			_reset_frame_budget(1. if native_render else _applied_scale)
			_resize_world_view()
		"sky": _pick_atmosphere(value)
		"brightness": city.set_sky_adjustment(city.sky_rotation, value * .01)
		"rotation": city.set_sky_adjustment(value, city.sky_exposure)
		"animation":
			_choose_animation_set(value)
			animation_picker.select(value)
		"detail":
			_detail_bias = value * .25
			_apply_detail_pressure()
		"cadence":
			_stepped = value == 1
			_apply_motion()
		"paper":
			_paper = value == 1
			if nyc:_nyc_material_options()
			_apply_quality()
		"vignette":
			_vignette = value == 1
			_apply_quality()
		"reflection":
			_reflections = value == 1
			if nyc:_nyc_material_options()
			_apply_quality()
		"motion":
			_camera_amount = clampf(value * .01,0.,1.)
			_apply_motion()
		"blur": _blur_amount = clampf(value * .01,0.,1.)
		"drift":
			_rotate_sky = value == 1
			if nyc:nyc.atlas.auto_rotate=_rotate_sky and not _reduced
		"reduced":
			_reduced = value == 1
			if nyc:nyc.atlas.auto_rotate=_rotate_sky and not _reduced
			_apply_motion()
		"fov":
			player.camera.fov = clampf(player.camera.fov + value - _lens_offset, 38., 116.)
			_lens_offset = value
			player.lens_offset = _lens_offset
		"hud": hud_enabled = value == 1
		"meter": instruments.performance_readout.visible = value == 1
		"resume": _set_overlay(false, false)
		"clips": _set_overlay(true, true)
		"roof":
			player.respawn(false)
			_set_overlay(false, false)
		"quit": get_tree().quit()

func _reset_frame_budget(scale: float) -> void:
	Engine.max_fps = _frame_limit()
	_resolution = AdaptiveResolution.new(scale, _target_fps, _cadence_slack)
	_over_budget = 0.
	_stable_seconds = 0.
	_retry_delay = 10.
	_last_frame = 0
	_apply_quality()

func _apply_motion() -> void:
	player.hero.stepped_air = _quality.mode not in [WebQuality.VERSE,WebQuality.ULTIMATE] and _stepped and not _reduced and uses_ink()
	player.follow_camera.print_lens = uses_ink() and not _reduced
	player.follow_camera.motion = 0. if _reduced else _camera_amount

# Keep the same material resources and texture bindings. Let drivers
# eliminate glass, ink and parallax branches for low-poly phone sessions.
var _flat_phone := false
func _specialize_phone(flat:bool) -> void:
	if not phone or flat == _flat_phone: return
	_flat_phone = flat
	const TAG := "#define PHONE_FLAT\n"
	for shader:Shader in [preload("res://shaders/facade.gdshader"),preload("res://shaders/city_distance.gdshader"),preload("res://shaders/comic_web_surface.gdshader"),preload("res://shaders/comic_web_cutout.gdshader")]:
		var src := shader.code.trim_prefix(TAG)
		shader.code = TAG+src if flat else src

var _phone_rift: ShaderMaterial

func current_rift_style() -> int:
	if _phone_rift and _phone_display.material == _phone_rift:
		return _phone_rift.get_shader_parameter("style")
	return _quality.mode

func apply_rift_style(index: int) -> void:
	# Keep the flat phone pipelines and their performance budget. Grade
	# the existing display blit instead of recompiling every city shader.
	if _phone_display and _quality.mode == WebQuality.POLY:
		if not _phone_rift:
			_phone_rift = ShaderMaterial.new()
			_phone_rift.shader = preload("res://shaders/phone_rift.gdshader")
		_phone_rift.set_shader_parameter("style",index)
		_phone_display.material = _phone_rift
		return
	_quality.reset(index)
	RenderingServer.global_shader_parameter_set("web_quality_mode",index)
	if _present:
		_apply_quality()
	else:
		city._print.set_shader_parameter("rift_style",index)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.smv2PortalStyle?.(%d)" % index)

func _apply_quality() -> void:
	_apply_motion()
	var mode := _quality.mode
	_specialize_phone(mode == WebQuality.POLY)
	if _phone_display: _phone_display.material = null if mode == WebQuality.POLY else _present
	if city.mirror:
		city.mirror.enabled = _reflections and mode != WebQuality.POLY
		RenderingServer.global_shader_parameter_set("city_reflections", city.mirror.enabled)
	_screen_quad.visible = nyc == null and needs_screen_pass()
	_present.set_shader_parameter("travel_blur", 0.)
	city._print.set_shader_parameter("travel_blur", 0.)
	city._print.set_shader_parameter("reflections_enabled", _reflections)
	city._print.set_shader_parameter("newsprint", Street.NEWSPRINT)
	_effects_layer.visible = _vignette and fx != _present and not (phone and mode == WebQuality.POLY)
	if fx == _present:
		fx.set_shader_parameter("ink_opacity", _effects_layer.modulate.a if _vignette else 0.)
	city._print.set_shader_parameter("paper_enabled", _paper)
	if not ios_game:
		JavaScriptBridge.get_interface("document").documentElement.dataset.graphicsMode = str(JavaScriptBridge.get_interface("window").smv2Mode)
	_apply_detail_pressure()

func _apply_detail_pressure() -> void:
	var weight := clampf(maxf(_quality.detail, .42 * smoothstep(60., 120., _target_fps)) + _detail_bias, 0., 1.)
	if phone: weight = maxf(weight,.88)
	if _light_start and _quality.mode == WebQuality.POLY: weight = maxf(weight, .78)
	if native_render:
		# Native drawing buffer and scene complexity are independent.
		weight=maxf(scene_tier,snappedf(_quality.detail*.5,.125))
		if nyc:nyc.set_workload(weight,scene_tier)
	applied_pressure=weight
	RenderingServer.global_shader_parameter_set("city_detail_pressure", weight)
	if city.mirror: city.mirror.quality = weight
	city._print.set_shader_parameter("reflection_steps", 10 if weight < .45 else (6 if weight < .84 else 4))
	_world_view.mesh_lod_threshold = 5. + 5. * weight
	if city.stream:
		city.stream.mobile_fast = phone and _quality.mode == WebQuality.POLY
		city.stream.detail_limit = 64. if phone else lerpf(city.stream.WEB_DETAIL_REACH, city.stream.WEB_DETAIL_MIN, weight)
	if city.street_life:
		city.street_life.visual_pressure = weight
		city.street_life.spread_visual_updates = _target_fps == 30 or weight > 0.
	if city.web_packs:
		city.web_packs.visual_slice_us = roundi(lerpf(1150., 480., weight))

func _apply_animation_set(venom_only: bool) -> void:
	player.hero.venom_only = venom_only
	if OS.has_feature("full_city_web") and not ios_game:
		JavaScriptBridge.eval("document.documentElement.dataset.motionMode = '%s'" % ("venom" if venom_only else "mixed"))

func _choose_animation_set(index: int) -> void:
	_apply_animation_set(index == 1)
	var settings := ConfigFile.new()
	settings.set_value("traversal", "venom_only", player.hero.venom_only)
	settings.save(ANIMATION_SETTINGS)

func install_controls() -> void:
	bind("left", [KEY_A])
	bind("right", [KEY_D])
	bind("forward", [KEY_W])
	bind("back", [KEY_S])
	bind("camera_left", [KEY_LEFT])
	bind("camera_right", [KEY_RIGHT])
	bind("camera_up", [KEY_UP])
	bind("camera_down", [KEY_DOWN])
	bind("sprint", [KEY_SHIFT])
	bind("swing", [KEY_Q], [MOUSE_BUTTON_LEFT])
	bind("jump", [KEY_SPACE])
	bind("swing_trick", [KEY_K])
	bind("dive", [KEY_E])
	bind("context_web", [], [MOUSE_BUTTON_RIGHT])
	bind("zip", [KEY_Z])
	bind("point_launch", [KEY_C])
	bind("slingshot", [KEY_Y])
	bind("grind", [KEY_G])
	bind("thread_gap", [KEY_B])
	bind("corner_tether", [KEY_V])
	if not full_city:
		bind("controls", [KEY_F1])
	bind("inspect_city", [KEY_F])
	bind("pause", [KEY_ESCAPE, KEY_P])
	bind("recenter", [KEY_X])

func bind(action: StringName, keys: Array, buttons: Array = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var input := InputEventKey.new()
		input.keycode = key
		InputMap.action_add_event(action, input)
	for code in buttons:
		var input := InputEventMouseButton.new()
		input.button_index = code
		InputMap.action_add_event(action, input)

# Freeze gameplay without opening the suit browser, which would respawn the player.
var _tracker_open := false
var _tracker_callback: JavaScriptObject
var _travel_deadline := 0

func _tracker_action(args: Array) -> void:
	if not nyc or not ready_for_play or starter: return
	match str(args[0]):
		"open":
			if paused or not nyc.ready_for_play or (quick_locker and (quick_locker.open or quick_locker.busy)): return
			if args.size() > 2:
				var point := Vector2(float(args[1]),float(args[2])) * instruments.size
				if not instruments.tracker_hit(point): return
			var db = player.grind.rails.route_data
			var pos = player.global_position
			if not _frame_clock.smv2TrackerOpen(pos.x,pos.y,pos.z,JSON.stringify([db[1],db[2],db[3]]),instruments.tracker_style()): return
			_tracker_open = true
			paused = true
			_frame_clock.smv2Paused = true
			player.preview_mode = true
			player.set_process(false)
			player.scheme.reset()
			if quick_locker:
				quick_locker.pointer = false
				quick_locker.swallow_click = false
			player.ui_pointer = false
			set_pointer_capture(false)
		"data":
			if not _tracker_open: return
			for file in ["inland.bin","decks.bin","height_world.bin","height_entry.bin"]:
				if _frame_clock.smv2TrackerNeeds(file) and FileAccess.file_exists("res://"+file):
					_frame_clock.smv2TrackerData(file,Marshalls.raw_to_base64(FileAccess.get_file_as_bytes("res://"+file)))
		"overview":
			# The normal terrain trigger follows the rider. Browsing can leave
			# the entry area first, so share the same one-shot terrain request.
			if _tracker_open and not FileAccess.file_exists("res://height_world.bin"):
				nyc.request_terrain(Vector2(float(args[1]),float(args[2])),true)
		"travel":
			if not _tracker_open or _travel_deadline: return
			if args.size()<3:return
			var point:=Vector2(float(args[1]),float(args[2]))
			if not point.is_finite() or maxf(absf(point.x),absf(point.y))>=32768.:
				_frame_clock.smv2TrackerArrived(false)
				return
			# Reserve the clicked cell directly. Portal stops are authored flight paths.
			nyc.rifts._reset()
			nyc.rifts.destination=Vector3(point.x,0.,point.y)
			nyc.rifts.stream.reserve(nyc.rifts.destination)
			nyc.pin(point)
			_travel_deadline = Time.get_ticks_msec()+15000
		"close":
			if not _tracker_open: return
			if _travel_deadline:
				nyc.rifts._reset()
				_travel_deadline = 0
			_tracker_open = false
			_set_overlay(false,false)

func _tracker_travel() -> void:
	var gate = nyc.rifts
	if Time.get_ticks_msec() > _travel_deadline:
		gate._reset()
		_travel_deadline = 0
		_frame_clock.smv2TrackerArrived(false)
	elif nyc.warm_exit() and gate.stream.warm_exit():
		var target:Vector3=gate.destination
		if not gate.stream.ready_cell(target):return
		# Allow clearance at parapets without moving the pin sideways.
		var height:=-.45
		for offset in [Vector3.ZERO,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			var at:Vector3=target+offset*.42
			var hit:=city.hit(at+Vector3.UP*1100.,at+Vector3.DOWN,1)
			if not hit.is_empty():height=maxf(height,hit.position.y)
		target.y=height+1.
		nyc.teleport(target,player.yaw)
		gate._reset()
		_travel_deadline = 0
		_frame_clock.smv2TrackerArrived(true,player.global_position.x,player.global_position.z)

func _input(event: InputEvent) -> void:
	if _tracker_open:
		get_viewport().set_input_as_handled()
		return
	# The native pad owns touch gestures. Only the settings GUI needs
	# the mouse click synthesized from the primary finger.
	if ios_game and not paused and event is InputEventMouse:
		get_viewport().set_input_as_handled()
		return
	if not ready_for_play:
		return
	if starter:
		if not _hold_web_locker and not _priming_locker:
			starter.handle_input(event)
		get_viewport().set_input_as_handled()
		return
	if not paused and quick_locker and quick_locker.handle(event):
		get_viewport().set_input_as_handled()
		return
	if full_city and not paused and event.is_action_pressed("inspect_city", false):
		_interact()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause", false):
		_set_overlay(not paused, false)
		get_viewport().set_input_as_handled()

func set_pointer_capture(capture: bool) -> void:
	if ios_game: return
	if OS.has_feature("full_city_web"):
		JavaScriptBridge.get_interface("window").smv2CapturePointer(capture)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE

func _phone_event(args: Array) -> void:
	if not ready_for_play: return
	var kind := str(args[0])
	if kind == "clear":
		player.clear_touch()
		return
	if _hold_web_locker or paused: return
	if kind == "tap" or kind == "play":
		var event: InputEvent
		if kind == "play":
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			key.pressed = true
			event = key
		else:
			var tap := InputEventMouseButton.new()
			tap.button_index = MOUSE_BUTTON_LEFT
			tap.pressed = true
			tap.position = Vector2(float(args[1]),float(args[2])) * get_viewport().get_visible_rect().size
			event = tap
		if starter: starter.handle_input(event)
		elif quick_locker and quick_locker.open: quick_locker.handle(event)
		return
	if starter: return
	if kind == "closet":
		player.clear_touch()
		if quick_locker and not quick_locker.busy: quick_locker._toggle(not quick_locker.open)
		return
	if quick_locker and quick_locker.open: return
	match kind:
		"pause":
			player.clear_touch()
			_set_overlay(true,false)
		"stick": player.touch_axis = Vector2(float(args[1]),float(args[2])).limit_length()
		"keys": player.touch_keys(int(args[1]))
		"inspect": _interact()

var _pending_pickup := false
var _preview_serial := 0

func _ensure_carry() -> bool:
	if Hero.carry_bank != null: return true
	if city.web_packs and not await city.web_packs.fetch("carry"): return false
	return Hero.load_carry()

func _interact() -> void:
	if _pending_pickup: return
	if Hero.carry_bank == null and not city.carrying():
		var target := city.nearby_prop(player.camera,player.global_position)
		if target:
			_pending_pickup = true
			var ready := await _ensure_carry()
			_pending_pickup = false
			# A delayed response must never pick up a different prop.
			if paused or player.ui_pointer or not is_instance_valid(target) or target != city.nearby_prop(player.camera,player.global_position):
				return
			if not ready:
				progress_label.text = "Could not load pickup. Try again."
				status_seconds = 2.
				return
	var report := city.interact(player.camera,player.global_position)
	progress_label.text = report if not report.is_empty() else "Face a nearby crate or planter to pick it up"
	status_seconds = 3.5

func _steer_camera(motion: Vector2) -> void:
	player.yaw = wrapf(player.yaw - motion.x * .0029, -PI, PI)
	player.pitch = clampf(player.pitch + motion.y * .0025, Traversal.MIN_CAMERA_PITCH, Traversal.MAX_CAMERA_PITCH)

func _unhandled_input(event: InputEvent) -> void:
	if not ready_for_play or paused or starter:
		return
	var web_shell := OS.has_feature("full_city_web")
	if (OS.has_feature("web") and (not web_shell or not JavaScriptBridge.get_interface("window").smv2PointerLocked())
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
			and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		set_pointer_capture(true)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and not web_shell and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_steer_camera(event.relative)
	elif not full_city and event.is_action_pressed("controls", false):
		hud_enabled = not hud_enabled
		hints.visible = hud_enabled
	elif event.is_action_pressed("recenter", false):
		player.yaw = atan2(-player.facing.x, -player.facing.z)

func _next_practice_spot(repeat: bool) -> void:
	if nyc:
		await nyc.practice(repeat)
		return
	if _practice_loading:
		return
	var index := _practice_index if repeat and _practice_index >= 0 else (_practice_index + 1) % PRACTICE_SPOTS.size()
	var spot: Array = PRACTICE_SPOTS[index]
	var at: Vector3 = spot[1]
	if city.web_packs:
		_practice_loading = true
		progress_label.text = "Loading " + str(spot[0]).to_lower() + "…"
		var key := city.stream.key_at(at)
		var file: String = city.stream.cells.get(key, "")
		var pack: String = city.web_packs.groups.cells.get(file.get_file().get_basename(), "")
		var ready := pack.is_empty() or (await city.web_packs.fetch("city-shared") and await city.web_packs.fetch(pack))
		if ready:
			await city.stream.prepare_arrival(at)
		_practice_loading = false
		if not ready:
			progress_label.text = "Practice area unavailable"
			return
	_practice_index = index
	player.respawn(true, at, spot[2])
	if spot[0]=="Thread turbine":player.pitch=-.54
	training_seconds = 9.0
	progress_label.text = "%s  ·  %s" % [spot[0], spot[3] if spot.size() > 3 else "Hold W"]

func select_character(index: int, remember := true) -> void:
	if index < 0 or index >= Hero.CHARACTERS.size(): return
	if web_character_loading:
		character_picker.select(player.hero.index)
		return
	var library := "res://characters/%s.glb" % Hero.CHARACTERS[index]
	if OS.has_feature("full_city_web") and not ResourceLoader.exists(library):
		character_picker.select(player.hero.index)
		web_character_loading = true
		var locker_feedback := starter != null or (quick_locker != null and quick_locker.open)
		if not locker_feedback:
			progress_label.text = "LOADING " + Hero.LABELS[index].to_upper()
		var available := await _load_web_library(library)
		web_character_loading = false
		if not available:
			if not locker_feedback:
				progress_label.text = "CHARACTER DOWNLOAD FAILED. SELECT AGAIN TO RETRY."
			return
		if not locker_feedback:
			progress_label.text = ""
	var changed := player.hero.index != index
	player.hero.choose(index)
	if remember and player.hero.index == index and OS.has_feature("full_city_web") and not OS.has_environment("SMV2_PROBE"):
		if ios_game:
			var saved := FileAccess.open("user://last-suit",FileAccess.WRITE)
			if saved: saved.store_string(Hero.CHARACTERS[index])
		else:
			JavaScriptBridge.get_interface("window").smv2RememberSuit(Hero.CHARACTERS[index])
	if changed and suit_scan and not browser_open:
		suit_scan.start(player.hero)
	character_picker.select(player.hero.index)
	if browser_open and clip_picker.item_count:
		preview_clip(clip_picker.selected)

func _load_web_library(library: String) -> bool:
	if city.web_packs:
		return await city.web_packs.fetch("character-" + library.get_file().get_basename())
	var base: Variant = JavaScriptBridge.eval("new URL('.', window.location.href).href")
	if not base is String:
		return false
	var file := library.get_file().get_basename() + ".pck"
	var path := "user://" + file
	var request := HTTPRequest.new()
	request.timeout = 60.0
	request.download_file = path
	add_child(request)
	var success := false
	if request.request(str(base) + "motion/" + file) == OK:
		var response: Array = await request.request_completed
		success = response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200 and (
				ProjectSettings.load_resource_pack(path, false) and ResourceLoader.exists(library))
	request.queue_free()
	if not success and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return success

func _set_overlay(pause_active: bool, show_browser: bool) -> void:
	var leaving_browser := browser_open and not show_browser
	paused = pause_active
	if native_render and _frame_clock: _frame_clock.smv2Paused = paused
	if city.web_packs: city.web_packs.menu_open = paused
	browser_open = show_browser
	if native_render:
		RenderingServer.render_loop_enabled = true
		_refresh_pause_preview()
	player.preview_mode = paused
	if paused:
		player.scheme.reset()
		player.sling.reset()
		player.cancel_charge()
	menu.visible = paused and not browser_open and not _resolution
	if ios_game and native_pad:
		native_pad.show_menu(paused)
	elif _resolution and not ios_game:
		JavaScriptBridge.get_interface("window").smv2ShowSettings(paused and not browser_open,
			nyc.atlas.current if nyc else city.atmosphere_index,
			_nyc_rotation if nyc else city.sky_rotation,
			_nyc_brightness if nyc else city.sky_exposure, _target_fps)
	browser_panel.visible = paused and browser_open
	player.set_process(not paused or show_browser)
	if browser_open:
		player.respawn(false)
		player.yaw = PI
		player.velocity = Vector3.ZERO
		_filter_clips(search.text)
		search.grab_focus()
	elif leaving_browser:
		hang_dismount.stop()
		search.release_focus()
		player.respawn(false)
	set_pointer_capture(not paused)

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var sheet := Control.new()
	canvas.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var edges := ColorRect.new()
	_effects_layer = edges
	edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(edges)
	edges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx = ShaderMaterial.new()
	fx.shader = Effects
	edges.material = fx
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(_marks)
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	reticle = Control.new()
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(reticle)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	if full_city:
		instruments = SignalHud.new()
		instruments.phone = phone
		sheet.add_child(instruments)
		if phone: instruments.performance_readout.hide()
		progress_label = instruments.status
		progress_label.text = "BROOKLYN DAYLIGHT"
		last_status = progress_label.text
		quick_locker = QuickLocker.new()
		sheet.add_child(quick_locker)
		quick_locker.setup(self)
		suit_scan = SuitScan.new()
		add_child(suit_scan)
		_instrument_visibility(0.)
	else:
		_build_training_hud(sheet)
		var sight := label("◇", 31, CYAN)
		sight.position = Vector2(-11, -23)
		reticle.add_child(sight)
		lookup_label = label("", 15, CREAM)
		lookup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lookup_label.position = Vector2(-124, 10)
		lookup_label.custom_minimum_size.x = 248
		reticle.add_child(lookup_label)

	sling_prompt = label("", 15, CREAM)
	sling_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sling_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	sling_prompt.offset_left = -300
	sling_prompt.offset_right = 300
	sling_prompt.offset_top = -58
	sling_prompt.add_theme_constant_override("outline_size", 5)
	sling_prompt.hide()
	sheet.add_child(sling_prompt)
	spidey_sense = SpideySense.new()
	sheet.add_child(spidey_sense)
	point_prompt = TraversalPrompt.new()
	zip_prompt = TraversalPrompt.new()
	thread_prompt = TraversalPrompt.new()
	grind_prompt = TraversalPrompt.new()
	for prompt in [point_prompt, zip_prompt, thread_prompt, grind_prompt]:
		sheet.add_child(prompt)
	_build_overlays(sheet)

func _build_training_hud(sheet: Control) -> void:
	var title_block := VBoxContainer.new()
	title_block.position = Vector2(46, 39)
	title_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(title_block)
	var stripe := ColorRect.new()
	stripe.color = GOLD
	stripe.custom_minimum_size = Vector2(42, 4)
	stripe.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	title_block.add_child(stripe)
	title_label = label(get_window().title, 34, CREAM)
	title_block.add_child(title_label)
	progress_label = label("ROOFTOP PLAYTEST", 14, CYAN)
	title_block.add_child(progress_label)

	hints = panel(Color("#141d2bea"), CYAN.darkened(.52))
	sheet.add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	hints.offset_left = -430
	hints.offset_right = -40
	hints.offset_top = 41
	hints.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var hint_box := VBoxContainer.new()
	hint_box.add_theme_constant_override("separation", 8)
	hints.add_child(hint_box)
	hint_box.add_child(label("Controls", 23, CREAM))
	var bindings := [
		["W A S D", "Walk / steer"],
		["Hold Shift", "Sprint / build swing speed"],
		["Mouse", "Look / aim your next swing"],
		["Hold LMB or Q", "Swing"],
		["RMB / Z", "Yank toward a marked anchor"],
		["C", "Point launch"],
		["Hold RMB", "Ground slingshot · release to fire"],
		["G", "Catch a grind rail / jump off"],
		["B", "Thread a marked gap"],
		["On a rail", "A/D branch · Shift boost"],
		["On a wall", "WASD run · Space jump off"],
		["V + turn", "Corner tether while swinging"],
		["Space", "Hold to charge / release to jump"],
		["Space in air", "Arm vault · twice for web wings"],
		["K", "Air trick · tap again to stop"],
		["Look down", "Dive · level out to glide"],
		["F", "Lift / set down"],
		["Esc", "Pause / traversal animations"],
	]
	for pair: Array in bindings:
		var row := HBoxContainer.new()
		hint_box.add_child(row)
		var keys := label(pair[0], 15, CYAN)
		keys.custom_minimum_size.x = 126
		row.add_child(keys)
		row.add_child(label(pair[1], 15, CREAM))

	card = panel(PANEL, GOLD.darkened(.47))
	sheet.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	card.offset_left = 42
	card.offset_right = 335
	card.offset_top = -149
	card.offset_bottom = -34
	var dashboard := VBoxContainer.new()
	dashboard.add_theme_constant_override("separation", 0)
	card.add_child(dashboard)
	aid_label = label("PETER", 13, CYAN)
	dashboard.add_child(aid_label)
	speed_label = label("00  m/s", 43, CREAM)
	dashboard.add_child(speed_label)
	phase_label = label("Ready", 16, MUTED)
	dashboard.add_child(phase_label)

	_build_performance_meter(sheet)

	promo = panel(Color("#161d2ada"), GOLD.darkened(.45))
	sheet.add_child(promo)
	promo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	promo.offset_left = -258
	promo.offset_right = 258
	promo.offset_top = -116
	promo.offset_bottom = -36
	var guidance := VBoxContainer.new()
	promo.add_child(guidance)
	var go := label("Take the roof edge", 24, CREAM)
	go.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guidance.add_child(go)
	var tip := label("Sprint and jump, then hold LMB or Q to swing.", 16, CYAN)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guidance.add_child(tip)

func _build_performance_meter(sheet: Control) -> void:
	var metrics := panel(PANEL, CYAN.darkened(.56))
	sheet.add_child(metrics)
	metrics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metrics.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	metrics.offset_left = -404
	metrics.offset_right = -40
	metrics.offset_top = -105
	metrics.offset_bottom = -34
	var meter := VBoxContainer.new()
	meter.add_theme_constant_override("separation", 3)
	metrics.add_child(meter)
	performance_label = label("Measuring frame time…", 15, CYAN)
	meter.add_child(performance_label)
	performance_detail = label("", 13, MUTED)
	meter.add_child(performance_detail)

func _instrument_visibility(dt: float) -> void:
	if progress_label.text != last_status:
		last_status = progress_label.text
		status_seconds = 3.5
	status_seconds = maxf(0., status_seconds - dt)
	_inspect_in -= dt
	if not paused and not starter and not web_character_loading and _inspect_in <= 0.:
		_inspect_in = .24
		_pickup_hint = ""
		if is_instance_valid(city._carried):
			_pickup_hint = "F   /   SET DOWN"
		elif player.grounded and player.velocity.length_squared() < 50.:
			var nearby := city.nearby_prop(player.camera,player.global_position)
			if nearby:
				_pickup_hint = "F   /   PICK UP " + str(nearby.get_meta("semantic_kind","object")).replace("_"," ").to_upper()
	if status_seconds <= 0. and not web_character_loading and not _pickup_hint.is_empty():
		progress_label.text = _pickup_hint
		last_status = _pickup_hint
	progress_label.visible = status_seconds > 0. or not _pickup_hint.is_empty() or (web_character_loading and progress_label.text.begins_with("LOADING "))
	instruments.visible = hud_enabled and not browser_open and not (paused and _resolution)

func _build_overlays(sheet: Control) -> void:
	menu = panel(Color("#151a2af5"), GOLD)
	sheet.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.offset_left = -232
	menu.offset_right = 232
	menu.offset_top = -287 if _resolution else (-225 if full_city else -185)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 11)
	menu.add_child(stack)
	stack.add_child(label("Paused", 40, CREAM))
	var resume := Button.new()
	resume.text = "Resume"
	resume.custom_minimum_size.y = 43
	resume.pressed.connect(_set_overlay.bind(false, false))
	stack.add_child(resume)
	var clips := Button.new()
	clips.text = "Browse animations"
	clips.custom_minimum_size.y = 43
	clips.pressed.connect(_set_overlay.bind(true, true))
	stack.add_child(clips)
	var animation_row := HBoxContainer.new()
	animation_row.add_child(label("Traversal animations", 16, CYAN))
	animation_picker = OptionButton.new()
	animation_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	animation_picker.add_item("Mixed")
	animation_picker.add_item("Venom-only")
	animation_picker.select(int(player.hero.venom_only))
	animation_picker.item_selected.connect(_choose_animation_set)
	animation_row.add_child(animation_picker)
	stack.add_child(animation_row)
	if not _resolution:
		var camera_select:=OptionButton.new()
		var camera_config:=ConfigFile.new()
		camera_config.load("user://camera.cfg")
		for index in player.follow_camera.NAMES.size():
			camera_select.add_icon_item(player.follow_camera.Icons.texture(index),"Camera   ·   "+player.follow_camera.NAMES[index])
		player.follow_camera.choose_profile(int(camera_config.get_value("camera","profile",0)))
		camera_select.select(player.follow_camera.profile)
		camera_select.item_selected.connect(func(index:int):
			player.follow_camera.choose_profile(index)
			camera_config.set_value("camera","profile",index)
			camera_config.save("user://camera.cfg"))
		stack.add_child(camera_select)
	if instruments:
		instruments.caps.visible=false
		instruments.background.visible=false
	if ios_game:
		_blur_amount = .35
	elif _resolution:
		_settings_callback = JavaScriptBridge.create_callback(_settings_action)
		var browser := JavaScriptBridge.get_interface("window")
		var preferences = browser.smv2BindSettings(_settings_callback, int(player.hero.venom_only),
			JSON.stringify(Atmospheres.PROFILES.map(func(profile): return profile[0])),
			JSON.stringify([player.follow_camera.NAMES,player.follow_camera.TUNING,player.follow_camera.Icons.SVG]))
		player.follow_camera.choose_profile(int(preferences.cameraProfile))
		var tuning:Array=JSON.parse_string(str(preferences.cameraTuning))
		for index in tuning.size():player.follow_camera.tune(index,int(tuning[index]))
		_camera_amount = float(preferences.motion) * .01
		_blur_amount = float(preferences.blur) * .01
		_reduced = int(preferences.reduced) == 1
		_stepped = int(preferences.cadence) == 1
		_rotate_sky = int(preferences.drift) == 1
		_apply_motion()
	var restart := Button.new()
	restart.text = "Back to the roof"
	restart.custom_minimum_size.y = 43
	restart.pressed.connect(func():
		player.respawn(false)
		_set_overlay(false, false))
	stack.add_child(restart)
	if full_city:
		_build_sky_controls(stack)
	var quit := Button.new()
	quit.text = "Quit playtest"
	quit.custom_minimum_size.y = 40
	quit.pressed.connect(get_tree().quit)
	stack.add_child(quit)
	menu.hide()

	browser_panel = panel(Color("#151a2af5"), CYAN.darkened(.18))
	sheet.add_child(browser_panel)
	browser_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	browser_panel.offset_left = 40
	browser_panel.offset_right = -40
	browser_panel.offset_top = 34
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	browser_panel.add_child(column)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	column.add_child(bar)
	bar.add_child(label("Animation Library", 25, CREAM))
	var close := Button.new()
	close.text = "Back to play"
	close.pressed.connect(_set_overlay.bind(false, false))
	bar.add_child(close)
	character_picker = OptionButton.new()
	for index in Hero.LABELS.size():
		character_picker.add_item("%s  %s" % [CHARACTER_SHORTCUTS[index], Hero.LABELS[index]])
	character_picker.select(player.hero.index)
	character_picker.item_selected.connect(select_character)
	bar.add_child(character_picker)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	search = LineEdit.new()
	search.placeholder_text = "Search a motion or pack"
	search.custom_minimum_size.x = 296
	search.text_changed.connect(_filter_clips)
	row.add_child(search)
	clip_picker = OptionButton.new()
	clip_picker.fit_to_longest_item = false
	clip_picker.custom_minimum_size.x = 475
	clip_picker.item_selected.connect(preview_clip)
	row.add_child(clip_picker)
	var next := Button.new()
	next.text = "Next"
	next.pressed.connect(func():
		if clip_picker.item_count:
			var index := (clip_picker.selected + 1) % clip_picker.item_count
			clip_picker.select(index)
			preview_clip(index))
	row.add_child(next)
	replay_clip = Button.new()
	replay_clip.text = "Replay"
	replay_clip.pressed.connect(func(): preview_clip(clip_picker.selected))
	replay_clip.hide()
	row.add_child(replay_clip)
	browser_count = label("", 15, MUTED)
	column.add_child(browser_count)
	browser_panel.hide()

func _build_sky_controls(stack: VBoxContainer) -> void:
	stack.add_child(label("City skybox", 17, CYAN))
	sky_picker = OptionButton.new()
	for profile: Array in Atmospheres.PROFILES:
		sky_picker.add_item(profile[0])
	sky_picker.select(city.atmosphere_index)
	sky_picker.item_selected.connect(_pick_atmosphere)
	stack.add_child(sky_picker)
	var options: Array = [["Sky rotation", -180.0, 180.0, city.sky_rotation],
		["Sky brightness", .55, 1.55, city.sky_exposure]]
	for option: Array in options:
		var row := HBoxContainer.new()
		var descriptor := label(option[0], 14, MUTED)
		descriptor.custom_minimum_size.x = 115
		row.add_child(descriptor)
		var slider := HSlider.new()
		slider.min_value = option[1]
		slider.max_value = option[2]
		slider.step = 1.0 if option[0] == "Sky rotation" else .01
		slider.value = option[3]
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if option[0] == "Sky rotation":
			slider.value_changed.connect(func(value: float): city.set_sky_adjustment(value, city.sky_exposure))
		else:
			slider.value_changed.connect(func(value: float): city.set_sky_adjustment(city.sky_rotation, value))
		row.add_child(slider)
		stack.add_child(row)

func _pick_atmosphere(index: int) -> void:
	progress_label.text = city.set_atmosphere(index).to_upper()
	sky_picker.select(city.atmosphere_index)

func _gameplay_clips() -> Array[Dictionary]:
	if _gameplay_catalog.is_empty():
		var motions: Dictionary = Hero.CLIPS.duplicate()
		motions.merge(Hero.CONTACT_CLIPS)
		var sorted: Array = motions.keys()
		sorted.sort()
		sorted.erase("idle")
		sorted.push_front("idle")
		for key: String in sorted:
			var source: String = motions[key]
			_gameplay_catalog.append({"id": "game/" + key, "name": key.capitalize(),
				"pack": _clip_names.get(source, "Gameplay")})
		for key: String in Hero.VenomTraversal.CLIPS.keys():
			_gameplay_catalog.append({"id": "venom/" + key, "name": key.capitalize(),
				"pack": "Venom · " + str(Hero.VenomTraversal.CLIPS[key][0])})
	return _gameplay_catalog

func _filter_clips(query: String) -> void:
	if not full_city and _venom_catalog.is_empty() and ResourceLoader.exists(Hero.VenomMotion.ARCHIVE):
		_venom_catalog = Hero.VenomMotion.entries()
	var term := query.strip_edges().to_lower()
	clip_picker.clear()
	var hang_clips: Array[Dictionary] = []
	for variant: String in HangDismount.VARIANTS:
		hang_clips.append({"name": "Upside-down hang · " + HangDismount.VARIANTS[variant],
			"pack": "Golden Hour", "id": HangDismount.CLIP_PREFIX + variant})
	var choices: Array = []
	if full_city:
		choices.append_array(_gameplay_clips())
	else:
		choices.append_array(catalog)
		choices.append_array(_venom_catalog)
	choices.append_array(hang_clips)
	for entry: Dictionary in choices:
		var description := "%s   ·   %s" % [entry.name, entry.pack]
		if not term.is_empty() and not description.to_lower().contains(term) and not str(entry.id).to_lower().contains(term):
			continue
		clip_picker.add_item(description)
		clip_picker.set_item_metadata(clip_picker.item_count - 1, entry.id)
	browser_count.text = ("%d gameplay motions" if full_city else "%d clips") % clip_picker.item_count
	if clip_picker.item_count:
		clip_picker.select(0)
		preview_clip(0)
	else:
		preview_clip(-1)

func preview_clip(index: int) -> void:
	_preview_serial += 1
	var serial := _preview_serial
	var id := str(clip_picker.get_item_metadata(index)) if index >= 0 and index < clip_picker.item_count else ""
	var venom_clip := id.begins_with("venom/") or id.begins_with(Hero.VenomMotion.PREFIX)
	var hang := id.begins_with(HangDismount.CLIP_PREFIX)
	replay_clip.visible = hang or venom_clip
	if not venom_clip:
		player.hero.venom.select(player.hero, "")
	if hang:
		player.set_process(false)
		var site := city.roof_floor
		site.y = city.ground(site + Vector3.UP * 2.0)
		hang_dismount.start(player.hero, player.camera, site, id.trim_prefix(HangDismount.CLIP_PREFIX))
		return
	if hang_dismount.active:
		hang_dismount.stop()
		player.respawn(false)
		player.yaw = PI
		player.set_process(true)
	player.facing = Vector3.BACK
	if full_city and (id.begins_with("game/") or id.begins_with("venom/")):
		if id.get_slice("/",1).begins_with("carry_"):
			var ready := await _ensure_carry()
			if serial != _preview_serial or not browser_open: return
			if not ready:
				browser_count.text = "Could not load carry motions. Try again."
				return
		var animation_mode := player.hero.venom_only
		player.hero.venom_only = false
		player.hero.play_motion(id.get_slice("/", 1), 1.0, true, int(venom_clip))
		player.hero.venom_only = animation_mode
	elif not id.is_empty():
		player.hero.play_motion("preview/" + id, 1.0, true)

func label(words: String, size: int, tint: Color) -> Label:
	var item := Label.new()
	item.text = words
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", tint)
	item.add_theme_color_override("font_shadow_color", Color("#121221e8"))
	item.add_theme_constant_override("shadow_offset_y", 2)
	return item

func panel(color: Color, border: Color) -> PanelContainer:
	var container := PanelContainer.new()
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := StyleBoxFlat.new()
	skin.bg_color = color
	skin.border_color = border
	skin.border_width_left = 2
	skin.corner_radius_top_right = 9
	skin.corner_radius_bottom_right = 9
	skin.content_margin_left = 17
	skin.content_margin_right = 17
	skin.content_margin_top = 10
	skin.content_margin_bottom = 10
	container.add_theme_stylebox_override("panel", skin)
	return container

var rest_time := 0.
var rest_ready := false
var rest_eye := Transform3D.IDENTITY
var _draw_start := 0
var _camera_sample := Transform3D.IDENTITY
var _camera_changes := 0

func _update_performance() -> void:
	var now := Time.get_ticks_usec()
	if native_render and _resolution and _web_scale() != _applied_scale:
		_resize_world_view()
	if _last_frame == 0:
		_sample_begin = now
		_draw_start = Engine.get_frames_drawn()
		_camera_changes = 0
		_camera_sample = player.camera.get_camera_transform() if player and player.camera else Transform3D.IDENTITY
		_frame_samples.clear()
	else:
		var frame_time := float(now - _last_frame) * .000001
		_frame_samples.append(frame_time * 1000.0)
		if _resolution:
			if paused or (starter and (starter.busy or starter.departure >= 0.)):
				_resolution.clear_samples()
			else:
				# Preserve observed wall times for diagnostics. Scale only
				# against intervals actually delivered to the game callback.
				var interval: Variant = _frame_clock.smv2FrameInterval if _frame_clock else null
				var cadence := float(interval) if interval != null and float(interval) > 0. else frame_time
				var previous := _quality.detail
				if not starter:
					if not native_render or not _frame_clock or not _frame_clock.smv2Resting:
						_quality.sample(cadence, _work_seconds, _target_fps, player.velocity.length_squared(), _cadence_slack)
					if city.web_packs:
						if city.stream:city.stream.travel_velocity = Vector2(player.velocity.x, player.velocity.z)
						city.web_packs.observe_submission(_work_seconds,_target_fps)
				if native_render and _frame_clock and not starter:
					var tier:=float(_frame_clock.smv2LoadTier)
					if tier!=scene_tier or maxf(tier,snappedf(_quality.detail*.5,.125))!=applied_pressure:
						scene_tier=tier
						_apply_detail_pressure()
				if not native_render:
					if previous != _quality.detail:
						_apply_detail_pressure()
					if nyc or phone or _quality.can_resize_down() or cadence <= 1.2 / _target_fps + _cadence_slack:
						_resolution.sample(minf(cadence,.15) if phone else cadence, _work_seconds)
						# Once submission is the bottleneck, cutting pixels further
						# obscures the view without making input more responsive.
						if phone and _quality.cpu_ms > 850. / _target_fps:
							_resolution.scale = maxf(_resolution.scale,.5625)
					else:
						_resolution.clear_samples()
					var next_scale := snappedf(_resolution.scale, .03125)
					# Coalesce adjacent upward buckets while streaming. A drop
					# still gets priority, and the last step always reaches 1:1.
					var pending := next_scale != _applied_scale
					if phone and next_scale > _applied_scale and next_scale < 1.:
						pending = next_scale - _applied_scale >= .0625
					if pending and Time.get_ticks_msec() - _last_resize_msec >= (260 if next_scale < _applied_scale else 750):
						_resize_world_view()
	_last_frame = now
	var elapsed := float(now - _sample_begin) * .000001
	if elapsed < 1.0:
		return
	var draws := Engine.get_frames_drawn()
	var fps := (draws - _draw_start) / elapsed
	_draw_start = draws
	var camera_hz := roundi(_camera_changes / elapsed)
	_camera_changes = 0
	var gaps := 0
	for ms in _frame_samples:
		if ms > 1500. / maxf(1.,_target_fps):gaps += 1
	_frame_samples.sort()
	var p95 := _frame_samples[floori((_frame_samples.size() - 1) * .95)]
	var worst := _frame_samples[-1]
	_frame_samples.clear()
	_sample_begin = now
	if instruments:
		var percent := _render_percent() if _resolution else roundi(get_viewport().scaling_3d_scale * 100.0)
		instruments.show_performance(roundi(fps), p95, percent)
		if _resolution and not ios_game:
			var stats: JavaScriptObject = JavaScriptBridge.get_interface("document").documentElement.dataset
			stats.worldWidth = str(_world_view.size.x)
			stats.worldHeight = str(_world_view.size.y)
			stats.internalScale = str(_applied_scale * _world_view.scaling_3d_scale)
			stats.drawn = str(draws)
			stats.cameraHz = str(camera_hz)
			stats.frameGaps = str(gaps)
			stats.worstMs = str(snappedf(worst,.1))
			stats.drawTimeMs = str(now * .001)
			stats.drawCalls = str(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			stats.primitives = str(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			stats.targetFps = str(_target_fps)
			stats.renderScale = str(percent)
			stats.renderFps = str(roundi(fps))
			stats.renderP95 = str(snappedf(p95, .1))
			if nyc:
				stats.districtBatches=str(nyc.art.district_batches)
				stats.localBatches=str(nyc.art.local_batches)
				stats.hiddenPeople=str(nyc.people.hidden_people)
				if _frame_clock.smv2RouteAudit == true:
					stats.routePosition=str(player.global_position)
				stats.vehicleBodies=str(nyc.traffic.fleet.contacts.size())
				stats.hiddenCars=str(nyc.traffic.fleet.blockers.hidden_count)
				stats.visibleCars=str(nyc.traffic.fleet.count)
			stats.detailPressure = str(applied_pressure)
			stats.measuredPressure = str(_quality.detail)
			stats.meshThreshold = str(_world_view.mesh_lod_threshold)
			stats.reflectionSteps = str(city._print.get_shader_parameter("reflection_steps"))
			stats.reflectionsEnabled = str(_reflections)
			stats.submissionMs = str(snappedf(_quality.cpu_ms, .1))
			if phone and not paused and not starter and _frame_clock.smv2PhoneBudget != null:
				_frame_clock.smv2PhoneBudget(percent, fps, p95, _target_fps, _quality.cpu_ms)
	elif performance_label:
		_update_training_metrics(fps, p95, worst)
	if not native_render and not paused and city.stream and OS.has_feature("full_city_web"):
		city.stream.update_detail_budget(fps, p95, _target_fps)
		if _automatic_fps and not native_render and not (starter and (starter.busy or starter.departure >= 0.)):
			_pace_browser(fps, p95, elapsed)
	if not _resolution: _adjust_native_resolution(fps, p95)

func _pace_browser(fps: float, p95: float, elapsed: float) -> void:
	# Prefer reducing pixel cost before changing cadence. A brief upload or
	# background tab must not permanently reclassify a fast device.
	if elapsed > 1.5 and not phone:
		_over_budget = 0.
		_stable_seconds = 0.
		return
	var budget := 1000. / _target_fps
	# Include the measured rate and its even divisors (e.g. 144 -> 72 -> 48).
	var levels := WebQuality.RATES.duplicate()
	for divisor in range(1, int(_display_limit / 30.) + 1):
		var rate := int(_display_limit / float(divisor))
		if rate * divisor == _display_limit and rate not in levels:
			levels.append(rate)
	levels.sort()
	var step := levels.find(_target_fps)
	var late := fps < .89 * _target_fps and (p95 > budget * 1.22 or _cadence_slack > .0001)
	_over_budget = _over_budget + elapsed if late else 0.
	if phone and step > 0 and _over_budget >= 1. and fps < 27.:
		# Heavy CPU pressure can persist even at the lowest render scale.
		_target_fps = levels[0]
	elif step > 0 and _over_budget >= 2. and (_applied_scale <= .67 or _quality.cpu_ms > budget * .81):
		# Prefer whole refresh intervals when picking a fallback automatically.
		step -= 1
		while step > 0 and _display_limit % int(levels[step]) != 0:
			step -= 1
		_target_fps = levels[step]
	elif _target_fps < _auto_ceiling and not late:
		var stable := fps >= _target_fps - 1. and p95 < budget * 1.15 + 1000. * _cadence_slack and _applied_scale >= .84
		_stable_seconds = _stable_seconds + elapsed if stable else 0.
		if _stable_seconds < _retry_delay: return
		_retry_delay = minf(120., _retry_delay * 2.)
		step += 1
		while levels[step] < _auto_ceiling and _display_limit % int(levels[step]) != 0:
			step += 1
		_target_fps = levels[step]
	else:
		return
	_update_cadence()
	_over_budget = 0.
	_stable_seconds = 0.
	_quality.reset(_quality.mode)
	_apply_detail_pressure()
	_resolution = AdaptiveResolution.new(_applied_scale, _target_fps, _cadence_slack)
	Engine.max_fps = _frame_limit()

func _update_training_metrics(fps: float, p95: float, worst: float) -> void:
	performance_label.text = "%d FPS  ·  %.1f ms  ·  %.1f ms p95" % [roundi(fps), 1000.0 / fps, p95]
	var calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var triangles := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var cells := "  ·  %d cells" % city.stream.active.size() if city.stream else ""
	performance_detail.text = "%d draws  ·  %.0fk tris%s  ·  %.0f ms max" % [roundi(calls), triangles / 1000.0, cells, worst]

func _render_percent() -> int:
	return roundi(100.0 * _world_view.size.x / maxf(1.0, get_window().size.x))

func _adjust_native_resolution(fps: float, p95: float) -> void:
	if paused or not full_city or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return
	_render_scale_cooldown = maxi(0, _render_scale_cooldown - 1)
	if _render_scale_cooldown > 0:
		return
	var viewport := get_viewport()
	var scale := viewport.scaling_3d_scale
	var hz := DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	if hz < 1.0:
		hz = 60.0
	if Engine.max_fps > 0:
		hz = minf(hz, Engine.max_fps)
	var budget := 1000.0 / hz
	if p95 > budget * 1.18 and fps < hz * .97 and scale > .76:
		viewport.scaling_3d_scale = maxf(.76, scale - .06)
		_render_scale_cooldown = 4
	elif p95 <= budget * 1.08 and fps >= hz * .985 and scale < 1.0:
		viewport.scaling_3d_scale = minf(1.0, scale + .04)
		_render_scale_cooldown = 4

func _show_traversal_prompts(dt: float) -> void:
	var moves := player.web_moves
	var blocked := (player.is_in_opening_fall() and player._airtime < .75) or paused or browser_open or player.ui_pointer or not hud_enabled or player.preview_mode or player.access.active() or (
		player.wall_run.active or player.grind.active or player.thread_gap.active or moves.pulling() or moves.zipping())
	var sling := player.sling
	var simple := player.scheme.enabled
	var charging := simple and player._jump_charge >= .12
	sling_prompt.visible = not blocked and (sling.active or sling.notice > 0. or charging)
	if sling_prompt.visible:
		if sling.active:
			var key := "JUMP" if phone else ("SPACE" if player.scheme.chord_active() else "Y")
			if player.target_charging: key = "TARGET" if phone else "RMB"
			sling_prompt.text = "RELEASE %s   /   SLINGSHOT" % key if sling.power >= 1. else "HOLD %s   /   %d%%" % [key,floori(sling.power * 100.)]
			sling_prompt.modulate = CYAN if sling.power >= 1. else Color.WHITE
		else:
			sling_prompt.text = ("SLIDE TO SWING   /   SLINGSHOT" if phone else "LEFT CLICK   /   SLINGSHOT") if charging and sling.notice <= 0. else "Aim down a clear gap between buildings"
			sling_prompt.modulate = Color.WHITE
	if blocked or sling.active or sling.releasing():
		for prompt in [point_prompt, zip_prompt, thread_prompt, grind_prompt]:
			prompt.hide()
		spidey_sense.cut()
		return
	var camera := player.camera
	if simple:
		zip_prompt.hide()
		thread_prompt.hide()
		grind_prompt.hide()
		var scheme := player.scheme
		point_prompt.at(camera,Vector3.INF if charging else scheme.contact,"^" if phone else "@",scheme.NAMES.get(scheme.action,""))
	else:
		var ledge := moves.select_point()
		var zip := moves.zip_candidate if moves.can_zip() else {}
		var point: Vector3 = ledge.get("edge", Vector3.INF)
		var shared: bool = not ledge.is_empty() and not zip.is_empty() and zip.launch_point == ledge.point
		point_prompt.at(camera, point, "CZ" if shared else "C")
		if player.nyc_active and player.scheme.action in ["pole","portal"] and not charging:
			zip_prompt.at(camera,player.scheme.contact,"@",player.scheme.NAMES[player.scheme.action])
		elif player.flow.pin.is_finite():zip_prompt.at(camera,player.flow.pin,"Z","INVERTED HANG")
		else:zip_prompt.at(camera, Vector3.INF if shared else zip.get("point", Vector3.INF), "Z")
		thread_prompt.at(camera, player.thread_gap.prompt_point(), "B")
		grind_prompt.at(camera, player.grind.prompt_point(), "G")
	var amount := spidey_sense.danger(player,dt)
	if rifts: amount = maxf(amount,rifts.warning)
	if _resolution and uses_ink():
		city._print.set_shader_parameter("warning_ink", amount if _vignette and not _reduced else 0.)
	if amount <= 0.:
		spidey_sense.cut()
		return
	var head := player.global_position + Vector3.UP * 1.65
	var joint := player.hero.bone("Head")
	if joint >= 0 and is_instance_valid(player.hero.rig):
		head = player.hero.rig.to_global(player.hero.rig.get_bone_global_pose(joint).origin)
	spidey_sense.present(camera, head, amount, dt)

func _process(dt: float) -> void:
	if _travel_deadline: _tracker_travel()
	if not ready_for_play:
		return
	if starter:
		if not _hold_web_locker:
			if _resolution and not starter.preview: _update_performance()
			starter.tick(dt)
		return
	if native_render and paused and not browser_open and Time.get_ticks_msec() > _pause_preview_until:
		# No frame_post_draw fires while asleep. Do not charge the paused
		# duration to the first gameplay frame or adaptive quality sample.
		if RenderingServer.render_loop_enabled: RenderingServer.render_loop_enabled = false
		_work_start = 0
		_last_frame = 0
		return
	if not nyc and full_city and city.stream and not rifts and not paused:
		rifts = preload("res://city_rifts.gd").new()
		city.add_child(rifts)
		rifts.setup(self)
	if not paused and not ios_game and not (city.web_packs and city.web_packs.phone) and not (quick_locker and quick_locker.open):
		player.prepare_dash()
	if native_render and _frame_clock and player and player.camera:
		var view_now:=player.camera.global_transform
		var quiet:bool=not paused and not browser_open and player.grounded and player.velocity.length_squared()<.01 and view_now.origin.distance_squared_to(rest_eye.origin)<.0004 and view_now.basis.z.dot(rest_eye.basis.z)>.99999
		rest_eye=view_now
		rest_time=rest_time+dt if quiet else 0.
		if rest_ready!=(rest_time>2.5):
			rest_ready=rest_time>2.5
			_frame_clock.smv2RestReady=rest_ready
	_update_performance()
	if _resolution and not native_render and not paused and not nyc:
		# Ease the far plane and haze together as fill and geometry load
		# change. The display and near-field character remain independent.
		var pressure := maxf(_quality.detail, 1. - smoothstep(.42, .83, _applied_scale))
		if pressure != _range_pressure:
			_range_pressure = move_toward(_range_pressure, pressure, dt * .8)
			player.camera.far = lerpf(213.,162.,_range_pressure) if phone else lerpf(730., 435., _range_pressure)
			var density: float = city.Atmospheres.profile(city.atmosphere_index)[10]
			city._ambient.fog_density = density * (.87 if city.atmosphere_index == 2 else 1.) * (1. + .66*_range_pressure)
	if not nyc and full_city and not paused and not _reduced:
		city.advance_sky(dt, _rotate_sky)
	_show_traversal_prompts(dt)
	if not paused:
		training_seconds += dt
	var speed := player.horizontal(player.velocity).length()
	if player.wall_run.active:
		speed = player.wall_run.speed
	var target := ""
	if not player.anchor.is_empty():
		target = player.anchor.label
	elif player.access.active():
		target = _clip_names.get(Hero.motion_source(player.hero.current), "")
	elif not player.aim_pick.is_empty():
		target = player.aim_pick.label
	_hud_refresh -= dt
	if not full_city and _hud_refresh <= 0.0:
		_hud_refresh = .075 if city.browser_city else 0.0
		speed_label.text = "%02d  m/s" % roundi(speed)
		aid_label.text = str(player.hero.LABELS[player.hero.index]).to_upper()
		var run := "    ·    %d catches" % player.swing_count if player.swing_count > 0 else ""
		var movement := player.swing_beat() if player.phase == "Swinging" else player.phase
		if player.phase in ["Airborne", "Float"]:
			movement = Hero.RELEASE_TRICK_NAMES.get(player.hero.current.trim_suffix("_mirror"), movement)
		var motion_source := "" if player.hero.current_venom.is_empty() else "\nVenom · " + player.hero.current_venom.capitalize()
		if not player.hero.takes.active.is_empty():motion_source = "\nCatalog · " + player.hero.takes.active
		phase_label.text = movement + run + motion_source
		lookup_label.text = target
	if not full_city:
		promo.visible = hud_enabled and not paused and (training_seconds < 8.2 and player.swing_count == 0)
		card.visible = not browser_open
		hints.visible = hud_enabled and not paused
	else:
		_instrument_visibility(dt)
		if instruments.visible:
			var action := -1
			if player.thread_gap.active: action = 0
			elif player.grind.active: action = 1
			elif player.web_moves.zipping(): action = 2
			elif player.web_moves.pulling(): action = 3
			var held := &""
			for binding in [&"swing",&"dive",&"jump",&"sprint"]:
				if binding == &"swing" and not player.swing_held(): continue
				if Input.is_action_pressed(binding):
					held = binding
					break
			instruments.facing = Vector2(player.facing.x,player.facing.z)
			instruments.present(dt, player.hero.index, player.global_position, -player.camera.global_basis.z,
				player.velocity.length(), 1. - player._reattach/.17, action, held)
	var reticle_strength := 1.0 - .75 * player.air_float
	reticle_fade = move_toward(reticle_fade,
		float(not target.is_empty() and not paused and player.anchor.is_empty()) * reticle_strength, dt * 6.5)
	reticle.modulate.a = reticle_fade
	if _resolution:
		_marks.update_ink(player,city._print,_quality.mode if uses_ink() else -1,not paused and not _reduced and _vignette,dt)
	_verse_lead.tick(player,dt,_resolution != null and uses_ink() and not _reduced and not paused,_stepped,_marks.flash,_quality.mode != WebQuality.VERSE)
	_update_wind(dt)

func _update_wind(dt: float) -> void:
	if phone and _quality.mode == WebQuality.POLY: return
	# Project the direction of travel into the lens. Filter in world space
	# first so the streaks stay aligned through a roll, dive or turn.
	_flow = _flow.lerp(player.velocity, 1. - exp(-10. * dt))
	var speed := _flow.length()
	var local := player.camera.global_basis.transposed() * _flow
	var size := player.camera.get_viewport().get_visible_rect().size
	var shift := Vector2(local.x * size.y / maxf(1., size.x), -local.y) / maxf(18., speed)
	var goal := Vector2(.5, .5) + (shift * .29).limit_length(.19)
	_focus = _focus.lerp(goal, 1. - exp(-12. * dt))
	var rush := player.follow_camera.speed_blur
	var weight := player.follow_camera.motion if _vignette and not paused else 0.
	if player.flow.wings.queued or player.flow.wings.amount>0. or player.flow.lift>.02:
		weight=0.
	var strength := _blur_amount * rush * .54 if not _reduced and not paused else 0.
	strength *= 1. - smoothstep(0., .8, player.flow.wings.amount)
	if strength > .0:
		wind_phase = fposmod(wind_phase + speed * .013 * dt, 1.)
	fx.set_shader_parameter("wind_phase", wind_phase)
	fx.set_shader_parameter("travel_focus", _focus)
	fx.set_shader_parameter("rush", weight * rush)
	fx.set_shader_parameter("accent", player.burst * .56 * weight)
	# Use exactly one existing pass. Enabling the 3D screen quad on
	# the first fast fall would compile its shader and allocate copies.
	var shutter: ShaderMaterial = city._print if _screen_quad.visible else _present
	if shutter:
		if shutter == city._print and uses_ink():
			shutter.set_shader_parameter("panel_energy", clampf(player.burst * weight,0.,1.) if not _reduced else 0.)
		if shutter != fx: shutter.set_shader_parameter("travel_focus", _focus)
		shutter.set_shader_parameter("travel_blur", strength)
		shutter.set_shader_parameter("travel_samples", 3 if scene_tier>=.75 else (4 if phone or _range_pressure > .23 or scene_tier>0. else 6))
	fx.set_shader_parameter("calm", player.air_float if not paused else 0.0)

func _probe_locker() -> void:
	var panel = starter.panel
	var index := 2 if panel.selected != 2 else 1
	var pos: Vector2 = starter.grid.get_global_transform() * ((panel.slot_position(index)+panel.SLOT*.5)*starter.grid.size/panel.size)
	var e := InputEventScreenTouch.new()
	e.position = pos
	e.pressed = true
	get_viewport().push_input(e,true)
	var release := e.duplicate() as InputEventScreenTouch
	release.pressed = false
	get_viewport().push_input(release,true)
	await RenderingServer.frame_post_draw
	if starter and panel.selected == index:
		OS.set_environment("CITY_TEST_PICKED","1")

		if OS.get_environment("SMV2_PROBE") == "play":
			await get_tree().create_timer(2.).timeout
			var t := Time.get_ticks_msec()
			e.position = starter.grid.get_global_transform() * (panel.start_rect.get_center()*starter.grid.size/panel.size)
			release.position = e.position
			get_viewport().push_input(e,true)
			get_viewport().push_input(release,true)
			await RenderingServer.frame_post_draw
			if starter and starter.departure >= 0. and player.hero.index == index:
				OS.set_environment("CITY_TEST_PLAY_MS",str(Time.get_ticks_msec()-t))

func deploy_city():
	if nyc:return
	nyc=preload("res://nyc_runtime.gd").new()
	player.get_parent().add_child(nyc)
	# The locker and phone may swap the presentation material. Fuse only
	# once the opaque desktop Citywide viewport becomes the game surface.
	if _present and not phone and not _world_view.transparent_bg:
		fx = _present
		_effects_layer.visible = false
		fx.set_shader_parameter("ink_opacity", _effects_layer.modulate.a if _vignette else 0.)
	await nyc.start(self)
	rifts=nyc.rifts
	_nyc_bind_settings()

# Original Flow64 movement effects keep their existing enum values. Rendering
# indices are independent and correspond to the recovered Midtown look order.
const NYC_QUALITY = [WebQuality.REALISM,WebQuality.ULTIMATE,WebQuality.REALISM,WebQuality.VERSE,WebQuality.PUNK,WebQuality.COMIC,WebQuality.WATERCOLOR,WebQuality.NOIR]
var _nyc_brightness=1.
var _nyc_rotation=0
var _nyc_tempo=3

func _nyc_bind_settings() -> void:
	_screen_quad.visible=false
	if not nyc.print_pass.city_style_changed.is_connected(_nyc_style_applied):
		nyc.print_pass.city_style_changed.connect(_nyc_style_applied)
	var web=JavaScriptBridge.get_interface("window")
	nyc.print_pass.apply(clampi(int(web.smv2CityStyle),0,7))
	nyc.atlas.auto_rotate=_rotate_sky and not _reduced
	_nyc_material_options()
	_nyc_setting("skyTempo",_nyc_tempo)

func _nyc_style_applied(index:int) -> void:
	var fused:bool=index==0 and _world_display.material==_present and not phone and not JavaScriptBridge.get_interface("window").smv2FullPost
	nyc.print_pass.visible=not fused
	_present.set_shader_parameter("film_grade",fused)
	_refresh_pause_preview()
	var web=JavaScriptBridge.get_interface("window")
	web.smv2PortalStyle(index)
	_quality.reset(NYC_QUALITY[index])
	RenderingServer.global_shader_parameter_set("web_quality_mode",_quality.mode)
	_apply_quality()

func _nyc_material_options() -> void:
	for surface in [nyc.clay,nyc.skim_material,nyc.lawns,nyc.traffic.fleet._shader,nyc.traffic.fleet.opaque]+nyc.materials:
		surface.set_shader_parameter("enable_city_bounce",_reflections)
	nyc.print_pass.water_trace=_reflections
	nyc.print_pass.ink.set_shader_parameter("water_trace",_reflections)
	if nyc.rifts and nyc.rifts.preview:nyc.rifts.preview.ink.set_shader_parameter("water_trace",_reflections)
	nyc.print_pass.grain_visible=_paper
	nyc.print_pass.ink.set_shader_parameter("print_grain",_paper)
	if nyc.rifts and nyc.rifts.preview:
		nyc.rifts.preview.ink.set_shader_parameter("print_grain",_paper)

func _nyc_setting(key:String,value:int) -> bool:
	var sky=nyc.atlas
	match key:
		"style":
			nyc.print_pass.apply(clampi(value,0,7))
			return true
		"sky":
			var winter=sky.weather==5
			sky.set_preset(clampi(value,0,15))
			if winter:sky.weather=5
		"weather":sky.weather=clampi(value,0,5)
		"skyTempo":
			_nyc_tempo=clampi(value,0,4)
			sky.running=_nyc_tempo>0
			sky.speed=[0.,.5,1.,2.,4.][_nyc_tempo]
		"rotation":
			_nyc_rotation=value
			sky.azimuth=deg_to_rad(value)
		"brightness":
			_nyc_brightness=value*.01
			sky.exposure=.87*_nyc_brightness
		_:return false
	sky.apply(nyc,player.camera,0.)
	JavaScriptBridge.get_interface("window").smv2CitySky(sky.current,sky.weather,_nyc_tempo)
	return true
