extends RefCounted
## A single pair of expanding fronts at the contact point. They dissipate in
## wall time so a slowed punch doesn't leave an opaque disc over the actors.
const LIFE := .42
var wave: MeshInstance3D
var age := LIFE
var radius := 0.
var floor_ring := false
var _browser: JavaScriptObject

static func _rings() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band in [[.66,.74,.5],[.88,1.,1.]]:
		for i in 64:
			for corner in [0,1,2,2,1,3]:
				var angle: float = TAU*(i+(corner>>1))/64.
				var outer: int = corner%2
				var color := Color(.47,.85,1.,0.) if not outer else Color(1.,.97,.82,band[2])
				tool.set_color(color)
				tool.add_vertex(Vector3(cos(angle),sin(angle),0.)*band[outer])
	var mesh := tool.commit()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,material)
	return mesh

func setup(arena: Node) -> void:
	wave = MeshInstance3D.new()
	wave.mesh = _rings()
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.hide()
	arena.add_child(wave)
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WEB_AUDIO)
		_browser = JavaScriptBridge.get_interface("window")

func clear() -> void:
	age = LIFE
	if wave: wave.hide()

func hit(point: Vector3, kind: String) -> void:
	var major := not kind.is_empty()
	if _browser: _browser.smv2Impact(2 if kind in ["finish","slam"] else int(major))
	if not major or not wave: return
	floor_ring = kind == "slam"
	radius = 3.5 if floor_ring else (2.45 if kind == "finish" else 1.8)
	wave.global_position = point
	age = 0.

func draw(dt: float, camera: Camera3D) -> void:
	if age >= LIFE: return
	age += dt
	wave.visible = age < LIFE
	var progress := minf(1.,age/LIFE)
	var size := radius*lerpf(.13,1.,1.-pow(1.-progress,2.))
	var facing := Basis(Vector3.RIGHT,-PI*.5) if floor_ring else camera.global_basis
	wave.global_basis = facing.scaled(Vector3.ONE*size)
	wave.transparency = smoothstep(.16,1.,progress)

# The export deliberately uses Godot's Dummy audio driver. Unlock Web Audio
# on player input and reuse three short noise/transient buffers for contacts.
const WEB_AUDIO := """
(() => {
	if (window.smv2Impact) return
	let context
	const clips = []
	function unlock(event) {
		if (event.type === 'keydown' && !['KeyR','KeyT'].includes(event.code)) return
		try {
			context ??= new AudioContext()
			if (context.state === 'suspended') context.resume().catch(() => {})
		} catch {}
	}
	addEventListener('keydown', unlock, true)
	addEventListener('pointerdown', unlock, true)
	function makeClip(tier) {
		const rate = context.sampleRate
		const [length, pitch, decay, tailDecay] = [[.15,96,34,38],[.32,63,17,21],[.46,48,12,14]][tier]
		const clip = context.createBuffer(1, Math.ceil(rate * length), rate)
		const samples = clip.getChannelData(0)
		let phase = 0, low = 0
		for (let i = 0; i < samples.length; i++) {
			const t = i/rate
			const noise = Math.random()*2-1
			low += .13*(noise-low)
			phase += 2*Math.PI*(pitch+145*Math.exp(-85*t))/rate
			const body = (.30+.12*tier)*Math.sin(phase)*Math.exp(-t*decay)
			const snap = .32*noise*Math.exp(-95*t)
			const tail = (.4+.2*tier)*low*Math.exp(-t*tailDecay)
			samples[i] = Math.tanh(body+snap+tail)*Math.min(1,t*2000)
		}
		return clip
	}
	window.smv2Impact = tier => {
		if (context?.state !== 'running') return
		const source = context.createBufferSource()
		source.buffer = clips[tier] ??= makeClip(tier)
		source.playbackRate.value = .94+.1*Math.random()
		source.connect(context.destination)
		source.start()
	}
})()
"""
