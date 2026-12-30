extends "export_takes.gd"
## Godot 4.7 from the repository root
## godot --headless --path game --script "$PWD/tools/combat/bake_gwen.gd"
const MODEL := "spider-gwen-across-the-spider-verse.glb"
const SHA256 := "e307bfb2fc46834b34606a2d0272acdd33285205875d83aa6d2d0475bf0f385e"
const STRIKER := "3d9ae70b40c7e090b6c9126ca66cc8415239c77e789497769b8848068a62af21"
const OUTPUT := "res://combat/gwen.res"
# Review index (G number = one-based GLB order), Studio ID, take, final 30 Hz frame.
const TAKES := {
	"G01": ["N3866", "atk01", 19],
	"G02": ["N3867", "atk02", 9],
	"G03": ["N3868", "atk03", 31],
	"G06": ["N3871", "die", 50],
	"G07": ["N3872", "hit", 20],
	"G10": ["N3875", "skill01-02", 25],
	"G11": ["N3876", "skill02", 72],
	"G13": ["N3878", "skill03-02", 86],
	"G14": ["N3879", "skill03-03", 86],
	"G15": ["N3880", "skill04-01", 85],
	"G18": ["N3883", "skill05-02", 72],
	"G19": ["N3884", "skill07-01", 120],
	"G20": ["N3885", "skill07-01_cam", 120],
	"G21": ["N3886", "skill07-02", 287],
	"G22": ["N3887", "skillup_cam01", 120],
	"G23": ["N3888", "stun", 40],
	"G24": ["N3889", "succ_cam", 67],
	"G26": ["N3891", "walk", 20],
}
# Only self-contained airborne beats get extra lift. Keep camera travel,
# long hangs and mid-flight starts on the actor's collision path.
const HOPS := {
	"G03": [[5,28]], "G10": [[6,11]], "G11": [[9,14],[21,39]],
	"G15": [[42,71]], "G18": [[40,62]], "G19": [[16,25]],
	"G20": [[16,25]], "G21": [[82,90]],
}
# Keep hands and feet above the roof through the jump-only kick, flying
# kick and descending contacts. Fade back to support over four frames.
const AIR_CONTACTS := {
	"G02": [[0,9]], "G20": [[86,119]], "G21": [[60,62]], "G22": [[50,51],[75,77]],
}
var rest := {}

