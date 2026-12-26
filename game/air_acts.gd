extends RefCounted
## Retarget the resident Mixamo takes to contacts in the performer's chest
## frame. No world-space history, gravity integration or camera writes here.
const Gear = preload("res://air_gear.gd")
enum {SELFIE=15, HOMEWORK, GAMING, COMIC, MUSIC, BASKET, JUGGLE, NAP, LENS, SKETCH}
const IDS = [SELFIE, HOMEWORK, GAMING, COMIC, MUSIC, BASKET, JUGGLE, NAP, LENS, SKETCH]
const DIRECT = "soccer_game_pack_goalkeeper_directing_2_c413c44c"
const HOLD = "farming_pack_holding_idle_2d0df63b"
const CATCH = "soccer_game_pack_goalkeeper_catch_0886f0c7"
const MOVES = [
	["The selfie",DIRECT,.32,.64,1.68],
	["Homework",HOLD,.12,.88,1.45],
	["Gaming",CATCH,.628,.931,1.43],
	["Comic book",HOLD,.12,.88,1.61],
	["Headphones",CATCH,.628,.931,1.54],
	["Basketball","football_catch",.323,.467,1.55],
	["Juggling",CATCH,.628,.931,1.52],
	["The nap",DIRECT,.32,.64,1.78],
	["The photographer",CATCH,.628,.931,1.58],
	["The mixtape",HOLD,.12,.88,1.45],
]
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
var h
var rig: Skeleton3D
var root: Node3D
var mode: int
var pieces: Dictionary
var frame: Transform3D
var to_rig: Basis
var head: int
var hands := []
var lengths := []
var t: float
var weight: float
var eye_level: Vector3
var effects := true
var strokes: PackedVector3Array
var ink: MultiMesh
var written: PackedInt32Array
func setup(hero,prop: Node3D,index: int):
	h = hero
	rig = h.rig
	head = h.bone("Head")
	root = prop
	mode = index
	var gear := Gear.new(prop)
	match mode:
		SELFIE: gear.phone()
		HOMEWORK,SKETCH:
			strokes = gear.notebook(mode==SKETCH)
			ink = gear.parts.ink.get_child(0).multimesh
			var count := 0
			for i in strokes.size():
				if i and maxf(strokes[i-1].y,strokes[i].y)<.022: count += 1
				written.append(count)
		GAMING: gear.console()
		COMIC: gear.comic(h.index)
		MUSIC: gear.headphones()
		BASKET: gear.basketball()
		JUGGLE: gear.plushies()
		LENS: gear.camera()
	gear.flush()
	pieces = gear.parts
	for prefix in ["RightHand","LeftHand"]:
		var fingers := []
		for digit in ["Index","Middle","Ring","Pinky","Thumb"]:
			var chain := PackedInt32Array()
			for j in range(1,5):
				var id: int = h.bone(prefix+digit+str(j))
				if id >= 0: chain.append(id)
			fingers.append(chain)
		hands.append(fingers)
		var length := .102
		if fingers[1].size():
			length = rig.get_bone_global_rest(h.bone(prefix)).origin.distance_to(rig.get_bone_global_rest(fingers[1][0]).origin)
		lengths.append(clampf(length,.072,.125))

func attitude(time: float) -> Basis:
	var yaw := -.23+.06*sin(time*2.1)
	var roll := .09*sin(time*1.7)
	var pitch := .08
	match mode:
		NAP:
			roll = -.92+.06*sin(time*1.46)
			pitch = -.35
		SELFIE: yaw = .17*sin(time*3.1)
		MUSIC: roll = .19*sin(time*6.1)
		LENS: yaw = -.29+.23*sin(time*3.)
		BASKET,JUGGLE: yaw *= .4
		HOMEWORK: yaw = .38
		SKETCH: yaw = .04
	return Basis(Z,roll)*Basis(Y,yaw)*Basis(X,pitch)

func local(id: int) -> Vector3:
	return frame.inverse()*rig.to_global(rig.get_bone_global_pose(id).origin)

