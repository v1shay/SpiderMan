extends Control
## Harbor's instrument cluster. Viewports cache the vector artwork and isolate
## the startup distortion from the game camera and the rest of the interface.
const BOOT = preload("res://signal_boot.gdshader")
const SUIT_BOOT = preload("res://hud/suit_boot.gdshader")
const WORDMARK = preload("res://assets/signal/wordmark.res")
const ENAMEL = preload("res://signal_wordmark.gdshader")
const GLASS = preload("res://signal_glass.gdshader")
const CHART = preload("res://signal_window.gdshader")
const MAP = preload("res://assets/signal/buildings.res")
const ROSTER = preload("res://assets/signal/roster.res")
const SIZES := [Vector2i(502,146),Vector2i(454,216)]
const DELAY := [.49,0.]
# Keycaps are positioned in map-panel coordinates.
const MAP_CENTER := Vector2(300,108)
# Common screen-space roll, midway between the old Signal meter and map baselines.
const HUD_ROLL := deg_to_rad(4.68)
const MAP_HALF := Vector2(105,68)
const CAP_CENTER := MAP_CENTER - Vector2(206,0)
const ACTIONS := [&"thread_gap",&"grind",&"zip",&"point_launch"]
var key_names := PackedStringArray(["B","G","Z","C"])
const INK := Color("050c21f8")
const BLUE := Color("668ed9")
const ICE := Color("a8eaff")
const CYAN := Color("46edff")

const WHITE := Color("f6fbff")
var phone := false
var panels: Array[TextureRect] = []
var targets: Array[SubViewport] = []
var art: Array[Control] = []
var age := -1.0
var title := TextureRect.new()
var title_age := 0.
var chart := ShaderMaterial.new()
var _boot_map := ColorRect.new()
var _live_map := ColorRect.new()
var _compass_heading := Vector2.INF
var caps := ColorRect.new()
var lens := ShaderMaterial.new()
var background := BackBufferCopy.new()
var travel := Vector4.ZERO
var status := Label.new()
var suit := -1
var velocity := -1
var hold_time := 0.
var holding := &""
var readiness := -1
var activity := -1
var heading := Vector2.UP
var location := Vector2.INF
var _map_draw_wait := 0.0
var portrait := Control.new()
var _portrait_cache: SubViewport
var performance_readout := Control.new()
var _frame_stats := ""

const Styles = preload("res://hud/styles.gd")
var style := Styles.SIGNAL
const Instrument = preload("res://hud/instrument.gd")
var drawing: Instrument
const Plate = preload("res://hud/plates.gd")
var plate: Plate
var badge_center := Vector2(66,61)
var badge_radius := 50.
var _bezel_cache: SubViewport
var _rim: Control
var _cache_images := {}
var _sizes := SIZES.duplicate()
var _center := MAP_CENTER
var _window := Vector2(124,82)
var _terrain := {}
var _last_facing := Vector2.INF
var facing := Vector2.UP

func bind_terrain(inland, soil, lakes) -> void:
	_terrain = {"inland":inland,"soil":soil,"park_lakes":lakes}
	_apply_terrain()

func _apply_terrain() -> void:
	if _terrain.is_empty(): return
	if style in [Styles.ULTIMATE,Styles.TABLET,Styles.FORT]:
		chart.set_shader_parameter("inland",_terrain.inland)
	if style == Styles.TABLET:
		chart.set_shader_parameter("soil",_terrain.soil)
		chart.set_shader_parameter("park_lakes",_terrain.park_lakes)
		chart.set_shader_parameter("terrain_ready",true)

