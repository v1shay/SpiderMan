extends RefCounted

# Sample the baked deck by arc length. Only streamed bridges have traffic.
class Vehicle:
	var id:int
	var pos:Vector2
	var dir:Vector2
	var speed:float
	var deck:Vector3
	var heading:Vector3
	var crossing:int

var lanes=[]
var lane_ids=[]
var cars={}
var ready={}

func _init():
	var lane_id=0
	var file=FileAccess.open("res://decks.bin",FileAccess.READ)
	while file.get_position()<file.get_length():
		var size=file.get_32()*12
		lane_id+=1
		if not size:
			continue
		lane_ids.append(lane_id-1)
		var path=file.get_buffer(size).to_vector3_array()
		var arc=PackedFloat32Array([0.])
		var bounds=AABB(path[0],Vector3.ZERO)
		for j in range(1,path.size()):
			arc.append(arc[-1]+path[j].distance_to(path[j-1]))
			bounds=bounds.expand(path[j])
		index_deck(path)
		lanes.append([path,arc,bounds.grow(340.)])

func draw(fleet,eye:Vector3,time:float):
	var active={}
	for i in lanes.size():
		var idx=lane_ids[i]>>1
		if not ready.has(idx) or not lanes[i][2].has_point(eye):continue
		var path:PackedVector3Array=lanes[i][0]
		var arc:PackedFloat32Array=lanes[i][1]
		var speed=13.5+fmod(i*2.7,5.)
		var gap=27.+fmod(i*3.4,8.)
		var offset=time*speed+i*9.37
		for slot in range(ceili((-offset-6.)/gap),ceili((arc[-1]-offset+6.)/gap)):
			var id=800000000+i*10000000+slot
			var s=slot*gap+offset+sin(float(slot)*48.1+i)*5.
			if s<0. or s>=arc[-1]:continue
			var j=clampi(arc.bsearch(s),1,arc.size()-1)
			var p=path[j-1].lerp(path[j],inverse_lerp(arc[j-1],arc[j],s))
			if p.distance_squared_to(eye)>320.*320.:continue
			var car=cars.get(id)
			if car==null:
				car=Vehicle.new()
				car.id=id
				car.crossing=idx
				car.speed=speed
			car.deck=p
			car.heading=(path[j]-path[j-1]).normalized()
			car.pos=Vector2(p.x,p.z)
			car.dir=Vector2(car.heading.x,car.heading.z).normalized()
			active[id]=car
			fleet.put(p,car.heading,id,12,false,false)
	cars=active

# Detail placement can classify elevated road decks as flat rooftops.
var corridors={}
func index_deck(path):
	for point in path:
		var key=Vector2i(floori(point.x/16.),floori(point.z/16.))
		corridors.get_or_add(key,[]).append(point)

func on_deck(pos:Vector3)->bool:
	if pos.y<1.:return false
	var cell=Vector2i(floori(pos.x/16.),floori(pos.z/16.))
	for x in range(-1,2):
		for z in range(-1,2):
			var key=cell+Vector2i(x,z)
			if not corridors.has(key):continue
			for pt in corridors[key]:
				if absf(pt.y-pos.y)<1.5 and pt.distance_squared_to(pos)<49.:return true
	return false
