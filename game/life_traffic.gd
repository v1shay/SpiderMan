extends Node3D
## Directed road graph. Connected lanes and their turn curves share one
## distance-indexed point store. All distances in metres, time in seconds.
const ROOT="res://life/"
const Lights=preload("res://life_signals.gd")
const STEP:=1./15.
const HEIGHT:=-.154
const SPACE:=6.55
const RADIUS:=304.
const MAX_ACTIVE:=440
class Car:
	var bucket38:int=0
	var id:int
	var lane:int
	var s:float
	var link:int
	var in_turn:=false
	var junction:=-1
	var speed:=0.
	var cruise:=1.
	var brake:=false
	var pos:=Vector2.ZERO
	var last:=Vector2.ZERO
	var dir:=Vector2.ZERO
	var before:=Vector2.ZERO
	var choice:=0
	var age:=0.
	var permit:=false
	var held:=false
var edges:PackedFloat32Array
var links:PackedFloat32Array

var parked:Dictionary[int,Vector4]={}
var zones39:Dictionary[int,int]={}
var feeds:Dictionary[int,Vector4]={}
func free_stalls39(off:int,n:int):
	for j in range(off,off+n,6):
		parked.erase(j)
		zones39.erase(j)
		if visual:fleet.parked_cache.erase(j)
func drop_stalls39(id):
	if supplements.has(id):
		var r:Vector2i=supplements[id]
		free_stalls39(r.x,r.y)
		supplements.erase(id)
		routes_changed=true
var pgrid:=PackedInt32Array()
var fgrid:=PackedInt32Array()
var published_cells38:=PackedByteArray()
var display:=PackedInt32Array()
# Consecutive stalls share a street cell. Bound the actual coordinates
# (including supplemental lots) and preserve the original submission order.
const STALL_BLOCK:=16
var stall_groups:=PackedVector4Array()
var stall_positions:=PackedVector3Array()
var stall_axes:=PackedVector3Array()
var stall_zones:=PackedInt32Array()
var loaded:Dictionary={}
var cars:Array[Car]=[]
var lanes:Dictionary={}
var occupied:Dictionary={}
var focus:=Vector2.ZERO
var origin:=Vector3.ZERO
var routes_changed=false
var supplements={}
func add_stalls(id,off,raw):
	var values=raw.to_float32_array()
	for i in range(0,values.size(),6):
		parked[off+i]=Vector4(values[i],values[i+1],values[i+2],values[i+3])
		zones39[off+i]=int(values[i+4])
	supplements[id]=Vector2i(off,values.size())
	routes_changed=true
var cell:=Vector2i(-200,-200)
var bridges=preload("res://bridge_traffic.gd").new()
var fleet=preload("res://life_fleet.gd").new()
var lamps
var elapsed:=0.
var remainder:=0.
var next_feed:=0.
var spawn_no:=0
var budget:=0
var releases:=0
var crossings:=0
var turns:=0
var red_entries:=0
var green_entries:=0
var red_stops:=0
var visual:=true
var player_here:=false
func floats(label:String)->PackedFloat32Array:
	return FileAccess.get_file_as_bytes(ROOT+label+".bin").to_float32_array()
func setup(visual_lights=null,render:=true):
	visual=render
	lamps=visual_lights
	curb_offsets=FileAccess.get_file_as_bytes("res://parking.bin")
	await get_tree().process_frame
	edges.resize(1775232)
	await get_tree().process_frame
	links.resize(1319315)
	await get_tree().process_frame

	pgrid=FileAccess.get_file_as_bytes(ROOT+"parked_grid.bin").to_int32_array()
	await get_tree().process_frame
	fgrid=FileAccess.get_file_as_bytes(ROOT+"feed_grid.bin").to_int32_array()
	published_cells38.resize(131072)
	if visual:
		add_child(fleet)
		await get_tree().process_frame
		await fleet.setup()
	else:fleet.free()
