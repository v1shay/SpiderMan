extends RefCounted
## Concrete model indices also index the portrait atlas. Each cell holds its styles.
const TAGS := ["gwen", "peter", "miles", "street", "stark", "homemade", "final_swing", "brand_new_day", "hybrid", "masked", "unmasked", "black_gold", "tasm2", "spiderman", "scarlet", "ultimate_1610", "web_shadows", "black_suited", "future_foundation", "tasm1", "symbiote_blend", "symbiote_ps5", "tasm1_alt", "iron_spider", "gold_unmasked", "battle_pass", "superior", "tasm2_movie", "tasm2_2014", "miles_alt", "punk_open", "punk_mask", "sm2099", "sm2099_atsv", "pavitr", "edge_time", "alliance3", "tasm2_black", "ps4", "ps4_alt", "ps2", "spider_scarlet", "nemesis_psp", "chasm", "night_monkey", "spidey2000", "mua09", "all_new_classic", "noir", "classic2099", "rivals_miles", "rivals_mcu", "de_mist", "miles_jacket", "phantom_blue", "ultimate_game", "sm3_game"]
const NAMES := ["Gwen", "Peter", "Across the Spider-Verse", "Streetwear Miles", "Stark", "Homemade", "No Way Home", "Brand New Day", "Integrated", "Far From Home Masked", "Far From Home Unmasked", "Black & Gold Masked", "TASM 2", "Marvel Rivals Spider-Man", "Scarlet Spider", "Ultimate 1610", "Web of Shadows", "Black Suit", "Future Foundation", "TASM 1", "PS5 Symbiote Alternate", "PS5 Symbiote", "TASM 1 - Alternate", "Iron Spider", "Black & Gold Unmasked", "Fortnite", "Superior Spider-Man", "TASM 2 - Movie", "TASM 2 - 2014", "Into the Spider-Verse", "Spider Punk Unmasked", "Spider Punk Masked", "2099 - Future Fight", "2099 - Spider-Verse", "Pavitr Prabhakar", "Edge of Time - Battle Damage", "Edge of Time", "TASM 2 - Symbiote", "PS4 - Advanced", "PS4 - Advanced Alternate", "Spider-Man 2 PS2", "Scarlet Spider", "Marvel Nemesis PSP", "Chasm", "Night Monkey", "Spider-Man 2000", "Marvel Ultimate Alliance 09", "All New But Classic", "Spider-Man Noir", "2099 - Shattered Dimensions", "Ultimate Miles Morales", "Iron Spider", "Crimson & Teal", "Streetwear Miles 2", "Phantom Blue", "Ultimate Spider-Man", "Spider-Man 3 PS3"]
# Stable keys used by saves, pack URLs and the intro catalog.
const CARNAGE := "ultimate_black"
const NATIVE_RIGS := ["gwen", "peter", "brand_new_day"]
const CELLS := [[4, 5], [23, 8], [6, 7], [9, 10, 11, 24, 44], [0], [1], [2, 3, 29, 53], [31, 30], [32, 33, 49], [34], [21, 20], [16, 40, 42, 45, 46, 56, 55], [13, 26, 17, 41, 54, 52, 51, 50, 47, 43], [15], [36, 35], [19, 22], [12, 27, 28, 37], [14], [18, 25], [38, 39], [48]]
const ROWS := [[0, 1, 2, 3], [4, 5, 6, 7], [8, 9, 10], [11, 12, 13, 14], [15, 16, 17, 18], [19, 20]]
const ATLAS_SIZE := Vector2(5,12)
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