func _select_style(next: int, index:int) -> void:
	var id:int = Plate.GROUPS.get(Styles.TAGS[index],-1) if index>=0 and index<Styles.TAGS.size() else -1
	if next == style and id == (plate.kind if plate else -1): return
	plate = Plate.new(id) if id>=0 else null
	style = next
	drawing = Styles.DRAWINGS[style].new() if style else null
	var tablet := style == Styles.TABLET
	var factor := 1 if phone else 2
	badge_center = plate.center() if plate else Styles.BADGES[style]
	badge_radius = plate.radius() if plate else Styles.RADII[style]
	_sizes[0] = plate.layout[2] if plate else Styles.LEFT[style]
	_sizes[1] = _sizes[0] if tablet else Vector2i(454,246 if style == Styles.ULTIMATE else 216)
	_center = Vector2(149,79) if tablet else Vector2(300,123) if style == Styles.ULTIMATE else MAP_CENTER
	_window = Styles.HALF[style] if tablet else Vector2(124,82)
	# Reuse the two panels and their draw connections across locker changes.
	for i in 2:
		targets[i].size = _sizes[i]*factor
		var fx: ShaderMaterial = panels[i].material
		fx.shader = SUIT_BOOT if style or (i==0 and plate!=null) else BOOT
		fx.set_shader_parameter("panel",i)
		if not style and (i!=0 or not plate): continue
		fx.set_shader_parameter("soft_rail",style == Styles.ULTIMATE and i == 0 and not plate)
		fx.set_shader_parameter("focus_point",badge_center if i == 0 else _center)
		fx.set_shader_parameter("focus_radius",badge_radius if i == 0 else 15.)
		fx.set_shader_parameter("density",float(factor))
	_portrait_cache.size = _sizes[0]*factor if style or plate else Vector2i(120,114)*factor
	_bezel_cache.size = targets[1].size
	for cache in [_portrait_cache,_bezel_cache]:
		var image: TextureRect = _cache_images[cache]
		image.size = cache.size
		cache.render_target_update_mode = SubViewport.UPDATE_ONCE
	_rim.queue_redraw()
	# Tablet badge and altitude sit on top of the glass.
	if tablet:
		move_child(panels[0],panels[1].get_index())
	elif panels[0].get_index() > _live_map.get_index():
		move_child(panels[0],_live_map.get_index())
	_boot_map.size = _window*2.*factor
	_boot_map.position = (_center-_window)*factor
	var blocks = chart.get_shader_parameter("blocks")
	var origin = chart.get_shader_parameter("field_origin")
	chart.shader = Styles.RADARS[style] if style != Styles.CLASSIC else CHART
	_map_tints()
	if style in [Styles.FORT,Styles.SHADOWS]:
		chart.set_shader_parameter("shadows",style==Styles.SHADOWS)
	chart.set_shader_parameter("blocks",blocks)
	chart.set_shader_parameter("field_origin",origin)
	if tablet:
		chart.set_shader_parameter("map_size",_window*2.)
	else:
		chart.set_shader_parameter("half_extent",Styles.HALF[style])
	_apply_terrain()
	# Classic has a compass instead of a street grid. Keep its tracker hit area.
	_live_map.modulate.a = 0. if style == Styles.CLASSIC else 1.
	_boot_map.modulate.a = _live_map.modulate.a
	location = Vector2.INF
	_compass_heading = Vector2.INF
	_last_facing = Vector2.INF
	_map_draw_wait = 0.
	_layout()
	if age >= 0.: restart(title.visible)

# A single plate key selects both the street window and the full tracker.
const MAP_KEYS := {2:"fort",6:"shadows",9:"future",0:"rivals",4:"edge",8:"alliance",10:"shattered"}
const MAP_TINTS := {
	"rivals":["252b3a","8c97ba","feffff","b2c0ea"],
	"shattered":["1d2b35","4f7182","829fac","5e8092"],
	"edge":["68719d","a7c9ff","181c25","0b0e16"],
	"alliance":["cbd4de","52a9f2","4a5f6d","141c27"]
}

func tracker_style() -> String:
	if style == Styles.SIGNAL and not plate and suit >= 0 and suit < Styles.TAGS.size():
		var tag: String = Styles.TAGS[suit]
		if SIGNAL_COLORS.has(tag): return "signal_" + tag
	return MAP_KEYS.get(plate.kind,Styles.TRACKER[style]) if plate else Styles.TRACKER[style]

func _map_tints() -> void:
	if style != Styles.SIGNAL and style != Styles.ULTIMATE: return
	var inks: Array = MAP_TINTS.get(tracker_style(),[])
	for i in 4:
		var key := "metal"+str(i)
		if inks.is_empty():
			chart.set_shader_parameter(key,null)
		else:
			var ink := Color(inks[i])
			chart.set_shader_parameter(key,Vector3(ink.r,ink.g,ink.b))

