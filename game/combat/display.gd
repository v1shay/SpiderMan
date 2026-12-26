extends Control
## Training-only HUD. The direction marker also works when the roof is behind the camera.
const INK := Color("101732ed")
const AQUA := Color("68fff0")
const GOLD := Color("ffca6a")
var arena
var scale_ui := 1.
# Draws every shape and glyph size once behind the opening. See training.warm.
var warming := false

func _label(center: Vector2, text: String, color: Color, pt := 14, accent := false) -> void:
	var font := ThemeDB.fallback_font
	var px := roundi(pt*scale_ui)
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var box := Rect2(center-Vector2(width*.5+10*scale_ui,14*scale_ui),Vector2(width+20*scale_ui,28*scale_ui))
	draw_rect(box, INK)
	if accent: draw_rect(Rect2(box.position,Vector2(3*scale_ui,box.size.y)),color)
	draw_string(font,center+Vector2(-width*.5,px*.37),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw() -> void:
	if size.x < 1. or not arena: return
	var camera: Camera3D = arena.body.camera
	scale_ui = clampf(size.x/1536.,.8,2.5)
	var ratio := size / camera.get_viewport().get_visible_rect().size
	var center := size*.5
	var point: Vector3 = arena.SITE + Vector3.UP*2.
	var distance: float = arena.body.global_position.distance_to(arena.SITE)
	if distance > 13. or not arena.active:
		var projected := camera.unproject_position(point)*ratio
		var offset := projected-center
		if camera.is_position_behind(point):
			offset = -offset.normalized()*size.length()
			if offset.is_zero_approx(): offset = Vector2.DOWN*size.y
		var safe := center-Vector2(139,144)*scale_ui
		var pin := center+offset/maxf(1.,maxf(absf(offset.x)/maxf(1.,safe.x),absf(offset.y)/maxf(1.,safe.y)))
		_label(pin,"COMBAT TRAINING   %d m"%roundi(distance),AQUA,14,true)
		var arrow := pin+Vector2.DOWN*22.*scale_ui
		draw_polyline(PackedVector2Array([arrow+Vector2(-7,-4)*scale_ui,arrow+Vector2(0,3)*scale_ui,arrow+Vector2(7,-4)*scale_ui]),AQUA,3.*scale_ui,true)
	if warming:
		for pt in [13,14,16,17]: _label(center,"ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz −+.0123456789",GOLD,pt,true)
	elif not arena.active: return
	for dummy in arena.targets:
		var top: Vector3 = dummy.global_position + Vector3.UP*2.14
		if camera.is_position_behind(top) or camera.global_position.distance_to(top)>32.: continue
		var p := camera.unproject_position(top)*ratio
		var title := "HEAVY" if dummy.heavy else "LIGHT"
		var tint := AQUA if dummy == arena.focus else Color.WHITE
		if dummy.mark > 0.:
			title += "   WEBBED %.1f"%dummy.mark
			tint = GOLD if dummy.primed else AQUA
		_label(p,title,tint,13,true)
		if dummy.flash > 0.: _label(p+Vector2.UP*34.*scale_ui,("HEAD  −%d" if dummy.last_zone == 0 else "−%d")%dummy.last_damage,GOLD,17)
	draw_circle(center,4.*scale_ui,INK)
	draw_circle(center,2.5*scale_ui,AQUA if arena.focus else Color.WHITE)
	if arena.web == arena.Web.LINE:
		_label(Vector2(center.x,68*scale_ui),"WEB LINE     T  "+("Zip to him" if arena.tether.heavy else "Pull him in")+"     R  Pull and strike",GOLD,16,true)
	elif arena.caption != "" and arena.chain == 0:
		_label(Vector2(center.x,68*scale_ui),arena.caption,GOLD,16,true)
	elif arena.caption != "":
		var hits := "HIT" if arena.chain == 1 else "HITS"
		_label(Vector2(center.x,68*scale_ui),"%s     %d %s     %d DMG"%[arena.caption,arena.chain,hits,arena.total],GOLD,16,true)
	var mode := "EASY" if arena.easy else "HARD"
	_label(Vector2(center.x,size.y-68*scale_ui),"R  Strike     T  Web shot     Hold T  Web line, then T again to pull",Color.WHITE,14)
	_label(Vector2(center.x,size.y-37*scale_ui),"1  %s      2  Swap weights      3  Reset      4  Hitboxes      WASD + R  Combo"%mode,AQUA,13,true)
