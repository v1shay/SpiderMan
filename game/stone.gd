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
var touched=[]
var generation=0
var retry_at={}
var needed={}
var samples={}
var link
func setup(mat,web):
	link=web
	var small=FileAccess.file_exists("res://facade16.bin")
	var file=FileAccess.open("res://facade16.bin" if small else "res://swatches.bin",FileAccess.READ)
	var side=16 if small else 64
	var a:Array[Image]=[]
	while file.get_position()<file.get_length():
		a.append(Image.create_from_data(side,side,true,Image.FORMAT_RGB8,file.get_buffer(1023 if small else 16383)))
	cloth.create_from_images(a)
	mat.set_shader_parameter("brick",cloth)
	a.clear()
	var layer=Image.create(512,512,true,Image.FORMAT_RGBA8)
	for j in COUNT:
		a.append(layer)
		slots.append(-1)
		touched.append(-1)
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
	if last==Vector3.INF or floori(pos.x/64.)!=floori(last.x/64.) or floori(pos.z/64.)!=floori(last.z/64.):
		last=pos
		gather(Vector2i(floori(pos.x/64.),floori(pos.z/64.)))
		generation+=1
		for j in COUNT:
			if needed.has(slots[j]):touched[j]=generation
	if inflight.size():return
	for k in needed:
		if not slots.has(k) and Time.get_ticks_msec()>=retry_at.get(k,0):
			inflight[k]=true
			link.model(30000+k)
			return
func receive(msg):
	var k=int(msg.id)-30000
	inflight.erase(k)
	if msg.type=="missing":
		retry_at[k]=Time.get_ticks_msec()+3000
		return
	retry_at.erase(k)
	if not needed.has(k) or slots.has(k):return
	var im=Image.new()
	var pixels=JavaScriptBridge.js_buffer_to_packed_byte_array(msg.data)
	if msg.type=="facade":
		im=Image.create_from_data(512,512,pixels.size()>1048576,Image.FORMAT_RGBA8,pixels)
	else:
		if im.load_webp_from_buffer(pixels)!=OK:return
		im.convert(Image.FORMAT_RGBA8)
	if not im.has_mipmaps():im.generate_mipmaps()
	# Fill unused layers first. Keep recently visible materials for turns.
	var victim=-1
	for j in COUNT:
		if needed.has(slots[j]):continue
		if victim<0 or touched[j]<touched[victim]:victim=j
	if victim<0:return
	atlas.update_layer(im,victim)
	if slots[victim]>=0:indirection.set_pixel(slots[victim],0,Color.BLACK)
	slots[victim]=k
	touched[victim]=generation
	indirection.set_pixel(k,0,Color((victim+1)/255.,0,0))
	indices.update(indirection)
