extends SceneTree
## Run after bake_pairs.gd with a local Motion Studio catalog metadata snapshot
## godot --headless --path game --script "$PWD/tools/combat/audit_pairs.gd" -- /path/to/catalog.json
const Moves = preload("res://combat/moves.gd")
const Reactions = preload("res://combat/reactions.gd")
const Henchman = preload("res://combat/henchman.gd")
const Finish = preload("res://combat/finish.gd")
const ENEMY = preload("bake_fight.gd")
const PARTNERS := {"N1923":"N1934","N1922":"N1985","N1924":"N2003","N1925":"N1997"}
const REASONS := {
	"numbered":"Numbered victim has no attacker key. No installed strike uses this source rig.",
	"interaction":"Bite, swimming or character-specific interaction has no corresponding rooftop action.",
	"missing":"Named throw has no matching attacker and victim source files or bind poses in the installed banks.",
	"timing":"Name lead only. Durations differ and the catalog has no grip, release or recovery markers. Neither source is installed.",
}
const CONTACTS := {
	"Arm Dash":"dash capsule", "Collision":"thrown body", "Object throw":"released object",
	"Arm cross":"kit tip", "Arm smash":"kit tip", "Twip":"web projectile",
}
const NEUTRAL := {"N3979":"spot_hit","N3872":"gwen_hit","N3921":"homemade_hit","N3920":"homemade_die"}

func _initialize() -> void:
	var path := OS.get_cmdline_user_args()[0]
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	var victims := []
	var families := {}
	var sources := []
	var by_id := {}
	var contacts := []
	for row in catalog: by_id[row.id] = row
	for record in catalog:
		if NEUTRAL.has(record.id):
			var take: String = NEUTRAL[record.id]
			var source: Dictionary = _identity(record)
			source.project_take = take
			source.project_seconds = Moves.BANK.get_animation(take).length
			sources.append(source)
		if record.kind != "Paired victim": continue
		var victim := _identity(record)
		families[victim.family] = true
		if PARTNERS.has(victim.id):
			var candidate: Dictionary = by_id[PARTNERS[victim.id]]
			victim.candidate = candidate.id
			victim.attacker_seconds = candidate.seconds
			victim.attacker_name = candidate.name
			victim.status = "unresolved"
			victim.reason = "timing"
		elif record.name.begins_with("interact_"):
			victim.status = "rejected"
			victim.reason = "interaction"
		elif record.name.begins_with("victim"):
			victim.status = "unresolved"
			victim.reason = "numbered"
		else:
			victim.status = "unavailable"
			victim.reason = "missing"
		victims.append(victim)
	if victims.size() != 146 or families.size() != 109 or sources.size() != NEUTRAL.size():
		push_error("Catalog mismatch")
		quit(1)
		return
	for move in Reactions.OUTGOING:
		for beat in Reactions.OUTGOING[move].size():
			var response := Reactions.outgoing(move,beat,false,false)
			var row := _contact(move,beat,response,false)
			row.joint = CONTACTS.get(move,"")
			row.impact = "sweep"
			if move == "Object throw":
				row.source = "Wield projectile"
			elif Moves.TAKES.has(move):
				row.source = Moves.source_id(move)
				row.attacker_exit = Moves.TAKES[move][3]
				if move == "Twip": row.release = Moves.impact_time(move)
				else:
					row.impact = Moves.impact_time(move,beat)
					if move in ["B13","I19","I23"]: row.joint = "thrown body"
					elif move in Moves.reviewed and beat in Moves.reviewed[move].get("tips",[]): row.joint = "kit tip"
					elif move == "I26": row.joint = "web projectile"
					elif not row.joint: row.joint = Moves.limb_of(move,false,beat)
			row.reflected = Reactions.outgoing(move,beat,true,false)
			row.knockdown = Reactions.outgoing(move,beat,false,true)
			contacts.append(row)
	for move in Reactions.INCOMING:
		var row := _contact(move,0,Reactions.incoming(move,false),true)
		if move == "Bullet":
			row.joint = "projectile"
			row.impact = "sweep"
			row.source = "Fire or Kneel fire"
		else:
			row.source = ENEMY.TAKES[move][0]
			row.joint = "rifle stock" if move == "Rifle butt" else "bone "+str(Henchman.STRIKES[move][1])
			row.impact = Henchman.STRIKES[move][0]
			row.attacker_exit = Henchman.TAKES.get_animation(move).length
		row.knockdown = Reactions.incoming(move,true)
		contacts.append(row)
	var digests := {}
	for file in ["moves.res","henry.scn","henry_takes.res","paired_takes.res"]:
		digests[file] = FileAccess.get_sha256("res://combat/"+file)
	var report := {
		"studio":"https://smv2-motion-studio.v1shay.chatgpt.site/catalog.json?v=sp1",
		"catalog_sha256":FileAccess.get_sha256(path),"sha256":digests,"reasons":REASONS,
		"rights":"Project Kabiidev CC BY 4.0 sources with new recoil keys and rig fitting. See game/combat/SOURCES.txt for credits and Henry and Mixamo release limits. Catalog used for metadata only.",
		"source_policy":"Project bank seconds and bind pose are authoritative. Catalog identities are leads, not claims of identical clip bytes. All victim records were checked against both playable roles. No victim record has a confirmed installed partner.",
		"studio_pairs_verified":0,"victim_families":families.size(),
		"local_policy":"Local authored responses, reused across compatible strikes. Impact is in fitted seconds before rate adjustments or a dynamic collision sweep. Onset and exit are seconds relative to an accepted contact. Each beat can enter independently. No hit is inferred from elapsed animation time.",
		"states":"Standing and bound use response. Airborne launch, knockdown and terminal hits use knockdown. The player mirrors in neutral space before fitting. Henry uses reflected for a mirrored attack. Landing is detected from support. Guard, rise, kip up and death are state transitions.",
		"hold":{"move":"Reel catch","approach":"airborne descending opponent, confirmed upper-body sweep","grip":"nearest live torso or arm capsule within 0.10 m","onset":0,"release":"min(0.14 s after catch, 0.02 s before attack exit)","offset":"measured in contacted bone space","settle":"release into catch down, ground contact, lie, rise if alive","heavy":"fit tested only, gameplay excludes heavy catches"},
		"finishers":Finish.MOVES,"finish_overrides":"Body one-two on heavy, Palm slam on grounded downed opponent",
		"unpaired_playable_attacks":[],"sources":sources,"victims":victims,"contacts":contacts,
	}
	var out := FileAccess.open(ProjectSettings.globalize_path("res://../tools/combat/reaction_pairs.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"  ")+"\n")
	print(victims.size()," Studio records, ",contacts.size()," local contact entries")
	quit()

func _identity(row: Dictionary) -> Dictionary:
	return {"id":row.id,"name":row.name,"family":row.family,"rig":row.rig,"seconds":row.seconds,"state":row.state,"side":row.side}

func _contact(move: String, beat: int, response: String, player: bool) -> Dictionary:
	return {"attacker":"henry" if player else "player","recipient":"player" if player else "henry",
		"source":move,"move":move,"beat":beat,"response":response,"onset":0.,
		"exit":Reactions.BANK.get_animation(response).length}