func tracker_hit(point: Vector2) -> bool:
	if not _live_map.is_visible_in_tree() or portrait_hit(point): return false
	var local := _live_map.get_global_transform().affine_inverse()*point
	var p := (local/_live_map.size*2.-Vector2.ONE)*_window
	if style==Styles.FORT: return maxf(absf(p.x),absf(p.y))<=82.
	if style in [Styles.CLASSIC,Styles.CITYWIDE,Styles.SPLIT,Styles.SHADOWS]:
		return (p/Styles.HALF[style]).length() <= 1.12
	return Rect2(Vector2.ZERO,_live_map.size).has_point(local)

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var factor := 1 if phone else 2
	for i in SIZES.size():
		var vp := SubViewport.new()
		vp.size = SIZES[i]*factor
		vp.transparent_bg = true
		vp.disable_3d = true
		if i == 0 and RenderingServer.get_current_rendering_method() != "gl_compatibility":
			vp.msaa_2d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(vp)
		targets.append(vp)
		if i == 1:
			var map := _boot_map
			map.position = (MAP_CENTER - Vector2(124,82))*factor
			map.size = Vector2(248,164)*factor
			chart.shader = CHART
			chart.set_shader_parameter("blocks",MAP)
			chart.set_shader_parameter("half_extent",MAP_HALF)
			map.material = chart
			vp.add_child(map)
			_live_map.material = chart
			_live_map.mouse_filter = MOUSE_FILTER_IGNORE
			_live_map.hide()
			add_child(_live_map)
		var layer := Control.new()
		layer.scale = Vector2.ONE*factor
		layer.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		vp.add_child(layer)
		art.append(layer)
		layer.draw.connect([_left,_navigation][i].bind(layer))
		if i == 0:
			portrait.scale = layer.scale
			portrait.texture_filter = layer.texture_filter
			# The speed bar changes constantly. Rasterize the portrait's
			# circles, atlas cutout and tick marks only when a suit changes.
			_portrait_cache = _cache_art(vp, portrait, Vector2i(120,114)*factor)
			portrait.draw.connect(_portrait)
		else:
			var bezel := Control.new()
			_rim = bezel
			bezel.scale = layer.scale
			bezel.draw.connect(_bezel.bind(bezel))
			_bezel_cache = _cache_art(vp, bezel, vp.size)
		var view := TextureRect.new()
		view.mouse_filter = MOUSE_FILTER_IGNORE
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.texture = vp.get_texture()
		view.texture_filter = TEXTURE_FILTER_LINEAR
		var fx := ShaderMaterial.new()
		fx.shader = BOOT
		fx.set_shader_parameter("panel",i)
		fx.set_shader_parameter("elapsed",-1.)
		view.material = fx
		add_child(view)
		panels.append(view)
	background.copy_mode = BackBufferCopy.COPY_MODE_RECT
	add_child(background)
	lens.shader = GLASS
	if not phone: _bake_key_labels()
	caps.material = lens
	caps.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(caps)
	title.mouse_filter = MOUSE_FILTER_IGNORE
	title.texture = WORDMARK
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var finish := ShaderMaterial.new()
	finish.shader = ENAMEL
	title.material = finish
	title.hide()
	add_child(title)
	status.mouse_filter = MOUSE_FILTER_IGNORE
	status.add_theme_color_override("font_color", Color("#b7f4ff"))
	status.add_theme_color_override("font_shadow_color", Color("#101625"))
	status.add_theme_constant_override("shadow_offset_x", 1)
	status.add_theme_constant_override("shadow_offset_y", 2)
	add_child(status)
	performance_readout.mouse_filter = MOUSE_FILTER_IGNORE
	performance_readout.draw.connect(_draw_performance)
	add_child(performance_readout)
	resized.connect(_layout)
	_layout()

func _cache_art(parent: SubViewport, canvas: Control, extent: Vector2i) -> SubViewport:
	var cache := SubViewport.new()
	cache.size = extent
	cache.disable_3d = true
	cache.transparent_bg = true
	cache.render_target_update_mode = SubViewport.UPDATE_ONCE
	parent.add_child(cache)
	cache.add_child(canvas)
	var image := TextureRect.new()
	image.texture = cache.get_texture()
	image.texture_filter = TEXTURE_FILTER_LINEAR
	parent.add_child(image)
	_cache_images[cache] = image
	return cache

func _bake_key_labels() -> void:
	# Render the configured keyboard bindings once. The glass shader samples this
	# strip inside each dome, so the type follows the press and startup glitch.
	var atlas := SubViewport.new()
	atlas.disable_3d = true
	atlas.transparent_bg = true
	atlas.size = Vector2i(384,96)
	atlas.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(atlas)
	var bold := FontVariation.new()
	bold.base_font = preload("res://assets/signal/SignalWide.ttf")
	bold.variation_embolden = .28
	for i in ACTIONS.size():
		if InputMap.has_action(ACTIONS[i]):
			for event in InputMap.action_get_events(ACTIONS[i]):
				if event is InputEventKey:
					key_names[i] = OS.get_keycode_string(event.keycode)
					break
		var glyph := Label.new()
		glyph.text = key_names[i]
		glyph.position = Vector2(96*i,0)
		glyph.size = Vector2(96,96)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.add_theme_font_override("font",bold)
		glyph.add_theme_font_size_override("font_size",68)
		atlas.add_child(glyph)
	lens.set_shader_parameter("labels",atlas.get_texture())

