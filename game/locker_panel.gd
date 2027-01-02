extends Control
## The title and quick locker share a cached transparent canvas.
const Suits = preload("res://suit_catalog.gd")
const START_LABELS = preload("res://shaders/start_labels.res")
const KEYCAP = preload("res://assets/signal/keycap.res")
const ATLAS = preload("res://assets/signal/roster.res")
const CHROME = preload("res://assets/signal/suit_chrome.png")
const LABELS = preload("res://assets/signal/suit_labels.png")
const CYAN = Color("52f4ff")
const INK = Color("041129")
const WHITE = Color("f5faff")
const ROW_PITCH := 115
# The atlas still has the standalone games badge in slot 4. Use TASM for the last row.
const ROW_MARKS := [0,1,2,4,5,3]
const SLOT = Vector2(90,103)
const CANCEL = Rect2(331,145,132,39)
var grid_bottom := 12 + int(SLOT.y) + (Suits.ROWS.size()-1)*ROW_PITCH
var start_rect := Rect2(76,grid_bottom+16,411,67)
var compact := false
var phone := false
var pressed := false
var selected := 1
var hover := -1
var message := ""
var editing := -1
var focus_style := -1
var remembered := {}

func slot_position(index: int) -> Vector2:
	var cell := Suits.cell_for(index)
	var row := Suits.row_for(cell)
	return Vector2(84+(4-Suits.ROWS[row].size())*50.5+Suits.ROWS[row].find(cell)*101,12+row*ROW_PITCH)

func representative(cell: int) -> int:
	if selected in Suits.CELLS[cell]: return selected
	return remembered.get(cell, Suits.CELLS[cell][0])

func style_position(index: int) -> Vector2:
	var group: Array = Suits.CELLS[editing]
	if group.size()>4 and Suits.TAGS[group[0]]!="masked":
		var pos := group.find(index)
		var count := mini(4,group.size()-4*floori(pos/4.))
		return Vector2(84+(4-count)*50.5+(pos%4)*101,197+floori(pos/4.)*111)
	if Suits.TAGS[group[0]]=="masked":
		if group.find(index)==4: return Vector2(247,444)
		var choice := group.find(index)
		return Vector2(238+(choice%2)*118,222+floori(choice/2.)*111)
	return Vector2(84+(4-group.size())*50.5+group.find(index)*101,197)

func hit(at: Vector2) -> int:
	if editing >= 0:
		for index in Suits.CELLS[editing]:
			if Rect2(style_position(index),SLOT).has_point(at): return index
		if CANCEL.has_point(at): return Suits.BACK
		return -1
	if not compact and start_rect.has_point(at): return Suits.PLAY
	for cell in Suits.CELLS.size():
		var index := representative(cell)
		if Rect2(slot_position(index),SLOT).has_point(at): return index
	return -1

func _label(id: int, center: Vector2, scale_factor: float, color: Color) -> void:
	var dims := Vector2(640,64)*scale_factor
	var area := Rect2(center-dims*.5,dims)
	var source := Rect2(0,id*64,640,64)
	draw_texture_rect_region(LABELS,Rect2(area.position+Vector2(0,2),dims),source,INK)
	draw_texture_rect_region(LABELS,area,source,color)

func _mark(id: int, center: Vector2, side: float) -> void:
	var dims := Vector2.ONE*side
	var source := Rect2(id*256,0,256,256)
	draw_texture_rect_region(CHROME,Rect2(center-dims*.5+Vector2(0,2),dims),source,INK)
	draw_texture_rect_region(CHROME,Rect2(center-dims*.5,dims),source)

