extends RefCounted
## Build only the selected prop, in metres. Batch repeated pieces per rigid
## part. Articulation then needs transforms only, including the cord and pages.
const ATLAS = preload("res://assets/signal/roster.res")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const O = Vector3.ZERO
const BLACK = "12142a"
const RED = "ff2850"
const BLUE = "178dff"
const AQUA = "53ffed"
const GOLD = "ffb421"
const WHITE = "fff8de"
var parts := {}
var _parent: Node3D
var _node: Node3D
var _batch := {}
static var _shapes := []

func _init(root: Node3D):
	_parent = root
	if _shapes.is_empty():
		var sphere := SphereMesh.new()
		sphere.radial_segments = 20
		sphere.rings = 10
		var tube := CylinderMesh.new()
		tube.height = 1.
		tube.radial_segments = 20
		tube.rings = 1
		var wedge := PrismMesh.new()
		_shapes = [BoxMesh.new(),sphere,tube,wedge]
		var finish := StandardMaterial3D.new()
		finish.vertex_color_use_as_albedo = true
		finish.roughness = .41
		finish.emission_enabled = true
		finish.emission = Color(.026,.026,.038)
		for shape in _shapes: shape.material = finish

func part(key: String):
	flush()
	_node = Node3D.new()
	_parent.add_child(_node)
	parts[key] = _node

func flush():
	for shape in _batch:
		var group: Array = _batch[shape]
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.use_colors = true
		mesh.mesh = _shapes[shape]
		mesh.instance_count = group.size()
		for i in group.size():
			mesh.set_instance_transform(i, group[i][0])
			mesh.set_instance_color(i, group[i][1])
		var inst := MultiMeshInstance3D.new()
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.multimesh = mesh
		_node.add_child(inst)
	_batch.clear()

func piece(p: Vector3, size: Vector3, tint: String, kind := 0, rot := Basis.IDENTITY):
	if not _batch.has(kind): _batch[kind] = []
	_batch[kind].append([Transform3D(rot*Basis.from_scale(size),p),Color(tint)])

func rod(a: Vector3,b: Vector3,d: float,tint: String):
	piece((a+b)*.5,Vector3(d,a.distance_to(b),d),tint,2,Basis(Quaternion(Y,(b-a).normalized())))

func bead(p: Vector3,d: float,tint: String):
	piece(p,Vector3.ONE*d,tint,1)

func arc(center: Vector3, u: Vector3, v: Vector3, d: float, tint: String, sweep := TAU):
	var prev := center+u
	for i in range(1,33):
		var angle := sweep*i/32.
		var next := center+u*cos(angle)+v*sin(angle)
		rod(prev,next,d,tint)
		prev = next

func flash():
	part("flash")
	for i in 4:
		piece(O,Vector3(.012,.24 if i%2==0 else .12,.005),WHITE,1,Basis(Z,i*PI/4))
	bead(O,.049,"eefeff")

func phone():
	part("phone")
	piece(O,Vector3(.079,.155,.011),BLACK)
	piece(Z*.005,Vector3(.076,.152,.006),"e43857")
	piece(Vector3(-.015,.054,.01),Vector3(.04,.04,.006),BLACK)
	for i in 3:
		var pos := Vector3(-.024+.017*(i%2),.063-.017*floorf(i*.5),.015)
		bead(pos,.015,"42447a")
		bead(pos+Z*.003,.011,"163044")
		bead(pos+Z*.008,.004,AQUA)
	for i in [-1,1]:
		piece(Z*.01+X*i*.009,Vector3(.014,.023,.004),WHITE,1,Basis(Z,-i*.62))
	flash()

func console():
	part("pad")
	piece(O,Vector3(.204,.105,.03),BLACK)
	piece(Z*.015,Vector3(.129,.084,.005),"282e58")
	for i in [-1,1]:
		var c := RED if i>0 else "14caf5"
		var p: Vector3 = X*i*.094
		piece(p,Vector3(.04,.107,.036),c)
		piece(p+i*X*.018,Vector3(.036,.106,.036),c,1)
		bead(p-Z*.018+Y*i*.02,.026,BLACK)
		for j in 4:
			bead(p-Z*.019-Y*i*.02+Basis(Z,j*PI*.5)*Y*.012,.009,BLACK)
		for j in 6:
			piece(Vector3(i*(.013+.006*j),.02,.018),Vector3(.003,.011,.002),BLACK)
	piece(Z*.018-Y*.009,Vector3(.032,.022,.004),RED)
	for i in [-1,1]:
		bead(Z*.021-Y*.009+X*i*.007,.008,WHITE)

func portrait(who: int,p: Vector3,width: float):
	var art := QuadMesh.new()
	art.size = Vector2.ONE*width
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ATLAS if who>=0 else preload("res://assets/signal/wordmark.res")
	if who>=0:
		mat.uv1_scale = Vector3(.198,.08133,1)
		mat.uv1_offset = Vector3(.001+.2*(who%5),.001+(1./12.)*floorf(who/5.),0)
	else: art.size.y = width/mat.albedo_texture.get_size().aspect()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	art.material = mat
	var inst := MeshInstance3D.new()
	inst.mesh = art
	_node.add_child(inst)
	inst.position = p

