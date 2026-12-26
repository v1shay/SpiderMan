extends RefCounted
# Slashes are line breaks. Each page gets a turn before the deck resets.
const NOTES = [
	"NO WEB/NO WIFI", "MY RENT/IS THE/VILLAIN", "I DO/MY OWN/STUNTS",
	"WEB DEV/NO CODE", "LOOK MA/NO WEB", "SENSE/ON/MUTE",
	"BRB/GRAVITY", "I PAUSE/FOR/LORE", "SKILL/ISSUE",
	"HOLD MY/WEB", "HELP/I AM/THE BUG", "GG/EARTH",
	"NEW LOW/RECORD", "I NEED/A RAISE/LITERALLY", "I MISS/THE BUS",
	"RENT/IS DUE/YIKES", "FALLING/FOR YOU", "BUG/FIX ME",
	"CANON/EVENT", "BLAME/THE LAG", "NOT MY/TIMELINE",
	"IS THIS/FAST/TRAVEL", "THWIP/HAPPENS", "I AM/THE/LAG",
	"DOC OCK/NEEDS/A HUG", "AUNT MAY/SAID NO", "NO CAPE/NO CAP",
	"SPIDEY/SENSE/BUFFERING", "BAD DAY/TO BE/A FLY", "OOPS/ALL/UNCLES",
	"TAXI/PLS", "LOW ON/THWIPS", "DO A/FLIP",
	"VERY/NORMAL/COMMUTE", "JUST/A SWING/SHIFT", "WEB/SITE/DOWN",
	"ONE MORE/SWING", "ZERO/DAYS/OFF", "ASK MY/CLONE",
	"WHICH/ONE IS/ME", "UNPAID/INTERN", "PEAK/DETACHED",
	"SEND/WEB FLUID", "DONT/TELL/MAY", "WALL/TO WALL/TRAFFIC",
	"LOCAL/BUG/REPORT", "I EAT/FLIES/JK", "MILES/TO GO",
	"LEAP OF/WIFI", "NOT/A DRILL/A FALL", "FREE/FALL/NO FEES",
	"THE FLOOR/IS LORE", "YEP/THATS/ME", "THWIP/IT GOOD",
	"NEW YORK/NEW ME", "SIX MORE/ARMS/PLEASE", "WEB MD/SAYS RIP",
	"GOT BIT/GOT FIT", "MY OTHER/RIDE IS/A WEB", "SPIDER/MAN/DOWN",
	"JUST/HANGING/OUT", "PLOT/ARMOR/ON", "WEB/SURFER", "TELL JJJ/I QUIT",
]
static var bag := []
static var last := ""
static var rng := RandomNumberGenerator.new()

static func pick() -> String:
	if bag.is_empty(): bag = NOTES.duplicate()
	var i := rng.randi_range(0,bag.size()-1)
	if bag[i]==last: i = (i+1)%bag.size()
	last = bag.pop_at(i)
	return last

# Single-stroke marker alphabet. Pairs are x,y on a 4x6 grid.
# Separate paths lift the nib instead of connecting unrelated strokes.
const LETTERS = {
	"A":"062046 1343", "B":"0600304142230344453606", "C":"4030100105163645",
	"D":"06002041352606", "E":"40000646 0333", "F":"060040 0333",
	"G":"40301001051636454323", "H":"0006 4046 0343", "I":"0040 2026 0646",
	"J":"0040 3035261605", "K":"0006 400346", "L":"000646",
	"M":"0600234046", "N":"06004640", "O":"103041453616050110",
	"P":"06003041423303", "Q":"103041453616050110 2446", "R":"06003041423303 1346",
	"S":"403010010213334445361605", "T":"0040 2026", "U":"000516364540",
	"V":"002640", "W":"0016233640", "X":"0046 4006", "Y":"002340 2326", "Z":"00400646",
}

static func draw_page(note: String) -> PackedVector3Array:
	var line := PackedVector3Array()
	var rows := note.split("/")
	for row in rows.size():
		var text := rows[row]
		var scale := minf(.009,.174/(6*text.length()-2))
		var baseline := (row-(rows.size()-1)*.5)*.065
		for k in text.length():
			if text[k]==" ": continue
			var origin := Vector3((k-(text.length()-1)*.5)*6*scale,.019,baseline+.0018*sin(13.7*k+row))
			for section in LETTERS[text[k]].split(" "):
				for j in range(0,section.length(),2):
					var z := float(section[j+1])-3.
					var x := float(section[j])-2.-.12*z
					var point := origin+Vector3(x*scale,0,z*.0076)
					if j==0 and not line.is_empty():
						line.append((line[-1]+point)*.5+Vector3.UP*.028)
					line.append(point)
	return line
