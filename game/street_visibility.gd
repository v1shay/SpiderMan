extends RefCounted

# The four planes through the camera and a facade's edges form a pyramid.
# Reject only bounds inside all four sides and wholly behind the solid face.
var resident := {}
var owners := []
var walls := PackedVector3Array()
var selected := PackedInt32Array()
var last := Vector3.INF
var planes:Array[Plane]=[]
var octants:=[[],[],[],[],[],[],[],[]]
var eye := Vector3.INF
var hidden_count := 0

func snapshot(ids:Array, vertices:PackedVector3Array):
	owners=ids
	walls=vertices
	last=Vector3.INF

func mounted(id):
	resident[id]=true
	last=Vector3.INF

func forget(id):
	if resident.erase(id):
		last=Vector3.INF
		planes.clear()
		for bucket in octants:bucket.clear()

func prepare(camera:Vector3):
	hidden_count=0
	if camera==eye and last.is_finite():return
	eye=camera
	for bucket in octants:bucket.clear()
	planes.clear()
	if camera.distance_squared_to(last)>144.:
		selected.clear()
		last=camera
		var candidates=[]
		var coverage=[]
		for i in owners.size():
			if not resident.has(owners[i]):continue
			var a:=walls[2*i]
			var b:=walls[2*i+1]
			# Projected width discounts walls nearly parallel to the sightline.
			var edge:=Vector2(b.x-a.x,b.z-a.z)
			var offset:=Vector2(camera.x-a.x,camera.z-a.z)
			var projected:=absf(edge.cross(offset))
			var d:=camera.distance_squared_to((a+b)*.5)
			if d>165.*165.:continue
			var weight:=minf(60.,b.y-a.y)/(d+16.)
			candidates.append(Vector2(edge.length()*weight,i))
			coverage.append(Vector2(projected*weight/sqrt(d+16.),i))
		candidates.sort()
		# Preserve the original twelve, then fill gaps with face-on walls.
		for j in mini(12,candidates.size()):selected.append(int(candidates[-1-j].y)*2)
		if candidates.size()>12:
			coverage.sort()
			for j in mini(20,coverage.size()):
				var index:=int(coverage[-1-j].y)*2
				if not selected.has(index):selected.append(index)
				if selected.size()==20:break
	for i in selected:
		var a:=walls[i]-camera
		var c:=walls[i+1]-camera
		var b:=Vector3(c.x,a.y,c.z)
		var d:=Vector3(a.x,c.y,a.z)
		var n:=(b-a).cross(d-a).normalized()
		var depth:=n.dot(a)
		if absf(depth)<3.:continue
		var side:=signf(depth)
		# The ray to a hidden center has to cross the rectangle in
		# the same horizontal quadrant. Cache candidate indices per eye.
		for k in 4:
			if (maxf(a.x,c.x)<0. if k&1 else minf(a.x,c.x)>0.):continue
			if (maxf(a.z,c.z)<0. if k&2 else minf(a.z,c.z)>0.):continue
			# Split each quadrant along its diagonal. The signed distance
			# is linear along the facade, so the endpoints bound it.
			var sx:=1. if k&1 else -1.
			var sz:=1. if k&2 else -1.
			var da:=sx*a.x-sz*a.z
			var dc:=sx*c.x-sz*c.z
			if minf(da,dc)<=0.:octants[k].append(planes.size())
			if maxf(da,dc)>=0.:octants[k+4].append(planes.size())
		planes.append(Plane(n*side,absf(depth)))
		planes.append(Plane(a.cross(b).normalized()*side,0.))
		planes.append(Plane(b.cross(c).normalized()*side,0.))
		planes.append(Plane(c.cross(d).normalized()*side,0.))
		planes.append(Plane(d.cross(a).normalized()*side,0.))

func hidden(center:Vector3,radius:float,vehicle:=true)->bool:
	var q:=center-eye
	for i:int in octants[int(q.x>=0.)+2*int(q.z>=0.)+4*int(absf(q.x)>absf(q.z))]:
		if planes[i].distance_to(q)>radius and planes[i+1].distance_to(q)>radius and planes[i+2].distance_to(q)>radius and planes[i+3].distance_to(q)>radius and planes[i+4].distance_to(q)>radius:
			if vehicle:hidden_count+=1
			return true
	return false
