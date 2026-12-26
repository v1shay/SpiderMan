extends RefCounted
## An additive presentation layer. Never writes to the capsule, velocity,
## camera or swing solver. Each row is a normalized range of a catalog take.
# Source intervals exclude loading steps, plants and landing recoveries.
const CARRY = "high_running_jump"
const Acts = preload("res://air_acts.gd")
const MOVES = [
	["One handed", "football_catch", 0.323, 0.467, 1.42],
	["Speed solver", "soccer_game_pack_goalkeeper_catch_0886f0c7", 0.628, 0.931, 1.78],
	["High roller", "mixamo_swing_to_land_high_leg_0c564856", 0.175, 0.618, 1.22],
	["Corkscrew", "mixamo_corkscrew_evade_5b6c469b", 0.31, 0.578, 1.19],
	["Slipstream", "mixamo_aerial_evade_7d00f87d", 0.497, 0.608, 1.14],
	["Swan dive", "mixamo_run_to_dive_5150b3e1", 0.462, 0.876, 1.1],
	["Inversion", "mixamo_swing_to_land_backflip_d0d498d3", 0.281, 0.615, 1.18],
	["Pike", "individual_clips_front_flip_232e1b7b", 0.325, 0.785, 1.12],
	["Hurricane", "mixamo_hurricane_kick", 0.224, 0.826, 1.22],
	["Twist", "individual_clips_front_twist_flip_191f8a08", 0.255, 0.589, 1.05],
	["Scissors", "soccer_game_pack_scissor_kick_72b7b7f3", 0.21, 0.365, 1.03],
	["Sidewinder", "cmu_side_flip_90_08", 0.568, 0.697, 1.11],
	["Rising fist", "free_test_pack_back_flip_to_uppercut_2a090d1b", 0.263, 0.352, 1.08],
	["Back tuck", "mixamo_standing_backflip_4826c1d2", 0.323, 0.584, 1.01],
	["Quick reply", "farming_pack_holding_idle_2d0df63b", 0.12, 0.88, 1.55],
] + Acts.MOVES + [["Kickflip",CARRY,0.,1.,1.62]]
const KICKFLIP := Acts.SKETCH + 1
const Skate = preload("res://kickflip.gd")
var skate: Skate
const GROUP = 2
# Props are available at any speed. Other slots use the current speed band.
const CUBE := 1
const FOOTBALL := 0
const PHONE := Acts.SELFIE - 1
const PROPS := [CUBE, FOOTBALL, PHONE] + Acts.IDS + [KICKFLIP]
# Slow aerials, turning flips, then fast kicks. Rising Fist stays available
# for explicit previews but is never selected by the gameplay draw.
const RISING_FIST := 12
const BANDS := [[4,5,7], [2,3,6,13], [8,9,10,11]]
const REGULAR := -1
const FEATURE := -2
var act: Acts
var _features := []
const DRAW := [CUBE, CUBE, FOOTBALL, FOOTBALL, PHONE, REGULAR, FEATURE, FEATURE,
	FEATURE, FEATURE, FEATURE, FEATURE, FEATURE, FEATURE, FEATURE, FEATURE]
var _bag: Array = []
var _rng := RandomNumberGenerator.new()
var _last := -1
var _exit := -1.
# Local finger targets in metres around a 58 mm cube. The last phalanx
# rolls onto the front face while the opposing thumbs support the back.
const CURL_X := [.050,.039,.019]
const CURL_Z := [.013,.043,.038]
var _digits: Array[PackedInt32Array] = []
var _thumbs: Array[PackedInt32Array] = []

# A single draw for the whole puzzle. Each instance is one stickered cubie.
var _puzzle_mesh: MultiMesh
var _blocks: Array[Transform3D] = []
var _step := 0
var _slice := 0.
var _pulse := 0.
const TURNS := [0, 1, 0, 1]
const TAP_ORDER := [1,-1,1,1,-1,1,0,-1,1,-1,-1,0,0]

var next := [0, 0, 0]
var move := -1
var elapsed := 0.
var duration := 0.
var clip: Animation
var legs: Animation
var support := PackedInt32Array()
var palm_length := .1
var skeleton: Skeleton3D
var joints := PackedInt32Array()
var tracks := PackedInt32Array()
var base := PackedVector4Array()
var relative: Array[Quaternion] = []
var filtered: Array[Quaternion] = []
var prop: Node3D
var turn := 0.
var _return_turn := 0.

