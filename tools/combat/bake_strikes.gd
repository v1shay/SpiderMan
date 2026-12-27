extends SceneTree
## godot --headless --path game --script "$PWD/tools/combat/bake_strikes.gd" -- /path/to/Animations /path/to/fight-fbx /path/to/glb-export/all.res
## Reuses the same neutral skeleton as the dodge bank. The last argument is
## the output of export_takes.gd on the four checked-in hero GLBs.
const Baker = preload("bake_dodges.gd")
const CDN = [
	"armada_7e55cfca", "bencao_0abac5f7", "chapa_2_416d46bc",
	"chapa_giratoria_2_074428a8", "chapaeu_de_couro_434ffd55",
	"martelo_2_166a4f86", "martelo_3_f9c37c0e", "martelo_do_chau_b049c5a8",
	"martelo_do_chau_sem_mao_9440a2db", "meia_lua_de_compasso_back_ff8034f3",
	"meia_lua_de_compasso_c255b604", "meia_lua_de_frente_098303b0",
	"pontera_bb97e286", "queshada_1_7280f806", "queshada_2_64a1739f",
	"capoeira_3_58f1b562", "scissor_kick_72b7b7f3", "goalkeeper_drop_kick_df1bb868",
]
const FIGHT = ["Body_Jab_Cross", "Lead_Jab_3", "Hook", "Kicking", "Mma_Kick_2"]
const HERO = ["spot_skill03_03", "gwen_skill05_01", "gwen_skill01_01",
	"homemade_skill07_02", "homemade_skill03_04", "spot_skill01"]
func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	var args := OS.get_cmdline_user_args()
	var bank := AnimationLibrary.new()
	var library: AnimationLibrary = load(args[2])
	for key in HERO:
		var take: Animation = library.get_animation(key).duplicate(true)
		for t in take.get_track_count():
			if take.track_get_type(t) == Animation.TYPE_POSITION_3D:
				for k in take.track_get_key_count(t):
					var v: Vector3 = take.track_get_key_value(t,k)
					take.track_set_key_value(t,k,Vector3.UP*v.y)
		bank.add_animation(key,take)
	for key in CDN + FIGHT:
		var file: String = key+".fbx"
		var path := args[1].path_join(file)
		if key in CDN:
			var folder := "soccer_game_pack" if key.begins_with("scissor") or key.begins_with("goalkeeper") else "capoeira_pack"
			file = "Mixamo/FBX/"+folder+"/"+file
			path = args[0].path_join(file)
		var digest := FileAccess.get_sha256(path)
		if digest.is_empty() or (key in CDN and not key.ends_with(digest.left(8))):
			push_error("Wrong source " + path)
			quit(1)
			return
		var doc := FBXDocument.new()
		var state := FBXState.new()
		if doc.append_from_file(path, state) != OK:
			quit(1)
			return
		var model := doc.generate_scene(state)
		root.add_child(model)
		var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
		var end := roundi(player.get_animation(player.get_animation_list()[0]).length*30.)
		var take := Baker.sample(model, [file,0,end,end/30.])
		model.free()
		if not take:
			push_error("Cannot fit "+file)
			quit(1)
			return
		take.set_meta("source", file)
		take.set_meta("sha256", digest)
		bank.add_animation(key, take)
	print("Baked ",bank.get_animation_list().size()," attack sources")
	quit(ResourceSaver.save(bank,"res://combat/strikes.res",ResourceSaver.FLAG_COMPRESS))
