extends CanvasLayer
## Input adapter for the installed game. Traversal and action selection stay in playtest.
var game
var root := Control.new()
var panel := PanelContainer.new()
var icons := {}
var touches := {}
var origin := Vector2.ZERO
var axis := Vector2.ZERO
var radius := 90.
var last_page := ""
var pad := Control.new()
var held := 0
var prefs := ConfigFile.new()
const PREFS := "user://phone.cfg"
const KEYS := {"swing":1,"jump":2,"zip":4}
const FACES := {"swing":1,"jump":2,"zip":3,"trick":0,"suits":3,"pause":1,"closebag":1}

func setup(owner_game) -> void:
	game = owner_game
	layer = 60
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := OS.get_executable_path().get_base_dir().path_join("City")
	var sheet := ImageTexture.create_from_image(Image.load_from_file(path+"/keys.png"))
	root.add_child(pad)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_stick)
	for key in FACES:
		var face := TextureRect.new()
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tile := AtlasTexture.new()
		tile.atlas = sheet
		var extent := sheet.get_size()/Vector2(4,2)
		tile.region = Rect2(Vector2(FACES[key],0)*extent, extent)
		face.texture = tile
		var mark := TextureRect.new()
		var svg := Image.new()
		svg.load_svg_from_string(FileAccess.get_file_as_string(path+"/"+key+".svg"),3.)
		mark.texture = ImageTexture.create_from_image(svg)
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(mark)
		root.add_child(face)
		icons[key]=face
	root.add_child(panel)
	panel.hide()
	_build_settings()
	root.resized.connect(_layout)
	_layout()
	_page()

func _layout() -> void:
	var size := root.size
	var u := minf(size.y*.178,size.x*.103)
	radius=u*.8
	var base := size-Vector2(size.x*.065+u*.5,u*.85)
	var top := Vector2(base.x,u*.52)
	var positions := {"swing":base+Vector2.UP*u,"jump":base+Vector2.LEFT*u,"trick":base+Vector2(-1,-2)*u,"zip":base+Vector2(-2,-1)*u,"pause":top,"suits":top+Vector2.LEFT*u*.8,"closebag":top}
	for key in icons:
		var face: TextureRect=icons[key]
		var w:=u*(.72 if key in ["suits","pause","closebag"] else 1.)
		face.size=Vector2.ONE*w
		face.position=positions[key]-face.size*.5
		var mark: TextureRect=face.get_child(0)
		mark.size=face.size*.57
		mark.position=(face.size-mark.size)*.5+Vector2.from_angle((FACES[key]-1)*PI*.5)*w*.065
	origin=Vector2(size.x*.145,size.y*.735)
	pad.queue_redraw()
	panel.size=Vector2(minf(size.x*.8,760.),size.y*.86)
	panel.position=(size-panel.size)*.5

func _draw_stick() -> void:
	pad.draw_circle(origin,radius,Color("071e4399"))
	pad.draw_arc(origin,radius,0,TAU,60,Color("86dcff"),3,true)
	pad.draw_circle(origin+axis*radius*.74,radius*.42,Color("96d6f5de"))

func _page() -> void:
	var page: String="hidden" if game.paused or game.starter else ("closet" if game.quick_locker and game.quick_locker.open else "game")
	if page==last_page:return
	last_page=page
	_reset()
	for key in icons: icons[key].visible=page==("closet" if key=="closebag" else "game")
	pad.visible=page=="game"

func _reset() -> void:
	touches.clear()
	game._phone_event(["clear"])
	_keys(0)
	axis=Vector2.ZERO
	pad.queue_redraw()

func _keys(mask:int) -> void:
	held=mask
	game._phone_event(["keys",held])
	for key in icons:
		var tile: AtlasTexture=icons[key].texture
		var box:=tile.region
		box.position.y=box.size.y if held & int(KEYS.get(key,16 if key=="trick" else 0)) else 0.
		tile.region=box

func _process(_dt:float) -> void:
	_page()
	for id in touches:
		var f:Dictionary=touches[id]
		if f.key=="trick" and (held & 16) == 0 and Time.get_ticks_msec()-f.start>=215:_keys(held|16)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and game and game.ready_for_play:
		_reset()
		if last_page=="game":game._phone_event(["pause"])

