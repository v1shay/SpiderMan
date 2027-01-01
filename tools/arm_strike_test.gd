extends "res://../tools/combat_test.gd"
## Exercise the equipped skeleton and the same bare roof as the melee tests.
const Harness = preload("res://arm_harness.gd")
const DT := 1./60.
var tip_error := 0.
var samples := 0

func run() -> void:
	var count := 0
	for style in Harness.STYLES.size():
		var scene := _scene(Harness.STYLES[style])
		check(scene != null, "packed kit "+Harness.STYLES[style])
		if not scene: continue
		for pattern in ArmStrikes.PATTERNS:
			for mode in ["hit","hard","near","point blank","blocked","miss","swap","recovery",
					"hurt","dash","hidden","generation","same kit","rotated","crossing","pair","jump"]:
				await _attempt(scene, style, pattern, mode)
			count += 1
		_arm_routes(scene, style)
		_phases(scene, style)
		_loading(scene, style)
		_priority(scene, style)
	print("Patterns ", count, ", physics samples ", samples, ", largest tip error ", tip_error)
	check(count == 12 and samples > 100 and tip_error < .03, "six styles with visible contact")
	print("Arm strike checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _scene(style: String) -> PackedScene:
	var path := ProjectSettings.globalize_path("res://../dist/arm_kits/"+style+".scn.bin")
	var bytes := FileAccess.get_file_as_bytes(path).decompress_dynamic(8388608, FileAccess.COMPRESSION_GZIP)
	var temp := "/tmp/test-%d-%s.scn" % [OS.get_process_id(),style]
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file: return null
	file.store_buffer(bytes)
	file.close()
	var scene := ResourceLoader.load(temp, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	DirAccess.remove_absolute(temp)
	return scene

func _equipped(scene: PackedScene, style: int):
	var roof = _link_roof()
	var player: LinkPlayer = roof.body
	player.set_process(true)
	player.hero.index = [0,5,8,1,11,17][style]
	player.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var kit := Harness.new()
	player.harness = kit
	player.add_child(kit)
	kit.hero = player.hero
	kit.selected = style
	kit._equip(scene.instantiate(), style)
	kit.set_process(false)
	return roof

func _attempt(scene: PackedScene, style: int, pattern: String, mode: String) -> void:
	var roof = _equipped(scene,style)
	var player: LinkPlayer = roof.body
	var kit: Harness = player.harness
	var target: Partner = roof.targets[0]
	var label := "%s %s %s" % [Harness.STYLES[style],pattern,mode]
	roof.easy = mode != "hard"
	target.position = roof.SITE + Vector3.BACK*float({"point blank":.5,"near":.9,"hard":1.75}.get(mode,1.45))
	if mode == "rotated":
		player.camera.rotation.y += PI*.5
		target.position = roof.SITE+Vector3.RIGHT*1.45
		target.rotation.y += PI*.5
	for i in (1 if pattern == "Arm cross" else 4):
		_press_r(roof,395)
		roof._physics_process(DT)
		if i == 0: check(roof.move == "I02",label+" Iron opener")
		roof.cancel()
		roof.rhythm.stamina = 100.
	target.memory.clear()
	_press_r(roof,395)
	roof._physics_process(DT)
	check(roof.move == pattern and roof.rhythm.stamina == 82.,label+" accepted once")
	var block: StaticBody3D
	if mode == "blocked":
		block = _box(roof.SITE+Vector3(0.,1.,.55),Vector3(4.,3.,.1))
		await physics_frame
	if mode == "pair": _add_partner(roof,target.position)
	if mode == "crossing":
		target.position.x -= 2.
		roof.lunge_left = 0.
	if mode == "miss": target.position.x += 3.
	if mode == "swap": kit.select_style(-1)
	if mode == "hidden": kit.hide()
	if mode == "generation": kit.generation += 1
	if mode == "same kit": player.hero.index += 1
	if mode == "hurt": roof.hurt("light", 5, Vector3.BACK, player.position)
	if mode == "dash":
		player.dash_age = .2
		player.dash_started.emit()
		player.grounded = false
		kit._process(DT)
		check(kit.active and kit.arms.visible and not kit.striking,label+" dash owns kit")
		roof.cancel()
		check(kit.active and kit.arms.visible,label+" cleanup leaves dash alone")
		player.grounded = true
		kit._process(DT)
	var saw_fold := false
	var peak := 0.
	var crossed := false
	var descent := 0.
	for tick in 100:
		if mode == "crossing" and target.position.x < roof.SITE.x and roof.age+DT >= roof.impact:
			# Both endpoints miss. Only a sweep in the moving target frame hits.
			target.previous = target.position
			target.position.x += 4.
			roof._advance(DT)
		else:
			roof._physics_process(DT)
		if mode == "recovery" and target.hits and kit.arms:
			kit.select_style(-1)
		if mode == "jump" and target.hits and roof.freeze > DT:
			var position_before := kit.global_position
			var age_before: float = roof.age
			player.grounded = false
			player.position.y += .16
			roof._physics_process(DT)
			check(absf(kit.global_position.y-position_before.y-.16) < .002 and roof.age == age_before, label+" frozen arms follow jumper")
		if not roof.arm_strikes.tips.is_empty():
			kit._process(DT)
			check(kit.arms != null and kit.arms.is_visible_in_tree(),label+" visible during sweeps")
			for i in 4:
				var point := kit.joints.to_global(kit.joints.get_bone_global_pose(kit.tips[i]).origin)
				tip_error = maxf(tip_error,point.distance_to(roof.arm_strikes.tips[i]))
				samples += 1
			var high: Vector3 = roof.arm_strikes.tips[0]-player.position
			peak = maxf(peak, high.y)
			if high.x > .22: crossed = true
			if target.hits: descent = maxf(descent,peak-high.y)
			if target.hits and kit.joints.get_bone_pose_scale(kit.roots[0]).x < .25: saw_fold = true
		if not roof.move: break
	if block: block.free()
	check(target.hits == int(mode in ["hit","point blank","near","hard","recovery","rotated","crossing","pair","jump"]),label+" one budget or clean miss")
	if mode == "pair": check(roof.targets[1].hits == 0,label+" no second budget")
	if mode == "hit":
		var expected := 9. if pattern == "Arm cross" else 11.
		check(is_equal_approx(target.velocity.z,expected),label+" horizontal impulse")
		check(saw_fold, label+" folds after attack")
		check(crossed if pattern == "Arm cross" else (peak > 2. and descent > 1.),label+" distinct trajectory")
	check(roof.arm_strikes.tips.is_empty() and (not kit.arms or not kit.arms.visible),label+" clean finish")
	if kit.arms:
		for joint in kit.roots: check(kit.joints.get_bone_pose_scale(joint).is_equal_approx(Vector3.ONE),label+" scales restored")
	roof.free()

func _phases(scene: PackedScene, style: int) -> void:
	var roof = _equipped(scene,style)
	var kit: Harness = roof.body.harness
	var target: Partner = roof.targets[0]
	target.position = roof.SITE + Vector3.BACK.rotated(Vector3.UP,deg_to_rad(40.))*1.45
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	roof.handle(key)
	roof.rhythm.pressed_at -= 230
	roof._physics_process(DT)
	var raised := kit.arms.visible
	var before := kit.joints.get_bone_global_pose(kit.tips[0]).origin
	roof.rhythm.pressed_at -= 225
	roof._physics_process(DT)
	var held := kit.arms.visible and before.distance_to(kit.joints.get_bone_global_pose(kit.tips[0]).origin) > .1
	check(raised and held and not target.hits and roof.rhythm.stamina == 100., "visible hold without damage")
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	roof.handle(key)
	roof._physics_process(DT)
	check(roof.move == "I02" and kit.arms.visible,"charge transitions into Iron opener "+roof.move)
	for i in 150:
		roof._physics_process(DT)
		if not roof.move: break
	check(not kit.arms.visible, "Iron opener folds")
	roof.free()
	roof = _equipped(scene,style)
	kit = roof.body.harness
	target = roof.targets[0]
	_held_line(roof)
	_press_r(roof, 45, KEY_A)
	roof._physics_process(DT)
	if roof.web == roof.Web.LINE: roof._physics_process(DT)
	for i in 4: roof._physics_process(DT)
	check(roof.place == "throw" and kit.arms.visible and roof.arm_strikes.control > 0. and not target.hits, "grapple control")
	roof._break_line()
	check(not kit.arms.visible and not target.hits, "line loss releases control")
	roof.free()

func _loading(scene: PackedScene, style: int) -> void:
	var roof = _equipped(scene,style)
	var kit: Harness = roof.body.harness
	_press_r(roof,395)
	roof._physics_process(DT)
	roof.cancel()
	kit.request = HTTPRequest.new()
	_press_r(roof,395)
	roof._physics_process(DT)
	check(roof.move in Catalog.options("close",2) and not kit.arms.visible,"loading fallback")
	kit.request.free()
	kit.request = null
	for tick in 60:
		roof._physics_process(DT)
		if not roof.move: break
	check(roof.targets[0].hits > 0 and not kit.arms.visible,"fallback remains playable after kit arrives")
	roof.cancel()
	roof.targets[0].state = "guard"
	_press_r(roof,395)
	roof._physics_process(DT)
	check(roof.move == "Arm cross","pattern deferred until loaded")
	roof.free()
	# Finish an in-flight request while charging, then change kit before release.
	roof = _equipped(scene,style)
	kit = roof.body.harness
	kit.request = HTTPRequest.new()
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	roof.handle(key)
	roof.rhythm.pressed_at -= 360
	roof._physics_process(DT)
	check(not kit.arms.visible, "no display while waiting")
	kit.request.free()
	kit.request = null
	kit._equip(scene.instantiate(),style)
	kit.set_process(false)
	roof._physics_process(DT)
	check(kit.arms.visible and not roof.targets[0].hits, "late kit can hold")
	kit.select_style(-1)
	roof._physics_process(DT)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	roof.handle(key)
	roof._physics_process(DT)
	check(not roof.move and not roof.targets[0].hits and roof.rhythm.stamina == 100., "swap cancels held charge")
	roof.free()

func _priority(scene: PackedScene, style: int) -> void:
	var roof = _equipped(scene,style)
	_press_r(roof,395)
	roof._physics_process(DT)
	roof.cancel()
	_press_r(roof,395,KEY_A)
	roof._physics_process(DT)
	check(roof.move in Catalog.options("hook",2) and roof.mirrored, "directional heavy before kit")
	roof.cancel()
	roof.body.grounded = false
	_press_r(roof,395,KEY_W)
	roof._physics_process(DT)
	check(roof.place == "rise", "air priority")
	roof.cancel()
	_press_r(roof,395)
	roof.body.grounded = true
	roof._physics_process(DT)
	check(roof.move in Catalog.options("close",2), "airborne release cannot deploy after landing")
	roof.cancel()
	_press_r(roof,395)
	roof._physics_process(DT)
	check(roof.move == "Arm cross", "grounded neutral heavy still due")
	roof.free()

func _arm_routes(scene: PackedScene, style: int) -> void:
	var roof = _equipped(scene,style)
	_press_r(roof,360)
	roof._physics_process(DT)
	roof.cancel()
	for interrupted in [true,false]:
		roof.targets[0].memory.clear()
		roof.rhythm.stamina = 100.
		_press_r(roof,500)
		roof._physics_process(DT)
		var expected := "Cross" if interrupted else "Lead snap"
		check(roof.move == expected and roof.sequence.arm == "Arm cross","Full keeps its kit reservation and varies the opener")
		if interrupted:
			roof.cancel()
			continue
		for tick in 80:
			roof._physics_process(DT)
			if roof.move == "Arm cross": break
		check(roof.move == "Arm cross" and roof.rhythm.stamina == 82., "linked arm strike with one payment")
		roof.melee_web._waiting = true
		var previous: Vector3 = roof.previous_tip
		roof._advance(1./120.)
		check(roof.previous_tip == previous,"a closing web never samples a humanoid tip for Arm cross")
	roof.free()
