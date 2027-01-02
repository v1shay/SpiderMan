extends TextureRect
## One interruptible timeline for both lockers. IDs refer to tools/title_lab/plates.py.
const Suits = preload("res://suit_catalog.gd")
const Art = preload("res://assets/signal/locker_art.res")
const VENOM := 42
const RED := 0
const GLITCH := .29
const TITLES := {
	"nemesis_psp":4,"chasm":4,"night_monkey":10,"spidey2000":4,"mua09":4,"all_new_classic":4,"noir":5,"classic2099":4,"rivals_miles":4,"rivals_mcu":4,"de_mist":4,"miles_jacket":5,"phantom_blue":4,"ultimate_game":4,"sm3_game":4,
	"gwen":5, "peter":5, "miles":5, "street":5,
	"stark":12, "homemade":12, "iron_spider":6, "hybrid":3,
	"final_swing":3, "brand_new_day":3, "masked":10, "unmasked":10,
	"black_gold":11, "gold_unmasked":11, "tasm1":8, "tasm2":8,
	"spiderman":4, "scarlet":4, "ultimate_1610":4, "web_shadows":11,
	"future_foundation":RED, "battle_pass":RED, "superior":RED, "ps4":RED, "ps4_alt":RED, "ps2":4, "spider_scarlet":4,
	"black_suited":VENOM, "symbiote_blend":VENOM,
	"symbiote_ps5":VENOM, "tasm2_black":VENOM,
	"tasm1_alt":8, "tasm2_movie":8, "tasm2_2014":8,
	"miles_alt":5, "punk_open":5, "punk_mask":5, "sm2099_atsv":5, "pavitr":5,
	"sm2099":4, "alliance3":4, "edge_time":4,
}

var active_title := -1
var frame_id := -1
var previous := TextureRect.new()
var transition := GLITCH
var wrapping := 0.
var retracting := false
var fast := false
var strands := TextureRect.new()

func _init():
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	texture = preload("res://assets/signal/wordmark.res")
	material = ShaderMaterial.new()
	material.shader = preload("res://signal_boot.gdshader")
	material.set_shader_parameter("elapsed",-1.)
	material.set_shader_parameter("straight_alpha",true)
	previous.expand_mode = EXPAND_IGNORE_SIZE
	previous.mouse_filter = MOUSE_FILTER_IGNORE
	previous.show_behind_parent = true
	add_child(previous)
	previous.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	Art.prepare()
	strands.texture = Art.get_plate(VENOM)
	strands.mouse_filter = MOUSE_FILTER_IGNORE
	strands.expand_mode = EXPAND_IGNORE_SIZE
	strands.material = ShaderMaterial.new()
	strands.material.shader = preload("res://locker_wrap.gdshader")
	strands.hide()
	add_child(strands)
	strands.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func reset():
	active_title = -1
	previous.texture = null
	strands.hide()
	wrapping = 0.
	retracting = false
	transition = GLITCH

func _switch(id: int, animate: bool):
	previous.texture = texture if animate else null
	transition = 0. if animate else GLITCH
	frame_id = id
	texture = preload("res://assets/signal/wordmark.res") if id == RED else Art.get_plate(id)

func display(index: int, dt: float, reveal: float, reduced: bool, leaving: bool):
	if index < 0 or index >= Suits.TAGS.size(): return
	var target: int = TITLES[Suits.TAGS[index]]
	strands.self_modulate = Color("ff483a") if Suits.TAGS[index] == Suits.CARNAGE else Color.WHITE
	var changed := active_title != target
	var first := active_title == -1
	active_title = target
	material.set_shader_parameter("calm_reveal",reduced)
	if reduced:
		if changed or transition < GLITCH or retracting:
			_switch(RED if target == VENOM else target,false)
		wrapping = 1. if target == VENOM else 0.
		retracting = false
	elif not leaving:
		if changed:
			# Returning mid-recoil continues from the current coverage.
			retracting = wrapping > 0. and target != VENOM
			if wrapping <= 0.:
				var face: int = RED if target == VENOM else target
				if first or frame_id != face: _switch(face,not first)
		if retracting:
			wrapping = maxf(0.,wrapping-dt/(.12 if fast else .38))
			if wrapping <= 0.:
				retracting = false
				if target != RED: _switch(target,true)
		elif target == VENOM and transition >= GLITCH and (fast or reveal >= 1.18):
			wrapping = minf(1.,wrapping+dt/(.34 if fast else .94))
		transition = minf(GLITCH,transition+dt*(2. if fast else 1.))
	if previous.texture != null:
		previous.modulate.a = 1.-smoothstep(.0,GLITCH*.85,transition)
		if transition >= GLITCH or leaving: previous.texture = null
	var elapsed := reveal if leaving else minf(reveal,1.18*transition/GLITCH)
	material.set_shader_parameter("elapsed",elapsed)
	strands.visible = wrapping > 0. and elapsed > 0.
	if strands.visible:
		strands.modulate.a = smoothstep(0.,.52 if reduced else 1.18,elapsed)
		strands.material.set_shader_parameter("amount",wrapping)