func choose(c:Car):
	var h:=int(edges[c.lane+7])*5
	var end:=h+int(edges[c.lane+8])*5
	var total:=0.
	for x in range(h,end,5):total+=links[x+3]
	var draw:=float(hash(Vector2i(c.id,c.choice))&65535)/65536.*total
	c.choice+=1
	for x in range(h,end,5):
		draw-=links[x+3]
		if draw<=0.:
			c.link=x
			return
	c.link=end-5
func locate(c:Car):
	var base:=int(links[c.link+1] if c.in_turn else edges[c.lane])*3
	var paths:=curves39[base]
	base=0
	var last:=base+3*((9 if c.in_turn else int(edges[c.lane+1]))-1)
	var a:=base
	while a+3<last and paths[a+5]<c.s:a+=3
	var v:=Vector2(paths[a],paths[a+1])
	var step:=Vector2(paths[a+3],paths[a+4])-v
	var length:=maxf(.001,paths[a+5]-paths[a+2])
	c.pos=v+step*clampf((c.s-paths[a+2])/length,0.,1.)
	c.dir=step.normalized()
	# Soften short bends without cutting corners.
	if a+3<last and paths[a+5]-c.s<1.5:
		var after:=Vector2(paths[a+6]-paths[a+3],paths[a+7]-paths[a+4]).normalized()
		c.dir=c.dir.lerp(after,.5*clampf(1.-(paths[a+5]-c.s)/1.5,0.,1.)).normalized()
	elif a>base and c.s-paths[a+2]<1.5:
		var prior:=Vector2(v.x-paths[a-3],v.y-paths[a-2]).normalized()
		c.dir=c.dir.lerp(prior,.5*clampf(1.-(c.s-paths[a+2])/1.5,0.,1.)).normalized()
# Neighbour broad phase for the vehicle simulation only. At the maximum
# 17.5 m/s a body moves less than 1.17 m per tick. An 8 m guard covers
# both moving centres plus the diagonal of the largest car.
const CELL_OFFSETS=[0,1,8192,8193]
const EMPTY_CELL=[]
var proximity:Dictionary={}
var yields:=0
func tile(p:Vector2)->int:
	return floori(p.x/16.)*8192+floori(p.y/16.)
func register(c:Car):
	var key:=tile(c.pos-Vector2(8,8))
	c.bucket38=key
	for offset:int in CELL_OFFSETS:
		var cell:int=key+offset
		if not proximity.has(cell):proximity[cell]=[]
		proximity[cell].append(c)
func clear_pose(c:Car)->bool:
	var near:Array=proximity.get(tile(c.pos),EMPTY_CELL)
	for b:Car in near:
		if b==c:continue
		var d:=b.pos-c.pos
		if d.length_squared()>30.:continue
		var cos_a:=absf(c.dir.dot(b.dir))
		var sin_a:=absf(c.dir.cross(b.dir))
		var side:=1.02*(1.+cos_a)+2.47*sin_a
		if absf(d.cross(c.dir))>=side or absf(d.cross(b.dir))>=side:continue
		var along:=2.47*(1.+cos_a)+1.02*sin_a
		if absf(d.dot(c.dir))<along and absf(d.dot(b.dir))<along:return false
	return true
var retired38:Array[Car]=[]
func detach38(car:Car):
	for offset:int in CELL_OFFSETS:
		var cell:=car.bucket38+offset
		var bucket:Array=proximity[cell]
		bucket.erase(car)
		if bucket.is_empty():proximity.erase(cell)
func rebuild_grid(reset:=false):
	if reset:
		proximity.clear()
		retired38.clear()
		for car:Car in cars:register(car)
		return
	for car:Car in retired38:detach38(car)
	retired38.clear()
	for car:Car in cars:
		if tile(car.pos-Vector2(8,8))!=car.bucket38:
			detach38(car)
			register(car)
