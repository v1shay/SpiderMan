extends RefCounted
## The locker can put several models in one cell. Use the equipped model's
## stable save tag, never the cell or the shared animation rig.
enum { SIGNAL, CLASSIC, CITYWIDE, ULTIMATE, SPLIT, TABLET, FORT, SHADOWS }
const TRACKER := ["signal","classic","citywide","ultimate","split","tablet","tablet","split"]
const TAGS = preload("res://suit_catalog.gd").TAGS
const SUITS := {
	"sm3_game": SPLIT, "nemesis_psp": SPLIT, "spidey2000": CLASSIC, "mua09": ULTIMATE, "ultimate_game": ULTIMATE,
	"scarlet": CLASSIC,
	"future_foundation": FORT, "battle_pass": FORT,
	"ultimate_1610": ULTIMATE, "alliance3": ULTIMATE, "edge_time": ULTIMATE, "ps2": CITYWIDE,
	"symbiote_blend": SPLIT, "web_shadows": SHADOWS,
	"tasm1": TABLET, "tasm1_alt": TABLET, "tasm2_black": TABLET, "tasm2_movie": TABLET, "tasm2_2014": TABLET, "tasm2": TABLET,
}
const DRAWINGS := [null,preload("classic.gd"),preload("citywide.gd"),
	preload("ultimate.gd"),preload("split.gd"),preload("tablet.gd"),preload("field.gd"),preload("field.gd")]
const RADARS := [preload("res://signal_window.gdshader"),null,preload("radar2.gdshader"),
	preload("radar3.gdshader"),preload("radar4.gdshader"),preload("radar5.gdshader"),preload("field.gdshader"),preload("field.gdshader")]
const BADGES := [Vector2(66,61),Vector2(68,85),Vector2(117,112),Vector2(84,64),Vector2(95,71)*1.13,Vector2(44,95),Vector2(60,60),Vector2(60,60)]
const RADII := [50.,33.,45.,45.,35.,19.,35.,35.]
const LEFT := [Vector2i(502,146),Vector2i(224,204),Vector2i(240,224),Vector2i(410,126),Vector2i(240,224),Vector2i(300,180),Vector2i(180,160),Vector2i(180,160)]
const HALF := [Vector2(105,68),Vector2(78,56),Vector2(99,73),Vector2(113,74),Vector2(86.5,40),Vector2(125,63),Vector2(78,78),Vector2(78,78)]

static func for_suit(index: int) -> int:
	return SUITS.get(TAGS[index],SIGNAL) if index >= 0 and index < TAGS.size() else SIGNAL
