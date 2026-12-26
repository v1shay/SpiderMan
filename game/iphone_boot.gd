extends Node
# Keep the native player responsive while the city scene and its preloads
# are read. Instantiation and the actual scene switch stay on the main thread.
const GAME := "res://playtest.tscn"

func _ready() -> void:
	var tree := get_tree()
	var threaded := ResourceLoader.load_threaded_request(GAME, "PackedScene") == OK
	await tree.process_frame
	if threaded:
		while ResourceLoader.load_threaded_get_status(GAME) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		if ResourceLoader.load_threaded_get_status(GAME) == ResourceLoader.THREAD_LOAD_LOADED:
			var scene := ResourceLoader.load_threaded_get(GAME) as PackedScene
			if scene and tree.change_scene_to_packed(scene) == OK:
				return
	tree.change_scene_to_file(GAME)
