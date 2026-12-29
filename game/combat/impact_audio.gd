extends RefCounted

var _browser: JavaScriptObject

func setup() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WEB_AUDIO)
		_browser = JavaScriptBridge.get_interface("window")

func hit(kind: String) -> void:
	if _browser: _browser.smv2Impact(2 if kind in ["finish","slam"] else int(not kind.is_empty()))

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