func comic(who: int):
	part("book")
	for i in [-1,1]:
		var p: Vector3 = X*i*.078
		piece(p,Vector3(.154,.222,.012),WHITE)
		piece(p+Z*.006,Vector3(.153,.222,.003),BLACK)
		piece(p+Z*.008,Vector3(.144,.211,.003),RED if i<0 else "205de1")
		for j in 12:
			var a := j*PI/6
			rod(p+.01*Z,p+.01*Z+Vector3(.066*cos(a),.098*sin(a),0),.003,GOLD)
		if i<0:
			portrait(who,p+Z*.012,.136)
		else:
			for k in 3:
				var c := p+Y*(k-1)*.062+Z*.011
				piece(c,Vector3(.113,.057,.003),BLACK)
				piece(c+.002*Z,Vector3(.107,.05,.003),["ffcb23","78e9ff","ec4672"][k])
				portrait(who,c+.004*Z+X*.022*(1-k),.048)
		piece(p+Y*.086+Z*.014,Vector3(.136,.029,.003),BLACK)
		portrait(-1,p+Y*.086+Z*.017,.127)
	piece(Z*.01,Vector3(.008,.221,.006),BLACK)
	part("leaf")
	piece(X*.076,Vector3(.15,.218,.002),WHITE)
	for j in 3:
		var c := X*.076+Y*(j-1)*.066
		piece(c,Vector3(.14,.061,.003),BLACK)
		piece(c,Vector3(.134,.055,.004),[RED,BLUE,GOLD][j])
		piece(c+X*.022,Vector3(.058,.028,.005),WHITE,1)

const Notes = preload("res://air_messages.gd")

func notebook(graffiti: bool) -> PackedVector3Array:
	part("book")
	piece(O,Vector3(.208,.014,.255),BLACK if graffiti else BLUE)
	piece(Y*.01,Vector3(.201,.01,.249), "28213f" if graffiti else WHITE)
	piece(-Y*.008,Vector3(.176,.003,.219), "752de3" if graffiti else "14cbe8")
	for i in 11:
		arc(Vector3(.099,0,(i-5)*.021),X*.012,Y*.016,.003,BLACK)
		if not graffiti:
			piece(Vector3(0,.015,(i-5)*.021),Vector3(.175,.001,.001),BLUE)
	if not graffiti: piece(Vector3(.061,.015,0),Vector3(.002,.001,.214),RED)
	part("ink")
	var strokes := Notes.draw_page(Notes.pick()) if graffiti else drawing()
	for i in strokes.size()-1:
		var a := strokes[i]
		var b := strokes[i+1]
		if maxf(a.y,b.y) > .022: continue
		if graffiti:
			rod(a,b,.006,WHITE if (a.z+b.z)*.5<.035 else AQUA)
		else:
			rod(a,b,.0025,BLACK)
	pen(graffiti)
	return strokes

# One measured path drives both nib and ink. Raised samples are pen lifts.
func drawing() -> PackedVector3Array:
	var line := PackedVector3Array()
	for j in 5:
		for i in 22:
			var z := .008*sin(i*2.23+j*3.2)+.003*sin(i+j)
			line.append(Vector3(.066-i*.0066,.018,.085-j*.041+z))
		for i in range(1,6):
			line.append(Vector3(-.072+i*.023,.024+.026*sin(i*PI/6),.08-j*.041-i*.006))
	return line

func pen(marker: bool):
	part("pen")
	var d := .019 if marker else .011
	rod(O,.149*Y,d,BLACK)
	rod(.018*Y,.118*Y,d+.002,AQUA if marker else GOLD)
	rod(.128*Y,.149*Y,d+.002,RED)
	for j in 3: rod(Y*(.023+j*.007),Y*(.026+j*.007),d+.003,BLACK)

func headphones():
	part("phones")
	arc(O,X*.11,Y*.134,.024,BLACK,PI)
	arc(O,X*.119,Y*.144,.009,AQUA,PI)
	for i in [-1,1]:
		rod(X*i*.069,X*i*.121,.123,BLACK)
		rod(X*i*.12,X*i*.131,.109,RED)
		rod(X*i*.131,X*i*.138,.09,BLACK)
		rod(X*i*.138,X*i*.141,.05,AQUA)

func basketball():
	part("ball")
	bead(O,.241,"ff7421")
	arc(O,.121*X,.121*Z,.006,BLACK)
	arc(O,.121*X,.121*Y,.006,BLACK)
	for i in [-1,1]:
		arc(Z*i*.077,.094*Y,.094*X,.006,BLACK)

func plushies():
	for j in 3:
		part("toy"+str(j))
		var c: String = [RED,BLACK,WHITE][j]
		var trim: String = ["2035bb",RED,"fa4296"][j]
		piece(O,Vector3(.079,.096,.066),trim,1)
		bead(Y*.077,.116,c)
		for i in [-1,1]:
			var face := Vector3(.022*i,.078,.05)
			piece(face,Vector3(.046,.032,.013),trim,1,Basis(Z,.6*i))
			piece(face+Z*.005,Vector3(.034,.023,.012),BLACK if j==2 else WHITE,1,Basis(Z,.6*i))
			piece(Vector3(i*.044,.003,0),Vector3(.031,.075,.033),c,1,Basis(Z,.62*i))
			bead(Vector3(i*.025,-.05,.012),.046,c)

func camera():
	part("dslr")
	piece(O,Vector3(.159,.108,.071),BLACK)
	piece(Y*.051,Vector3(.075,.04,.069),BLACK)
	piece(X*-.065,Vector3(.051,.113,.099),"282435")
	for i in 2: rod(X*(i*2-1)*.056+Y*.052,X*(i*2-1)*.056+Y*.064,.029,"69667e")
	rod(Z*.028,Z*.175,.093,BLACK)
	for i in 9:
		var p := Z*(.058+i*.014)
		rod(p,p+Z*.005,.096,RED if i==6 else "373749")
	rod(Z*.175,Z*.178,.078,"29457b")
	rod(Z*.178,Z*.18,.052,"172642")
	bead(Z*.18+X*.018+Y*.014,.014,AQUA)
	piece(Y*.056+Z*.035,Vector3(.059,.016,.008),WHITE)
	flash()