func _layout() -> void:
	var ratio := minf(size.x/1450.,size.y/900.)
	if style: ratio = minf(size.x/1280.,size.y/800.)
	for i in panels.size():
		var extent := Vector2(_sizes[i])*ratio
		panels[i].size = extent
		panels[i].position = (size-extent)*[Vector2.ZERO,Vector2.ONE][i]
	if phone:
		var unit := minf(size.x/1170.,size.y/835.)
		panels[0].size = Vector2(_sizes[0])*unit
		panels[0].position = Vector2(size.x*.046,size.y*.016)
		panels[1].size = Vector2(_sizes[1])*unit
		panels[1].position = Vector2(size.x*.05-_center.x*unit+117.*unit,panels[0].size.y*.82)
	if style == Styles.TABLET:
		panels[1].position = Vector2(24,24)*ratio if phone else size-panels[1].size-Vector2(52,42)*ratio
		panels[0].position = panels[1].position
	elif style and not phone:
		panels[1].position -= Vector2(20,24)*ratio
	elif (style or plate) and phone:
		panels[1].position.y = panels[0].position.y+panels[0].size.y
	if style==Styles.SHADOWS:
		var unit:float=panels[1].size.x/454.
		panels[1].position=Vector2(110.*unit,size.y-113.*unit)-_center*unit
		panels[0].position=size-panels[0].size-Vector2(18,22)*unit
	elif style==Styles.FORT:
		panels[1].position=size-panels[1].size-Vector2(0,14)*ratio
		panels[1].position.x=size.x-113.*panels[1].size.x/454.-_center.x*panels[1].size.x/454.
	var map_scale := panels[1].size / Vector2(_sizes[1])
	_live_map.size = (_window*2.) * map_scale
	_live_map.position = panels[1].position + (_center - _window) * map_scale
	# Rotate the live glass and baked rim around the same optical center.
	panels[0].pivot_offset = panels[0].size*.5
	panels[1].pivot_offset = _center*map_scale
	if style == Styles.TABLET: panels[0].pivot_offset = panels[1].pivot_offset
	_live_map.pivot_offset = _live_map.size*.5
	# Keep the live field, cached rim, and portrait on the same basis.
	for panel in panels:
		panel.rotation = HUD_ROLL
	_live_map.rotation = HUD_ROLL
	if style == Styles.SIGNAL and not plate:
		panels[0].position.y += 19.*panels[0].size.y/146.
	if style == Styles.ULTIMATE:
		panels[0].position.y += 10.*panels[0].size.y/126.
	caps.size = Vector2(164,164)*ratio
	caps.pivot_offset = caps.size*.5
	caps.rotation = HUD_ROLL
	caps.position = panels[1].get_transform()* (CAP_CENTER*map_scale) - caps.pivot_offset
	background.rect = Rect2(caps.position,caps.size).grow(2.)

	performance_readout.position = Vector2(size.x - 344. * ratio, 30. * ratio)
	performance_readout.scale = Vector2.ONE * ratio
	if phone: performance_readout.position = Vector2(size.x*.5-159.*ratio,size.y*.025)
	status.position = Vector2(28., _sizes[0].y if style else 138.) * ratio
	status.add_theme_font_size_override("font_size", maxi(12, roundi(17. * ratio)))
	var width := minf(size.x*.48,size.y*.86)
	title.size = Vector2(width,width*WORDMARK.get_height()/WORDMARK.get_width())
	title.pivot_offset = title.size*.5
	title.position = Vector2(.5*size.x, maxf(.22*size.y,115.*ratio+title.pivot_offset.y))-title.pivot_offset

func portrait_transform() -> Transform2D:
	var unit := panels[0].size.x/float(_sizes[0].x)
	return panels[0].get_global_transform()*Transform2D(0.,Vector2.ONE*(badge_radius*unit/50.),0.,badge_center*unit)

func portrait_hit(screen: Vector2) -> bool:
	return (portrait_transform().affine_inverse()*screen).length() <= 50.

func _title_frame(dt: float) -> void:
	title_age += dt
	if title_age >= 2.65:
		title.hide()
		return
	# Short settle, then leave the playfield clear for traversal.
	var entry := clampf(title_age/.48,0.,1.)
	var exit := smoothstep(2.18,2.65,title_age)
	var zoom := 1.+.26*pow(1.-entry,3.)-.035*sin(PI*entry)-.07*exit
	title.scale = Vector2.ONE*zoom
	title.material.set_shader_parameter("age",title_age)

func restart(with_title := false) -> void:
	title.visible = with_title
	title_age = 0.
	if with_title:
		_title_frame(0.)
	age = 0.
	_live_map.hide()
	_boot_map.show()
	_refresh(1)

func _refresh(i: int) -> void:
	art[i].queue_redraw()
	targets[i].render_target_update_mode = SubViewport.UPDATE_ONCE

