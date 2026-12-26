extends Control
## Hold Alt/Option to point at the portrait while playing. Tab is the direct shortcut.
const Grid = preload("res://locker_grid.gd")
var game
var grid := Grid.new()
var logo := preload("res://locker_title.gd").new()
var open := false
var age := 0.
var closing := false
var busy := false
var pointer := false
var swallow_click := false
var confirm := -1.
var portrait_hover := false

func setup(host) -> void:
	game = host
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	grid.panel.phone = game.phone
	grid.setup(true)
	add_child(grid)
	logo.fast = true
	add_child(logo)
	logo.hide()
	grid.hide()
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var unit := minf(size.x/1450.,size.y/900.)
	grid.position = Vector2(14,116)*unit
	grid.size = grid.panel.size*unit*.74
	if game.phone:
		grid.size = grid.panel.size*minf(size.x*.84/grid.panel.size.x,size.y*.78/grid.panel.size.y)
		grid.position = (size-grid.size)*.5 + Vector2(0,size.y*.067)
	var width := minf(size.x*.41,size.y*.65)
	if game.phone: width = minf(grid.size.x,size.y*.44)
	logo.size = Vector2(width,width*460./1640.)
	logo.position = Vector2((size.x-width)*.5,size.y*.045)
	if game.phone:
		logo.position.y = grid.position.y-logo.size.y-size.y*.018

func _hover(enabled: bool) -> void:
	if enabled == portrait_hover: return
	portrait_hover = enabled
	queue_redraw()

func _draw() -> void:
	if not portrait_hover: return
	var unit := minf(size.x/1450.,size.y/900.)
	var center := Vector2(66.,61.)*unit
	draw_arc(center,51.*unit,0.,TAU,80,Color("41d7ff44"),6.*unit,true)
	draw_arc(center,51.*unit,0.,TAU,80,Color("a2feff"),1.5*unit,true)

func _pointer(enabled: bool) -> void:
	if not enabled and not open: _hover(false)
	pointer = enabled
	game.set_pointer_capture(not (enabled or open))
	game.player.ui_pointer = pointer or open or swallow_click

func _toggle(enabled: bool) -> void:
	open = enabled
	if game.phone and not OS.has_feature("ios"): JavaScriptBridge.get_interface("window").smv2Closet(open)
	confirm = -1.
	closing = not enabled
	if enabled:
		grid.material.set_shader_parameter("calm_reveal",game._reduced)
		grid.panel.selected = game.player.hero.index
		grid.close_styles()
		grid.panel.message = ""
		grid.refresh()
		grid.show()
		logo.reset()
		logo.show()
		age = 0.
	_pointer(pointer)

func _process(dt: float) -> void:
	if swallow_click and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		swallow_click = false
		game.player.ui_pointer = open or pointer
	if not grid.visible: return
	if confirm >= 0.:
		confirm -= dt
		if confirm <= 0.: _toggle(false)
	age = clampf(age+dt*(-4. if closing else 1.9),0.,1.18)
	grid.display(age,dt)
	logo.display(grid.panel.selected,dt,age,game._reduced,closing)
	if closing and age <= 0.:
		grid.hide()
		logo.hide()

func handle(event: InputEvent) -> bool:
	if not game.instruments.visible or game.paused:
		if open or pointer:
			open = false
			pointer = false
			grid.hide()
			logo.hide()
			game.player.ui_pointer = false
		return false
	if event is InputEventMouseMotion:
		_hover((pointer or open or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE) and game.instruments.portrait_hit(event.position))
	if event is InputEventKey and not event.echo:
		if event.keycode == KEY_ALT:
			_pointer(event.pressed)
			return true
		if event.pressed and open and grid.panel.editing>=0 and event.keycode==KEY_ESCAPE:
			if not busy: grid.close_styles()
			return true
		if event.pressed and (event.keycode == KEY_TAB or (open and event.keycode == KEY_ESCAPE)):
			if not busy: _toggle(not open)
			return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if open or pointer or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			var portrait: bool = game.instruments.portrait_hit(event.position)
			if portrait or open:
				swallow_click = true
				game.player.ui_pointer = true
			if portrait:
				_hover(false)
				if not busy: _toggle(not open)
				return true
			if open and not grid.get_global_rect().has_point(event.position):
				if not busy: _toggle(false)
				return true
	if not open: return false
	if busy: return true
	var pick := grid.pick(event)
	if pick == grid.Suits.PLAY or pick == game.player.hero.index:
		_toggle(false)
	elif pick >= 0:
		_choose(pick)
	return true

func _choose(index: int) -> void:
	busy = true
	confirm = -1.
	grid.loading(index)
	await game.select_character(index)
	grid.panel.selected = game.player.hero.index
	if grid.panel.selected == index:
		grid.panel.message = ""
		grid.scan(index)
		confirm = .56
	else:
		grid.panel.message = "UNAVAILABLE · RETRY"
	grid.refresh()
	busy = false
