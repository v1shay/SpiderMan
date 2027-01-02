extends TextureRect
## Shared portrait sheet. The compact layout uses the same hit boxes and scan.
const LockerPanel = preload("res://locker_panel.gd")
const Suits = preload("res://suit_catalog.gd")
var panel := LockerPanel.new()
var target := SubViewport.new()
var pulse := 1.

func setup(compact: bool) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	panel.compact = compact
	panel.size = Vector2(498,panel.grid_bottom + (15 if compact else 94))
	panel.scale = Vector2.ONE*(1. if panel.phone else 2.)
	if panel.phone and OS.has_feature("ios") and OS.has_environment("SIMULATOR_UDID"):
		# Match the actual simulator panel pixel height instead of supersampling it.
		panel.scale = Vector2.ONE*clampf(get_window().size.y*.92/panel.size.y,.5,1.)
	target.size = Vector2i((panel.size*panel.scale).ceil())
	target.disable_3d = true
	target.transparent_bg = true
	target.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(target)
	target.add_child(panel)
	texture = target.get_texture()
	material = ShaderMaterial.new()
	material.shader = preload("res://signal_boot.gdshader")
	material.set_shader_parameter("elapsed",-1.)

func refresh() -> void:
	panel.queue_redraw()
	target.render_target_update_mode = SubViewport.UPDATE_ONCE

func close_styles() -> void:
	if panel.editing >= 0:
		pulse = 1.
		material.set_shader_parameter("pulse",pulse)
	panel.editing = -1
	panel.hover = -1
	panel.focus_style = -1
	panel.message = ""
	refresh()

func activate(index: int) -> int:
	if index == Suits.PLAY: return index
	if panel.editing >= 0:
		close_styles()
		return index if index>=0 and index<Suits.TAGS.size() else -1
	if index < 0: return -1
	var cell := Suits.cell_for(index)
	if Suits.CELLS[cell].size() == 1: return index
	panel.editing = cell
	_sweep(Rect2(75,135,414,214))
	panel.focus_style = index
	panel.hover = -1
	panel.message = ""
	refresh()
	return -1

func pick(event: InputEvent) -> int:
	if event is InputEventMouse:
		var local: Vector2 = get_global_transform().affine_inverse()*event.position
		var hit := panel.hit(local*panel.size/size)
		if panel.hover != hit:
			panel.hover = hit
			if panel.editing >= 0 and hit in Suits.CELLS[panel.editing]: panel.focus_style = hit
			refresh()
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT: return activate(hit)
			if event.button_index == MOUSE_BUTTON_RIGHT and panel.editing>=0: close_styles()
	if event is InputEventKey and event.pressed and not event.echo:
		if panel.editing >= 0:
			var group: Array = Suits.CELLS[panel.editing]
			match event.keycode:
				KEY_ESCAPE, KEY_BACKSPACE: close_styles()
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: return activate(panel.focus_style)
				KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
					var step := 1 if event.keycode in [KEY_RIGHT,KEY_DOWN] else -1
					var current := group.find(panel.focus_style)
					if group.size()>4 and event.keycode in [KEY_UP,KEY_DOWN]:
						var cols := 2 if Suits.TAGS[group[0]]=="masked" else 4
						var row := posmod(floori(current/float(cols))+step,ceili(group.size()/float(cols)))
						panel.focus_style = group[mini(row*cols+current%cols,group.size()-1)]
					elif group.size()==4 and Suits.TAGS[group[0]]=="masked":
						var axis := 1 if event.keycode in [KEY_LEFT,KEY_RIGHT] else 2
						panel.focus_style = group[current ^ axis]
					else:
						panel.focus_style = group[posmod(current+step,group.size())]
					panel.hover = -1
					refresh()
			return -1
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER: return Suits.PLAY
			KEY_SPACE:
				if Suits.CELLS[Suits.cell_for(panel.selected)].size()>1: return activate(panel.selected)
			KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
				panel.hover = -1
				return panel.representative(Suits.neighbor(Suits.cell_for(panel.selected),event.keycode))
	return -1

func loading(index: int) -> void:
	panel.message = "LOADING…"
	scan(index)
	refresh()

func scan(index: int) -> void:
	panel.remembered[Suits.cell_for(panel.selected)] = panel.selected
	_sweep(Rect2(panel.slot_position(index),panel.SLOT))

func _sweep(area: Rect2) -> void:
	pulse = 0.
	material.set_shader_parameter("pulse",pulse)
	material.set_shader_parameter("tile",Vector4(area.position.x,area.position.y,area.size.x,area.size.y))

func display(elapsed: float,dt: float) -> void:
	material.set_shader_parameter("elapsed",elapsed)
	if panel.message == "PREPARING CITY" and pulse >= 1.: _sweep(panel.start_rect)
	if panel.message == "LOADING…" and pulse >= 1.: pulse = 0.
	if pulse < 1.:
		pulse = minf(1.,pulse+dt*(3.6 if panel.editing >= 0 else 1.65))
		material.set_shader_parameter("pulse",pulse)