func _input(e:InputEvent) -> void:
	if not game or game.paused or not (e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	var pt:Vector2=e.position
	var id:int=e.index
	if e is InputEventScreenTouch and e.pressed:
		var key: String="tap" if last_page!="game" else ("stick" if pt.x<root.size.x*.43 else "look")
		for k in icons:
			if icons[k].visible and icons[k].get_global_rect().has_point(pt):
				key=k
				break
		for other in touches.values():
			if other.key==key:return
		touches[id]={"key":key,"at":pt,"distance":0.,"start":Time.get_ticks_msec()}
		if key=="stick":
			origin=pt
			pad.queue_redraw()
		if KEYS.has(key):_keys(held|KEYS[key])
		return
	if not touches.has(id):return
	var f:Dictionary=touches[id]
	f.distance=maxf(f.distance,pt.distance_to(f.at))
	if e is InputEventScreenDrag:
		if f.key=="stick":
			axis=((pt-origin)/radius).limit_length()
			var v:=axis.normalized()*maxf(0.,(axis.length()-.105)/.895)
			game._phone_event(["stick",v.x,v.y])
			pad.queue_redraw()
		elif f.key=="jump" and icons.swing.get_global_rect().has_point(pt):_keys(held|32)
		elif f.key in ["swing","look"]:game._steer_camera(e.relative*(900./root.size.x))
		return
	touches.erase(id)
	if KEYS.has(f.key):_keys(held & ~(34 if f.key=="jump" else KEYS[f.key]))
	elif f.key=="stick":
		axis=Vector2.ZERO
		pad.queue_redraw()
		game._phone_event(["stick",0,0])
	elif f.key=="trick":
		if not e.canceled and (held & 16) == 0:_keys(held|8)
		_keys(held & ~24)
	elif not e.canceled and f.distance<radius*.47:
		match f.key:
			"pause":game._phone_event(["pause"])
			"suits","closebag":game._phone_event(["closet"])
			"tap":game._phone_event(["tap",pt.x/root.size.x,pt.y/root.size.y])
			"look":
				if Time.get_ticks_msec()-f.start>450:game._phone_event(["inspect"])

func show_menu(active:bool) -> void:
	panel.visible=active
	_page()

func _choice(key:String,value:int) -> void:
	if key=="fps":
		game._automatic_fps=value==0
		game._target_fps=60 if value==0 else value
		game._update_cadence()
		game._reset_frame_budget(game._applied_scale)
	else:game._settings_action([key,value])

func _build_settings() -> void:
	prefs.load(PREFS)
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color("061b36f5")
	bg.border_color=Color("69eaff")
	bg.set_border_width_all(2)
	bg.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel",bg)
	var column:=VBoxContainer.new()
	panel.add_child(column)
	var resume:=Button.new()
	resume.text="▶   RESUME"
	resume.custom_minimum_size.y=80
	resume.add_theme_font_size_override("font_size",32)
	resume.pressed.connect(func():game._settings_action(["resume",0]))
	column.add_child(resume)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var rows:=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var picker:=Button.new()
	picker.text="APP ICON     ›"
	picker.custom_minimum_size.y=78
	picker.add_theme_font_size_override("font_size",27)
	picker.add_theme_color_override("font_color",Color("a8edff"))
	picker.pressed.connect(func():
		var request:=FileAccess.open("user://show-icons", FileAccess.WRITE)
		if request: request.close())
	rows.add_child(picker)
	var options:={"cameraProfile":game.player.follow_camera.NAMES,"style":game.WebQuality.IDS,"fps":[0,30,60],"sky":game.Atmospheres.PROFILES.map(func(profile):return profile[0]),"animation":["Mixed","Venom"],"motion":[0,25,50,75,100],"blur":[0,25,35,50,75,100],"fov":[0,5,10,15],"brightness":[50,75,100,125,150],"detail":[0,1,2,3]}
	var initial:={"style":2,"fps":0,"sky":game.city.atmosphere_index,"animation":int(game.player.hero.venom_only),"motion":4,"blur":2,"brightness":2,"hud":1,"paper":1,"drift":1,"vignette":1}
	for key in ["style","cameraProfile","fps","sky","animation","motion","blur","reduced","cadence","paper","reflection","vignette","drift","brightness","fov","detail","hud","meter"]:
		var values:Array=options.get(key,["Off","On"])
		var label:=Button.new()
		label.custom_minimum_size.y=78
		label.add_theme_font_size_override("font_size",27)
		label.add_theme_color_override("font_color",Color("a8edff"))
		rows.add_child(label)
		var update:=func(index:int):
			if key=="cameraProfile":label.icon=game.player.follow_camera.Icons.texture(index,36)
			label.text=("CAMERA" if key=="cameraProfile" else key.to_upper())+"     ‹   "+("AUTO" if key=="fps" and index==0 else str(values[index]).to_upper())+"   ›"
			_choice(key,values[index] if key in ["fps","motion","blur","brightness","fov"] else index)
			label.set_meta("slot",index)
		var saved:=int(prefs.get_value("options",key,initial.get(key,0)))
		var slot:=0 if key=="cameraProfile" and saved>=values.size() else clampi(saved,0,values.size()-1)
		if key=="cameraProfile" or prefs.has_section_key("options",key):update.call(slot)
		else:
			label.set_meta("slot",slot)
			label.text=("CAMERA" if key=="cameraProfile" else key.to_upper())+"     ‹   "+("AUTO" if key=="fps" and slot==0 else str(values[slot]).to_upper())+"   ›"
		label.pressed.connect(func():
			var next:int=(int(label.get_meta("slot"))+1)%values.size()
			update.call(next)
			prefs.set_value("options",key,next)
			prefs.save(PREFS))
	var restart:=Button.new()
	restart.text="BACK TO THE ROOF"
	restart.custom_minimum_size.y=76
	restart.pressed.connect(func():game._settings_action(["roof",0]))
	rows.add_child(restart)
