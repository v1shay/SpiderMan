extends RefCounted
## Original 30 Hz poses for the neutral striker. Positions in centimetres,
## +X to the performer's left and +Z forward. Controller owns world travel.
## Frame, hips, chest (pitch/yaw/roll degrees), left and right wrists,
## left and right ankles, then foot pitch/yaw for each side.
const FOOT := [0,10,0,-14]
const LEAD := [21,10,25]
const REAR := [-22,10,-24]
const SET := [[0,83,2], [14,-14,3], [27,113,37], [-29,109,17], LEAD, REAR, FOOT]
const LOW := [[0,76,2], [24,-10,4], [31,95,41], [-34,90,7], LEAD, REAR, FOOT]
const GRIP := [[0,81,2], [12,-9,2], [19,114,50], [-17,114,50], LEAD, REAR, FOOT]
const TAKES := {
	# Show the casting wrist first. Reel back against the ribs as the
	# bent rear arm sweeps *across* the target, continuing beyond centre.
	"Silk hook": [
		[0] + SET,
		[3, [1,81,3], [18,-40,4], [8,125,82], [-33,110,-5], LEAD, REAR, FOOT],
		[6, [-3,77,1], [14,-36,9], [20,115,61], [-47,105,4], LEAD, REAR, FOOT],
		[8, [0,79,5], [19,-4,5], [27,108,28], [-44,122,43], LEAD, REAR, FOOT],
		[10, [3,82,8], [22,39,-7], [29,105,4], [2,135,71], LEAD, [-22,14,-24], [0,9,16,23]],
		[12, [4,83,8], [20,56,-9], [30,108,1], [35,130,51], LEAD, [-22,14,-24], [0,12,17,25]],
		[16, [2,80,4], [17,13,-2], [29,110,29], [-6,115,39], LEAD, REAR, FOOT],
		[20] + SET,
	],
	# Airborne pendulum. Fold the knees under the raised grip, stamp
	# through with one heel, then fold back into a landing position.
	"Web vault": [
		[0, [0,89,2], [19,-27,7], [28,169,37], [-43,111,5], [24,38,-24], [-21,39,-33], [37,8,47,-9]],
		[5, [1,93,-3], [2,-20,9], [15,194,24], [-52,115,20], [23,48,12], [-27,51,-8], [27,6,34,-13]],
		[9, [4,98,3], [-21,8,7], [15,191,9], [-47,122,8], [23,67,36], [-23,81,30], [12,12,1,-5]],
		[12, [2,102,12], [-35,22,13], [22,183,-8], [-55,111,-12], [24,66,14], [-2,116,97], [25,17,-55,-4]],
		[14, [1,100,9], [-33,28,17], [33,177,-14], [-49,110,-22], [23,61,3], [-3,123,78], [30,19,-49,2]],
		[18, [0,91,4], [-2,18,6], [51,152,4], [-46,111,9], [24,49,-13], [-27,57,18], [24,13,11,-6]],
		[22, [0,78,3], [27,-3,1], [45,95,39], [-45,90,24], [24,20,17], [-26,23,-19], [11,12,14,-14]],
		[24] + LOW,
	],
	# Braced two-arm draw into a low driving punch off the tether.
	"Sling strike": [
		[0, [0,82,2], [19,-23,2], [9,126,72], [-15,124,47], LEAD, REAR, FOOT],
		[4, [0,71,-7], [-7,-11,4], [12,110,47], [-13,110,44], LEAD, REAR, FOOT],
		[7, [-4,70,-4], [11,-26,9], [22,99,39], [-37,91,-11], LEAD, REAR, FOOT],
		[9, [-2,73,5], [29,7,8], [34,99,5], [-25,93,44], LEAD, [-22,18,-25], [0,10,31,-8]],
		[11, [1,79,14], [37,32,4], [43,95,-7], [-4,100,110], LEAD, [-22,27,-34], [0,10,46,-8]],
		[14, [4,76,10], [40,35,1], [39,87,-1], [6,84,90], LEAD, [-22,22,-27], [0,10,40,-8]],
		[18, [1,74,4], [27,7,1], [38,91,32], [-20,103,39], LEAD, REAR, FOOT],
		[22] + SET,
	],
	# Begin already low, with no second evasive step. Rise inside the
	# guard with a short left shovel punch, protecting the jaw on the right.
	"Slip counter": [
		[0] + LOW,
		[3, [-5,74,3], [25,10,12], [31,88,26], [-16,120,39], LEAD, REAR, FOOT],
		[5, [-3,79,8], [25,-19,11], [14,107,68], [-24,124,24], LEAD, REAR, FOOT],
		[6, [-1,83,9], [23,-35,5], [2,129,83], [-26,127,16], LEAD, REAR, FOOT],
		[8, [2,86,7], [15,-47,-4], [-5,150,61], [-32,121,6], LEAD, REAR, FOOT],
		[11, [2,82,4], [12,-33,-1], [14,134,38], [-28,116,16], LEAD, REAR, FOOT],
		[15] + SET,
	],
	# Weight stays above the lead leg. Turn the support foot out,
	# chamber the rear leg, drive it across, re-chamber before planting.
	"Object pull": [
		[0] + SET,
		[3, [1,81,5], [22,-35,4], [7,119,81], [-28,106,17], LEAD, REAR, FOOT],
		[6, [0,76,-4], [3,-18,8], [27,103,37], [-28,109,28], LEAD, REAR, FOOT],
		[9, [0,77,1], [17,-6,2], [23,111,62], [-21,111,62], LEAD, REAR, FOOT],
		[12] + GRIP,
	],
	"Object hold": [
		[0] + GRIP,
		[12, [0,82,2], [11,-9,2], [19,116,49], [-17,116,49], LEAD, REAR, FOOT],
		[24] + GRIP,
	],
	"Object throw": [
		[0] + GRIP,
		[3, [-2,77,-3], [1,-6,3], [16,153,34], [-20,153,34], LEAD, REAR, FOOT],
		[5, [0,82,-3], [-14,-3,2], [17,178,10], [-19,178,10], LEAD, REAR, FOOT],
		[7, [0,85,6], [18,0,0], [18,164,55], [-18,164,55], LEAD, [-22,13,-24], [0,9,13,-13]],
		[8, [0,84,10], [28,0,0], [18,144,80], [-18,144,80], LEAD, [-22,15,-24], [0,9,21,-13]],
		[10, [1,77,9], [39,3,1], [23,89,78], [-23,89,78], LEAD, [-22,17,-24], [0,9,28,-13]],
		[13, [2,74,4], [32,5,2], [33,68,43], [-34,69,41], LEAD, REAR, FOOT],
		[18] + SET,
	],
}