func place(key: String,pos: Vector3,rot := Basis.IDENTITY,size := 1.):
	var node: Node3D = pieces[key]
	node.visible = size>.002
	if node.visible: node.transform = Transform3D(rot*size,pos)

func look(target: Vector3,strength := .63,tilt := 0.):
	var facing := (rig.get_bone_global_pose(head).basis*rig.get_bone_global_rest(head).basis.inverse()).z
	h.aim_joint(head,facing,to_rig*(target-eye_level),strength*weight)
	if tilt: h.rotate_joint(head,to_rig.z,tilt*weight)

# Aim the middle knuckle, then roll the palm using the actual index/pinky
# span. A curl of zero extends a finger, one wraps it over a handle.
func palm(side: int,pad: Vector3,along: Vector3,normal: Vector3,curl := .43,pole := Vector3.ZERO):
	var left := side>0
	var d := along.normalized()
	var n := normal.slide(d).normalized()
	var wrist: int = h.left_hand if left else h.right_hand
	var dst := pad-d*float(lengths[int(left)])
	if pole == Vector3.ZERO: pole = Vector3(side,-.98,-.32)
	h.align_grip(left,frame*dst,.5,weight/.95,true,to_rig*pole)
	var fingers: Array = hands[int(left)]
	if fingers[1].is_empty(): return
	h.aim_joint(wrist,h.limb_direction(wrist,fingers[1][0]),to_rig*d,weight)
	if not fingers[0].is_empty() and not fingers[3].is_empty():
		var axis: Vector3 = h.limb_direction(wrist,fingers[1][0])
		var span: Vector3 = h.limb_direction(fingers[3][0],fingers[0][0]).slide(axis)
		var across := n.cross(d)*side
		h.rotate_joint(wrist,axis,span.signed_angle_to((to_rig*across).slide(axis),axis)*weight)
		finger(side,4,d-.7*across,n,.34)
	for i in 4: finger(side,i,d,n,curl)

func finger(side: int,i: int,d: Vector3,n: Vector3,bend: float) -> Vector3:
	var ids: PackedInt32Array = hands[int(side>0)][i]
	if ids.is_empty(): return local(h.left_hand if side>0 else h.right_hand)
	var along := d.normalized()
	var normal := n.slide(along).normalized()
	for j in range(ids.size()-1):
		var a := bend*(.62+j*.94)
		h.aim_joint(ids[j],h.limb_direction(ids[j],ids[j+1]),to_rig*(along*cos(a)+normal*sin(a)),weight)
	return local(ids[-1])

func rest(side: int):
	palm(side,Vector3(side*(.43+.052*cos(t*2.7)),-.27+.06*sin(t*2.4),.08),Vector3(.45*side,-1,.3),-Z,.18)

func animate(time: float,u: float,out: float,facing: Basis,chest: Vector3,eye: Camera3D):
	t = maxf(0.,time-.37)
	weight = smoothstep(.105,.256,u)*(1.-out)
	frame = Transform3D(facing,chest)
	to_rig = rig.global_basis.inverse()*facing
	eye_level = local(head)+Y*.085
	var show := smoothstep(.152,.26,u)*(1.-smoothstep(.015,.66,out))
	root.visible = show>.002
	if root.visible: root.global_transform = Transform3D(facing*show,chest)
	if weight < .002: return
	var view := rig.global_basis.inverse()*eye.global_basis
	if mode == NAP:
		for s in [-1,1]:
			h.aim_leg(s>0, to_rig*Vector3(.13*s,-.87,.44+.18*s),to_rig*Vector3(-.47*s,-.87,-.18*s),weight)
	else:
		var rock := .1*sin(t*2.6+mode)
		var relaxed := mode in [SELFIE,BASKET,JUGGLE,LENS,MUSIC]
		for s in [-1,1]:
			var bias := 1. if mode%2==0 else -1.
			var thigh := Vector3(s*.36-.30*bias,.18*s*bias+rock,.85)
			var shin := Vector3(-s*.61,-.78,-.18+.24*s*bias+rock)
			if relaxed:
				thigh = Vector3(s*.38,-.48-.37*s*bias+rock,.53-.26*s*bias)
				shin = Vector3(-.19*bias,-.5-.31*s*bias+rock,-.54)
			h.aim_leg(s>0,view*thigh,view*shin,weight*.94)
			var prefix := "Left" if s>0 else "Right"
			var ankle: int = h.bone(prefix+"Foot")
			h.aim_joint(ankle,h.limb_direction(ankle,h.bone(prefix+"ToeBase")),view*Vector3(-.28*s,-.94,.16),weight*.83)
	match mode:
		SELFIE: selfie()
		HOMEWORK,SKETCH: write()
		GAMING: gaming()
		COMIC: read()
		MUSIC: music()
		BASKET: basketball()
		JUGGLE: juggle()
		NAP: nap()
		LENS: shoot()

