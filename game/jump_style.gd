extends RefCounted

enum Take { VERTICAL, STRIDE, SIDE, EDGE, BOUND, BACK }
var take:=Take.VERTICAL
var side:=1.
var age:=1.
var length:=.52
var energy:=0.

func start(velocity:Vector3, wish:Vector3, look:Vector3, ledge:bool, charge:float):
	age=0.
	var speed:=velocity.slide(Vector3.UP).length()
	var lateral:=wish.dot(look.cross(Vector3.UP))
	side=signf(lateral) if absf(lateral)>.18 else -side
	energy=smoothstep(2.,15.,speed)
	if wish.dot(look)<-.5:take=Take.BACK
	elif absf(lateral)>.55:take=Take.SIDE
	elif ledge:take=Take.EDGE
	elif speed>9. or charge>.24:take=Take.BOUND
	elif speed>3.:take=Take.STRIDE
	else:take=Take.VERTICAL
	length=.49+.10*energy

func shape(h):
	var t:=age/length
	var drive:=sin(PI*smoothstep(0.,.79,t))
	var hang:=sin(PI*smoothstep(.24,1.,t))
	var lean:float=[.06,.28,.16,.55,.38,-.26][take]
	var twist:float=[.13,.26,.58,.22,.34,.42][take]
	var local:Basis=h.rig.global_basis.inverse().orthonormalized()
	var up:=local*Vector3.UP
	var right:Vector3=h.limb_direction(h.right_upper,h.left_upper).slide(up).normalized()
	var nose:=right.cross(up)
	h.rotate_joint(h.hips,right,lean*(drive+.43*hang))
	h.rotate_joint(h.bone("Spine"),up,side*twist*(drive-.46*hang))
	for i in 2:
		var left:=i==0
		var out:=right if left else -right
		var lead:bool=left==(side<0.)
		var push:=1. if lead else -1.
		var reach:=nose*.68-up*.52 if lead else -nose*.77-up*.24
		var knee:=.68 if not lead else .18
		match take:
			Take.VERTICAL:
				reach=up+nose*.38
				knee=.39
			Take.STRIDE:
				reach=nose*push+up*(.34 if lead else -.53)
			Take.SIDE:
				reach=out+up*push*.68
				knee=.85 if lead else .24
			Take.EDGE:
				reach=nose*.78+out*.55
				knee=.16
			Take.BOUND:
				reach=up*.8+nose if lead else -nose
				knee=.95 if not lead else .12
			Take.BACK:
				reach=out*.58+up*.86
				knee=.63
		var arm:=reach.lerp(out-nose*.45,hang)
		h._zip_arm(left,arm,arm+up*.36+nose*.34,.67*drive+.27*hang)
		var thigh:=nose*(knee*1.65-.38)-up*(1.-knee)+out*(.14+.19*hang)
		h.aim_leg(left,thigh,-nose*(.33+knee)-up*.65,.68*drive+.21*hang)
