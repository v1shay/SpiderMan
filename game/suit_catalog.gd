extends RefCounted
## Concrete model indices also index the portrait atlas. Each cell holds its styles.
const TAGS := ["gwen", "peter", "miles", "street", "stark", "homemade", "final_swing",
	"brand_new_day", "hybrid", "masked", "unmasked", "black_gold", "tasm2", "spiderman",
	"scarlet", "ultimate_1610", "web_shadows", "black_suited", "future_foundation",
	"tasm1", "symbiote_blend", "symbiote_ps5", "ultimate_black", "iron_spider", "gold_unmasked", "battle_pass", "zero"]
const NAMES := ["Gwen", "Peter", "Miles", "Streetwear Miles", "Stark", "Homemade", "Final Swing",
	"Brand New Day", "Hybrid", "Black & Red Masked", "Black & Red Unmasked", "Black & Gold Masked", "TASM 2", "Marvel Rivals SpiderMan",
	"Scarlet Spider", "Ultimate 1610", "Web of Shadows", "Black Suited", "Future Foundation",
	"TASM 1", "Symbiote Blend", "PS5 Symbiote", "Carnage", "Iron Spider", "Black & Gold Unmasked", "Battle Pass", "SpiderMan Doomsday"]
# Stable keys used by saves, pack URLs and the intro catalog.
const CARNAGE := "ultimate_black"
const NATIVE_RIGS := ["gwen", "peter", "brand_new_day"]
const CELLS := [[4,5], [23,8], [6,7], [9,10,11,24], [0], [1], [2], [3], [17], [20], [21], [22],
	[13], [14], [15], [16], [18,25], [19], [12], [26]]
# Display order only. Keep cell and portrait IDs stable for saved styles.
const ROWS := [
	[0,1,2,3],     # MCU
	[4,5,6,7],     # Spider-Verse
	[8,9,10,11],   # Symbiotes
	[12,13,14,16], # Comics, including Future Foundation
	[15,17,18,19],    # Web of Shadows, TASM 1 and 2, Doomsday
]
const ATLAS_SIZE := Vector2(5,6)
const PLAY := 100
const BACK := 101

static func motion(tag: String) -> String:
	return tag if tag in NATIVE_RIGS else "peter"

static func cell_for(index: int) -> int:
	for cell in CELLS.size():
		if index in CELLS[cell]: return cell
	return -1

static func row_for(cell: int) -> int:
	for row in ROWS.size():
		if cell in ROWS[row]: return row
	return -1

static func neighbor(cell: int, key: Key) -> int:
	var row := row_for(cell)
	var column: int = ROWS[row].find(cell)
	if key == KEY_LEFT or key == KEY_RIGHT:
		return ROWS[row][posmod(column + (1 if key == KEY_RIGHT else -1),ROWS[row].size())]
	var next := posmod(row + (1 if key == KEY_DOWN else -1), ROWS.size())
	return ROWS[next][mini(column,ROWS[next].size()-1)]