func spawn(j:int,startup:bool,offset:=0.):
	if cars.size()>=MAX_ACTIVE:return
	var edge:=int(feeds[j].z)*12
	var s:=feeds[j].w+offset
	if offset!=0. and (s<6. or s>edges[edge+2]-8.):return
	var queue:Array=lanes.get_or_add(edge,[])
	if not startup and queue.size()*22.>edges[edge+2]:return
	var at:=0
	for other:Car in queue:
		if absf(other.s-s)<13.:return
		if other.s>s:at+=1
	var c:=Car.new()
	c.id=j+30000000+spawn_no*1777
	spawn_no+=1
	c.lane=edge
	c.s=s
	c.cruise=.86+.14*float(hash(c.id)%901)/900.
	choose(c)
	locate(c)
	if not startup and c.dir.dot(focus-c.pos)<0.:return
	c.last=c.pos
	c.before=c.dir
	c.speed=minf(c.cruise*edges[edge+5],sqrt(5.*maxf(0.,edges[edge+2]-s-3.)))
	if not clear_pose(c):return
	register(c)
	queue.insert(at,c)
	cars.append(c)
func refresh(pos:Vector3,full:bool):
	origin=pos
	focus=Vector2(pos.x,pos.z)
	var here:=Vector2i(floori(pos.x/64.),floori(pos.z/64.))+Vector2i(512,512)
	if pos.y>370.:here=Vector2i(-500,-500)
	if here==cell and not full and not routes_changed:return
	routes_changed=false
	var reset:=full or (here-cell).length_squared()>16
	cell=here
	if reset:
		cars.clear()
		lanes.clear()
		occupied.clear()
		loaded.clear()
	collect39()
	rebuild_grid(true)
	display.clear()
	stall_groups.clear()
	if cell.x<0:return
	var active:Dictionary={}
	budget=0
	for x in range(-6,7):
		for z in range(-6,7):
			var d:=x*x+z*z
			if d>25:continue
			var key:=(cell.x+x)*1024+cell.y+z
			if key<0 or key>=1048576 or (published_cells38[key>>3] & (1<<(key&7)))==0:continue
			var k:=offsets39[key].x
			if k and d<=22:
				for t in range(pgrid[k],pgrid[k]+pgrid[k+1]):display.append(t*6)
			var g:=offsets39[key].y
			if not g:continue
			active[key]=g
			budget+=ceili(fgrid[g+1]*1.45)
			if loaded.has(key):continue
			for t in range(fgrid[g],fgrid[g]+fgrid[g+1]):
				spawn(t*4,true)
				if (hash(t)&3)!=0:spawn(t*4,true,18. if t%2 else -18.)
	for range_info in supplements.values():
		for j in range(range_info.x,range_info.x+range_info.y,6):
			if focus.distance_squared_to(Vector2(parked[j].x,parked[j].y))<360.*360.:display.append(j)
	stall_positions.resize(display.size())
	stall_axes.resize(display.size())
	stall_zones.resize(display.size())
	for i in display.size():
		var j:=display[i]
		stall_positions[i]=Vector3(parked[j].x,HEIGHT,parked[j].y)
		stall_axes[i]=Vector3(parked[j].z,0,parked[j].w)
		stall_zones[i]=zones39[j]
	for start in range(0,display.size(),STALL_BLOCK):
		var lo:=stall_positions[start]
		var hi:=lo
		for i in range(start+1,mini(start+STALL_BLOCK,display.size())):
			lo=lo.min(stall_positions[i])
			hi=hi.max(stall_positions[i])
		var center:=(lo+hi)*.5
		var radius:=center.distance_to(hi)+.125
		stall_groups.append(Vector4(center.x,center.y,center.z,radius))
	loaded=active
	if full and visual:draw_cars(1.)
