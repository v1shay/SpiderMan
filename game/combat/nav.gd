extends RefCounted
## A walkable grid of the roof, measured from the real collision a few cells per
## tick. Anything too high, too low, sloped or next to a drop is closed, so a
## path never leads off the edge. A* runs over the open cells.
const CELL := 1.
const REACH := 20
const SIDE := REACH*2 + 1
const PER_TICK := 70
var grid := AStarGrid2D.new()
var origin := Vector3.ZERO
var heights := PackedFloat32Array()
var open: Array[Vector2i] = []
var cursor := 0
var ready := false

func setup(center: Vector3) -> void:
	origin = center
	cursor = 0
	ready = false
	open.clear()
	heights.resize(SIDE*SIDE)
	heights.fill(INF)
	grid.region = Rect2i(0, 0, SIDE, SIDE)
	grid.cell_size = Vector2.ONE*CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()

## `probe` takes a world point and returns the height of the floor there, or INF.
func scan(probe: Callable) -> void:
	if ready: return
	for i in PER_TICK:
		if cursor >= heights.size():
			_finish()
			return
		var at := point(Vector2i(cursor % SIDE, cursor / SIDE))
		heights[cursor] = probe.call(at)
		cursor += 1

func _finish() -> void:
	for y in SIDE:
		for x in SIDE:
			var shut := absf(_height(x, y) - origin.y) > .5
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				shut = shut or absf(_height(x+step.x, y+step.y) - origin.y) > .5
			grid.set_point_solid(Vector2i(x, y), shut)
	# Keep only the part of the roof he can walk to.
	var seen := {}
	var queue: Array[Vector2i] = [nearest(origin)]
	if queue[0].x < 0: return
	seen[queue[0]] = true
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		open.append(at)
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if grid.is_in_boundsv(next) and not grid.is_point_solid(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	for y in SIDE:
		for x in SIDE:
			if not seen.has(Vector2i(x, y)): grid.set_point_solid(Vector2i(x, y))
	ready = true

func _height(x: int, y: int) -> float:
	return heights[y*SIDE + x] if x >= 0 and y >= 0 and x < SIDE and y < SIDE else INF

func point(cell: Vector2i) -> Vector3:
	return origin + Vector3(cell.x-REACH, 0., cell.y-REACH)*CELL

func cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi((at.x-origin.x)/CELL) + REACH, roundi((at.z-origin.z)/CELL) + REACH)

func walkable(at: Vector3) -> bool:
	if not ready: return at.distance_to(origin) < 3.
	var c := cell(at)
	return grid.is_in_boundsv(c) and not grid.is_point_solid(c)

## The closest open cell, searched outwards in rings. (-1, -1) if there is none.
func nearest(at: Vector3) -> Vector2i:
	var c := cell(at).clamp(Vector2i.ZERO, Vector2i.ONE*(SIDE-1))
	for ring in SIDE:
		var best := INF
		var found := Vector2i(-1, -1)
		for y in range(maxi(0, c.y-ring), mini(SIDE, c.y+ring+1)):
			for x in range(maxi(0, c.x-ring), mini(SIDE, c.x+ring+1)):
				if maxi(absi(x-c.x), absi(y-c.y)) != ring or grid.is_point_solid(Vector2i(x, y)): continue
				var gap := Vector2(x-c.x, y-c.y).length_squared()
				if gap < best:
					best = gap
					found = Vector2i(x, y)
		if found.x >= 0: return found
	return Vector2i(-1, -1)

## True if the straight line stays on open cells.
func clear(from: Vector3, to: Vector3) -> bool:
	var steps := ceili(from.distance_to(to)/(CELL*.5))
	for i in steps + 1:
		if not walkable(from.lerp(to, float(i)/maxi(1, steps))): return false
	return true

## Corners only. Straight stretches are pulled tight, so he does not walk in stairs.
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	if not ready: return out
	var a := nearest(from)
	var b := nearest(to)
	if a.x < 0 or b.x < 0: return out
	var cells := grid.get_id_path(a, b)
	var here := from
	for i in range(1, cells.size()):
		if not clear(here, point(cells[i])):
			here = point(cells[i-1])
			out.append(here)
	out.append(point(b))
	return out

func random_near(at: Vector3, radius: float) -> Vector3:
	for i in 12:
		if open.is_empty(): break
		var spot := point(open[randi() % open.size()])
		if spot.distance_to(at) <= radius: return spot
	return point(nearest(at)) if ready else at
