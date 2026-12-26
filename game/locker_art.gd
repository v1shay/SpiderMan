extends Resource
## One shared set of static plates and a single tendril timing map.
@export var plates: Dictionary[int, PackedByteArray] = {}
var textures: Dictionary[int, ImageTexture] = {}

func prepare() -> void:
	if not textures.is_empty(): return
	for id in plates:
		var image := Image.new()
		if image.load_webp_from_buffer(plates[id]) != OK:
			push_error("Invalid locker title %d" % id)
			continue
		if id == 42: image.convert(Image.FORMAT_R8)
		textures[id] = ImageTexture.create_from_image(image)

func get_plate(id: int) -> ImageTexture:
	return textures[id]
