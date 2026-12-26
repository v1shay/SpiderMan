extends SceneTree
# Trim nothing: keep whole takes so windows stay in source frames. Falls lose authored travel, physics owns it.
const NEW=["homemade_atk_01","homemade_atk_02","homemade_atk_03","homemade_hit","homemade_die","gwen_atk01","gwen_atk03","gwen_die","gwen_hit","gwen_skill01_02","gwen_skill03_02","gwen_wait","spot_atk01","spot_atk02","spot_hit","spot_skill02","spot_skill03_01","spot_skill05_03","spot_stun","spot_wait","spot_walk"]
const OLD=["Uppercut","Mma_Kick"]
const STILL=["homemade_hit","homemade_die","gwen_die","gwen_hit","spot_hit","spot_stun"]
func _initialize():
	var all=load("res://all.res");var old=load("res://old.res");var out=AnimationLibrary.new()
	for n in OLD:out.add_animation(n,old.get_animation(n).duplicate(true))
	for n in NEW:
		var c:Animation=all.get_animation(n).duplicate(true)
		if n in STILL:
			for t in c.get_track_count():
				if c.track_get_type(t)!=Animation.TYPE_POSITION_3D:continue
				for k in c.track_get_key_count(t):
					var v:Vector3=c.track_get_key_value(t,k);c.track_set_key_value(t,k,Vector3(0,v.y,0))
		out.add_animation(n,c)
	print(ResourceSaver.save(out,"res://moves.res",ResourceSaver.FLAG_COMPRESS)," ",out.get_animation_list())
	quit()
