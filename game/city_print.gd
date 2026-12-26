extends MeshInstance3D
const MODES=["Insomniac","Ultimate SpiderMan","The Amazing SpiderMan","Into the Spider-Verse","Spider-Punk","SpiderMan India","Spider-Gwen","SpiderMan 3"]
const IDS=[3,1,9,4,5,6,7,8]
const SHADER=preload("res://midtown/press.gdshader")
var ink=ShaderMaterial.new()
signal city_style_changed(index:int)
var mode=0
static var water_trace=true
static var grain_visible=true
static var paper
var surfaces=[]
var lakes
var field="art_id"
func setup(camera,layer,city):
	if not paper:
		var image=Image.new()
		image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://midtown/news.bin"))
		image.generate_mipmaps()
		paper=ImageTexture.create_from_image(image)
	if layer==1<<16:field="gate_art"
	else:camera.cull_mask &= ~(1<<16)
	lakes=city.runtime.lawns.get_shader_parameter("park_lakes")
	surfaces=[city.clay]+city.runtime.materials
	city.clay.set_shader_parameter("news",paper)
	mesh=QuadMesh.new()
	mesh.size=Vector2.ONE*2.
	layers=layer
	cast_shadow=SHADOW_CASTING_SETTING_OFF
	extra_cull_margin=16384.
	ink.shader=SHADER
	ink.set_shader_parameter("print_grain",grain_visible)
	ink.render_priority=-125
	material_override=ink
	camera.add_child(self)
	position.z=-1.
	apply(0)
func apply(i):
	mode=i
	var effect=preload("res://verse.gdshader") if IDS[i]==4 else (preload("res://silver.gdshader") if IDS[i]==8 else (preload("res://native_film.gdshader") if IDS[i]==3 else SHADER))
	if ink.shader!=effect:
		var grain=ink.get_shader_parameter("print_grain")
		ink.shader=effect
		ink.set_shader_parameter("print_grain",grain if grain!=null else grain_visible)
	ink.set_shader_parameter("water_trace",water_trace)
	ink.set_shader_parameter("lake_mask",lakes)
	if effect==SHADER:ink.set_shader_parameter("mode",IDS[i])
	for mat in surfaces:mat.set_shader_parameter(field,IDS[i])
	city_style_changed.emit(i)