func shutter(p: Vector3,phase: float):
	var brightness := smoothstep(-.045,0.,phase)*(1.-smoothstep(0.,.14,phase))
	place("flash",p,Basis(Z,t*3.),brightness if effects else 0.)

func selfie():
	var phase := fmod(t,2.16)
	var up := smoothstep(.13,.58,phase)*(1.-smoothstep(1.48,2.13,phase))
	var phone := Vector3(.26+.11*up,.04+.29*up,.34+.078*up)
	var rot := Basis(Y,.52)*Basis(X,-.34*up)*Basis(Z,-.15)
	palm(1,phone+rot*Vector3(.044,-.025,.005),rot*(Y*.6-X*.54+Z),rot*(-X),.49)
	# The thumb sits on the screen side, clear of the camera housing.
	finger(1,4,rot*(-.34*X+.84*Y+.37*Z),rot*Z,.075)
	place("phone",phone,rot)
	var v := Vector3(-.28,.025+.175*up,.22+.082*up)
	# Spread from the measured knuckle order. The index is on the thumb
	# side of the palm, even when the suit is mirrored in camera space.
	var along := (Y-X*.19).normalized()
	palm(-1,v,along,Z,1.)
	var digits: Array = hands[0]
	if not digits[0].is_empty() and not digits[1].is_empty():
		var span := (local(digits[0][0])-local(digits[1][0])).slide(along).normalized()
		finger(-1,0,along+span*.31*up,Z,.88-.85*up)
		finger(-1,1,along-span*.29*up,Z,.92-.88*up)
		finger(-1,2,along-span*.09,Z,1.16)
		finger(-1,3,along+span*.07,Z,1.21)
		finger(-1,4,along*.84-span*.56+Z*1.48,-Z,.25)
	look(phone,.86,-.21*up)
	shutter(phone+rot*Vector3(-.022,.055,.024),phase-1.08)

func write():
	var cursor := fmod(t*(41. if mode==HOMEWORK else 30.),strokes.size()+12.)
	var reveal := 0.
	var page_scale := 1.
	if mode==SKETCH:
		var cycle := fmod(t,4.7)
		reveal = smoothstep(1.55,2.05,cycle)-smoothstep(4.12,4.65,cycle)
		cursor = minf(cycle/1.62,1.)*(strokes.size()-1)
		page_scale = 1.26+.27*reveal
	var j := mini(floori(cursor),strokes.size()-1)
	var turn := smoothstep(strokes.size()+3.,strokes.size()+12.,cursor)
	var center := Vector3(.02,-.122+.012*sin(4*t),.33)
	var rot := Basis(Z,-.13)*Basis(X,.62+.13*sin(3*t))*Basis(Y,-.24)
	if mode==SKETCH:
		center = Vector3(.041,-.107+.055*reveal,.369+.065*reveal)
		rot = Basis(Z,-.06+.035*sin(3*t))*Basis(X,1.01+.51*reveal)
		turn = smoothstep(4.14,4.7,fmod(t,4.7))
	place("book",center,rot,page_scale)
	place("ink",center,rot,page_scale)
	ink.visible_instance_count = written[j]
	palm(1,center+rot*Vector3(.086,-.036,.01)*page_scale,rot*(-X+.33*Z),rot*Y,.18)
	var point := strokes[j].lerp(strokes[mini(j+1,strokes.size()-1)],cursor-floorf(cursor))
	point = point.lerp(strokes[0],turn)+Y*.08*sin(turn*PI)
	var tip := (center+rot*point*page_scale).lerp(Vector3(-.275,-.085+.044*sin(t*4.),.315),reveal)
	var dir := Vector3(-.64+.12*sin(t*26.),1,-.31).normalized()
	var contact := tip+dir*.048
	place("pen",tip,Basis(Quaternion(Y,dir)))
	palm(-1,contact+Vector3(-.036,.022,.028),X-Y*.31+Z*.25,-Y,.86)
	pinch(0,contact+Z*.009)
	pinch(4,contact-Z*.009)
	look(tip.lerp(eye_level+Z,reveal),.72,.11*sin(t*4.))

