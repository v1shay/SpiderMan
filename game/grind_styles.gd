extends RefCounted

# The frame and origin undo the harbor transform in tools/plan_city_grade.py.
# Boundary lines inherit one finish for the entire span, including its collars.
enum { TELEPHONE, CHROME, DECO, TRAM, CANAL, MARQUEE, THEATRE, GANTRY, CONDUIT, VIADUCT, KITES, SKY }
const NAMES = ["Telephone", "Brushed steel", "Deco lamps", "Copper trolley", "Patina suspension",
	"Neon express", "Theatre lights", "Dock gantry", "Conduit", "Painted viaduct", "Festival", "Skybridge"]
const UP = Vector3.UP
const GOLD = Color("eba557")
const BRONZE = Color("8b4930")
const GREEN = Color("286659")
const STEEL = Color("8eabba")
const NIGHT = Color("192339")
const MILK = Color("ffdda4")
const NEON = [Color("ff3687"),Color("27f5ff"),Color("b3ff37"),Color("b080ff")]
const LACQUER = [Color("ffc234"),Color("25cbbe"),Color("fb633a"),Color("bfe149")]

static func design(row:Array)->int:
	var line:PackedVector3Array=row[0]
	var p:=line[line.size()/2]
	var u:=.508016*p.x+.861348*p.z-198.
	var v:=.861348*p.x-.508016*p.z-271.2
	var kind:int=row[1]
	var style:int=row[2]
	if maxf(absf(u),absf(v))<640.:
		if kind==0:return TELEPHONE if style!=1 else CHROME
		if kind==1:return DECO if p.x<120. else TRAM
		if p.y>47.:return SKY
		return [CHROME,CANAL,VIADUCT,SKY][style]
	if absf(u)>absf(v):
		if u>0.:return THEATRE if kind==1 else MARQUEE
		if kind==0:return TELEPHONE
		if kind==1:return DECO
		return TRAM if style%2 else CANAL
	if v<0.:return GANTRY if kind==2 or style%2 else CONDUIT
	return KITES if kind==1 else VIADUCT

static func enamel(d:int,s:int)->Color:
	match d:
		CHROME:return Color("aabac5")
		SKY:return Color("e4eef2")
		DECO,TRAM:return GOLD
		CANAL:return Color("49b395")
		MARQUEE,THEATRE:return NEON[s]
		GANTRY:return Color("ef8b1e")
		CONDUIT:return Color("97a1ab")
		_:return LACQUER[s]

# All detailing is suspended beneath the common polished contact surface.
static func bay(net,d:int,j:int,n:int,a:Vector3,b:Vector3,side:Vector3,paint:Color):
	var dir:=(b-a).normalized()
	var c:=(a+b)*.5
	match d:
		CHROME:
			# Parallel brushed bar, linked with cast U clips.
			net.beam(a-UP*.155,b-UP*.155,.047,STEEL,.59)
			if j%2==0:
				net.beam(c,c-UP*.16,.042,NIGHT)
				net.beam(c-UP*.1-dir*.09,c-UP*.1+dir*.09,.034,STEEL)
		SKY,CANAL:
			var rise:=.81 if d==CANAL else .41
			var low_a:=a-UP*(.13+rise*sin(PI*j/n))
			var low_b:=b-UP*(.13+rise*sin(PI*(j+1)/n))
			net.beam(low_a,low_b,.039,GREEN if d==CANAL else STEEL)
			net.beam(a,low_a,.021,GOLD if d==CANAL else NIGHT)
			if d==SKY and j%3==1:net.beam(low_a,low_b,.044,Color("68dcff"),.68)
		TRAM:
			# Dropped messenger and a twin copper collector.
			for sign_dir:float in [-1.,1.]:
				var delta:=side*sign_dir*.125-UP*.21
				net.beam(a+delta,b+delta,.025,BRONZE)
				if j%2==1:net.beam(c,c+delta,.022,GOLD)
		MARQUEE:
			net.beam(a-UP*.113,b-UP*.113,.062,NIGHT)
			for sign_dir:float in [-1.,1.]:
				var delta:=side*sign_dir*.064-UP*.109
				net.beam(a+delta+dir*.033,b+delta-dir*.033,.025,paint,.86)
			if j%3==1:
				net.beam(c-UP*.12,c-UP*.35,.029,NIGHT)
				net.beam(c-UP*.35-dir*.23,c-UP*.22,.025,paint,.77)
				net.beam(c-UP*.35-dir*.23,c-UP*.48,.025,paint,.77)
		GANTRY:
			var bottom:=UP*.34
			net.beam(a-bottom,b-bottom,.05,NIGHT)
			net.beam(a,c-bottom,.032,STEEL)
			net.beam(c-bottom,b,.032,STEEL)
			if j%3==0:
				for offset:float in [-.18,0.,.18]:
					net.beam(c-bottom+dir*(offset-.048),c-bottom+dir*(offset+.048),.056,paint)
		CONDUIT:
			net.beam(a-UP*.156,b-UP*.156,.084,Color("485464"))
			if j%3==0:
				net.beam(c-UP*.16-dir*.105,c-UP*.16+dir*.105,.115,NIGHT)
				net.beam(c-UP*.16-dir*.033,c-UP*.16+dir*.033,.119,Color("ff782a"),.74)
		VIADUCT:
			var low_a:=a-UP*(.16+.36*absf(sin(PI*j/4.)))
			var low_b:=b-UP*(.16+.36*absf(sin(PI*(j+1)/4.)))
			net.beam(low_a,low_b,.049,paint)
			net.beam(a,low_a,.028,NIGHT)
			if j%4==2:net.beam(low_a,low_a-UP*.076,.083,MILK,.72)
		DECO:
			if j%3!=1:return
			net.beam(c,c-UP*.22,.025,NIGHT)
			net.beam(c-UP*.20,c-UP*.25,.16,BRONZE)
			net.beam(c-UP*.25,c-UP*.51,.093,MILK,.74)
			net.beam(c-UP*.51,c-UP*.56,.118,GOLD)
			net.beam(c-UP*.54,c-UP*.65,.031,NIGHT)
			for k:float in [-.10,.10]:
				net.beam(c-UP*.25+dir*k,c-UP*.54+dir*k,.014,NIGHT)
		THEATRE:
			for t:float in [.18,.5,.82]:
				var at:=a.lerp(b,t)
				net.beam(at,at-UP*.13,.032,NIGHT)
				net.beam(at-UP*.12,at-UP*.22,.065,MILK if t==.5 else paint,.75)
		KITES:
			var tint:Color=LACQUER[j%4]
			var point:=c-UP*(.46 if j%2 else .62)
			for s:float in [-1.,1.]:
				var wing:Vector3=(point+c)*.5+dir*.156*s
				net.beam(c,wing,.021,tint)
				net.beam(wing,point,.021,tint,.72)
			net.beam(point,point-UP*.1,.022,GOLD)