func present(dt: float, index: int, pos: Vector3, forward: Vector3, speed: float,
		web_ready: float, action: int, held: StringName = &"") -> void:
	if suit != index:
		_select_style(Styles.for_suit(index),index)
		# Same-layout swaps skip the style rebuild but still need new inks.
		if style == Styles.SIGNAL and not plate and index>=0 and index<Styles.TAGS.size():
			var pair: Array = SIGNAL_COLORS[Styles.TAGS[index]]
			recolor(Color(pair[0]), Color(pair[1]))
		else:
			metal=Color("7a93c9")
			flare=Color("42ffef")
			enamel=Color("174a78")
			pearl=Color("dfedf9")
	if _arrival_view and _arrival_view.visible:_arrival_frame(dt)
	if age < 0.:
		restart(true)
	if title.visible:
		_title_frame(dt)
	if age < 1.8:
		age += dt
		for i in panels.size():
			panels[i].material.set_shader_parameter("elapsed",age-(0. if style == Styles.TABLET else DELAY[i]))
		lens.set_shader_parameter("elapsed",age-.06)
	# Keep the scan composited until it settles. Then shade the moving
	# city directly under the cached bezel instead of redrawing the dial.
	if age >= DELAY[1] + 1.18 and not _live_map.visible:
		_boot_map.hide()
		_live_map.show()
		_refresh(1)
	_update_hold(dt,held)
	var previous := travel
	for i in 4:
		travel[i] = move_toward(travel[i],float(i==action),dt*12.)
	if previous != travel:
		lens.set_shader_parameter("travel",travel)
	var ready_steps := clampi(roundi(web_ready*100),0,100)
	if suit != index:
		portrait.queue_redraw()
		_portrait_cache.render_target_update_mode = SubViewport.UPDATE_ONCE
	var changed := velocity != roundi(speed)
	if plate:
		plate.suit = index
		plate.velocity = roundi(speed)
		plate.readiness = ready_steps
	if drawing:
		if style == Styles.TABLET: changed = drawing.altitude != roundi(pos.y)
		if style == Styles.ULTIMATE and not plate: changed = false
		drawing.suit = index
		drawing.readiness = ready_steps
		drawing.velocity = roundi(speed)
		drawing.altitude = roundi(pos.y)
		if style != Styles.CLASSIC and facing != _last_facing:
			chart.set_shader_parameter("facing",facing)
			_last_facing = facing
			if _boot_map.visible: targets[1].render_target_update_mode = SubViewport.UPDATE_ONCE
	if suit != index or readiness != ready_steps or changed:
		readiness = ready_steps
		suit = index
		velocity = roundi(speed)
		_refresh(0)
	activity = action
	var aim := Vector2(forward.x,forward.z)
	if aim.length_squared() < .0001:
		aim = heading
	aim = aim.normalized()
	if style == Styles.CLASSIC:
		var angle := aim.angle_to(facing)
		if absf(angle-drawing.bearing) > .005:
			drawing.bearing = angle
			_refresh(1)
		return
	var xz := Vector2(pos.x,pos.z)
	_map_draw_wait -= dt
	if _map_draw_wait <= 0.0 and (location.distance_squared_to(xz) > .015 or heading.distance_squared_to(aim) > .000005):
		_map_draw_wait = 1.0 / (15. if phone else 24.) if OS.has_feature("full_city_web") else 0.
		var turn := _compass_heading.distance_squared_to(aim) > .00008
		location = xz
		heading = aim
		if drawing: drawing.heading = aim
		chart.set_shader_parameter("center",xz)
		chart.set_shader_parameter("ahead",aim)
		# Moving the map only changes shader uniforms. Rebuild compass ticks on turns.
		if turn and style in [Styles.SIGNAL,Styles.CITYWIDE]:
			_compass_heading = aim
			_refresh(1)
		elif _boot_map.visible:
			targets[1].render_target_update_mode = SubViewport.UPDATE_ONCE

func _update_hold(dt: float, held: StringName) -> void:
	# The arc is a timer for the current input, independent of speed or stamina.
	var previous := hold_time
	if held != &"" and held != holding:
		hold_time = 0.
	holding = held
	if held == &"":
		hold_time = move_toward(hold_time,0.,dt/.20)
	else:
		var duration := .75
		if held == &"swing": duration = .55
		elif held == &"jump": duration = preload("res://traversal.gd").MAX_CHARGE_TIME
		hold_time = minf(1.,hold_time + dt/duration)
	if previous != hold_time or age <= dt:
		panels[0].material.set_shader_parameter("progress",hold_time)

func _path(c, pts: Array, color: Color, width := 1.) -> void:
	c.draw_polyline(PackedVector2Array(pts),color,width,true)

func _arc(c, p, r, a, b, color, width) -> void:
	c.draw_arc(p,r,deg_to_rad(a),deg_to_rad(b),72,color,width,true)

func _type(c, at: Vector2, label: String, height: int, color: Color) -> void:
	var font := preload("res://assets/signal/SignalWide.ttf")
	var pos := at-Vector2(font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,height).x*.5,0)
	c.draw_string_outline(font,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,height,3,INK)
	c.draw_string(font,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,height,color)

