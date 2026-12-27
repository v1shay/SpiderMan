extends RefCounted
const COUNT=24
var cloth=Texture2DArray.new()
var atlas=Texture2DArray.new()
var indirection=Image.create(256,1,false,Image.FORMAT_R8)
var indices=ImageTexture.create_from_image(indirection)
var slots=[]
var choices
var last=Vector3.INF
var inflight={}
var needed={}
var samples={}
var link
func setup(mat,web):
	link=web
	var file=FileAccess.open("res://swatches.bin",FileAccess.READ)
	var a:Array[Image]=[]
	while file.get_position()<file.get_length():
		a.append(Image.create_from_data(64,64,true,Image.FORMAT_RGB8,file.get_buffer(16383)))
	cloth.create_from_images(a)
	mat.set_shader_parameter("brick",cloth)
	a.clear()
	var layer=Image.create(512,512,true,Image.FORMAT_RGBA8)
	for j in COUNT:
		a.append(layer)
		slots.append(-1)
	# These 24 layers are all blank and are not addressed through the
	# page table until receive() uploads their real mip chains.
	var browser=JavaScriptBridge.get_interface("window") if OS.has_feature("web") else null
	var empty_array=browser!=null and browser.smv2EmptyFacade!=null
	if empty_array:browser.smv2EmptyFacade(COUNT)
	atlas.create_from_images(a)
	if empty_array:browser.smv2EmptyFacade(0)
	mat.set_shader_parameter("detail_tex",atlas)
	mat.set_shader_parameter("page_table",indices)
var by_cell={}
func untrack(id):
	if not samples.has(id):return
	for b in samples[id]:
		var groups=by_cell[b]
		groups.erase(id)
		if groups.is_empty():by_cell.erase(b)
		dirty_near(b)
	samples.erase(id)
func dirty_near(b):
	if last==Vector3.INF:return
	var delta=b-Vector2i(floori(last.x/64.),floori(last.z/64.))
	if maxi(absi(delta.x),absi(delta.y))<=2:last=Vector3.INF
func track(id,values:PackedInt32Array):
	var bins={}
	var j=0
	while j<values.size():
		var b=Vector2i(values[j],values[j+1])
		var end=j+3+values[j+2]
		bins[b]=values.slice(j+3,end)
		j=end
	untrack(id)
	samples[id]=bins
	for b in bins:
		by_cell.get_or_add(b,{})[id]=bins[b]
		dirty_near(b)
func gather(cell):
	needed.clear()
	for radius in range(3):
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				if maxi(absi(x),absi(z))!=radius:continue
				var owners=by_cell.get(cell+Vector2i(x,z))
				if owners==null:continue
				for id in owners:
					for k in owners[id]:
						needed[k]=true
						if needed.size()==COUNT:return
func update(pos):
	if last.distance_squared_to(pos)>900.:
		last=pos
		gather(Vector2i(floori(pos.x/64.),floori(pos.z/64.)))
	if inflight.size():return
	for k in needed:
		if not slots.has(k):
			inflight[k]=true
			link.model(30000+k)
			return
func receive(msg):
	var k=int(msg.id)-30000
	inflight.erase(k)
	if not needed.has(k) or msg.type=="missing":return
	var im=Image.new()
	var pixels=JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data)
	if msg.type=="facade":
		im=Image.create_from_data(512,512,pixels.size()>1048576,Image.FORMAT_RGBA8,pixels)
	else:
		if im.load_webp_from_buffer(pixels)!=OK:return
		im.convert(Image.FORMAT_RGBA8)
	if not im.has_mipmaps():im.generate_mipmaps()
	for j in COUNT:
		if needed.has(slots[j]):continue
		if slots[j]>=0:indirection.set_pixel(slots[j],0,Color.BLACK)
		slots[j]=k
		atlas.update_layer(im,j)
		indirection.set_pixel(k,0,Color((j+1)/255.,0,0))
		indices.update(indirection)
		break
