extends RefCounted
## Opt-in rooftop playtest. The normal rotation and the source bank stay intact.
const Moves = preload("res://combat/moves.gd")
const ROWS := [
	["Rising kick", "Medium R"],
	["Jump snap", "Jump + tap R"],
	["Air scissors", "Jump + heavy R"],
	["Defeat", "Knockout"],
	["Hurt 2", "Take a hit"],
	["Cartwheel kick", "Double-tap WASD"],
	["Inverted finish", "50 Focus + break"],
	["Sweep", "Tap R"],
	["Windmill", "Heavy R"],
	["Wheel rush", "Full R"],
	["Web heave", "Jump + F"],
	["Power pose", "Clear the roof"],
	["Vault kick", "Jump + medium R"],
	["Web descent", "Fall + tap R"],
	["Silk spiral", "Fall + heavy R"],
	["Stunned", "Low stamina"],
	["Combat landing", "Land still"],
	["Combat walk", "Walk near foe"],
]
const POSES := ["Defeat","Hurt 2","Power pose","Stunned","Combat landing","Combat walk"]
const GROUND := ["Sweep","Rising kick","Windmill","Wheel rush"]
const AIR := ["Jump snap","Vault kick","Air scissors","Air scissors"]
var keys := {}
var seen := {}
var expanded := true
var latest := ""
var pose_index := 0

func _init() -> void:
	for row in ROWS:
		keys["training_"+row[0].replace(" ","_")] = Moves.TAKES[row[0]][0]

func observe(hero: Node) -> void:
	# Observe real playback, never an input, a preload or a failed cast.
	if hero.training_heading.is_zero_approx() or not hero.player.is_playing(): return
	if hero.player.current_animation_position < .08: return
	var key := String(hero.player.current_animation).trim_prefix("motion/").trim_suffix("_left")
	if keys.has(key):
		latest = keys[key]
		seen[latest] = true

func preview(arena: Node) -> void:
	if arena.move or arena.object_action or arena.pending or arena.rhythm.charging or arena.health.busy(): return
	if not arena.body.grounded or not arena._can_attack() or not arena.body.anchor.is_empty(): return
	var action: String = POSES[pose_index]
	pose_index = (pose_index+1)%POSES.size()
	arena.stance = false
	arena.move = "Review"
	arena.age = 0.
	Moves.play(arena.body.hero,action,false,arena.body.facing)
	arena.duration = arena.body.hero.player.current_animation_length

func choose(arena: Node, airborne: bool, descending: bool, direction: int) -> String:
	if descending:
		arena.place = "web_dive"
		return "Silk spiral" if arena.level >= 2 else "Web descent"
	if airborne:
		if arena.air.chasing(arena.victim,arena.body) and direction == KEY_S:
			arena.place = "air_slam"
			return "Vault kick"
		return AIR[arena.level]
	if direction == KEY_W: return "Rising kick"
	return GROUND[arena.level]

func draw(hud: Control) -> void:
	var k := minf(hud.size.x/1150.,hud.size.y/720.)
	var font := ThemeDB.fallback_font
	var px := maxi(10,roundi(13.*k))
	var height := (75.+ROWS.size()*21.) if expanded else 36.
	var origin := Vector2(hud.size.x-307.*k,(hud.size.y-height*k)*.5)
	var cyan := Color("68fff0")
	var gold := Color("ffca6a")
	hud.draw_rect(Rect2(origin,Vector2(290.,height)*k),Color("101732ed"))
	hud.draw_string(font,origin+Vector2(12,23)*k,"GWEN    %d / %d" % [seen.size(),ROWS.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,px,cyan)
	hud.draw_string(font,origin+Vector2(165,23)*k,"6   Hide" if expanded else "6   Checklist",HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color.WHITE)
	if not expanded: return
	for i in ROWS.size():
		var row: Array = ROWS[i]
		var id: String = Moves.TAKES[row[0]][0]
		var at := origin+Vector2(12,46+i*21)*k
		var tint := gold if id == latest else (cyan if seen.has(id) else Color.WHITE)
		hud.draw_rect(Rect2(at-Vector2(0,9)*k,Vector2(9,9)*k),tint,seen.has(id),k)
		hud.draw_string(font,at+Vector2(15,0)*k,id+"  "+row[0],HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)
		hud.draw_string(font,at+Vector2(153,0)*k,row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("bdc7df"))
	hud.draw_string(font,origin+Vector2(12,height-14)*k,"7   Preview pose   /   "+POSES[pose_index],HORIZONTAL_ALIGNMENT_LEFT,-1,px,cyan)
