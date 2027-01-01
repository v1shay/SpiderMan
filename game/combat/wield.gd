extends RefCounted
## Full Wield takes and the GS01 and P20 releases, cached per suit.
const Review = preload("res://combat/review_gs.gd")
const Motion = preload("res://venom_motion.gd")
const BANK = preload("res://combat/wield.res")
const IDS := ["N6167", "N6168", "N6166", "GS01", "N6157", "P20"]

const SIDE := 6
const ZIP := 10
const ZIP_START := 54./30.
const ZIP_CATCH := 60./30.
const ZIP_RELEASE := 66./30.
static func count() -> int:
	return IDS.size()*2

static func is_left(index: int) -> bool:
	return (index & 1) != 0

static func source_for(index: int) -> Animation:
	# The two reviewed grips are left-handed. Their T and R uses keep
	# their own clocks and hit tests.
	var id: String = IDS[index >> 1]
	return BANK.get_animation(id) if BANK.has_animation(id) else Review.BANK.get_animation(id)

static func play(hero, index: int, heading: Vector3) -> Dictionary:
	var source := source_for(index)
	var left := is_left(index)
	var mirrored := left
	var start := 0.
	var rate := 1.
	var take: String
	var caught: float
	var release: float
	match index & ~1:
		SIDE:
			# Catch at the backswing and let go on the forward extension.
			take = "GS01_throw"
			mirrored = not left
			caught = 6./30.
			release = 11./30.
		ZIP:
			# Only play the throw after the kick.
			take = "P20_throw"
			mirrored = not left
			start = ZIP_START
			caught = ZIP_CATCH-start
			release = ZIP_RELEASE-start
		_:
			take = source.get_meta("take")
			rate = source.get_meta("rate")
			caught = source.get_meta("catch_s") / rate
			release = source.get_meta("release_s") / rate
	var key := "training_" + take + ("_left" if left else "_right")
	if not hero.prepared.has_animation(key):
		var span := Vector3(start, source.length, source.length-start)
		var fitted := Motion.retarget_span(hero, source, span, mirrored)
		hero.prepared.add_animation(key, fitted)
	hero.training_heading = heading
	hero.current = key
	hero.current_venom = ""
	hero.player.speed_scale = rate
	hero.player.play("motion/" + key, .045 * rate)
	hero.player.seek(0., true)
	# Source markers and the full tail share AnimationPlayer's playback clock.
	return {
		"name": key, "left": left,
		"catch": caught,
		"release": release,
		"end": (source.length-start) / rate,
	}