const SIGNAL_COLORS := {"gwen": ["e3e2e3", "ff6bb5"], "miles": ["838389", "ff5455"], "miles_alt": ["7c7e85", "ff3a3c"], "street": ["67a3b3", "ff5052"], "miles_jacket": ["5f997f", "ff2f2e"], "punk_mask": ["3167dd", "ff3c42"], "punk_open": ["406dce", "ff323e"], "peter": ["3c3ab4", "ff2e51"], "pavitr": ["d22f2e", "ffbb66"], "sm2099_atsv": ["2a3cbf", "ff2e4f"], "noir": ["8d939b", "fdfeff"], "homemade": ["6978a2", "ff4655"], "stark": ["5683b3", "ff3344"], "masked": ["8a8486", "ff5865"], "unmasked": ["8a8486", "ff5765"], "night_monkey": ["959495", "ffffff"], "iron_spider": ["982127", "ffbe7e"], "hybrid": ["d03341", "ffc983"], "black_gold": ["979190", "ffd5a9"], "gold_unmasked": ["97968f", "ffe8ad"], "final_swing": ["2a78bd", "ff2e3b"], "brand_new_day": ["3f78b8", "ff3c59"], "symbiote_ps5": ["959699", "feffff"], "ps4": ["64789f", "ff8980"], "ps4_alt": ["556999", "ff6d66"]}
var metal := Color("7a93c9")
var flare := Color("42ffef")
var enamel := Color("174a78")
var pearl := Color("dfedf9")
func recolor(base:Color,accent:Color):
	metal=base
	flare=accent
	enamel=base.darkened(.42)
	pearl=base.lerp(Color.WHITE,.49)
	var swatches=[base.darkened(.84),base,base.lerp(Color.WHITE,.66),accent.lightened(.18)]
	for j in 4:
		var color:Color=swatches[j]
		chart.set_shader_parameter("metal"+str(j),Vector3(color.r,color.g,color.b))
	_rim.queue_redraw()
	_bezel_cache.render_target_update_mode=SubViewport.UPDATE_ONCE
	_refresh(1)

func _left(c: Control) -> void:
	if plate:
		plate._left(c)
		return
	if drawing:
		drawing._left(c)
		return
	if suit < 0: return
	c.draw_set_transform(Vector2(108,42))
	var width := 336.
	var fill := width*readiness/100.
	var edge := Color("edf8ffbf")
	var mint := flare
	# One white recovery strip with an open stepped outline.
	c.draw_rect(Rect2(0,0,width,15),Color(enamel.darkened(.68),.91))
	if fill > 0:
		c.draw_rect(Rect2(0,1,fill,13),pearl)
		c.draw_line(Vector2(0,2),Vector2(fill,2),WHITE,1.,true)
	_hairline(c,[Vector2(1,-4),Vector2(width+5,-4),Vector2(width+5,19),Vector2(width-16,19)])
	_hairline(c,[Vector2(0,19),Vector2(41,19),Vector2(47,25),Vector2(97,25)])
	_path(c,[Vector2(fill-3,-11),Vector2(fill,-8),Vector2(fill+3,-11)],WHITE,1.4)
	# The teal strip remains a speed readout. Each third represents 20 m/s.
	var run := 246.*clampf(velocity/60.,0.,1.)
	c.draw_rect(Rect2(45,32,246,9),Color(enamel.darkened(.65),.93))
	c.draw_rect(Rect2(45,34,246,5),Color("cfe4fa68"))
	if run > 0.:
		for k in range(5,0,-1):
			c.draw_rect(Rect2(45-k,33-k,run+k*2,7+k*2),Color(flare,.12))
		c.draw_rect(Rect2(45,33,run,7),flare.darkened(.26))
		c.draw_rect(Rect2(45,34,run,4),mint)
	for k in 4:
		var x := 45.+k*82.
		c.draw_line(Vector2(x,30),Vector2(x,43),edge,1.15,true)
	for x in [27,33]:
		_path(c,[Vector2(x,32),Vector2(x+4,36.5),Vector2(x,41)],WHITE,1.7)
	_hairline(c,[Vector2(302,30),Vector2(302,47),Vector2(265,47)])
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

func _portrait() -> void:
	if plate:
		plate._portrait(portrait)
		return
	if drawing:
		drawing._portrait(portrait)
		return
	if suit < 0: return
	var c := portrait
	var p := Vector2(66,61)
	c.draw_circle(p,49,Color("02081485"),true,-1,true)
	c.draw_circle(p,46,INK,true,-1,true)
	for j in 16:
		c.draw_circle(p+Vector2(-.4,.6)*j,42.-j,metal.darkened(.87).lerp(enamel,j/16.))
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var crop := Vector2(.5,.47)
	var radius := .444
	for j in 96:
		var unit := Vector2.from_angle(TAU*j/96.)
		pts.append(p+unit*41.)
		uvs.append((Vector2(suit%5,floori(suit/5.))+crop+unit*radius)/preload("res://suit_catalog.gd").ATLAS_SIZE)
	c.draw_colored_polygon(pts,Color.WHITE,uvs,ROSTER)
	_arc(c,p,42,0,360,flare,2.1)
	_arc(c,p,46,0,360,metal.darkened(.43),5.)
	_arc(c,p,49,0,360,pearl,1.)
	for j in 12:
		var v := Vector2.from_angle(TAU*j/12.)
		c.draw_line(p+v*48.,p+v*50.,WHITE,1.,true)

