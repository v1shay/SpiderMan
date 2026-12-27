extends SceneTree
func _initialize():
	var args = OS.get_cmdline_user_args()
	var old = load(args[0])
	var bank = AnimationLibrary.new()
	for key in ["Lead_Jab","Lead_Jab_2","Punching","Cross_Punch","Hook_Punch","Right_Hook","Leg_Sweep","Side_Kick","Surprise_Uppercut","Flying_Kick","Spin_In_Place"]:
		var take = old.get_animation(key)
		print(key," ",take.length)
		bank.add_animation(key, take.duplicate(true))
	quit(ResourceSaver.save(bank,args[1],ResourceSaver.FLAG_COMPRESS))
