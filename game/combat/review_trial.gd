extends RefCounted
## One checklist per motion source.
const Clip = preload("res://combat/review_gs.gd")
const SOURCES := {"brand":"B", "iron":"I", "homemade":"H", "pavitr":"P", "ghost":"GS"}
const TITLES := {"B":"Brand New Day", "I":"Iron Spider", "H":"Homemade Suit", "P":"Pavitr Prabhakar", "GS":"Ghost-Spider"}
const ROUTES := {
	"B01":"Tap R", "B02":"Medium R", "H03":"Heavy R", "H14":"Air medium R",
	"H17":"Air medium R", "H29":"Heavy R", "H30":"Full R", "B20":"Combat run",
	"H38":"Combat run", "H04":"Combat run", "P02":"Combo stance", "P03":"Land on roof",
	"P04":"Land on roof",
	"B10":"Launch, med R", "B11":"Medium R", "B12":"Heavy R", "B13":"Pair + 50 Focus",
	"B14":"Jump + full R", "B18":"Jump, T, full R", "B07":"Ground KO", "B08":"Body hit",
	"I02":"Heavy R", "I14":"Full R", "I15":"Link heavy R", "I16":"Medium R", "I17":"Medium R",
	"I18":"Medium R", "I19":"Air heavy + 2", "I21":"Heavy R", "I22":"Heavy R", "I23":"Link full + 2",
	"I28":"Heavy R", "I11":"Full R", "I12":"Full R", "I13":"Full R", "I31":"After a fall",
	"I24":"Heavy R", "I26":"U surrounded",
	"H01":"Tap R", "H02":"Tap R", "H15":"Full R", "H16":"Air R", "H18":"Air R + room",
	"H20":"Fall + R", "H21":"Air medium R", "H22":"Air medium R", "H23":"Fall + R", "H24":"Fall + R",
	"H25":"Air full R", "H26":"Air full R", "H27":"Air full R", "H28":"Air heavy R",
	"H33":"Double S", "H10":"Air heavy R",
	"P01":"Heavy R", "P05":"Air full R", "P19":"Tap T, T", "P12":"Hold T, tap T",
	"P23":"Jump + R", "P20":"Fall + R",
	"GS01":"Tap T", "GS02":"Double S",
}
const SHORT := {
	"B10":"Rise kick","B11":"Scissors","B12":"Web slam","B13":"Twin slam","B14":"Air flurry","B18":"Dive kick",
	"I02":"Burst","I11":"Spiral slam","I12":"Triple pull","I13":"Pull flip","I14":"Spiral","I15":"Hammer",
	"I16":"Left thrust","I17":"R thrust","I18":"Last thrust","I19":"Air throw","I21":"Sweep","I22":"Vault slam",
	"I23":"Collision","I24":"Cartwheel","I26":"360 volley","I28":"Dive slam",
	"H01":"Cross jab","H02":"Side kick","H10":"Swing flip","H15":"Plunge","H16":"Swing kick","H18":"Switch",
	"H20":"Twin zip","H21":"Vault flip","H22":"Dive palm","H23":"Dive cast","H24":"Descent","H25":"Swing chain",
	"H26":"Bridge","H27":"Dive cross","H28":"Web pull",
	"P01":"Sweep","P05":"Air chain","P19":"Web draw","P12":"Draw kick","P23":"Yo-yo","P20":"Zip kick",
}
const LABELS := {
	"B07":"Collapse","B08":"Flinch","I31":"Recovery","H33":"Flip back","GS01":"Wrist shot","GS02":"Handspring",
	"B01":"Opener 1","B02":"Opener 2","B20":"Walk",
	"H03":"Axe kick","H14":"Flip kick","H17":"Spring kick","H04":"Dash",
	"H38":"Walk","H29":"Rolling kicks","H30":"Spin chain",
	"P02":"Combat idle","P03":"Drop in","P04":"Entry",
}
var family: String
var ids := []
var index := 0
var focused := false
var expanded := true
var seen := {}
var hits := {}
var note := ""
var latest := ""