func show_performance(fps: int, p95: float, resolution: int) -> void:
	var text := "%d FPS · %.1f ms p95 · %d%% 3D" % [fps,p95,resolution]
	if text == _frame_stats: return
	_frame_stats = text
	performance_readout.queue_redraw()

func _draw_performance() -> void:
	if _frame_stats.is_empty(): return
	var c := performance_readout
	var outline := [Vector2(16,0),Vector2(318,0),Vector2(318,28),Vector2(295,35),Vector2(0,35),Vector2(0,14)]
	c.draw_colored_polygon(PackedVector2Array(outline), Color("101c37bc"))
	_hairline(c,[outline[5],outline[0],outline[1],Vector2(318,13)],.89)
	_hairline(c,[outline[2],outline[3],outline[4],Vector2(0,23)],.67)
	_path(c,[Vector2(301,5),Vector2(313,5),Vector2(313,13)],ICE,1.3)
	_type(c,Vector2(159,23),_frame_stats,14,WHITE)

func _hairline(c: Control, points: Array, opacity := .76) -> void:
	_path(c,points,Color("050c215c"),2.2)
	_path(c,points,Color(pearl,opacity),1.)

func _bezel(c: Control) -> void:
	if drawing:
		drawing._bezel(c)
		return
	var center := MAP_CENTER
	# The outer bracket, compass, and inset follow the same projection as the city.
	c.draw_set_transform(center)
	var half := MAP_HALF
	var rim := Rect2(-half,2.*half)
	c.draw_rect(rim,Color("07112caa"),false,3.,true)
	c.draw_rect(rim,Color(pearl,.75),false,1.,true)
	for side in [-1,1]:
		for vertical in [-1,1]:
			var corner := Vector2(side,vertical)*half
			var inside := corner - Vector2(side,vertical)*4.
			_hairline(c,[inside-Vector2(side*18,0),inside,inside-Vector2(0,vertical*12)],.68)
	# The top rule is split to keep the live compass legible over bright skies.
	var frame := half+Vector2(10,9)
	_hairline(c,[Vector2(-frame.x,-frame.y+17),-frame,Vector2(-95,-frame.y)])
	_hairline(c,[Vector2(95,-frame.y),Vector2(frame.x,-frame.y),frame,frame-Vector2(52,0)])
	_hairline(c,[Vector2(-frame.x,frame.y-38),Vector2(-frame.x,frame.y),Vector2(-69,frame.y)])
	for side in [-1,1]:
		var x: float = side*frame.x
		_hairline(c,[Vector2(x,-frame.y-7),Vector2(x,-frame.y+3)])
		_hairline(c,[Vector2(x-3,0),Vector2(x+3,0)])
	_path(c,[Vector2(-4,-half.y-3),Vector2(0,-half.y-6),Vector2(4,-half.y-3)],WHITE,1.3)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	# Small hollow navigation pip, centered over the player's actual world sample.
	for i in range(16,5,-1):
		c.draw_circle(center,i,Color(flare,.07),true,-1,true)
	var arrow := [center+Vector2(0,-8),center+Vector2(6,6),center+Vector2(0,3),center+Vector2(-6,6)]
	_path(c,arrow+[arrow[0]],Color("081833e2"),4.)
	c.draw_colored_polygon(arrow,Color("103055"))
	_path(c,arrow+[arrow[0]],flare,2.)

func _navigation(c: Control) -> void:
	if drawing:
		drawing._navigation(c)
		return
	c.draw_set_transform(MAP_CENTER)
	var frame := MAP_HALF+Vector2(10,9)
	var bearing := Vector2.UP.angle_to(heading)
	for j in range(-32,32):
		var x := wrapf(j*PI/32.-bearing,-PI,PI)*42.
		if absf(x)>92.: continue
		var point := Vector2(x,-frame.y)
		if j%16==0:
			_type(c,point+Vector2(0,4),["N","E","S","W"][posmod(j/16,4)],12,WHITE)
		elif abs(j%16)>1 and abs(j%16)<15:
			var h := 2.5 if j%4==0 else 1.
			_hairline(c,[point-Vector2(0,h),point+Vector2(0,h)],.72)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

# Cache the lettering once per crossing, then use the instrument boot pass.
var _arrival_view: TextureRect
var _arrival_target: SubViewport
var _arrival_art: Control
# The HUD scan settles at 1.18. Reverse it before hiding the cached glass.
const ARRIVAL_SCAN := 1.18
const ARRIVAL_IN := .88
const ARRIVAL_OUT := .68
var _arrival_age := 0.
var _arrival_name := ""
var _arrival_street := ""

var _arrival_scale := 1.
var _arrival_duration := 3.8

