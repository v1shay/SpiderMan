extends RefCounted
## S05 source frames at 30 Hz. Indices in tips require a real kit sweep.
## Their hand labels identify the side for the paired response.
const DATA := {
	"I02": {
		"name":"Diagonal arm burst", "reaction":"heavy",
		"beats":[[15./30.,"LeftHand","stock"], [18./30.,"RightHand","gut"]],
		"tips":[0,1],
	},
	# I11 runs through I14's rising turns and I15's right-hand finish.
	"I11": {
		"name":"Rising arm combination", "reaction":"down",
		"beats":[[6./30.,"LeftHand","rise"], [11./30.,"LeftHand","gut"],
			[17./30.,"RightHand","gut"], [20./30.,"RightHand","stock"],
			[43./30.,"LeftHand","stock"], [56./30.,"RightHand","smash"]],
		"tips":[1,3,4],
	},
	# I12 joins the three thrusts from I16, I17 and I18.
	"I12": {
		"name":"Triple web pull", "reaction":"heavy",
		"beats":[[9./30.,"LeftHand","stock"], [25./30.,"RightHand","stock"],
			[38./30.,"LeftHand","gut"]],
		"tips":[0,1,2],
		"web":[[5./30.,7./30.,14./30.,true,"pull"], [19./30.,21./30.,27./30.,false,"pull"],
			[33./30.,35./30.,42./30.,true,"pull"]],
	},
	# I13 shares I23's throw. In the single-opponent route the two lines
	# draw the opponent into the turning kicks instead of throwing a body.
	"I13": {
		"name":"Web pull and backflip", "reaction":"heavy",
		"beats":[[26./30.,"RightFoot","rise"], [42./30.,"LeftFoot","boot"],
			[50./30.,"RightHand","stock"]],
		"tips":[2],
		"web":[[8./30.,10./30.,25./30.,true,"pull"], [13./30.,15./30.,25./30.,false,"pull"]],
	},
	"I14": {
		"name":"Rising arm spiral", "reaction":"heavy",
		"beats":[[6./30.,"LeftHand","rise"], [11./30.,"LeftHand","gut"],
			[17./30.,"RightHand","gut"], [20./30.,"RightHand","stock"],
			[43./30.,"LeftHand","stock"]],
		"tips":[1,3,4],
	},
	"I15": {
		"name":"Diving hammer", "reaction":"down",
		"beats":[[8./30.,"RightHand","smash"]],
	},
	"I16": {
		"name":"Left arm thrust", "reaction":"light",
		"beats":[[9./30.,"LeftHand","stock"]], "tips":[0],
	},
	"I17": {
		"name":"Right arm thrust", "reaction":"light",
		"beats":[[12./30.,"RightHand","stock"]], "tips":[0],
	},
	"I18": {
		"name":"Closing arm thrust", "reaction":"heavy",
		"beats":[[11./30.,"LeftHand","gut"]], "tips":[0],
	},
	# review_people owns both victims and the strands. I19 closes on
	# release. I23 lets go at frame 25 and the bodies meet at frame 38.
	"I19": {
		"name":"Aerial twin throw", "reaction":"down",
		"beats":[[56./30.,"RightHand","smash"]],
	},
	"I21": {
		"name":"Crossing arm sweep", "reaction":"heavy",
		"beats":[[14./30.,"LeftHand","hook"]], "tips":[0],
	},
	"I22": {
		"name":"Vaulting arm slam", "reaction":"down",
		"beats":[[4.5/30.,"LeftHand","smash"], [12./30.,"LeftFoot","rise"],
			[23./30.,"LeftHand","rise"], [28./30.,"RightHand","smash"]],
		"tips":[0,2],
	},
	"I23": {
		"name":"Web collision", "reaction":"down",
		"beats":[[38./30.,"RightHand","catch"]],
	},
	"I24": {
		"name":"Arm sweep and cartwheel", "reaction":"heavy",
		"beats":[[4./30.,"RightHand","smash"], [29./30.,"RightFoot","boot"],
			[34./30.,"LeftFoot","heel"]],
		"tips":[0],
	},
	# Paired casts share one attachment beat. The final crouch drives
	# the high arms forward after the last pair of wrists retracts.
	"I26": {
		"name":"Spinning web volley", "reaction":"heavy",
		"beats":[[2./30.,"RightHand","snare"], [14./30.,"LeftHand","snare"],
			[24./30.,"RightHand","snare"], [31./30.,"LeftHand","snare"],
			[52./30.,"LeftHand","snare"], [64./30.,"RightHand","snare"],
			[74./30.,"RightHand","snare"], [82./30.,"RightHand","snare"],
			[88./30.,"LeftHand","snare"], [101./30.,"LeftHand","snare"],
			[110./30.,"RightHand","smash"]],
		"tips":[10],
		"web":[[0.,2./30.,8./30.,false,"shot"], [12./30.,14./30.,19./30.,true,"shot"],
			[22./30.,24./30.,27./30.,true,"shot"], [22./30.,24./30.,26./30.,false,"shot"],
			[29./30.,31./30.,39./30.,true,"shot"], [50./30.,52./30.,56./30.,true,"shot"],
			[62./30.,64./30.,67./30.,false,"shot"], [71./30.,74./30.,77./30.,true,"shot"],
			[72./30.,74./30.,77./30.,false,"shot"], [80./30.,82./30.,84./30.,false,"shot"],
			[86./30.,88./30.,93./30.,true,"shot"], [98./30.,101./30.,106./30.,true,"shot"],
			[99./30.,101./30.,106./30.,false,"shot"]],
	},
	"I28": {
		"name":"Diving arm slam", "reaction":"down",
		"beats":[[5.5/30.,"LeftHand","smash"], [16./30.,"LeftFoot","rise"],
			[27./30.,"LeftHand","rise"], [32./30.,"RightHand","smash"]],
		"tips":[0,2],
	},
}