func _init(code: String) -> void:
	family = SOURCES[code]
	for id in ROUTES.keys():
		if id.left(-2) == family and not id in ids: ids.append(id)

func selected() -> String:
	return ids[index]

func observe(hero: Node) -> void:
	if hero.training_heading.is_zero_approx() or not hero.player.is_playing(): return
	var id := String(hero.player.current_animation).trim_prefix("motion/training_").trim_suffix("_left").trim_suffix("_context")
	if id in ids and hero.player.current_animation_position >= minf(.08,hero.player.current_animation_length*.5):
		seen[id] = true
		latest = id

func input(arena: Node, key: int) -> void:
	note = ""
	if key == KEY_6:
		expanded = not expanded
		return
	expanded = true
	if key in [KEY_8,KEY_9]:
		focused = true
		index = posmod(index + (1 if key == KEY_9 else -1),ids.size())
		return
	if arena.move or arena.object_action or arena.pending or arena.rhythm.charging or arena.health.busy() or arena.tether \
			or arena.web != arena.Web.NONE or not arena.body.grounded or not arena._can_attack() or not arena.body.anchor.is_empty():
		note = "Stand still between moves"
		return
	var id := selected()
	if family == "I" and not arena.review.begin_iron(arena,id):
		note = "Waiting for equipped arms"
		return
	arena.stance = false
	arena.move = "Review"
	arena.age = 0.
	Clip.play(arena.body.hero,id,arena.body.facing)
	arena.duration = arena.body.hero.player.current_animation_length

func draw(hud: Control) -> void:
	var k := minf(hud.size.x/1150.,hud.size.y/720.)
	var px := maxi(8,roundi(12.*k))
	var rows := mini(13,ids.size())
	var height := 121+rows*23 if expanded else 39
	var start := clampi(index-6,0,ids.size()-rows)
	var origin := Vector2(hud.size.x-374.*k,(hud.size.y-height*k)*.5)
	var cyan := Color("68fff0")
	var muted := Color("bdc7df")
	var gold := Color("ffca6a")
	var font := ThemeDB.fallback_font
	hud.draw_rect(Rect2(origin,Vector2(356,height)*k),Color("0d162bee"))
	hud.draw_string(font,origin+Vector2(13,24)*k,TITLES[family].to_upper()+"     %d / %d" % [seen.size(),ids.size()],0,-1,px,cyan)
	hud.draw_string(font,origin+Vector2(267,24)*k,"6  Hide" if expanded else "6  Show",0,-1,px,muted)
	if not expanded: return
	hud.draw_rect(Rect2(origin+Vector2(13,33)*k,Vector2(330.*seen.size()/ids.size(),2)*k),cyan)
	for i in rows:
		var id: String = ids[start+i]
		var at := origin+Vector2(13,56+23*i)*k
		var active := start+i == index
		if active: hud.draw_rect(Rect2(at-Vector2(6,16)*k,Vector2(342,22)*k),Color("344668"))
		var color := gold if active else (cyan if seen.has(id) else Color.WHITE)
		hud.draw_rect(Rect2(at-Vector2(0,9)*k,Vector2(9,9)*k),color,seen.has(id),-1. if seen.has(id) else k)
		var label: String = LABELS.get(id,SHORT.get(id,id))
		hud.draw_string(font,at+Vector2(15,0)*k,id+"  "+label,0,162*k,px,color)
		hud.draw_string(font,at+Vector2(182,0)*k,ROUTES[id],0,148*k,px,muted)
		if hits.has(id): hud.draw_circle(at+Vector2(333,-5)*k,3*k,gold)
	hud.draw_string(font,origin+Vector2(13,height-50)*k,"8/9  Select    7  Play "+selected()+"     %d / %d" % [index+1,ids.size()],0,-1,px,Color.WHITE)
	hud.draw_string(font,origin+Vector2(13,height-29)*k,"Filled = played    Dot = hit    Last  "+latest,0,-1,px,muted)
	hud.draw_string(font,origin+Vector2(13,height-10)*k,note if note else "R    Med 120   Heavy 300   Full 500 ms",0,-1,px,gold)