func show_arrival(borough: String, street: String, tier: int = 1) -> void:
	_arrival_scale = .72 if tier==0 else (1.12 if tier==2 else .94)
	_arrival_duration = 2.55 if tier==0 else (3.8 if tier==2 else 3.4)
	if not _arrival_view:
		_arrival_target = SubViewport.new()
		_arrival_target.size = Vector2i(1320,208)
		_arrival_target.disable_3d = true
		_arrival_target.transparent_bg = true
		add_child(_arrival_target)
		_arrival_art = Control.new()
		_arrival_art.draw.connect(_draw_arrival)
		_arrival_target.add_child(_arrival_art)
		_arrival_view = TextureRect.new()
		_arrival_view.mouse_filter = MOUSE_FILTER_IGNORE
		_arrival_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_arrival_view.texture = _arrival_target.get_texture()
		var fx := ShaderMaterial.new()
		fx.shader = BOOT
		fx.set_shader_parameter("panel",1)
		_arrival_view.material = fx
		add_child(_arrival_view)
	_arrival_name = "ARRIVED IN " + borough.to_upper()
	_arrival_street = "YOU'RE @ " + street.to_upper()
	_arrival_age = 0.
	_arrival_art.queue_redraw()
	_arrival_target.render_target_update_mode = SubViewport.UPDATE_ONCE
	_arrival_view.show()
	_arrival_frame(0.)

func _arrival_frame(dt: float) -> void:
	_arrival_age += dt
	if _arrival_age >= _arrival_duration:
		_arrival_view.hide()
		return
	var ratio := minf(size.x/1450.,size.y/900.)
	_arrival_view.size = Vector2(660,104)*ratio*_arrival_scale
	_arrival_view.position = Vector2((size.x-_arrival_view.size.x)*.5, maxf((193. if phone else 124.)*ratio, size.y*.075))
	var remaining := _arrival_duration - _arrival_age
	var phase := minf(1.,minf(_arrival_age / ARRIVAL_IN,remaining / ARRIVAL_OUT))
	_arrival_view.material.set_shader_parameter("elapsed",ARRIVAL_SCAN * phase)

func _draw_arrival() -> void:
	var c := _arrival_art
	var poly := PackedVector2Array([Vector2(22,85),Vector2(96,14),Vector2(1224,14),Vector2(1298,85),Vector2(1186,190),Vector2(134,190)])
	# Frosted blue gradient and a narrow reflected rim, cached with the type.
	var top := Color("406787cf")
	var base := Color("102c4abb")
	c.draw_polygon(poly,PackedColorArray([base,top,top,base,base,base]))
	c.draw_colored_polygon(PackedVector2Array([Vector2(22,85),Vector2(96,14),Vector2(1224,14),Vector2(1260,49),Vector2(42,103)]),Color("c6f7ff13"))
	c.draw_line(Vector2(96,15),Vector2(1224,15),Color("e5ffffcc"),3.,true)
	c.draw_line(Vector2(134,189),Vector2(1186,189),Color("95eaff77"),2.,true)
	var ice := Color("91f6ff")
	for side in [-1,1]:
		var edge := Vector2(660+side*636,85)
		c.draw_polyline(PackedVector2Array([edge+Vector2(-side*74,-71),edge,edge+Vector2(-side*111,105)]),ice,4.,true)
		c.draw_line(edge+Vector2(-side*130,105),edge+Vector2(-side*236,105),ice,4.)
	c.draw_line(Vector2(144,108),Vector2(1176,108),Color("4bc2dcaa"),2.)
	var font := preload("res://assets/signal/SignalWide.ttf")
	for text in [_arrival_name,_arrival_street]:
		var first: bool = text == _arrival_name
		var px := 58 if first else 36
		var parts: PackedStringArray = text.split("@",true,1)
		var width := font.get_string_size(parts[0],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if not first:width+=px+font.get_string_size(parts[1],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		px = floori(px*minf(1.,1000./maxf(1.,width)))
		if first:
			_type(c,Vector2(660,87),text,px,Color.WHITE)
			continue
		# SignalWide has no at-sign. Match its stroke and cap height.
		var left := font.get_string_size(parts[0],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var right := font.get_string_size(parts[1],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var center := Vector2(660+(left-right)*.5,161-px*.33)
		_type(c,Vector2(center.x-(px+left)*.5,161),parts[0],px,ice)
		_type(c,Vector2(center.x+(px+right)*.5,161),parts[1],px,ice)
		c.draw_arc(center,px*.39,1.02,TAU+.16,36,ice,px*.081,true)
		c.draw_arc(center,px*.176,0.,TAU,24,ice,px*.081,true)
		c.draw_polyline(PackedVector2Array([center+Vector2(.17,-.18)*px,center+Vector2(.17,.13)*px,center+Vector2(.29,.13)*px,center+Vector2(.39,.06)*px]),ice,px*.081,true)
