extends RefCounted
## Full reviewed takes. The controller owns travel, release and counter timing.
const Motion = preload("res://venom_motion.gd")
const BANK = preload("res://combat/reviewed.res")

# Source seconds, before playback speed. The first cross-body sweep points
# sideways. The right forearm lines up with +Z at the next extension.
const SHOT_TIME := .36
const SHOT_LEFT := false
const DODGE_KEY := KEY_S
# Wait for a foot to take weight after fitting the hip travel. GS02 rises
# from the hand plant here. H33 settles onto the right toes after the flip.
const GS_EXIT := 1.87
const H_EXIT := 1.20

# Keep the source data intact. P12 exits two frames after its final heel.
static func span(id: String) -> float:
	return 94./30. if id == "P12" else BANK.get_animation(id).length

static func play(hero: Node, id: String, heading: Vector3, mirror: bool = false, rate: float = 1.) -> void:
	var key := "training_" + id + ("_left" if mirror else "")
	if not hero.prepared.has_animation(key):
		var source := BANK.get_animation(id)
		var length := span(id)
		var window := Vector3(0.,length,length)
		hero.prepared.add_animation(key, Motion.retarget_span(hero, source, window, mirror))
	hero.training_heading = heading
	hero.current = key
	hero.current_venom = ""
	hero.player.speed_scale = rate
	hero.player.play("motion/" + key, minf(.045, hero.prepared.get_animation(key).length * .25))
	hero.player.seek(0., true)