var _banks := {}
var _pending := {}

func _stream_band(packs, group: String) -> void:
	if _banks.has(group) or _pending.has(group): return
	_pending[group] = true
	if await packs.fetch(group):
		while not packs.reserve_asset_mount():
			await packs.get_tree().process_frame
		var library := load("res://libraries/" + group + ".res") as AnimationLibrary
		if library: _banks[group] = library
	_pending.erase(group)

func _draw(band: int) -> int:
	if _bag.is_empty():
		_bag = DRAW.duplicate()
	var slot := _rng.randi_range(0, _bag.size()-1)
	# Avoid consecutive props when another choice remains.
	if _last in PROPS and _bag[slot] == _last:
		for i in _bag.size():
			if _bag[i] != _last:
				slot = i
				break
	var pick: int = _bag.pop_at(slot)
	if pick == FEATURE:
		# A second bag shows the whole collection before it repeats.
		if _features.is_empty(): _features = Acts.IDS + [KICKFLIP]
		var pos := _rng.randi_range(0,_features.size()-1)
		if _features[pos] == _last: pos = (pos+1)%_features.size()
		return _features.pop_at(pos)
	if pick == REGULAR:
		return BANDS[band][next[band]]
	return pick

func press(hero, speed: float, packs = null) -> void:
	if move >= 0:
		if (move == CUBE or (move >= PHONE and move != KICKFLIP)) and _exit < 0.:
			_exit = 0.
			# Pick the return arc once, even after multiple orbits of the camera.
			_return_turn = TAU * roundf(turn * smoothstep(0.,.235,elapsed/duration) / TAU)
		return
	var band := 0 if speed < 20. else (1 if speed < 36. else 2)
	var index := _draw(band)
	var library: AnimationLibrary
	if index not in PROPS:
		var order: Array = BANDS[band]
		if packs:
			var group := "flair-%s-%d" % [hero.Suits.motion(hero.CHARACTERS[hero.index]), band]
			_stream_band(packs, group)
			if index != order[0]:
				library = _banks.get(group)
				if not library: index = order[0]
		next[band] = (order.find(index)+1)%order.size()
	if _begin(hero, speed, index, library):
		_last = index

func _begin(hero, speed: float, index: int, library: AnimationLibrary = null) -> bool:
	if move >= 0: return false
	var row: Array = MOVES[index]
	clip = library.get_animation("preview_" + row[1]) if library else hero.prepare_motion("preview/" + row[1])
	if not clip: return false
	var gesture := index < GROUP or index >= PHONE
	legs = hero.prepare_motion("preview/" + CARRY) if gesture else null
	if gesture and not legs: return false
	_exit = -1.
	move = index
	duration = row[4]*clampf(1.04-speed*.002, .86, 1.)
	elapsed = 0.
	turn = PI
	skeleton = hero.rig
	joints.clear()
	support.clear()
	tracks.clear()
	relative.clear()
	filtered.clear()
	if index == KICKFLIP:
		skate = Skate.new()
		skate.setup(hero,self)
		return true
	for i in clip.get_track_count():
		if clip.track_get_type(i) != Animation.TYPE_ROTATION_3D: continue
		var label := str(clip.track_get_path(i).get_subname(0))
		var joint := skeleton.find_bone(label)
		if joint < 0: continue
		# Layer the gesture over a separate airborne lower-body capture.
		var other := -1
		if legs and ("Leg" in label or "Foot" in label or "Toe" in label):
			other = legs.find_track(clip.track_get_path(i),Animation.TYPE_ROTATION_3D)
			if other < 0: continue
		support.append(other)
		tracks.append(i)
		joints.append(joint)
		relative.append(Quaternion.IDENTITY)
		filtered.append(skeleton.get_bone_pose_rotation(joint))
	if move in PROPS:
		var middle: int = hero.bone("RightHandMiddle1" if move == FOOTBALL else "LeftHandMiddle1")
		var hand: int = hero.right_hand if move == FOOTBALL else hero.left_hand
		palm_length = .1
		if mini(middle, hand) >= 0:
			var palm := skeleton.get_bone_global_rest(middle).origin - skeleton.get_bone_global_rest(hand).origin
			palm_length = clampf(palm.length(), .079, .124)
		prop = Node3D.new()
		hero.model.add_child(prop)
		if move == FOOTBALL:
			_receivers.clear()
			for digit in ["Index","Middle","Ring","Pinky","Thumb"]:
				var chain := PackedInt32Array()
				for n in range(1,5):
					var id: int = hero.bone("RightHand"+digit+str(n))
					if id >= 0: chain.append(id)
				_receivers.append(chain)
		elif move <= PHONE: _fingers(hero)
		if move > PHONE:
			act = Acts.new()
			act.setup(hero,prop,move)
		elif move == CUBE: _puzzle()
		elif move == PHONE: _phone(hero)
		else:
			var ball := SphereMesh.new()
			ball.radius = .087
			ball.height = .29
			_piece(prop, ball, Color("b14b21"))
			for y in [-.077,.077]:
				var stripe := CylinderMesh.new()
				stripe.top_radius = .076
				stripe.bottom_radius = .076
				stripe.height = .013
				_piece(prop,stripe,Color.WHITE).position.y = y
		prop.hide()
	return true

