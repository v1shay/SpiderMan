extends MeshInstance3D
const MODES=["Insomniac","Ultimate SpiderMan","The Amazing SpiderMan","Into the Spider-Verse","Spider-Punk","SpiderMan India","Spider-Gwen","SpiderMan 3"]
const IDS=[3,1,9,4,5,6,7,8]
const SHADER=preload("res://midtown/press.gdshader")
const INK=preload("res://midtown/ink_print.gdshader")
var paper_view:SubViewport

func paper_texture():
	if not paper_view:
		paper_view=SubViewport.new()
		paper_view.size=Vector2i(1024,1024)
		paper_view.disable_3d=true
		paper_view.render_target_update_mode=SubViewport.UPDATE_ONCE
		var sheet=ColorRect.new()
		sheet.size=Vector2(1024,1024)
		var material=ShaderMaterial.new()
		material.shader=preload("res://midtown/ink_tile.gdshader")
		sheet.material=material
		add_child(paper_view)
		paper_view.add_child(sheet)
	return paper_view.get_texture()

var ink=ShaderMaterial.new()
signal city_style_changed(index:int)
var mode=0
static var water_trace=true
static var grain_visible=true
static var paper
var surfaces=[]
var lakes
var field="art_id"
var packs
var request_id := 0

func ensure_paper():
	if not paper:
		if not FileAccess.file_exists("res://midtown/news.bin"):
			if not packs or not await packs.fetch("print_paper"):return false
		if not paper:
			var pixels=FileAccess.get_file_as_bytes("res://midtown/news.bin")
			var image:Image
			if pixels.size()==11184811:
				image=Image.create_from_data(4096,2048,true,Image.FORMAT_R8,pixels)
			else:
				# Standalone projects can still mount the original contact pack.
				image=Image.new()
				if image.load_png_from_buffer(pixels)!=OK:return false
				image.generate_mipmaps()
				image.convert(Image.FORMAT_R8)
			paper=ImageTexture.create_from_image(image)
	surfaces[0].set_shader_parameter("news",paper)
	return true

func setup(camera,layer,city):
	packs=city.runtime.city.web_packs
	if layer==1<<16:field="gate_art"
	else:camera.cull_mask &= ~(1<<16)
	lakes=city.runtime.lawns.get_shader_parameter("park_lakes")
	surfaces=[city.clay]+city.runtime.materials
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
	request_id+=1
	var request:=request_id
	if IDS[i]==5:
		if not await ensure_paper() or request!=request_id:return
	mode=i
	var effect=preload("res://verse.gdshader") if IDS[i]==4 else (preload("res://silver.gdshader") if IDS[i]==8 else (preload("res://native_film.gdshader") if IDS[i]==3 else SHADER))
	if IDS[i] in [5,6]:effect=INK
	if ink.shader!=effect:
		var grain=ink.get_shader_parameter("print_grain")
		ink.shader=effect
		ink.set_shader_parameter("print_grain",grain if grain!=null else grain_visible)
	ink.set_shader_parameter("water_trace",water_trace)
	ink.set_shader_parameter("lake_mask",lakes)
	if effect==INK:ink.set_shader_parameter("ink_tile",paper_texture())
	if effect==SHADER or effect==INK:ink.set_shader_parameter("mode",IDS[i])
	for mat in surfaces:mat.set_shader_parameter(field,IDS[i])
	city_style_changed.emit(i)
