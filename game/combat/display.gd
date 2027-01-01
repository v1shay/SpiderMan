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

func _bar(at: Vector2, extent: Vector2, part: float, limit: float, color: Color) -> void:
	draw_rect(Rect2(at-Vector2.ONE*2.*scale_ui, extent+Vector2.ONE*4.*scale_ui), INK)
	if limit < 1.: draw_rect(Rect2(at+Vector2(extent.x*limit,0), Vector2(extent.x*(1.-limit),extent.y)), Color("5a1420"))
	draw_rect(Rect2(at, Vector2(extent.x*clampf(part,0.,1.),extent.y)), color)

# Windup is only a warning. The expanding ring confirms a swept evade.
func _defense(p: Vector2, dummy: Node) -> bool:
	if arena.dodge.attacker == dummy and arena.dodge.cue > 0.:
		var fade: float = arena.dodge.cue/.40
		draw_arc(p,(55.-fade*36.)*scale_ui,0.,TAU,48,Color(AQUA,fade),3.*scale_ui,true)
		return true
	var lead: float = arena.incoming_melee(dummy)
	if not is_finite(lead) or lead > .45: return false
	var tint := AQUA if lead <= .26 else GOLD
	draw_arc(p,24.*scale_ui,0.,TAU,36,Color(tint,1.-lead/.5),3.*scale_ui,true)
	return true