func pinch(digit: int,contact: Vector3):
	var chain: PackedInt32Array = hands[0][digit]
	for j in range(chain.size()-1):
		var via := contact+Y*(.017 if digit==0 else 0.)*(1.-j*.5)
		h.aim_joint(chain[j],h.limb_direction(chain[j],chain[j+1]),to_rig*(via-local(chain[j])),weight)

func gaming():
	var steer := .55*sin(t*4.4)+.22*sin(t*7.)
	var c := Vector3(.084*steer,.004+.041*sin(t*5),.348)
	var rot := Basis(Z,steer)*Basis(X,.38)*Basis(Y,.17*sin(t*4.))
	place("pad",c,rot)
	for s in [-1,1]:
		palm(s,c+rot*Vector3(.116*s,-.007,.012),rot*Vector3(-.52*s,.49,.88),rot*(-X*s),.69)
		finger(s,4,rot*Vector3(-.7*s,.75+.29*sin(t*27+s),-.26),rot*Z,.27)
	look(c,.62,.35*steer)

func read():
	var phase := fmod(t,1.54)
	var turn := smoothstep(.64,1.31,phase)
	var sweep := sin(PI*turn)
	var c := Vector3(.023*sin(t*3),-.019,.353)
	var rot := Basis(X,.37)*Basis(Y,.12*sin(t*2))
	place("book",c,rot)
	place("leaf",c-rot.z*.008+rot.y*.076*sweep,rot*Basis(X,-.43*sweep)*Basis(Y,turn*PI))
	palm(-1,c+rot*Vector3(-.146,-.03,.025),rot*(X+Z+.41*Y),rot*X,.52)
	var page := Vector3(.139*cos(PI*turn),-.037+.154*sweep,-.134*sweep)
	page = page.lerp(Vector3(.14,-.037,0),smoothstep(1.27,1.54,phase))
	palm(1,c+rot*page,rot*(-X+Z+Y*.36),rot*(-X),.5)
	look(c+rot.x*(.075*sin(4*t)),.73)

func music():
	var equip := smoothstep(.09,.72,t)
	var beat := sin((t-.72)*TAU/.525)*equip
	var sway := sin(t*PI/.525)*equip
	look(Vector3(.22*sway,.16+.13*beat,.57),.88,.21*sway)
	var skull := frame.basis.inverse()*rig.global_basis*rig.get_bone_global_pose(head).basis*rig.get_bone_global_rest(head).basis.inverse()
	var rot := skull.orthonormalized()
	var c := local(head)+rot*Vector3(0,.055,.017)+Vector3(0,.205*sin(equip*PI),.32*(1.-equip))
	place("phones",c,rot)
	for s in [-1,1]:
		var loose := smoothstep(.72,1.06,t)*smoothstep(-.22,.93,sin(t*3.1+s))
		var target: Vector3 = c+rot.x*.15*s+rot.z*.022
		palm(s,target.lerp(Vector3(.412*s,.106+.078*beat,.21),loose),Y-.27*Z+X*.17*s,-X*s,.28+.66*loose,Vector3(s,-.87,.1))

