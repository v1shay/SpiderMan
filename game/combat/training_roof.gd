extends RefCounted
## Measured Citywide upper lip. The encounter marker sits near one end,
## so radial distance to it would also silence other buildings.
const CORNER := Vector2(-3184.55957,-3359.97485)
const U := Vector2(.875597174,.483042016)
const V := Vector2(-.483042016,.875597174)
const SIZE := Vector2(42.01987,54.30845)

static func local_xz(at: Vector3) -> Vector2:
	var d := Vector2(at.x,at.z)-CORNER
	return Vector2(d.dot(U), d.dot(V))

static func over_deck(at: Vector3) -> bool:
	if at.y < 50.8 or at.y > 100.1 or absf(at.x-CORNER.x) > 38. or absf(at.z-CORNER.y) > 68.: return false
	var point := local_xz(at)
	if point.x < -.005 or point.y < -.005 or point.x > SIZE.x+.005 or point.y > SIZE.y+.005: return false
	# A recessed section descends below the main slab at Y 56.817.
	return at.y >= 56.7 or Rect2(22.25,37.25,2.75,6.54).has_point(point)

static func owns_vent(top: Vector3) -> bool:
	return top.y <= 66.1 and over_deck(top)