func restore() -> void:
	if is_instance_valid(skeleton):
		for i in base.size():
			var v := base[i]
			skeleton.set_bone_pose_rotation(joints[i],Quaternion(v.x,v.y,v.z,v.w))
	base.clear()

func stop() -> void:
	restore()
	if is_instance_valid(prop):
		prop.hide()
		prop.queue_free()
	prop = null
	skate = null
	act = null
	_puzzle_mesh = null
	move = -1
	clip = null
	legs = null

func hold_focus() -> float:
	if move == KICKFLIP or (move != CUBE and move < PHONE): return 0.
	return smoothstep(.06,.42,elapsed)*(1.-smoothstep(0.,.24,_exit))

func _chest_frame(spine: int) -> Basis:
	var rest := skeleton.get_bone_global_rest(spine).basis
	return (skeleton.global_basis*skeleton.get_bone_global_pose(spine).basis*rest.inverse()).orthonormalized()

func render(hero,dt: float,eye: Camera3D) -> void:
	if move < 0: return
	elapsed += dt
	var looping := move == CUBE or (move >= PHONE and move != KICKFLIP)
	if _exit >= 0.: _exit += dt
	if (not looping and elapsed >= duration) or _exit >= .30 or skeleton != hero.rig:
		stop()
		return
	var u := elapsed/duration
	if skate:
		skate.render(self,eye,u)
		return
	var row: Array = MOVES[move]
	var out := smoothstep(0.,.30,_exit) if looping else smoothstep(.704,1.,u)
	var weight := smoothstep(0.,.19,u)*(1.-out)
	# Ease off at maximum extension. Accelerate through entry and recovery.
	var phase := clampf((u-.08)/.84,0.,1.)
	if looping:
		# Stay in the airborne portion of the take, easing through both reversals.
		phase = .48 - .24*cos(elapsed*(2.7 if move == CUBE else 1.46))
	elif move>=GROUP:
		phase += .061*sin(TAU*phase)
	var time := lerpf(row[2],row[3],phase)*clip.length
	var response := lerpf(1.-exp(-dt*24.),1.,maxf(1.-smoothstep(.0,.1,u),out))
	base.resize(joints.size())
	for i in joints.size():
		var j := joints[i]
		var q := skeleton.get_bone_pose_rotation(j)
		base[i] = Vector4(q.x,q.y,q.z,q.w)
		var target := clip.rotation_track_interpolate(tracks[i],time)
		if support[i]>=0:
			var flight := lerpf(.193,.413,phase)
			if move%2==1: flight = .606-flight
			target = legs.rotation_track_interpolate(support[i],flight*legs.length)
		var change := q.inverse()*target
		# A half-turn can switch shortest arcs mid-crossfade. Keep the same
		# quaternion hemisphere until the take fully owns the joint.
		if weight==1.:
			if change.w<0.: change = -change
		elif relative[i].dot(change)<0.:
			change = -change
		relative[i] = change
		var blended := q*Quaternion.IDENTITY.slerpni(change,weight)
		filtered[i] = filtered[i].slerp(blended,response)
		skeleton.set_bone_pose_rotation(j,filtered[i])
	if legs:
		var up := Vector3.UP
		var forward: Vector3 = hero.global_basis.z.slide(up).normalized()
		var toward: Vector3 = (eye.global_position-hero.global_position).slide(up).normalized()
		if looping:
			# The previous frame's eye position can be metres behind on a dive.
			# Screen right still gives us a heading even when looking straight down.
			toward = eye.global_basis.x.cross(up).normalized()
		var angle := forward.signed_angle_to(toward,up)
		turn = lerp_angle(turn,angle,1.-exp(-24.*dt))
		var spin := turn*smoothstep(0.,.235,u)
		if looping:
			spin = lerpf(spin,_return_turn,out)
		else:
			spin += (TAU-turn)*smoothstep(.755,1.,u)
		var pose := skeleton.get_bone_global_pose(hero.hips)
		var rotation := Basis(up,spin)
		if looping:
			# Undo the dive and the bend in the source take separately from
			# tipping back into the view. A single shortest arc can flip at 180°.
			var settle := smoothstep(.075,.255,u)*(1.-out)
			var chest := _chest_frame(hero.bone("Spine2"))
			var level := Basis.looking_at(-forward,up)
			var straighten := level*chest.inverse()
			var screen := eye.global_basis*Basis(up,-.38)*Basis(Vector3.RIGHT,.11)
			if act:
				screen = eye.global_basis*act.attitude(elapsed)
			var recline := screen*Basis.looking_at(-toward,up).inverse()
			rotation = Basis.IDENTITY.slerp(recline,settle)*rotation*Basis.IDENTITY.slerp(straighten,.95*settle)
			if move == Acts.SELFIE and act.effects:
				var flip := smoothstep(0.,.29,u)
				if _exit>=0.:
					var at_release := smoothstep(0.,.29,(elapsed-_exit)/duration)
					flip = lerpf(flip,roundf(at_release),out)
				rotation = Basis(eye.global_basis.x,TAU*flip)*rotation
		pose.basis = skeleton.global_basis.inverse()*rotation*skeleton.global_basis*pose.basis
		skeleton.set_bone_global_pose(hero.hips,pose)
	if act:
		var spine: int = hero.bone("Spine2")
		act.animate(elapsed,u,out,_chest_frame(spine),_joint(spine),eye)
		return
	if looping:
		_tuck_legs(hero,eye,smoothstep(.08,.26,u)*(1.-out))
	if move in PROPS: _carry(hero,u,out,dt,eye)