func feed():
	if cars.size()>=budget:return
	for g:int in loaded.values():
		for t in range(fgrid[g],fgrid[g]+fgrid[g+1]):
			var j:=t*4
			var dist:=Vector2(feeds[j].x,feeds[j].y).distance_squared_to(focus)
			if dist<246.*246. or dist>RADIUS*RADIUS:continue
			if (hash(t+int(elapsed))&3)==0:spawn(j,false)
			if cars.size()>=budget:return
func release(c:Car):
	if c.junction>=0 and occupied.has(c.junction):
		var queue:Array=occupied[c.junction]
		queue.erase(c)
		if queue.is_empty():occupied.erase(c.junction)
	c.junction=-1
func open_exit(c:Car)->bool:
	var next:=int(links[c.link])*12
	var q:Array=lanes.get(next,[])
	if q.is_empty():return true
	var tail:Car=q.back()
	return tail.s>SPACE+2. and q.size()*SPACE<edges[next+2]*.81
func parallel(c:Car,other:Car)->bool:
	if not other.in_turn:return true
	if c.link==other.link:return other.s>SPACE+2.
	if links[c.link+4]<.5 or links[other.link+4]<.5:return false
	var p:=int(links[other.link+1])*3
	var paths:=curves39[p]
	p=0
	var a:=Vector2(paths[p],paths[p+1])
	var b:=Vector2(paths[p+24],paths[p+25])
	var dir:=a.direction_to(b)
	if absf(dir.dot(c.dir))<.96:return false
	var t:=int(links[c.link+1])*3
	paths=curves39[t]
	t=0
	var from:=Vector2(paths[t],paths[t+1])
	var to:=Vector2(paths[t+24],paths[t+25])
	var side_a:=(from-a).cross(dir)
	var side_b:=(to-a).cross(dir)
	return side_a*side_b>0. and minf(absf(side_a),absf(side_b))>2.35
func can_enter(c:Car)->bool:
	var queue:Array=occupied.get(int(edges[c.lane+4]),[])
	for other:Car in queue:
		if other!=c and not parallel(c,other):return false
	return open_exit(c)
func unlink(c:Car):
	var queue:Array=lanes[c.lane]
	queue.erase(c)
	if queue.is_empty():lanes.erase(c.lane)