func basketball():
	var beat := t/1.59
	var phase := fmod(beat,1.)
	var side := 1 if floori(beat)%2 else -1
	var hop := smoothstep(.27,.45,phase)
	var pass_ball := clampf((phase-.67)/.33,0.,1.)
	var tips := []
	for s in [-1,1]:
		var current: bool = s==side
		var reach := smoothstep(0.,.23,phase)*(1.-smoothstep(.45,.94,phase))
		var height := .015+.042*cos(t*5.5)-(.0 if current else .22*reach)
		palm(s,Vector3(.315*s,height,.31),Y+Z*.58,-X*s,.81)
		var swap := hop if current else (1.-smoothstep(.0,.18,phase))
		var a := finger(s,0,Y+.085*Z,-X*s,.67*swap)
		var b := finger(s,1,Y+.085*Z,-X*s,.67*(1.-swap))
		tips.append(a.lerp(b,swap))
	var ball: Vector3 = tips[int(side>0)].lerp(tips[int(side<0)],pass_ball)
	ball += Y*(.119+.093*sin(PI*hop)+.272*4.*pass_ball*(1.-pass_ball))
	place("ball",ball,Basis(Z,.16*sin(t*5.))*Basis(Y,t*12.)*Basis(X,.5))
	look(ball,.78)

func juggle():
	# The three trajectories share one clock. Each catch has a short dwell
	# as the hand scoops from outside to inside before the next toss.
	var beat := t/.325
	var pads := []
	for s in [-1,1]:
		var p := fposmod(beat+(1 if s>0 else 0),2.)
		var scoop := smoothstep(.0,.46,p)-smoothstep(.46,1.79,p)
		var dest := Vector3(s*(.329-.179*scoop),-.087-.082*sin(minf(p/.46,1.)*PI)+.038*sin(PI*p),.337)
		palm(s,dest,Vector3(-.55*s,.03,1),Y,.46)
		pads.append(dest+.065*Y)
	for i in 3:
		var clock := beat+i
		var phase := fmod(clock,3.)
		var from := posmod(roundi(beat-phase),2)
		var f := clampf((phase-.46)/2.54,0.,1.)
		var sign_x := 1. if from else -1.
		var pos: Vector3 = pads[from]
		if phase>.46:
			pos = Vector3(lerpf(.15,-.329,f)*sign_x,lerpf(.016,-.022,f)+2.12*f*(1.-f),.337+.072*sin(TAU*f)*sign_x)
		place("toy"+str(i),pos,Basis(Z,sign_x*TAU*f)*Basis(Y,sin(i+t*5.)*.28))
	look(Vector3(.145*sin(beat*PI),.265,.34),.47)

func nap():
	for s in [-1,1]:
		palm(s,eye_level+Vector3(s*.062,-.016,-.113),Vector3(-s,.56,-.73),Z,.21,Vector3(s,.35,-.1))
	look(eye_level+Vector3(-.17,.21+.056*sin(t*2.4),.7),.73,.14)

func shoot():
	var phase := fmod(t,1.85)
	var focus := smoothstep(.05,.52,phase)-smoothstep(1.3,1.82,phase)
	var rot := Basis(Y,.22*sin(t*3.4))*Basis(X,.82-.45*focus+.059*sin(4.*t))
	var pos := eye_level+Vector3(-.032,-.265+.224*focus,.318-.15*focus)
	place("dslr",pos,rot)
	palm(-1,pos+rot*Vector3(-.088,.003,.022),rot*(Z+X*.35),rot.x,.67)
	finger(-1,0,rot*(Z+.33*X+.41*Y),-rot.y,.41+.2*focus)
	palm(1,pos+rot*Vector3(.025,-.071,.1),rot*(-X+.45*Z),rot.y,.58)
	look(pos+rot.z*(.12+focus),.9)
	shutter(pos+rot*Vector3(.0,.056,.047),phase-.91)
