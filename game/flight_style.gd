extends RefCounted

# Each row defines a trajectory, not a single frozen pose. Angles are
# pitch, bank and yaw in radians, followed by spine extension.
enum Path { FLOAT, CRUISE, RACE, SKIM, SINK, PLUNGE, PIKE, RISE, CLIMB,
	FLARE, BANK, CUT, SPIRAL, CHANDELLE, BRAKE, LIFT }
const NAMES := ["Float","Cruise","Race","Skim","Sink","Plunge","Pike","Rise","Climb",
	"Flare","Bank","Cut","Spiral","Chandelle","Brake","Lift"]
const BODY := [
	Vector4(.29,.15,-.12,.10), Vector4(-.09,.28,.18,-.09),
	Vector4(-.19,.17,.10,.14), Vector4(.16,.34,-.26,-.18),
	Vector4(-.25,.29,.21,-.09), Vector4(-.36,.14,-.12,-.21),
	Vector4(-.14,.42,.35,.16), Vector4(.22,.20,-.25,.15),
	Vector4(.32,.12,.14,-.16), Vector4(.46,.34,-.34,.19),
	Vector4(.08,.38,.28,-.14), Vector4(-.16,.68,.49,.11),
	Vector4(-.24,.53,.32,-.22), Vector4(.32,.54,.29,.13),
	Vector4(.48,-.24,-.36,-.22), Vector4(.33,.43,-.32,.18)
]
const DURATIONS := [2.65,2.36,1.66,1.46,1.85,1.32,1.56,1.84,1.73,.93,1.55,.94,1.28,1.39,1.12,1.04]
# Wing actions use upper-arm and forearm targets in the moving flight frame.
# Positive Y raises the elbow, positive Z reaches ahead of the chest.
const WINGS := [
	[Vector3(1,.22,.36),Vector3(1,-.16,.44),Vector3(.82,-.16,-.5),Vector3(.54,-.33,-.86)],
	[Vector3(.57,.14,-.89),Vector3(.37,-.13,-1),Vector3(.56,.13,-.89),Vector3(.37,-.13,-1)],
	[Vector3(.88,-.56,-.22),Vector3(.46,-.4,.77),Vector3(1,.52,.08),Vector3(.95,.32,-.26)],
	[Vector3(.59,.38,.82),Vector3(.21,.06,1),Vector3(.78,.16,-.63),Vector3(.81,-.37,-.41)],
	[Vector3(.98,.61,-.06),Vector3(.78,-.66,.29),Vector3(.98,.61,-.06),Vector3(.78,-.66,.29)],
	[Vector3(.64,-.1,-.83),Vector3(.36,-.78,-.34),Vector3(1,.02,.12),Vector3(1,.1,.24)],
	[Vector3(.74,.16,.7),Vector3(.62,-.16,.84),Vector3(.74,.16,.7),Vector3(.62,-.16,.84)],
	[Vector3(1,-.33,-.14),Vector3(.88,-.32,-.48),Vector3(1,-.33,-.14),Vector3(.88,-.32,-.48)]
]
# Leg keys specify knee drive, lateral clearance, shin curl and hip sweep.
const LEGS := [
	[Vector4(.08,.08,.06,0),Vector4(.08,.08,.06,0)],
	[Vector4(.84,.43,1.08,.28),Vector4(.08,.14,.12,0)],
	[Vector4(.43,.25,1.14,.07),Vector4(.43,.25,1.14,.07)],
	[Vector4(.24,.61,.38,.04),Vector4(.13,.36,.12,0)],
	[Vector4(.12,.16,.15,0),Vector4(.9,.31,.96,.39)],
	[Vector4(.27,.12,.48,-.2),Vector4(.56,.24,.81,.15)]
]
# Choose compatible sets per trajectory. Each bank has five arm sequences
# and four leg sequences. Rotation visits all pairs before repeating.
const ARM_SET := [
	[4,0,7,2,6],[0,7,3,1,4],[1,5,3,7,0],[2,5,0,3,7],
	[7,0,4,5,2],[1,6,3,5,7],[1,5,3,0,6],[6,4,0,3,7],
	[4,6,3,0,2],[4,7,2,0,6],[2,5,0,3,4],[5,2,1,3,0],
	[5,1,2,3,7],[2,3,0,6,4],[4,6,7,2,0],[6,4,3,2,0]]
const LEG_SET := [
	[2,1,3,4],[0,1,5,4],[0,5,1,4],[1,3,4,5],
	[3,5,1,2],[0,3,5,4],[0,1,4,5],[1,4,2,3],
	[2,1,4,5],[3,2,4,1],[1,5,4,3],[1,4,5,0],
	[0,4,1,5],[1,4,3,2],[2,3,1,4],[3,1,4,2]]