func step_car(c:Car):
	var e:=c.lane
	var speed:=edges[e+5]*c.cruise
	var limit:=speed
	var advance:=INF
	var remain:=edges[e+2]-c.s
	var turning:=links[c.link+4]<.5
	var stop:=false
	var aspect:=0
	var gap:=INF
	c.last=c.pos
	c.before=c.dir
	c.age+=STEP
	if c.in_turn:
		if turning:limit=minf(limit,5.6)
	else:
		if c.junction>=0 and (c.s>3.3 or remain<4.):release(c)
		var queue:Array=lanes[e]
		var ix:=queue.find(c)
		if ix>0:
			var lead:Car=queue[ix-1]
			gap=lead.s-c.s-SPACE
			advance=maxf(0.,gap)
			limit=minf(limit,maxf(0.,(gap+lead.speed*.86)/1.68))
		if remain<58.:
			aspect=Lights.aspect(int(edges[e+3]),elapsed)
			if ix==0 and remain<23. and edges[e+8]>1 and not open_exit(c):
				var old:=c.link
				var first:=int(edges[e+7])*5
				for opt in range(first,first+int(edges[e+8])*5,5):
					c.link=opt
					if open_exit(c):break
					c.link=old
				turning=links[c.link+4]<.5
			var available:=ix==0 and can_enter(c)
			# Stop with the nose behind the crossing. Amber is a stop
			# unless already too close to brake before the line.
			if aspect==0:c.permit=false
			elif aspect==2 and remain<3.+c.speed*.85 and c.speed>2.:c.permit=true
			if aspect==1:c.permit=false
			stop=(aspect!=0 and not c.permit) or not available
			if stop:
				var available_m:=maxf(0.,remain-2.85)
				advance=minf(advance,available_m)
				limit=minf(limit,sqrt(5.5*available_m))
			elif turning:limit=minf(limit,sqrt(5.6*5.6+5.*remain))
			if stop and aspect==1 and ix==0 and remain<3.1 and not c.held:
				c.held=true
				red_stops+=1
			if c.held and aspect==0 and not stop:
				c.held=false
				releases+=1
	# Cars yield to a player on foot. No moving physics body can pin the controller.
	if player_here and absf(origin.y)<2.4:
		var delta:=focus-c.pos
		var ahead:=delta.dot(c.dir)
		if ahead>0. and ahead<24. and absf(delta.cross(c.dir))<1.48:
			advance=minf(advance,maxf(0.,ahead-3.5))
			limit=minf(limit,sqrt(6.*maxf(0.,ahead-3.5)))
	var prior:=c.speed
	c.speed=minf(advance/STEP,move_toward(c.speed,limit,(2.2 if limit>c.speed else 4.4)*STEP))
	c.brake=c.speed<prior-.055 or c.speed<.4
	var old_s:=c.s
	var was_turn:=c.in_turn
	c.s+=c.speed*STEP
	if not was_turn and c.s>=edges[e+2]:
		c.s-=edges[e+2]
		c.in_turn=true
	elif was_turn and c.s>=links[c.link+2]:
		c.s-=links[c.link+2]
		c.lane=int(links[c.link])*12
		c.in_turn=false
	locate(c)
	if not clear_pose(c):
		c.s=old_s
		c.lane=e
		c.in_turn=was_turn
		c.dir=c.before
		c.pos=c.last
		c.speed=0.
		c.brake=true
		yields+=1
		return
	if not was_turn and c.in_turn:
		unlink(c)
		release(c)
		c.junction=int(edges[e+4])
		occupied.get_or_add(c.junction,[]).append(c)
		c.permit=false
		crossings+=1
		if turning:turns+=1
		if aspect==1:red_entries+=1
		if aspect==0 and edges[e+3]>=0:green_entries+=1
	elif was_turn and not c.in_turn:
		lanes.get_or_add(c.lane,[]).append(c)
		choose(c)
func tick():
	if not draining39.is_empty():collect39()
	rebuild_grid()
	elapsed+=STEP
	if lamps:lamps.sync(elapsed)
	if elapsed>=next_feed:
		next_feed=elapsed+1.35
		feed()
	for i in range(cars.size()-1,-1,-1):
		var c:=cars[i]
		if c.pos.distance_squared_to(focus)>350.*350. or (c.in_turn and edges[int(links[c.link])*12+8]<1.):
			release(c)
			if not c.in_turn:unlink(c)
			retired38.append(c)
			cars.remove_at(i)
		else:step_car(c)
func draw_cars(alpha:float):
	fleet.contact_center=origin
	fleet.begin()
	bridges.draw(fleet,origin,elapsed+remainder)
	for c:Car in cars:
		var p:=c.last.lerp(c.pos,alpha)
		var dir:=c.before.lerp(c.dir,alpha)
		fleet.put(Vector3(p.x,HEIGHT,p.y),Vector3(dir.x,0,dir.y),c.id,int(edges[c.lane+6]),false,c.brake)
	var start:=0
	for group:Vector4 in stall_groups:
		var end:=mini(start+STALL_BLOCK,display.size())
		if fleet.may_submit_stalls(group):
			for i in range(start,end):
				fleet.put(stall_positions[i],stall_axes[i],display[i],stall_zones[i],true,false)
		else:
			fleet.submitted+=end-start
		start=end
	fleet.finish()
func _process(dt:float):
	if not visual:return
	remainder+=minf(dt,.2)
	while remainder>=STEP:
		tick()
		remainder-=STEP
	draw_cars(remainder/STEP)

