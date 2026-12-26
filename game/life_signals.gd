extends RefCounted
# The road graph and the visible lenses use the same clock. Four time offsets
# stagger adjacent corridors. Each direction gets 15 s green, 3 amber, 2 clear.
static func aspect(group:int,seconds:float)->int:
	if group<0:return 0
	var t:=fposmod(seconds+float(group>>1)*9.+float(group&1)*20.,40.)
	return 0 if t<15. else (2 if t<18. else 1)