## His own health, the bullet wound, and what to do when it goes wrong.
func _draw_health(center: Vector2) -> void:
	var life = arena.health
	var extent := Vector2(300,12)*scale_ui
	var at := Vector2(center.x-extent.x*.5, size.y-145*scale_ui)
	var low: bool = life.wounds > 0 or life.health < 35.
	_bar(at, extent, life.health/life.FULL, life.limit()/life.FULL, Color("ff4056") if low else AQUA)
	if life.wounds > 0 and life.state != "dead": _label(at+Vector2(extent.x*.5,-20*scale_ui),"SHOT   ONE MORE ENDS IT",Color("ff8a94"),13,true)
	if life.flash > 0.:
		var edge := 46.*scale_ui
		var red := Color(.95,.10,.16,.42*life.flash)
		for side in [Rect2(0,0,size.x,edge),Rect2(0,size.y-edge,size.x,edge),Rect2(0,edge,edge,size.y-edge*2),Rect2(size.x-edge,edge,edge,size.y-edge*2)]: draw_rect(side,red)
	if life.state == "dead":
		draw_rect(Rect2(Vector2.ZERO,size),Color(.03,.03,.08,.62*clampf((life.RESTART-life.clock)*2.,0.,1.)))
		_label(center,life.cause,Color("ff8a94"),26,true)
		_label(center+Vector2(0,48)*scale_ui,"Restarting",Color.WHITE,15)
	elif life.must_catch(): _label(center+Vector2(0,90)*scale_ui,"CATCH YOUR FALL     HOLD LEFT CLICK",GOLD,20,true)
	elif arena.cleared > 0.: _label(Vector2(center.x,104*scale_ui),"ROOF CLEAR     NEXT CREW IN %d" % ceili(arena.cleared),AQUA,16,true)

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
		var safe := center-Vector2(139,201)*scale_ui
		var pin := center+offset/maxf(1.,maxf(absf(offset.x)/maxf(1.,safe.x),absf(offset.y)/maxf(1.,safe.y)))
		if arena.active and (pin-size*arena.RETICLE).abs().x < 145.*scale_ui and absf(pin.y-size.y*arena.RETICLE.y) < 65.*scale_ui:
			pin.y = size.y*arena.RETICLE.y-85.*scale_ui
		_label(pin,"COMBAT TRAINING   %d m"%roundi(distance),AQUA,14,true)
		var arrow := pin+Vector2.DOWN*22.*scale_ui
		draw_polyline(PackedVector2Array([arrow+Vector2(-7,-4)*scale_ui,arrow+Vector2(0,3)*scale_ui,arrow+Vector2(7,-4)*scale_ui]),AQUA,3.*scale_ui,true)
	if warming:
		for pt in [13,14,15,16,17,18,20,26]: _label(center,"ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz −+.0123456789",GOLD,pt,true)
	elif not arena.active: return
	for dummy in arena.targets:
		var top: Vector3 = dummy.global_position + Vector3.UP*2.14
		if camera.is_position_behind(top) or arena.body.global_position.distance_to(dummy.global_position)>arena.WEB_RANGE: continue
		var p := camera.unproject_position(top)*ratio
		var title: String = "HEAVY" if dummy.heavy else "LIGHT"
		if arena.outlines: title = dummy.MIND_NAMES[dummy.mind] + "   " + dummy.thought
		var tint := AQUA if dummy == arena.focus else Color.WHITE
		if dummy.bound > 0.:
			title += "   BOUND %.1f"%dummy.bound
			tint = AQUA
		elif dummy.mark > 0.:
			title += "   WEBBED %.1f"%dummy.mark
			tint = GOLD if dummy.primed else AQUA
		if not _defense(p,dummy): _label(p,title,tint,13,true)
		_bar(p+Vector2(-42,18)*scale_ui, Vector2(84,5)*scale_ui, dummy.health/dummy.HEALTH, 1., Color("ff6a4d"))
		var full := 90. if dummy.heavy else 60.
		_bar(p+Vector2(-42,26)*scale_ui,Vector2(84,3)*scale_ui,dummy.structure/full,1.,GOLD)
		if dummy.flash > 0.: _label(p+Vector2.UP*34.*scale_ui,("HEAD  −%d" if dummy.last_zone == 0 else "−%d")%dummy.last_damage,GOLD,17)
	_draw_health(center)
	if arena.gwen_trial and not warming: arena.gwen_trial.draw(self)
	if arena.review_trial and not warming: arena.review_trial.draw(self)
	if arena.health.state == "dead": return
	var aim: Vector2 = size*arena.RETICLE
	var meter = arena.rhythm
	var badge: Vector3 = arena.throwables.badge_position()
	if badge.is_finite() and not camera.is_position_behind(badge):
		var margin := Vector2.ONE*18.*scale_ui
		var pin := camera.unproject_position(badge)*ratio - Vector2.DOWN*22.*scale_ui
		if pin.distance_to(aim) < 35.*scale_ui: pin.y = aim.y-35.*scale_ui
		pin = pin.clamp(margin,size-margin)
		var cap := Rect2(pin-Vector2.ONE*16.*scale_ui,Vector2.ONE*32.*scale_ui)
		draw_rect(cap.grow(2.*scale_ui),INK)
		draw_rect(cap,AQUA)
		draw_string(ThemeDB.fallback_font,cap.position+Vector2.DOWN*23.*scale_ui,"F",HORIZONTAL_ALIGNMENT_CENTER,cap.size.x,roundi(18.*scale_ui),INK)
	draw_circle(aim,4.*scale_ui,INK)
	draw_circle(aim,2.5*scale_ui,AQUA if arena.focus else Color.WHITE)
	if meter.shot > 0.:
		draw_arc(aim,9.*scale_ui,-PI*.5,TAU*(1.-meter.shot/meter.SHOT_WAIT)-PI*.5,32,AQUA,2.*scale_ui,true)
	if meter.charging:
		var held: int = Time.get_ticks_msec()-meter.pressed_at
		var tier: int = meter.tier(held)
		var color := Color("ff785e") if tier == 3 else (GOLD if tier == 2 else AQUA)
		draw_arc(aim,15.*scale_ui,-PI*.5,TAU*minf(1.,held/float(meter.FULL))-PI*.5,48,color,3.*scale_ui,true)
		_label(aim+Vector2.DOWN*40.*scale_ui,meter.LABEL[tier],color,13)
	var prompt: String = arena.throwables.prompt()
	if arena.place == "finish":
		prompt = "FINISHER    " + arena.finish.kind.to_upper()
	elif arena.place == "counter":
		prompt = "DODGE COUNTER    " + arena.move.to_upper()
	elif arena.dodge.cue > 0.:
		prompt = "PERFECT DODGE"
	elif not prompt and arena.air.launch_target and arena.can_follow_launch():
		prompt = "SPACE    Follow launch"
	elif not prompt and arena.air.chasing(arena.air.partner,arena.body):
		if arena.air.rebound_left > 0.: prompt = "R    Rebound strike"
		elif arena.air.falling: prompt = "R    Queue follow-up"
		else: prompt = "R    Air combo      S + R    Slam"
	if arena.web == arena.Web.LINE and arena.holding:
		prompt = "Release T    Reel and strike" if arena._web_ms() >= arena.HOLD_MS else "Hold T    Reel and strike"
	if prompt:
		_label(Vector2(center.x,68*scale_ui),prompt,AQUA,16,true)
	elif arena.web == arena.Web.LINE:
		_label(Vector2(center.x,68*scale_ui),"WEB LINE     T  "+("Zip to him" if arena.tether.heavy else "Pull him in")+"     R  Pull and strike",GOLD,16,true)
	elif arena.can_reconnect() and (not arena.focus or arena.focus == arena.tap_target) and arena._clear_to(arena.tap_target):
		_label(Vector2(center.x,68*scale_ui),"T  "+("Zip to him" if arena.tap_target.heavy else "Pull him in")+"     R  Web strike",GOLD,16,true)
	elif arena.caption != "" and arena.chain == 0:
		_label(Vector2(center.x,68*scale_ui),arena.caption,GOLD,16,true)
	elif arena.caption != "":
		var hits := "HIT" if arena.chain == 1 else "HITS"
		_label(Vector2(center.x,68*scale_ui),"%s     %d %s     %d DMG"%[arena.caption,arena.chain,hits,arena.total],GOLD,16,true)
	var start := Vector2(center.x-135.*scale_ui,size.y-94.*scale_ui)
	var fill := Vector2(270.,5.)*scale_ui
	draw_rect(Rect2(start,fill), INK)
	fill.x *= meter.stamina/100.
	draw_rect(Rect2(start,fill), GOLD if meter.stamina < meter.COST[2] else AQUA)
	var energy := "LOW STAMINA" if meter.exhaustion > 0. else "STAMINA  %d"%int(meter.stamina)
	var info := energy+"     FOCUS  %d%s"%[arena.finish.focus,"  READY" if arena.finish.focus >= 50 else " / 50"]
	if arena.review.allows(arena,"I"):
		var hint := "2+ SIDES"
		if meter.ultimate > 0.: hint = "%.1fs"%meter.ultimate
		elif not arena.body.grounded or not arena.body.anchor.is_empty(): hint = "LAND"
		elif not arena.review.arms.ready(arena,"I26"): hint = "NEEDS ARMS"
		info += "     U  360° Volley  "+hint
	_label(Vector2(center.x,start.y-17.*scale_ui),info,GOLD if meter.exhaustion > 0. else AQUA,13)
	var mode := "EASY" if arena.easy else "HARD"
	var web_hint := "T / Click  Web" if arena.click_route() == arena.Opening.Mouse.WEB else "T  Web    Hold click  Swing"
	if not arena.review_trial and arena.body.combat_opening.mouse == arena.Opening.Mouse.SWING:
		web_hint = "Steer into enemy to kick"
	var controls := "WASD ×2  Dodge    R  Strike    "+web_hint+"    Q  Swing kick    F  Throw"
	if arena.gwen_trial: controls = "GWEN ONLY     Double-tap WASD  Dodge     R  Strike     Air F  Heave"
	_label(Vector2(center.x,size.y-68*scale_ui),controls,Color.WHITE,14)
	_label(Vector2(center.x,size.y-37*scale_ui),"1  %s      2  Swap weights      3  Reset      4  Hitboxes + AI      5  Crew of %d      W + R  Launch"%[mode,arena.crew],AQUA,13,true)
