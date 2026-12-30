extends RefCounted
## Full-length neutral Wield takes, fitted and cached per suit like combat moves.
## Indices select the source and its reflection. Keep the aerial pair last.
const Motion = preload("res://venom_motion.gd")
const BANK = preload("res://combat/wield.res")
const IDS := ["N6170", "N6167", "N6168", "N6166", "N6157"]

static func count() -> int:
	return IDS.size() * 2

static func ground_count() -> int:
	return count() - 2

static func is_airborne(index: int) -> bool:
	return posmod(index, count()) >= ground_count()

static func is_left(index: int) -> bool:
	return (index & 1) != 0

static func play(hero, index: int, heading: Vector3) -> Dictionary:
	var id: String = IDS[posmod(index, count()) >> 1]
	var source := BANK.get_animation(id)
	var left := is_left(index)
	var key := "training_" + str(source.get_meta("take")) + ("_left" if left else "_right")
	if not hero.prepared.has_animation(key):
		var span := Vector3(0., source.length, source.length)
		var fitted := Motion.retarget_span(hero, source, span, left)
		hero.prepared.add_animation(key, fitted)
	var rate: float = source.get_meta("rate")
	hero.training_heading = heading
	hero.current = key
	hero.current_venom = ""
	hero.player.speed_scale = rate
	hero.player.play("motion/" + key, .045 * rate)
	hero.player.seek(0., true)
	# Source markers and the full tail share AnimationPlayer's playback clock.
	return {
		"name": key, "left": left,
		"catch": float(source.get_meta("catch_s")) / rate,
		"release": float(source.get_meta("release_s")) / rate,
		"end": source.length / rate,
	}
