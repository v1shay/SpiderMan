extends RefCounted
## Measured on the fitted striker at 30 Hz, in source seconds. A beat is
## a sweep opportunity, never an automatic hit. P12 contains the P19 opening
## from frame 2 and the P14 sequence from frame 47, with small pose changes.
const DATA := {
	"P01": {"name":"Handspring sweep", "reaction":"heavy",
		"beats":[[26./30.,"LeftFoot","heel"],[49./30.,"LeftFoot","knee"]]},
	"P05": {"name":"Aerial web exchange", "reaction":"down",
		"beats":[[40./30.,"LeftFoot","boot"],[76./30.,"LeftHand","gut"],
			[86./30.,"RightFoot","heel"],[131./30.,"LeftFoot","boot"],
			[160./30.,"RightHand","cross"],[170./30.,"RightFoot","smash"]],
		"web":[[.23,.33,.83,false,"swing"],[.87,.97,1.47,true,"pull"],
			[2.,2.10,2.37,false,"swing"],[2.93,3.03,3.37,false,"pull"],
			[2.97,3.10,3.37,true,"pull"],[3.40,3.50,3.80,false,"swing"],
			[3.97,4.10,4.37,false,"pull"],[4.70,4.80,5.13,false,"swing"],
			[5.17,5.27,5.53,true,"pull"],[6.10,6.20,6.60,false,"pull"]]},
	"P19": {"name":"Web draw", "reaction":"light",
		"beats":[[23./30.,"LeftHand","catch"]],
		"web":[[.17,.27,.87,true,"pull"]]},
	"P12": {"name":"Web draw and split kick", "reaction":"heavy",
		"beats":[[25./30.,"LeftHand","catch"],[59./30.,"LeftHand","hook"],
			[81./30.,"LeftFoot","boot"],[92./30.,"LeftFoot","heel"]],
		"web":[[.23,.33,.93,true,"pull"],[1.57,1.67,1.93,false,"zip"],
			[2.20,2.30,2.63,false,"zip"],[2.33,2.43,2.63,true,"zip"]]},
	"P23": {"name":"Yo-yo strike", "reaction":"heavy",
		"beats":[[35./30.,"LeftHand","hook"],[1.40,"RightFoot","heel"]],
		"web":[[.07,.17,.57,false,"pull"],[.63,.73,1.10,false,"swing"],
			[1.37,1.47,1.97,true,"pull"]]},
	"P20": {"name":"Diving zip kick", "reaction":"down",
		"beats":[[49./30.,"LeftHand","cross"],[52./30.,"LeftFoot","smash"]],
		"web":[[.17,.27,.70,true,"zip"],[.73,.83,1.40,false,"zip"]]},
}