func run():
	var base := ProjectSettings.globalize_path("res://").path_join("..")
	var models := base.path_join("combat-clips")
	var fixture := base.path_join("tools/fixtures/striker.scn")
	if FileAccess.get_sha256(models.path_join(MODEL)) != SHA256 or FileAccess.get_sha256(fixture) != STRIKER:
		push_error("Missing or changed Gwen GLB or striker fixture")
		quit(1)
		return
	var model: Node3D = load(fixture).instantiate()
	var rig: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for joint in PARENT:
		var bone := rig.find_bone("mixamorig8_" + joint)
		rest[joint] = rig.get_bone_global_rest(bone).origin
	model.free()
	var source := AnimationLibrary.new()
	var raw := {}
	export_glbs(models, source, raw, {MODEL: SHA256}, true)
	var bank := AnimationLibrary.new()
	var analysis := {}
	for id in TAKES:
		var row: Array = TAKES[id]
		var key := "gwen_" + str(row[1]).replace("-", "_")
		var clip := source.get_animation(key)
		if not clip or absf(clip.length - row[2]/30.) > .0001 or raw[key].size() != row[2]+1:
			push_error("Source mismatch " + id)
			quit(1)
			return
		clip.step = 1./30.
		clip.set_meta("source", MODEL)
		clip.set_meta("sha256", SHA256)
		clip.set_meta("source_name", "Armature|hero_spidergwen01_S03@" + row[1])
		clip.set_meta("source_index", int(id.substr(1))-1)
		clip.set_meta("motion_id", row[0])
		clip.set_meta("first", 0)
		clip.set_meta("last", row[2])
		clip.set_meta("source_seconds", clip.length)
		analysis[id] = _fit(id, clip, raw[key])
		if analysis[id].is_empty() or bank.add_animation(id, clip) != OK:
			push_error("Cannot fit " + id)
			quit(1)
			return
	var err := ResourceSaver.save(bank, OUTPUT, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		quit(err)
		return
	var file := FileAccess.open("/tmp/gwen_moves.json", FileAccess.WRITE)
	if not file:
		quit(FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(analysis))
	file.close()
	print("Saved ", TAKES.size(), " Gwen clips and /tmp/gwen_moves.json")
	quit()

# Neutral rotations act on the striker's global rest offsets. Work in
# rest hip heights, +Z forward, with the root directly above the origin.
func _pose(clip: Animation, at: float) -> Dictionary:
	var turns := {}
	var points := {"Hips": Vector3.ZERO}
	var track := 0
	for joint in PARENT:
		var parent: String = PARENT[joint]
		var basis: Basis = turns.get(parent, Basis.IDENTITY)
		turns[joint] = basis * Basis(clip.rotation_track_interpolate(track, at))
		if parent != "":
			points[joint] = points[parent] + basis * (rest[joint] - rest[parent]) / rest.Hips.y
		track += 1
	return points

func _floor(points: Dictionary, id: String, frame: float) -> float:
	var contact := 0.
	for span in AIR_CONTACTS.get(id, []):
		var distance := absf(frame - clampf(frame, span[0], span[1]))
		contact = maxf(contact, 1. - smoothstep(0., 4., distance))
	var height := .11
	for joint in points:
		var pad := .065
		if joint.ends_with("ToeBase"): pad = .018
		elif joint.ends_with("Foot"): pad = lerpf(.085, .31, contact)
		elif joint.ends_with("Hand"): pad = lerpf(.095, .31, contact)
		elif joint == "Head": pad = .22
		height = maxf(height, pad - points[joint].y)
	return height

func _fit(id: String, clip: Animation, raw: Array) -> Array:
	var hips := clip.find_track("Skeleton:Hips", Animation.TYPE_POSITION_3D)
	if hips != PARENT.size() or clip.track_get_key_count(hips) != raw.size(): return []
	var poses := []
	var heights := PackedFloat32Array()
	for frame in raw.size():
		var pose := _pose(clip, frame/30.)
		poses.append(pose)
		heights.append(_floor(pose, id, frame))
	# Check between keys as well, particularly when a heel sweeps down.
	for frame in raw.size()-1:
		for sub in [0.25, 0.5, 0.75]:
			var required := _floor(_pose(clip, (frame+sub)/30.), id, frame+sub)
			var gap := required - lerpf(heights[frame], heights[frame+1], sub)
			if gap > 0.:
				heights[frame] += gap
				heights[frame+1] += gap
	for span in HOPS.get(id, []):
		for frame in range(span[0], span[1]+1):
			var low: float = raw[frame].Hips[1]
			for p in raw[frame].values(): low = minf(low, p[1])
			# Gwen's planted toes are 0.13 below the exporter's ankle plane.
			heights[frame] += .38 * tanh(maxf(0., low+.13)/.6)
	# Ease into sharp inversions and out of fast drops without undercutting
	# the clearance required by the joints at any sample.
	for i in range(1, heights.size()):
		heights[i] = maxf(heights[i], heights[i-1]-.14)
	for i in range(heights.size()-2, -1, -1):
		heights[i] = maxf(heights[i], heights[i+1]-.14)
	var frames := []
	for i in poses.size():
		var height := heights[i]
		if not is_finite(height) or height > 1.9: return []
		clip.track_set_key_value(hips, i, Vector3.UP * (height-1.))
		var row := {}
		for joint in PARENT:
			var p: Vector3 = poses[i][joint] + Vector3.UP * height
			row[joint] = [snappedf(p.x,.0001), snappedf(p.y,.0001), snappedf(p.z,.0001)]
		frames.append(row)
	return frames