# Stagger the knees in depth, with the near boot crossing the far shin.
# Retain a little of the underlying airborne take as the hands work.
func _tuck_legs(hero, eye: Camera3D, tuck: float) -> void:
	var view := skeleton.global_basis.inverse()*eye.global_basis
	hero.aim_leg(true,view*Vector3(-.18,.10,.98),view*Vector3(-.61,-.77,-.20),tuck*.94)
	hero.aim_leg(false,view*Vector3(-.72,-.15,.68),view*Vector3(.57,-.77,-.30),tuck*.94)
	var ankle: int = hero.bone("RightFoot")
	hero.aim_joint(ankle,hero.limb_direction(ankle,hero.bone("RightToeBase")),view*Vector3(-.07,-.98,.20),tuck*.9)
	ankle = hero.bone("LeftFoot")
	hero.aim_joint(ankle,hero.limb_direction(ankle,hero.bone("LeftToeBase")),view*Vector3(-.75,-.59,.26),tuck*.83)

func _piece(parent: Node3D, shape: Mesh, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	parent.add_child(part)
	part.mesh = shape
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = .39
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part

func _puzzle() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shades := ["ff4225","ff920d","ffec18","f6fafc","008cff","23ef81"]
	for axis in 3:
		for side in 2:
			var normal := Basis.IDENTITY[axis] * (1. if side else -1.)
			var horizontal := Basis.IDENTITY[(axis+1)%3]
			var vertical := normal.cross(horizontal)
			for sticker in 2:
				var color := Color(shades[2*axis+side]) if sticker else Color("101020")
				var half := .023 if sticker else .026
				for uv in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
					surface.set_color(color)
					surface.set_normal(normal)
					surface.add_vertex(normal*(.026+sticker*.0009)+(horizontal*uv.x+vertical*uv.y)*half)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .40
	surface.set_material(mat)
	_puzzle_mesh = MultiMesh.new()
	_puzzle_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_puzzle_mesh.mesh = surface.commit()
	_puzzle_mesh.instance_count = 27
	_puzzle_mesh.custom_aabb = AABB(Vector3.ONE*-.13,Vector3.ONE*.26)
	var display := MultiMeshInstance3D.new()
	display.multimesh = _puzzle_mesh
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.add_child(display)
	_blocks.clear()
	for x in range(-1,2):
		for y in range(-1,2):
			for z in range(-1,2):
				_blocks.append(Transform3D(Basis.IDENTITY, Vector3(x,y,z)))
	# Start partway through R U R' U'. Six repetitions solve the puzzle.
	_step = 0
	_slice = 0.
	for i in 12: _quarter_turn(1.,true)

func _quarter_turn(progress: float, commit: bool) -> void:
	var axis: int = (TURNS[_step%4] + int(_step/24)) % 3
	var angle := PI*.5*progress*(1. if _step%4<2 else -1.)
	var twist := Basis(Basis.IDENTITY[axis],angle)
	for i in _blocks.size():
		var block := _blocks[i]
		if block.origin[axis] > .5:
			block = Transform3D(twist,Vector3.ZERO)*block
			if commit:
				block.origin = block.origin.round()
				block.basis = Basis(block.basis.x.round(),block.basis.y.round(),block.basis.z.round())
				_blocks[i] = block
		if not commit:
			block.origin *= .054
			_puzzle_mesh.set_instance_transform(i, block)
	if commit: _step += 1

func _turn_time() -> float:
	if _step%24 == 23: return .71
	return .42 if _step%4 == 3 else .32

func _solve(dt: float) -> void:
	_slice += dt
	var beat := _turn_time()
	while _slice >= beat:
		_slice -= beat
		_quarter_turn(1.,true)
		beat = _turn_time()
	var t := smoothstep(.02,.28,_slice)
	_pulse = sin(t*PI)*(1. if _step%2 else -1.)
	_quarter_turn(t,false)

func _phone(hero) -> void:
	var body := BoxMesh.new()
	body.size = Vector3(.073,.148,.010)
	_piece(prop,body,Color("243451"))
	var screen := BoxMesh.new()
	screen.size = Vector3(.066,.137,.001)
	var panel := _piece(prop,screen,Color("74c7ff"))
	panel.position.z = -.0055
	var light := panel.material_override as StandardMaterial3D
	light.emission_enabled = true
	light.emission = Color("366da9")
	for y in [.057,.039]:
		var lens := CylinderMesh.new()
		lens.top_radius = .0075
		lens.bottom_radius = .0075
		lens.radial_segments = 12
		lens.height = .004
		var glass := _piece(prop,lens,Color("090d1d"))
		glass.position = Vector3(-.023,y,.006)
		glass.rotation.x = PI*.5

func _fingers(hero) -> void:
	_digits.clear()
	_thumbs.clear()
	for prefix in ["LeftHand","RightHand"]:
		var chain := PackedInt32Array()
		for n in range(1,5):
			var joint: int = hero.bone(prefix+"Thumb"+str(n))
			if joint >= 0: chain.append(joint)
		_thumbs.append(chain)
		if move != CUBE: continue
		for finger in ["Index","Middle","Ring","Pinky"]:
			var ids := PackedInt32Array()
			for n in range(1,5):
				var id: int = hero.bone(prefix+finger+str(n))
				if id >= 0: ids.append(id)
			_digits.append(ids)

func _thumb_grip(hero, center: Vector3, grip: Basis, ratio: float, influence: float) -> void:
	# Alternating presses, double taps and a short reading pause between bursts.
	var beat := elapsed*5.8
	var index := int(beat)%TAP_ORDER.size()
	var tap := sin(PI*fposmod(beat,1.))
	for i in 2:
		var thumb := _thumbs[i]
		if thumb.size()<3: continue
		var side := 1. if i == 0 else -1.
		var contact := tap if TAP_ORDER[index]==side else 0.
		var point := center + grip*Vector3(side*(.021+.009*sin(beat*1.8+side)), -.036+.008*cos(beat*2.4+side), -.026+.018*contact)*ratio
		if move == CUBE:
			point = center + grip*Vector3(.021*side,.012*side+.016*_pulse,-.03)*ratio
		var end := thumb[thumb.size()-1]
		for k in range(thumb.size()-2,-1,-1):
			var joint := thumb[k]
			var goal := skeleton.global_basis.inverse()*(point-_joint(joint))
			hero.aim_joint(joint,hero.limb_direction(joint,end),goal,influence*(.58 if k>0 else 1.))

# The two palms share a moving cube frame. Align the knuckles to the
# sides first, then curl around the visible edges as the active layer moves.
func _cube_grip(hero, center: Vector3, basis: Basis, ratio: float, influence: float) -> void:
	var inverse := skeleton.global_basis.inverse()
	var local := inverse*basis
	for i in 2:
		var side := 1. if i == 0 else -1.
		var wrist: int = hero.left_hand if i == 0 else hero.right_hand
		var first := _digits[i*4]
		var last := _digits[i*4+3]
		var middle := _digits[i*4+1]
		if first.is_empty() or last.is_empty() or middle.is_empty(): continue
		var axis: Vector3 = hero.limb_direction(wrist,middle[0])
		var span: Vector3 = hero.limb_direction(last[0],first[0]).slide(axis)
		var upright := local.y.slide(axis)
		hero.rotate_joint(wrist,axis,span.signed_angle_to(upright,axis)*influence)
		for digit in 4:
			var chain := _digits[i*4+digit]
			var lead := side*_pulse
			var height := .029-.020*digit + lead*(.014 if digit==0 else .004)
			var reach := .006*lead if digit == 0 else .002*(digit-1)
			for k in range(chain.size()-1):
				var joint := chain[k]
				var goal := center + basis*Vector3(side*(CURL_X[k]+reach),height,CURL_Z[k])*ratio
				hero.aim_joint(joint,hero.limb_direction(joint,chain[k+1]),inverse*(goal-_joint(joint)),influence)

func _joint(id:int) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(id).origin)