var visits := PackedInt32Array()
var path := -1
var elapsed := 0.
var duration := 1.
var sign_side := 1.
var arm := 0
var leg := 0
var body := Vector4.ZERO
var upper := [Vector3.ZERO,Vector3.ZERO]
var fore := [Vector3.ZERO,Vector3.ZERO]
var thigh := [Vector3.ZERO,Vector3.ZERO]
var shin := [Vector3.ZERO,Vector3.ZERO]
var arms := 0.
var legs := 0.
var previous_bank := 0.
var cut_time := 0.

func _init():
	visits.resize(NAMES.size())

func clear():
	path=-1
	body=Vector4.ZERO
	arms=0.
	legs=0.
	previous_bank=0.
	cut_time=0.

func choose(p,w,turn:float)->int:
	var v:Vector3=p.velocity
	var pace:=v.length()
	var steer:=absf(turn)
	if w.thermal>.15:return Path.LIFT
	if w.pullout>.19:return Path.FLARE
	if p._floor_distance<4. and pace>18.:return Path.SKIM
	if steer>.22:
		if w.pitch_pose<-.27:return Path.SPIRAL
		if w.pitch_pose>.26:return Path.CHANDELLE
		if cut_time>0. or steer>.72:return Path.CUT
		return Path.BANK
	if w.pitch_pose<-.68:return Path.PIKE
	if w.pitch_pose<-.28:return Path.PLUNGE
	if w.pitch_pose>.54:return Path.CLIMB
	if w.pitch_pose>.14 or v.y>5.:return Path.RISE
	if v.y < -12.:return Path.SINK
	if pace>48.:return Path.RACE
	if pace<24.:return Path.FLOAT
	return Path.CRUISE

func begin(next:int,turn:float,pace:float):
	path=next
	elapsed=0.
	var n:=visits[path]
	visits[path]=(n+1)%20
	arm=ARM_SET[path][n%5]
	leg=LEG_SET[path][n%4]
	sign_side=signf(turn) if absf(turn)>.18 else (1. if n%2==0 else -1.)
	duration=DURATIONS[path]*lerpf(1.16,.81,smoothstep(14.,74.,pace))

func advance(p,w,dt:float,turn:float,brake:bool):
	if absf(turn)>.34 and turn*previous_bank<-.08:cut_time=.52
	cut_time=maxf(0.,cut_time-dt)
	if absf(turn)>.32:previous_bank=turn
	elif absf(w.bank)<.1:previous_bank=0.
	var next:=Path.BRAKE if brake else choose(p,w,turn)
	if path<0 or elapsed>=duration or (elapsed>.18 and (next!=path or (absf(turn)>.3 and turn*sign_side<0.))):
		begin(next,turn,p.velocity.length())
	sample(dt)

func sample(dt:float):
	elapsed+=dt
	var t:=clampf(elapsed/duration,0.,1.)
	# Preload in the opposite direction, press into the turn and release.
	var press:=smoothstep(.04,.36,t)*(1.-smoothstep(.62,1.,t))
	var counter:=sin(PI*smoothstep(0.,.23,t))
	var settle:=sin(PI*smoothstep(.63,1.,t))
	var target:Vector4=BODY[path]
	target*=Vector4(press-.24*counter,sign_side*(press-.26*settle),sign_side*(press-.36*counter),press-.38*settle)
	var follow:=1.-exp(-dt*13.)
	body=body.lerp(target,follow)
	var load:=smoothstep(.025,.29,t)*(1.-smoothstep(.7,1.,t))
	var drive:=smoothstep(.12,.49,t)*(1.-smoothstep(.76,1.,t))
	arms=lerpf(arms,load*.86,follow)
	legs=lerpf(legs,drive*.91,follow)
	for i in 2:
		var lead:bool=(i==1)==(sign_side>0.)
		var j:=0 if lead else 2
		var row:Array=WINGS[arm]
		var k:Vector4=LEGS[leg][0 if lead else 1]
		var lag:=sin(PI*smoothstep(.04 if lead else .17,.86,t))
		var a:Vector3=row[j]
		var b:Vector3=row[j+1]
		a.y+=.26*(lag-counter)
		b.z+=.35*(settle-lag)
		upper[i]=upper[i].lerp(a,follow)
		fore[i]=fore[i].lerp(b,follow)
		thigh[i]=thigh[i].lerp(Vector3(k.y,-k.x,-1.+k.w+k.x*.57*lag),follow)
		shin[i]=shin[i].lerp(Vector3(.09,k.z*(.7+.4*lag),-1.+k.z*.68),follow)

func world(v:Vector3,out:Vector3,top:Vector3,nose:Vector3)->Vector3:
	return out*v.x+top*v.y+nose*v.z
