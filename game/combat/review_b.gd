extends RefCounted
## Source frames at 30 Hz. One beat per extension, including when both
## feet or hands arrive together. Actual damage still needs a swept hit.
const DATA := {
	"B01": {"name":"Opening one-two", "reaction":"light",
		"beats":[[3./30.,"RightHand","cross"],[9./30.,"LeftHand","jab"]]},
	"B02": {"name":"Turning kick", "reaction":"heavy",
		"beats":[[10./30.,"RightFoot","boot"]]},
	"B10": {
		"name":"Rising side kick", "reaction":"heavy",
		"beats":[[10./30.,"RightHand","rise"], [23./30.,"LeftFoot","boot"]],
	},
	# B11 and B12 have no animated strand mesh. Fit casts to the wrist
	# extensions and take up tension as the elbows draw back.
	"B11": {
		"name":"Web scissors", "reaction":"heavy",
		"beats":[[21./30.,"LeftFoot","heel"], [40./30.,"LeftHand","smash"]],
		"web":[[5./30.,7./30.,15./30.,true,"pull"], [23./30.,25./30.,33./30.,false,"pull"]],
	},
	"B12": {
		"name":"Double web slam", "reaction":"down",
		"beats":[[36./30.,"LeftFoot","boot"], [42./30.,"RightHand","smash"], [65./30.,"LeftHand","smash"]],
		"web":[[18./30.,20./30.,27./30.,true,"pull"], [18./30.,20./30.,27./30.,false,"pull"],
			[51./30.,53./30.,64./30.,true,"pull"], [51./30.,53./30.,64./30.,false,"pull"]],
	},
	# The two held opponents and their impact are owned by review_people.
	"B13": {
		"name":"Twin web takedown", "reaction":"down",
		"beats":[[90./30.,"RightHand","smash"]],
	},
	"B14": {
		"name":"Aerial web flurry", "reaction":"down",
		"beats":[[4./30.,"RightHand","rise"], [18./30.,"LeftFoot","heel"],
			[26./30.,"RightFoot","heel"], [34./30.,"LeftHand","hook"], [56./30.,"RightFoot","heel"], [81./30.,"RightFoot","boot"]],
		"web":[[43./30.,46./30.,51./30.,true,"zip"], [43./30.,46./30.,51./30.,false,"zip"],
			[66./30.,69./30.,78./30.,true,"zip"], [66./30.,69./30.,78./30.,false,"zip"]],
	},
	"B18": {
		"name":"Web dive kick", "reaction":"down",
		"beats":[[13./30.,"RightFoot","heel"], [16./30.,"LeftFoot","heel"],
			[30./30.,"RightFoot","rise"], [33./30.,"LeftFoot","rise"], [62./30.,"RightFoot","boot"]],
		"web":[[44./30.,47./30.,58./30.,true,"zip"], [44./30.,47./30.,58./30.,false,"zip"]],
	},
}
