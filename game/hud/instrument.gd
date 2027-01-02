extends RefCounted
## Drawing only. SignalHud owns all render targets, inputs and live data.
const ROSTER = preload("res://assets/signal/roster.res")
const WHITE := Color("f6fbff")
const INK := Color("050c21f8")
var suit := -1
var velocity := 0
var altitude := 0
var readiness := 0
var heading := Vector2.UP
var bearing := 0.

func _navigation(_c: Control) -> void:
	pass

func _bezel(_c: Control) -> void:
	pass

func _left(_c: Control) -> void:
	pass

func _arc(c, p, r, a, b, color, width) -> void:
	c.draw_arc(p,r,deg_to_rad(a),deg_to_rad(b),72,color,width,true)

func _type(c, at: Vector2, label: String, height: int, color: Color) -> void:
	var font := preload("res://assets/signal/SignalWide.ttf")
	var pos := at-Vector2(font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,height).x*.5,0)
	c.draw_string_outline(font,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,height,3,INK)
	c.draw_string(font,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,height,color)

# Per-suit outlines in 150-unit roster cells. The transparent crown and
# sides come from the original art. Only the jaw separates head from torso.
# left, top, right, bottom, chin x, jaw-left x, jaw-right x, jaw y
const HEADS := {
	"nemesis_psp":[45,10,105,90,68,53,94,73],"chasm":[45,10,105,90,68,53,94,73],"night_monkey":[45,10,105,90,68,53,94,73],"spidey2000":[45,10,105,90,68,53,94,73],"mua09":[45,10,105,90,68,53,94,73],"all_new_classic":[45,10,105,90,68,53,94,73],"noir":[45,10,105,90,68,53,94,73],"classic2099":[45,10,105,90,68,53,94,73],"rivals_miles":[45,10,105,90,68,53,94,73],"rivals_mcu":[45,10,105,90,68,53,94,73],"de_mist":[45,10,105,90,68,53,94,73],"miles_jacket":[45,10,105,90,68,53,94,73],"phantom_blue":[45,10,105,90,68,53,94,73],"ultimate_game":[45,10,105,90,68,53,94,73],"sm3_game":[45,10,105,90,68,53,94,73],
	"gwen": [34, 13, 105, 105, 68, 43, 99, 91],
	"peter": [41, 12, 102, 96, 66, 50, 91, 79],
	"miles": [39, 12, 104, 101, 71, 53, 92, 81],
	"street": [37, 18, 135, 133, 71, 44, 124, 107],
	"stark": [37, 13, 105, 103, 66, 49, 92, 84],
	"homemade": [38, 12, 104, 92, 65, 49, 91, 74],
	"final_swing": [39, 13, 103, 101, 66, 50, 90, 84],
	"brand_new_day": [39, 9, 103, 94, 67, 51, 91, 75],
	"hybrid": [46, 6, 109, 87, 69, 54, 97, 71],
	"masked": [38, 12, 104, 97, 66, 50, 91, 80],
	"unmasked": [36, 12, 108, 95, 66, 51, 92, 80],
	"black_gold": [39, 12, 104, 100, 67, 50, 92, 80],
	"tasm2": [38, 12, 105, 101, 66, 50, 91, 82],
	"spiderman": [39, 25, 104, 106, 68, 50, 94, 88],
	"scarlet": [40, 12, 101, 94, 67, 50, 91, 78],
	"ultimate_1610": [34, 12, 103, 101, 65, 47, 91, 83],
	"web_shadows": [40, 13, 100, 96, 66, 51, 91, 76],
	"black_suited": [39, 12, 102, 100, 65, 48, 91, 80],
	"future_foundation": [34, 13, 101, 98, 65, 47, 90, 79],
	"tasm1": [39, 11, 104, 99, 66, 49, 92, 81],
	"symbiote_blend": [47, 17, 105, 92, 66, 54, 95, 76],
	"symbiote_ps5": [35, 12, 106, 106, 67, 47, 94, 86],
	"tasm1_alt": [48, 11, 100, 84, 68, 56, 92, 69],
	"iron_spider": [47, 8, 106, 82, 70, 56, 94, 67],
	"gold_unmasked": [38, 11, 108, 95, 66, 51, 93, 80],
	"battle_pass": [39, 10, 106, 98, 67, 49, 93, 78],
	"superior": [46, 14, 105, 91, 67, 54, 95, 75],
	"tasm2_movie": [42, 2, 100, 80, 66, 51, 90, 64],
	"tasm2_2014": [44, 8, 103, 86, 67, 53, 93, 70],
	"miles_alt": [46, 3, 103, 81, 68, 55, 91, 65],
	"punk_open": [29, 10, 131, 92, 68, 52, 112, 74],
	"punk_mask": [53, 4, 101, 82, 69, 59, 92, 69],
	"sm2099": [49, 23, 104, 94, 69, 56, 97, 78],
	"sm2099_atsv": [43, 8, 101, 84, 66, 53, 91, 68],
	"pavitr": [40, 21, 120, 95, 73, 54, 107, 76],
	"edge_time": [49, 21, 103, 98, 69, 55, 94, 81],
	"alliance3": [46, 9, 104, 84, 69, 54, 95, 68],
	"tasm2_black": [44, 15, 103, 91, 66, 52, 93, 75],
	"ps4": [45, 10, 105, 90, 68, 53, 94, 73],
	"ps4_alt": [45, 10, 105, 90, 68, 53, 94, 73],
	"ps2": [45, 10, 105, 90, 68, 53, 94, 73],
	"spider_scarlet": [45, 10, 105, 90, 68, 53, 94, 73],
}
const TAGS = preload("res://suit_catalog.gd").TAGS

func head_bounds() -> Array:
	return HEADS.get(TAGS[suit], HEADS["peter"])

func draw_head(portrait: Control, center: Vector2, radius: float) -> void:
	if suit < 0 or suit >= TAGS.size(): return
	var b: Array = head_bounds()
	var source := PackedVector2Array([Vector2(b[0],b[1]),Vector2(b[2],b[1]),
		Vector2(b[2],b[7]-12),Vector2(b[6],b[7]),Vector2(b[4]+11,b[3]-4),
		Vector2(b[4]+6,b[3]-1),Vector2(b[4],b[3]),Vector2(b[4]-6,b[3]-1),Vector2(b[5],b[7]),
		Vector2(b[0],b[7]-12)])
	if TAGS[suit] == "gwen":
		source=PackedVector2Array([Vector2(32,11),Vector2(109,11),Vector2(109,92),Vector2(91,99),Vector2(81,96),Vector2(70,92),Vector2(56,105),Vector2(33,105)])
	if TAGS[suit] == "street":
		source=PackedVector2Array([Vector2(34,15),Vector2(138,15),Vector2(138,94),Vector2(117,101),Vector2(107,115),Vector2(95,126),Vector2(88,105),Vector2(74,109),Vector2(59,106),Vector2(49,125),Vector2(43,98),Vector2(34,91)])
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var middle := Vector2(b[0]+b[2],b[1]+b[3])*.5
	# Fit the full silhouette to the opening, including hoods and asymmetric masks.
	var reach := 1.
	for v in source:
		reach = maxf(reach,v.distance_to(middle))
	var zoom := radius/reach
	for v in source:
		pts.append(center+(v-middle)*zoom)
		uvs.append((Vector2(suit%5,floori(suit/5.))+v/150.)/preload("res://suit_catalog.gd").ATLAS_SIZE)
	portrait.draw_colored_polygon(pts,Color.WHITE,uvs,ROSTER)

func _portrait(_c: Control) -> void:
	pass