var curb_offsets:=PackedByteArray()
var offsets39:Dictionary[int,Vector2i]={}
func offset39(grid:PackedInt32Array,key:int)->int:
	var low:=0
	var high:=grid.size()/3
	while low<high:
		var mid:=(low+high)>>1
		if grid[3*mid]<key:low=mid+1
		else:high=mid
	return low*3+1 if low*3<grid.size() and grid[low*3]==key else 0
# One block per baked polyline. Neighboring route packets often include
# the same four outgoing junctions, so the final owner releases the block.
var curves39:Dictionary[int,PackedFloat32Array]={}
var owners39:Dictionary[int,int]={}
var lane_users39:Dictionary[int,int]={}
var tiles39:Dictionary={}
var draining39:Dictionary={}
func unload39(id):
	if not tiles39.has(id):return
	for k in tiles39[id][2]:
		published_cells38[k>>3]&=~(1<<(k&7))
	routes_changed=true
	draining39[id]=true
func collect39():
	if draining39.is_empty():return
	var pinned:Dictionary={}
	for car in cars:
		pinned[car.lane]=true
		pinned[int(links[car.link])*12]=true
	for id in draining39.keys():
		var tile=tiles39[id]
		var held:=false
		for lane in tile[1]:
			if lane_users39[lane]==1 and pinned.has(lane):
				held=true
				break
		if held:continue
		for lane in tile[1]:
			lane_users39[lane]-=1
			if lane_users39[lane]==0:
				lane_users39.erase(lane)
				edges[lane+8]=0.
		for start in tile[0]:
			owners39[start]-=1
			if owners39[start]==0:
				owners39.erase(start)
				curves39.erase(start)
		for i in range(0,tile[3].size(),3):
			var offset:int=tile[3][i+1]
			var count:int=tile[3][i+2]
			if tile[3][i]==0:free_stalls39(offset,count)
			else:
				for j in range(offset,offset+count,4):feeds.erase(j)
		for k in tile[2]:offsets39.erase(k)
		tiles39.erase(id)
		draining39.erase(id)
func mount(data,id):
	if tiles39.has(id):
		draining39.erase(id)
		for k in tiles39[id][2]:published_cells38[k>>3]|=1<<(k&7)
		routes_changed=true
		return
	var spans39:=PackedInt32Array()
	var starts:=PackedInt32Array()
	var lane_ids:=PackedInt32Array()
	var published:=PackedInt32Array()
	var raw=data.to_float32_array()
	var pos=0
	while pos<raw.size():
		var kind=data.decode_u32(pos*4)
		var off=data.decode_u32(pos*4+4)
		var n=data.decode_u32(pos*4+8)
		pos+=3
		if kind<2:
			spans39.append(kind)
			spans39.append(off)
			spans39.append(n)
		match kind:
			0:
				for i in range(0,n,6):
					var j:int=off+i
					var u:int=pos+i
					var shift:float=curb_offsets.decode_s8(j/6)*.01
					parked[j]=Vector4(raw[u]-raw[u+3]*shift,raw[u+1]+raw[u+2]*shift,raw[u+2],raw[u+3])
					zones39[j]=int(raw[u+4])
			1:
				for i in range(0,n,4):
					var u:int=pos+i
					feeds[off+i]=Vector4(raw[u],raw[u+1],raw[u+2],raw[u+3])
			2:
				lane_ids.append(off)
				lane_users39[off]=lane_users39.get(off,0)+1
				for i in n:edges[off+i]=raw[pos+i]
			3:
				for i in n:links[off+i]=raw[pos+i]
			4:
				starts.append(off)
				if not owners39.has(off):
					curves39[off]=raw.slice(pos,pos+n)
					owners39[off]=0
				owners39[off]+=1
			5:
				for i in n:
					var k=data.decode_u32((pos+i)*4)
					published.append(k)
					offsets39[k]=Vector2i(offset39(pgrid,k),offset39(fgrid,k))
					published_cells38[k>>3]|=1<<(k&7)
				routes_changed=true
		pos+=n
	tiles39[id]=[starts,lane_ids,published,spans39]