var _receivers: Array[PackedInt32Array] = []

func _catch_grip(hero,center: Vector3,grip: Basis,ratio: float,influence: float) -> void:
	if influence<=.001: return
	# Project each segment onto the pigskin, allowing for the glove thickness.
	var radii := Vector3(.071,.112,.071)*ratio
	var to_rig := skeleton.global_basis.inverse()*grip
	for i in _receivers.size():
		var chain := _receivers[i]
		for k in range(chain.size()-1):
			var joint := chain[k]
			if not joints.has(joint): continue
			var child := chain[k+1]
			var here := _joint(joint)
			var tip := grip.inverse()*(_joint(child)-center)
			if tip.length_squared()<.000001: continue
			var goal := tip/maxf(.01,(tip/radii).length())
			var delta := goal-grip.inverse()*(here-center)
			hero.aim_joint(joint,hero.limb_direction(joint,child),to_rig*delta,influence*(.66 if i==4 else .95))

func _carry(hero,u: float, out: float, dt: float, eye: Camera3D) -> void:
	var catch := smoothstep(.12,.245,u)*(1.-smoothstep(.06,.8,out))
	var size := smoothstep(.192,.273,u)*(1.-smoothstep(0.,.22,out))
	prop.visible = size>.01
	if move == FOOTBALL:
		# Approach from beyond the top edge. Contact coincides with the high
		# point of the right wrist. Use the same moving target through the catch.
		size = 1.-smoothstep(0.,.22,out)
		prop.visible = size > .01
	elif catch<=0.:
		return
	var spine: int = hero.bone("Spine2")
	var chest := _joint(spine)
	var facing := _chest_frame(spine)
	var left: int = hero.bone("LeftHandMiddle1")
	var right: int = hero.bone("RightHandMiddle1")
	var ratio := palm_length/.112
	if move == FOOTBALL:
		if not prop.visible:return
		# The catch take reaches overhead with the right arm. Measure the
		# palm from that hand and reverse the cross product for its handedness.
		var wrist: Vector3 = hero.wrist_position(false)
		var knuckles := _joint(right) if right >= 0 else wrist + facing.y*palm_length
		var axis := (knuckles-wrist).normalized()
		var index: int = hero.bone("RightHandIndex1")
		var pinky: int = hero.bone("RightHandPinky1")
		var normal := facing.z.slide(axis).normalized()
		if mini(index,pinky)>=0:
			normal = (_joint(index)-_joint(pinky)).cross(axis).normalized()
		var center := knuckles+normal*(.067*ratio)+axis*(.016*ratio)
		var basis := Basis(axis.cross(normal),axis,normal)
		var flight := clampf((.298-u)/.26,0.,1.)
		var grip := basis*Basis(Vector3.BACK,.53)
		if flight > 0.:
			var view := eye.global_basis
			var depth := maxf(1., (eye.global_position-center).dot(view.z))
			var height := maxf(1.8, depth*tan(deg_to_rad(eye.fov*.5))*1.55)
			# Decelerate into the palm without sliding off it as the torso turns.
			var approach := flight*flight*(2.-flight)
			var source: Vector3 = hero.global_position + Vector3.UP*1.42 + view*(Vector3(.62,1.,-.22)*height)
			center = center.lerp(source,approach) + view.y*(.38*height*flight*flight*(1.-flight))
			var incoming := view*Basis(Vector3.BACK,-.51)*Basis(Vector3.RIGHT,.39)
			grip = grip.slerp(incoming,smoothstep(0.,.66,flight))*Basis(Vector3.UP,TAU*1.6*approach)
		_catch_grip(hero,center,grip,ratio,smoothstep(.289,.356,u)*(1.-smoothstep(.02,.22,out)))
		prop.global_transform=Transform3D(grip*(.71*ratio*size),center)
		return
	# Keep the source hand travel but gather both wrists around a palm-sized
	# puzzle. Aim at the side faces, never the centre of the wrist bones.
	var mid: Vector3 = (hero.wrist_position(true)+hero.wrist_position(false))*.5
	var rel := facing.inverse()*(mid-chest)
	var pocket := chest+facing*Vector3(clampf(rel.x,-.075,.075),clampf(rel.y+.255,.004,.046),clampf(rel.z+.06,.29,.37))
	var grip := facing*Basis(Vector3.BACK,clampf((hero.wrist_position(true)-hero.wrist_position(false)).dot(facing.y)*2.,-.42,.42))
	var phone := move == PHONE
	if phone:
		pocket = chest+facing*Vector3(.022*sin(elapsed*2.),.016+.009*cos(elapsed*3.1),.34)
		grip = facing*Basis(Vector3.BACK,.065*sin(elapsed*2.))*Basis(Vector3.RIGHT,.38)
	else:
		_solve(dt)
		grip = grip*Basis(Vector3.FORWARD,.13*_pulse)*Basis(Vector3.RIGHT,.25+.08*sin(elapsed*4.))*Basis(Vector3.UP,.24*sin(elapsed*3.5))
	var head: int = hero.bone("Head")
	if head>=0:
		var forward := (skeleton.get_bone_global_pose(head).basis*skeleton.get_bone_global_rest(head).basis.inverse()).z
		var down := skeleton.global_basis.inverse()*(pocket-_joint(head))
		hero.aim_joint(head,forward,down,catch*.73)
	for side in [1.,-1.]:
		var is_left: bool=side>0.
		var hand: int=hero.left_hand if is_left else hero.right_hand
		var middle: int=left if is_left else right
		var offset := grip*Vector3(-side*.68,.45,.58).normalized()
		var contact := Vector3(side*.041,0.,0.)
		if not phone:
			offset = grip*Vector3(-side*.54,.27,.81).normalized()
			contact = Vector3(side*.047,.006+side*.006*_pulse,-.022)
		var pad := pocket+grip*contact*ratio
		var dst: Vector3 = pad-offset*palm_length
		var pole: Vector3 = hero.rig.global_basis.inverse()*(facing*Vector3(side,-.83,-.32))
		hero.align_grip(is_left,dst,.5,catch/.95,true,pole)
		if middle>=0:
			var aim: Vector3 = skeleton.global_basis.inverse()*(pad-_joint(hand))
			hero.aim_joint(hand,hero.limb_direction(hand,middle),aim,catch)
	if not prop.visible:return
	if phone:
		if mini(left,right)>=0: pocket=(_joint(left)+_joint(right))*.5
		var center := pocket+grip.y*.023*ratio
		prop.global_transform = Transform3D(grip*(size*ratio),center)
		_thumb_grip(hero,center,grip,ratio,catch)
	else:
		_cube_grip(hero,pocket,grip,ratio,catch)
		prop.global_transform = Transform3D(grip*(size*.36*ratio),pocket)
		_thumb_grip(hero,pocket,grip,ratio,catch)

func acrobatic() -> bool:
	return move >= GROUP and move < PHONE