func _tile(index: int, at: Vector2, active: bool, lit: bool, count: int) -> void:
	draw_set_transform(at)
	var frame := PackedVector2Array([Vector2.ZERO,Vector2(74,0),Vector2(90,16),SLOT,Vector2(16,103),Vector2(0,87)])
	var uv := PackedVector2Array()
	for point in frame:
		var local := (point-Vector2(45,103))/103.+Vector2(.5,1.)
		uv.append((local+Vector2(index%5,floori(index/5.)))/Suits.ATLAS_SIZE)
	draw_colored_polygon(frame,Color("10406a") if lit else Color("061632ed"))
	var outline := frame.duplicate()
	outline.append(frame[0])
	if active:
		draw_polyline(outline,Color("00eaff40"),10.,true)
		draw_polyline(outline,Color("1affffad"),5.,true)
	draw_colored_polygon(frame,WHITE,uv,ATLAS)
	draw_polyline(outline,CYAN if lit else Color("96c5dc"),2.4 if lit else 1.4,true)
	if active:
		var badge := Vector2(77,11)
		draw_circle(badge,12.,INK,true,-1,true)
		draw_circle(badge,10.,CYAN,false,2.,true)
		draw_polyline([badge+Vector2(-5,-1),badge+Vector2(-1,4),badge+Vector2(7,-5)],CYAN,3.,true)
	if count>1:
		for j in count:
			var p := Vector2(81-(count-1-j)*minf(11.,68./(count-1)),94)
			draw_circle(p,3.8 if count>7 else 5.6,INK,true,-1,true)
			var current: bool = Suits.CELLS[Suits.cell_for(index)][j]==index
			draw_colored_polygon([p+Vector2.UP*4.,p+Vector2.RIGHT*4.,p+Vector2.DOWN*4.,p+Vector2.LEFT*4.],Color("ffce6b") if current else WHITE)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	draw_rect(Rect2(4,12,69,grid_bottom-12),Color("03152b99"))
	for row in Suits.ROWS.size():
		var y := 64 + ROW_PITCH*row
		if row > 0:
			draw_line(Vector2(15,y-58),Vector2(62,y-58),Color("7dcbff69"),1.)
		_mark(ROW_MARKS[row],Vector2(38,y),[66.,61.,64.,64.,64.,64.][row])
	for cell in Suits.CELLS.size():
		var index := representative(cell)
		var active := selected == index
		_tile(index,slot_position(index),active,active or hover==index or editing==cell,Suits.CELLS[cell].size())
	if message == "PREPARING CITY": _city_wait()
	elif not compact: _prompt()
	if editing >= 0:
		var mask_grid: bool = Suits.TAGS[Suits.CELLS[editing][0]]=="masked"
		var height := 463 if mask_grid else 214+111*floori((Suits.CELLS[editing].size()-1)/4.)
		draw_rect(Rect2(75,123,414,height+12),Color("031023b8"))
		draw_rect(Rect2(75,135,414,height),Color("06182bfc"))
		draw_rect(Rect2(75,135,414,2),CYAN)
		var x := slot_position(representative(editing)).x+45
		draw_colored_polygon([Vector2(x-9,135),Vector2(x,126),Vector2(x+9,135)],CYAN)
		_label(27+2,Vector2(196,164),.42,CYAN)
		draw_rect(CANCEL,Color("134865") if hover==Suits.BACK else Color("112b43"))
		_label(27+1,CANCEL.get_center(),.39,WHITE)
		if mask_grid:
			for col in 2:
				_label(27+6+col,Vector2(283+118*col,204),.33,CYAN)
			for row in 2:
				_label(27+4+row,Vector2(158,273+111*row),.29,WHITE)
		for index in Suits.CELLS[editing]:
			_tile(index,style_position(index),selected==index,index==focus_style or index==selected,1)
		var font := preload("res://assets/signal/SignalWide.ttf")
		var caption: String = Suits.NAMES[focus_style].to_upper()
		var pts := 18
		while pts>10 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x>390: pts-=1
		draw_string(font,Vector2(86,116+height),caption,HORIZONTAL_ALIGNMENT_CENTER,390,pts,WHITE)
	if not message.is_empty() and message != "PREPARING CITY":
		var font := preload("res://assets/signal/SignalWide.ttf")
		var width := font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		var at := Vector2(282-width*.5,grid_bottom*.5 if compact else start_rect.position.y+39)
		draw_rect(Rect2(at-Vector2(10,22),Vector2(width+20,32)),INK)
		draw_string(font,at,message,HORIZONTAL_ALIGNMENT_LEFT,-1,17,WHITE)

func _city_wait() -> void:
	draw_set_transform(start_rect.position)
	# The grid applies the same scan shader and reduced-motion setting as suit selection.
	var edge := PackedVector2Array([Vector2(0,16),Vector2(16,0),Vector2(407,0),Vector2(407,44),Vector2(391,60),Vector2(0,60)])
	draw_colored_polygon(edge,Color("081a34ed"))
	draw_polyline(edge,CYAN,2.,true)
	var pivot := Vector2(37,30)
	draw_arc(pivot,18.,0.,TAU,48,WHITE,1.5,true)
	draw_arc(pivot,21.,-PI*.5,PI*.86,40,CYAN,3.,true)
	for x in [29,37]:
		draw_polyline(PackedVector2Array([Vector2(x,23),Vector2(x+6,30),Vector2(x,37)]),CYAN,3.,true)
	draw_string(preload("res://assets/signal/SignalWide.ttf"),Vector2(72,35),message,HORIZONTAL_ALIGNMENT_CENTER,312,19,WHITE)
	for i in 24:
		draw_rect(Rect2(78+12*i,45,10,3),CYAN if i<18 else Color("527592"))
	draw_set_transform(Vector2.ZERO)

func _prompt() -> void:
	draw_set_transform(start_rect.position)
	if phone:
		draw_rect(Rect2(0,0,411,66),Color("061b35e8"))
		draw_rect(Rect2(0,0,411,66),CYAN,false,2.)
		draw_colored_polygon(PackedVector2Array([Vector2(112,15),Vector2(112,51),Vector2(143,33)]),CYAN)
		draw_string(preload("res://assets/signal/SignalWide.ttf"),Vector2(163,45),"PLAY",HORIZONTAL_ALIGNMENT_LEFT,-1,35,WHITE)
		draw_set_transform(Vector2.ZERO)
		return
	var ink := CYAN if hover == Suits.PLAY else WHITE
	for row in 2:
		var source := Rect2(0,92*row,480,92)
		var area := Rect2(-4. if row == 0 else 245., 15., 166., 32.)
		draw_texture_rect_region(START_LABELS,Rect2(area.position+Vector2(0,2),area.size),source,Color("071730c9"))
		draw_texture_rect_region(START_LABELS,area,source,ink)

	# The cast shadow stays on the switch while the sculpted key travels.
	var travel := 5. if pressed else 1. if hover == Suits.PLAY else 0.
	var cap := Rect2(140,5,112,56)
	draw_texture_rect(KEYCAP,Rect2(cap.position+Vector2(0,5),cap.size),false,Color("180e2290"))
	draw_texture_rect(KEYCAP,Rect2(cap.position+Vector2(0,3),cap.size),false,Color("200e2766"))
	cap.position.y += travel
	cap.size.y -= travel*.32
	draw_texture_rect(KEYCAP,cap,false)
	draw_set_transform(Vector2.ZERO)
